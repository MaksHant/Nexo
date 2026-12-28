#!/usr/bin/env python3
"""Writes updates.json, the list the apps look at for a new version (docs/releasing.md).
   make_list.py <version> <folder with the downloads> <what's new, a sentence or two>

Only the files that are actually in the folder are listed, so a release that has just the Mac and the Android
build in it works too."""
import hashlib, json, os, sys

BASE = "https://github.com/MaksHant/Nexo/releases/download/v{}/"
FILES = {
    "android": "Nexo-Android.apk", "macos": "Nexo-macOS.dmg",
    "windows-x64": "Nexo-Windows-x64.exe", "windows-arm64": "Nexo-Windows-ARM64.exe",
    "linux-x86_64": "Nexo-Linux-x86_64.AppImage", "linux-aarch64": "Nexo-Linux-aarch64.AppImage",
}
if len(sys.argv) < 4:
    sys.exit(__doc__)
version, folder, notes = sys.argv[1:4]
files = {}
for system, name in FILES.items():
    path = os.path.join(folder, name)
    if not os.path.exists(path):
        print("пропускаю (нет файла):", name)
        continue
    with open(path, "rb") as f:
        data = f.read()
    files[system] = {"url": BASE.format(version) + name, "size": len(data), "sha256": hashlib.sha256(data).hexdigest()}
if not files:
    sys.exit("в папке нет ни одного файла релиза")
with open(os.path.join(folder, "updates.json"), "w") as f:
    json.dump({"v": 1, "version": version, "notes": notes.strip(), "files": files}, f, indent=1, ensure_ascii=False)
print("updates.json:", ", ".join(files))
