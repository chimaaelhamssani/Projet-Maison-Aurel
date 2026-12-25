package ma.aurel;

import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.*;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

/** Chambres, reservations, sejours, consommations, factures, paiements et statistiques. */
@RestController
@RequestMapping("/api")
public class HotelController {
  private static final long MAX_STAY_NIGHTS = 30;
  private final JdbcTemplate db;
  private final Sessions sessions;
  private final PaiementGateway paiementGateway;
  private final MailService mail;
  private final CatalogCache cache;
  public HotelController(JdbcTemplate db, Sessions sessions, PaiementGateway paiementGateway) {
    this(db, sessions, paiementGateway, null, null);
  }
  public HotelController(JdbcTemplate db, Sessions sessions, PaiementGateway paiementGateway, MailService mail) {
    this(db, sessions, paiementGateway, mail, null);
  }
  @Autowired
  public HotelController(JdbcTemplate db, Sessions sessions, PaiementGateway paiementGateway,
      MailService mail, CatalogCache cache) {
    this.db = db;
    this.sessions = sessions;
    this.paiementGateway = paiementGateway;
    this.mail = mail;
    this.cache = cache;
  }

  private <T> T cached(String key, java.util.function.Supplier<T> loader) {
    return cache == null ? loader.get() : cache.get(key, loader);
  }

  // ---------- public ----------
  @GetMapping("/configuration")
  public Map<String, Object> configuration() {
    return cached("configuration", () -> {
      Map<String, Object> config = new HashMap<>(db.queryForMap("""
          select nom,adresse,ville,telephone,email,taxe_sejour,taux_tva,taux_acompte,
                 points_par_euro,seuil_fidelite_argent,seuil_fidelite_or,
                 delai_annulation_heures,delai_remboursement_hotel_jours,
                 horaires,devise,heure_arrivee::text as heure_arrivee,
                 heure_depart::text as heure_depart,instagram_url,facebook_url,linkedin_url,
                  hero_video_url,hero_poster_url,hero_audio_url
          from hotel order by id_hotel limit 1
          """));
      return config;
    });
  }

  @PutMapping("/admin/configuration")
  @Transactional
  public Map<String, Object> updateConfiguration(@RequestHeader("Authorization") String h,
      @RequestBody Map<String, Object> body) {
    var u = sessions.requirePermission(h, "users.manage");
    Map<String, String> allowed = Map.ofEntries(
        Map.entry("nom", "nom"), Map.entry("adresse", "adresse"),
        Map.entry("ville", "ville"), Map.entry("telephone", "telephone"),
        Map.entry("email", "email"), Map.entry("horaires", "horaires"),
        Map.entry("devise", "devise"), Map.entry("heure_arrivee", "heure_arrivee"),
        Map.entry("heure_depart", "heure_depart"), Map.entry("instagram_url", "instagram_url"),
        Map.entry("facebook_url", "facebook_url"), Map.entry("linkedin_url", "linkedin_url"),
        Map.entry("hero_video_url", "hero_video_url"), Map.entry("hero_poster_url", "hero_poster_url"),
        Map.entry("hero_audio_url", "hero_audio_url"));
    List<String> sets = new ArrayList<>();
    List<Object> args = new ArrayList<>();
    for (var entry : allowed.entrySet()) {
      if (body.containsKey(entry.getKey())) {
        boolean time = entry.getKey().equals("heure_arrivee") || entry.getKey().equals("heure_depart");
        sets.add(entry.getValue() + (time ? "=?::time" : "=?"));
        args.add(Util.text(body, entry.getKey()));
      }
    }
    if (sets.isEmpty())
      throw bad("Aucune configuration modifiable.");
    db.queryForObject("select set_config('aurel.id_compte', ?, true)",
        String.class, Integer.toString(u.compte()));
    args.add(1);
    db.update("update hotel set " + String.join(",", sets) + " where id_hotel=?", args.toArray());
    if (cache != null) cache.evictAll();
    return configuration();
  }

  @GetMapping("/categories")
  public List<Map<String, Object>> categories() {
    return cached("categories", () -> {
      var categories = db.queryForList("""
          select c.id_categorie,c.id_hotel,c.libelle,c.description,c.capacite,c.superficie,
                 c.type_lit,c.prix_base,c.image,c.image_url
          from categorie_chambre c where """ + DemoFilters.category("c") + " order by c.libelle");
      var equipment = db.queryForList("""
          select ce.id_categorie, e.libelle, e.type_equipement, ce.quantite
          from equiper ce join equipement e using (id_equipement)
          order by ce.id_categorie, e.libelle""");
      var byCategory = new HashMap<Integer, List<Map<String, Object>>>();
      for (var item : equipment) {
        int categoryId = ((Number) item.get("id_categorie")).intValue();
        byCategory.computeIfAbsent(categoryId, ignored -> new ArrayList<>()).add(Map.of(
            "libelle", item.get("libelle"),
            "type_equipement", item.get("type_equipement"),
            "quantite", item.get("quantite")));
      }
      for (var category : categories) {
        int categoryId = ((Number) category.get("id_categorie")).intValue();
        category.put("equipements", byCategory.getOrDefault(categoryId, List.of()));
      }
      return categories;
    });
  }

  @GetMapping("/services")
  public List<Map<String, Object>> services() {
    return cached("services", () -> db.queryForList("""
        select s.id_service,s.id_hotel,s.libelle,s.type_service,
               case when s.type_service='spa' and coalesce(p.est_exemple,true)
                    then null::numeric else s.prix_unitaire end as prix_unitaire,
               s.disponible,s.image_url
        from service s
        left join spa_parametre p using(id_service)
        where s.disponible and """ + DemoFilters.service("s") + " order by s.libelle"));
  }

  @GetMapping("/laundry/catalogue")
  public List<Map<String, Object>> laundryCatalogue() {
    return cached("laundry-catalogue", () -> db.queryForList("""
        select a.id_article,a.code,a.libelle,'Catalogue'::text as categorie,null::text as details,
               s.id_service,s.libelle as prestation,t.prix,t.express_supplement
        from article_lavage a
        left join tarif_lavage t on t.id_article=a.id_article
        left join service s on s.id_service=t.id_service and s.disponible
          and s.type_service='blanchisserie'
          and """ + DemoFilters.service("s") + """
        where a.actif
        order by a.libelle,s.libelle
        """));
  }

  @GetMapping("/evenements")
  public List<Map<String, Object>> events() {
    return cached("evenements", () -> db.queryForList("""
        select id_evenement,titre,date_debut::text as date_evenement,
               description,image_url,titre as image_alt
        from evenement
        where actif and date_debut >= current_date
          and coalesce(description,'') not ilike '%fictif%'
          and coalesce(description,'') not ilike '%démonstration%'
        order by date_debut,titre
        """));
  }

  @GetMapping("/faq")
  public List<Map<String, Object>> faq() {
    return cached("faq", () -> {
      Map<String, Object> settings = db.queryForMap("""
          select heure_arrivee::text as heure_arrivee,heure_depart::text as heure_depart,
                 taux_acompte,delai_annulation_heures
          from hotel order by id_hotel limit 1
          """);
      String arrival = String.valueOf(settings.get("heure_arrivee")).substring(0, 5);
      String departure = String.valueOf(settings.get("heure_depart")).substring(0, 5);
      String deposit = new BigDecimal(settings.get("taux_acompte").toString())
          .stripTrailingZeros().toPlainString();
      String cancellationHours = settings.get("delai_annulation_heures").toString();
      List<Map<String, Object>> rows = db.queryForList("""
          select id_faq,question,reponse,categorie,ordre_affichage as ordre
          from faq where actif order by ordre_affichage,id_faq
          """);
      for (Map<String, Object> row : rows) {
        String answer = row.get("reponse").toString()
            .replace("{{heure_arrivee}}", arrival)
            .replace("{{heure_depart}}", departure)
            .replace("{{taux_acompte}}", deposit)
            .replace("{{delai_annulation_heures}}", cancellationHours);
        row.put("reponse", answer);
      }
      return rows;
    });
  }

