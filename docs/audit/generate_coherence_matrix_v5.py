from __future__ import annotations

import csv
import re
from collections import defaultdict
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
PUBLIC = ROOT / "application" / "public"
JAVA = ROOT / "backend" / "src" / "main" / "java"
SCHEMA = ROOT / "db" / "01_schema.sql"
OUT_MD = ROOT / "docs" / "audit" / "Matrice_coherence_front_back_db.md"
OUT_CSV = ROOT / "docs" / "audit" / "Matrice_coherence_front_back_db.csv"
METHODS = {
    "GetMapping": "GET",
    "PostMapping": "POST",
    "PutMapping": "PUT",
    "PatchMapping": "PATCH",
    "DeleteMapping": "DELETE",
}

FEATURE_SCREENS = [
    ("F01", "Recherche de chambres", ["booking.html"]),
    ("F02", "Création de réservation", ["booking.html"]),
    ("F03", "Modification de réservation", ["js/espace-api.js"]),
    ("F04", "Annulation de réservation", ["js/espace-api.js", "js/staff.js"]),
    ("F05", "Acompte et paiement", ["js/espace-api.js", "js/staff.js"]),
    ("F06", "Check-in", ["js/staff.js"]),
    ("F07", "Consommations", ["js/espace-api.js", "js/staff.js"]),
    ("F08", "Blanchisserie", ["blanchisserie.html", "js/staff.js"]),
    ("F09", "Note et facture du séjour", ["sejour.html", "releve.html"]),
    ("F10", "Check-out et facture finale", ["js/staff.js"]),
    ("F11", "Tableau de bord", ["js/staff.js"]),
    ("F12", "Administration des référentiels", ["js/staff.js"]),
    ("F13", "Comptes et OTP", ["signup.html", "login.html"]),
    ("F14", "Espace client", ["account.html"]),
    ("F15", "Planning du personnel", ["js/staff.js"]),
]


def normalize_path(path: str, api_call: bool) -> str:
    path = re.sub(r"\$\{[^}]*\}", "{}", path)
    path = path.split("?", 1)[0].rstrip("/") or "/"
    path = re.sub(r"\{[^}]*\}", "{}", path)
    if api_call and not path.startswith("/api/") and path != "/api":
        path = "/api" + (path if path.startswith("/") else "/" + path)
    return re.sub(r"/+", "/", path)


def line_number(text: str, position: int) -> int:
    return text.count("\n", 0, position) + 1


def routes_in_java() -> list[dict[str, object]]:
    routes = []
    annotation = re.compile(
        r"@(GetMapping|PostMapping|PutMapping|PatchMapping|DeleteMapping)\s*(?:\((.*?)\))?",
        re.DOTALL,
    )
    for file in sorted(JAVA.rglob("*Controller.java")):
        text = file.read_text(encoding="utf-8", errors="replace")
        base_match = re.search(
            r"@RequestMapping\s*(?:\(\s*(?:value\s*=\s*)?['\"]([^'\"]+)['\"]\s*\))?",
            text,
        )
        base = base_match.group(1) if base_match else ""
        for match in annotation.finditer(text):
            method = METHODS[match.group(1)]
            args = match.group(2) or ""
            path_match = re.search(r"['\"]([^'\"]*)['\"]", args)
            path = (path_match.group(1) if path_match else "").strip()
            full_path = normalize_path(base + path, api_call=False)
            routes.append({
                "method": method,
                "path": full_path,
                "file": str(file.relative_to(ROOT)),
                "line": line_number(text, match.start()),
            })
    return routes


def find_call_end(text: str, open_paren: int) -> int:
    depth = 0
    quote = None
    escaped = False
    line_comment = False
    block_comment = False
    index = open_paren
    while index < len(text):
        char = text[index]
        next_char = text[index + 1] if index + 1 < len(text) else ""
        if line_comment:
            if char == "\n":
                line_comment = False
        elif block_comment:
            if char == "*" and next_char == "/":
                block_comment = False
                index += 1
        elif quote:
            if escaped:
                escaped = False
            elif char == "\\":
                escaped = True
            elif char == quote:
                quote = None
        elif char in ("'", '"', "`"):
            quote = char
        elif char == "/" and next_char == "/":
            line_comment = True
            index += 1
        elif char == "/" and next_char == "*":
            block_comment = True
            index += 1
        elif char == "(":
            depth += 1
        elif char == ")":
            depth -= 1
            if depth == 0:
                return index
        index += 1
    return len(text)


def split_call_args(text: str) -> list[str]:
    args = []
    start = 0
    depth = 0
    quote = None
    escaped = False
    for index, char in enumerate(text):
        if quote:
            if escaped:
                escaped = False
            elif char == "\\":
                escaped = True
            elif char == quote:
                quote = None
        elif char in ("'", '"', "`"):
            quote = char
        elif char in "([{":
            depth += 1
        elif char in ")]}":
            depth -= 1
        elif char == "," and depth == 0:
            args.append(text[start:index].strip())
            start = index + 1
    args.append(text[start:].strip())
    return args


