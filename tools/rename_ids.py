#!/usr/bin/env python3
"""Puts this fork's own identifiers where the apps are built: com.maks.nexo instead of the old ones.

    python3 tools/rename_ids.py            # show what would change
    python3 tools/rename_ids.py --apply    # do it

What it touches:
  * android/app/build.gradle.kts      applicationId (the name under which Android installs the app)
  * macOS/AirBridge.xcodeproj         bundle identifiers of the app and its extensions
  * iOS/AirBridge.xcodeproj           the same

What it leaves alone: Kotlin/Swift package names (com.shazan.airbridge stays inside the sources - users never see
those, and renaming them means touching hundreds of files) and the App Group ids the extensions share data through.
"""
import io
import os
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
APPLY = "--apply" in sys.argv

# file → (что меняем, на что)
EDITS = {
    "android/app/build.gradle.kts": [('applicationId = "com.shazan.airbridge"', 'applicationId = "com.maks.nexo"')],
    "macOS/AirBridge.xcodeproj/project.pbxproj": [("com.maks.airbridge", "com.maks.nexo")],
    "iOS/AirBridge.xcodeproj/project.pbxproj": [("com.shazan.airbridge", "com.maks.nexo")],
}


def main():
    total = 0
    for rel, rules in EDITS.items():
        path = os.path.join(ROOT, rel)
        if not os.path.exists(path):
            print("нет файла, пропускаю:", rel)
            continue
        with io.open(path, encoding="utf-8") as f:
            before = f.read()
        after = before
        for old, new in rules:
            after = after.replace(old, new)
        if after == before:
            print(f"{rel}: уже так")
            continue
        n = sum(before.count(old) for old, _ in rules)
        print(f"{rel}: {n} замен")
        total += n
        if APPLY:
            with io.open(path, "w", encoding="utf-8", newline="") as f:
                f.write(after)
    print(f"{'applied' if APPLY else 'would change'}: {total}")
    if not APPLY:
        print("run again with --apply to write the files")


if __name__ == "__main__":
    main()
