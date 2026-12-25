package ma.aurel;

import java.io.ByteArrayOutputStream;
import java.math.BigDecimal;
import java.nio.charset.Charset;
import java.util.List;
import java.util.Map;

final class MenuPdf {
  private static final Charset PDF_TEXT = Charset.forName("windows-1252");
  private MenuPdf() {}

  static byte[] render(String rubrique, List<Map<String, Object>> items) {
    String heading = title(rubrique);
    List<String> pages = new java.util.ArrayList<>();
    StringBuilder page = menuPage(heading);
    int y = 681;
    for (Map<String, Object> item : items) {
      String name = String.valueOf(item.get("libelle"));
      String description = String.valueOf(item.get("description"));
      BigDecimal price = new BigDecimal(item.get("prix").toString());
      List<String> lines = wrap(description, 88);
      int separatorY = y - 25 - (Math.max(1, lines.size()) * 12);
      if (separatorY - 19 < 55) {
        finishMenuPage(page);
        pages.add(page.toString());
        page = menuPage(heading);
        y = 681;
        separatorY = y - 25 - (Math.max(1, lines.size()) * 12);
      }
      page.append("BT /F2 14 Tf 50 ").append(y).append(" Td (")
          .append(escape(name)).append(") Tj ET\n")
          .append("BT /F1 11 Tf 478 ").append(y).append(" Td (")
          .append(escape(price.stripTrailingZeros().toPlainString() + " \u20ac")).append(") Tj ET\n");
      for (int index = 0; index < lines.size(); index++) {
        page.append("BT /F1 9 Tf 50 ").append(y - 17 - (index * 12)).append(" Td (")
            .append(escape(lines.get(index))).append(") Tj ET\n");
      }
      page.append("0.25 w 50 ").append(separatorY).append(" m 545 ")
          .append(separatorY).append(" l S\n");
      y = separatorY - 19;
    }
    finishMenuPage(page);
    pages.add(page.toString());
    return writePdf(pages);
  }

  private static StringBuilder menuPage(String heading) {
    return new StringBuilder()
        .append("0.08 0.08 0.08 rg\n")
        .append("BT /F1 9 Tf 50 786 Td (MAISON AUREL) Tj ET\n")
        .append("BT /F1 8 Tf 451 786 Td (PARIS) Tj ET\n")
        .append("BT /F2 28 Tf 50 744 Td (").append(escape(heading)).append(") Tj ET\n")
        .append("BT /F1 9 Tf 50 723 Td (CARTE DE LA MAISON) Tj ET\n")
        .append("0.55 w 50 707 m 545 707 l S\n");
  }

  private static void finishMenuPage(StringBuilder page) {
    page.append("BT /F1 8 Tf 50 35 Td (Prix en euros - carte de la maison) Tj ET\n");
  }

  static byte[] renderText(String title, List<String> lines) {
    List<String> pages = new java.util.ArrayList<>();
    StringBuilder page = textPage(title);
    int y = 696;
    for (String text : lines) {
      List<String> wrapped = wrap(text, 92);
      for (String line : wrapped) {
        if (y < 70) {
          finishTextPage(page);
          pages.add(page.toString());
          page = textPage(title);
          y = 696;
        }
        page.append("BT /F1 10 Tf 50 ").append(y).append(" Td (")
            .append(escape(line)).append(") Tj ET\n");
        y -= 16;
      }
      y -= 6;
    }
    finishTextPage(page);
    pages.add(page.toString());
    return writePdf(pages);
  }

  private static StringBuilder textPage(String title) {
    return new StringBuilder()
        .append("0.08 0.08 0.08 rg\n")
        .append("BT /F1 9 Tf 50 786 Td (MAISON AUREL) Tj ET\n")
        .append("BT /F1 8 Tf 451 786 Td (PARIS) Tj ET\n")
        .append("BT /F2 25 Tf 50 744 Td (").append(escape(title)).append(") Tj ET\n")
        .append("0.55 w 50 723 m 545 723 l S\n");
  }

