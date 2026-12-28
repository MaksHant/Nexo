#!/usr/bin/env python3
"""Draws the menu bar icon for macOS: the Nexo Astra sign — three stars and the two beams, one colour, 18 px.

    python3 tools/icon/make_menubar.py

Writes tools/icon/out/menubar/MenuBarIcon.png (18), @2x (36), @3x (54).
A template image: the system paints it (white in the dark menu bar, black in the light one).
"""
import math
import os
import struct
import zlib

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out", "menubar")

# The same numbers as the app icon (tools/icon/make_icons.py): three stars at the corners of an A and the two
# beams between them. One colour, and only the silhouette has to survive at 18 px.
STARS = [(0.262, 0.780, 0.150), (0.738, 0.780, 0.150), (0.50, 0.200, 0.150)]
BEAMS = [((0.262, 0.780), (0.50, 0.200)), ((0.50, 0.200), (0.738, 0.780))]
BEAM_HW = 0.032                    # half thickness of a beam
INSET = 0.04                       # a little air around the shapes


def sd_segment(x, y, a, b):
    px, py = x - a[0], y - a[1]
    bx, by = b[0] - a[0], b[1] - a[1]
    h = (px * bx + py * by) / (bx * bx + by * by)
    h = 0.0 if h < 0 else 1.0 if h > 1 else h
    return math.hypot(px - bx * h, py - by * h)


def inside(u, v):
    """Is this point part of the glyph?"""
    if u < INSET or v < INSET or u > 1 - INSET or v > 1 - INSET:
        return False
    for a, b in BEAMS:
        if sd_segment(u, v, a, b) < BEAM_HW:
            return True
    for sx, sy, r in STARS:
        dx = (u - sx) / r
        dy = (v - sy) / r
        # A four-pointed star: the astroid |x|^½ + |y|^½ = 1, a diamond with concave sides.
        if math.sqrt(abs(dx)) + math.sqrt(abs(dy)) < 1.0:
            return True
    return False


def render(size, ss=4):
    rows = []
    step = 1.0 / (size * ss)
    total = ss * ss
    for py in range(size):
        row = bytearray()
        for px in range(size):
            hits = 0
            for sy in range(ss):
                for sx in range(ss):
                    if inside((px * ss + sx + 0.5) * step, (py * ss + sy + 0.5) * step):
                        hits += 1
            alpha = int(hits * 255 / total + 0.5)
            row += bytes((0, 0, 0, alpha))            # black: a template image, the system repaints it
        rows.append(bytes(row))
    return rows


def write_png(path, size, rows):
    raw = bytearray()
    for row in rows:
        raw.append(0)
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


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, size in (("MenuBarIcon.png", 18), ("MenuBarIcon@2x.png", 36), ("MenuBarIcon@3x.png", 54)):
        write_png(os.path.join(OUT, name), size, render(size))
        print("wrote", name)
    print("done:", OUT)


if __name__ == "__main__":
    main()
