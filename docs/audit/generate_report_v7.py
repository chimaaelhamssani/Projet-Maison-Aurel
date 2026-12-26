from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

from reportlab.lib import colors
from reportlab.lib.pagesizes import A4
from reportlab.lib.units import mm
from reportlab.pdfbase import pdfmetrics
from reportlab.platypus import SimpleDocTemplate

import generate_report_v5 as renderer


ROOT = Path(__file__).resolve().parents[2]
AUDIT = ROOT / "docs" / "audit"
SOURCE = AUDIT / "Rapport_audit_v7_MAISON_AUREL.md"
OUTPUT = AUDIT / "Rapport_audit_v7_MAISON_AUREL.pdf"
COUNTER_SCRIPT = AUDIT / "generate_coherence_matrix_v5.py"


def footer(canvas, doc, regular_font: str) -> None:
    canvas.saveState()
    canvas.setStrokeColor(colors.HexColor("#b7c8c4"))
    canvas.line(doc.leftMargin, 13 * mm, A4[0] - doc.rightMargin, 13 * mm)
    canvas.setFont(regular_font, 7)
    canvas.setFillColor(colors.HexColor("#53645f"))
    canvas.drawString(doc.leftMargin, 8 * mm, "MAISON AUREL — Audit v7 — Copie de validation")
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
    if counters != (0, 1, 1, 32, 0, 15, 80, 32, 7):
        raise RuntimeError(f"Review the report against changed static counters: {counters}")

    regular_font, bold_font = renderer.register_fonts()
    markdown = SOURCE.read_text(encoding="utf-8")
    doc = SimpleDocTemplate(
        str(OUTPUT), pagesize=A4, rightMargin=17 * mm, leftMargin=17 * mm,
        topMargin=16 * mm, bottomMargin=19 * mm,
        title="Rapport d'audit v7 — MAISON AUREL",
        author="MAISON AUREL — audit de validation",
    )
    doc.build(
        renderer.build_story(markdown, doc, renderer.styles(regular_font, bold_font), bold_font),
        onFirstPage=lambda canvas, page: footer(canvas, page, regular_font),
        onLaterPages=lambda canvas, page: footer(canvas, page, regular_font),
    )
    pdf = OUTPUT.read_bytes()
    pages = len(re.findall(rb"/Type\s*/Page\b", pdf))
    if pages < 6 or len(pdf) < 200_000:
        raise RuntimeError(f"Generated report is unexpectedly small: {pages} pages, {len(pdf)} bytes.")
    print(f"PDF_PATH={OUTPUT}")
    print(f"PDF_PAGES={pages}")
    print(f"PDF_BYTES={len(pdf)}")


if __name__ == "__main__":
    main()