  @GetMapping("/forfaits")
  public List<Map<String, Object>> packages() {
    return cached("forfaits", () -> {
      var packages = db.queryForList("select f.id_forfait,f.libelle,f.description,f.prix from forfait f where "
          + DemoFilters.packageName("f") + " order by f.libelle");
      var includedServices = db.queryForList("""
          select cp.id_forfait,s.id_service,s.libelle,s.type_service,s.prix_unitaire,
                 s.disponible,cp.quantite_incluse
          from comprendre cp join forfait f using(id_forfait)
          join service s using(id_service)
          where """ + DemoFilters.packageName("f") + " and " + DemoFilters.service("s") + """
          order by cp.id_forfait,s.libelle
          """);
      var byPackage = new HashMap<Integer, List<Map<String, Object>>>();
      for (var service : includedServices) {
        int packageId = ((Number) service.get("id_forfait")).intValue();
        byPackage.computeIfAbsent(packageId, ignored -> new ArrayList<>()).add(Map.of(
            "id_service", service.get("id_service"),
            "libelle", service.get("libelle"),
            "type_service", service.get("type_service"),
            "prix_unitaire", service.get("prix_unitaire"),
            "disponible", service.get("disponible"),
            "quantite_incluse", service.get("quantite_incluse")));
      }
      for (var item : packages) {
        int packageId = ((Number) item.get("id_forfait")).intValue();
        item.put("services", byPackage.getOrDefault(packageId, List.of()));
      }
      return packages;
    });
  }

  @GetMapping("/offres")
  public List<Map<String, Object>> offers() {
    return cached("offres", () -> db.queryForList("""
        select id_offre,code_offre,titre,description,taux_remise,date_debut,date_fin,
               nuits_minimum,points_requis,image
        from offre
        where current_date between date_debut and date_fin
        order by titre,code_offre"""));
  }

  @GetMapping("/client/offres-actives")
  public List<Map<String, Object>> activeClientOffers(@RequestHeader("Authorization") String header) {
    var user = sessions.require(header, "client");
    if (user.client() == null)
      throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Profil client introuvable.");
    return db.queryForList("""
        select o.id_offre,o.code_offre,o.titre,o.description,o.taux_remise,
               o.date_debut,o.date_fin,o.nuits_minimum,o.points_requis,o.image,
               o.image_url,f.points as points_client
        from offre o
        join v_fidelite_client f on f.id_client=?
        where current_date between o.date_debut and o.date_fin
        order by o.titre,o.code_offre
        """, user.client());
  }

  @GetMapping("/client/offres/{key}")
  public Map<String, Object> clientOffer(@RequestHeader("Authorization") String header,
      @PathVariable String key) {
    var user = sessions.require(header, "client");
    if (user.client() == null)
      throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Profil client introuvable.");
    String value = key == null ? "" : key.trim();
    boolean numeric = value.matches("\\d{1,9}");
    List<Map<String, Object>> rows = db.queryForList("""
        select o.id_offre,o.id_hotel,o.code_offre,o.titre,o.description,o.taux_remise,
               o.date_debut,o.date_fin,o.image,o.nuits_minimum,o.points_requis,
               o.image_url,o.type_offre,coalesce(f.points,0) as points_client
        from offre o
        left join v_fidelite_client f on f.id_client=?
        where current_date between o.date_debut and o.date_fin
          and """ + DemoFilters.offer("o") + """
          and (lower(o.code_offre)=lower(?) or (o.id_offre=? and ?))
        limit 1
        """, user.client(), value, numeric ? Integer.parseInt(value) : -1, numeric);
    if (rows.isEmpty())
      throw new ResponseStatusException(HttpStatus.NOT_FOUND,
          "Cette offre n'est plus active ou n'est pas accessible à votre compte.");
    return rows.get(0);
  }

  @GetMapping("/client/offres-fidelite")
  public List<Map<String, Object>> clientLoyaltyOffers(@RequestHeader("Authorization") String header) {
    var user = sessions.require(header, "client");
    if (user.client() == null)
      throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Profil client introuvable.");
    return db.queryForList("""
        select o.id_offre,o.code_offre,o.titre,o.description,o.taux_remise,
               o.date_debut,o.date_fin,o.nuits_minimum,o.points_requis,o.image,
               f.points as points_client
        from offre o
        join v_fidelite_client f on f.id_client=?
        join client c on c.id_client=f.id_client
        where current_date between o.date_debut and o.date_fin
          and o.points_requis>0
          and """ + DemoFilters.offer("o") + " and " + DemoFilters.client("c") + """
        order by o.points_requis,o.titre,o.code_offre
        """, user.client());
  }

  @GetMapping("/offres-eligibles")
  public List<Map<String, Object>> eligibleOffers(
      @RequestHeader(value = "Authorization", required = false) String header,
      @RequestParam int categorie, @RequestParam String arrivee, @RequestParam String depart) {
    LocalDate arrival = date(arrivee), departure = date(depart);
    validateStayPeriod(arrival, departure, true);
    if (header == null || header.isBlank()) {
      return db.queryForList("""
          select o.id_offre,o.code_offre,o.titre,o.description,o.taux_remise,
                 o.date_debut,o.date_fin,o.nuits_minimum,o.points_requis,o.image
          from offre o join categorie_chambre c using (id_hotel)
          where c.id_categorie=? and """ + DemoFilters.category("c") + """
            and o.points_requis=0
            and current_date between o.date_debut and o.date_fin
            and ? >= o.date_debut and ? - 1 <= o.date_fin
            and ? - ? >= o.nuits_minimum
            and (upper(o.code_offre) not in ('FIDELITE_4000','SUITE27')
                 or c.libelle ilike '%suite%')
          order by o.titre,o.code_offre
          """, categorie, arrival, departure, departure, arrival);
    }
    var user = sessions.require(header, "client");
    if (user.client() == null) throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Profil client introuvable.");
    return db.queryForList("""
        select eligible.id_offre,eligible.id_hotel,eligible.code_offre,eligible.titre,
               eligible.description,eligible.taux_remise,eligible.date_debut,eligible.date_fin,
               eligible.image,eligible.nuits_minimum,eligible.points_requis,
               eligible.image_url,eligible.type_offre
        from f_offres_eligibles(?,?,?,?) eligible
        where (upper(eligible.code_offre) not in ('FIDELITE_4000','SUITE27')
               or exists(select 1 from categorie_chambre c
                         where c.id_categorie=? and c.libelle ilike '%suite%'))
        order by eligible.titre,eligible.code_offre
        """, user.client(), categorie, arrival, departure, categorie);
  }

  @GetMapping("/disponibilites")
  public List<Map<String, Object>> free(@RequestParam String arrivee, @RequestParam String depart,
      @RequestParam(defaultValue = "1") int personnes,
      @RequestParam(required = false) Integer reservation,
      @RequestHeader(value = "Authorization", required = false) String header) {
    LocalDate a = date(arrivee), d = date(depart);
    if (reservation == null) validateStayPeriod(a, d, true);
    else if (!d.isAfter(a)) throw bad("Le depart doit etre apres l'arrivee.");
    if (reservation != null) {
      sessions.requirePermission(header, "frontdesk.manage");
      var rows = db.queryForList("""
          select r.num_reservation,r.id_categorie,r.date_arrivee,r.date_depart,
                 r.nb_adultes,r.nb_enfants
          from reservation r where r.num_reservation=? and r.statut='confirmee'
            and r.num_chambre is null and
          """ + DemoFilters.reservation("r"), reservation);
      if (rows.isEmpty())
        throw new ResponseStatusException(HttpStatus.CONFLICT, "Réservation non confirmée ou déjà affectée.");
      Map<String, Object> target = rows.get(0);
      if (!a.toString().equals(String.valueOf(target.get("date_arrivee")))
          || !d.toString().equals(String.valueOf(target.get("date_depart"))))
        throw bad("Les dates doivent correspondre à la réservation.");
      return checkinRooms(reservation, target, false);
    }
    return db.queryForList("""
        select * from f_chambres_disponibles(?,?,?)
        where categorie not ilike '%[DÉMO]%'
        """, a, d, personnes);
  }

  private List<Map<String, Object>> checkinRooms(int reservation, Map<String, Object> target,
      boolean lockRooms) {
    int category = ((Number) target.get("id_categorie")).intValue();
    int guests = ((Number) target.get("nb_adultes")).intValue()
        + ((Number) target.get("nb_enfants")).intValue();
    LocalDate arrival = LocalDate.parse(target.get("date_arrivee").toString());
    LocalDate departure = LocalDate.parse(target.get("date_depart").toString());
    String lock = lockRooms ? " for update of ch" : "";
    return db.queryForList("""
        select ch.num_chambre,ch.etage,c.libelle as categorie,c.capacite
        from chambre ch join categorie_chambre c using(id_categorie)
        where ch.id_categorie=? and ch.etat='prete' and c.capacite>=?
          and """ + DemoFilters.category("c") + """
          and (
            select coalesce(sum(coalesce(active.nb_chambres,1)),0) from reservation active
            where active.id_categorie=c.id_categorie
              and active.num_reservation<>?
              and active.statut in ('en_attente','confirmee','en_cours')
              and active.date_arrivee < ? and active.date_depart > ?
              and """ + DemoFilters.reservation("active") + """
          ) < (
            select count(*) from chambre usable
            where usable.id_categorie=c.id_categorie
              and usable.etat in ('prete','occupee')
          )
          and not exists(
            select 1 from reservation assigned
            where assigned.num_chambre=ch.num_chambre
              and assigned.num_reservation<>?
              and assigned.statut in ('en_attente','confirmee','en_cours')
              and assigned.date_arrivee < ? and assigned.date_depart > ?
              and """ + DemoFilters.reservation("assigned") + """
          )
        order by ch.num_chambre
        """ + lock, category, guests, reservation, departure, arrival,
        reservation, departure, arrival);
  }

