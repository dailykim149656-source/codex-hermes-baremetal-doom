#!/usr/bin/env python3
"""Render a raw PPM demo frame into PNG and an HTML preview.

The script intentionally uses only the Python standard library so the final
demo polish path does not add image-processing dependencies to the OS harness.
"""

from __future__ import annotations

import base64
import binascii
import pathlib
import struct
import sys
import zlib


def _read_token(data: bytes, offset: int) -> tuple[bytes, int]:
    length = len(data)
    while offset < length:
        value = data[offset]
        if value == ord("#"):
            while offset < length and data[offset] not in (10, 13):
                offset += 1
        elif chr(value).isspace():
            offset += 1
        else:
            break

    start = offset
    while offset < length and not chr(data[offset]).isspace():
        offset += 1
    return data[start:offset], offset


def read_ppm(path: pathlib.Path) -> tuple[int, int, bytes]:
    data = path.read_bytes()
    magic, offset = _read_token(data, 0)
    width_token, offset = _read_token(data, offset)
    height_token, offset = _read_token(data, offset)
    maxval_token, offset = _read_token(data, offset)

    if magic != b"P6":
        raise ValueError(f"{path} is not a raw P6 PPM")
    width = int(width_token)
    height = int(height_token)
    maxval = int(maxval_token)
    if maxval != 255:
        raise ValueError(f"unsupported PPM max value {maxval}; expected 255")

    if offset < len(data) and chr(data[offset]).isspace():
        offset += 1

    pixels = data[offset:]
    expected = width * height * 3
    if len(pixels) != expected:
        raise ValueError(f"expected {expected} RGB bytes, found {len(pixels)}")
    return width, height, pixels


def png_chunk(kind: bytes, payload: bytes) -> bytes:
    return (
        struct.pack(">I", len(payload))
        + kind
        + payload
        + struct.pack(">I", binascii.crc32(kind + payload) & 0xFFFFFFFF)
    )


def write_png(path: pathlib.Path, width: int, height: int, pixels: bytes) -> None:
    rows = []
    row_width = width * 3
    for y in range(height):
        start = y * row_width
        rows.append(b"\x00" + pixels[start : start + row_width])

    payload = b"".join(
        [
            b"\x89PNG\r\n\x1a\n",
            png_chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)),
            png_chunk(b"IDAT", zlib.compress(b"".join(rows), level=9)),
            png_chunk(b"IEND", b""),
        ]
    )
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(payload)


def write_html(path: pathlib.Path, ppm_path: pathlib.Path, png_path: pathlib.Path, width: int, height: int) -> None:
    encoded = base64.b64encode(png_path.read_bytes()).decode("ascii")
    title = png_path.stem.replace("-", " ").title()
    path.write_text(
        f"""<!doctype html>
<html lang="en">
<meta charset="utf-8">
<title>Hermes OS-Doom {title} Preview</title>
<style>
  body {{
    margin: 0;
    min-height: 100vh;
    display: grid;
    place-items: center;
    background: #111;
    color: #eee;
    font: 14px/1.4 system-ui, sans-serif;
  }}
  main {{
    width: min(960px, 92vw);
  }}
  img {{
    width: 100%;
    image-rendering: pixelated;
    border: 1px solid #444;
    background: #000;
  }}
  code {{
    color: #9fd;
  }}
</style>
<main>
  <h1>Hermes OS-Doom {title} Preview</h1>
  <p>Generated from the QEMU demo artifact produced by the matching <code>evaluate.sh</code> gate.</p>
  <img alt="Downsampled Doom/Freedoom frame from the QEMU kernel demo" width="{width}" height="{height}" src="data:image/png;base64,{encoded}">
  <p>Source frame: <code>{ppm_path.as_posix()}</code>. Preview: <code>{png_path.as_posix()}</code>.</p>
</main>
</html>
""",
        encoding="utf-8",
    )


def main(argv: list[str]) -> int:
    if len(argv) != 4:
        print("usage: render_demo_preview.py <demo.ppm> <demo.png> <demo.html>", file=sys.stderr)
        return 2

    ppm_path = pathlib.Path(argv[1])
    png_path = pathlib.Path(argv[2])
    html_path = pathlib.Path(argv[3])
    width, height, pixels = read_ppm(ppm_path)
    write_png(png_path, width, height, pixels)
    write_html(html_path, ppm_path, png_path, width, height)
    print(f"DEMO_PREVIEW_OK {png_path} {html_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
