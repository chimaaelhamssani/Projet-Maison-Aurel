package ma.aurel;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/restaurant/reservations")
public class RestaurantController {
  private final JdbcTemplate db;
  private final Sessions sessions;
  private final MailService mail;

  public RestaurantController(JdbcTemplate db, Sessions sessions, MailService mail) {
    this.db = db;
    this.sessions = sessions;
    this.mail = mail;
  }

  @GetMapping("/slots")
  public List<String> slots(@RequestParam String lieu, @RequestParam String date,
      @RequestParam(defaultValue = "2") int personnes) {
    String place = validatePlace(lieu);
    LocalDate day;
    try { day = LocalDate.parse(date); }
    catch (RuntimeException error) { throw bad("Date invalide."); }
    if (personnes < 1 || personnes > 12) throw bad("Le nombre de personnes doit être compris entre 1 et 12.");

    List<Map<String, Object>> params = db.queryForList("""
        select heure_ouverture,heure_fermeture,capacite,duree_minutes
        from restaurant_parametre where lieu=?
        """, place);
    if (params.isEmpty()) throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Lieu indisponible.");
    Map<String, Object> param = params.get(0);
    LocalTime opening = LocalTime.parse(String.valueOf(param.get("heure_ouverture")).substring(0, 5));
    LocalTime closing = LocalTime.parse(String.valueOf(param.get("heure_fermeture")).substring(0, 5));
    int capacity = ((Number) param.get("capacite")).intValue();
    int duration = ((Number) param.get("duree_minutes")).intValue();
    LocalDateTime now = LocalDateTime.now();
    List<String> result = new ArrayList<>();
    for (LocalTime time = opening; time.plusMinutes(duration).compareTo(closing) <= 0; time = time.plusMinutes(30)) {
      LocalDateTime requested = LocalDateTime.of(day, time);
      if (requested.isBefore(now)) continue;
      if (used(place, day, time, duration) + personnes <= capacity)
        result.add(time.toString().substring(0, 5));
    }
    return result;
  }

  @GetMapping
  public List<Map<String, Object>> reservations(@RequestHeader("Authorization") String header) {
    var user = sessions.require(header);
    if (user.role().equals("client")) {
      if (user.client() == null)
        throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Profil client introuvable.");
      return db.queryForList("""
          select r.*,c.nom,c.prenom,c.email
          from reservation_restaurant r join client c using(id_client)
          where r.id_client=? order by r.date_reservation desc,r.heure_reservation desc
          """, user.client());
    }
    sessions.requirePermission(header, "requests.manage");
    return db.queryForList("""
        select r.*,c.nom,c.prenom,c.email
        from reservation_restaurant r join client c using(id_client)
        order by r.date_reservation desc,r.heure_reservation desc
        """);
  }

  @PostMapping
  @Transactional
  public Map<String, Object> create(@RequestHeader("Authorization") String header,
      @RequestBody Map<String, Object> body) {
    var user = sessions.require(header, "client");
    if (user.client() == null)
      throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Profil client introuvable.");
    LocalDateTime requested = requestedDateTime(body);
    String place = validatePlace(Util.text(body, "lieu"));
    int persons = Util.number(body, "nb_personnes");
    validateCapacity(place, requested, persons, null);
    Integer stay = body.get("num_sejour") == null ? null : Util.number(body, "num_sejour");
    if ("chambre".equals(place) && stay == null)
      throw bad("Un séjour actif est requis pour une livraison en chambre.");
    if (stay != null) requireActiveStay(user.client(), stay);
    String offerCode = body.get("code_offre") == null ? null : body.get("code_offre").toString().trim();
    Integer menuService = body.get("id_service_precommande") == null
        ? null : Util.number(body, "id_service_precommande");
    int menuQuantity = menuService == null ? 0 : Util.number(body, "quantite_precommande");
    Map<String, Object> offer = null;
    if (offerCode != null && !offerCode.isBlank()) {
      if (stay == null) throw bad("Un séjour en cours est requis pour utiliser cette offre.");
      if (menuService == null || menuQuantity < 1 || menuQuantity > 20)
        throw bad("Choisissez un article du menu et une quantité valide pour utiliser cette offre.");
      Map<String, Object> stayDates = OfferRules.activeStay(db, user.client(), stay);
      offer = OfferRules.requireServiceOffer(db, user.client(), offerCode, "restaurant_bar",
          requested.toLocalDate(), OfferRules.stayDate(stayDates, "date_arrivee"),
          OfferRules.stayDate(stayDates, "date_depart"));
    } else if (menuService != null) {
      if (stay == null) throw bad("Un séjour en cours est requis pour commander un article.");
      if (menuQuantity < 1 || menuQuantity > 20) throw bad("Quantité de précommande invalide.");
    }
    BigDecimal unitPrice = menuService == null ? BigDecimal.ZERO : menuItemPrice(menuService);
    BigDecimal gross = unitPrice.multiply(BigDecimal.valueOf(menuQuantity)).setScale(2);
    BigDecimal discountedUnitPrice = unitPrice;
    BigDecimal discount = BigDecimal.ZERO.setScale(2);
    Integer offerId = null;
    if (offer != null) {
      BigDecimal rate = (BigDecimal) offer.get("taux_remise");
      discountedUnitPrice = unitPrice.multiply(BigDecimal.ONE.subtract(
          rate.divide(BigDecimal.valueOf(100)))).setScale(2, RoundingMode.HALF_UP);
      discount = gross.subtract(discountedUnitPrice.multiply(BigDecimal.valueOf(menuQuantity)))
          .setScale(2, RoundingMode.HALF_UP);
      offerId = ((Number) offer.get("id_offre")).intValue();
    }
    Map<String, Object> created = db.queryForMap("""
        insert into reservation_restaurant(
          id_client,num_sejour,lieu,date_reservation,heure_reservation,
          nb_personnes,allergies,remarques,statut,total_precommande,id_offre,id_service_precommande,
          quantite_precommande,montant_brut,montant_remise)
        values(?,?,?,?,?,?,?,?,'confirmee',?,?,?,?,?,?) returning *
        """, user.client(), stay, place, requested.toLocalDate(), requested.toLocalTime(),
        persons, nullableText(body, "allergies"), nullableText(body, "remarques"),
        gross.subtract(discount), offerId, menuService, menuQuantity, gross, discount);
    if (menuService != null) {
      db.update("""
          insert into consommer(num_sejour,id_service,quantite,prix_applique,statut,type_flux,
                                id_reservation_restaurant,id_offre)
          values(?,?,?,?,'confirmee','consommation',?,?)
          """, stay, menuService, menuQuantity, discountedUnitPrice,
          created.get("id_reservation_restaurant"), offerId);
    }
    if (mail != null) {
      String email = db.queryForList("select email from client where id_client=?", String.class, user.client())
          .stream().findFirst().orElse(null);
      mail.sendRestaurantReservation(email, place, requested.toLocalDate().toString(),
          requested.toLocalTime().toString().substring(0, 5), persons);
    }
    return created;
  }

