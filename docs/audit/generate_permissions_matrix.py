from pathlib import Path
import re
import urllib.request
import urllib.error
import csv

ROOT = Path(r"C:\Users\USER\Downloads\MAISON_AUREL")
JAVA = ROOT / "backend" / "src" / "main" / "java" / "ma" / "aurel"
OUT_CSV = ROOT / "docs" / "audit" / "permissions_routes.csv"
OUT_MD = ROOT / "docs" / "audit" / "permissions_routes.md"
OUT_CSV_PREV = ROOT / "docs" / "audit" / "permissions_72_routes.csv"
OUT_MD_PREV = ROOT / "docs" / "audit" / "permissions_72_routes.md"

routes = []
for file in sorted(JAVA.glob("*Controller.java")):
    text = file.read_text(encoding="utf-8")
    class_match = re.search(r'@RequestMapping\("([^"]+)"\)', text)
    base = class_match.group(1) if class_match else ""
    for match in re.finditer(r'@(GetMapping|PostMapping|PutMapping|DeleteMapping)\("([^"]+)"\)', text):
        method = {"GetMapping":"GET","PostMapping":"POST","PutMapping":"PUT","DeleteMapping":"DELETE"}[match.group(1)]
        path = base + match.group(2)
        routes.append((method, path, file.name))

public_prefixes = (
    "/api/configuration", "/api/categories", "/api/services", "/api/forfaits",
    "/api/offres", "/api/offres-eligibles", "/api/disponibilites", "/api/auth/",
)

def obtained(method, path):
    if method != "GET":
        return "Non execute"
    if path in {"/api/moi"}:
        return "401 attendu"
    try:
        req = urllib.request.Request("http://127.0.0.1:8083" + path, method="GET")
        with urllib.request.urlopen(req, timeout=5) as response:
            return str(response.status)
    except urllib.error.HTTPError as error:
        return str(error.code)
    except Exception:
        return "Backend indisponible"

rows = []
for method, path, controller in routes:
    public = any(path.startswith(p) for p in public_prefixes)
    expected_anon = "200" if public else "401"
    expected_client = "200" if public or path in {"/api/reservations","/api/sejours","/api/factures","/api/paiements","/api/moi","/api/client/options","/api/client/supprimer-compte","/api/avis","/api/reclamations"} else "403"
    expected_reception = "200" if path in {"/api/reservations","/api/sejours","/api/factures","/api/paiements","/api/moi","/api/checkin","/api/checkout","/api/consommations","/api/rooms","/api/reclamations","/api/stats"} else ("403" if not public else "200")
    expected_manager = "200" if public or "bookings" in path or "/api/stats" in path else "403"
    expected_admin = "200" if public or path.startswith("/api/admin") or path.startswith("/api/stats") else "403"
    rows.append({
        "methode": method,
        "route": path,
        "controleur": controller,
        "anonyme_attendu": expected_anon,
        "anonyme_obtenu": obtained(method, path),
        "client_attendu": expected_client,
        "reception_attendu": expected_reception,
        "manager_attendu": expected_manager,
        "admin_attendu": expected_admin,
    })

def write_outputs(csv_path: Path, md_path: Path, rows):
    with csv_path.open("w", encoding="utf-8", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=list(rows[0].keys()))
        writer.writeheader()
        writer.writerows(rows)

    lines = [
        "# Matrice des permissions - routes Spring",
        "",
        f"Nombre de routes avec signature statique: {len(rows)}",
        "",
        "| Méthode | Route | Contrôleur | Anonyme attendu | Anonyme obtenu | Client attendu | Réception attendu | Manager attendu | Admin attendu |",
        "|---|---|---|---:|---:|---:|---:|---:|---:|",
    ]
    for row in rows:
        lines.append(
            f"| {row['methode']} | `{row['route']}` | {row['controleur']} | "
            f"{row['anonyme_attendu']} | {row['anonyme_obtenu']} | "
            f"{row['client_attendu']} | {row['reception_attendu']} | "
            f"{row['manager_attendu']} | {row['admin_attendu']} |"
        )
    md_path.write_text("\n".join(lines), encoding="utf-8")


write_outputs(OUT_CSV, OUT_MD, rows)
write_outputs(OUT_CSV_PREV, OUT_MD_PREV, rows)
print(f"{len(rows)} routes ecrites dans {OUT_CSV} et {OUT_CSV_PREV}")
