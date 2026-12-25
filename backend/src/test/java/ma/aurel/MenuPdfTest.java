package ma.aurel;

import static org.assertj.core.api.Assertions.assertThat;

import java.math.BigDecimal;
import java.nio.charset.Charset;
import java.util.List;
import java.util.Map;
import org.junit.jupiter.api.Test;

class MenuPdfTest {
  private static final Charset PDF_TEXT = Charset.forName("windows-1252");

  @Test
  void menuPdfPreservesFrenchAccentsAndEuroPrices() {
    byte[] pdf = MenuPdf.render("patisserie", List.of(Map.of(
        "libelle", "Éclair à la vanille",
        "description", "Pâtisserie préparée dans la maison",
        "prix", new BigDecimal("4.50"))));

    String content = new String(pdf, PDF_TEXT);
    assertThat(content).startsWith("%PDF-1.4");
    assertThat(content).contains("Pâtisserie", "Éclair à la vanille", "4.5 €");
  }

  @Test
  void textPdfCreatesAdditionalPagesInsteadOfDroppingLongContent() {
    List<String> lines = java.util.stream.IntStream.range(0, 50)
        .mapToObj(index -> "Étape " + index + " : promenade dans les rues de Paris.")
        .toList();

    String content = new String(MenuPdf.renderText("Le Marais", lines), PDF_TEXT);

    assertThat(content).contains("/Count 2", "Étape 0", "Étape 49");
  }
}
