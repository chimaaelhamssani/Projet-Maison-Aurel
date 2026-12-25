package ma.aurel;

import java.util.*;
import java.util.concurrent.ConcurrentHashMap;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;
import org.springframework.web.server.ResponseStatusException;

/** Sessions par jeton (gardees en memoire : on se reconnecte apres un redemarrage). */
@Component
public class Sessions {
  /** Utilisateur connecte : role = "client" ou le code_role de l'employe. */
  public record User(int compte, Integer client, Integer employe, String role) {}
  private record Entry(int compte, long expire) {}
  private final Map<String, Entry> map = new ConcurrentHashMap<>();
  private final JdbcTemplate db;
  public Sessions(JdbcTemplate db) { this.db = db; }

  public String open(int compte) {
    String token = UUID.randomUUID().toString();
    map.put(token, new Entry(compte, System.currentTimeMillis() + 8 * 3600_000L));
    return token;
  }

  public void closeAll(int compte) { map.values().removeIf(e -> e.compte() == compte); }

  public boolean isDeletedEmployeeAccount(int compte) {
    return Boolean.TRUE.equals(db.queryForObject("""
        select exists(
          select 1 from employe e
          join journal_audit a on a.entite='employe'
            and a.id_entite=e.id_employe::text
            and a.action='admin.delete'
            and a.details->>'suppression_logique'='true'
          where e.id_compte=?
        ) or exists(
          select 1 from employe_compte ec
          join journal_audit a on a.entite='employe'
            and a.id_entite=ec.id_employe::text
            and a.action='admin.delete'
            and a.details->>'suppression_logique'='true'
          where ec.id_compte=?
        )
        """, Boolean.class, compte, compte));
  }

  public boolean isDeletedEmployee(int employe) {
    return Boolean.TRUE.equals(db.queryForObject("""
        select exists(
          select 1 from journal_audit
          where entite='employe' and id_entite=?
            and action='admin.delete'
            and details->>'suppression_logique'='true'
        )
        """, Boolean.class, Integer.toString(employe)));
  }

  /** Verifie une permission persistante affectee au role PostgreSQL de l'employe. */
  public User requirePermission(String header, String permission) {
    User u = require(header);
    if (u.employe() == null || !hasPermission(u, permission))
      throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Permission requise : " + permission);
    return u;
  }

  public User requireAnyPermission(String header, String... permissions) {
    User u = require(header);
    for (String permission : permissions)
      if (hasPermission(u, permission)) return u;
    throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Aucune permission ne permet cette opération.");
  }

  public boolean hasPermission(User user, String permission) {
    if (user.employe() == null) return false;
    Boolean allowed = db.queryForObject("""
        select exists(
          select 1
          from employe e
          join role_permission rp using (id_role)
          where e.id_employe = ?
            and rp.code_permission = ?
            and rp.actif
        )""", Boolean.class, user.employe(), permission);
    return Boolean.TRUE.equals(allowed);
  }

  /** Verifie le jeton, le statut du compte et (si precise) le role. */
  public User require(String header, String... roles) {
    Entry e = header == null ? null : map.get(header.replace("Bearer ", ""));
    if (e == null || e.expire() < System.currentTimeMillis())
      throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Connectez-vous.");
    var rows = db.queryForList("""
        select cl.id_client, e.id_employe, coalesce(r.code_role,'client') as role
        from compte c left join client cl on cl.id_compte=c.id_compte
        left join employe_compte ec on ec.id_compte=c.id_compte
        left join employe e on e.id_employe=ec.id_employe
        left join role r on r.id_role=e.id_role
        where c.id_compte=? and c.statut='actif'
          and not exists(
            select 1 from employe e_deleted
            join journal_audit a on a.entite='employe'
              and a.id_entite=e_deleted.id_employe::text
              and a.action='admin.delete'
              and a.details->>'suppression_logique'='true'
            where e_deleted.id_compte=c.id_compte
          )
          and not exists(
            select 1 from employe_compte ec_deleted
            join journal_audit a on a.entite='employe'
              and a.id_entite=ec_deleted.id_employe::text
              and a.action='admin.delete'
              and a.details->>'suppression_logique'='true'
            where ec_deleted.id_compte=c.id_compte
          )""", e.compte());
    if (rows.isEmpty()) throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Compte bloque.");
    var m = rows.get(0);
    User u = new User(e.compte(), (Integer) m.get("id_client"), (Integer) m.get("id_employe"), (String) m.get("role"));
    if (roles.length > 0 && !List.of(roles).contains(u.role()))
      throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Acces refuse pour votre role.");
    return u;
  }
}
