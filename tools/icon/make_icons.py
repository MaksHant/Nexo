#!/usr/bin/env python3
"""Draws the Nexo icon and writes every size the apps need. Only the standard library: no PIL, no cairo.

    python3 tools/icon/make_icons.py

Writes into tools/icon/out/:
    icon_1024.png            master (1024×1024)
    AppIcon.iconset/…        every macOS size, plus AppIcon.icns (if `iconutil` is there)
    icon.ico                 Windows (16…256)
    android/ic_launcher-<density>.png and ic_launcher_round-<density>.png
    linux/nexo-<size>.png

The design (variant bridge): a dark rounded square with an arch — the bridge — and a dot at each end: the two
devices it joins. Red on the left, blue on the right.
"""
import math
import os
import struct
import subprocess
import zlib

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")

# ---- the design ----
BG_TOP = (0x1B, 0x1F, 0x2A)
BG_BOTTOM = (0x09, 0x0A, 0x0E)
ACCENT_A = (0xFF, 0x4B, 0x5E)      # red: the left device
ACCENT_B = (0x2E, 0x9B, 0xFF)      # blue: the right device

CORNER = 0.225                     # squircle radius, in a 0..1 square
ARC_C = (0.5, 0.655)               # centre of the bridge arch
ARC_R = 0.255                      # its radius
ARC_HW = 0.036                     # half thickness of the arch
DOT_R = 0.098                      # the two devices at its ends
LEFT_DOT = (ARC_C[0] - ARC_R, ARC_C[1])
RIGHT_DOT = (ARC_C[0] + ARC_R, ARC_C[1])


def mix(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t)


def sd_round_rect(x, y, hw, hh, r):
    dx = abs(x - 0.5) - (hw - r)
    dy = abs(y - 0.5) - (hh - r)
    ax, ay = max(dx, 0.0), max(dy, 0.0)
    return math.hypot(ax, ay) + min(max(dx, dy), 0.0) - r


def sd_arch(x, y):
    """Distance to the upper half of the circle (the bridge), y measured downwards."""
    px, py = x - ARC_C[0], y - ARC_C[1]          # py < 0 is above the centre
    ang = math.atan2(-py, px)                     # 0 = right, π/2 = up, π = left
    if ang < 0:
        ang += 2 * math.pi
    if ang <= math.pi:                            # the upper half only
        return abs(math.hypot(px, py) - ARC_R)
    return min(math.hypot(x - LEFT_DOT[0], y - LEFT_DOT[1]),
               math.hypot(x - RIGHT_DOT[0], y - RIGHT_DOT[1]))


def sample(u, v):
    """Colour and alpha (0 or 255) of one point, in 0..1 coordinates."""
    if sd_round_rect(u, v, 0.5, 0.5, CORNER) > 0:
        return (0, 0, 0, 0)
    col = mix(BG_TOP, BG_BOTTOM, v)                # background: a soft vertical gradient
    if sd_arch(u, v) < ARC_HW:                     # the bridge itself, red on the left into blue on the right
        t = (u - LEFT_DOT[0]) / (RIGHT_DOT[0] - LEFT_DOT[0])
        col = mix(ACCENT_A, ACCENT_B, 0.0 if t < 0 else 1.0 if t > 1 else t)
    if math.hypot(u - LEFT_DOT[0], v - LEFT_DOT[1]) < DOT_R:
        col = ACCENT_A
    if math.hypot(u - RIGHT_DOT[0], v - RIGHT_DOT[1]) < DOT_R:
        col = ACCENT_B
    return (col[0], col[1], col[2], 255)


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
    except Exception as e:                              # not a Mac, or no iconutil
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
