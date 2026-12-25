package ma.aurel;

import java.time.LocalDate;
import java.time.LocalTime;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

/** Prefererences client, blanchisserie, demandes de service, shifts et audit PostgreSQL. */
@RestController
@RequestMapping("/api")
public class WorkflowController {
  private final JdbcTemplate db;
  private final Sessions sessions;
  private final MailService mail;

  public WorkflowController(JdbcTemplate db, Sessions sessions) { this(db, sessions, null); }

  @Autowired
  public WorkflowController(JdbcTemplate db, Sessions sessions, MailService mail) {
    this.db = db;
    this.sessions = sessions;
    this.mail = mail;
  }

  @GetMapping("/client/options")
  public List<Map<String, Object>> clientOptions(@RequestHeader("Authorization") String header) {
    var user = sessions.require(header, "client");
    requireClient(user);
    return db.queryForList("""
        select o.id_client_option,o.code_option,o.id_categorie,o.valeur_texte,o.valeur_booleenne,
               c.libelle as categorie
        from client_option o
        left join categorie_chambre c using (id_categorie)
        where o.id_client=? and o.actif
          and (c.id_categorie is null or """ + DemoFilters.category("c") + """
          )
        order by o.code_option, c.libelle
        """, user.client());
  }

  @GetMapping("/notifications")
  public List<Map<String, Object>> notifications(@RequestHeader("Authorization") String header) {
    var user = sessions.require(header, "client");
    int client = requireClient(user);
    return db.queryForList("""
        select *
        from (
          select 'reservation'::text as type_notification,
                 'Réservation n° ' || r.num_reservation::text as titre,
                 'Votre réservation est passée au statut « ' || r.statut || ' ».'
                   as message,
                 r.date_reservation::timestamp as date_notification,
                 'reservations.html'::text as lien
          from reservation r
          where r.id_client=?
          union all
          select 'paiement',
                 'Paiement enregistré',
                 'Un paiement de ' || p.montant::text || ' € a été enregistré.',
                 p.date_paiement,
                 'releve.html'
          from paiement p
          join reservation r using(num_reservation)
          where r.id_client=?
          union all
          select 'reclamation',
                 'Demande n° ' || q.id_reclamation::text,
                 'Votre demande est « ' || q.statut || ' ».',
                 coalesce(
                   (select max(a.date_action) from journal_audit a
                    where a.entite='reclamation'
                      and a.id_entite=q.id_reclamation::text),
                   q.date_reclamation
                 ),
                 'remarques.html'
          from reclamation q
          where q.id_client=? and q.type_interaction in ('reclamation','remarque')
          union all
          select 'blanchisserie',
                 'Commande de linge',
                 'Votre commande de linge est « ' || d.statut || ' ».',
                 d.date_modification,
                 'blanchisserie.html'
          from demande_lavage d
          where d.id_client=?
        ) notifications
        order by date_notification desc
        limit 30
        """, client, client, client, client);
  }

  @PutMapping("/client/options")
  @Transactional
  public List<Map<String, Object>> saveClientOptions(
      @RequestHeader("Authorization") String header, @RequestBody Map<String, Object> body) {
    var user = sessions.require(header, "client");
    int client = requireClient(user);
    setActor(user);
    String pillow = Util.text(body, "type_oreiller");
    if (!List.of("Standard", "Ferme", "Mœlleux").contains(pillow))
      throw bad("Type d'oreiller invalide.");
    saveOption(client, "type_oreiller", pillow, null, null);
    saveOption(client, "depart_tardif", null,
        Boolean.TRUE.equals(body.get("depart_tardif")), null);
    Object note = body.get("autre");
    saveOption(client, "autre", note == null ? "" : note.toString().trim(), null, null);
    return clientOptions(header);
  }

  @PostMapping("/client/supprimer-compte")
  @Transactional
  public Map<String, Object> deleteClientAccount(@RequestHeader("Authorization") String header) {
    var user = sessions.require(header, "client");
    int client = requireClient(user);
    setActor(user);
    int changed = db.update("""
        update client set statut_compte='supprime'
        where id_client=? and statut_compte='actif'
        """, client);
    if (changed == 0)
      throw new ResponseStatusException(HttpStatus.CONFLICT, "Le compte client est déjà supprimé.");
    db.update("update compte set statut='desactive' where id_compte=?", user.compte());
    sessions.closeAll(user.compte());
    return Map.of("message", "Compte désactivé; les données historiques sont conservées.");
  }