  @PostMapping("/checkin/{id}")
  @Transactional
  public Map<String, Object> checkin(@RequestHeader("Authorization") String h,
      @PathVariable int id, @RequestBody Map<String, Object> body) {
    var u = sessions.requirePermission(h, "frontdesk.manage");
    int room = Util.number(body, "num_chambre");
    db.queryForObject("select set_config('aurel.id_compte', ?, true)",
        String.class, Integer.toString(u.compte()));
    var rows = db.queryForList("""
        select r.* from reservation r
        where r.num_reservation=? and r.statut='confirmee' and r.num_chambre is null
          and """ + DemoFilters.reservation("r"), id);
    if (rows.isEmpty())
      throw new ResponseStatusException(HttpStatus.CONFLICT,
          "Réservation non confirmée ou déjà affectée.");
    try {
      db.queryForMap("""
          update reservation r set num_chambre=?,id_employe=?
          where r.num_reservation=? and r.statut='confirmee' and r.num_chambre is null
            and """ + DemoFilters.reservation("r") + " returning r.*",
          room, u.employe(), id);
      return db.queryForMap("""
          insert into sejour(num_reservation,id_employe_arrivee)
          values(?,?) returning *
          """, id, u.employe());
    } catch (DataIntegrityViolationException e) {
      String detail = e.getMostSpecificCause().getMessage();
      throw new ResponseStatusException(HttpStatus.CONFLICT,
          detail == null ? "Check-in impossible." : detail, e);
    }
  }

  @PostMapping("/checkout/{id}")
  @Transactional
  public Map<String, Object> checkout(@RequestHeader("Authorization") String h,
      @PathVariable int id) {
    var u = sessions.requirePermission(h, "frontdesk.manage");
    db.queryForObject("select set_config('aurel.id_compte', ?, true)",
        String.class, Integer.toString(u.compte()));
    var rows = db.queryForList("""
        select s.* from sejour s join reservation r using(num_reservation)
        where s.num_sejour=? and s.date_checkout is null
          and """ + DemoFilters.reservation("r"), id);
    if (rows.isEmpty())
      throw new ResponseStatusException(HttpStatus.CONFLICT,
          "Séjour introuvable ou déjà clôturé.");
    try {
      db.queryForMap("""
          update sejour set date_checkout=now(),id_employe_depart=?
          where num_sejour=? and date_checkout is null returning *
          """, u.employe(), id);
      return db.queryForMap("select * from f_generer_facture(?)", id);
    } catch (DataIntegrityViolationException e) {
      String detail = e.getMostSpecificCause().getMessage();
      throw new ResponseStatusException(HttpStatus.CONFLICT,
          detail == null ? "Check-out impossible." : detail, e);
    }
  }

  // ---------- reservations ----------
  @GetMapping("/reservations")
  public List<Map<String, Object>> reservations(@RequestHeader("Authorization") String h) {
    var u = sessions.require(h, "client", "admin", "reception", "reservation", "dg", "operations", "finance");
    if (u.role().equals("client"))
      return db.queryForList("select r.*,o.code_offre from reservation r "
          + "left join offre o using(id_offre) where r.id_client=? and "
          + DemoFilters.reservation("r") + " order by r.date_arrivee desc", u.client());
    sessions.requireAnyPermission(h, "bookings.view", "users.manage");
    return db.queryForList("select r.*,c.nom,c.prenom,o.code_offre from reservation r "
        + "join client c using(id_client) left join offre o using(id_offre) where "
        + DemoFilters.reservation("r") + " order by r.date_arrivee desc");
  }

  @PostMapping("/reservations")
  @Transactional
  public Map<String, Object> book(@RequestHeader("Authorization") String h, @RequestBody Map<String, Object> b) {
    var u = sessions.require(h, "client", "admin", "reception", "reservation");
    boolean client = u.role().equals("client");
    if (!client) sessions.requirePermission(h, "bookings.manage");
    int category = Util.number(b, "id_categorie");
    if (client && u.client() == null)
      throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Profil client introuvable.");
    if (!Boolean.TRUE.equals(db.queryForObject("""
        select exists(select 1 from categorie_chambre c where c.id_categorie=? and
        """ + DemoFilters.category("c") + ")",
        Boolean.class, category)))
      throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Categorie de chambre introuvable.");
    int adults = Util.number(b, "nb_adultes");
    int children = b.get("nb_enfants") == null ? 0 : Util.number(b, "nb_enfants");
    int rooms = b.get("nb_chambres") == null ? 1 : Util.number(b, "nb_chambres");
    validateGuests(category, adults, children, rooms);
    int clientId = client ? u.client() : Util.number(b, "id_client");
    if (!Boolean.TRUE.equals(db.queryForObject("select exists(select 1 from client cl where cl.id_client=? and "
        + DemoFilters.client("cl") + ")", Boolean.class, clientId)))
      throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Client introuvable.");
    db.queryForObject("select set_config('aurel.id_compte', ?, true)",
        String.class, Integer.toString(u.compte()));
    LocalDate a = date(Util.text(b, "date_arrivee")), d = date(Util.text(b, "date_depart"));
    validateStayPeriod(a, d, true);
    Integer packageId = b.get("id_forfait") == null ? null : Util.number(b, "id_forfait");
    if (packageId != null && !Boolean.TRUE.equals(db.queryForObject("""
        select exists(select 1 from forfait f join categorie_chambre c on c.id_hotel=f.id_hotel
        where f.id_forfait=? and c.id_categorie=? and
        """ + DemoFilters.packageName("f") + ")",
        Boolean.class, packageId, category)))
      throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Forfait indisponible.");
    Integer offerId = b.get("id_offre") == null ? null : Util.number(b, "id_offre");
    if (b.get("code_offre") != null) {
      offerId = db.queryForList("select o.id_offre from offre o where lower(o.code_offre)=lower(?) and "
              + "current_date between o.date_debut and o.date_fin",
          Integer.class, b.get("code_offre").toString()).stream().findFirst()
          .orElseThrow(() -> bad("Code offre inconnu."));
    }
    if (offerId != null && !Boolean.TRUE.equals(db.queryForObject("""
        select exists(select 1 from f_offres_eligibles(?,?,?,?) o
        where o.id_offre=?
          and (upper(o.code_offre) not in ('FIDELITE_4000','SUITE27')
               or exists(select 1 from categorie_chambre c
                         where c.id_categorie=? and c.libelle ilike '%suite%'))
        )""",
        Boolean.class, clientId, category, a, d, offerId, category)))
      throw bad("Offre inconnue ou non eligible pour ce client, cette chambre ou ces dates.");
    int available = availableRooms(category, a, d);
    if (available < rooms)
      throw new ResponseStatusException(HttpStatus.CONFLICT, "Seulement " + available + " chambre(s) disponible(s) pour cette categorie sur ces dates.");
    Map<String, Object> created = null;
    java.util.List<Integer> ids = new java.util.ArrayList<>();
    for (int i = 0; i < rooms; i++) {
      int adultsForRoom = (adults / rooms) + (i < (adults % rooms) ? 1 : 0);
      int childrenForRoom = (children / rooms) + (i < (children % rooms) ? 1 : 0);
      created = db.queryForMap("""
          insert into reservation(id_client,id_categorie,id_forfait,id_employe,id_offre,date_arrivee,date_depart,nb_adultes,nb_enfants,nb_chambres,statut,remarques)
          values(?,?,?,?,?,?,?,?,?,?,?,?) returning *""",
          clientId, category, packageId, u.employe(), offerId, a, d,
          adultsForRoom, childrenForRoom, 1, "en_attente", b.get("remarques"));
      ids.add(((Number) created.get("num_reservation")).intValue());
    }
    if (created == null) throw bad("Reservation invalide.");
    created = new java.util.LinkedHashMap<>(created);
    created.put("reservations_creees", ids);
    created.put("nb_chambres_demandees", rooms);
    if (mail != null && created.get("montant_prevu") instanceof BigDecimal planned) {
      final BigDecimal totalPlanned = planned.multiply(BigDecimal.valueOf(rooms));
      final int reservationNo = ((Number) created.get("num_reservation")).intValue();
      db.queryForList("""
          select cl.email, c.libelle, h.taux_acompte
          from client cl cross join categorie_chambre c join hotel h using(id_hotel)
          where cl.id_client=? and c.id_categorie=?""", clientId, category)
          .stream().findFirst().ifPresent(info -> {
            BigDecimal rate = (BigDecimal) info.get("taux_acompte");
            BigDecimal deposit = totalPlanned.multiply(rate).divide(BigDecimal.valueOf(100), 2, RoundingMode.HALF_UP);
            mail.sendReservationCreated(String.valueOf(info.get("email")),
                reservationNo,
                String.valueOf(info.get("libelle")), a.toString(), d.toString(), totalPlanned, deposit);
          });
    }
    return created;
  }

