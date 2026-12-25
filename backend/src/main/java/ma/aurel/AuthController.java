package ma.aurel;

import java.security.SecureRandom;
import java.util.ArrayList;
import java.util.Iterator;
import java.util.List;
import java.util.Map;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.mail.MailException;
import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.transaction.support.TransactionTemplate;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

/** Inscription, code OTP (SMTP), connexion et mot de passe oublie. */
@RestController
@RequestMapping("/api/auth")
public class AuthController {
  private static final Logger log = LoggerFactory.getLogger(AuthController.class);
  private final JdbcTemplate db;
  private final Sessions sessions;
  private final TransactionTemplate tx;
  private final JavaMailSender mailSender;
  private final ResetTokens resetTokens;
  private final MailService mailService;
  private final BCryptPasswordEncoder bcrypt = new BCryptPasswordEncoder();
  @Value("${spring.mail.host:}") private String smtpHost;
  @Value("${aurel.mail.from:}") private String sender;

  private static final String GENERIC_OTP_ERROR = "Code incorrect, expiré ou déjà utilisé. Demandez un nouveau code.";
  private static final String TOO_MANY_CODES = "Trop d'envois récents. Réessayez dans quelques minutes.";

  public AuthController(JdbcTemplate db, Sessions sessions, TransactionTemplate tx, JavaMailSender mailSender, ResetTokens resetTokens) {
    this(db, sessions, tx, mailSender, resetTokens, null);
  }

  @Autowired
  public AuthController(JdbcTemplate db, Sessions sessions, TransactionTemplate tx, JavaMailSender mailSender, ResetTokens resetTokens, MailService mailService) {
    this.db = db; this.sessions = sessions; this.tx = tx; this.mailSender = mailSender; this.resetTokens = resetTokens; this.mailService = mailService;
  }

  @PostMapping("/inscription")
  public Map<String, Object> register(@RequestBody Map<String, String> b) {
    String email = Util.text(b, "email").toLowerCase(), pass = password(b);
    String code = tx.execute(s -> {
      var accounts = db.queryForList("""
          select c.id_compte, c.statut as account_status,
                 cl.id_client, cl.statut_compte,
                 exists(select 1 from employe e where e.id_compte=c.id_compte)
                 or exists(select 1 from employe_compte ec where ec.id_compte=c.id_compte) as employee
          from compte c left join client cl on cl.id_compte=c.id_compte
          where lower(c.email)=?
          """, email);
      int id;
      if (!accounts.isEmpty()) {
        var account = accounts.get(0);
        if (Boolean.TRUE.equals(account.get("employee"))
            || account.get("id_client") == null
            || !"supprime".equals(account.get("statut_compte"))
            || "bloque".equals(account.get("account_status")))
          throw new ResponseStatusException(HttpStatus.CONFLICT,
              "Cette adresse ne peut pas être utilisée pour créer un nouveau compte.");
        id = (Integer) account.get("id_compte");
        db.update("""
            update compte set mot_de_passe=?, email_verifie=false, statut='desactive'
            where id_compte=?
            """, bcrypt.encode(pass), id);
        sessions.closeAll(id);
      } else {
        var knownClients = db.queryForList("""
            select id_client,id_compte,statut_compte
            from client where lower(email)=?
            """, email);
        if (!knownClients.isEmpty() && knownClients.get(0).get("id_compte") != null)
          throw new ResponseStatusException(HttpStatus.CONFLICT,
              "Cette adresse ne peut pas être utilisée pour créer un nouveau compte.");
        id = db.queryForObject("insert into compte(email,mot_de_passe) values(?,?) returning id_compte",
            Integer.class, email, bcrypt.encode(pass));
        if (knownClients.isEmpty()) {
          db.update("""
              insert into client(id_compte,nom,prenom,email,telephone,pays)
              values(?,?,?,?,?,?)
              """, id, Util.text(b, "nom"), Util.text(b, "prenom"), email,
              Util.text(b, "telephone"), Util.text(b, "pays"));
        } else {
          db.update("update client set id_compte=? where id_client=? and id_compte is null",
              id, knownClients.get(0).get("id_client"));
        }
      }
      return sendCode(id, "inscription");
    });
    String deliveryMode = mail(email, code, "inscription");
    return Map.of("message", otpMessage(), "mode_otp", deliveryMode);
  }

