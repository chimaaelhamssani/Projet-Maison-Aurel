package ma.aurel;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.math.BigDecimal;
import java.util.List;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/spa")
public class SpaController {
  private final JdbcTemplate db;
  private final Sessions sessions;
  private final MailService mail;

  public SpaController(JdbcTemplate db, Sessions sessions, MailService mail) {
    this.db = db;
    this.sessions = sessions;
    this.mail = mail;
  }

  @GetMapping("/catalogue")
  public List<Map<String, Object>> catalogue() {
    return db.queryForList("""
        select s.id_service,s.libelle,s.image_url,
               case when coalesce(p.est_exemple,true) then null::numeric else s.prix_unitaire end as prix_unitaire,
               p.duree_minutes,
               case when coalesce(p.est_exemple,true) then null::text else p.heure_ouverture::text end as heure_ouverture,
               case when coalesce(p.est_exemple,true) then null::text else p.heure_fermeture::text end as heure_fermeture,
               case when coalesce(p.est_exemple,true) then null::smallint else p.capacite end as capacite,
               p.description,p.categorie,p.conditions,
               coalesce(p.est_exemple,true) as est_exemple,
               (p.id_service is not null and not p.est_exemple) as reservable
        from service s
        left join spa_parametre p using(id_service)
        where s.type_service='spa' and s.disponible and
        """ + DemoFilters.service("s") + " order by s.libelle");
  }

  @GetMapping("/disponibilites")
  public List<Map<String, Object>> disponibilites(@RequestParam("id_service") int service,
      @RequestParam("date") String date, @RequestParam("nb_personnes") int persons) {
    if (persons < 1 || persons > 12)
      throw bad("Le nombre de personnes doit être compris entre 1 et 12.");
    LocalDate day;
    try {
      day = LocalDate.parse(date);
    } catch (RuntimeException e) {
      throw bad("Date invalide.");
    }
    if (day.isBefore(LocalDate.now()))
      throw bad("La date doit être aujourd'hui ou ultérieure.");
    Map<String, Object> param = spaParameters(service);
    int duration = ((Number) param.get("duree_minutes")).intValue();
    int capacity = ((Number) param.get("capacite")).intValue();
    LocalTime opening = LocalTime.parse(String.valueOf(param.get("heure_ouverture")).substring(0, 5));
    LocalTime closing = LocalTime.parse(String.valueOf(param.get("heure_fermeture")).substring(0, 5));
    return db.queryForList("""
        select to_char(slot.start_time,'HH24:MI') as heure
        from generate_series(
          (?::date + ?::time),
          (?::date + ?::time) - (? * interval '1 minute'),
          (? * interval '1 minute')
        ) slot(start_time)
        where slot.start_time > now()
          and coalesce((
            select sum(r.nb_personnes)
            from reservation_spa r
            where r.id_service=?
              and r.statut<>'annulee'
              and r.date_heure < slot.start_time + (? * interval '1 minute')
              and r.date_heure + (? * interval '1 minute') > slot.start_time
          ),0) + ? <= ?
        order by slot.start_time
        """, day, opening, day, closing, duration, duration,
        service, duration, duration, persons, capacity);
  }

  @GetMapping("/reservations")
  public List<Map<String, Object>> reservations(@RequestHeader("Authorization") String header) {
    var user = sessions.require(header);
    if (user.role().equals("client")) {
      if (user.client() == null)
        throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Profil client introuvable.");
      return db.queryForList("""
          select r.*,s.libelle as service,s.type_service,
                 case when coalesce(p.est_exemple,true) then null::smallint else p.duree_minutes end as duree_minutes,
                 coalesce(p.est_exemple,true) as est_exemple
          from reservation_spa r
          join service s using(id_service)
          left join spa_parametre p using(id_service)
          where r.id_client=? and s.type_service='spa'
          order by r.date_heure desc
          """, user.client());
    }
    sessions.requirePermission(header, "requests.manage");
    return db.queryForList("""
        select r.*,s.libelle as service,c.nom,c.prenom,c.email,
               case when coalesce(p.est_exemple,true) then null::smallint else p.duree_minutes end as duree_minutes,
               coalesce(p.est_exemple,true) as est_exemple
        from reservation_spa r
        join service s using(id_service)
        join client c using(id_client)
        left join spa_parametre p using(id_service)
        where s.type_service='spa'
        order by r.date_heure desc
        """);
  }

