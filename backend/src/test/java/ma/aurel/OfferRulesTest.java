package ma.aurel;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.contains;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

import java.math.BigDecimal;
import java.sql.Date;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.server.ResponseStatusException;

class OfferRulesTest {
  private JdbcTemplate db;
  private Map<String, Object> offer;

  @BeforeEach
  void setUp() {
    db = mock(JdbcTemplate.class);
    offer = Map.of(
        "id_offre", 23,
        "code_offre", "SPA8",
        "type_offre", "spa",
        "taux_remise", new BigDecimal("8.00"),
        "date_debut", Date.valueOf("2026-01-01"),
        "date_fin", Date.valueOf("2027-12-31"),
        "nuits_minimum", 1,
        "points_requis", 1200,
        "points_client", 1300);
    when(db.queryForList(contains("from offre o"), eq(4), eq("SPA8")))
        .thenReturn(List.of(offer));
  }

  @Test
  void acceptsEligibleOfferAndCalculatesTheStoredCurrencyDiscount() {
    Map<String, Object> accepted = OfferRules.requireServiceOffer(db, 4, "SPA8", "spa",
        LocalDate.parse("2027-06-12"), LocalDate.parse("2027-06-10"),
        LocalDate.parse("2027-06-14"));

    assertEquals(23, accepted.get("id_offre"));
    assertEquals(new BigDecimal("10.00"),
        OfferRules.discount(new BigDecimal("125.00"), accepted));
  }

  @Test
  void refusesOffersForAnotherService() {
    ResponseStatusException error = assertThrows(ResponseStatusException.class,
        () -> OfferRules.requireServiceOffer(db, 4, "SPA8", "restaurant_bar",
            LocalDate.parse("2027-06-12"), LocalDate.parse("2027-06-10"),
            LocalDate.parse("2027-06-14")));

    assertEquals(400, error.getStatusCode().value());
  }

  @Test
  void refusesInsufficientPointsAndShortStays() {
    Map<String, Object> insufficient = new java.util.HashMap<>(offer);
    insufficient.put("points_client", 1199);
    when(db.queryForList(contains("from offre o"), eq(4), eq("SPA8")))
        .thenReturn(List.of(insufficient));
    ResponseStatusException pointsError = assertThrows(ResponseStatusException.class,
        () -> OfferRules.requireServiceOffer(db, 4, "SPA8", "spa",
            LocalDate.parse("2027-06-12"), LocalDate.parse("2027-06-10"),
            LocalDate.parse("2027-06-14")));
    assertEquals(400, pointsError.getStatusCode().value());

    Map<String, Object> twoNights = new java.util.HashMap<>(offer);
    twoNights.put("nuits_minimum", 2);
    when(db.queryForList(contains("from offre o"), eq(4), eq("SPA8")))
        .thenReturn(List.of(twoNights));
    ResponseStatusException nightsError = assertThrows(ResponseStatusException.class,
        () -> OfferRules.requireServiceOffer(db, 4, "SPA8", "spa",
            LocalDate.parse("2027-06-12"), LocalDate.parse("2027-06-10"),
            LocalDate.parse("2027-06-11")));
    assertEquals(400, nightsError.getStatusCode().value());
  }

  @Test
  void refusesAppointmentsOutsideOfferOrStayDates() {
    ResponseStatusException error = assertThrows(ResponseStatusException.class,
        () -> OfferRules.requireServiceOffer(db, 4, "SPA8", "spa",
            LocalDate.parse("2027-06-14"), LocalDate.parse("2027-06-10"),
            LocalDate.parse("2027-06-14")));

    assertEquals(400, error.getStatusCode().value());
  }
}