  @PostMapping("/verifier")
  @org.springframework.transaction.annotation.Transactional
  public Map<String, Object> verify(@RequestBody Map<String, String> b) {
    int id = checkCode(Util.text(b, "email"), Util.text(b, "code"), "inscription", true);
    if (isEmployeeAccount(id))
      throw new ResponseStatusException(HttpStatus.FORBIDDEN,
          "La vérification d'inscription n'est pas disponible pour les comptes employés.");
    db.update("update compte set email_verifie=true, statut='actif' where id_compte=?", id);
    db.update("""
        update client set statut_compte='actif'
        where id_compte=? and statut_compte='supprime'
        """, id);
    sessions.closeAll(id);
    return Map.of("message", "E-mail vérifié.");
  }

  @PostMapping("/renvoyer-code")
  @org.springframework.transaction.annotation.Transactional
  public Map<String, Object> resend(@RequestBody Map<String, String> b) {
    String email = Util.text(b, "email").toLowerCase();
    var accounts = db.queryForList("""
        select c.id_compte, c.email_verifie,
               exists(select 1 from employe e where e.id_compte=c.id_compte)
               or exists(select 1 from employe_compte ec where ec.id_compte=c.id_compte) as employee
        from compte c where lower(c.email)=?
        """, email);
    if (accounts.isEmpty() || (Boolean) accounts.get(0).get("email_verifie"))
      throw new ResponseStatusException(HttpStatus.CONFLICT,
          "Cette adresse ne correspond à aucun compte en attente de vérification.");
    if ((Boolean) accounts.get(0).get("employee"))
      throw new ResponseStatusException(HttpStatus.CONFLICT,
          "Ce compte est un compte employé : sa vérification n'est pas proposée ici.");
    String code = sendCode((Integer) accounts.get(0).get("id_compte"), "inscription");
    String deliveryMode = mail(email, code, "inscription");
    log.info("Renvoi du code d'inscription vers {} (usage: inscription)", email);
    return Map.of("message", "Un nouveau code a été envoyé par e-mail.", "mode_otp", deliveryMode);
  }

  @PostMapping("/mot-de-passe-oublie")
  @org.springframework.transaction.annotation.Transactional
  public Map<String, Object> forgot(@RequestBody Map<String, String> b) {
    return codeFor(b, "mot_de_passe");
  }

  @PostMapping("/verifier-reset")
  public Map<String, Object> verifyReset(@RequestBody Map<String, String> b) {
    String email = Util.text(b, "email").toLowerCase();
    String code = Util.text(b, "code");
    if (code.length() != 6 || !code.chars().allMatch(Character::isDigit))
      throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Code a 6 chiffres attendu.");
    int id = checkCode(email, code, "mot_de_passe", false);
    if (sessions.isDeletedEmployeeAccount(id))
      throw new ResponseStatusException(HttpStatus.FORBIDDEN,
          "Ce compte ne peut pas réinitialiser son mot de passe.");
    String token = resetTokens.open(id);
    return Map.of("token", token);
  }

