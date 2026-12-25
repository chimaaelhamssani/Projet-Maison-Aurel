package ma.aurel;

import java.util.*;
import java.util.HashMap;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;

/** CRUD de l'administrateur. Seules les tables et colonnes listees ici sont accessibles. */
@RestController
@RequestMapping("/api/admin")
public class AdminController {
  private record Table(String key, List<String> columns, String orderBy) {}
  private static final Map<String, Table> TABLES = new HashMap<>();
  static {
    TABLES.put("categorie_chambre", new Table("id_categorie", List.of("id_hotel", "libelle", "description", "capacite", "superficie", "type_lit", "prix_base", "image"), "libelle"));
    TABLES.put("chambre", new Table("num_chambre", List.of("num_chambre", "id_categorie", "etage"), "num_chambre"));
    TABLES.put("saison", new Table("id_saison", List.of("libelle", "date_debut", "date_fin"), "date_debut, libelle"));
    TABLES.put("service", new Table("id_service", List.of("id_hotel", "libelle", "type_service", "prix_unitaire", "disponible"), "libelle"));
    TABLES.put("spa_parametre", new Table("id_service", List.of("id_service", "duree_minutes", "heure_ouverture", "heure_fermeture", "capacite", "est_exemple", "conditions"), "id_service"));
    TABLES.put("forfait", new Table("id_forfait", List.of("id_hotel", "libelle", "description", "prix"), "libelle"));
    TABLES.put("offre", new Table("id_offre", List.of("id_hotel", "code_offre", "titre", "description", "taux_remise", "date_debut", "date_fin", "image"), "titre"));
    TABLES.put("equipement", new Table("id_equipement", List.of("libelle", "type_equipement"), "libelle"));
    TABLES.put("client", new Table("id_client", List.of("civilite", "nom", "prenom", "email", "telephone", "pays", "num_piece_identite"), "nom, prenom"));
    TABLES.put("evenement", new Table("id_evenement", List.of("id_hotel", "titre", "description", "date_debut", "date_fin", "capacite", "image_url", "actif"), "date_debut,titre"));
    TABLES.put("hero_clip", new Table("id_hero_clip", List.of("ordre", "titre", "video_url", "poster_url", "lien", "duree_s", "actif"), "ordre"));
    TABLES.put("faq", new Table("id_faq", List.of("question", "reponse", "categorie", "ordre_affichage", "actif"), "ordre_affichage,id_faq"));
  }

  private final JdbcTemplate db;
  private final Sessions sessions;
  private final MailService mail;
  private final BCryptPasswordEncoder bcrypt = new BCryptPasswordEncoder();
  public AdminController(JdbcTemplate db, Sessions sessions) { this(db, sessions, null); }
  @Autowired
  public AdminController(JdbcTemplate db, Sessions sessions, MailService mail) {
    this.db = db; this.sessions = sessions; this.mail = mail;
  }

  private Table table(String header, String name) {
    sessions.requirePermission(header, "users.manage");
    Table t = TABLES.get(name);
    if (t == null) throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Table inconnue.");
    return t;
  }

  @GetMapping("/hotels")
  public List<Map<String, Object>> hotels(@RequestHeader("Authorization") String h) {
    sessions.requirePermission(h, "users.manage");
    return db.queryForList("select id_hotel,nom from hotel order by nom,id_hotel");
  }

  @GetMapping("/{name}")
  public List<Map<String, Object>> list(@RequestHeader("Authorization") String h, @PathVariable String name) {
    Table t = table(h, name);
    if (name.equals("client"))
      return db.queryForList("""
          select cl.* from client cl where """ + DemoFilters.client("cl") + " order by cl.nom,cl.prenom");
    if (name.equals("categorie_chambre"))
      return db.queryForList("select c.* from categorie_chambre c where "
          + DemoFilters.category("c") + " order by c.libelle");
    if (name.equals("chambre"))
      return db.queryForList("""
          select ch.* from chambre ch join categorie_chambre c using(id_categorie)
          where """ + DemoFilters.category("c") + " order by ch.num_chambre");
    if (name.equals("service"))
      return db.queryForList("select s.* from service s where "
          + DemoFilters.service("s") + " order by s.libelle");
    if (name.equals("forfait"))
      return db.queryForList("select f.* from forfait f where "
          + DemoFilters.packageName("f") + " order by f.libelle");
    if (name.equals("offre"))
      return db.queryForList("select o.* from offre o where "
          + DemoFilters.offer("o") + " order by o.titre");
    return db.queryForList("select * from " + name + " order by " + t.orderBy());
  }