  @PutMapping("/reservations/{id}")
  @Transactional
  public Map<String, Object> modify(@RequestHeader("Authorization") String h, @PathVariable int id, @RequestBody Map<String, Object> b) {
    var u = sessions.require(h, "client", "admin", "reception", "reservation");
    if (!u.role().equals("client")) sessions.requirePermission(h, "bookings.manage");
    var r = editable(h, id);
    int adults = Util.number(b, "nb_adultes");
    int children = b.get("nb_enfants") == null
        ? ((Number) r.get("nb_enfants")).intValue() : Util.number(b, "nb_enfants");
    int category = b.get("id_categorie") == null
        ? ((Number) r.get("id_categorie")).intValue() : Util.number(b, "id_categorie");
    if (!Boolean.TRUE.equals(db.queryForObject("""
        select exists(select 1 from categorie_chambre c where c.id_categorie=? and
        """ + DemoFilters.category("c") + ")",
        Boolean.class, category)))
      throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Categorie de chambre introuvable.");
    int rooms = b.get("nb_chambres") == null
        ? (((Number) r.getOrDefault("nb_chambres", 1)).intValue()) : Util.number(b, "nb_chambres");
    validateGuests(category, adults, children, rooms);
    LocalDate arrival = date(Util.text(b, "date_arrivee"));
    LocalDate departure = date(Util.text(b, "date_depart"));
    validateStayPeriod(arrival, departure, true);
    db.queryForObject("select set_config('aurel.id_compte', ?, true)",
        String.class, Integer.toString(u.compte()));
    var updated = db.queryForMap("update reservation r set date_arrivee=?, date_depart=?, id_categorie=?, nb_adultes=?, nb_enfants=?, nb_chambres=? "
        + "where r.num_reservation=? and " + DemoFilters.reservation("r") + " returning r.*",
        arrival, departure, category, adults, children, rooms, id);
    if (mail != null) {
      db.queryForList("select email from client where id_client=?", String.class, r.get("id_client"))
          .stream().findFirst().ifPresent(em ->
              mail.sendReservationModified(em, id, Util.text(b, "date_arrivee"), Util.text(b, "date_depart"), adults + children));
    }
    return updated;
  }

  private void validateGuests(int category, int adults, int children) {
    validateGuests(category, adults, children, 1);
  }

  private void validateGuests(int category, int adults, int children, int rooms) {
    if (adults < 1 || children < 0) throw bad("Indiquez un nombre d'adultes et d'enfants valide.");
    if (rooms < 1 || rooms > 4) throw bad("Vous pouvez reserver entre 1 et 4 chambres maximum.");
    if (adults < rooms) throw bad("Indiquez au moins 1 adulte par chambre.");
    Integer capacity = db.queryForObject("""
        select c.capacite from categorie_chambre c where c.id_categorie=? and
        """ + DemoFilters.category("c"), Integer.class, category);
    if (capacity == null)
      throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Categorie de chambre introuvable.");
    int total = adults + children;
    if (total > capacity * rooms)
      throw bad("Capacite depassee : " + (capacity * rooms) + " personnes maximum pour " + rooms + " chambre(s) de cette categorie.");
    int maxPerRoom = (int) Math.ceil((double) total / rooms);
    if (maxPerRoom > capacity)
      throw bad("Repartition invalide : une chambre depasserait la capacite de " + capacity + " personnes.");
  }

  private static void validateStayPeriod(LocalDate arrival, LocalDate departure, boolean rejectPastArrival) {
    if (rejectPastArrival && arrival.isBefore(LocalDate.now()))
      throw bad("La date d'arrivée ne peut pas être passée.");
    if (!departure.isAfter(arrival))
      throw bad("La date de départ doit être après la date d'arrivée.");
    if (ChronoUnit.DAYS.between(arrival, departure) > MAX_STAY_NIGHTS)
      throw bad("Un séjour ne peut pas dépasser 30 nuits.");
  }

  private int availableRooms(int category, LocalDate arrival, LocalDate departure) {
    Integer free = db.queryForObject("""
        with usable as (
          select count(*)::int as rooms
          from chambre ch
          where ch.id_categorie=? and ch.etat in ('prete','sale','occupee')
        ), used as (
          select coalesce(max(occupees),0)::int as rooms
          from (
            select sum(coalesce(r.nb_chambres,0))::int as occupees
            from generate_series(?::timestamp, (?::timestamp - interval '1 day'), interval '1 day') n(nuit)
            left join reservation r
              on r.id_categorie=?
             and r.statut in ('en_attente','confirmee','en_cours')
             and n.nuit::date >= r.date_arrivee
             and n.nuit::date < r.date_depart
            group by n.nuit
          ) q
        )
        select greatest((select rooms from usable) - (select rooms from used), 0)
        """, Integer.class, category, arrival, departure, category);
    return free == null ? 0 : free;
  }

  private Map<String, Object> editable(String h, int id) {
    var u = sessions.require(h);
    var rows = db.queryForList("select r.* from reservation r where r.num_reservation=? "
        + "and r.statut in ('en_attente','confirmee') and " + DemoFilters.reservation("r"), id);
    boolean clientOwns = u.role().equals("client") && !rows.isEmpty()
        && rows.get(0).get("id_client").equals(u.client());
    boolean staffCanEdit = !u.role().equals("client") && sessions.hasPermission(u, "bookings.manage");
    if (rows.isEmpty() || (!clientOwns && !staffCanEdit))
      throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Reservation introuvable ou non modifiable.");
    return rows.get(0);
  }

  private void own(Sessions.User u, int sejour) {
    boolean client = u.role().equals("client");
    String ownership = client ? " and r.id_client=?" : "";
    List<Object> args = new ArrayList<>();
    args.add(sejour);
    if (client) args.add(u.client());
    if (!Boolean.TRUE.equals(db.queryForObject("""
        select exists(select 1 from sejour s join reservation r using(num_reservation)
                      where s.num_sejour=? and
        """ + DemoFilters.reservation("r") + ownership + ")",
        Boolean.class, args.toArray())))
      throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Sejour introuvable.");
  }

  private static String complaintRole(String type) {
    return switch (type) {
      case "restaurant", "spa" -> "fnb";
      case "blanchisserie" -> "laundry";
      case "chambre", "proprete", "maintenance" -> "housekeeping";
      case "reception", "reservation", "facturation", "paiement" -> "reception";
      default -> "operations";
    };
  }

  private static List<String> complaintTypes(String role) {
    return switch (role) {
      case "fnb" -> List.of("restaurant", "spa");
      case "laundry" -> List.of("blanchisserie");
      case "housekeeping" -> List.of("chambre", "proprete", "maintenance");
      case "reception" -> List.of("reception", "reservation", "facturation", "paiement");
      default -> List.of();
    };
  }

  private static List<String> serviceTypes(String role) {
    return switch (role) {
      case "fnb" -> List.of("restaurant", "spa");
      case "laundry" -> List.of("blanchisserie");
      case "housekeeping" -> List.of("chambre");
      default -> List.of();
    };
  }

  private static LocalDate date(String s) {
    try { return LocalDate.parse(s); } catch (Exception e) { throw bad("Date invalide (AAAA-MM-JJ)."); }
  }
  private static ResponseStatusException bad(String m) { return new ResponseStatusException(HttpStatus.BAD_REQUEST, m); }