  @PostMapping("/client/favoris/{categorie}")
  @Transactional
  public Map<String, Object> addFavorite(
      @RequestHeader("Authorization") String header, @PathVariable int categorie) {
    var user = sessions.require(header, "client");
    int client = requireClient(user);
    setActor(user);
    if (!Boolean.TRUE.equals(db.queryForObject("""
        select exists(select 1 from categorie_chambre c where c.id_categorie=? and
        """ + DemoFilters.category("c") + ")",
        Boolean.class, categorie)))
      throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Catégorie introuvable.");
    db.update("""
        update client_option set actif=false,date_modification=now()
        where id_client=? and code_option='favori' and id_categorie=? and actif
        """, client, categorie);
    db.update("""
        insert into client_option(id_client,code_option,id_categorie)
        values(?,'favori',?)
        """, client, categorie);
    return Map.of("message", "Favori enregistré.");
  }

  @DeleteMapping("/client/favoris/{categorie}")
  @Transactional
  public Map<String, Object> removeFavorite(
      @RequestHeader("Authorization") String header, @PathVariable int categorie) {
    var user = sessions.require(header, "client");
    int client = requireClient(user);
    setActor(user);
    db.update("""
        update client_option set actif=false,date_modification=now()
        where id_client=? and code_option='favori' and id_categorie=? and actif
        """, client, categorie);
    return Map.of("message", "Favori retiré.");
  }

  @GetMapping("/shifts")
  public List<Map<String, Object>> shifts(@RequestHeader("Authorization") String header) {
    var user = sessions.require(header);
    if (sessions.hasPermission(user, "shifts.manage"))
      return db.queryForList("""
          select p.*, e.prenom, e.nom,
                 er.prenom as prenom_remplacant, er.nom as nom_remplacant,
                 r.departement
          from planning_shift p
          join employe e on e.id_employe=p.id_employe
          join role r using (id_role)
          left join employe er on er.id_employe=p.id_employe_remplacant
          where """ + DemoFilters.employee("e") + """
            and (er.id_employe is null or """ + DemoFilters.employee("er") + """
          )
          order by p.jour desc,p.heure_debut,e.nom,e.prenom
          """);
    if (user.employe() == null)
      throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Accès au planning refusé.");
    return db.queryForList("""
        select p.*, e.prenom, e.nom,
               er.prenom as prenom_remplacant, er.nom as nom_remplacant,
               r.departement
        from planning_shift p
        join employe e on e.id_employe=p.id_employe
        join role r using (id_role)
        left join employe er on er.id_employe=p.id_employe_remplacant
        where (p.id_employe=? or p.id_employe_remplacant=?)
          and """ + DemoFilters.employee("e") + """
          and (er.id_employe is null or """ + DemoFilters.employee("er") + """
        )
        order by p.jour desc,p.heure_debut,e.nom,e.prenom
        """, user.employe(), user.employe());
  }

  @PostMapping("/shifts")
  @Transactional
  public Map<String, Object> createShift(
      @RequestHeader("Authorization") String header, @RequestBody Map<String, Object> body) {
    var user = sessions.requirePermission(header, "shifts.manage");
    setActor(user);
    boolean absent = Boolean.TRUE.equals(body.get("absence"));
    Object replacement = body.get("id_employe_remplacant");
    requireVisibleEmployee(Util.number(body, "id_employe"));
    if (replacement != null) requireVisibleEmployee(number(replacement, "id_employe_remplacant"));
    return db.queryForMap("""
        insert into planning_shift(id_employe,jour,heure_debut,heure_fin,poste,absence,
                                   motif_absence,id_employe_remplacant)
        values(?,?,?::time,?,?,?, ?,?)
        returning *
        """,
        Util.number(body, "id_employe"), date(Util.text(body, "jour")),
        time(Util.text(body, "heure_debut")), time(Util.text(body, "heure_fin")),
        Util.text(body, "poste"), absent, body.get("motif_absence"),
        replacement == null ? null : number(replacement, "id_employe_remplacant"));
  }

  @PutMapping("/shifts/{id}/annuler")
  @Transactional
  public Map<String, Object> cancelShift(
      @RequestHeader("Authorization") String header, @PathVariable long id) {
    var user = sessions.requirePermission(header, "shifts.manage");
    setActor(user);
    int count = db.update("""
        update planning_shift p set statut='annulee'
        where p.id_shift=? and p.statut='planifie'
          and exists(select 1 from employe e where e.id_employe=p.id_employe and
        """ + DemoFilters.employee("e") + ")",
        id);
    if (count == 0) throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Shift introuvable ou déjà annulé.");
    return Map.of("message", "Shift annulé.");
  }