def frontend_calls() -> list[dict[str, object]]:
    calls = []
    call_pattern = re.compile(r"\b(api|fetch)\s*\(")
    for file in sorted(PUBLIC.rglob("*.js")):
        text = file.read_text(encoding="utf-8", errors="replace")
        for match in call_pattern.finditer(text):
            end = find_call_end(text, match.end() - 1)
            args = split_call_args(text[match.end():end])
            if not args:
                continue
            path_match = re.match(r"""(['"`])((?:\\.|.)*?)\1""", args[0], re.DOTALL)
            if not path_match:
                continue
            raw_path = path_match.group(2)
            if match.group(1) == "fetch" and not raw_path.startswith("/api"):
                continue
            if (
                match.group(1) == "fetch"
                and raw_path == "/api"
                and args[0][path_match.end():].strip().startswith("+")
            ):
                continue
            method_match = re.search(r"\bmethod\s*:\s*['\"](GET|POST|PUT|PATCH|DELETE)['\"]", " ".join(args[1:]), re.I)
            method = method_match.group(1).upper() if method_match else "GET"
            path = normalize_path(raw_path, api_call=match.group(1) == "api")
            after_path = args[0][path_match.end():].strip()
            if raw_path.endswith("/") and after_path.startswith("+"):
                path = path.rstrip("/") + "/{dynamic}"
            calls.append({
                "method": method,
                "path": path,
                "file": str(file.relative_to(PUBLIC)),
                "line": line_number(text, match.start()),
            })
        wrappers = re.finditer(
            r"\bconst\s+([a-zA-Z_$][\w$]*)\s*=\s*\(\s*([a-zA-Z_$][\w$]*)"
            r"[^)]*\)\s*=>\s*api\(\s*\2\b",
            text,
        )
        for wrapper in wrappers:
            wrapper_name = re.escape(wrapper.group(1))
            literal_calls = re.finditer(
                rf"\b{wrapper_name}\s*\(\s*(['\"`])((?:\\.|.)*?)\1",
                text,
                re.DOTALL,
            )
            for call in literal_calls:
                calls.append({
                    "method": "GET",
                    "path": normalize_path(call.group(2), api_call=True),
                    "file": str(file.relative_to(PUBLIC)),
                    "line": line_number(text, call.start()),
                })
    return calls


def route_matches(call: dict[str, object], route: dict[str, object]) -> bool:
    if call["method"] != route["method"]:
        return False
    call_path = str(call["path"])
    route_path = str(route["path"])
    call_pattern = re.escape(call_path).replace(r"\{\}", r"[^/]+").replace(
        r"\{dynamic\}", r"[^/]+"
    )
    route_pattern = re.escape(route_path).replace(r"\{\}", r"[^/]+").replace(
        r"\{dynamic\}", r"[^/]+"
    )
    return bool(
        re.fullmatch(call_pattern, route_path)
        or re.fullmatch(route_pattern, call_path)
    )


def database_objects() -> tuple[list[str], list[str], set[str]]:
    schema = SCHEMA.read_text(encoding="utf-8", errors="replace")
    tables = sorted(set(re.findall(
        r"\bCREATE\s+TABLE\s+(?:public\.)?([a-zA-Z_][a-zA-Z0-9_]*)",
        schema,
        re.I,
    )))
    views = sorted(set(re.findall(
        r"\bCREATE\s+(?:OR\s+REPLACE\s+)?VIEW\s+(?:public\.)?([a-zA-Z_][a-zA-Z0-9_]*)",
        schema,
        re.I,
    )))
    schema_without_table_ddl = re.sub(r"\bCREATE\s+TABLE\b.*?;", "", schema, flags=re.I | re.S)
    sql_reference = re.compile(
        r"\b(?:FROM|JOIN|UPDATE|INTO|DELETE\s+FROM)\s+(?:public\.)?([a-zA-Z_][a-zA-Z0-9_]*)",
        re.I,
    )
    sources = []
    sources.extend(file.read_text(encoding="utf-8", errors="replace") for file in JAVA.rglob("*.java"))
    sources.append(schema_without_table_ddl)
    references = {name.lower() for source in sources for name in sql_reference.findall(source)}
    return tables, views, references


def feature_screen_gaps() -> list[str]:
    return [
        f"{code} — {label} ({', '.join(paths)})"
        for code, label, paths in FEATURE_SCREENS
        if not all((PUBLIC / path).is_file() for path in paths)
    ]


