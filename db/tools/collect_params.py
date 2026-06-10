# -*- coding: utf-8 -*-
import re
import openpyxl
from pathlib import Path
from collections import defaultdict

xlsx = Path(r"f:\work\projects\ec-host\doc\电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx")
wb = openpyxl.load_workbook(xlsx, data_only=True)

SKIP = 25
all_params = defaultdict(set)

for name in wb.sheetnames:
    m = re.search(r"（([A-Za-z0-9\-]+)）\s*$", name)
    code = m.group(1) if m else name
    ws = wb[name]
    for r in range(2, ws.max_row + 1):
        p = ws.cell(r, 1).value
        if not p or str(p).strip().lower() == "notes":
            break
        p = str(p).strip()
        cn = ws.cell(r, 5).value
        rng = ws.cell(r, 6).value or ws.cell(r, 2).value
        all_params[p].add((code, str(cn or ""), str(rng or "")))

print("UNIQUE PARAMS", len(all_params))
for p in sorted(all_params.keys()):
    codes = sorted({c for c, _, _ in all_params[p]})
    sample = next(iter(all_params[p]))
    print(f"{p} | codes={codes} | cn={sample[1]} | rng={sample[2][:60]}")