  @GetMapping("/rooms")
  public List<Map<String, Object>> rooms(@RequestHeader("Authorization") String header) {
    sessions.requireAnyPermission(header, "rooms.status", "users.manage");
    return db.queryForList("""
        select * from v_etat_chambres where categorie not ilike '%[DÉMO]%'
        order by categorie,num_chambre
        """);
  }

  @PutMapping("/rooms/{room}/status")
  @Transactional
  public Map<String, Object> updateRoomStatus(
      @RequestHeader("Authorization") String header, @PathVariable int room,
      @RequestBody Map<String, Object> body) {
    var user = sessions.requirePermission(header, "rooms.status");
    String status = Util.text(body, "etat");
    if (!List.of("sale", "propre", "inspectee", "prete", "hors_service").contains(status))
      throw bad("État de chambre invalide.");
    setActor(user);
    int updated = db.update("""
        update chambre ch set etat=?
        where ch.num_chambre=?
          and exists(select 1 from categorie_chambre c where c.id_categorie=ch.id_categorie and
            """ + DemoFilters.category("c") + """
          )
          and not exists(
            select 1 from reservation r join sejour s using (num_reservation)
            where r.num_chambre=ch.num_chambre and s.date_checkout is null
          )
        """, status, room);
    if (updated == 0)
      throw new ResponseStatusException(HttpStatus.CONFLICT,
          "Chambre introuvable ou occupée par un séjour en cours.");
    return db.queryForMap("select * from v_etat_chambres where num_chambre=?", room);
  }

  @GetMapping("/service-requests")
  public List<Map<String, Object>> serviceRequests(
      @RequestHeader("Authorization") String header) {
    var user = sessions.require(header);
    if (user.role().equals("client")) {
      int client = requireClient(user);
      return db.queryForList("""
          select c.num_sejour,c.id_service,c.date_heure::text as date_heure,
                 c.quantite,c.prix_applique,c.statut,c.type_flux,c.id_commande,
                 c.article,c.express,s.libelle,s.type_service,r.id_client
          from consommer c
          join service s using (id_service)
          join sejour sj using (num_sejour)
          join reservation r using (num_reservation)
          where c.type_flux='demande_service' and r.id_client=?
            and """ + DemoFilters.service("s") + """
            and """ + DemoFilters.reservation("r") + """
          order by s.libelle,c.date_heure desc
          """, client);
    }
    if (user.employe() == null)
      throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Accès aux demandes refusé.");
    List<String> types = serviceTypes(user.role());
    if (types.isEmpty() && !sessions.hasPermission(user, "requests.manage"))
      throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Accès aux demandes refusé.");
    if (types.isEmpty())
      return db.queryForList("""
          select c.num_sejour,c.id_service,c.date_heure::text as date_heure,
                 c.quantite,c.prix_applique,c.statut,c.type_flux,c.id_commande,
                 c.article,c.express,s.libelle,s.type_service,r.id_client,cl.nom,cl.prenom
          from consommer c join service s using (id_service)
          join sejour sj using (num_sejour) join reservation r using (num_reservation)
          join client cl using (id_client)
          where c.type_flux='demande_service' and """ + DemoFilters.service("s") + """
            and """ + DemoFilters.reservation("r") + """
          order by s.libelle,cl.nom,cl.prenom,c.date_heure desc
          """);
    String placeholders = String.join(",", java.util.Collections.nCopies(types.size(), "?"));
    List<Object> args = new ArrayList<>(types);
    return db.queryForList("""
        select c.num_sejour,c.id_service,c.date_heure::text as date_heure,
               c.quantite,c.prix_applique,c.statut,c.type_flux,c.id_commande,
               c.article,c.express,s.libelle,s.type_service,r.id_client,cl.nom,cl.prenom
        from consommer c join service s using (id_service)
        join sejour sj using (num_sejour) join reservation r using (num_reservation)
        join client cl using (id_client)
        where c.type_flux='demande_service' and """ + DemoFilters.service("s") + """
          and """ + DemoFilters.reservation("r") + """
          and s.type_service in (
        """ + placeholders + ") order by s.libelle,cl.nom,cl.prenom,c.date_heure desc", args.toArray());
  }

