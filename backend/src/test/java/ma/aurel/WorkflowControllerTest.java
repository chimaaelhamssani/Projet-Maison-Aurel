package ma.aurel;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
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
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

class WorkflowControllerTest {
  @Test
  void employeeListingJoinsAccountsThroughTheLinkTableExplicitly() {
    JdbcTemplate db = mock(JdbcTemplate.class);
    Sessions sessions = new Sessions(db);
    WorkflowController controller = new WorkflowController(db, sessions);
    Map<String, Object> user = new HashMap<>();
    user.put("id_client", null);
    user.put("id_employe", 42);
    user.put("role", "admin");
    when(db.queryForList(contains("where c.id_compte=?"), eq(10))).thenReturn(List.of(user));
    when(db.queryForObject(contains("select exists"), eq(Boolean.class),
        eq(42), eq("users.manage"))).thenReturn(true);
    when(db.queryForList(argThat(sql -> sql.contains("from employe e")
        && sql.contains("join employe_compte ec on ec.id_employe=e.id_employe")
        && sql.contains("join compte c on c.id_compte=ec.id_compte")))).thenReturn(List.of());

    assertEquals(List.of(), controller.employees("Bearer " + sessions.open(10)));

    verify(db).queryForList(argThat(sql -> sql.contains("join employe_compte ec on ec.id_employe=e.id_employe")
        && sql.contains("join compte c on c.id_compte=ec.id_compte")));
  }

  @Test
  void auditExcludesDemoClientAccountEmails() {
    JdbcTemplate db = mock(JdbcTemplate.class);
    Sessions sessions = new Sessions(db);
    WorkflowController controller = new WorkflowController(db, sessions);
    String header = "Bearer " + sessions.open(10);
    Map<String, Object> user = new HashMap<>();
    user.put("id_client", null);
    user.put("id_employe", 42);
    user.put("role", "admin");
    when(db.queryForList(contains("where c.id_compte=?"), eq(10))).thenReturn(List.of(user));
    when(db.queryForObject(contains("select exists("), eq(Boolean.class), eq(42), eq("logs.view")))
        .thenReturn(true);
    when(db.queryForList(argThat(sql -> sql.contains("from journal_audit a")))).thenReturn(List.of());

    controller.audit(header);

    verify(db).queryForList(argThat(sql -> sql.contains("demo.client%@maison-aurel.test")
        && sql.contains("%@demo.maison-aurel.test")));
  }

  @Test
  void laundryOrdersSerializeAggregatedArticlesAsJsonText() {
    JdbcTemplate db = mock(JdbcTemplate.class);
    Sessions sessions = new Sessions(db);
    WorkflowController controller = new WorkflowController(db, sessions);
    String header = "Bearer " + sessions.open(10);
    Map<String, Object> user = new HashMap<>();
    user.put("id_client", null);
    user.put("id_employe", 42);
    user.put("role", "admin");
    when(db.queryForList(contains("where c.id_compte=?"), eq(10))).thenReturn(List.of(user));
    when(db.queryForObject(contains("select exists"), eq(Boolean.class),
        eq(42), eq("users.manage"))).thenReturn(true);
    when(db.queryForList(argThat(sql -> sql.contains("json_agg")
        && sql.contains("::text as articles")), any(Object[].class))).thenReturn(List.of());

    assertEquals(List.of(), controller.laundryOrders(header));

    verify(db).queryForList(argThat(sql -> sql.contains("json_agg")
        && sql.contains("::text as articles")
        && !sql.contains("d.id_offre")
        && !sql.contains("montant_remise")
        && !sql.contains("join offre")), any(Object[].class));
  }

  @Test
  void fnbCannotReadLaundryOrders() {
    JdbcTemplate db = mock(JdbcTemplate.class);
    Sessions sessions = new Sessions(db);
    WorkflowController controller = new WorkflowController(db, sessions);
    String header = "Bearer " + sessions.open(10);
    Map<String, Object> user = new HashMap<>();
    user.put("id_client", null);
    user.put("id_employe", 42);
    user.put("role", "fnb");
    when(db.queryForList(contains("where c.id_compte=?"), eq(10))).thenReturn(List.of(user));
    when(db.queryForObject(contains("select exists"), eq(Boolean.class),
        eq(42), eq("laundry.manage"))).thenReturn(false);
    when(db.queryForObject(contains("select exists"), eq(Boolean.class),
        eq(42), eq("finance.view"))).thenReturn(false);
    when(db.queryForObject(contains("select exists"), eq(Boolean.class),
        eq(42), eq("frontdesk.manage"))).thenReturn(false);
    when(db.queryForObject(contains("select exists"), eq(Boolean.class),
        eq(42), eq("users.manage"))).thenReturn(false);

    ResponseStatusException error = assertThrows(ResponseStatusException.class,
        () -> controller.laundryOrders(header));

    assertEquals(HttpStatus.FORBIDDEN, error.getStatusCode());
  }
}
