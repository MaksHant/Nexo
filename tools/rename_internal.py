#!/usr/bin/env python3
"""Renames everything internal from AirBridge to Nexo, on every platform, and commits it.

    python3 tools/rename_internal.py --check     # only show what would change, touch nothing
    python3 tools/rename_internal.py             # show, ask, then do it and commit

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

Refuses to run on a dirty working tree, so `git checkout -- .` is always a way back.
"""
import os
import subprocess
import sys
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


def tracked():
    """Only what git keeps: build output, .class files and other junk are never touched."""
    out = subprocess.run(["git", "-C", str(ROOT), "ls-files", "-z"], capture_output=True, check=True).stdout
    return [ROOT / rel.decode("utf-8") for rel in out.split(b"\x00") if rel]


def text_files():
    for p in tracked():
        if p.exists() and not skipped(p.relative_to(ROOT)):
            yield p


def read_text(p: Path):
    """None for a picture, an archive, or anything that is not plain UTF-8 text."""
    try:
        raw = p.read_bytes()
    except OSError:
        return None
    if b"\x00" in raw[:8192]:
        return None
    try:
        return raw.decode("utf-8")
    except UnicodeDecodeError:
        return None


def plan_texts():
    """Files whose text would change, with the new text."""
    todo = []
    for p in text_files():
        text = read_text(p)
        if text is None:
            continue
        new = rewrite(text)
        if new != text:
            todo.append((p, new))
    return todo


def plan_names():
    paths = []
    for dirpath, dirnames, filenames in os.walk(ROOT):
        dirnames[:] = [d for d in dirnames if d != ".git"]
        for name in dirnames + filenames:
            paths.append(Path(dirpath) / name)
    todo = []
    for p in paths:
        rel = p.relative_to(ROOT).as_posix()
        new = new_rel(rel)
        if new != rel:
            todo.append((p, ROOT / new))
    return todo


def show(plan_t, plan_n):
    print(f"  текст:  {len(plan_t)} файл(ов)")
    for p, _ in plan_t[:20]:
        print("    ", p.relative_to(ROOT))
    if len(plan_t) > 20:
        print(f"     … и ещё {len(plan_t) - 20}")
    print(f"  имена:  {len(plan_n)} путь(ей)")
    for old, new in sorted(plan_n, key=lambda x: str(x[0]))[:25]:
        print("    ", old.relative_to(ROOT), "→", new.relative_to(ROOT))
    if len(plan_n) > 25:
        print(f"     … и ещё {len(plan_n) - 25}")


def git(*args, quiet=False):
    r = subprocess.run(["git", "-C", str(ROOT), *args], capture_output=True, text=True)
    if r.returncode != 0 and not quiet:
        print("  git:", (r.stderr or r.stdout).strip())
    return r


def left_overs():
    """Where AirBridge still is after the run: it should only be the protected spots."""
    found = []
    for dirpath, dirnames, filenames in os.walk(ROOT):
        dirnames[:] = [d for d in dirnames if d != ".git"]
        for name in filenames:
            p = Path(dirpath) / name
            if skipped(p.relative_to(ROOT)):
                continue
            text = read_text(p)
            if text is None:
                continue
            bare = text
            for token in PROTECT:
                bare = bare.replace(token, "")
            hits = bare.count("AirBridge") + bare.count("airbridge") + bare.count("AIRBRIDGE")
            if hits:
                found.append((p.relative_to(ROOT), hits))
    return found


def main() -> None:
    check = "--check" in sys.argv
    yes = "--yes" in sys.argv

    dirty = git("status", "--porcelain").stdout.strip()
    if dirty and not check:
        print("В репе есть незакоммиченные правки — сначала убери их (git add -A && git commit или git checkout -- .).")
        print(dirty[:500])
        sys.exit(1)

    print("== что будет сделано")
    plan_t = plan_texts()
    plan_n = plan_names()
    show(plan_t, plan_n)

    if check:
        print("\nЭто только показ (--check): ничего не изменено.")
        return

    if not yes:
        answer = input("\nПродолжать? [y/N] ").strip().lower()
        if answer not in ("y", "yes", "д", "да"):
            print("Отменено, ничего не тронуто.")
            return

    print("\n== правлю текст…")
    for p, new in plan_t:
        p.write_text(new, encoding="utf-8")

    print("== переназываю файлы и папки…")
    for p in sorted((p for p, _ in plan_n), key=lambda x: len(x.parts), reverse=True):
        rel = p.relative_to(ROOT).as_posix()
        if not p.exists():
            continue
        target = ROOT / new_rel(rel)
        if target.exists():
            print("  уже есть, пропускаю:", target.relative_to(ROOT))
            continue
        target.parent.mkdir(parents=True, exist_ok=True)
        p.rename(target)

    print("== коммит…")
    git("add", "-A")
    done = git("commit", "-q", "-m",
               "repo: AirBridge → Nexo во всех именах — файлы, папки, проект Xcode, пакеты Android, "
               "C#-неймспейсы, крейты Rust, workflow")
    print("  коммит сделан" if done.returncode == 0 else "  коммитить нечего")

    rest = left_overs()
    print("\n== где AirBridge ещё остался (так и задумано: LICENSE и ссылки на репу автора)")
    for rel, n in rest[:30]:
        print(f"   {rel} — {n}")
    if len(rest) > 30:
        print(f"   … и ещё {len(rest) - 30} файл(ов)")
    if not rest:
        print("   нигде")

    print("\nГотово. Дальше:")
    print("  bash tools/mac/rebuild.sh        # собрать Мак (пути в скрипте уже новые)")
    print("  git push                         # когда сборка завелась")


if __name__ == "__main__":
    main()