  @PostMapping("/reservations")
  @Transactional
  public Map<String, Object> create(@RequestHeader("Authorization") String header,
      @RequestBody Map<String, Object> body) {
    var user = sessions.require(header, "client");
    if (user.client() == null)
      throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Profil client introuvable.");
    Integer stay = body.get("num_sejour") == null || body.get("num_sejour").toString().isBlank()
        ? activeStay(user.client()) : Util.number(body, "num_sejour");
    if (stay != null) requireActiveStay(user.client(), stay);
    int service = Util.number(body, "id_service");
    int persons = Util.number(body, "nb_personnes");
    LocalDateTime requested = requestedDateTime(body);
    validateCapacity(service, requested, persons, null);
    String offerCode = body.get("code_offre") == null ? null : body.get("code_offre").toString().trim();
    Map<String, Object> offer = null;
    if (offerCode != null && !offerCode.isBlank()) {
      if (stay == null) throw bad("Un séjour actif est requis pour utiliser cette offre.");
      Map<String, Object> stayDates = OfferRules.activeStay(db, user.client(), stay);
      offer = OfferRules.requireServiceOffer(db, user.client(), offerCode, "spa",
          requested.toLocalDate(), OfferRules.stayDate(stayDates, "date_arrivee"),
          OfferRules.stayDate(stayDates, "date_depart"));
    }
    BigDecimal unitPrice = servicePrice(service);
    BigDecimal gross = unitPrice.multiply(BigDecimal.valueOf(persons)).setScale(2);
    BigDecimal netUnitPrice = unitPrice;
    BigDecimal discount = BigDecimal.ZERO.setScale(2);
    Integer offerId = null;
    if (offer != null) {
      BigDecimal rate = (BigDecimal) offer.get("taux_remise");
      netUnitPrice = unitPrice.multiply(BigDecimal.ONE.subtract(
          rate.divide(BigDecimal.valueOf(100)))).setScale(2, java.math.RoundingMode.HALF_UP);
      discount = gross.subtract(netUnitPrice.multiply(BigDecimal.valueOf(persons)))
          .setScale(2, java.math.RoundingMode.HALF_UP);
      offerId = ((Number) offer.get("id_offre")).intValue();
    }
    Map<String, Object> created = db.queryForMap("""
        insert into reservation_spa(
          id_client,num_sejour,id_service,date_heure,nb_personnes,statut,id_offre,montant_brut,montant_remise)
        values(?,?,?,?,?,'confirmee',?,?,?) returning *
        """, user.client(), stay, service, requested, persons, offerId, gross, discount);
    if (stay != null) {
      db.update("""
          insert into consommer(num_sejour,id_service,quantite,prix_applique,statut,type_flux,
                                id_reservation_spa,id_offre)
          values(?,?,?,?,'confirmee','demande_service',?,?)
          """, stay, service, persons, netUnitPrice, created.get("id_reservation_spa"), offerId);
    }
    if (mail != null) {
      String email = db.queryForList("select email from client where id_client=?", String.class, user.client())
          .stream().findFirst().orElse(null);
      String label = db.queryForObject("select libelle from service where id_service=?", String.class, service);
      mail.sendSpaReservation(email, label, requested.toLocalDate().toString(),
          requested.toLocalTime().toString().substring(0, 5), persons);
    }
    return created;
  }

