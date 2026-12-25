package ma.aurel;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.argThat;
import static org.mockito.ArgumentMatchers.contains;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.sql.Time;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;

class RestaurantControllerTest {
  @Test
  void staffReservationListingDoesNotJoinMissingOfferColumn() {
    JdbcTemplate db = mock(JdbcTemplate.class);
    Sessions sessions = new Sessions(db);
    String token = authenticateStaff(db, sessions);
    RestaurantController controller = new RestaurantController(db, sessions, null);
    when(db.queryForList(argThat(sql -> sql.contains("from reservation_restaurant r"))))
        .thenReturn(List.of());

    assertEquals(List.of(), controller.reservations(token));

    verify(db).queryForList(argThat(sql -> sql.contains("from reservation_restaurant r")
        && !sql.contains("id_offre")
        && !sql.contains("join offre")));
  }

  @Test
  void changingRestaurantStatusReturnsRowWithoutJoiningMissingOfferColumn() {
    JdbcTemplate db = mock(JdbcTemplate.class);
    Sessions sessions = new Sessions(db);
    String token = authenticateStaff(db, sessions);
    RestaurantController controller = new RestaurantController(db, sessions, null);
    Map<String, Object> updated = Map.of("id_reservation_restaurant", 5, "statut", "confirmee");
    when(db.update(contains("update reservation_restaurant set statut=?"), any(Object[].class)))
        .thenReturn(1);
    when(db.queryForMap(argThat(sql -> sql.contains("select r.*,c.email")), eq(5)))
        .thenReturn(updated);

    assertEquals(updated, controller.status(token, 5, Map.of("statut", "confirmee")));

    verify(db).queryForMap(argThat(sql -> sql.contains("select r.*,c.email")
        && !sql.contains("id_offre")
        && !sql.contains("join offre")), eq(5));
  }

  @Test
  void availableRestaurantTableIsInsertedConfirmedWithoutAStay() {
    JdbcTemplate db = mock(JdbcTemplate.class);
    Sessions sessions = new Sessions(db);
    String token = authenticateClient(db, sessions);
    RestaurantController controller = new RestaurantController(db, sessions, null);
    Map<String, Object> params = Map.of(
        "heure_ouverture", Time.valueOf("12:00:00"),
        "heure_fermeture", Time.valueOf("22:30:00"),
        "capacite", 40,
        "duree_minutes", 120);
    Map<String, Object> created = Map.of("id_reservation_restaurant", 8, "statut", "confirmee");
    when(db.queryForList(contains("from restaurant_parametre where lieu=?"), eq("restaurant")))
        .thenReturn(List.of(params));
    when(db.queryForObject(contains("select coalesce(sum(nb_personnes),0)"),
        eq(Integer.class), any(Object[].class))).thenReturn(0);
    when(db.queryForMap(contains("insert into reservation_restaurant"), any(Object[].class)))
        .thenReturn(created);

    Map<String, Object> result = controller.create(token, Map.of(
        "lieu", "restaurant", "date", "2099-05-10", "heure", "18:00", "nb_personnes", 2));

    assertEquals(created, result);
    verify(db).queryForMap(argThat(sql -> sql.contains("statut")
        && sql.contains("'confirmee'") && sql.contains("id_offre")), any(Object[].class));
  }

  private static String authenticateStaff(JdbcTemplate db, Sessions sessions) {
    String token = "Bearer " + sessions.open(10);
    Map<String, Object> user = new HashMap<>();
    user.put("id_client", null);
    user.put("id_employe", 42);
    user.put("role", "operations");
    when(db.queryForList(contains("where c.id_compte=?"), eq(10))).thenReturn(List.of(user));
    when(db.queryForObject(contains("select exists"), eq(Boolean.class),
        eq(42), eq("requests.manage"))).thenReturn(true);
    return token;
  }

  private static String authenticateClient(JdbcTemplate db, Sessions sessions) {
    String token = "Bearer " + sessions.open(11);
    Map<String, Object> user = new HashMap<>();
    user.put("id_client", 9);
    user.put("id_employe", null);
    user.put("role", "client");
    when(db.queryForList(contains("where c.id_compte=?"), eq(11))).thenReturn(List.of(user));
    return token;
  }
}
