# -*- coding: utf-8 -*-
"""Export method schematic PNGs from Excel into SVG wrappers for method_library."""
from __future__ import annotations

import base64
import re
import zipfile
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
XLSX = ROOT / "doc" / "电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx"
OUT_DIR = ROOT / "src" / "modules" / "method_library" / "assets" / "diagrams"

VIEWBOX_W = 400
VIEWBOX_H = 280

# Sheets missing embedded drawings in the source workbook.
FALLBACK_MEDIA: dict[str, str] = {
    "FTACV": "xl/media/image36.png",
}

NS = {
    "main": "http://schemas.openxmlformats.org/spreadsheetml/2006/main",
    "r": "http://schemas.openxmlformats.org/officeDocument/2006/relationships",
    "rel": "http://schemas.openxmlformats.org/package/2006/relationships",
    "xdr": "http://schemas.openxmlformats.org/drawingml/2006/spreadsheetDrawing",
    "a": "http://schemas.openxmlformats.org/drawingml/2006/main",
}


def rels_map(z: zipfile.ZipFile, path: str) -> dict[str, str]:
    root = ET.fromstring(z.read(path))
    return {
        el.get("Id"): el.get("Target")
        for el in root.findall("rel:Relationship", NS)
        if el.get("Id") and el.get("Target")
    }


def resolve_path(base_file: str, target: str) -> str:
    base_parts = base_file.replace("\\", "/").split("/")[:-1]
    target_parts = target.replace("\\", "/").split("/")
    parts = base_parts[:]
    for part in target_parts:
        if part == "..":
            if parts:
                parts.pop()
        elif part and part != ".":
            parts.append(part)
    return "/".join(parts)


def diagram_file_name(method_code: str) -> str:
    return method_code.lower().replace("-", "_") + ".svg"


def wrap_png_as_svg(png_bytes: bytes, title: str) -> str:
    b64 = base64.b64encode(png_bytes).decode("ascii")
    return (
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {VIEWBOX_W} {VIEWBOX_H}">\n'
        f'  <title>{title}</title>\n'
        f'  <image href="data:image/png;base64,{b64}" x="0" y="0" '
        f'width="{VIEWBOX_W}" height="{VIEWBOX_H}" preserveAspectRatio="xMidYMid meet"/>\n'
        "</svg>\n"
    )


def first_image_for_sheet(z: zipfile.ZipFile, sheet_path: str, wb_rels: dict[str, str]) -> str | None:
    sheet_rels_path = sheet_path.rsplit("/", 1)[0] + "/_rels/" + sheet_path.split("/")[-1] + ".rels"
    if sheet_rels_path not in z.namelist():
        return None
    sheet_rels = rels_map(z, sheet_rels_path)
    sheet_xml = ET.fromstring(z.read(sheet_path))
    drawing = sheet_xml.find("main:drawing", NS)
    if drawing is None:
        return None
    drid = drawing.get("{http://schemas.openxmlformats.org/officeDocument/2006/relationships}id")
    if not drid or drid not in sheet_rels:
        return None
    drawing_path = resolve_path(sheet_path, sheet_rels[drid])
    if drawing_path not in z.namelist():
        return None
    draw_rels_path = drawing_path.rsplit("/", 1)[0] + "/_rels/" + drawing_path.split("/")[-1] + ".rels"
    if draw_rels_path not in z.namelist():
        return None
    draw_rels = rels_map(z, draw_rels_path)
    draw_xml = ET.fromstring(z.read(drawing_path))
    for blip in draw_xml.findall(".//a:blip", NS):
        embed = blip.get("{http://schemas.openxmlformats.org/officeDocument/2006/relationships}embed")
        if embed and embed in draw_rels:
            media_path = resolve_path(drawing_path, draw_rels[embed])
            if media_path in z.namelist():
                return media_path
    return None


def main() -> int:
    if not XLSX.exists():
        raise SystemExit(f"Missing xlsx: {XLSX}")

    OUT_DIR.mkdir(parents=True, exist_ok=True)

    exported: list[str] = []
    missing: list[str] = []

    with zipfile.ZipFile(XLSX) as z:
        wb = ET.fromstring(z.read("xl/workbook.xml"))
        wb_rels = rels_map(z, "xl/_rels/workbook.xml.rels")

        for sh in wb.find("main:sheets", NS):
            name = sh.get("name") or ""
            m = re.search(r"（([A-Za-z0-9\-]+)）\s*$", name)
            if not m:
                continue
            code = m.group(1)
            rid = sh.get("{http://schemas.openxmlformats.org/officeDocument/2006/relationships}id")
            if not rid or rid not in wb_rels:
                missing.append(code)
                continue
            sheet_path = resolve_path("xl/workbook.xml", wb_rels[rid])
            media_path = first_image_for_sheet(z, sheet_path, wb_rels)
            if not media_path and code in FALLBACK_MEDIA:
                media_path = FALLBACK_MEDIA[code]
            if not media_path or media_path not in z.namelist():
                missing.append(code)
                continue
            png_bytes = z.read(media_path)
            svg = wrap_png_as_svg(png_bytes, f"{code} method diagram")
            out_file = OUT_DIR / diagram_file_name(code)
            out_file.write_text(svg, encoding="utf-8")
            exported.append(code)
            print(f"OK {code} -> {out_file.name} ({media_path})")

    print(f"\nExported {len(exported)} diagrams to {OUT_DIR}")
    if missing:
        print("Missing:", ", ".join(missing))
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