  @PostMapping("/service-requests")
  @Transactional
  public Map<String, Object> createServiceRequest(
      @RequestHeader("Authorization") String header, @RequestBody Map<String, Object> body) {
    var user = sessions.require(header, "client");
    int stay = Util.number(body, "num_sejour");
    requireOwnStay(user, stay);
    int service = Util.number(body, "id_service");
    if (db.queryForObject("select count(*) from service s where s.id_service=? and s.disponible and "
        + DemoFilters.service("s") + " and s.type_service <> 'blanchisserie'",
        Integer.class, service) == 0)
      throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Service indisponible.");
    setActor(user);
    return db.queryForMap("""
        insert into consommer(num_sejour,id_service,quantite,type_flux)
        values(?,?,?,'demande_service') returning *
        """, stay, service, Util.number(body, "quantite"));
  }

  @PutMapping("/service-requests/status")
  @Transactional
  public Map<String, Object> updateServiceRequest(
      @RequestHeader("Authorization") String header, @RequestBody Map<String, Object> body) {
    var user = sessions.require(header);
    if (user.employe() == null)
      throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Accès refusé.");
    int service = Util.number(body, "id_service");
    if (!sessions.hasPermission(user, "requests.manage")
        && !departmentServiceAllowed(user.role(), service))
      throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Ce service ne relève pas de votre département.");
    setActor(user);
    int count = db.update("""
        update consommer set statut=?
        where num_sejour=? and id_service=? and date_heure=?::timestamp
          and type_flux='demande_service'
          and exists(select 1 from service s where s.id_service=consommer.id_service and
        """ + DemoFilters.service("s") + """
          )
          and exists(select 1 from sejour sj join reservation r using(num_reservation)
            where sj.num_sejour=consommer.num_sejour and
        """ + DemoFilters.reservation("r") + """
          )
        """, Util.text(body, "statut"), Util.number(body, "num_sejour"), service,
        Util.text(body, "date_heure"));
    if (count == 0) throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Demande introuvable.");
    var updated = db.queryForMap("""
        select c.num_sejour,c.id_service,c.date_heure::text as date_heure,
               c.quantite,c.prix_applique,c.statut,c.type_flux,c.id_commande,
               c.article,c.express,s.libelle,s.type_service
        from consommer c join service s using (id_service)
        where c.num_sejour=? and c.id_service=? and c.date_heure=?::timestamp
        """, Util.number(body, "num_sejour"), service, Util.text(body, "date_heure"));
    if (mail != null) {
      db.queryForList("""
          select cl.email from sejour sj
          join reservation r using(num_reservation)
          join client cl using(id_client)
          where sj.num_sejour=?""", String.class, Util.number(body, "num_sejour"))
          .stream().findFirst().ifPresent(em ->
              mail.sendServiceRequestStatus(em, String.valueOf(updated.get("libelle")), String.valueOf(updated.get("statut"))));
    }
    return updated;
  }

  @GetMapping("/laundry/orders")
  public List<Map<String, Object>> laundryOrders(
      @RequestHeader("Authorization") String header) {
    var user = sessions.require(header);
    Integer clientFilter = null;
    if (user.role().equals("client")) {
      clientFilter = requireClient(user);
    } else {
      switch (user.role()) {
        case "admin" -> sessions.requirePermission(header, "users.manage");
        case "reception" -> sessions.requirePermission(header, "frontdesk.manage");
        case "finance" -> sessions.requirePermission(header, "finance.view");
        case "laundry" -> sessions.requirePermission(header, "laundry.manage");
        default -> throw new ResponseStatusException(HttpStatus.FORBIDDEN,
            "Accès aux commandes de blanchisserie refusé.");
      }
    }
    return db.queryForList("""
        select c.id_commande,c.num_sejour,min(c.date_heure) as date_commande,
               bool_or(c.express) as express,
               max(c.statut) as statut,
               sum(c.quantite*c.prix_applique) as montant,
               r.id_client,cl.nom,cl.prenom,
               json_agg(json_build_object(
                 'service',s.libelle,'article',c.article,'quantite',c.quantite,
                 'prix_unitaire',c.prix_applique,'statut',c.statut
               ) order by s.libelle,c.article)::text as articles
        from consommer c
        join sejour sj using (num_sejour)
        join reservation r using (num_reservation)
        join client cl using (id_client)
        join service s using (id_service)
        left join demande_lavage d using (id_commande)
        where c.type_flux='blanchisserie'
          and (?::integer is null or r.id_client=?)
          and """ + DemoFilters.service("s") + """
          and """ + DemoFilters.reservation("r") + """
        group by c.id_commande,c.num_sejour,r.id_client,cl.nom,cl.prenom
        order by min(c.date_heure) desc,cl.nom,cl.prenom
        """, clientFilter, clientFilter);
  }

