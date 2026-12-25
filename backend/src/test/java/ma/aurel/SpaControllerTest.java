package ma.aurel;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.contains;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.math.BigDecimal;
import java.sql.Time;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.server.ResponseStatusException;

class SpaControllerTest {
  private JdbcTemplate db;
  private Sessions sessions;
  private SpaController controller;

  @BeforeEach
  void setUp() {
    db = mock(JdbcTemplate.class);
    sessions = new Sessions(db);
    controller = new SpaController(db, sessions, null);
  }

  @Test
  void catalogueSqlDoesNotPublishExamplePricesOrAvailability() {
    Map<String, Object> example = new HashMap<>();
    example.put("id_service", 16);
    example.put("libelle", "Accès hammam");
    example.put("prix_unitaire", null);
    example.put("est_exemple", true);
    example.put("reservable", false);
    List<Map<String, Object>> catalog = List.of(example);
    when(db.queryForList(contains("from service s"))).thenReturn(catalog);

    assertEquals(catalog, controller.catalogue());

    verify(db).queryForList(org.mockito.ArgumentMatchers.argThat(sql ->
        sql.contains("case when coalesce(p.est_exemple,true) then null::numeric")
            && sql.contains("as reservable")
            && sql.contains("left join spa_parametre")
            && sql.contains("s.type_service='spa' and s.disponible")));
  }

  @Test
  void createRefusesReservationsWhenSpaParametersAreExamples() {
    String token = authenticateClient(4);
    when(db.queryForObject(contains("select exists"), eq(Boolean.class), eq(9), eq(4)))
        .thenReturn(true);
    when(db.queryForList(contains("select p.duree_minutes"), eq(16)))
        .thenReturn(List.of(Map.of("est_exemple", true)));
    Map<String, Object> body = Map.of(
        "num_sejour", 9, "id_service", 16, "nb_personnes", 1,
        "date", "2099-05-10", "heure", "11:00");

    ResponseStatusException error = assertThrows(ResponseStatusException.class,
        () -> controller.create(token, body));

    assertEquals(HttpStatus.CONFLICT, error.getStatusCode());
    verify(db, never()).queryForMap(contains("insert into reservation_spa"), any(Object[].class));
  }

  @Test
  void createConfirmsSpaReservationWithoutAStay() {
    String token = authenticateClient(4);
    stubReservableService(16);
    when(db.queryForList(contains("select s.num_sejour"), eq(Integer.class), eq(4)))
        .thenReturn(List.of());
    Map<String, Object> created = Map.of("id_reservation_spa", 17, "statut", "confirmee");
    when(db.queryForMap(contains("insert into reservation_spa"), any(Object[].class)))
        .thenReturn(created);

    assertEquals(created, controller.create(token, spaRequest()));

    verify(db).queryForMap(org.mockito.ArgumentMatchers.argThat(sql ->
        sql.contains("'confirmee'") && sql.contains("num_sejour")), any(Object[].class));
    verify(db, never()).update(contains("insert into consommer"), any(Object[].class));
  }

  @Test
  void createConfirmsSpaReservationAndLinksAnActiveStay() {
    String token = authenticateClient(4);
    stubReservableService(16);
    when(db.queryForList(contains("select s.num_sejour"), eq(Integer.class), eq(4)))
        .thenReturn(List.of(9));
    when(db.queryForObject(contains("select exists(select 1 from sejour"), eq(Boolean.class),
        eq(9), eq(4))).thenReturn(true);
    Map<String, Object> created = Map.of("id_reservation_spa", 18, "statut", "confirmee");
    when(db.queryForMap(contains("insert into reservation_spa"), any(Object[].class)))
        .thenReturn(created);

    assertEquals(created, controller.create(token, spaRequest()));

    verify(db).update(contains("insert into consommer"), any(Object[].class));
  }

  @Test
  void availabilityDoesNotPublishSlotsFromExampleParameters() {
    when(db.queryForList(contains("select p.duree_minutes"), eq(16)))
        .thenReturn(List.of(Map.of("est_exemple", true)));

    ResponseStatusException error = assertThrows(ResponseStatusException.class,
        () -> controller.disponibilites(16, "2099-05-10", 1));

    assertEquals(HttpStatus.CONFLICT, error.getStatusCode());
  }

  @Test
  void staffCannotMoveCompletedSpaRequestBackToCancelled() {
    String token = authenticateStaff("operations");
    when(db.queryForObject(contains("from employe e"), eq(Boolean.class),
        eq(42), eq("requests.manage"))).thenReturn(true);
    when(db.queryForList(contains("select r.statut,s.libelle as service"), eq(5)))
        .thenReturn(List.of(Map.of("statut", "terminee", "service", "Soin spa", "email", "client@example.test")));

    ResponseStatusException error = assertThrows(ResponseStatusException.class,
        () -> controller.status(token, 5, Map.of("statut", "annulee")));

    assertEquals(HttpStatus.CONFLICT, error.getStatusCode());
    verify(db, never()).update(contains("update reservation_spa set statut"), any(Object[].class));
  }

  @Test
  void staffReservationListingDoesNotJoinMissingOfferColumn() {
    String token = authenticateStaff("operations");
    when(db.queryForObject(contains("from employe e"), eq(Boolean.class),
        eq(42), eq("requests.manage"))).thenReturn(true);
    when(db.queryForList(org.mockito.ArgumentMatchers.argThat(sql ->
        sql.contains("from reservation_spa r")))).thenReturn(List.of());

    assertEquals(List.of(), controller.reservations(token));

    verify(db).queryForList(org.mockito.ArgumentMatchers.argThat(sql ->
        sql.contains("from reservation_spa r")
            && !sql.contains("id_offre")
            && !sql.contains("join offre")));
  }

  private String authenticateClient(int client) {
    String token = "Bearer " + sessions.open(10);
    Map<String, Object> user = new HashMap<>();
    user.put("id_client", client);
    user.put("id_employe", null);
    user.put("role", "client");
    when(db.queryForList(contains("where c.id_compte=?"), eq(10))).thenReturn(List.of(user));
    return token;
  }

  private void stubReservableService(int service) {
    when(db.queryForList(contains("select p.duree_minutes"), eq(service)))
        .thenReturn(List.of(Map.of(
            "duree_minutes", 60,
            "heure_ouverture", Time.valueOf("08:00:00"),
            "heure_fermeture", Time.valueOf("20:00:00"),
            "capacite", 6,
            "est_exemple", false)));
    when(db.queryForObject(contains("select coalesce(sum(nb_personnes),0)"),
        eq(Integer.class), any(Object[].class))).thenReturn(0);
    when(db.queryForList(contains("select s.prix_unitaire"), eq(BigDecimal.class),
        any(Object[].class))).thenReturn(List.of(new BigDecimal("45.00")));
  }

  private Map<String, Object> spaRequest() {
    return Map.of("id_service", 16, "nb_personnes", 1,
        "date", "2099-05-10", "heure", "11:00");
  }

  private String authenticateStaff(String role) {
    String token = "Bearer " + sessions.open(10);
    Map<String, Object> user = new HashMap<>();
    user.put("id_client", null);
    user.put("id_employe", 42);
    user.put("role", role);
    when(db.queryForList(contains("where c.id_compte=?"), eq(10))).thenReturn(List.of(user));
    return token;
  }

}
