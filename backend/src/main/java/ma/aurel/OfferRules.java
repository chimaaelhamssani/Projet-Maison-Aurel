package ma.aurel;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.sql.Date;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.server.ResponseStatusException;

final class OfferRules {
  private OfferRules() {}

  static Map<String, Object> requireServiceOffer(JdbcTemplate db, int client, String code,
      String type, LocalDate serviceDate, LocalDate stayArrival, LocalDate stayDeparture) {
    List<Map<String, Object>> rows = db.queryForList("""
        select o.id_offre,o.code_offre,o.taux_remise,o.date_debut,o.date_fin,
               o.nuits_minimum,o.points_requis,coalesce(f.points,0) as points_client
        from offre o
        left join v_fidelite_client f on f.id_client=?
        where lower(o.code_offre)=lower(?) and """ + DemoFilters.offer("o") + """
        """, client, code);
    if (rows.isEmpty()) throw bad("Code d'offre inconnu ou inactif.");
    Map<String, Object> offer = rows.get(0);
    if (serviceDate.isBefore(localDate(offer.get("date_debut")))
        || serviceDate.isAfter(localDate(offer.get("date_fin"))))
      throw bad("Cette offre n'est pas valable à la date choisie.");
    if (stayArrival == null || stayDeparture == null || !stayDeparture.isAfter(stayArrival))
      throw bad("Un séjour valide est requis pour utiliser cette offre.");
    if (serviceDate.isBefore(stayArrival) || !serviceDate.isBefore(stayDeparture))
      throw bad("La prestation doit avoir lieu pendant votre séjour.");
    int minimumNights = ((Number) offer.get("nuits_minimum")).intValue();
    long stayNights = ChronoUnit.DAYS.between(stayArrival, stayDeparture);
    if (stayNights < minimumNights)
      throw bad("Cette offre exige au moins " + minimumNights + " nuit"
          + (minimumNights > 1 ? "s" : "") + " dans votre séjour.");
    int requiredPoints = ((Number) offer.get("points_requis")).intValue();
    int points = ((Number) offer.get("points_client")).intValue();
    if (points < requiredPoints)
      throw bad("Il vous manque " + (requiredPoints - points)
          + " points Reward pour utiliser cette offre.");
    return offer;
  }

  static Map<String, Object> activeStay(JdbcTemplate db, int client, int stay) {
    List<Map<String, Object>> rows = db.queryForList("""
        select r.date_arrivee,r.date_depart
        from sejour s join reservation r using(num_reservation)
        where s.num_sejour=? and r.id_client=? and s.date_checkout is null
          and """ + DemoFilters.reservation("r"), stay, client);
    if (rows.isEmpty())
      throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Séjour en cours introuvable.");
    return rows.get(0);
  }

  static LocalDate stayDate(Map<String, Object> stay, String key) {
    return localDate(stay.get(key));
  }

  static BigDecimal discount(BigDecimal amount, Map<String, Object> offer) {
    BigDecimal rate = (BigDecimal) offer.get("taux_remise");
    return amount.multiply(rate).divide(BigDecimal.valueOf(100), 2, RoundingMode.HALF_UP);
  }

  private static LocalDate localDate(Object value) {
    if (value instanceof LocalDate date) return date;
    if (value instanceof Date date) return date.toLocalDate();
    return LocalDate.parse(String.valueOf(value));
  }

  private static ResponseStatusException bad(String message) {
    return new ResponseStatusException(HttpStatus.BAD_REQUEST, message);
  }
}
