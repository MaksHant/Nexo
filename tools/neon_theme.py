#!/usr/bin/env python3
"""Puts Nexo's neon palette into the Mac app: the Theme block in AirBridgeApp.swift.

    python3 tools/neon_theme.py            # show what would change
    python3 tools/neon_theme.py --apply

Only that one small block is replaced (the file is 79 KB and is not touched anywhere else).
"""
import io
import os
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
APPLY = "--apply" in sys.argv
FILE = os.path.join(ROOT, "macOS/AirBridge/AirBridgeApp.swift")

OLD = """enum Theme {
    static let accent = Color(red: 0x5B / 255, green: 0x9D / 255, blue: 0xFF / 255)
    static let destructive = Color(red: 0xEF / 255, green: 0x44 / 255, blue: 0x44 / 255)
    static let radius: CGFloat = 10
    static let xs: CGFloat = 4, sm: CGFloat = 8, md: CGFloat = 16
    static let motion = Animation.easeOut(duration: 0.18)
}"""

NEW = """enum Theme {
    /// Nexo's neon: the green of the icon on one side, its blue on the other.
    static let accent = Color(red: 0x3E / 255, green: 0xE7 / 255, blue: 0xC8 / 255)
    static let accentAlt = Color(red: 0x2E / 255, green: 0x9B / 255, blue: 0xFF / 255)
    /// The green-to-blue sweep used for the switches, the picked tabs and the primary buttons.
    static let gradient = LinearGradient(colors: [accent, accentAlt], startPoint: .topLeading, endPoint: .bottomTrailing)
    /// A soft light in the accent colour: what makes a thing look switched on.
    static let glow = Color(red: 0x3E / 255, green: 0xE7 / 255, blue: 0xC8 / 255).opacity(0.45)
    static let destructive = Color(red: 0xFF / 255, green: 0x4B / 255, blue: 0x5E / 255)
    /// The page behind everything and the card on top of it (dark, with a hint of blue-green).
    static let page = Color(red: 0x06 / 255, green: 0x09 / 255, blue: 0x0D / 255)
    static let surface = Color(red: 0x0C / 255, green: 0x12 / 255, blue: 0x18 / 255)
    static let hairline = Color(red: 0x3E / 255, green: 0xE7 / 255, blue: 0xC8 / 255).opacity(0.18)
    static let radius: CGFloat = 12
    static let xs: CGFloat = 4, sm: CGFloat = 8, md: CGFloat = 16
    static let motion = Animation.easeOut(duration: 0.18)
}"""


def main():
    with io.open(FILE, encoding="utf-8") as f:
        text = f.read()
    if NEW in text:
        print("уже так")
        return
    if OLD not in text:
        print("не нашёл старый блок Theme — файл изменился, ничего не делаю")
        sys.exit(1)
    print("заменю блок Theme в macOS/AirBridge/AirBridgeApp.swift")
    if APPLY:
        with io.open(FILE, "w", encoding="utf-8", newline="") as f:
            f.write(text.replace(OLD, NEW))
        print("applied")
    else:
        print("run again with --apply")


if __name__ == "__main__":
    main()
