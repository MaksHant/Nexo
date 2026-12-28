#!/usr/bin/env python3
"""Renames everything internal from AirBridge to Nexo, on every platform, and commits it.

    python3 tools/rename_internal.py

What it does, in one go:
  1. In every text file (code, project files, workflows, docs, scripts):
     AirBridge → Nexo, airbridge → nexo, AIRBRIDGE → NEXO,
     com.shazan.airbridge → com.maks.nexo.
  2. Renames every file and folder whose name has AirBridge in it:
     macOS/AirBridge.xcodeproj → macOS/Nexo.xcodeproj, macOS/AirBridge → macOS/Nexo,
     windows/AirBridge.InputTests → windows/Nexo.InputTests, AirBridgeApp.swift → NexoApp.swift,
     android/app/src/main/java/com/shazan/airbridge → …/com/maks/nexo …
  3. Stages everything and makes one commit. Nothing is pushed: build first, push after.

Left alone on purpose:
  * links to the original author's repo (ShazanZaidii/AirBridge) — those point at someone else's project;
  * LICENSE.md, NOTICE, vendor files — attribution stays as it is;
  * tools/rename_brand.py and this script itself.

Run it once. Running it again does nothing, because there is nothing left named AirBridge.
"""
import os
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

SKIP_DIRS = {".git", "DerivedData", "node_modules", ".gradle", ".idea", ".build", "target", "obj", "bin"}
SKIP_NAMES = ("LICENSE", "NOTICE", "Acknowledgements", "rename_brand.py", "rename_internal.py")
# Never touched: somebody else's repository, not ours.
PROTECT = ("ShazanZaidii/AirBridge",)


def rewrite(text: str) -> str:
    marks = {}
    for i, token in enumerate(PROTECT):
        key = f"\x00P{i}\x00"
        marks[key] = token
        text = text.replace(token, key)
    text = text.replace("com.shazan.airbridge", "com.maks.nexo")
    text = text.replace("com.shazan.AirBridge", "com.maks.nexo")
    text = text.replace("AirBridge", "Nexo")
    text = text.replace("airbridge", "nexo")
    text = text.replace("AIRBRIDGE", "NEXO")
    for key, token in marks.items():
        text = text.replace(key, token)
    return text


def new_rel(rel: str) -> str:
    rel = rel.replace("com/shazan/airbridge", "com/maks/nexo")
    rel = rel.replace("AirBridge", "Nexo")
    rel = rel.replace("airbridge", "nexo")
    rel = rel.replace("AIRBRIDGE", "NEXO")
    return rel


def skipped(rel: Path) -> bool:
    if set(rel.parts) & SKIP_DIRS:
        return True
    return any(s in rel.name for s in SKIP_NAMES)


def text_files():
    for dirpath, dirnames, filenames in os.walk(ROOT):
        dirnames[:] = [d for d in dirnames if d not in SKIP_DIRS]
        for name in filenames:
            p = Path(dirpath) / name
            rel = p.relative_to(ROOT)
            if skipped(rel):
                continue
            yield p


def pass_contents() -> int:
    changed = 0
    for p in text_files():
        try:
            raw = p.read_bytes()
        except OSError:
            continue
        if b"\x00" in raw[:8192]:          # a picture, an archive, a binary
            continue
        try:
            text = raw.decode("utf-8")
        except UnicodeDecodeError:
            continue
        new = rewrite(text)
        if new != text:
            p.write_text(new, encoding="utf-8")
            changed += 1
    return changed


def pass_names() -> int:
    paths = []
    for dirpath, dirnames, filenames in os.walk(ROOT):
        dirnames[:] = [d for d in dirnames if d != ".git"]
        for name in dirnames + filenames:
            paths.append(Path(dirpath) / name)
    # Deepest first: a folder is renamed after everything inside it.
    paths.sort(key=lambda p: len(p.parts), reverse=True)
    renamed = 0
    for p in paths:
        if not p.exists():
            continue
        rel = p.relative_to(ROOT).as_posix()
        new = new_rel(rel)
        if new == rel:
            continue
        target = ROOT / new
        if target.exists():
            print("  уже есть, пропускаю:", new)
            continue
        target.parent.mkdir(parents=True, exist_ok=True)
        p.rename(target)
        renamed += 1
    return renamed


def main() -> None:
    print("== 1/3 правлю текст во всех файлах…")
    files = pass_contents()
    print("   изменено файлов:", files)

    print("== 2/3 переназываю файлы и папки…")
    names = pass_names()
    print("   переназвано:", names)

    print("== 3/3 коммит…")
    subprocess.run(["git", "-C", str(ROOT), "add", "-A"], check=True)
    done = subprocess.run(
        ["git", "-C", str(ROOT), "commit", "-q", "-m",
         "repo: AirBridge → Nexo во всех именах — файлы, папки, проект Xcode, пакеты Android, "
         "C#-неймспейсы, крейты Rust, workflow"],
        capture_output=True, text=True)
    if done.returncode == 0:
        print("   коммит сделан")
    else:
        print("   коммитить нечего или git возразил:", (done.stderr or done.stdout).strip())

    print()
    print("Готово. Дальше:")
    print("  bash tools/mac/rebuild.sh        # собрать Мак (пути в скрипте уже новые)")
    print("  git push                         # когда сборка завелась")


if __name__ == "__main__":
    main()