  @GetMapping("/reclamations")
  public List<Map<String, Object>> complaints(@RequestHeader("Authorization") String h) {
    var u = sessions.require(h);
    if (u.role().equals("client")) {
      return db.queryForList("""
          select r.*,
                 coalesce((select max(a.date_action) from journal_audit a
                           where a.entite='reclamation' and a.id_entite=r.id_reclamation::text),
                          r.date_reclamation) as derniere_maj,
                 (select a.details->>'message' from journal_audit a
                  where a.entite='reclamation' and a.id_entite=r.id_reclamation::text
                    and a.action='reclamation.reponse'
                  order by a.date_action desc,a.id_audit desc limit 1) as derniere_reponse
          from reclamation r
          where r.id_client=? and r.type_interaction in ('reclamation','remarque')
          order by r.date_reclamation desc
          """, u.client());
    }
    sessions.requirePermission(h, "requests.manage");
    if (List.of("admin", "dg", "operations").contains(u.role())) {
      return db.queryForList("""
          select r.*,c.nom,c.prenom,c.email as email_demandeur,
                 coalesce((select max(a.date_action) from journal_audit a
                           where a.entite='reclamation' and a.id_entite=r.id_reclamation::text),
                          r.date_reclamation) as derniere_maj,
                 (select a.details->>'message' from journal_audit a
                  where a.entite='reclamation' and a.id_entite=r.id_reclamation::text
                    and a.action='reclamation.reponse'
                  order by a.date_action desc,a.id_audit desc limit 1) as derniere_reponse,
                 coalesce(nullif(trim(concat_ws(' ',c.prenom,c.nom)),''),r.nom_contact,'Client') as demandeur
          from reclamation r left join client c using(id_client)
          where r.type_interaction in ('reclamation','remarque')
          order by r.date_reclamation desc
          """);
    }
    List<String> types = complaintTypes(u.role());
    if (types.isEmpty())
      throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Accès refusé pour votre rôle.");
    String placeholders = String.join(",", Collections.nCopies(types.size(), "?"));
    List<Object> args = new ArrayList<>();
    args.addAll(types);
    args.add(u.employe());
    String ownership = u.role().equals("reception")
        ? " and (r.id_employe=? or r.id_employe is null)" : " and r.id_employe=?";
    return db.queryForList("""
        select r.*,c.nom,c.prenom,c.email as email_demandeur,
               coalesce((select max(a.date_action) from journal_audit a
                         where a.entite='reclamation' and a.id_entite=r.id_reclamation::text),
                        r.date_reclamation) as derniere_maj,
               (select a.details->>'message' from journal_audit a
                where a.entite='reclamation' and a.id_entite=r.id_reclamation::text
                  and a.action='reclamation.reponse'
                order by a.date_action desc,a.id_audit desc limit 1) as derniere_reponse,
               coalesce(nullif(trim(concat_ws(' ',c.prenom,c.nom)),''),r.nom_contact,'Client') as demandeur
        from reclamation r left join client c using(id_client)
        where r.type_interaction in ('reclamation','remarque') and r.type_concerne in (
        """ + placeholders + ")" + ownership + " order by r.date_reclamation desc",
        args.toArray());
  }

  private void requireComplaintAccess(Sessions.User user, int id) {
    if (user.role().equals("client")) {
      Boolean allowed = db.queryForObject("""
          select exists(select 1 from reclamation
                        where id_reclamation=? and id_client=?
                          and type_interaction in ('reclamation','remarque'))
          """, Boolean.class, id, user.client());
      if (!Boolean.TRUE.equals(allowed))
        throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Demande introuvable.");
      return;
    }
    if (List.of("admin", "dg", "operations").contains(user.role())) {
      Boolean allowed = db.queryForObject("""
          select exists(select 1 from reclamation
                        where id_reclamation=?
                          and type_interaction in ('reclamation','remarque'))
          """, Boolean.class, id);
      if (!Boolean.TRUE.equals(allowed))
        throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Demande introuvable.");
      return;
    }
    List<String> types = complaintTypes(user.role());
    if (types.isEmpty())
      throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Demande introuvable.");
    String placeholders = String.join(",", Collections.nCopies(types.size(), "?"));
    String ownership = user.role().equals("reception")
        ? "(r.id_employe=? or r.id_employe is null)" : "r.id_employe=?";
    List<Object> args = new ArrayList<>(types);
    args.add(id);
    args.add(user.employe());
    Boolean allowed = db.queryForObject("""
        select exists(select 1 from reclamation r
                      where r.type_interaction in ('reclamation','remarque')
                        and r.type_concerne in (
        """ + placeholders + ") and r.id_reclamation=? and " + ownership + ")",
        Boolean.class, args.toArray());
    if (!Boolean.TRUE.equals(allowed))
      throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Demande introuvable.");
  }

  @GetMapping("/reclamations/{id}/historique")
  public List<Map<String, Object>> complaintHistory(
      @RequestHeader("Authorization") String h, @PathVariable int id) {
    var user = sessions.require(h);
    if (!user.role().equals("client"))
      sessions.requirePermission(h, "requests.manage");
    requireComplaintAccess(user, id);
    String privateFilter = user.role().equals("client")
        ? " and action <> 'reclamation.note_interne'" : "";
    return db.queryForList("""
        select date_action,
               case action
                 when 'reclamation.insert' then 'Demande reçue'
                 when 'reclamation.update' then 'Statut mis à jour'
                 when 'reclamation.reponse' then 'Réponse de l’équipe'
                 when 'reclamation.complement' then 'Complément envoyé'
                 when 'reclamation.note_interne' then 'Note interne'
                 else 'Mise à jour'
               end as libelle,
               details->>'ancien_statut' as ancien_statut,
               details->>'nouveau_statut' as nouveau_statut,
               details->>'message' as message
        from journal_audit
        where entite='reclamation' and id_entite=?
          and action in ('reclamation.insert','reclamation.update',
                         'reclamation.reponse','reclamation.complement',
                         'reclamation.note_interne')
        """ + privateFilter + " order by date_action,id_audit",
        Integer.toString(id));
  }

  @PostMapping("/reclamations")
  @Transactional
  public Map<String, Object> addComplaint(@RequestHeader("Authorization") String h,
      @RequestBody Map<String, Object> body) {
    var u = sessions.require(h, "client");
    if (u.client() == null)
      throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Profil client introuvable.");
    String type = Util.text(body, "type_concerne");
    if (!List.of("chambre", "proprete", "reception", "restaurant", "spa",
        "blanchisserie", "facturation", "paiement", "reservation",
        "maintenance", "personnel", "autre").contains(type))
      throw bad("Service concerné invalide.");
    String interaction = Util.text(body, "type_interaction");
    if (interaction.isEmpty()) interaction = "reclamation";
    if (!List.of("reclamation", "remarque").contains(interaction))
      throw bad("Type de demande invalide.");
    String subject = Util.text(body, "objet").trim();
    if (subject.length() > 120)
      throw bad("L'objet ne peut pas dépasser 120 caractères.");
    Integer reservation = body.get("num_reservation") == null
        ? null : Util.number(body, "num_reservation");
    if (reservation != null && !Boolean.TRUE.equals(db.queryForObject("""
        select exists(select 1 from reservation r where r.num_reservation=? and r.id_client=?
          and """ + DemoFilters.reservation("r") + ")",
        Boolean.class, reservation, u.client())))
      throw new ResponseStatusException(HttpStatus.NOT_FOUND,
          "Réservation introuvable dans votre compte.");
    String message = Util.text(body, "message").trim();
    if (!subject.isEmpty()) message = "Objet : " + subject + "\n\n" + message;
    if (reservation != null)
      message = "Réservation concernée : n° " + reservation + "\n\n" + message;
    if (message.isEmpty() || message.length() > 1500)
      throw bad("Message invalide.");
    Integer employee = db.queryForList("""
        select e.id_employe
        from employe e join role r using(id_role)
        join employe_compte ec on ec.id_employe=e.id_employe
        join compte c on c.id_compte=ec.id_compte
        where r.code_role=? and c.statut='actif'
        order by e.id_employe limit 1
        """, Integer.class, complaintRole(type)).stream().findFirst().orElse(null);
    db.queryForObject("select set_config('aurel.id_compte', ?, true)",
        String.class, Integer.toString(u.compte()));
    Map<String, Object> created = db.queryForMap("""
        insert into reclamation(id_client,id_employe,type_concerne,message,type_interaction)
        values(?,?,?,?,?) returning *
        """, u.client(), employee, type, message, interaction);
    return created;
  }

  @PostMapping("/reclamations/{id}/messages")
  @Transactional
  public Map<String, Object> addComplaintMessage(@RequestHeader("Authorization") String h,
      @PathVariable int id, @RequestBody Map<String, Object> body) {
    var user = sessions.require(h);
    String message = Util.text(body, "message").trim();
    if (message.isEmpty() || message.length() > 1500)
      throw bad("Le message doit contenir entre 1 et 1500 caractères.");
    requireComplaintAccess(user, id);
    String action;
    String visibility;
    if (user.role().equals("client")) {
      String status = db.queryForObject(
          "select statut from reclamation where id_reclamation=?", String.class, id);
      if ("resolue".equals(status))
        throw new ResponseStatusException(HttpStatus.CONFLICT,
            "Cette demande est résolue; le complément n'est plus disponible.");
      if (body.containsKey("visibilite") && !"client".equals(Util.text(body, "visibilite")))
        throw new ResponseStatusException(HttpStatus.FORBIDDEN,
            "Un client ne peut pas ajouter de note interne.");
      action = "reclamation.complement";
      visibility = "client";
    } else {
      sessions.requirePermission(h, "requests.manage");
      visibility = Util.text(body, "visibilite");
      if (!List.of("client", "interne").contains(visibility))
        throw bad("Choisissez une réponse visible par le client ou une note interne.");
      action = "interne".equals(visibility)
          ? "reclamation.note_interne" : "reclamation.reponse";
    }
    db.update("""
        insert into journal_audit(id_compte,action,entite,id_entite,details)
        values(?,?, 'reclamation', ?, jsonb_build_object('message',?,'visibilite',?))
        """, user.compte(), action, Integer.toString(id), message, visibility);
    return Map.of("message", "Mise à jour enregistrée.", "visibilite", visibility);
  }

