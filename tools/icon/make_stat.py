#!/usr/bin/env python3
"""Draws the Android status-bar icon (ic_stat_name): the same two dots and the line, white on transparent.

    python3 tools/icon/make_stat.py

Writes tools/icon/out/stat/ic_stat_name-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}.png (24, 36, 48, 72, 96 px).
Android paints a notification icon itself (white silhouette), so only the shape matters.
"""
import math
import os
import struct
import zlib

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out", "stat")

DOT_R = 0.155
LINE_HW = 0.050
C1 = (0.27, 0.73)
C2 = (0.73, 0.27)
INSET = 0.05


def sd_segment(x, y, a, b):
    px, py = x - a[0], y - a[1]
    bx, by = b[0] - a[0], b[1] - a[1]
    h = (px * bx + py * by) / (bx * bx + by * by)
    h = 0.0 if h < 0 else 1.0 if h > 1 else h
    return math.hypot(px - bx * h, py - by * h)


def inside(u, v):
    if u < INSET or v < INSET or u > 1 - INSET or v > 1 - INSET:
        return False
    if math.hypot(u - C1[0], v - C1[1]) < DOT_R:
        return True
    if math.hypot(u - C2[0], v - C2[1]) < DOT_R:
        return True
    return sd_segment(u, v, C1, C2) < LINE_HW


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
            row += bytes((255, 255, 255, alpha))     # white: the system tints it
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
    for name, size in (("mdpi", 24), ("hdpi", 36), ("xhdpi", 48), ("xxhdpi", 72), ("xxxhdpi", 96)):
        path = os.path.join(OUT, f"ic_stat_name-{name}.png")
        write_png(path, size, render(size))
        print("wrote", os.path.basename(path))
    print("done:", OUT)


if __name__ == "__main__":
    main()