def main() -> None:
    routes = routes_in_java()
    calls = frontend_calls()
    call_groups: dict[tuple[str, str], list[dict[str, object]]] = defaultdict(list)
    for call in calls:
        call_groups[(str(call["method"]), str(call["path"]))].append(call)

    route_rows = []
    for route in routes:
        matches = [call for call in calls if route_matches(call, route)]
        route_rows.append((route, matches))

    orphan_calls = [
        (method, path, refs)
        for (method, path), refs in sorted(call_groups.items())
        if not any(route_matches(refs[0], route) for route in routes)
    ]
    orphan_routes = [
        route for route, refs in route_rows
        if not refs
    ]
    tables, views, db_references = database_objects()
    unused_tables = [table for table in tables if table.lower() not in db_references]
    missing_features = feature_screen_gaps()

    with OUT_CSV.open("w", encoding="utf-8-sig", newline="") as handle:
        writer = csv.writer(handle)
        writer.writerow(["type", "table_fonction", "route", "methode_java", "page_bouton_front", "test", "statut"])
        for route, refs in route_rows:
            writer.writerow([
                "route",
                "",
                route["path"],
                route["method"],
                "; ".join(f'{ref["file"]}:{ref["line"]}' for ref in refs) or "Aucun appel statique détecté",
                "Non déduit de l'inventaire statique",
                "appel front détecté" if refs else "route sans appel front détecté",
            ])
        for method, path, refs in orphan_calls:
            writer.writerow([
                "appel_front",
                "",
                path,
                method,
                "; ".join(f'{ref["file"]}:{ref["line"]}' for ref in refs),
                "Non déduit de l'inventaire statique",
                "aucune route Spring correspondante détectée",
            ])
        for table in tables:
            writer.writerow([
                "table",
                table,
                "",
                "",
                "",
                "Code SQL/Java statique",
                "référence détectée" if table.lower() in db_references else "sans référence détectée",
            ])
        for code, label, paths in FEATURE_SCREENS:
            missing = not all((PUBLIC / path).is_file() for path in paths)
            writer.writerow([
                "fonction",
                f"{code} — {label}",
                "",
                "",
                "; ".join(paths),
                "présence des fichiers uniquement",
                "écran/fichier absent" if missing else "fichier d'écran présent; exécution non déduite",
            ])

    lines = [
        "# Matrice de cohérence front / backend / PostgreSQL",
        "",
        "> Inventaire statique déterministe. Une correspondance de route ou la présence d'un fichier ne prouve pas l'exécution, la persistance ou l'autorisation.",
        "",
        "## Compteurs",
        f"- Appels API uniques du front sans route Spring détectée : **{len(orphan_calls)}**",
        f"- Routes Spring sans appel API statique détecté : **{len(orphan_routes)}**",
        f"- Tables du schéma sans référence SQL/Java détectée : **{len(unused_tables)} / {len(tables)}**",
        f"- Fonctionnalités F01–F15 sans fichier d'écran associé : **{len(missing_features)} / {len(FEATURE_SCREENS)}**",
        f"- Routes Java trouvées : **{len(routes)}** ({len(set((r['method'], r['path']) for r in routes))} couples méthode/URL uniques)",
        f"- Tables et vues de schéma : **{len(tables)} tables, {len(views)} vues**",
        "",
        "## Éléments front sans route (tous si moins de 20)",
    ]
    lines.extend(
        f"- {method} {path} — " + ", ".join(f'{ref["file"]}:{ref["line"]}' for ref in refs[:3])
        for method, path, refs in orphan_calls[:20]
    )
    lines += ["", "## Routes sans appel front détecté (tous si moins de 20)"]
    lines.extend(
        f'- {route["method"]} {route["path"]} — {route["file"]}:{route["line"]}'
        for route in orphan_routes[:20]
    )
    lines += ["", "## Tables sans référence SQL/Java détectée (tous si moins de 20)"]
    lines.extend(f"- {table}" for table in unused_tables[:20])
    lines += ["", "## Fonctionnalités sans fichier d'écran (tous si moins de 20)"]
    lines.extend(f"- {feature}" for feature in missing_features[:20])
    lines += [
        "",
        "## Limites de mesure",
        "- Les appels construits dynamiquement, les wrappers tiers, les formulaires sans appel API direct et les usages via SQL dynamique peuvent ne pas être reliés.",
        "- Une route absente de cette liste peut rester inutilisable ou non autorisée; une route non appelée peut être consommée par un client externe ou une page construite dynamiquement.",
        "- « Table sans référence » signifie aucune occurrence dans les requêtes SQL Java ou dans les références SQL du schéma; les relations par FK seules ne comptent pas comme usage applicatif.",
        "- « Fonctionnalité sans écran » mesure uniquement la présence des fichiers mappés; ce n'est pas un test navigateur.",
    ]
    OUT_MD.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(
        f"front_sans_route={len(orphan_calls)}; routes_sans_front={len(orphan_routes)}; "
        f"tables_sans_reference={len(unused_tables)}/{len(tables)}; "
        f"fonctions_sans_ecran={len(missing_features)}/{len(FEATURE_SCREENS)}; "
        f"routes={len(set((r['method'], r['path']) for r in routes))}; "
        f"tables={len(tables)}; vues={len(views)}"
    )
    for name, entries in (
        ("front_sans_route", [f"{m} {p}" for m, p, _ in orphan_calls]),
        ("routes_sans_front", [f'{r["method"]} {r["path"]}' for r in orphan_routes]),
        ("tables_sans_reference", unused_tables),
        ("fonctions_sans_ecran", missing_features),
    ):
        print(f"{name}_20:")
        for entry in entries[:20]:
            print(f"- {entry}")


if __name__ == "__main__":
    main()
