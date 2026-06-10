#!/usr/bin/env python3
"""Extract embedded PNG raster from method diagram SVG wrappers."""
from __future__ import annotations

import base64
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "src" / "modules" / "method_library" / "assets" / "diagrams"


def main() -> int:
    pattern = re.compile(r"data:image/png;base64,([A-Za-z0-9+/=]+)")
    count = 0
    for svg in sorted(OUT_DIR.glob("*.svg")):
        text = svg.read_text(encoding="utf-8")
        match = pattern.search(text)
        if not match:
            print("skip", svg.name)
            continue
        png = svg.with_suffix(".png")
        png.write_bytes(base64.b64decode(match.group(1)))
        print("ok", png.name)
        count += 1
    print("extracted", count)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
