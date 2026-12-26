#!/usr/bin/env python3
"""Generate the complete PostgreSQL data dictionary from the isolated work DB."""

from pathlib import Path
import os
import subprocess

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "docs" / "merise" / "Dictionnaire_donnees_complet.md"
DB = os.environ.get("DB_NAME", "maison_aurel_work_20261222_014511")
PSQL = r"C:\Program Files\PostgreSQL\19\bin\psql.exe"


def query(sql: str) -> list[str]:
    result = subprocess.run(
        [PSQL, "-U", "postgres", "-d", DB, "-At", "-F", "|", "-c", sql],
        check=True,
        capture_output=True,
        text=True,
        encoding="utf-8",
    )
    return [line for line in result.stdout.splitlines() if line]


def main() -> None:
    columns = query("""
        SELECT table_name,ordinal_position,column_name,data_type,is_nullable,column_default
        FROM information_schema.columns
        WHERE table_schema='public'
          AND table_name NOT IN ('hero_clip','images_used')
          AND table_name IN (
            SELECT table_name FROM information_schema.tables
            WHERE table_schema='public' AND table_type='BASE TABLE'
          )
        ORDER BY table_name,ordinal_position
    """)
    constraints = query("""
        SELECT c.relname,con.conname,con.contype,pg_get_constraintdef(con.oid)
        FROM pg_constraint con
        JOIN pg_class c ON c.oid=con.conrelid
        JOIN pg_namespace n ON n.oid=c.relnamespace
        WHERE n.nspname='public'
          AND c.relname NOT IN ('hero_clip','images_used')
        ORDER BY c.relname,con.conname
    """)
    views = query("""
        SELECT table_name FROM information_schema.views
        WHERE table_schema='public' ORDER BY table_name
    """)
    triggers = query("""
        SELECT tg.tgname FROM pg_trigger tg
        JOIN pg_class c ON c.oid=tg.tgrelid
        JOIN pg_namespace n ON n.oid=c.relnamespace
        WHERE n.nspname='public' AND NOT tg.tgisinternal
        ORDER BY tg.tgname
    """)

    by_table: dict[str, list[list[str]]] = {}
    for line in columns:
        parts = line.split("|")
        by_table.setdefault(parts[0], []).append(parts)

    by_constraint: dict[str, list[str]] = {}
    for line in constraints:
        table, name, kind, definition = line.split("|", 3)
        by_constraint.setdefault(table, []).append(
            f"`{name}` ({kind}) — {definition}"
        )

    output = [
        "# Dictionnaire complet des données — MAISON AUREL",
        "",
        f"Source vérifiée : copie isolée `{DB}`.",
        "Périmètre : 32 tables du schéma cible PostgreSQL.",
        f"Vues publiques : {len(views)}. Triggers publics : {len(triggers)}.",
        "",
        "Les tables `hero_clip` et `images_used` sont conservées comme extensions",
        "de la copie de travail mais ne font pas partie des 32 tables du cahier.",
        "",
    ]

    for table, rows in by_table.items():
        output.extend([f"## `{table}`", "", "| # | Colonne | Type | Nullable | Défaut |", "|---:|---|---|---|---|"])
        for row in rows:
            _, position, column, data_type, nullable, default = row
            output.append(
                f"| {position} | `{column}` | `{data_type}` | "
                f"{'oui' if nullable == 'YES' else 'non'} | "
                f"`{default or '—'}` |"
            )
        output.extend(["", "Contraintes :", ""])
        for item in by_constraint.get(table, []):
            output.append(f"- {item}")
        output.append("")

    OUTPUT.write_text("\n".join(output), encoding="utf-8")
    print(f"generated {OUTPUT} ({len(by_table)} tables)")


if __name__ == "__main__":
    main()