  @PostMapping("/laundry/orders")
  @Transactional
  public Map<String, Object> createLaundryOrder(
      @RequestHeader("Authorization") String header, @RequestBody Map<String, Object> body) {
    var user = sessions.require(header, "client", "reception", "laundry");
    int stay = Util.number(body, "num_sejour");
    requireOwnStay(user, stay);
    String offerCode = body.get("code_offre") == null ? null : body.get("code_offre").toString().trim();
    Map<String, Object> offer = null;
    if (offerCode != null && !offerCode.isBlank()) {
      if (!"client".equals(user.role()))
        throw new ResponseStatusException(HttpStatus.FORBIDDEN,
            "Seul le client connecté peut utiliser son offre.");
      Map<String, Object> stayDates = OfferRules.activeStay(db, requireClient(user), stay);
      offer = OfferRules.requireServiceOffer(db, requireClient(user), offerCode, "blanchisserie",
          LocalDate.now(), OfferRules.stayDate(stayDates, "date_arrivee"),
          OfferRules.stayDate(stayDates, "date_depart"));
    }
    Object rawArticles = body.get("articles");
    if (!(rawArticles instanceof List<?> articles) || articles.isEmpty() || articles.size() > 20)
      throw bad("Une commande doit contenir de 1 à 20 articles.");
    boolean express = Boolean.TRUE.equals(body.get("express"));
    String preference = Util.text(body, "preference_retour");
    if (!List.of("plié", "sur cintre").contains(preference))
      throw bad("Préférence de retour invalide.");
    String instructions = body.get("instructions") == null ? null :
        body.get("instructions").toString().trim();
    if (instructions != null && instructions.isEmpty())
      instructions = null;
    if (instructions != null && instructions.length() > 1500)
      throw bad("Les instructions ne doivent pas dépasser 1500 caractères.");
    UUID order = UUID.randomUUID();
    setActor(user);
    Map<String, Object> stayData = db.queryForMap("""
        select r.id_client,r.num_chambre
        from sejour s join reservation r using(num_reservation)
        where s.num_sejour=? and s.date_checkout is null
        """, stay);
    db.update("""
        insert into demande_lavage(
          id_commande,num_sejour,id_client,num_chambre,express,statut,
          instructions,id_offre)
        values(?,?,?,?,?,'demandee',?,?)
        """, order, stay, stayData.get("id_client"), stayData.get("num_chambre"), express,
        "Préférence de retour : " + preference + (instructions == null ? "" : "\n" + instructions),
        offer == null ? null : offer.get("id_offre"));
    for (Object raw : articles) {
      if (!(raw instanceof Map<?, ?> item))
        throw bad("Article de blanchisserie invalide.");
      String name = requiredText(item, "article");
      String treatment = requiredText(item, "traitement");
      if (!List.of("Lavage","Repassage","Lavage et repassage","Nettoyage à sec").contains(treatment))
        throw bad("Traitement de blanchisserie invalide.");
      int quantity = number(item.get("quantite"), "quantite");
      if (quantity < 1 || quantity > 50 || name.length() > 120)
        throw bad("Article ou quantité invalide.");
      int service = number(item.get("id_service"), "id_service");
      if (db.queryForObject("""
          select count(*) from service s where s.id_service=? and s.disponible
            and s.type_service='blanchisserie' and
          """ + DemoFilters.service("s"), Integer.class, service) == 0)
        throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Prestation de blanchisserie indisponible.");
      var articleIds = db.queryForList("""
          select id_article from article_lavage
          where actif and (lower(code)=lower(?) or lower(libelle)=lower(?))
          order by id_article limit 1
          """, Integer.class, name, name);
      if (articleIds.isEmpty()) throw bad("Type de vêtement inconnu : " + name);
      int articleId = articleIds.get(0);
      if (db.queryForObject("select count(*) from tarif_lavage where id_article=? and id_service=?",
          Integer.class, articleId, service) == 0)
        throw bad("Aucun tarif enregistré pour cet article et ce traitement.");
      db.update("""
          insert into consommer(num_sejour,id_service,quantite,type_flux,id_commande,article,express,id_offre,id_article_lavage)
          values(?,?,?,'blanchisserie',?,?,?,?,?)
          """, stay, service, quantity, order, name + " · " + treatment, express,
          offer == null ? null : offer.get("id_offre"), articleId);
    }
    BigDecimal discount = BigDecimal.ZERO.setScale(2);
    if (offer != null) {
      BigDecimal rate = (BigDecimal) offer.get("taux_remise");
      db.update("""
          update consommer set prix_applique=round(prix_applique*(1-?/100),2)
          where id_commande=? and type_flux='blanchisserie'
          """, rate, order);
      BigDecimal gross = db.queryForObject("""
          select coalesce(sum(quantite*prix_applique),0)
          from consommer where id_commande=? and type_flux='blanchisserie'
          """, BigDecimal.class, order);
      BigDecimal originalGross = db.queryForObject("""
          select coalesce(sum(quantite*prix_unitaire*
            case when c.express then 1.5 else 1 end),0)
          from consommer c join service s using(id_service)
          where c.id_commande=? and c.type_flux='blanchisserie'
          """, BigDecimal.class, order);
      discount = originalGross.subtract(gross).setScale(2, RoundingMode.HALF_UP);
    }
    db.update("""
        update demande_lavage
        set total_pieces=(
              select coalesce(sum(quantite),0)::integer
              from consommer where id_commande=? and type_flux='blanchisserie'),
            total_prix=(
              select coalesce(sum(quantite*prix_applique),0)
              from consommer where id_commande=? and type_flux='blanchisserie'),
            montant_remise=?,
            date_collecte=coalesce(date_collecte,now()),
            date_modification=now()
        where id_commande=?
        """, order, order, discount, order);
    return Map.of("id_commande", order.toString(), "reference", order.toString(),
        "articles", laundryOrder(order));
  }

