import re, openpyxl
from pathlib import Path

xlsx = Path(r"f:\work\projects\ec-host\doc\电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx")
wb = openpyxl.load_workbook(xlsx, data_only=True)
for code in ["SSF", "DDPA", "IPAD", "ECN"]:
    for name in wb.sheetnames:
        if f"（{code}）" in name:
            ws = wb[name]
            print("===", name, "===")
            for r in range(2, ws.max_row + 1):
                en = ws.cell(r, 1).value
                if not en:
                    continue
                if str(en).strip().lower() == "notes":
                    break
                print(r, en, "|", ws.cell(r, 5).value)
            print()
