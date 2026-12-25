package ma.aurel;

import java.util.*;
import java.util.concurrent.ConcurrentHashMap;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;
import org.springframework.web.server.ResponseStatusException;

/** Jetons temporaires de reinitialisation de mot de passe (valides 10 minutes). */
@Component
public class ResetTokens {
  private record Entry(int compte, long expire) {}
  private final Map<String, Entry> map = new ConcurrentHashMap<>();

  /** Cree un jeton lie a un compte. Valable 10 minutes. */
  public String open(int compte) {
    String token = UUID.randomUUID().toString();
    map.put(token, new Entry(compte, System.currentTimeMillis() + 10 * 60_000L));
    return token;
  }

  /** Valide le jeton, le consomme (suppression) et retourne le compte associe. */
  public int require(String token) {
    Entry e = token == null ? null : map.get(token);
    if (e == null || e.expire() < System.currentTimeMillis())
      throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Code de reinitialisation expire ou invalide.");
    map.remove(token);
    return e.compte;
  }

  /** Invalide tous les jetons lies a un compte. */
  public void close(int compte) {
    map.values().removeIf(v -> v.compte == compte);
  }
}
