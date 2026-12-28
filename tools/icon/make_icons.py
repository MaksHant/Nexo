#!/usr/bin/env python3
"""Draws the Nexo Astra icon and writes every size the apps need. Only the standard library: no PIL, no cairo.

    python3 tools/icon/make_icons.py

Writes into tools/icon/out/:
    icon_1024.png            master (1024×1024)
    AppIcon.iconset/…        every macOS size, plus AppIcon.icns (if `iconutil` is there)
    icon.ico                 Windows (16…256)
    android/ic_launcher-<density>.png and ic_launcher_round-<density>.png
    linux/nexo-<size>.png

The design: three bright stars on a dark sky, joined by two neon beams that make the letter A (Astra).
"""
import math
import os
import struct
import subprocess
import zlib

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")

# ---- the design ----
BG_TOP = (0x0B, 0x12, 0x1E)
BG_BOTTOM = (0x04, 0x06, 0x0A)
STAR = (0xFF, 0xFF, 0xFF)          # stars are white-hot
BEAM_A = (0x18, 0xE6, 0xA6)        # the left beam: green
BEAM_B = (0x2A, 0x78, 0xFF)        # the right beam: blue

CORNER = 0.225                     # squircle radius, in a 0..1 square
# Three stars: two at the bottom, one up top — the corners of an A.
STARS = [(0.27, 0.72, 0.115), (0.73, 0.72, 0.115), (0.50, 0.27, 0.115)]
# The beams between them.
BEAMS = [((0.27, 0.72), (0.50, 0.27)), ((0.50, 0.27), (0.73, 0.72)),
         ((0.352, 0.56), (0.648, 0.56))]
BEAM_CORE = 0.007                  # half thickness of the bright core of a beam
BEAM_GLOW = 0.042                  # how far the light of a beam reaches


def mix(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t)


def sd_round_rect(x, y, hw, hh, r):
    dx = abs(x - 0.5) - (hw - r)
    dy = abs(y - 0.5) - (hh - r)
    ax, ay = max(dx, 0.0), max(dy, 0.0)
    return math.hypot(ax, ay) + min(max(dx, dy), 0.0) - r


def sd_segment(x, y, a, b):
    px, py = x - a[0], y - a[1]
    bx, by = b[0] - a[0], b[1] - a[1]
    h = (px * bx + py * by) / (bx * bx + by * by)
    h = 0.0 if h < 0 else 1.0 if h > 1 else h
    return math.hypot(px - bx * h, py - by * h), h


def sample(u, v):
    """Colour and alpha (0 or 255) of one point, in 0..1 coordinates. Light adds up like light does."""
    if sd_round_rect(u, v, 0.5, 0.5, CORNER) > 0:
        return (0, 0, 0, 0)
    base = mix(BG_TOP, BG_BOTTOM, v)

    # Light is collected in floats and added to the sky at the end.
    light = [0.0, 0.0, 0.0]

    # Each beam has its own sweep: green at the bottom, blue at the top. The switch happens in a narrow band in
    # the middle — a linear blend would leave almost the whole beam turquoise.
    t = (0.72 - v) / (0.72 - 0.27)
    t = 0.0 if t < 0 else 1.0 if t > 1 else t
    c = mix(BEAM_A, BEAM_B, 0.5 + 0.5 * math.tanh((t - 0.5) * 5.0))
    for a, b in BEAMS:
        d, h = sd_segment(u, v, a, b)
        if d < BEAM_CORE:                       # the hot core of the beam
            k = 1.0 - d / BEAM_CORE * 0.35
            for i in range(3):
                light[i] += c[i] * k * 0.85     # not more than 1: a brighter core burns the colour out
        g = math.exp(-(d / BEAM_GLOW) ** 2)      # and the neon halo around it
        for i in range(3):
            light[i] += c[i] * g * 0.26

    for sx, sy, r in STARS:
        dx = (u - sx) / r
        dy = (v - sy) / r
        # A four-pointed star: the astroid |x|^½ + |y|^½ = 1, which is a diamond with concave sides.
        s = math.sqrt(abs(dx)) + math.sqrt(abs(dy))
        if s < 1.0:
            # An opaque star: the light of the beams behind it must not show through.
            k = 1.0 - 0.30 * s
            for i in range(3):
                light[i] = STAR[i] * k * 1.10
        else:
            # A tighter, weaker halo: a wide white glow on top of a blue beam turns it turquoise.
            g = math.exp(-(dx * dx + dy * dy) / 0.5) * 0.28
            for i in range(3):
                light[i] += STAR[i] * g

    r8 = min(255, int(base[0] + light[0] + 0.5))
    g8 = min(255, int(base[1] + light[1] + 0.5))
    b8 = min(255, int(base[2] + light[2] + 0.5))
    return (r8, g8, b8, 255)