  @PutMapping("/reservations/{id}")
  @Transactional
  public Map<String, Object> modify(@RequestHeader("Authorization") String header,
      @PathVariable int id, @RequestBody Map<String, Object> body) {
    var user = sessions.require(header, "client");
    if (user.client() == null)
      throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Profil client introuvable.");
    if (body.containsKey("id_service"))
      throw bad("La prestation d'une demande existante ne peut pas être remplacée.");
    Map<String, Object> existing = db.queryForList("""
        select * from reservation_spa
        where id_reservation_spa=? and id_client=? and statut='demandee'
        for update
        """, id, user.client()).stream().findFirst()
        .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND,
            "Demande spa introuvable ou déjà prise en charge."));
    int service = ((Number) existing.get("id_service")).intValue();
    int persons = Util.number(body, "nb_personnes");
    LocalDateTime requested = requestedDateTime(body);
    validateCapacity(service, requested, persons, id);
    if (existing.get("id_offre") != null) {
      int stay = ((Number) existing.get("num_sejour")).intValue();
      Map<String, Object> stayDates = OfferRules.activeStay(db, user.client(), stay);
      String code = db.queryForObject("select code_offre from offre where id_offre=?",
          String.class, existing.get("id_offre"));
      OfferRules.requireServiceOffer(db, user.client(), code, "spa",
          requested.toLocalDate(), OfferRules.stayDate(stayDates, "date_arrivee"),
          OfferRules.stayDate(stayDates, "date_depart"));
    }
    Map<String, Object> updated = db.queryForMap("""
        update reservation_spa set date_heure=?,nb_personnes=?,date_modification=now()
        where id_reservation_spa=? returning *
        """, requested, persons, id);
    db.update("""
        update consommer set quantite=?
        where id_reservation_spa=? and type_flux='demande_service' and statut='demandee'
        """, persons, id);
    return updated;
  }

  @DeleteMapping("/reservations/{id}")
  @Transactional
  public Map<String, Object> cancel(@RequestHeader("Authorization") String header,
      @PathVariable int id) {
    var user = sessions.require(header, "client");
    if (user.client() == null)
      throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Profil client introuvable.");
    int updated = db.update("""
        update reservation_spa set statut='annulee',date_modification=now()
        where id_reservation_spa=? and id_client=? and statut='demandee'
        """, id, user.client());
    if (updated == 0)
      throw new ResponseStatusException(HttpStatus.NOT_FOUND,
          "Demande spa introuvable ou déjà prise en charge.");
    db.update("""
        update consommer set statut='annulee'
        where id_reservation_spa=? and type_flux='demande_service' and statut in ('demandee','confirmee','en_cours')
        """, id);
    return Map.of("id_reservation_spa", id, "statut", "annulee");
  }

  @PutMapping("/reservations/{id}/status")
  @Transactional
  public Map<String, Object> status(@RequestHeader("Authorization") String header,
      @PathVariable int id, @RequestBody Map<String, Object> body) {
    sessions.requirePermission(header, "requests.manage");
    String status = Util.text(body, "statut");
    if (!List.of("confirmee", "en_cours", "terminee", "annulee").contains(status))
      throw bad("Statut spa invalide.");
    Map<String, Object> existing = db.queryForList("""
        select r.statut,s.libelle as service,c.email
        from reservation_spa r
        join service s using(id_service)
        join client c using(id_client)
        where r.id_reservation_spa=? and s.type_service='spa'
        for update of r
        """, id).stream().findFirst()
        .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Demande spa introuvable."));
    String previous = String.valueOf(existing.get("statut"));
    boolean allowed = switch (previous) {
      case "demandee" -> List.of("confirmee", "annulee").contains(status);
      case "confirmee" -> List.of("en_cours", "annulee").contains(status);
      case "en_cours" -> List.of("terminee", "annulee").contains(status);
      default -> false;
    };
    if (!allowed)
      throw new ResponseStatusException(HttpStatus.CONFLICT, "Cette transition de statut n'est pas autorisée.");
    int updated = db.update("""
        update reservation_spa set statut=?,date_modification=now()
        where id_reservation_spa=? and statut=?
        """, status, id, previous);
    if (updated == 0)
      throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Demande spa introuvable.");
    String consumptionStatus = switch (status) {
      case "confirmee" -> "confirmee";
      case "en_cours" -> "en_cours";
      case "terminee" -> "realisee";
      case "annulee" -> "annulee";
      default -> throw bad("Statut spa invalide.");
    };
    db.update("""
        update consommer set statut=?
        where id_reservation_spa=? and type_flux='demande_service'
        """, consumptionStatus, id);
    Map<String, Object> row = db.queryForMap("""
        select r.*,s.libelle as service,c.email
        from reservation_spa r join service s using(id_service)
        join client c using(id_client)
        where r.id_reservation_spa=?
        """, id);
    if (mail != null)
      mail.sendServiceRequestStatus(String.valueOf(row.get("email")),
          String.valueOf(row.get("service")), status);
    return row;
  }

  private LocalDateTime requestedDateTime(Map<String, Object> body) {
    LocalDate date;
    LocalTime time;
    try {
      date = LocalDate.parse(Util.text(body, "date"));
      time = LocalTime.parse(Util.text(body, "heure"));
    } catch (RuntimeException e) {
      throw bad("Date ou heure invalide.");
    }
    LocalDateTime requested = LocalDateTime.of(date, time);
    if (!requested.isAfter(LocalDateTime.now()))
      throw bad("La date et l'heure doivent être futures.");
    return requested;
  }

  private void validateCapacity(int service, LocalDateTime requested, int persons, Integer exclude) {
    if (persons < 1 || persons > 12)
      throw bad("Le nombre de personnes doit être compris entre 1 et 12.");
    Map<String, Object> param = spaParameters(service);
    int duration = ((Number) param.get("duree_minutes")).intValue();
    int capacity = ((Number) param.get("capacite")).intValue();
    LocalTime opening = LocalTime.parse(String.valueOf(param.get("heure_ouverture")).substring(0, 5));
    LocalTime closing = LocalTime.parse(String.valueOf(param.get("heure_fermeture")).substring(0, 5));
    LocalDateTime end = requested.plusMinutes(duration);
    if (requested.toLocalTime().isBefore(opening)
        || end.toLocalTime().isAfter(closing)
        || !end.toLocalDate().equals(requested.toLocalDate()))
      throw bad("Ce créneau est hors des horaires publiés.");
    int used = db.queryForObject("""
        select coalesce(sum(nb_personnes),0)
        from reservation_spa
        where id_service=? and statut<> 'annulee'
          and date_heure < ? and date_heure + (? * interval '1 minute') > ?
          and (?::integer is null or id_reservation_spa<>?)
        """, Integer.class, service, end, duration, requested, exclude, exclude);
    if (used + persons > capacity)
      throw new ResponseStatusException(HttpStatus.CONFLICT,
          "La capacité de ce créneau est atteinte.");
  }

  private Map<String, Object> spaParameters(int service) {
    List<Map<String, Object>> params = db.queryForList("""
        select p.duree_minutes,p.heure_ouverture,p.heure_fermeture,p.capacite,p.est_exemple
        from spa_parametre p join service s using(id_service)
        where p.id_service=? and s.type_service='spa' and s.disponible
        """, service);
    if (params.isEmpty())
      throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Soin spa indisponible.");
    Map<String, Object> param = params.get(0);
    if (!Boolean.FALSE.equals(param.get("est_exemple")))
      throw new ResponseStatusException(HttpStatus.CONFLICT,
          "La réservation en ligne est désactivée tant que les horaires, durées, capacités et tarifs ne sont pas validés.");
    return param;
  }

  private BigDecimal servicePrice(int service) {
    List<BigDecimal> prices = db.queryForList("""
        select s.prix_unitaire from service s
        where s.id_service=? and s.type_service='spa' and s.disponible
          and """ + DemoFilters.service("s"), BigDecimal.class, service);
    if (prices.isEmpty())
      throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Soin spa indisponible.");
    return prices.get(0);
  }

  private void requireActiveStay(int client, int stay) {
    boolean active = Boolean.TRUE.equals(db.queryForObject("""
        select exists(select 1 from sejour s join reservation r using(num_reservation)
                      where s.num_sejour=? and r.id_client=? and s.date_checkout is null
                        and """ + DemoFilters.reservation("r") + ")",
        Boolean.class, stay, client));
    if (!active)
      throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Séjour en cours introuvable.");
  }

  private Integer activeStay(int client) {
    List<Integer> stays = db.queryForList("""
        select s.num_sejour
        from sejour s join reservation r using(num_reservation)
        where r.id_client=? and s.date_checkout is null
          and """ + DemoFilters.reservation("r") + """
        order by s.date_checkin desc,s.num_sejour desc
        limit 1
        """, Integer.class, client);
    return stays.isEmpty() ? null : stays.get(0);
  }

  private static ResponseStatusException bad(String message) {
    return new ResponseStatusException(HttpStatus.BAD_REQUEST, message);
  }
}