  @DeleteMapping("/laundry/orders/{id}")
  @Transactional
  public Map<String, Object> cancelLaundryOrder(
      @RequestHeader("Authorization") String header, @PathVariable UUID id) {
    var user = sessions.require(header, "client");
    int client = requireClient(user);
    List<Map<String, Object>> orders = db.queryForList("""
        select d.id_commande
        from demande_lavage d
        where d.id_commande=? and d.id_client=? and d.statut='demandee'
          and exists(select 1 from consommer c where c.id_commande=d.id_commande
            and c.type_flux='blanchisserie')
          and not exists(select 1 from consommer c where c.id_commande=d.id_commande
            and c.type_flux='blanchisserie' and c.statut<>'recue')
        for update
        """, id, client);
    if (orders.isEmpty())
      throw new ResponseStatusException(HttpStatus.CONFLICT,
          "Commande introuvable ou déjà prise en charge.");
    db.update("""
        update consommer set statut='annulee'
        where id_commande=? and type_flux='blanchisserie' and statut='recue'
        """, id);
    db.update("""
        update demande_lavage set statut='annulee',date_modification=now()
        where id_commande=? and id_client=? and statut='demandee'
        """, id, client);
    return Map.of("id_commande", id.toString(), "statut", "annulee");
  }

  @PutMapping("/laundry/orders/{id}/status")
  @Transactional
  public Map<String, Object> updateLaundryOrder(
      @RequestHeader("Authorization") String header, @PathVariable UUID id,
      @RequestBody Map<String, Object> body) {
    var user = sessions.requireAnyPermission(header, "laundry.manage", "frontdesk.manage");
    String status = Util.text(body, "statut");
    if (!List.of("lavage", "sechage", "repassage", "prete", "livree", "annulee").contains(status))
      throw bad("Statut de blanchisserie invalide.");
    setActor(user);
    int updated = db.update("""
        update consommer set statut=?
        where id_commande=? and type_flux='blanchisserie'
          and exists(select 1 from service s where s.id_service=consommer.id_service and
        """ + DemoFilters.service("s") + """
          )
          and exists(select 1 from sejour sj join reservation r using(num_reservation)
            where sj.num_sejour=consommer.num_sejour and
        """ + DemoFilters.reservation("r") + """
          )
        """, status, id);
    if (updated == 0) throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Commande introuvable.");
    int parentUpdated = db.update("""
        update demande_lavage
        set statut=case
              when ?='livree' then 'livree'
              when ?='prete' then 'prete'
              when ?='annulee' then 'annulee'
              else 'en_cours'
            end,
            date_retour=case when ?='livree' then coalesce(date_retour,now()) else date_retour end,
            date_modification=now()
        where id_commande=?
        """, status, status, status, status, id);
    if (parentUpdated == 0)
      throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Commande de blanchisserie introuvable.");
    return Map.of("id_commande", id.toString(), "articles", laundryOrder(id));
  }

