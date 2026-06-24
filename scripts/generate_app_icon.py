#!/usr/bin/env python3
"""Generate Windows .ico and NSIS installer banner BMP from logo.jpg."""
from __future__ import annotations

import argparse
import struct
import sys
from pathlib import Path

from PIL import Image


def square_crop(img: Image.Image) -> Image.Image:
    w, h = img.size
    side = min(w, h)
    left = (w - side) // 2
    top = (h - side) // 2
    return img.crop((left, top, left + side, top + side))


def cover_resize(img: Image.Image, width: int, height: int) -> Image.Image:
    scale = max(width / img.width, height / img.height)
    resized = img.resize((int(img.width * scale), int(img.height * scale)), Image.Resampling.LANCZOS)
    left = (resized.width - width) // 2
    top = (resized.height - height) // 2
    return resized.crop((left, top, left + width, top + height))


def save_bmp3(path: Path, img: Image.Image) -> None:
    """NSIS MUI header bitmap requires legacy Windows 3.x BMP (not BMP V4/V5)."""
    rgb = img.convert("RGB")
    width, height = rgb.size
    pixels = rgb.tobytes()
    row_bytes = width * 3
    pad = (4 - (row_bytes % 4)) % 4
    pixel_data_size = (row_bytes + pad) * height
    header_size = 14 + 40
    file_size = header_size + pixel_data_size

    with path.open("wb") as out:
        out.write(b"BM")
        out.write(struct.pack("<I", file_size))
        out.write(struct.pack("<HH", 0, 0))
        out.write(struct.pack("<I", header_size))
        out.write(struct.pack("<I", 40))
        out.write(struct.pack("<i", width))
        out.write(struct.pack("<i", height))
        out.write(struct.pack("<HH", 1, 24))
        out.write(struct.pack("<I", 0))
        out.write(struct.pack("<I", pixel_data_size))
        out.write(struct.pack("<ii", 0, 0))
        out.write(struct.pack("<I", 0))
        out.write(struct.pack("<I", 0))

        pad_bytes = b"\x00" * pad
        for y in range(height - 1, -1, -1):
            row_start = y * row_bytes
            out.write(pixels[row_start:row_start + row_bytes])
            if pad:
                out.write(pad_bytes)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", type=Path, required=True, help="Source image (logo.jpg)")
    parser.add_argument("--output", type=Path, required=True, help="Output .ico path")
    parser.add_argument(
        "--banner-output",
        type=Path,
        default=None,
        help="Optional NSIS installer header .bmp (150x57)",
    )
    parser.add_argument(
        "--sizes",
        type=int,
        nargs="+",
        default=[16, 32, 48, 64, 128, 256],
        help="Icon sizes embedded in the .ico",
    )
    args = parser.parse_args()

    if not args.source.is_file():
        print(f"[generate_app_icon] source not found: {args.source}", file=sys.stderr)
        return 1

    args.output.parent.mkdir(parents=True, exist_ok=True)

    with Image.open(args.source) as img:
        rgba = square_crop(img).convert("RGBA")
        size_pairs = [(s, s) for s in args.sizes]
        rgba.save(args.output, format="ICO", sizes=size_pairs)

        if args.banner_output is not None:
            banner = cover_resize(rgba, 150, 57)
            save_bmp3(args.banner_output, banner)

    print(f"[generate_app_icon] OK: {args.output} ({args.output.stat().st_size} bytes)")
    if args.banner_output is not None:
        print(
            f"[generate_app_icon] OK: {args.banner_output} "
            f"({args.banner_output.stat().st_size} bytes)"
        )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
