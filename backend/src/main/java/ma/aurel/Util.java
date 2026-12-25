package ma.aurel;

import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

/** Lecture des champs envoyes par le client. */
public final class Util {
  private Util() {}
  public static String text(Map<String, ?> body, String key) {
    Object v = body.get(key);
    if (v == null || v.toString().isBlank())
      throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Champ obligatoire : " + key);
    return v.toString().trim();
  }
  public static int number(Map<String, ?> body, String key) {
    try { return Integer.parseInt(text(body, key)); }
    catch (NumberFormatException e) { throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Nombre invalide : " + key); }
  }
}
