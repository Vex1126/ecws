#!/usr/bin/env python3
"""
Phase 0.5 / 10.1 — validate golden/cdc/cases.json and optionally run eis_golden_json_selftest.

Does not require DearEIS/pyimpspec. For reference-machine diff, run DearEIS separately in CI.
"""
from __future__ import annotations

import argparse
import json
import subprocess
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
MANIFEST = REPO_ROOT / "golden" / "manifest.json"
CASES = REPO_ROOT / "golden" / "cdc" / "cases.json"
REGISTRY = REPO_ROOT / "golden" / "elements-registry.json"

REQUIRED_KINDS = frozenset(
    {"cdc_parse", "cdc_parse_file", "graph_roundtrip", "validate_cdc", "cdc_probe"}
)


def load_cases() -> list[dict]:
    with MANIFEST.open(encoding="utf-8") as mf:
        manifest = json.load(mf)
    rel = manifest.get("cases", "cdc/cases.json")
    path = REPO_ROOT / "golden" / rel
    with path.open(encoding="utf-8") as cf:
        data = json.load(cf)
    if not isinstance(data, list):
        raise SystemExit(f"cases file must be a JSON array: {path}")
    return data


def validate_schema(cases: list[dict]) -> None:
    ids: set[str] = set()
    for i, case in enumerate(cases):
        cid = case.get("id")
        kind = case.get("kind")
        if not cid:
            raise SystemExit(f"case[{i}] missing id")
        if cid in ids:
            raise SystemExit(f"duplicate id: {cid}")
        ids.add(cid)
        if kind not in REQUIRED_KINDS:
            raise SystemExit(f"{cid}: unknown kind {kind!r}")
        if kind in ("cdc_parse", "graph_roundtrip", "validate_cdc", "cdc_probe") and not case.get(
            "expect_parse_fail"
        ):
            if "input" not in case and kind != "cdc_parse_file":
                raise SystemExit(f"{cid}: missing input")
        if kind == "cdc_parse_file" and not case.get("file"):
            raise SystemExit(f"{cid}: cdc_parse_file missing file")
    print(f"[gen_golden] schema OK — {len(cases)} cases, {len(ids)} ids")


def check_registry() -> None:
    if not REGISTRY.is_file():
        print(f"[gen_golden] skip — no {REGISTRY}")
        return
    with REGISTRY.open(encoding="utf-8") as f:
        doc = json.load(f)
    version = doc.get("version")
    if not isinstance(version, int) or version < 1:
        raise SystemExit("elements-registry.json: missing or invalid version")
    elements = doc.get("elements", [])
    if len(elements) < 21:
        raise SystemExit(f"elements-registry.json: expected >=21 elements, got {len(elements)}")
    symbols: set[str] = set()
    allowed_categories = {"basic", "tlm", "container"}
    for i, el in enumerate(elements):
        sym = el.get("symbol")
        if not sym or not isinstance(sym, str):
            raise SystemExit(f"elements-registry.json: element[{i}] missing symbol")
        if sym in symbols:
            raise SystemExit(f"elements-registry.json: duplicate symbol {sym!r}")
        symbols.add(sym)
        cat = el.get("category")
        if cat not in allowed_categories:
            raise SystemExit(f"elements-registry.json: {sym} invalid category {cat!r}")
    schema_path = REPO_ROOT / "golden" / "elements-registry.schema.json"
    if schema_path.is_file():
        print(f"[gen_golden] registry schema file present ({schema_path.name})")
    print(f"[gen_golden] registry OK — v{version}, {len(elements)} elements")


def run_selftest(build_dir: Path) -> int:
    exe = build_dir / "bin" / "eis_golden_json_selftest.exe"
    if not exe.is_file():
        exe = build_dir / "bin" / "eis_golden_json_selftest"
    if not exe.is_file():
        print(f"[gen_golden] skip run — not found: {exe}")
        return 0
    import os

    env = os.environ.copy()
    env["EC_EIS_GOLDEN_DIR"] = str(REPO_ROOT)
    env["EC_EIS_SKIP_PYIMPSPEC"] = "1"
    print(f"[gen_golden] running {exe}")
    return subprocess.call([str(exe)], env=env)


def main() -> int:
    parser = argparse.ArgumentParser(description="EIS golden manifest validator")
    parser.add_argument(
        "--build-dir",
        type=Path,
        default=REPO_ROOT / "build-mingw65-Debug",
        help="CMake build directory for optional selftest run",
    )
    parser.add_argument("--run-selftest", action="store_true", help="Run eis_golden_json_selftest if built")
    args = parser.parse_args()

    if not MANIFEST.is_file():
        print(f"Missing {MANIFEST}", file=sys.stderr)
        return 1

    cases = load_cases()
    validate_schema(cases)
    check_registry()

    if args.run_selftest:
        return run_selftest(args.build_dir)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
