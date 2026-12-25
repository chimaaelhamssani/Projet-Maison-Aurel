package ma.aurel;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.contains;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.when;

import java.util.HashMap;
import java.util.List;
import java.util.Map;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.server.ResponseStatusException;

class AdminControllerTest {
  @Test
  void hotelOptionsComeFromTheDatabase() {
    JdbcTemplate db = mock(JdbcTemplate.class);
    Sessions sessions = new Sessions(db);
    AdminController controller = new AdminController(db, sessions);
    Map<String, Object> admin = new HashMap<>();
    admin.put("id_client", null);
    admin.put("id_employe", 42);
    admin.put("role", "admin");
    when(db.queryForList(contains("where c.id_compte=?"), eq(10))).thenReturn(List.of(admin));
    when(db.queryForObject(contains("select exists"), eq(Boolean.class), eq(42), eq("users.manage")))
        .thenReturn(true);
    List<Map<String, Object>> hotels = List.of(Map.of("id_hotel", 1, "nom", "Maison"));
    when(db.queryForList("select id_hotel,nom from hotel order by nom,id_hotel")).thenReturn(hotels);

    assertEquals(hotels, controller.hotels("Bearer " + sessions.open(10)));
  }

  @Test
  void blockingEmployeeRevokesAllLinkedAccountSessions() {
    JdbcTemplate db = mock(JdbcTemplate.class);
    Sessions sessions = new Sessions(db);
    AdminController controller = new AdminController(db, sessions);

    Map<String, Object> admin = new HashMap<>();
    admin.put("id_client", null);
    admin.put("id_employe", 42);
    admin.put("role", "admin");
    when(db.queryForList(contains("where c.id_compte=?"), eq(10))).thenReturn(List.of(admin));
    when(db.queryForObject(contains("select exists"), eq(Boolean.class), eq(42), eq("users.manage")))
        .thenReturn(true);
    when(db.queryForList(contains("select id_compte from employe_compte"),
        eq(Integer.class), eq(7))).thenReturn(List.of(51, 52));
    when(db.queryForMap(contains("select e.*,c.email,c.statut,r.code_role"), eq(7)))
        .thenReturn(Map.of("id_employe", 7));

    String adminToken = "Bearer " + sessions.open(10);
    String firstAccountToken = "Bearer " + sessions.open(51);
    String secondAccountToken = "Bearer " + sessions.open(52);
    controller.updateEmployee(adminToken, 7, Map.of("statut", "bloque"));

    ResponseStatusException firstError = assertThrows(ResponseStatusException.class,
        () -> sessions.require(firstAccountToken));
    ResponseStatusException secondError = assertThrows(ResponseStatusException.class,
        () -> sessions.require(secondAccountToken));

    assertEquals(HttpStatus.UNAUTHORIZED, firstError.getStatusCode());
    assertEquals(HttpStatus.UNAUTHORIZED, secondError.getStatusCode());
    verify(db).update(contains("update compte c set statut=?"), eq("bloque"), eq(7));
  }

  @Test
  void employeeCannotBlockTheirOwnAdminAccount() {
    JdbcTemplate db = mock(JdbcTemplate.class);
    Sessions sessions = new Sessions(db);
    AdminController controller = new AdminController(db, sessions);
    Map<String, Object> admin = new HashMap<>();
    admin.put("id_client", null);
    admin.put("id_employe", 42);
    admin.put("role", "admin");
    when(db.queryForList(contains("where c.id_compte=?"), eq(10))).thenReturn(List.of(admin));
    when(db.queryForObject(contains("select exists"), eq(Boolean.class), eq(42), eq("users.manage")))
        .thenReturn(true);
    when(db.queryForList(contains("select id_compte from employe_compte"),
        eq(Integer.class), eq(42))).thenReturn(List.of(10));

    ResponseStatusException error = assertThrows(ResponseStatusException.class,
        () -> controller.updateEmployee("Bearer " + sessions.open(10), 42,
            Map.of("statut", "bloque")));

    assertEquals(HttpStatus.BAD_REQUEST, error.getStatusCode());
  }

