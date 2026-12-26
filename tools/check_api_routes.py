#!/usr/bin/env python3
"""Compare frontend api(...) calls with Spring MVC route mappings."""

from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
JAVA = ROOT / "backend" / "src" / "main" / "java" / "ma" / "aurel"
JS = ROOT / "application" / "public" / "js"


def normalize(path: str) -> str:
    path = path.split("?", 1)[0].strip()
    path = re.sub(r"\$\{[^}]+\}", "{param}", path)
    path = re.sub(r"/[A-Za-z0-9_.-]+(?=/|$)", lambda m: m.group(0), path)
    path = re.sub(r"\{[^}]+\}", "{param}", path)
    path = re.sub(r"/+", "/", path)
    return path


def route_patterns() -> set[str]:
    patterns = set()
    for file in JAVA.glob("*.java"):
        text = file.read_text(encoding="utf-8")
        base = re.search(r'@RequestMapping\("([^"]+)"\)', text)
        base = base.group(1) if base else ""
        for _, path in re.findall(
            r'@(Get|Post|Put|Delete|Patch)Mapping\("([^"]+)"\)',
            text,
        ):
            patterns.add(normalize(base + path))
    return patterns


def frontend_calls() -> set[str]:
    calls = set()
    for file in JS.glob("*.js"):
        text = file.read_text(encoding="utf-8")
        for raw in re.findall(r"\bapi\(\s*[`'\"]([^`'\"]+)", text):
            path = raw
            if path.endswith("/"):
                continue
            if path.startswith("/api/"):
                pass
            elif path.startswith("/"):
                path = "/api" + path
            else:
                continue
            calls.add(normalize(path))
        for raw in re.findall(
            r"\bapi\(\s*[`'\"]([^`'\"]+)[`'\"]\s*\+\s*[A-Za-z_][A-Za-z0-9_]*",
            text,
        ):
            path = raw
            if path.startswith("/"):
                path = "/api" + path + "{param}"
            calls.add(normalize(path))
        for raw in re.findall(r"\bapi\(\s*([`'\"])(.*?)\1", text, re.S):
            path = raw[1]
            if path.endswith("/"):
                continue
            if path.startswith("/api/"):
                pass
            elif path.startswith("/"):
                path = "/api" + path
            else:
                continue
            calls.add(normalize(path))
    return calls


def main() -> int:
    routes = route_patterns()
    calls = frontend_calls()
    def matches(call: str) -> bool:
        for route in routes:
            pattern = re.escape(route).replace(r"\{param\}", r"[^/]+")
            if re.fullmatch(pattern, call):
                return True
        return False

    missing = sorted(call for call in calls if not matches(call))
    print(f"routes={len(routes)} frontend_calls={len(calls)} missing={len(missing)}")
    for call in missing:
        print(call)
    return 1 if missing else 0


if __name__ == "__main__":
    sys.exit(main())
