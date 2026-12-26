from __future__ import annotations

import html
import os
import re
import subprocess
import sys
from pathlib import Path

from reportlab.lib import colors
from reportlab.lib.enums import TA_CENTER, TA_LEFT
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import mm
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.platypus import (
    Image,
    PageBreak,
    Paragraph,
    SimpleDocTemplate,
    Spacer,
    Table,
    TableStyle,
)


ROOT = Path(__file__).resolve().parents[2]
AUDIT = ROOT / "docs" / "audit"
SOURCE = AUDIT / "Rapport_audit_v5_MAISON_AUREL.md"
OUTPUT = AUDIT / "Rapport_audit_v5_MAISON_AUREL.pdf"
COUNTER_SCRIPT = AUDIT / "generate_coherence_matrix_v5.py"


def register_fonts() -> tuple[str, str]:
    windows = Path(os.environ.get("WINDIR", r"C:\Windows")) / "Fonts"
    regular = windows / "arial.ttf"
    bold = windows / "arialbd.ttf"
    if regular.is_file() and bold.is_file():
        pdfmetrics.registerFont(TTFont("AurelSans", str(regular)))
        pdfmetrics.registerFont(TTFont("AurelSans-Bold", str(bold)))
        return "AurelSans", "AurelSans-Bold"

    fonts = Path(__import__("reportlab").__file__).parent / "fonts"
    pdfmetrics.registerFont(TTFont("AurelSans", str(fonts / "Vera.ttf")))
    pdfmetrics.registerFont(TTFont("AurelSans-Bold", str(fonts / "VeraBd.ttf")))
    return "AurelSans", "AurelSans-Bold"


def inline_markup(text: str, bold_font: str) -> str:
    value = html.escape(text, quote=False)
    value = re.sub(r"\*\*(.+?)\*\*", rf'<font name="{bold_font}">\1</font>', value)
    value = re.sub(r"`([^`]+)`", r'<font name="Courier">\1</font>', value)
    value = re.sub(r"\[([^\]]+)\]\([^)]+\)", r"\1", value)
    return value


def styles(regular_font: str, bold_font: str) -> dict[str, ParagraphStyle]:
    sample = getSampleStyleSheet()
    return {
        "title": ParagraphStyle(
            "AurelTitle", parent=sample["Title"], fontName=bold_font,
            fontSize=21, leading=26, textColor=colors.HexColor("#183b37"),
            alignment=TA_CENTER, spaceAfter=16,
        ),
        "h1": ParagraphStyle(
            "AurelH1", parent=sample["Heading1"], fontName=bold_font,
            fontSize=16, leading=20, textColor=colors.HexColor("#183b37"),
            spaceBefore=12, spaceAfter=8, keepWithNext=True,
        ),
        "h2": ParagraphStyle(
            "AurelH2", parent=sample["Heading2"], fontName=bold_font,
            fontSize=12, leading=15, textColor=colors.HexColor("#285a53"),
            spaceBefore=9, spaceAfter=5, keepWithNext=True,
        ),
        "body": ParagraphStyle(
            "AurelBody", parent=sample["BodyText"], fontName=regular_font,
            fontSize=8.7, leading=12, alignment=TA_LEFT, spaceAfter=5,
        ),
        "bullet": ParagraphStyle(
            "AurelBullet", parent=sample["BodyText"], fontName=regular_font,
            fontSize=8.5, leading=11.5, leftIndent=12, firstLineIndent=-8,
            spaceAfter=3,
        ),
        "table": ParagraphStyle(
            "AurelTable", parent=sample["BodyText"], fontName=regular_font,
            fontSize=7.6, leading=9.5,
        ),
        "table_header": ParagraphStyle(
            "AurelTableHeader", parent=sample["BodyText"], fontName=bold_font,
            fontSize=7.6, leading=9.5, textColor=colors.white,
        ),
        "code": ParagraphStyle(
            "AurelCode", parent=sample["Code"], fontName="Courier",
            fontSize=7.2, leading=9.2, leftIndent=4, rightIndent=4,
            backColor=colors.HexColor("#f3f5f4"), spaceAfter=1,
        ),
        "caption": ParagraphStyle(
            "AurelCaption", parent=sample["BodyText"], fontName=regular_font,
            fontSize=8, leading=10, alignment=TA_CENTER, spaceAfter=8,
        ),
    }


def render_table(lines: list[str], style: dict[str, ParagraphStyle], bold_font: str) -> Table:
    rows = []
    for line in lines:
        cells = [cell.strip() for cell in line.strip().strip("|").split("|")]
        if cells and all(re.fullmatch(r":?-{3,}:?", cell.replace(" ", "")) for cell in cells):
            continue
        paragraph_style = style["table_header"] if not rows else style["table"]
        rows.append([Paragraph(inline_markup(cell, bold_font), paragraph_style) for cell in cells])
    columns = max(len(row) for row in rows)
    width = (A4[0] - 34 * mm) / columns
    table = Table(rows, colWidths=[width] * columns, repeatRows=1, hAlign="LEFT")
    table.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#285a53")),
        ("TEXTCOLOR", (0, 0), (-1, 0), colors.white),
        ("GRID", (0, 0), (-1, -1), 0.35, colors.HexColor("#b7c8c4")),
        ("VALIGN", (0, 0), (-1, -1), "TOP"),
        ("LEFTPADDING", (0, 0), (-1, -1), 5),
        ("RIGHTPADDING", (0, 0), (-1, -1), 5),
        ("TOPPADDING", (0, 0), (-1, -1), 4),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 4),
        ("ROWBACKGROUNDS", (0, 1), (-1, -1), [colors.white, colors.HexColor("#f4f7f6")]),
    ]))
    return table