  @GetMapping("/tarifs")
  public List<Map<String, Object>> tariffs(@RequestHeader("Authorization") String h) {
    table(h, "categorie_chambre");
    return db.queryForList("""
        select t.id_categorie,t.id_saison,c.libelle as categorie,
               s.libelle as saison,s.date_debut,s.date_fin,t.prix_nuit
        from tarifer t
        join categorie_chambre c using (id_categorie)
        join saison s using (id_saison)
        where """ + DemoFilters.category("c") + """
        order by c.libelle,s.date_debut,s.libelle
        """);
  }

  @PostMapping("/tarifs")
  @Transactional
  public Map<String, Object> saveTariff(@RequestHeader("Authorization") String h,
      @RequestBody Map<String, Object> body) {
    var user = sessions.requirePermission(h, "users.manage");
    db.queryForObject("select set_config('aurel.id_compte', ?, true)",
        String.class, Integer.toString(user.compte()));
    int category = Util.number(body, "id_categorie");
    int season = Util.number(body, "id_saison");
    requireVisibleCategory(category);
    db.update("""
        insert into tarifer(id_categorie,id_saison,prix_nuit)
        values(?,?,?::numeric)
        on conflict(id_categorie,id_saison) do update set prix_nuit=excluded.prix_nuit
        """, category, season, Util.text(body, "prix_nuit"));
    return tariff(category, season);
  }

  @PutMapping("/tarifs/{category}/{season}")
  @Transactional
  public Map<String, Object> updateTariff(@RequestHeader("Authorization") String h,
      @PathVariable int category, @PathVariable int season,
      @RequestBody Map<String, Object> body) {
    var user = sessions.requirePermission(h, "users.manage");
    requireVisibleCategory(category);
    db.queryForObject("select set_config('aurel.id_compte', ?, true)",
        String.class, Integer.toString(user.compte()));
    int updated = db.update("""
        update tarifer set prix_nuit=?::numeric
        where id_categorie=? and id_saison=?
        """, Util.text(body, "prix_nuit"), category, season);
    if (updated == 0) throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Tarif introuvable.");
    return tariff(category, season);
  }

  @PostMapping("/{name}")
  public Map<String, Object> create(@RequestHeader("Authorization") String h, @PathVariable String name, @RequestBody Map<String, Object> body) {
    Table t = table(h, name);
    rejectDemoInput(name, body);
    if (name.equals("chambre") && body.containsKey("id_categorie"))
      requireVisibleCategory(Util.number(body, "id_categorie"));
    if (name.equals("spa_parametre") && body.containsKey("id_service"))
      requireSpaService(Util.number(body, "id_service"));
    var cols = t.columns().stream().filter(body::containsKey).toList();
    if (cols.isEmpty()) throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Aucune donnee.");
    // json_populate_record convertit chaque valeur vers le type de la colonne
    String list = String.join(",", cols);
    return db.queryForMap("insert into " + name + "(" + list + ") select " + list + " from json_populate_record(null::" + name + ", ?::json) returning *", json(body));
  }