def render(size, ss=2):
    """The icon as rows of RGBA bytes, `ss` samples per pixel on each axis."""
    rows = []
    step = 1.0 / (size * ss)
    total = ss * ss
    for py in range(size):
        row = bytearray()
        for px in range(size):
            sa = sr = sg = sb = 0.0
            for sy in range(ss):
                for sx in range(ss):
                    u = (px * ss + sx + 0.5) * step
                    v = (py * ss + sy + 0.5) * step
                    r, g, b, a = sample(u, v)
                    if a:
                        sa += a
                        sr += r * a
                        sg += g * a
                        sb += b * a
            if sa == 0:
                row += b"\x00\x00\x00\x00"
            else:
                row += bytes((int(sr / sa + 0.5), int(sg / sa + 0.5), int(sb / sa + 0.5), int(sa / total + 0.5)))
        rows.append(bytes(row))
    return rows


def write_png(path, size, rows):
    raw = bytearray()
    for row in rows:
        raw.append(0)                                  # filter: none
        raw += row

    def chunk(tag, data):
        c = struct.pack(">I", len(data)) + tag + data
        return c + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 9))
    png += chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)


def shrink(rows, src, dst):
    """Box-filter the square `rows` (src×src) down to dst×dst."""
    if src == dst:
        return rows
    k = src // dst
    out = []
    for y in range(dst):
        row = bytearray()
        for x in range(dst):
            a = r = g = b = 0
            for dy in range(k):
                line = rows[y * k + dy]
                for dx in range(k):
                    i = (x * k + dx) * 4
                    pa = line[i + 3]
                    if pa:
                        a += pa
                        r += line[i] * pa
                        g += line[i + 1] * pa
                        b += line[i + 2] * pa
            if a == 0:
                row += b"\x00\x00\x00\x00"
            else:
                n = k * k
                row += bytes((int(r / a + 0.5), int(g / a + 0.5), int(b / a + 0.5), int(a / n + 0.5)))
        out.append(bytes(row))
    return out


def circle_mask(rows, size):
    """The same picture clipped to a circle: Android's round launcher icon."""
    out = []
    cx = cy = size / 2.0
    rad = size / 2.0
    for y in range(size):
        row = bytearray()
        for x in range(size):
            i = x * 4
            inside = 0
            for sy in (0.25, 0.75):
                for sx in (0.25, 0.75):
                    if math.hypot(x + sx - cx, y + sy - cy) <= rad:
                        inside += 1
            if inside == 0:
                row += b"\x00\x00\x00\x00"
            else:
                row += bytes(rows[y][i:i + 4])
        out.append(bytes(row))
    return out


def write_ico(path, pngs):
    """A Windows .ico holding PNG-compressed images (Vista and newer)."""
    n = len(pngs)
    header = struct.pack("<HHH", 0, 1, n)
    offset = 6 + 16 * n
    entries = b""
    for size, data in pngs:
        w = 0 if size >= 256 else size
        entries += struct.pack("<BBBBHHII", w, w, 0, 0, 1, 32, len(data), offset)
        offset += len(data)
    with open(path, "wb") as f:
        f.write(header + entries + b"".join(d for _, d in pngs))


def read_png_bytes(path):
    with open(path, "rb") as f:
        return f.read()


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(os.path.join(OUT, "android"), exist_ok=True)
    os.makedirs(os.path.join(OUT, "linux"), exist_ok=True)
    iconset = os.path.join(OUT, "AppIcon.iconset")
    os.makedirs(iconset, exist_ok=True)

    print("drawing 1024…")
    master = render(1024, ss=2)
    cache = {1024: master}
    write_png(os.path.join(OUT, "icon_1024.png"), 1024, master)

    def get(size):
        if size not in cache:
            cache[size] = shrink(master, 1024, size)
        return cache[size]

    for name, size in (("icon_16x16.png", 16), ("icon_16x16@2x.png", 32),
                       ("icon_32x32.png", 32), ("icon_32x32@2x.png", 64),
                       ("icon_128x128.png", 128), ("icon_128x128@2x.png", 256),
                       ("icon_256x256.png", 256), ("icon_256x256@2x.png", 512),
                       ("icon_512x512.png", 512), ("icon_512x512@2x.png", 1024)):
        write_png(os.path.join(iconset, name), size, get(size))
    icns = os.path.join(OUT, "AppIcon.icns")
    try:
        subprocess.run(["iconutil", "-c", "icns", iconset, "-o", icns], check=True)
        print("wrote AppIcon.icns")
    except Exception as e:
        print("no iconutil, skipped AppIcon.icns:", e)

    ico_parts = []
    for size in (16, 24, 32, 48, 64, 128, 256):
        p = os.path.join(OUT, f"win_{size}.png")
        write_png(p, size, get(size))
        ico_parts.append((size, read_png_bytes(p)))
        os.remove(p)
    write_ico(os.path.join(OUT, "icon.ico"), ico_parts)
    print("wrote icon.ico")

    for name, size in (("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)):
        write_png(os.path.join(OUT, "android", f"ic_launcher-{name}.png"), size, get(size))
        write_png(os.path.join(OUT, "android", f"ic_launcher_round-{name}.png"), size,
                  circle_mask(get(size), size))
    print("wrote android/…")

    for size in (16, 24, 32, 48, 64, 128, 256, 512):
        write_png(os.path.join(OUT, "linux", f"nexo-{size}.png"), size, get(size))
    print("wrote linux/…")

    print("done:", OUT)


if __name__ == "__main__":
    main()