  @PutMapping("/reclamations/{id}/statut")
  @Transactional
  public Map<String, Object> updateComplaintStatus(@RequestHeader("Authorization") String h,
      @PathVariable int id, @RequestBody Map<String, Object> body) {
    var u = sessions.require(h, "admin", "dg", "operations", "reception", "housekeeping", "laundry", "fnb");
    sessions.requirePermission(h, "requests.manage");
    String status = Util.text(body, "statut");
    if (!List.of("ouverte", "en_cours", "resolue").contains(status))
      throw bad("Statut de réclamation invalide.");
    requireComplaintAccess(u, id);
    String ownership = "";
    List<Object> args = new ArrayList<>();
    args.add(status);
    args.add(id);
    if (!List.of("admin", "dg", "operations").contains(u.role())) {
      ownership = u.role().equals("reception")
          ? " and (id_employe=? or id_employe is null)" : " and id_employe=?";
      args.add(u.employe());
    }
    db.queryForObject("select set_config('aurel.id_compte', ?, true)",
        String.class, Integer.toString(u.compte()));
    Map<String, Object> updated = db.queryForMap("""
        update reclamation set statut=? where id_reclamation=? 
        """ + ownership + " returning *", args.toArray());
    return updated;
  }

  @GetMapping("/avis")
  public List<Map<String, Object>> reviews(@RequestHeader("Authorization") String h) {
    var u = sessions.require(h, "client");
    return db.queryForList("""
        select a.* from avis a join sejour s using(num_sejour)
        join reservation r using(num_reservation)
        where r.id_client=? and """ + DemoFilters.reservation("r") + """
        order by a.date_avis desc,a.id_avis desc
        """, u.client());
  }

  @PostMapping("/avis")
  @Transactional
  public Map<String, Object> addReview(@RequestHeader("Authorization") String h,
      @RequestBody Map<String, Object> body) {
    var u = sessions.require(h, "client");
    int stay = Util.number(body, "num_sejour");
    int note = Util.number(body, "note");
    if (note < 1 || note > 5)
      throw bad("La note doit être comprise entre 1 et 5.");
    String comment = body.get("commentaire") == null
        ? "" : body.get("commentaire").toString().trim();
    if (comment.length() > 1500)
      throw bad("Commentaire trop long.");
    Boolean eligible = db.queryForObject("""
        select exists(
          select 1 from sejour s join reservation r using(num_reservation)
          where s.num_sejour=? and r.id_client=? and s.date_checkout is not null
            and """ + DemoFilters.reservation("r") + ")",
        Boolean.class, stay, u.client());
    if (!Boolean.TRUE.equals(eligible))
      throw new ResponseStatusException(HttpStatus.CONFLICT,
          "Avis disponible uniquement après un séjour terminé.");
    db.queryForObject("select set_config('aurel.id_compte', ?, true)",
        String.class, Integer.toString(u.compte()));
    try {
      return db.queryForMap("""
          insert into avis(num_sejour,note,commentaire)
          values(?,?,?) returning *
          """, stay, note, comment.isEmpty() ? null : comment);
    } catch (DuplicateKeyException e) {
      throw new ResponseStatusException(HttpStatus.CONFLICT,
          "Un avis existe déjà pour ce séjour.", e);
    }
  }

  @GetMapping("/sejours")
  public List<Map<String, Object>> stays(@RequestHeader("Authorization") String h) {
    var u = sessions.require(h);
    if (u.role().equals("client")) {
      return db.queryForList("""
          select v.*, s.date_checkout from v_note_sejour v
          join sejour s using(num_sejour)
          join reservation r on r.num_reservation=s.num_reservation
          where r.id_client=? and """ + DemoFilters.reservation("r") + """
          order by v.num_sejour desc""", u.client());
    }
    if (List.of("admin", "dg", "operations", "reception", "finance").contains(u.role()))
      return db.queryForList("""
          select v.*, s.date_checkout from v_note_sejour v
          join sejour s using(num_sejour)
          join reservation r on r.num_reservation=s.num_reservation
          where """ + DemoFilters.reservation("r") + """
          order by v.num_sejour""");
    if (List.of("fnb", "laundry", "housekeeping", "reservation").contains(u.role()))
      return db.queryForList("""
          select s.num_sejour,s.num_reservation,r.num_chambre,s.date_checkin
          from sejour s join reservation r using(num_reservation)
          where s.date_checkout is null and """ + DemoFilters.reservation("r") + """
          order by s.num_sejour""");
    throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Accès refusé pour votre rôle.");
  }

  @GetMapping("/factures")
  public List<Map<String, Object>> invoices(@RequestHeader("Authorization") String h) {
    var u = sessions.require(h);
    if (u.role().equals("client")) {
      return db.queryForList("""
          select f.*,v.deja_paye as paye,v.reste_a_payer
          from facture f join sejour s using(num_sejour)
          join reservation r using(num_reservation)
          join v_note_sejour v using(num_sejour)
          where r.id_client=? and """ + DemoFilters.reservation("r") + """
          order by f.date_emission desc
          """, u.client());
    }
    if (u.role().equals("reception"))
      sessions.requirePermission(h, "bookings.view");
    else
      sessions.requirePermission(h, "finance.view");
    return db.queryForList("""
        select f.*,v.deja_paye as paye,v.reste_a_payer
        from facture f join sejour s using(num_sejour)
        join reservation r using(num_reservation)
        join v_note_sejour v using(num_sejour)
        where """ + DemoFilters.reservation("r") + """
        order by f.date_emission desc
        """);
  }

  @GetMapping("/paiements")
  public List<Map<String, Object>> payments(@RequestHeader("Authorization") String h) {
    var u = sessions.require(h);
    if (u.role().equals("client")) {
      return db.queryForList("""
          select p.* from paiement p join reservation r using(num_reservation)
          where r.id_client=? and """ + DemoFilters.reservation("r") + """
          order by p.date_paiement desc
          """, u.client());
    }
    if (u.role().equals("reception"))
      sessions.requirePermission(h, "bookings.view");
    else
      sessions.requirePermission(h, "finance.view");
    return db.queryForList("""
        select p.* from paiement p join reservation r using(num_reservation)
        where """ + DemoFilters.reservation("r") + """
        order by p.date_paiement desc
        """);
  }

  @PostMapping("/paiements")
  @Transactional
  public Map<String, Object> addPayment(@RequestHeader("Authorization") String h,
      @RequestBody Map<String, Object> body) {
    var u = sessions.require(h, "admin", "reception", "finance", "dg");
    sessions.requireAnyPermission(h, "finance.view", "bookings.manage");
    int reservation = Util.number(body, "num_reservation");
    BigDecimal amount;
    try {
      amount = new BigDecimal(Util.text(body, "montant"));
    } catch (NumberFormatException e) {
      throw bad("Montant invalide.");
    }
    if (amount.signum() <= 0)
      throw bad("Le montant doit être positif.");
    String type = Util.text(body, "type_paiement");
    if (!List.of("acompte", "solde", "remboursement").contains(type))
      throw bad("Type de paiement invalide.");
    String mode = Util.text(body, "mode_paiement");
    if (!List.of("carte", "especes", "virement").contains(mode))
      throw bad("Mode de paiement invalide.");
    Integer origin = body.get("id_paiement_origine") == null
        ? null : Util.number(body, "id_paiement_origine");
    if ("remboursement".equals(type) && origin == null)
      throw bad("Le paiement d'origine est obligatoire pour un remboursement.");
    if (!"remboursement".equals(type) && origin != null)
      throw bad("Un paiement d'acompte ou de solde ne peut pas référencer un autre paiement.");
    db.queryForObject("select set_config('aurel.id_compte', ?, true)",
        String.class, Integer.toString(u.compte()));
    try {
      return db.queryForMap("""
          insert into paiement(num_reservation,id_employe,montant,type_paiement,
                               mode_paiement,id_paiement_origine)
          values(?,?,?,?,?,?) returning *
          """, reservation, u.employe(), amount, type, mode, origin);
    } catch (DataIntegrityViolationException e) {
      String detail = e.getMostSpecificCause().getMessage();
      throw new ResponseStatusException(HttpStatus.CONFLICT,
          detail == null ? "Paiement invalide." : detail, e);
    }
  }