  @PostMapping("/reinitialiser")
  @org.springframework.transaction.annotation.Transactional
  public Map<String, Object> reset(@RequestBody Map<String, String> b) {
    String pass = password(b);
    String token = Util.text(b, "reset_token");
    int id = resetTokens.require(token);
    if (sessions.isDeletedEmployeeAccount(id))
      throw new ResponseStatusException(HttpStatus.FORBIDDEN,
          "Ce compte ne peut pas réinitialiser son mot de passe.");
    int verified = checkCode(Util.text(b, "email"), Util.text(b, "code"), "mot_de_passe", true);
    if (verified != id)
      throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Code de reinitialisation invalide pour ce compte.");
    db.update("""
        update compte set mot_de_passe=?, email_verifie=true,
          statut=case when statut<>'bloque' and exists(
            select 1 from client where id_compte=? and statut_compte='supprime'
          ) then 'actif' else statut end
        where id_compte=?
        """, bcrypt.encode(pass), id, id);
    db.update("""
        update client set statut_compte='actif'
        where id_compte=? and statut_compte='supprime'
          and exists(select 1 from compte where id_compte=? and statut='actif')
        """, id, id);
    sessions.closeAll(id);
    if (mailService != null) mailService.sendPasswordChanged(Util.text(b, "email").toLowerCase());
    return Map.of("message", "Mot de passe modifie.");
  }

