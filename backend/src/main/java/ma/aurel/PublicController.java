package ma.aurel;

import java.time.LocalDate;
import java.util.*;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

/** Profil de la personne connectee et messages du formulaire de contact / newsletter. */
@RestController
@RequestMapping("/api")
public class PublicController {
  private final JdbcTemplate db;
  private final Sessions sessions;
  private final MailService mail;
  public PublicController(JdbcTemplate db, Sessions sessions) { this(db, sessions, null); }
  @Autowired
  public PublicController(JdbcTemplate db, Sessions sessions, MailService mail) {
    this.db = db; this.sessions = sessions; this.mail = mail;
  }

  @GetMapping("/hero")
  public List<Map<String, Object>> hero() {
    return db.queryForList("""
        select id_hero_clip, ordre, titre, video_url, poster_url, lien, duree_s
        from hero_clip where actif order by ordre
        """);
  }

  @GetMapping("/moi")
  public Map<String, Object> me(@RequestHeader("Authorization") String h) {
    var u = sessions.require(h);
    var rows = db.queryForList("""
        select c.email, coalesce(cl.nom, e.nom) as nom, coalesce(cl.prenom, e.prenom) as prenom,
               cl.telephone, cl.pays, cl.civilite, cl.date_naissance, cl.adresse
        from compte c left join client cl on cl.id_compte=c.id_compte
        left join employe_compte ec on ec.id_compte=c.id_compte
        left join employe e on e.id_employe=ec.id_employe
        where c.id_compte=?""", u.compte());
    Map<String, Object> m = new HashMap<>(rows.get(0));
    m.put("role", u.role());
    return m;
  }

  @PutMapping("/moi")
  public Map<String, Object> updateProfile(@RequestHeader("Authorization") String h, @RequestBody Map<String, Object> b) {
    var u = sessions.require(h, "client");
    if (u.client() == null) throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Profil client introuvable.");
    String nom = Util.text(b, "nom").trim(), prenom = Util.text(b, "prenom").trim();
    String telephone = Util.text(b, "telephone").trim(), pays = Util.text(b, "pays").trim();
    String civilite = Util.text(b, "civilite").trim();
    String naissance = b.get("date_naissance") == null ? "" : b.get("date_naissance").toString().trim();
    String adresse = b.get("adresse") == null ? "" : b.get("adresse").toString().trim();
    if (nom.isEmpty() || nom.length() > 60 || prenom.isEmpty() || prenom.length() > 60)
      throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Prénom et nom obligatoires (60 caractères maximum).");
    if (telephone.isEmpty() || telephone.length() > 20 || pays.isEmpty() || pays.length() > 60)
      throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Téléphone et pays obligatoires (20/60 caractères maximum).");
    if (!List.of("M.", "Mme").contains(civilite))
      throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Civilité invalide.");
    if (naissance.length() > 10 || adresse.length() > 200)
      throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Date de naissance ou adresse invalide.");
    if (!naissance.isEmpty()) {
      try {
        if (LocalDate.parse(naissance).isAfter(LocalDate.now()))
          throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "La date de naissance ne peut pas être future.");
      } catch (java.time.format.DateTimeParseException e) {
        throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Date de naissance invalide.");
      }
    }
    int updated = db.update("""
        update client set nom=?,prenom=?,telephone=?,pays=?,civilite=?,
                          date_naissance=nullif(?, '')::date,adresse=nullif(?, '')
        where id_client=?""",
        nom, prenom, telephone, pays, civilite, naissance, adresse, u.client());
    if (updated == 0) throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Profil client introuvable.");
    return me(h);
  }

  @PostMapping("/contact")
  @Transactional
  public Map<String, Object> contact(@RequestBody Map<String, Object> b) {
    String rawType = String.valueOf(b.get("type"));
    boolean eventRegistration = "event".equals(rawType);
    String type = "newsletter".equals(rawType) ? "newsletter" : "contact";
    Boolean consentement = type.equals("newsletter") && Boolean.TRUE.equals(b.get("consentement"))
        ? Boolean.TRUE : null;
    if (type.equals("newsletter") && consentement == null)
      throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
          "Le consentement à la newsletter est obligatoire.");
    String name = b.get("nom") == null ? "" : b.get("nom").toString().trim();
    String email = Util.text(b, "email").toLowerCase();
    String message = Util.text(b, "message").trim();
    if (name.length() > 120 || !email.matches("^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$")
        || email.length() > 120 || message.length() > 1500)
      throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Message ou coordonnées trop longs.");
    if (message.isEmpty()) {
      if (type.equals("newsletter")) message = "Inscription à la newsletter";
      else throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Le message est obligatoire.");
    }
    String concern = "autre";
    if (eventRegistration) {
      int eventId = Util.number(b, "event_id");
      String title = db.queryForList("""
          select titre from evenement
          where id_evenement=? and actif and date_debut>=current_date
          """, String.class, eventId).stream().findFirst()
          .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND,
              "Événement introuvable ou déjà passé."));
      message = "Inscription à l'événement \"" + title + "\" (n° " + eventId + ").\n" + message;
      concern = "evenement";
    }
    db.update("""
        insert into reclamation(id_client,type_concerne,message,type_interaction,nom_contact,email_contact,consentement)
        values(null,?,?,?,?,?,?)
        """, concern, message, type, name.isEmpty() ? "Visiteur" : name, email, consentement);
    if (mail != null && "contact".equals(type)) {
      String hotelEmail = db.queryForList("select email from hotel order by id_hotel limit 1", String.class)
          .stream().findFirst().orElse(null);
      mail.sendContactMessage(hotelEmail, email, name.isEmpty() ? "Visiteur" : name, message);
    }
    return Map.of("message", eventRegistration
        ? "Votre inscription à l'événement est enregistrée."
        : type.equals("newsletter")
        ? "Consentement à la newsletter enregistré."
        : "Message enregistre.");
  }
}