  @Test
  void deletingAReferenceRequiresAdminPermissionAndWritesAudit() {
    JdbcTemplate db = mock(JdbcTemplate.class);
    Sessions sessions = new Sessions(db);
    AdminController controller = new AdminController(db, sessions);
    Map<String, Object> admin = new HashMap<>();
    admin.put("id_client", null);
    admin.put("id_employe", 42);
    admin.put("role", "admin");
    when(db.queryForList(contains("where c.id_compte=?"), eq(10))).thenReturn(List.of(admin));
    when(db.queryForObject(contains("select exists"), eq(Boolean.class), eq(42), eq("users.manage")))
        .thenReturn(true);
    when(db.queryForObject(contains("select set_config"), eq(String.class), eq("10")))
        .thenReturn("10");
    when(db.update(contains("delete from equipement"), eq(99))).thenReturn(1);
    when(db.update(contains("insert into journal_audit"), eq(10), eq("equipement"),
        eq("99"), eq(99))).thenReturn(1);

    Map<String, Object> result = controller.delete(
        "Bearer " + sessions.open(10), "equipement", 99);

    assertEquals("Enregistrement supprimé.", result.get("message"));
    verify(db, times(1)).update(contains("delete from equipement"), eq(99));
    verify(db).update(contains("insert into journal_audit"), eq(10), eq("equipement"),
        eq("99"), eq(99));
  }

  @Test
  void deletingEmployeeIsLogicalAndRevokesItsAccountSession() {
    JdbcTemplate db = mock(JdbcTemplate.class);
    Sessions sessions = new Sessions(db);
    AdminController controller = new AdminController(db, sessions);
    Map<String, Object> admin = new HashMap<>();
    admin.put("id_client", null);
    admin.put("id_employe", 42);
    admin.put("role", "admin");
    when(db.queryForList(contains("where c.id_compte=?"), eq(10))).thenReturn(List.of(admin));
    when(db.queryForObject(contains("select exists"), eq(Boolean.class), eq(42), eq("users.manage")))
        .thenReturn(true);
    when(db.queryForObject(contains("select exists(select 1 from employe where id_employe=?)"),
        eq(Boolean.class), eq(7))).thenReturn(true);
    when(db.queryForObject(contains("select set_config"), eq(String.class), eq("10")))
        .thenReturn("10");
    when(db.queryForList(contains("select id_compte from employe_compte where id_employe=?"),
        eq(Integer.class), eq(7), eq(7))).thenReturn(List.of(51));

    String adminToken = "Bearer " + sessions.open(10);
    String employeeToken = "Bearer " + sessions.open(51);
    Map<String, Object> result = controller.delete(adminToken, "employes", 7);

    assertEquals("Employé supprimé logiquement; son compte et son historique sont conservés.",
        result.get("message"));
    assertEquals(HttpStatus.UNAUTHORIZED,
        assertThrows(ResponseStatusException.class, () -> sessions.require(employeeToken)).getStatusCode());
    verify(db).update(contains("update compte set statut='desactive'"), eq(7), eq(7));
    verify(db).update(contains("insert into journal_audit"),
        eq(10), eq("7"), eq(7));
  }

  @Test
  void genericAdminTablesUseTheCurrentSchemaColumnNames() {
    JdbcTemplate db = mock(JdbcTemplate.class);
    Sessions sessions = new Sessions(db);
    AdminController controller = new AdminController(db, sessions);
    Map<String, Object> admin = new HashMap<>();
    admin.put("id_client", null);
    admin.put("id_employe", 42);
    admin.put("role", "admin");
    when(db.queryForList(contains("where c.id_compte=?"), eq(10))).thenReturn(List.of(admin));
    when(db.queryForObject(contains("select exists"), eq(Boolean.class), eq(42), eq("users.manage")))
        .thenReturn(true);
    when(db.queryForList("select * from evenement order by date_debut,titre"))
        .thenReturn(List.of(Map.of("id_evenement", 1)));
    when(db.queryForList("select * from faq order by ordre_affichage,id_faq"))
        .thenReturn(List.of(Map.of("id_faq", 1)));

    assertEquals(List.of(Map.of("id_evenement", 1)),
        controller.list("Bearer " + sessions.open(10), "evenement"));
    assertEquals(List.of(Map.of("id_faq", 1)),
        controller.list("Bearer " + sessions.open(10), "faq"));
  }
}
