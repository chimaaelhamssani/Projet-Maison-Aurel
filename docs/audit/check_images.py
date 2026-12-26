from pathlib import Path
import re
import csv

ROOT = Path(r"C:\Users\USER\Downloads\MAISON_AUREL")
PUBLIC = ROOT / "application" / "public"
rows = []
for file in sorted(PUBLIC.rglob("*")):
    if file.suffix not in {".html", ".css", ".js"}:
        continue
    text = file.read_text(encoding="utf-8", errors="replace")
    refs = set(re.findall(r'(?:src=["\']|url\(["\']?)([^"\'()\s?#]+(?:\.jpg|\.jpeg|\.png|\.webp|\.svg))', text, re.I))
    for ref in sorted(refs):
        clean = ref.split("?")[0]
        target = PUBLIC / clean
        if clean.startswith("images/"):
            target = PUBLIC / clean
        elif clean.startswith("/"):
            target = PUBLIC / clean.lstrip("/")
        else:
            target = file.parent / clean
        rows.append({
            "source": str(file.relative_to(PUBLIC)),
            "reference": clean,
            "exists": target.exists(),
            "resolved": str(target.relative_to(PUBLIC)).replace("\\", "/") if target.exists() else ""
        })

out_csv = ROOT / "docs" / "audit" / "images_inventory.csv"
out_md = ROOT / "docs" / "audit" / "images_inventory.md"
with out_csv.open("w", encoding="utf-8", newline="") as handle:
    writer = csv.DictWriter(handle, fieldnames=["source","reference","exists","resolved"])
    writer.writeheader()
    writer.writerows(rows)

missing = [r for r in rows if not r["exists"]]
lines = [
    "# Inventaire des images",
    "",
    f"- References distinctes verifiees: {len(rows)}",
    f"- References manquantes: {len(missing)}",
    "",
]
if missing:
    lines.append("| Source | Reference |")
    lines.append("|---|---|")
    for row in missing:
        lines.append(f"| {row['source']} | `{row['reference']}` |")
else:
    lines.append("Aucune reference locale manquante detectee.")
out_md.write_text("\n".join(lines), encoding="utf-8")
print(f"references={len(rows)} missing={len(missing)}")
