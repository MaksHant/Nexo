#!/usr/bin/env python3
"""Puts the generated Nexo icons where each app reads them, and the one the README shows.

    python3 tools/icon/make_icons.py && python3 tools/icon/make_menubar.py && python3 tools/icon/make_stat.py
    python3 tools/icon/install_icons.py

docs/nexo-icon.png              the picture at the top of README.md (the old banner is removed)
macOS   Assets.xcassets/AppIcon.appiconset/{16,32,64,128,256,512,1024}.png
macOS   Assets.xcassets/MenuBarIcon.imageset/MenuBarIcon{,@2x,@3x}.png   (one colour, for the menu bar)
Android mipmap-<density>/ic_launcher.png and ic_launcher_round.png (the old .webp files and the adaptive-icon
        XMLs go, so the launcher shows this icon as it is)
Android drawable-<density>/ic_stat_name.png      (the status bar / notification icon)
Windows windows/AirBridge/icon.ico
Linux   linux/crates/app/assets/icon-{32,64,256}.png
"""
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))


def src(*parts):
    p = os.path.join(OUT, *parts)
    if not os.path.exists(p):
        sys.exit(f"нет файла {p} — сначала запусти tools/icon/make_icons.py (и make_menubar.py, make_stat.py)")
    return p


def copy_once(from_path, to_path):
    os.makedirs(os.path.dirname(to_path), exist_ok=True)
    shutil.copyfile(from_path, to_path)
    print("  ", os.path.relpath(to_path, ROOT))


def remove(path):
    if os.path.exists(path):
        os.remove(path)
        print("  ", os.path.relpath(path, ROOT), "(removed)")


def main():
    print("README:")
    copy_once(src("icon_1024.png"), os.path.join(ROOT, "docs/nexo-icon.png"))
    remove(os.path.join(ROOT, "docs/airbridge.jpg"))      # the old banner, with the old name on it

    print("macOS:")
    mac = os.path.join(ROOT, "macOS/AirBridge/Assets.xcassets/AppIcon.appiconset")
    for name, size in (("16.png", "icon_16x16.png"), ("32.png", "icon_32x32.png"),
                       ("64.png", "icon_32x32@2x.png"), ("128.png", "icon_128x128.png"),
                       ("256.png", "icon_256x256.png"), ("512.png", "icon_256x256@2x.png"),
                       ("1024.png", "icon_512x512@2x.png")):
        copy_once(src("AppIcon.iconset", size), os.path.join(mac, name))

    print("macOS, menu bar:")
    bar = os.path.join(ROOT, "macOS/AirBridge/Assets.xcassets/MenuBarIcon.imageset")
    for name in ("MenuBarIcon.png", "MenuBarIcon@2x.png", "MenuBarIcon@3x.png"):
        copy_once(src("menubar", name), os.path.join(bar, name))

    print("Android:")
    res = os.path.join(ROOT, "android/app/src/main/res")
    for density in ("mdpi", "hdpi", "xhdpi", "xxhdpi", "xxxhdpi"):
        folder = os.path.join(res, f"mipmap-{density}")
        for old in ("ic_launcher.webp", "ic_launcher_round.webp", "ic_launcher_foreground.webp",
                    "ic_launcher.png", "ic_launcher_round.png"):
            remove(os.path.join(folder, old))
        copy_once(src("android", f"ic_launcher-{density}.png"), os.path.join(folder, "ic_launcher.png"))
        copy_once(src("android", f"ic_launcher_round-{density}.png"), os.path.join(folder, "ic_launcher_round.png"))
        # the status bar / notification icon
        draw = os.path.join(res, f"drawable-{density}")
        os.makedirs(draw, exist_ok=True)
        copy_once(src("stat", f"ic_stat_name-{density}.png"), os.path.join(draw, "ic_stat_name.png"))
    # The adaptive icons point at a foreground we no longer ship: the plain PNG above takes their place.
    anydpi = os.path.join(res, "mipmap-anydpi-v26")
    if os.path.isdir(anydpi):
        for f in os.listdir(anydpi):
            if f.startswith("ic_launcher"):
                remove(os.path.join(anydpi, f))

    print("Windows:")
    copy_once(src("icon.ico"), os.path.join(ROOT, "windows/AirBridge/icon.ico"))

    print("Linux:")
    linux = os.path.join(ROOT, "linux/crates/app/assets")
    for size in (32, 64, 256):
        copy_once(src("linux", f"nexo-{size}.png"), os.path.join(linux, f"icon-{size}.png"))

    print("done")


if __name__ == "__main__":
    main()