  @PutMapping("/{id}")
  @Transactional
  public Map<String, Object> modify(@RequestHeader("Authorization") String header,
      @PathVariable int id, @RequestBody Map<String, Object> body) {
    var user = sessions.require(header, "client");
    if (user.client() == null)
      throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Profil client introuvable.");
    Map<String, Object> existing = db.queryForList("""
        select * from reservation_restaurant
        where id_reservation_restaurant=? and id_client=? and statut='demandee'
        for update
        """, id, user.client()).stream().findFirst()
        .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND,
            "Réservation introuvable ou déjà prise en charge."));
    String place = validatePlace(Util.text(body, "lieu"));
    LocalDateTime requested = requestedDateTime(body);
    int persons = Util.number(body, "nb_personnes");
    validateCapacity(place, requested, persons, id);
    if (existing.get("id_offre") != null) {
      int stay = ((Number) existing.get("num_sejour")).intValue();
      Map<String, Object> stayDates = OfferRules.activeStay(db, user.client(), stay);
      String code = db.queryForObject("select code_offre from offre where id_offre=?",
          String.class, existing.get("id_offre"));
      OfferRules.requireServiceOffer(db, user.client(), code, "restaurant_bar",
          requested.toLocalDate(), OfferRules.stayDate(stayDates, "date_arrivee"),
          OfferRules.stayDate(stayDates, "date_depart"));
    }
    return db.queryForMap("""
        update reservation_restaurant
        set lieu=?,date_reservation=?,heure_reservation=?,nb_personnes=?,
            allergies=?,remarques=?,date_modification=now()
        where id_reservation_restaurant=? returning *
        """, place, requested.toLocalDate(), requested.toLocalTime(), persons,
        nullableText(body, "allergies"), nullableText(body, "remarques"), id);
  }

  @DeleteMapping("/{id}")
  @Transactional
  public Map<String, Object> cancel(@RequestHeader("Authorization") String header,
      @PathVariable int id) {
    var user = sessions.require(header, "client");
    if (user.client() == null)
      throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Profil client introuvable.");
    int updated = db.update("""
        update reservation_restaurant set statut='annulee',date_modification=now()
        where id_reservation_restaurant=? and id_client=? and statut='demandee'
        """, id, user.client());
    if (updated == 0)
      throw new ResponseStatusException(HttpStatus.NOT_FOUND,
          "Réservation introuvable ou déjà prise en charge.");
    db.update("""
        update consommer set statut='annulee'
        where id_reservation_restaurant=? and type_flux='consommation' and statut in ('demandee','en_cours')
        """, id);
    return Map.of("id_reservation_restaurant", id, "statut", "annulee");
  }

  @PutMapping("/{id}/status")
  @Transactional
  public Map<String, Object> status(@RequestHeader("Authorization") String header,
      @PathVariable int id, @RequestBody Map<String, Object> body) {
    sessions.requirePermission(header, "requests.manage");
    String status = Util.text(body, "statut");
    if (!List.of("confirmee", "terminee", "annulee").contains(status))
      throw bad("Statut restaurant invalide.");
    int updated = db.update("""
        update reservation_restaurant set statut=?,date_modification=now()
        where id_reservation_restaurant=?
        """, status, id);
    if (updated == 0)
      throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Réservation restaurant introuvable.");
    if ("terminee".equals(status))
      db.update("""
          update consommer set statut='livree'
          where id_reservation_restaurant=? and type_flux='consommation' and statut in ('demandee','en_cours')
          """, id);
    else if ("annulee".equals(status))
      db.update("""
          update consommer set statut='annulee'
          where id_reservation_restaurant=? and type_flux='consommation' and statut in ('demandee','en_cours')
          """, id);
    Map<String, Object> row = db.queryForMap("""
        select r.*,c.email from reservation_restaurant r
        join client c using(id_client)
        where r.id_reservation_restaurant=?
        """, id);
    if (mail != null)
      mail.sendServiceRequestStatus(String.valueOf(row.get("email")),
          "Réservation " + row.get("lieu"), status);
    return row;
  }

  private void validateCapacity(String place, LocalDateTime requested, int persons, Integer exclude) {
    if (persons < 1 || persons > 12)
      throw bad("Le nombre de personnes doit être compris entre 1 et 12.");
    List<Map<String, Object>> params = db.queryForList("""
        select heure_ouverture,heure_fermeture,capacite,duree_minutes
        from restaurant_parametre where lieu=?
        """, place);
    if (params.isEmpty()) throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Lieu indisponible.");
    Map<String, Object> param = params.get(0);
    LocalTime opening = LocalTime.parse(String.valueOf(param.get("heure_ouverture")).substring(0, 5));
    LocalTime closing = LocalTime.parse(String.valueOf(param.get("heure_fermeture")).substring(0, 5));
    int capacity = ((Number) param.get("capacite")).intValue();
    int duration = ((Number) param.get("duree_minutes")).intValue();
    LocalDateTime end = requested.plusMinutes(duration);
    if (requested.toLocalTime().isBefore(opening)
        || end.toLocalTime().isAfter(closing)
        || !end.toLocalDate().equals(requested.toLocalDate()))
      throw bad("Ce créneau est hors des horaires publiés.");
    int used = db.queryForObject("""
        select coalesce(sum(nb_personnes),0)
        from reservation_restaurant
        where lieu=? and date_reservation=? and statut<> 'annulee'
          and heure_reservation < ? and heure_reservation + (? * interval '1 minute') > ?
          and (?::integer is null or id_reservation_restaurant<>?)
        """, Integer.class, place, requested.toLocalDate(), end.toLocalTime(),
        duration, requested.toLocalTime(), exclude, exclude);
    if (used + persons > capacity)
      throw new ResponseStatusException(HttpStatus.CONFLICT,
          "La capacité de ce créneau est atteinte.");
  }

  private int used(String place, LocalDate day, LocalTime time, int duration) {
    return db.queryForObject("""
        select coalesce(sum(nb_personnes),0)
        from reservation_restaurant
        where lieu=? and date_reservation=? and statut<> 'annulee'
          and heure_reservation < ? and heure_reservation + (? * interval '1 minute') > ?
        """, Integer.class, place, day, time.plusMinutes(duration), duration, time);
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

  private BigDecimal menuItemPrice(int service) {
    List<BigDecimal> prices = db.queryForList("""
        select s.prix_unitaire from service s
        where s.id_service=? and s.type_service='restaurant' and s.disponible
          and """ + DemoFilters.service("s"), BigDecimal.class, service);
    if (prices.isEmpty())
      throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Article du menu indisponible.");
    return prices.get(0);
  }

  private LocalDateTime requestedDateTime(Map<String, Object> body) {
    LocalDate date;
    LocalTime time;
    try {
      date = LocalDate.parse(Util.text(body, "date"));
      time = LocalTime.parse(Util.text(body, "heure"));
    } catch (RuntimeException error) {
      throw bad("Date ou heure invalide.");
    }
    LocalDateTime requested = LocalDateTime.of(date, time);
    if (!requested.isAfter(LocalDateTime.now()))
      throw bad("La date et l'heure doivent être futures.");
    return requested;
  }

  private String validatePlace(String place) {
    String value = place == null ? "" : place.trim().toLowerCase();
    if (!List.of("restaurant", "bar", "chambre").contains(value))
      throw bad("Lieu de réservation invalide.");
    return value;
  }

  private String nullableText(Map<String, Object> body, String key) {
    Object value = body.get(key);
    return value == null || value.toString().isBlank() ? null : value.toString().trim();
  }

  private static ResponseStatusException bad(String message) {
    return new ResponseStatusException(HttpStatus.BAD_REQUEST, message);
  }
}
