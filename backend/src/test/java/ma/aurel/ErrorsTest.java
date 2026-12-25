package ma.aurel;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;

import java.lang.reflect.Method;
import java.sql.SQLException;
import org.junit.jupiter.api.Test;
import org.springframework.core.MethodParameter;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.BadSqlGrammarException;
import org.springframework.web.bind.MissingRequestHeaderException;
import org.springframework.web.bind.annotation.RequestHeader;

class ErrorsTest {
  @Test
  void missingAuthorizationHeaderIsUnauthorized() throws NoSuchMethodException {
    Method endpoint = ErrorsTest.class.getDeclaredMethod("endpoint", String.class);
    var error = new MissingRequestHeaderException("Authorization", new MethodParameter(endpoint, 0));

    var response = new Errors().missingHeader(error);

    assertEquals(HttpStatus.UNAUTHORIZED, response.getStatusCode());
    assertEquals("Authentification requise.", response.getBody().get("message"));
  }

  @Test
  void databaseErrorsNeverExposeSqlDetails() {
    var error = new BadSqlGrammarException(
        "reservation", "insert into reservation_spa", new SQLException("ERROR: column secret_field does not exist"));

    var response = new Errors().sql(error);

    assertEquals(HttpStatus.INTERNAL_SERVER_ERROR, response.getStatusCode());
    assertEquals("Une erreur technique est survenue. Veuillez réessayer.",
        response.getBody().get("message"));
    assertFalse(response.getBody().get("message").contains("secret_field"));
  }

  private void endpoint(@RequestHeader("Authorization") String authorization) {}
}
