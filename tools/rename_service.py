#!/usr/bin/env python3
"""Renames the mDNS service type everywhere: _airbridge._tcp -> _nexo._tcp.

    python3 tools/rename_service.py            # show what would change
    python3 tools/rename_service.py --apply

Needed on iOS, Windows and Linux: the Mac and Android already look for `_nexo._tcp`, and a device only finds the
others when all of them advertise and browse the same name. Comments and docs are updated too.
"""
import io
import os
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
APPLY = "--apply" in sys.argv

OLD = "_airbridge._tcp"
NEW = "_nexo._tcp"
SKIP_DIRS = {".git", "build", "node_modules", ".idea", "__pycache__", "out", "target"}
EXT = (".swift", ".kt", ".cs", ".rs", ".plist", ".xml", ".md", ".py", ".txt", ".go", ".json", ".slint")


def main():
    total = 0
    for base, dirs, names in os.walk(ROOT):
        dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
        for n in names:
            if not n.endswith(EXT):
                continue
            path = os.path.join(base, n)
            try:
                with io.open(path, encoding="utf-8") as f:
                    text = f.read()
            except Exception:
                continue
            if OLD not in text:
                continue
            count = text.count(OLD)
            print(f"{os.path.relpath(path, ROOT)}: {count}")
            total += count
            if APPLY:
                with io.open(path, "w", encoding="utf-8", newline="") as f:
                    f.write(text.replace(OLD, NEW))
    print(f"{'applied' if APPLY else 'would change'}: {total}")
    if not APPLY:
        print("run again with --apply")


if __name__ == "__main__":
    main()
