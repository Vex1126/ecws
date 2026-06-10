# -*- coding: utf-8 -*-
import re
import openpyxl
from pathlib import Path

xlsx = Path(r"f:\work\projects\ec-host\doc\电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx")
wb = openpyxl.load_workbook(xlsx, data_only=True)

for name in wb.sheetnames[:3]:
    ws = wb[name]
    print("===", name, "rows", ws.max_row, "cols", ws.max_column, "===")
    for r in range(1, min(ws.max_row, 40) + 1):
        row = []
        for c in range(1, min(ws.max_column, 12) + 1):
            v = ws.cell(r, c).value
            if v is not None:
                row.append(f"{c}:{v}")
        if row:
            print(r, " | ".join(row))
    print()

# extract method code from sheet name
for name in wb.sheetnames:
    m = re.search(r"（([A-Za-z0-9\-]+)）\s*$", name)
    code = m.group(1) if m else "?"
    print(name, "->", code)