def build_story(markdown: str, doc: SimpleDocTemplate, style: dict[str, ParagraphStyle], bold_font: str):
    lines = markdown.splitlines()
    story = []
    index = 0
    in_code = False
    code_lines: list[str] = []
    while index < len(lines):
        line = lines[index]
        if line.startswith("```"):
            if in_code:
                for code_line in code_lines:
                    story.append(Paragraph(html.escape(code_line) or "&nbsp;", style["code"]))
                story.append(Spacer(1, 5))
                code_lines = []
                in_code = False
            else:
                in_code = True
            index += 1
            continue
        if in_code:
            code_lines.append(line)
            index += 1
            continue
        image_match = re.fullmatch(r"\[\[SCREENSHOT:\s*([^|]+)\|(.*)\]\]", line)
        if image_match:
            image_path = AUDIT / image_match.group(1).strip()
            if not image_path.is_file():
                raise FileNotFoundError(f"Missing report screenshot: {image_path}")
            story.append(PageBreak())
            story.append(Paragraph(inline_markup(image_match.group(2).strip(), bold_font), style["caption"]))
            story.append(Image(str(image_path), width=doc.width, height=doc.height * 0.72, kind="bound"))
            story.append(Spacer(1, 6))
            index += 1
            continue
        if line.startswith("|"):
            table_lines = []
            while index < len(lines) and lines[index].startswith("|"):
                table_lines.append(lines[index])
                index += 1
            story.append(render_table(table_lines, style, bold_font))
            story.append(Spacer(1, 7))
            continue
        if line.startswith("# "):
            story.append(Paragraph(inline_markup(line[2:].strip(), bold_font), style["title"]))
        elif line.startswith("## "):
            story.append(Paragraph(inline_markup(line[3:].strip(), bold_font), style["h1"]))
        elif line.startswith("### "):
            story.append(Paragraph(inline_markup(line[4:].strip(), bold_font), style["h2"]))
        elif line.startswith("- "):
            story.append(Paragraph("• " + inline_markup(line[2:].strip(), bold_font), style["bullet"]))
        elif re.match(r"^\d+\.\s", line):
            story.append(Paragraph(inline_markup(line.strip(), bold_font), style["bullet"]))
        elif line.strip():
            story.append(Paragraph(inline_markup(line.strip(), bold_font), style["body"]))
        else:
            story.append(Spacer(1, 3))
        index += 1
    return story


def footer(canvas, doc, regular_font: str):
    canvas.saveState()
    canvas.setStrokeColor(colors.HexColor("#b7c8c4"))
    canvas.line(doc.leftMargin, 13 * mm, A4[0] - doc.rightMargin, 13 * mm)
    canvas.setFont(regular_font, 7)
    canvas.setFillColor(colors.HexColor("#53645f"))
    canvas.drawString(doc.leftMargin, 8 * mm, "MAISON AUREL — Audit v5 — Copie de validation")
    canvas.drawRightString(A4[0] - doc.rightMargin, 8 * mm, f"Page {doc.page}")
    canvas.restoreState()


def main() -> None:
    count_run = subprocess.run(
        [sys.executable, str(COUNTER_SCRIPT)],
        cwd=ROOT, check=True, capture_output=True, text=True,
    )
    print("MATRIX_COUNTER_SCRIPT_OUTPUT_BEGIN")
    print(count_run.stdout.rstrip())
    print("MATRIX_COUNTER_SCRIPT_OUTPUT_END")
    match = re.search(
        r"front_sans_route=(\d+); routes_sans_front=(\d+); "
        r"tables_sans_reference=(\d+)/(\d+); fonctions_sans_ecran=(\d+)/(\d+); "
        r"routes=(\d+); tables=(\d+); vues=(\d+)",
        count_run.stdout,
    )
    if not match:
        raise RuntimeError("Could not parse the generated coherence counters.")
    counters = tuple(map(int, match.groups()))
    if counters != (0, 1, 2, 31, 0, 15, 77, 31, 7):
        raise RuntimeError(f"Report matrix counters changed; review the report: {counters}")

    regular_font, bold_font = register_fonts()
    markdown = SOURCE.read_text(encoding="utf-8")
    doc = SimpleDocTemplate(
        str(OUTPUT), pagesize=A4, rightMargin=17 * mm, leftMargin=17 * mm,
        topMargin=16 * mm, bottomMargin=19 * mm,
        title="Rapport d'audit v5 — MAISON AUREL",
        author="MAISON AUREL — audit de validation",
    )
    doc.build(
        build_story(markdown, doc, styles(regular_font, bold_font), bold_font),
        onFirstPage=lambda canvas, page: footer(canvas, page, regular_font),
        onLaterPages=lambda canvas, page: footer(canvas, page, regular_font),
    )
    pdf = OUTPUT.read_bytes()
    page_count = len(re.findall(rb"/Type\s*/Page\b", pdf))
    if page_count < 6 or len(pdf) < 200_000:
        raise RuntimeError(f"Generated report is unexpectedly small: {page_count} pages, {len(pdf)} bytes.")
    print(f"PDF_PATH={OUTPUT}")
    print(f"PDF_PAGES={page_count}")
    print(f"PDF_BYTES={len(pdf)}")


if __name__ == "__main__":
    main()