  @GetMapping("/admin/role-permissions")
  public List<Map<String, Object>> rolePermissions(@RequestHeader("Authorization") String header) {
    sessions.requirePermission(header, "users.manage");
    return db.queryForList("""
        select r.id_role,r.code_role,r.libelle,r.departement,
               p.code_permission,p.actif
        from role_permission p join role r using (id_role)
        order by r.libelle,p.code_permission
        """);
  }

  @GetMapping("/admin/employes")
  public List<Map<String, Object>> employees(@RequestHeader("Authorization") String header) {
    sessions.requireAnyPermission(header, "users.manage", "shifts.manage");
    return db.queryForList("""
        select e.id_employe,e.nom,e.prenom,e.telephone,e.date_embauche,
               string_agg(c.email, ', ' order by ec.principal desc,c.email)
                 filter (where lower(c.email) not like '%@demo.maison-aurel.test') as email,
               case when exists(
                 select 1 from journal_audit a
                 where a.entite='employe' and a.id_entite=e.id_employe::text
                   and a.action='admin.delete'
                   and a.details->>'suppression_logique'='true'
               ) then 'supprime' else
                 string_agg(c.statut, ', ' order by ec.principal desc,c.email)
                   filter (where lower(c.email) not like '%@demo.maison-aurel.test')
               end as statut_compte,
               r.id_role,r.code_role,r.libelle as role,
               r.departement
        from employe e
        join employe_compte ec on ec.id_employe=e.id_employe
        join compte c on c.id_compte=ec.id_compte
        join role r on r.id_role=e.id_role
        where """ + DemoFilters.employee("e") + """
        group by e.id_employe,e.nom,e.prenom,e.telephone,e.date_embauche,
                 r.id_role,r.code_role,r.libelle,r.departement
        order by e.nom,e.prenom
        """);
  }

  @PostMapping("/admin/role-permissions/{idRole}/{permission}")
  @Transactional
  public Map<String, Object> addRolePermission(
      @RequestHeader("Authorization") String header, @PathVariable int idRole,
      @PathVariable String permission) {
    var user = sessions.requirePermission(header, "users.manage");
    if (!List.of("users.manage", "roles.view", "logs.view", "stats.global",
        "finance.view", "bookings.manage", "bookings.view", "frontdesk.manage",
        "charges.add", "rooms.status", "laundry.manage", "requests.manage",
        "shifts.manage").contains(permission))
      throw bad("Permission inconnue.");
    setActor(user);
    db.update("""
        insert into role_permission(id_role,code_permission,actif)
        values(?,?,true)
        on conflict(id_role,code_permission) do update set actif=true
        """, idRole, permission);
    return db.queryForMap("""
        select r.id_role,r.code_role,p.code_permission,p.actif
        from role_permission p join role r using (id_role)
        where p.id_role=? and p.code_permission=?
        """, idRole, permission);
  }

  @PutMapping("/admin/role-permissions/{idRole}/{permission}")
  @Transactional
  public Map<String, Object> setRolePermission(
      @RequestHeader("Authorization") String header, @PathVariable int idRole,
      @PathVariable String permission, @RequestBody Map<String, Object> body) {
    var user = sessions.requirePermission(header, "users.manage");
    setActor(user);
    int changed = db.update("""
        update role_permission set actif=?
        where id_role=? and code_permission=?
        """, Boolean.TRUE.equals(body.get("actif")), idRole, permission);
    if (changed == 0)
      throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Permission ou rôle introuvable.");
    return db.queryForMap("""
        select r.id_role,r.code_role,p.code_permission,p.actif
        from role_permission p join role r using (id_role)
        where p.id_role=? and p.code_permission=?
        """, idRole, permission);
  }

