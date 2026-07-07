#!/usr/bin/env python3
"""Generate Windows .ico and NSIS installer banner BMP from logo.png (or logo.jpg)."""
from __future__ import annotations

import argparse
import io
import struct
import sys
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image


def remove_outer_fill(img: Image.Image) -> Image.Image:
    """Drop exterior white/gray filler so only the rounded icon remains on alpha."""
    rgba = img.convert("RGBA")
    arr = np.asarray(rgba).copy()
    h, w = arr.shape[:2]
    rgb = arr[:, :, :3].astype(np.float32)
    alpha = arr[:, :, 3].astype(np.float32)

    mx = rgb.max(axis=2)
    mn = rgb.min(axis=2)
    sat = (mx - mn) / (mx + 1e-6)
    lum = rgb.mean(axis=2)

    # Exterior white (jpg) or already-transparent fringe.
    near_white = (lum > 245) & (sat < 0.08)
    # Light gray corner filler between rounded icon and image bounds.
    light_fill = (sat < 0.12) & (lum > 130) & (alpha > 8)

    bg = np.zeros((h, w), dtype=bool)
    q: deque[tuple[int, int]] = deque()

    def seed(y: int, x: int) -> None:
        if (near_white[y, x] or light_fill[y, x]) and not bg[y, x]:
            bg[y, x] = True
            q.append((y, x))

    for x in range(w):
        seed(0, x)
        seed(h - 1, x)
    for y in range(h):
        seed(y, 0)
        seed(y, w - 1)

    while q:
        y, x = q.popleft()
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and not bg[ny, nx]:
                if near_white[ny, nx] or light_fill[ny, nx]:
                    bg[ny, nx] = True
                    q.append((ny, nx))

    arr[bg, 3] = 0

    ys, xs = np.where(arr[:, :, 3] > 8)
    if len(xs) == 0:
        return rgba
    pad = 2
    x0 = max(0, int(xs.min()) - pad)
    x1 = min(w, int(xs.max()) + 1 + pad)
    y0 = max(0, int(ys.min()) - pad)
    y1 = min(h, int(ys.max()) + 1 + pad)
    return Image.fromarray(arr[y0:y1, x0:x1], "RGBA")


def square_canvas(img: Image.Image) -> Image.Image:
    """Center icon content on a transparent square canvas."""
    w, h = img.size
    side = max(w, h)
    canvas = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    canvas.paste(img, ((side - w) // 2, (side - h) // 2), img)
    return canvas


def cover_resize(img: Image.Image, width: int, height: int) -> Image.Image:
    scale = max(width / img.width, height / img.height)
    resized = img.resize((int(img.width * scale), int(img.height * scale)), Image.Resampling.LANCZOS)
    left = (resized.width - width) // 2
    top = (resized.height - height) // 2
    return resized.crop((left, top, left + width, top + height))


def save_bmp3(path: Path, img: Image.Image) -> None:
    """NSIS MUI header bitmap requires legacy Windows 3.x BMP (not BMP V4/V5)."""
    # Flatten onto white for the installer header strip (BMP has no alpha).
    flat = Image.new("RGB", img.size, (255, 255, 255))
    flat.paste(img, mask=img.split()[3] if img.mode == "RGBA" else None)
    rgb = flat.convert("RGB")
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
            out.write(pixels[row_start : row_start + row_bytes])
            if pad:
                out.write(pad_bytes)


def save_ico(path: Path, rgba: Image.Image, sizes: list[int]) -> None:
    """Write a Vista+ ICO with PNG payloads so exe/taskbar icons keep alpha."""
    unique_sizes = sorted({max(1, min(256, int(s))) for s in sizes})
    images: list[tuple[int, bytes]] = []
    for side in unique_sizes:
        frame = rgba.resize((side, side), Image.Resampling.LANCZOS)
        buf = io.BytesIO()
        frame.save(buf, format="PNG")
        images.append((side, buf.getvalue()))

    count = len(images)
    data_offset = 6 + 16 * count
    with path.open("wb") as out:
        out.write(b"\x00\x00\x01\x00")
        out.write(struct.pack("<H", count))
        png_offset = data_offset
        for side, png in images:
            width = 0 if side >= 256 else side
            out.write(
                struct.pack(
                    "<BBBBHHII",
                    width,
                    width,
                    0,
                    0,
                    1,
                    32,
                    len(png),
                    png_offset,
                )
            )
            png_offset += len(png)
        for _, png in images:
            out.write(png)


def prepare_logo(source: Path, png_output: Path | None = None) -> Image.Image:
    with Image.open(source) as img:
        rgba = square_canvas(remove_outer_fill(img))
    if png_output is not None:
        png_output.parent.mkdir(parents=True, exist_ok=True)
        rgba.save(png_output, "PNG")
    return rgba


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", type=Path, required=True, help="Source image (logo.png / logo.jpg)")
    parser.add_argument("--output", type=Path, required=True, help="Output .ico path")
    parser.add_argument(
        "--png-output",
        type=Path,
        default=None,
        help="Optional cleaned transparent logo.png path",
    )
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
        default=[16, 20, 24, 32, 48, 64, 128, 256],
        help="Icon sizes embedded in the .ico",
    )
    args = parser.parse_args()

    if not args.source.is_file():
        print(f"[generate_app_icon] source not found: {args.source}", file=sys.stderr)
        return 1

    args.output.parent.mkdir(parents=True, exist_ok=True)
    rgba = prepare_logo(args.source, args.png_output)
    save_ico(args.output, rgba, args.sizes)

    if args.banner_output is not None:
        banner = cover_resize(rgba, 150, 57)
        save_bmp3(args.banner_output, banner)

    print(f"[generate_app_icon] OK: {args.output} ({args.output.stat().st_size} bytes)")
    if args.png_output is not None:
        print(f"[generate_app_icon] OK: {args.png_output} ({args.png_output.stat().st_size} bytes)")
    if args.banner_output is not None:
        print(
            f"[generate_app_icon] OK: {args.banner_output} "
            f"({args.banner_output.stat().st_size} bytes)"
        )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