  @PostMapping("/paiements/{id}/remboursement/terminer")
  @Transactional
  public Map<String, Object> completeRefund(@RequestHeader("Authorization") String h,
      @PathVariable int id) {
    var u = sessions.requirePermission(h, "finance.view");
    db.queryForObject("select set_config('aurel.id_compte', ?, true)",
        String.class, Integer.toString(u.compte()));
    Map<String, Object> updated = db.queryForMap("""
        update paiement set statut_remboursement='effectue',
          date_remboursement=now(),id_employe=?
        where id_paiement=? and type_paiement='remboursement'
          and statut_remboursement='a_traiter'
        returning *
        """, u.employe(), id);
    return updated;
  }

  @GetMapping("/stats/occupation")
  public List<Map<String, Object>> statsOccupation(@RequestHeader("Authorization") String h) {
    sessions.requirePermission(h, "stats.global");
    return db.queryForList("select * from v_taux_occupation_mensuel order by mois");
  }

  @GetMapping("/stats/mouvements")
  public List<Map<String, Object>> statsMovements(@RequestHeader("Authorization") String h) {
    sessions.requirePermission(h, "stats.global");
    return db.queryForList("select * from v_mouvements_jour order by date_mouvement");
  }

  @GetMapping("/stats/chambres")
  public List<Map<String, Object>> statsRooms(@RequestHeader("Authorization") String h) {
    sessions.requirePermission(h, "stats.global");
    return db.queryForList("select * from v_etat_chambres order by num_chambre");
  }

  @GetMapping("/stats/services")
  public List<Map<String, Object>> statsServices(@RequestHeader("Authorization") String h) {
    sessions.requirePermission(h, "stats.global");
    return db.queryForList("select * from v_ca_service order by libelle");
  }

  @GetMapping("/stats/fidelite")
  public List<Map<String, Object>> statsLoyalty(@RequestHeader("Authorization") String h) {
    var u = sessions.require(h);
    if (u.role().equals("client")) {
      return db.queryForList("""
          select f.* from v_fidelite_client f join client c using(id_client)
          where f.id_client=? and """ + DemoFilters.client("c") + """
          order by f.points desc
          """, u.client());
    }
    sessions.requirePermission(h, "stats.global");
    return db.queryForList("""
        select f.* from v_fidelite_client f join client c using(id_client)
        where """ + DemoFilters.client("c") + """
        order by f.points desc
        """);
  }

  @PostMapping("/sejours/{id}/prolonger")
  @Transactional
  public Map<String, Object> extendStay(@RequestHeader("Authorization") String h,
      @PathVariable int id, @RequestBody Map<String, Object> body) {
    var u = sessions.require(h, "client", "admin", "reception", "reservation");
    if (!u.role().equals("client"))
      sessions.requirePermission(h, "bookings.manage");
    if (u.role().equals("client") && u.client() == null)
      throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Profil client introuvable.");

    List<Object> args = new ArrayList<>();
    args.add(id);
    String ownership = "";
    if (u.role().equals("client")) {
      ownership = " and r.id_client=?";
      args.add(u.client());
    }
    var rows = db.queryForList("""
        select s.num_sejour,s.num_reservation,r.*
        from sejour s join reservation r using(num_reservation)
        where s.num_sejour=? and s.date_checkout is null
          and """ + DemoFilters.reservation("r") + ownership, args.toArray());
    if (rows.isEmpty())
      throw new ResponseStatusException(HttpStatus.NOT_FOUND,
          "Séjour actif introuvable ou non autorisé.");

    LocalDate currentDeparture = date(String.valueOf(rows.get(0).get("date_depart")));
    LocalDate requestedDeparture = date(Util.text(body, "date_depart"));
    if (!requestedDeparture.isAfter(currentDeparture))
      throw bad("La nouvelle date de départ doit être postérieure à la date actuelle.");
    LocalDate arrival = date(String.valueOf(rows.get(0).get("date_arrivee")));
    validateStayPeriod(arrival, requestedDeparture, false);
    db.queryForObject("select set_config('aurel.id_compte', ?, true)",
        String.class, Integer.toString(u.compte()));
    try {
      return db.queryForMap("""
          update reservation r set date_depart=?
          where r.num_reservation=? and r.statut='en_cours'
            and """ + DemoFilters.reservation("r") + " returning r.*",
          requestedDeparture, rows.get(0).get("num_reservation"));
    } catch (DataIntegrityViolationException e) {
      String detail = e.getMostSpecificCause().getMessage();
      throw new ResponseStatusException(HttpStatus.CONFLICT,
          detail == null ? "Prolongation impossible." : detail, e);
    }
  }


  @PostMapping("/consommations")
  @Transactional
  public Map<String, Object> addCharge(@RequestHeader("Authorization") String h, @RequestBody Map<String, Object> b) {
    var u = sessions.require(h, "client", "reception", "fnb", "laundry");
    if (!u.role().equals("client") && !sessions.hasPermission(u, "charges.add"))
      throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Permission requise pour ajouter une consommation.");
    db.queryForObject("select set_config('aurel.id_compte', ?, true)",
        String.class, Integer.toString(u.compte()));
    int sejour = Util.number(b, "num_sejour");
    own(u, sejour);
    if (List.of("fnb", "laundry").contains(u.role())) {
      List<String> types = serviceTypes(u.role());
      String placeholders = String.join(",", Collections.nCopies(types.size(), "?"));
      List<Object> args = new ArrayList<>();
      args.add(Util.number(b, "id_service"));
      args.addAll(types);
      String sql = "select count(*) from service where id_service=? and type_service in (" + placeholders + ")";
      if (db.queryForObject(sql, Integer.class, args.toArray()) == 0)
        throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Ce service ne relève pas de votre département.");
    }
    return db.queryForMap("insert into consommer(num_sejour,id_service,quantite) values(?,?,?) returning *",
        sejour, Util.number(b, "id_service"), Util.number(b, "quantite"));
  }

  @PostMapping("/consommations/{sejour}/statut")
  @Transactional
  public Map<String, Object> updateChargeStatus(@RequestHeader("Authorization") String h,
      @PathVariable int sejour, @RequestBody Map<String, Object> body) {
    var u = sessions.require(h, "reception", "fnb");
    sessions.requirePermission(h, "charges.add");
    own(u, sejour);
    String status = Util.text(body, "statut");
    if (!List.of("demandee", "en_cours", "livree", "annulee").contains(status))
      throw bad("Statut de consommation invalide.");
    int service = Util.number(body, "id_service");
    String reference = Util.text(body, "reference");
    db.queryForObject("select set_config('aurel.id_compte', ?, true)",
        String.class, Integer.toString(u.compte()));
    try {
      int updated = db.update("""
          update consommer set statut=? 
          where num_sejour=? and id_service=? and date_heure=?::timestamp
            and type_flux='consommation'
          """, status, sejour, service, reference);
      if (updated == 0)
        throw new ResponseStatusException(HttpStatus.NOT_FOUND,
            "Consommation introuvable.");
      return db.queryForMap("""
          select c.*,c.date_heure::text as reference,s.libelle
          from consommer c join service s using(id_service)
          where c.num_sejour=? and c.id_service=? and c.date_heure=?::timestamp
          """, sejour, service, reference);
    } catch (DataIntegrityViolationException e) {
      String detail = e.getMostSpecificCause().getMessage();
      throw new ResponseStatusException(HttpStatus.CONFLICT,
          detail == null ? "Transition de consommation invalide." : detail, e);
    }
  }


  @GetMapping("/consommations/{sejour}")
  public List<Map<String, Object>> charges(@RequestHeader("Authorization") String h, @PathVariable int sejour) {
    var u = sessions.require(h);
    own(u, sejour);
    if (List.of("admin", "dg", "operations", "reception", "finance").contains(u.role()))
      return db.queryForList("""
          select c.*,c.date_heure::text as reference,s.libelle from consommer c
          join service s using(id_service)
          join sejour sj using(num_sejour) join reservation r using(num_reservation)
          where c.num_sejour=? and """ + DemoFilters.service("s") + """
            and """ + DemoFilters.reservation("r") + """
          order by c.date_heure""", sejour);
    List<String> types = serviceTypes(u.role());
    if (u.role().equals("client"))
      return db.queryForList("""
          select c.*,c.date_heure::text as reference,s.libelle from consommer c
          join service s using(id_service)
          join sejour sj using(num_sejour) join reservation r using(num_reservation)
          where c.num_sejour=? and """ + DemoFilters.service("s") + """
            and """ + DemoFilters.reservation("r") + """
          order by c.date_heure""", sejour);
    if (types.isEmpty()) throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Accès refusé pour votre rôle.");
    String placeholders = String.join(",", Collections.nCopies(types.size(), "?"));
    List<Object> args = new ArrayList<>();
    args.add(sejour);
    args.addAll(types);
    String sql = """
        select c.*,c.date_heure::text as reference,s.libelle from consommer c
        join service s using(id_service) join sejour sj using(num_sejour)
        join reservation r using(num_reservation)
        where c.num_sejour=? and sj.date_checkout is null and """ + DemoFilters.service("s") + """
        and """ + DemoFilters.reservation("r") + " and s.type_service in (" +
        placeholders + ") order by c.date_heure";
    return db.queryForList(sql, args.toArray());
  }