  @GetMapping("/admin/audit")
  public List<Map<String, Object>> audit(@RequestHeader("Authorization") String header) {
    sessions.requirePermission(header, "logs.view");
    return db.queryForList("""
        select id_audit,date_action,utilisateur_base,action,entite,id_entite,details
        from journal_audit a left join compte c using(id_compte)
        where (c.id_compte is null or """ + DemoFilters.account("c") + """
        )
          and coalesce(a.details::text,'') not ilike '%demo-seed%'
        order by date_action desc,id_audit desc limit 500
        """);
  }

  private List<Map<String, Object>> laundryOrder(UUID id) {
    return db.queryForList("""
        select c.num_sejour,s.libelle as service,c.article,c.quantite,c.prix_applique,c.statut
        from consommer c join service s using (id_service)
        join sejour sj using(num_sejour) join reservation r using(num_reservation)
        where c.id_commande=? and c.type_flux='blanchisserie'
          and """ + DemoFilters.service("s") + """
          and """ + DemoFilters.reservation("r") + """
        order by s.libelle,c.article
        """, id);
  }

  private void saveOption(int client, String code, String text, Boolean bool, Integer category) {
    db.update("""
        update client_option set actif=false,date_modification=now()
        where id_client=? and code_option=? and actif
          and coalesce(id_categorie,0)=coalesce(?,0)
        """, client, code, category);
    db.update("""
        insert into client_option(id_client,code_option,id_categorie,valeur_texte,valeur_booleenne)
        values(?,?,?,?,?)
        """, client, code, category, text, bool);
  }

  private int requireClient(Sessions.User user) {
    if (user.client() == null)
      throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Profil client introuvable.");
    return user.client();
  }

  private void requireVisibleEmployee(int employee) {
    boolean visible = Boolean.TRUE.equals(db.queryForObject("""
        select exists(select 1 from employe e where e.id_employe=? and
        """ + DemoFilters.employee("e") + ")",
        Boolean.class, employee));
    if (!visible) throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Employé introuvable.");
  }

  private void requireOwnStay(Sessions.User user, int stay) {
    boolean client = user.role().equals("client");
    String ownership = client ? " and r.id_client=? and s.date_checkout is null" : "";
    List<Object> args = new ArrayList<>();
    args.add(stay);
    if (client) args.add(user.client());
    if (db.queryForObject("""
        select exists(select 1 from sejour s join reservation r using (num_reservation)
                      where s.num_sejour=? and
        """ + DemoFilters.reservation("r") + ownership + ")",
        Boolean.class, args.toArray()) != Boolean.TRUE)
      throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Séjour en cours introuvable.");
  }

  private boolean departmentServiceAllowed(String role, int service) {
    List<String> types = serviceTypes(role);
    return !types.isEmpty() && db.queryForObject("""
        select exists(select 1 from service where id_service=? and type_service in (
        """ + String.join(",", java.util.Collections.nCopies(types.size(), "?")) + "))",
        Boolean.class, buildArgs(service, types)) == Boolean.TRUE;
  }

  private static List<Object> buildArgs(Object first, List<?> rest) {
    List<Object> args = new ArrayList<>();
    args.add(first);
    args.addAll(rest);
    return args;
  }

  private static List<String> serviceTypes(String role) {
    return switch (role) {
      case "fnb" -> List.of("restaurant", "spa");
      case "laundry" -> List.of("blanchisserie");
      case "housekeeping" -> List.of("chambre");
      default -> List.of();
    };
  }

  private void setActor(Sessions.User user) {
    db.queryForObject("select set_config('aurel.id_compte', ?, true)",
        String.class, Integer.toString(user.compte()));
  }

  private static LocalDate date(String value) {
    try { return LocalDate.parse(value); }
    catch (RuntimeException e) { throw bad("Date invalide (AAAA-MM-JJ)."); }
  }

  private static LocalTime time(String value) {
    try { return LocalTime.parse(value); }
    catch (RuntimeException e) { throw bad("Heure invalide (HH:MM)."); }
  }

  private static String requiredText(Map<?, ?> body, String key) {
    Object value = body.get(key);
    if (value == null || value.toString().isBlank())
      throw bad("Champ obligatoire : " + key);
    return value.toString().trim();
  }

  private static int number(Object value, String key) {
    try { return Integer.parseInt(String.valueOf(value)); }
    catch (RuntimeException e) { throw bad("Nombre invalide : " + key); }
  }

  private static ResponseStatusException bad(String message) {
    return new ResponseStatusException(HttpStatus.BAD_REQUEST, message);
  }
}
