# -*- coding: utf-8 -*-
"""Analyze rule coverage gaps from Excel notes."""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

import openpyxl

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "db" / "tools"))
from generate_method_seeds import SKIP_METHODS, extract_rules, parse_sheet  # noqa: E402

XLSX = ROOT / "doc" / "电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx"
META = ROOT / "db" / "tools" / "generated_methods_meta.json"


def main() -> None:
    meta = json.loads(META.read_text(encoding="utf-8"))
    wb = openpyxl.load_workbook(XLSX, data_only=True)

    print("=== Zero-rule methods ===")
    for sheet_name in wb.sheetnames:
        m = re.search(r"（([A-Za-z0-9\-]+)）\s*$", sheet_name)
        if not m:
            continue
        code = m.group(1)
        if code in SKIP_METHODS:
            continue
        if meta.get(code, {}).get("rule_count", 0) > 0:
            continue
        parsed = parse_sheet(wb[sheet_name])
        param_codes = {p["param_code"] for p in parsed["params"]}
        rules = extract_rules(code, notes := parsed["notes"], param_codes)
        print(f"\n{code}: params={len(parsed['params'])} notes={len(notes)} extractable={len(rules)}")
        print("  params:", ", ".join(sorted(param_codes)))
        for n in notes:
            print("  NOTE:", (n.get("en") or "")[:120])
        if rules:
            for r in rules:
                print("  RULE:", r["rule_code"])


if __name__ == "__main__":
    main()
