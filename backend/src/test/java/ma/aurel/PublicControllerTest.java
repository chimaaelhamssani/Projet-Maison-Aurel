package ma.aurel;

import static org.junit.jupiter.api.Assertions.assertArrayEquals;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.contains;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;

import java.util.Map;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.server.ResponseStatusException;

class PublicControllerTest {
  private JdbcTemplate db;
  private PublicController controller;

  @BeforeEach
  void setUp() {
    db = mock(JdbcTemplate.class);
    controller = new PublicController(db, new Sessions(db));
  }

  @Test
  void newsletterRequiresConsentBeforeWriting() {
    ResponseStatusException error = assertThrows(ResponseStatusException.class, () ->
        controller.contact(Map.of(
            "type", "newsletter",
            "email", "guest@example.invalid",
            "message", "Consentement à la newsletter")));

    assertEquals(HttpStatus.BAD_REQUEST, error.getStatusCode());
    verify(db, never()).update(contains("insert into reclamation"), org.mockito.ArgumentMatchers.<Object[]>any());
  }

  @Test
  void newsletterPersistsConsentAlongsideContactDetails() {
    controller.contact(Map.of(
        "type", "newsletter",
        "consentement", true,
        "email", "guest@example.invalid",
        "message", "Consentement à la newsletter"));

    ArgumentCaptor<Object[]> arguments = ArgumentCaptor.forClass(Object[].class);
    verify(db).update(contains("insert into reclamation"), arguments.capture());
    assertArrayEquals(new Object[] {
        "autre", "Consentement à la newsletter", "newsletter", "Visiteur",
        "guest@example.invalid", true
    }, arguments.getValue());
  }
}
