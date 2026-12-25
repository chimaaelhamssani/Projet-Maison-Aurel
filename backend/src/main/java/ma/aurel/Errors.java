package ma.aurel;

import java.util.Map;
import org.springframework.dao.DataAccessException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.MissingRequestHeaderException;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

/** Transforme les erreurs (y compris celles des triggers SQL) en messages clairs. */
@RestControllerAdvice
public class Errors {
  @ExceptionHandler(ResponseStatusException.class)
  public ResponseEntity<Map<String, String>> status(ResponseStatusException e) {
    return ResponseEntity.status(e.getStatusCode()).body(Map.of("message", String.valueOf(e.getReason())));
  }

  @ExceptionHandler(MissingRequestHeaderException.class)
  public ResponseEntity<Map<String, String>> missingHeader(MissingRequestHeaderException e) {
    if ("Authorization".equalsIgnoreCase(e.getHeaderName()))
      return ResponseEntity.status(HttpStatus.UNAUTHORIZED).body(Map.of("message", "Authentification requise."));
    return ResponseEntity.badRequest().body(Map.of("message", "En-tête requis manquant."));
  }

  @ExceptionHandler(DataAccessException.class)
  public ResponseEntity<Map<String, String>> sql(DataAccessException e) {
    String m = String.valueOf(e.getMostSpecificCause().getMessage()).split("\n")[0];
    HttpStatus status = HttpStatus.BAD_REQUEST;
    if (m.contains("compte_email_key") || m.contains("clé dupliquée") || m.contains("duplicate key"))
      m = "Un compte existe déjà avec cet e-mail.";
    else if (m.contains("foreign key")) m = "Operation impossible : donnee liee a d'autres enregistrements.";
    else if (m.contains("exclusion constraint")) m = "Chevauchement de dates.";
    else {
      status = HttpStatus.INTERNAL_SERVER_ERROR;
      m = "Une erreur technique est survenue. Veuillez réessayer.";
    }
    return ResponseEntity.status(status).body(Map.of("message", m));
  }
}