  @PostMapping("/client/paiements")
  @Transactional
  public Map<String, Object> simulateClientPayment(
      @RequestHeader("Authorization") String h, @RequestBody Map<String, Object> b) {
    var user = sessions.require(h, "client");
    if (user.client() == null)
      throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Profil client introuvable.");
    if (b.containsKey("montant") || b.containsKey("amount"))
      throw bad("Le montant est calculé par le serveur et ne doit pas être fourni.");

    int reservationId = Util.number(b, "num_reservation");
    if (reservationId < 1) throw bad("Numéro de réservation invalide.");
    String type = Util.text(b, "type_paiement");
    if (!List.of("acompte", "solde").contains(type))
      throw bad("Type de paiement invalide.");

    List<Map<String, Object>> reservations = db.queryForList("""
        select r.montant_prevu,r.statut,h.taux_acompte
        from reservation r
        join categorie_chambre c using(id_categorie)
        join hotel h using(id_hotel)
        where r.num_reservation=? and r.id_client=? and """ + DemoFilters.reservation("r") + """
        for update of r
        """, reservationId, user.client());
    if (reservations.isEmpty()) {
      Boolean exists = db.queryForObject("""
          select exists(select 1 from reservation r where r.num_reservation=?
            and """ + DemoFilters.reservation("r") + ")",
          Boolean.class, reservationId);
      if (Boolean.TRUE.equals(exists))
        throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Cette réservation ne vous appartient pas.");
      throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Réservation introuvable.");
    }

    Map<String, Object> reservation = reservations.get(0);
    BigDecimal amount;
    if ("acompte".equals(type)) {
      if (!"en_attente".equals(reservation.get("statut")))
        throw new ResponseStatusException(HttpStatus.CONFLICT, "L'acompte est indisponible pour cette réservation.");
      BigDecimal planned = (BigDecimal) reservation.get("montant_prevu");
      BigDecimal rate = (BigDecimal) reservation.get("taux_acompte");
      amount = planned.multiply(rate).divide(BigDecimal.valueOf(100), 2, RoundingMode.HALF_UP);
    } else {
      List<Map<String, Object>> balances = db.queryForList("""
          select reste_a_payer from v_note_sejour where num_reservation=?
          """, reservationId);
      if (balances.isEmpty())
        throw new ResponseStatusException(HttpStatus.CONFLICT, "Aucun solde de séjour n'est disponible.");
      amount = (BigDecimal) balances.get(0).get("reste_a_payer");
    }
    if (amount.signum() <= 0)
      throw new ResponseStatusException(HttpStatus.CONFLICT, "Aucun montant n'est dû pour cette réservation.");

    PaiementGateway.Result result = paiementGateway.process(
        Util.text(b, "numero_carte"), Util.text(b, "expiration"), Util.text(b, "cvv"));
    if (!result.approved())
      throw new ResponseStatusException(HttpStatus.PAYMENT_REQUIRED, "Carte de test refusée; aucun paiement n'a été enregistré.");

    db.queryForObject("select set_config('aurel.id_compte', ?, true)",
        String.class, Integer.toString(user.compte()));
    Map<String, Object> payment = db.queryForMap("""
        insert into paiement(
          num_reservation,id_employe,montant,type_paiement,mode_paiement,
          statut_transaction,reference_transaction,marque_carte,quatre_derniers)
        values(?,null,?,?,'carte_simulee','simulee_reussie',?,?,?)
        returning *
        """, reservationId, amount, type, result.reference(), result.brand(), result.lastFour());

    db.update("""
        insert into journal_audit(id_compte,action,entite,id_entite,details)
        values(?,'paiement.simulation','paiement',?,
          jsonb_build_object(
            'type_paiement',?,'mode_paiement','carte_simulee','montant',?,
            'statut_transaction','simulee_reussie','reference_transaction',?,
            'marque_carte',?,'quatre_derniers',?))
        """, user.compte(), payment.get("id_paiement").toString(), type, amount,
        result.reference(), result.brand(), result.lastFour());
    if (mail != null && "acompte".equals(type)) {
      db.queryForList("select cl.email from client cl where cl.id_client=?", String.class, user.client())
          .stream().findFirst().ifPresent(em -> mail.sendReservationConfirmed(em, reservationId, amount));
    }
    return payment;
  }


  @PostMapping("/reservations/{id}/annuler")
  @Transactional
  public Map<String, Object> cancel(@RequestHeader("Authorization") String h, @PathVariable int id,
      @RequestBody(required = false) Map<String, Object> body) {
    editable(h, id);
    var u = sessions.require(h, "client", "admin", "reception", "reservation");
    if (!u.role().equals("client")) sessions.requirePermission(h, "bookings.manage");
    String reason = body == null || body.get("motif") == null
        ? "Annulation demandée par " + u.role()
        : body.get("motif").toString().trim();
    if (reason.isEmpty() || reason.length() > 1500) throw bad("Motif d'annulation invalide.");
    db.queryForObject("select set_config('aurel.id_compte', ?, true)",
        String.class, Integer.toString(u.compte()));
    int updated = db.update("""
        update reservation r set statut='annulee',annule_par=?,motif_annulation=?
        where r.num_reservation=? and r.statut in ('en_attente','confirmee') and """
            + DemoFilters.reservation("r"),
        u.role().equals("client") ? "client" : "employe", reason, id);
    if (updated == 0)
      throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Réservation introuvable ou déjà annulée.");

    int refunds = 0;
    if (u.role().equals("client")) {
      Integer count = db.queryForObject("""
          select count(*)::int
          from paiement p
          join reservation r using(num_reservation)
          where r.num_reservation=?
            and p.type_paiement='remboursement'
            and p.statut_remboursement='a_traiter'
            and """ + DemoFilters.reservation("r"), Integer.class, id);
      refunds = count == null ? 0 : count;
    }
    if (mail != null) {
      final boolean refunded = refunds > 0;
      db.queryForList("select cl.email from reservation r join client cl using(id_client) where r.num_reservation=?", String.class, id)
          .stream().findFirst().ifPresent(em -> mail.sendReservationCancelled(em, id, refunded));
    }
    return Map.of(
        "message", refunds > 0
            ? "Réservation annulée; le remboursement est en attente de traitement."
            : "Réservation annulée; aucun remboursement n'a été planifié.",
        "remboursements_crees", refunds,
        "remboursement_statut", refunds > 0 ? "a_traiter" : "aucun");
  }

  @PostMapping("/reservations/{id}/annuler-hotel")
  @Transactional
  public Map<String, Object> cancelHotel(@RequestHeader("Authorization") String h,
      @PathVariable int id, @RequestBody(required = false) Map<String, Object> body) {
    var u = sessions.requirePermission(h, "bookings.manage");
    editable(h, id);
    String reason = body == null || body.get("motif") == null
        ? "" : body.get("motif").toString().trim();
    if (reason.isEmpty() || reason.length() > 1500)
      throw bad("Motif d'annulation invalide.");
    db.queryForObject("select set_config('aurel.id_compte', ?, true)",
        String.class, Integer.toString(u.compte()));
    try {
      int updated = db.update("""
          update reservation r set statut='annulee',annule_par='hotel',
            motif_annulation=?,id_employe=?
          where r.num_reservation=? and r.statut in ('en_attente','confirmee')
            and """ + DemoFilters.reservation("r"),
          reason, u.employe(), id);
      if (updated == 0)
        throw new ResponseStatusException(HttpStatus.NOT_FOUND,
            "Réservation introuvable ou déjà annulée.");
    } catch (DataIntegrityViolationException e) {
      throw new ResponseStatusException(HttpStatus.CONFLICT,
          "Annulation impossible.", e);
    }
    if (mail != null) {
      db.queryForList("select cl.email from reservation r join client cl using(id_client) "
          + "where r.num_reservation=?", String.class, id)
          .stream().findFirst().ifPresent(em -> mail.sendReservationCancelled(em, id, true));
    }
    return Map.of(
        "message", "Réservation annulée par l'hôtel; le remboursement est planifié.",
        "statut", "annulee",
        "remboursement_statut", "a_traiter");
  }

}