  @PostMapping("/connexion")
  public Map<String, Object> login(@RequestBody Map<String, String> b) {
    var rows = db.queryForList("select * from compte where lower(email)=?", Util.text(b, "email").toLowerCase());
    if (rows.isEmpty() || !bcrypt.matches(Util.text(b, "mot_de_passe"), (String) rows.get(0).get("mot_de_passe")))
      throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "E-mail ou mot de passe incorrect.");
    var c = rows.get(0);
    if (sessions.isDeletedEmployeeAccount((Integer) c.get("id_compte")))
      throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Compte employé supprimé.");
    if ("bloque".equals(c.get("statut")))
      throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Compte bloqué par l'administration.");
    if (!(Boolean) c.get("email_verifie"))
      throw new ResponseStatusException(HttpStatus.FORBIDDEN, "E-mail non vérifié.");
    if (!"actif".equals(c.get("statut")))
      throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Compte désactivé.");
    String token = sessions.open((Integer) c.get("id_compte"));
    return Map.of("token", token, "role", sessions.require(token).role());
  }

  private String password(Map<String, String> b) {
    String p = Util.text(b, "mot_de_passe");
    if (p.length() < 8 || p.chars().noneMatch(Character::isDigit))
      throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Mot de passe : 8 caractères minimum, avec au moins un chiffre.");
    return p;
  }

  private boolean isEmployeeAccount(int compte) {
    return Boolean.TRUE.equals(db.queryForObject("""
        select exists(select 1 from employe where id_compte=?)
          or exists(select 1 from employe_compte where id_compte=?)
        """, Boolean.class, compte, compte));
  }

  private Map<String, Object> codeFor(Map<String, String> b, String usage) {
    String email = Util.text(b, "email").toLowerCase();
    var ids = db.queryForList("""
        select c.id_compte, c.email_verifie,
               exists(select 1 from employe e where e.id_compte=c.id_compte)
               or exists(select 1 from employe_compte ec where ec.id_compte=c.id_compte) as employee
        from compte c where lower(c.email)=?
        """, email);
    if (ids.isEmpty() || (Boolean) ids.get(0).get("email_verifie"))
      return Map.of("message", otpGenericMessage(), "mode_otp", "smtp");
    Integer compte = ((Number) ids.get(0).get("id_compte")).intValue();
    if ("inscription".equals(usage) && Boolean.TRUE.equals(ids.get(0).get("employee")))
      return Map.of("message", otpGenericMessage(), "mode_otp", "smtp");
    String code = sendCode(compte, usage);
    String deliveryMode = mail(email, code, usage);
    log.info("Code {} genere pour {} (usage: {})", usage, email, usage);
    return Map.of("message", "Un code de vérification a été envoyé par e-mail.", "mode_otp", deliveryMode);
  }

  private String sendCode(int compte, String usage) {
    Integer recent = db.queryForObject("""
        select count(*) from code_otp
        where id_compte=? and usage_code=? and date_expiration > now()
        """, Integer.class, compte, usage);
    if (recent != null && recent >= 3)
      throw new ResponseStatusException(HttpStatus.TOO_MANY_REQUESTS,
          "Maximum de 3 demandes de code par heure. Réessayez plus tard.");
    String code = String.format("%06d", new SecureRandom().nextInt(1_000_000));
    db.update("update code_otp set utilise=true where id_compte=? and usage_code=?", compte, usage);
    db.update("""
        insert into code_otp(id_compte,code_hache,usage_code,date_expiration,nb_tentatives,utilise)
        values(?,?,?,now()+interval '10 minutes',0,false)
        """, compte, bcrypt.encode(code), usage);
    return code;
  }

  private int checkCode(String email, String code, String usage, boolean consume) {
    var rows = db.queryForList("""
        select o.id_code, o.id_compte, o.code_hache, o.nb_tentatives from code_otp o join compte c using(id_compte)
        where lower(c.email)=? and o.usage_code=? and not o.utilise and o.date_expiration > now() and o.nb_tentatives < 5""",
        email.toLowerCase(), usage);
    var bad = new ResponseStatusException(HttpStatus.BAD_REQUEST, GENERIC_OTP_ERROR);
    if (rows.isEmpty()) throw bad;
    var o = rows.get(0);
    Integer attempts = ((Number) o.get("nb_tentatives")).intValue() + 1;
    db.update("update code_otp set nb_tentatives=?", attempts, o.get("id_code"));
    if (!bcrypt.matches(code, (String) o.get("code_hache"))) {
      if (attempts >= 5)
        throw new ResponseStatusException(HttpStatus.TOO_MANY_REQUESTS,
            "Trop d'essais sur ce code : demandez un nouveau code.");
      throw bad;
    }
    if (consume) db.update("update code_otp set utilise=true where id_code=?", o.get("id_code"));
    return ((Number) o.get("id_compte")).intValue();
  }

  private String mail(String to, String code, String usage) {
    if (mailService != null) return mailService.sendOtp(to, code, usage);
    if (smtpHost.isBlank() || sender.isBlank())
      throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE,
          "Impossible d'envoyer le code pour le moment. Réessayez plus tard.");

    String subject;
    String text;
    if ("mot_de_passe".equals(usage)) {
      subject = "Réinitialisation de votre mot de passe — MAISON AUREL";
      text = "Bonjour,\n\n"
           + "Vous avez demandé la réinitialisation de votre mot de passe MAISON AUREL.\n"
           + "Votre code de vérification est : " + code + "\n"
           + "Ce code est valable 10 minutes. Ne le partagez avec personne.\n"
           + "Si vous n'êtes pas à l'origine de cette demande, ignorez ce message.\n\n"
           + "L'équipe MAISON AUREL";
    } else {
      subject = "Votre code de vérification — MAISON AUREL";
      text = "Bonjour,\n\n"
           + "Bienvenue chez MAISON AUREL. Merci de créer votre compte.\n"
           + "Votre code de vérification est : " + code + "\n"
           + "Ce code est valable 10 minutes. Ne le partagez avec personne.\n"
           + "Si vous n'êtes pas à l'origine de cette demande, ignorez ce message.\n\n"
           + "L'équipe MAISON AUREL";
    }

    SimpleMailMessage message = new SimpleMailMessage();
    message.setFrom(sender);
    message.setTo(to);
    message.setSubject(subject);
    message.setText(text);
    try {
      mailSender.send(message);
      log.info("E-mail OTP envoyé à {} (usage: {})", to, usage);
      return "smtp";
    } catch (MailException e) {
      log.error("Échec envoi SMTP vers {} (usage: {})", to, usage, e);
      throw new ResponseStatusException(HttpStatus.BAD_GATEWAY,
          "Impossible d'envoyer le code pour le moment. Réessayez plus tard.", e);
    }
  }

  private static String otpMessage() {
    return "Un code de vérification à 6 chiffres a été envoyé par e-mail. Il est valable 10 minutes.";
  }

  private static String otpGenericMessage() {
    return "Si cette adresse est associée à un compte, un code de vérification a été envoyé par e-mail.";
  }
}
