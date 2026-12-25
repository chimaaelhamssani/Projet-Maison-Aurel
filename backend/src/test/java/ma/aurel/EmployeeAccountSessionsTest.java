package ma.aurel;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.ArgumentMatchers.argThat;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

import java.util.HashMap;
import java.util.List;
import java.util.Map;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;

class EmployeeAccountSessionsTest {
  @Test
  void secondaryAccountResolvesToItsEmployeeProfileAndRole() {
    JdbcTemplate db = mock(JdbcTemplate.class);
    Sessions sessions = new Sessions(db);
    String token = sessions.open(101);
    Map<String, Object> row = new HashMap<>();
    row.put("id_client", null);
    row.put("id_employe", 27);
    row.put("role", "finance");
    when(db.queryForList(argThat(sql ->
        sql.contains("left join employe_compte ec on ec.id_compte=c.id_compte")
            && sql.contains("left join employe e on e.id_employe=ec.id_employe")
            && sql.contains("where c.id_compte=?")), eq(101)))
        .thenReturn(List.of(row));

    Sessions.User user = sessions.require("Bearer " + token);

    assertEquals(101, user.compte());
    assertEquals(27, user.employe());
    assertEquals("finance", user.role());
  }
}