  @PutMapping("/{name}/{id}")
  public Map<String, Object> update(@RequestHeader("Authorization") String h, @PathVariable String name, @PathVariable int id, @RequestBody Map<String, Object> body) {
    Table t = table(h, name);
    requireVisibleRow(name, id);
    rejectDemoInput(name, body);
    if (name.equals("spa_parametre") && body.containsKey("id_service"))
      throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "La prestation associée ne peut pas être modifiée.");
    if (name.equals("chambre") && body.containsKey("id_categorie"))
      requireVisibleCategory(Util.number(body, "id_categorie"));
    var cols = t.columns().stream().filter(body::containsKey).toList();
    if (cols.isEmpty()) throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Aucune donnee.");
    String set = String.join(",", cols.stream().map(c -> c + "=x." + c).toList());
    db.update("update " + name + " as t set " + set + " from json_populate_record(null::" + name + ", ?::json) x where t." + t.key() + "=?", json(body), id);
    return db.queryForMap("select * from " + name + " where " + t.key() + "=?", id);
  }

  @DeleteMapping("/{name}/{id}")
  @Transactional
  public Map<String, Object> delete(@RequestHeader("Authorization") String h,
      @PathVariable String name, @PathVariable int id) {
    var user = sessions.requirePermission(h, "users.manage");
    db.queryForObject("select set_config('aurel.id_compte', ?, true)",
        String.class, Integer.toString(user.compte()));
    if (name.equals("spa_parametre"))
      throw new ResponseStatusException(HttpStatus.CONFLICT,
          "La configuration SPA ne peut pas être supprimée; modifiez-la pour la conserver.");

    if (name.equals("employe") || name.equals("employes")) {
      if (sessions.isDeletedEmployee(id))
        throw new ResponseStatusException(HttpStatus.CONFLICT, "L'employé est déjà supprimé.");
      if (!Boolean.TRUE.equals(db.queryForObject(
          "select exists(select 1 from employe where id_employe=?)", Boolean.class, id)))
        throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Employé introuvable.");
      List<Integer> accounts = db.queryForList("""
          select id_compte from employe_compte where id_employe=?
          union
          select id_compte from employe where id_employe=? and id_compte is not null
          """, Integer.class, id, id);
      if (accounts.contains(user.compte()))
        throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
            "Vous ne pouvez pas supprimer votre propre compte.");
      db.update("update compte set statut='desactive' where id_compte in (" +
          "select id_compte from employe_compte where id_employe=? union " +
          "select id_compte from employe where id_employe=? and id_compte is not null)", id, id);
      accounts.forEach(sessions::closeAll);
      db.update("""
          insert into journal_audit(id_compte,action,entite,id_entite,details)
          values(?,'admin.delete','employe',?,jsonb_build_object('cle',?,'suppression_logique',true))
          """, user.compte(), Integer.toString(id), id);
      return Map.of("message", "Employé supprimé logiquement; son compte et son historique sont conservés.");
    }

    Table t = TABLES.get(name);
    if (t == null) throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Table inconnue.");
    requireVisibleRow(name, id);

    if (name.equals("client")) {
      int updated = db.update("""
          update client set statut_compte='supprime'
          where id_client=? and statut_compte='actif'
          """, id);
      if (updated == 0)
        throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Client introuvable ou déjà supprimé.");
      db.update("""
          update compte set statut='desactive'
          where id_compte=(select id_compte from client where id_client=?)
          """, id);
      return Map.of("message", "Compte client désactivé; son historique est conservé.");
    }

    int deleted;
    try {
      deleted = db.update("delete from " + name + " where " + t.key() + "=?", id);
    } catch (DataIntegrityViolationException error) {
      throw new ResponseStatusException(HttpStatus.CONFLICT,
          "Suppression impossible : cet élément est utilisé par des données historiques.", error);
    }
    if (deleted == 0) throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Enregistrement introuvable.");
    db.update("""
        insert into journal_audit(id_compte,action,entite,id_entite,details)
        values(?,'admin.delete',?,?,jsonb_build_object('cle',?))
        """, user.compte(), name, Integer.toString(id), id);
    return Map.of("message", "Enregistrement supprimé.");
  }

  /** Bloquer, desactiver ou reactiver un compte. */
  @PostMapping("/comptes/{id}/statut")
  public Map<String, Object> status(@RequestHeader("Authorization") String h, @PathVariable int id, @RequestBody Map<String, Object> b) {
    var u = sessions.require(h, "admin");
    if (u.compte() == id) throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Impossible sur votre propre compte.");
    String statut = Util.text(b, "statut");
    if ("actif".equals(statut) && sessions.isDeletedEmployeeAccount(id))
      throw new ResponseStatusException(HttpStatus.CONFLICT,
          "Un compte d'employé supprimé ne peut pas être réactivé.");
    db.update("update compte set statut=? where id_compte=?", statut, id);
    sessions.closeAll(id);
    return Map.of("message", "Statut mis a jour.");
  }

  @PostMapping("/employes")
  @Transactional
  public Map<String, Object> createEmployee(@RequestHeader("Authorization") String h,
      @RequestBody Map<String, Object> body) {
    var u = sessions.requirePermission(h, "users.manage");
    String email = Util.text(body, "email").toLowerCase();
    String password = Util.text(body, "mot_de_passe");
    if (email.isEmpty() || password.length() < 8 || password.chars().noneMatch(Character::isDigit))
      throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
          "E-mail et mot de passe requis : 8 caracteres minimum, avec un chiffre.");
    if (Boolean.TRUE.equals(db.queryForObject("""
        select exists(select 1 from compte where lower(email)=?)
        """, Boolean.class, email)))
      throw new ResponseStatusException(HttpStatus.CONFLICT,
          "Cette adresse e-mail est déjà associée à un compte.");
    db.queryForObject("select set_config('aurel.id_compte', ?, true)",
        String.class, Integer.toString(u.compte()));
    int account = db.queryForObject("""
        insert into compte(email,mot_de_passe,email_verifie,statut)
        values(?,?,true,'actif') returning id_compte
        """, Integer.class, email, bcrypt.encode(password));
    int employee = db.queryForObject("""
        insert into employe(id_compte,id_role,id_hotel,nom,prenom,telephone,date_embauche)
        values(?,?,?,?,?,?,coalesce(?::date,current_date)) returning id_employe
        """, Integer.class, account, Util.number(body, "id_role"),
        Util.number(body, "id_hotel"), Util.text(body, "nom"),
        Util.text(body, "prenom"), Util.text(body, "telephone"),
        body.get("date_embauche"));
    db.update("insert into employe_compte(id_employe,id_compte,principal) values(?,?,true)",
        employee, account);
    return db.queryForMap("""
        select e.*,c.email,c.statut,r.code_role
        from employe e
        join employe_compte ec on ec.id_employe=e.id_employe
        join compte c on c.id_compte=ec.id_compte
        join role r on r.id_role=e.id_role
        where e.id_employe=?""", employee);
  }

  @PutMapping("/employes/{id}")
  @Transactional
  public Map<String, Object> updateEmployee(@RequestHeader("Authorization") String h,
      @PathVariable int id, @RequestBody Map<String, Object> body) {
    var u = sessions.requirePermission(h, "users.manage");
    if (sessions.isDeletedEmployee(id))
      throw new ResponseStatusException(HttpStatus.CONFLICT,
          "Un employé supprimé ne peut pas être modifié ou réactivé.");
    db.queryForObject("select set_config('aurel.id_compte', ?, true)",
        String.class, Integer.toString(u.compte()));
    List<Integer> accounts = db.queryForList(
        "select id_compte from employe_compte where id_employe=?",
        Integer.class, id);
    if (accounts.isEmpty())
      throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Employé introuvable.");
    if (body.containsKey("nom"))
      db.update("update employe set nom=? where id_employe=?", Util.text(body, "nom"), id);
    if (body.containsKey("prenom"))
      db.update("update employe set prenom=? where id_employe=?", Util.text(body, "prenom"), id);
    if (body.containsKey("telephone"))
      db.update("update employe set telephone=? where id_employe=?", Util.text(body, "telephone"), id);
    if (body.containsKey("id_role"))
      db.update("update employe set id_role=? where id_employe=?", Util.number(body, "id_role"), id);
    if (body.containsKey("date_embauche"))
      db.update("update employe set date_embauche=?::date where id_employe=?", Util.text(body, "date_embauche"), id);
    if (body.containsKey("statut")) {
      String statut = Util.text(body, "statut");
      if (!List.of("actif", "bloque", "desactive").contains(statut))
        throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Statut de compte invalide.");
      if (!statut.equals("actif") && accounts.contains(u.compte()))
        throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Impossible de bloquer votre propre compte.");
      db.update("""
          update compte c set statut=?
          from employe_compte ec where ec.id_compte=c.id_compte and ec.id_employe=?""",
          statut, id);
      if (!statut.equals("actif"))
        accounts.forEach(sessions::closeAll);
      if (mail != null) {
        for (Integer accId : accounts) {
          db.queryForList("select email from compte where id_compte=?", String.class, accId)
              .stream().findFirst().ifPresent(em -> mail.sendAccountStatusChanged(em, statut));
        }
      }
    }
    return db.queryForMap("""
        select e.*,c.email,c.statut,r.code_role
        from employe e
        join employe_compte ec on ec.id_employe=e.id_employe
        join compte c on c.id_compte=ec.id_compte
        join role r on r.id_role=e.id_role
        where e.id_employe=?""", id);
  }

  private static String json(Map<String, Object> body) {
    try { return new com.fasterxml.jackson.databind.ObjectMapper().writeValueAsString(body); }
    catch (Exception e) { throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Donnees invalides."); }
  }

  private Map<String, Object> tariff(int category, int season) {
    return db.queryForMap("""
        select t.id_categorie,t.id_saison,c.libelle as categorie,
               s.libelle as saison,s.date_debut,s.date_fin,t.prix_nuit
        from tarifer t
        join categorie_chambre c using (id_categorie)
        join saison s using (id_saison)
        where t.id_categorie=? and t.id_saison=?
        """, category, season);
  }

  private void requireVisibleCategory(int category) {
    boolean visible = Boolean.TRUE.equals(db.queryForObject("""
        select exists(select 1 from categorie_chambre c where c.id_categorie=? and
        """ + DemoFilters.category("c") + ")",
        Boolean.class, category));
    if (!visible) throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Catégorie de chambre introuvable.");
  }

  private void requireSpaService(int service) {
    boolean visible = Boolean.TRUE.equals(db.queryForObject("""
        select exists(select 1 from service where id_service=? and type_service='spa')
        """, Boolean.class, service));
    if (!visible) throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Prestation SPA introuvable.");
  }

  private void requireVisibleRow(String name, int id) {
    String sql = switch (name) {
      case "categorie_chambre" -> "select exists(select 1 from categorie_chambre c where c.id_categorie=? and " + DemoFilters.category("c") + ")";
      case "chambre" -> "select exists(select 1 from chambre ch join categorie_chambre c using(id_categorie) where ch.num_chambre=? and " + DemoFilters.category("c") + ")";
      case "service" -> "select exists(select 1 from service s where s.id_service=? and " + DemoFilters.service("s") + ")";
      case "spa_parametre" -> "select exists(select 1 from spa_parametre p join service s using(id_service) where p.id_service=? and s.type_service='spa')";
      case "forfait" -> "select exists(select 1 from forfait f where f.id_forfait=? and " + DemoFilters.packageName("f") + ")";
      case "offre" -> "select exists(select 1 from offre o where o.id_offre=? and " + DemoFilters.offer("o") + ")";
      case "client" -> "select exists(select 1 from client cl where cl.id_client=? and " + DemoFilters.client("cl") + ")";
      default -> null;
    };
    if (sql != null && !Boolean.TRUE.equals(db.queryForObject(sql, Boolean.class, id)))
      throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Enregistrement introuvable.");
  }

  private void rejectDemoInput(String name, Map<String, Object> body) {
    String value = switch (name) {
      case "categorie_chambre", "service", "forfait" -> String.valueOf(body.getOrDefault("libelle", ""));
      case "offre" -> String.valueOf(body.getOrDefault("code_offre", "")) + " "
          + body.getOrDefault("titre", "");
      case "client" -> String.valueOf(body.getOrDefault("email", ""));
      default -> "";
    };
    String normalized = value.toLowerCase(Locale.ROOT);
    if (normalized.contains("[démo]") || normalized.startsWith("démo") || normalized.startsWith("demo")
        || normalized.contains("demo-seed") || normalized.contains("@demo.maison-aurel.test")
        || normalized.matches(".*demo\\.client\\d+@maison-aurel\\.test.*"))
      throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Les données de démonstration ne sont pas autorisées.");
  }
}
