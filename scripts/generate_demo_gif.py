#!/usr/bin/env python3
import pathlib
import sys


WIDTH = 320
HEIGHT = 200
FRAME_DELAY_CS = 18


def read_ppm(path: pathlib.Path) -> tuple[int, int, bytes]:
    data = path.read_bytes()
    pos = 0

    def token() -> bytes:
        nonlocal pos
        while pos < len(data) and data[pos] in b" \t\r\n":
            pos += 1
        if pos < len(data) and data[pos] == ord("#"):
            while pos < len(data) and data[pos] not in b"\r\n":
                pos += 1
            return token()
        start = pos
        while pos < len(data) and data[pos] not in b" \t\r\n":
            pos += 1
        return data[start:pos]

    magic = token()
    if magic != b"P6":
        raise ValueError(f"{path}: expected P6 PPM")
    width = int(token())
    height = int(token())
    max_value = int(token())
    if max_value != 255:
        raise ValueError(f"{path}: expected max value 255")
    if pos < len(data) and data[pos] in b" \t\r\n":
        pos += 1
    pixels = data[pos:]
    expected = width * height * 3
    if len(pixels) < expected:
        raise ValueError(f"{path}: truncated PPM payload")
    return width, height, pixels[:expected]


def palette_bytes() -> bytes:
    out = bytearray()
    for index in range(256):
        r = index & 0xE0
        g = (index & 0x1C) << 3
        b = (index & 0x03) << 6
        out.extend((r | (r >> 3) | (r >> 6), g | (g >> 3) | (g >> 6), b | (b >> 2) | (b >> 4) | (b >> 6)))
    return bytes(out)


def quantize_frame(width: int, height: int, pixels: bytes) -> bytes:
    out = bytearray(WIDTH * HEIGHT)
    for y in range(HEIGHT):
        src_y = min(height - 1, y * height // HEIGHT)
        for x in range(WIDTH):
            src_x = min(width - 1, x * width // WIDTH)
            offset = (src_y * width + src_x) * 3
            r = pixels[offset]
            g = pixels[offset + 1]
            b = pixels[offset + 2]
            out[y * WIDTH + x] = (r & 0xE0) | ((g & 0xE0) >> 3) | (b >> 6)
    return bytes(out)


def pack_codes(codes: list[int], code_size: int) -> bytes:
    out = bytearray()
    bit_buffer = 0
    bit_count = 0
    for code in codes:
        bit_buffer |= code << bit_count
        bit_count += code_size
        while bit_count >= 8:
            out.append(bit_buffer & 0xFF)
            bit_buffer >>= 8
            bit_count -= 8
    if bit_count:
        out.append(bit_buffer & 0xFF)
    return bytes(out)


def literal_lzw(indices: bytes) -> bytes:
    clear = 256
    end = 257
    codes: list[int] = [clear]
    literal_count = 0
    for value in indices:
        codes.append(value)
        literal_count += 1
        if literal_count == 250:
            codes.append(clear)
            literal_count = 0
    codes.append(end)
    return pack_codes(codes, 9)


def data_blocks(data: bytes) -> bytes:
    out = bytearray()
    for offset in range(0, len(data), 255):
        chunk = data[offset : offset + 255]
        out.append(len(chunk))
        out.extend(chunk)
    out.append(0)
    return bytes(out)


def write_gif(frames: list[bytes], out_path: pathlib.Path) -> None:
    stream = bytearray()
    stream.extend(b"GIF89a")
    stream.extend(WIDTH.to_bytes(2, "little"))
    stream.extend(HEIGHT.to_bytes(2, "little"))
    stream.extend(bytes([0xF7, 0x00, 0x00]))
    stream.extend(palette_bytes())
    stream.extend(b"!\xFF\x0BNETSCAPE2.0\x03\x01\x00\x00\x00")
    for frame in frames:
        stream.extend(b"!\xF9\x04\x04")
        stream.extend(FRAME_DELAY_CS.to_bytes(2, "little"))
        stream.extend(b"\x00\x00")
        stream.extend(b",")
        stream.extend((0).to_bytes(2, "little"))
        stream.extend((0).to_bytes(2, "little"))
        stream.extend(WIDTH.to_bytes(2, "little"))
        stream.extend(HEIGHT.to_bytes(2, "little"))
        stream.extend(b"\x00")
        stream.extend(b"\x08")
        stream.extend(data_blocks(literal_lzw(frame)))
    stream.extend(b";")
    out_path.write_bytes(bytes(stream))


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: generate_demo_gif.py <repo-root>", file=sys.stderr)
        return 2

    root = pathlib.Path(sys.argv[1])
    live_frame_dir = root / "artifacts/videos/live-display-frames"
    live_sources = sorted(live_frame_dir.glob("live-display-*.ppm"))
    if len(live_sources) >= 6:
        sources = live_sources[:6]
        source_label = "`artifacts/videos/live-display-frames/live-display-*.ppm`"
        claim = "animated GIF capture from QEMU monitor screendump frames of the live VNC/display surface"
    else:
        sources = [
            root / "artifacts/screenshots/demo.ppm",
            root / "artifacts/screenshots/live-display.ppm",
        ] * 3
        source_label = "`artifacts/screenshots/demo.ppm`, `artifacts/screenshots/live-display.ppm`"
        claim = "animated GIF capture from evaluator-generated QEMU artifacts"

    frames: list[bytes] = []
    for source in sources:
        width, height, pixels = read_ppm(source)
        frames.append(quantize_frame(width, height, pixels))

    out_dir = root / "artifacts/videos"
    out_dir.mkdir(parents=True, exist_ok=True)
    gif_path = out_dir / "demo.gif"
    write_gif(frames, gif_path)

    report = root / "artifacts/video_capture_report.md"
    report.write_text(
        "\n".join(
            [
                "# Video Capture Demo",
                "",
                f"Artifact: `{gif_path.relative_to(root)}`",
                f"Frames: {len(frames)}",
                f"Size: {WIDTH}x{HEIGHT}",
                f"Source frames: {source_label}",
                "",
                f"Claim boundary: {claim}, not audio capture, real hardware proof, or a polished live stage recording.",
            ]
        )
        + "\n",
        encoding="utf-8",
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
