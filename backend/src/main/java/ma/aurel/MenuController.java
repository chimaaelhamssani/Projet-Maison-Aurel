package ma.aurel;

import java.util.List;
import java.util.Map;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.http.HttpStatus;

@RestController
@RequestMapping("/api")
public class MenuController {
  private static final List<String> RUBRIQUES = List.of("restaurant", "bar", "patisserie", "spa");
  private final JdbcTemplate db;

  public MenuController(JdbcTemplate db) {
    this.db = db;
  }

  @GetMapping("/cartes")
  public List<Map<String, Object>> cards() {
    return db.queryForList("""
        select rubrique,libelle,description,prix
        from carte_item where actif
        order by case rubrique when 'restaurant' then 1 when 'bar' then 2
          when 'patisserie' then 3 else 4 end,ordre,id_item
        """);
  }

  @GetMapping("/cartes/{rubrique}.pdf")
  public ResponseEntity<byte[]> pdf(@PathVariable String rubrique,
      @RequestParam(defaultValue = "false") boolean download) {
    if (!RUBRIQUES.contains(rubrique))
      throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Carte introuvable.");
    List<Map<String, Object>> items = db.queryForList("""
        select libelle,description,prix
        from carte_item where actif and rubrique=?
        order by ordre,id_item
        """, rubrique);
    if (items.isEmpty())
      throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Aucun article publie pour cette carte.");
    return pdfResponse("maison-aurel-" + rubrique + ".pdf",
        MenuPdf.render(rubrique, items), download);
  }

  @GetMapping("/services/blanchisserie.pdf")
  public ResponseEntity<byte[]> laundryPdf(
      @RequestParam(defaultValue = "false") boolean download) {
    List<Map<String, Object>> items = db.queryForList("""
        select libelle,''::text as description,prix_unitaire as prix
        from service where disponible and type_service='blanchisserie'
        order by libelle
        """);
    if (items.isEmpty())
      throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Aucun tarif de blanchisserie n'est publié.");
    return pdfResponse("maison-aurel-blanchisserie.pdf",
        MenuPdf.render("blanchisserie", items), download);
  }

  @GetMapping("/evenements.pdf")
  public ResponseEntity<byte[]> eventsPdf(
      @RequestParam(defaultValue = "false") boolean download) {
    List<Map<String, Object>> events = db.queryForList("""
        select titre,date_debut::text as date_debut,description,capacite
        from evenement
        where actif and date_debut>=current_date
          and coalesce(description,'') not ilike '%fictif%'
          and coalesce(description,'') not ilike '%démonstration%'
        order by date_debut,titre limit 8
        """);
    List<String> lines = new java.util.ArrayList<>();
    if (events.isEmpty()) lines.add("Aucune date à venir n’est publiée actuellement.");
    for (Map<String, Object> event : events) {
      lines.add(String.valueOf(event.get("date_debut")) + "  ·  " + event.get("titre"));
      lines.add(String.valueOf(event.get("description")));
      if (event.get("capacite") != null) lines.add("Capacité publiée : " + event.get("capacite"));
      lines.add("");
    }
    return pdfResponse("maison-aurel-evenements.pdf",
        MenuPdf.renderText("Événements", lines), download);
  }

  @GetMapping("/guides/marais.pdf")
  public ResponseEntity<byte[]> maraisGuidePdf(
      @RequestParam(defaultValue = "false") boolean download) {
    List<String> route = List.of(
        "ITINÉRAIRE À PIED · LE MARAIS",
        "1. Commencez place des Vosges et prenez le temps d’en parcourir les arcades.",
        "2. Rejoignez la rue des Francs-Bourgeois en flânant dans les rues voisines.",
        "3. Continuez vers la rue des Rosiers et ses commerces de quartier.",
        "4. Faites une halte au Marché des Enfants Rouges, selon ses jours d’ouverture.",
        "5. Terminez par le musée Picasso, après avoir vérifié les horaires et billets.",
        "Les distances et horaires d’ouverture varient selon votre point de départ et la saison.");
    return pdfResponse("maison-aurel-guide-marais.pdf",
        MenuPdf.renderText("Le Marais", route), download);
  }

  private ResponseEntity<byte[]> pdfResponse(String filename, byte[] content) {
    return pdfResponse(filename, content, false);
  }

  private ResponseEntity<byte[]> pdfResponse(String filename, byte[] content, boolean download) {
    String disposition = download ? "attachment" : "inline";
    return ResponseEntity.ok()
        .contentType(MediaType.APPLICATION_PDF)
        .header(HttpHeaders.CONTENT_DISPOSITION, disposition + "; filename=\"" + filename + "\"")
        .body(content);
  }
}