  private static void finishTextPage(StringBuilder page) {
    page.append("BT /F1 8 Tf 50 35 Td (MAISON AUREL - PARIS) Tj ET\n");
  }

  private static byte[] writePdf(List<String> pages) {
    ByteArrayOutputStream pdf = new ByteArrayOutputStream();
    write(pdf, "%PDF-1.4\n");
    int pageCount = pages.size();
    int font1 = 3 + pageCount;
    int font2 = font1 + 1;
    int firstStream = font2 + 1;
    int objectCount = firstStream + pageCount - 1;
    int[] offsets = new int[objectCount + 1];
    object(pdf, offsets, 1, "<< /Type /Catalog /Pages 2 0 R >>");
    StringBuilder kids = new StringBuilder("<< /Type /Pages /Kids [");
    for (int index = 0; index < pageCount; index++) kids.append(3 + index).append(" 0 R ");
    kids.append("] /Count ").append(pageCount).append(" >>");
    object(pdf, offsets, 2, kids.toString());
    for (int index = 0; index < pageCount; index++) {
      object(pdf, offsets, 3 + index, "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] "
          + "/Resources << /Font << /F1 " + font1 + " 0 R /F2 " + font2
          + " 0 R >> >> /Contents " + (firstStream + index) + " 0 R >>");
    }
    object(pdf, offsets, font1, "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica "
        + "/Encoding /WinAnsiEncoding >>");
    object(pdf, offsets, font2, "<< /Type /Font /Subtype /Type1 /BaseFont /Times-Roman "
        + "/Encoding /WinAnsiEncoding >>");
    for (int index = 0; index < pageCount; index++) {
      byte[] stream = pages.get(index).getBytes(PDF_TEXT);
      offsets[firstStream + index - 1] = pdf.size();
      write(pdf, (firstStream + index) + " 0 obj\n<< /Length " + stream.length + " >>\nstream\n");
      pdf.writeBytes(stream);
      write(pdf, "endstream\nendobj\n");
    }
    int xref = pdf.size();
    write(pdf, "xref\n0 " + (objectCount + 1) + "\n0000000000 65535 f \n");
    for (int i = 1; i <= objectCount; i++)
      write(pdf, String.format("%010d 00000 n \n", offsets[i - 1]));
    write(pdf, "trailer\n<< /Size " + (objectCount + 1) + " /Root 1 0 R >>\nstartxref\n"
        + xref + "\n%%EOF\n");
    return pdf.toByteArray();
  }

  private static String title(String rubrique) {
    return switch (rubrique) {
      case "restaurant" -> "Restaurant";
      case "bar" -> "Bar";
      case "patisserie" -> "P\u00e2tisserie";
      case "spa" -> "Soins du Spa";
      case "blanchisserie" -> "Blanchisserie";
      default -> throw new IllegalArgumentException("Rubrique inconnue.");
    };
  }

  private static List<String> wrap(String value, int max) {
    String[] words = value.trim().split("\\s+");
    var lines = new java.util.ArrayList<String>();
    StringBuilder line = new StringBuilder();
    for (String word : words) {
      if (line.length() > 0 && line.length() + word.length() + 1 > max) {
        lines.add(line.toString());
        line.setLength(0);
      }
      if (line.length() > 0) line.append(' ');
      line.append(word);
    }
    if (line.length() > 0) lines.add(line.toString());
    return lines;
  }

  private static String escape(String value) {
    return value.replace("\\", "\\\\").replace("(", "\\(").replace(")", "\\)")
        .replace("\r", " ").replace("\n", " ");
  }

  private static void object(ByteArrayOutputStream out, int[] offsets, int id, String body) {
    offsets[id - 1] = out.size();
    write(out, id + " 0 obj\n" + body + "\nendobj\n");
  }

  private static void write(ByteArrayOutputStream out, String value) {
    out.writeBytes(value.getBytes(PDF_TEXT));
  }
}
