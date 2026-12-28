#!/usr/bin/env python3
"""Renames the product inside the texts: AirBridge -> Nexo, AirWeb -> Nexo Web.

    python3 tools/rename_brand.py            # show what would change
    python3 tools/rename_brand.py --apply    # do it

Where it looks:
  * i18n/*.json                      every language: keys and translations
  * android/…/res/values*/strings*.xml   the app name and the Android texts
  * source files (*.swift, *.kt, *.cs, *.rs, *.slint, airweb.html) - ONLY inside double-quoted string literals,
    and never where the name is glued to a letter (AirBridgeApp, AirWebHTTP…), so code is left alone
  * README*.md and the docs (*.md, *.txt)  the whole text, except LICENSE.md - the licence and its copyright
    notices must stay exactly as they are

After it, run tools/i18n/relay.py to rebuild Words.json and the .strings files.
"""
import io
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
APPLY = "--apply" in sys.argv

# Order matters: "AirWeb" first, so "AirBridge" never eats part of it.
# Only a stand-alone word: not "AirBridgeApp", not "myAirBridge", not "AirWebHTTP" (an identifier glued to the name,
# which also happens inside Swift string interpolation `\(AirWebHTTP.render(...))`).
RULES = [
    (re.compile(r"(?<![A-Za-z0-9_])AirWeb(?![A-Za-z0-9_])"), "Nexo Web"),
    (re.compile(r"(?<![A-Za-z0-9_])AirBridge(?![A-Za-z0-9_])"), "Nexo"),
]

# A double-quoted literal, with escapes; Swift/Kotlin/C#/Rust/Slint all agree on this much.
LITERAL = re.compile(r'"(?:\\.|[^"\\])*"')
SOURCE_EXT = (".swift", ".kt", ".cs", ".rs", ".slint")
SKIP_DIRS = {".git", "build", "node_modules", ".idea", "__pycache__", "out"}
# Files the licence requires to stay as they are.
KEEP = {"LICENSE.md", "LICENSE"}


def rename(text):
    for rx, new in RULES:
        text = rx.sub(new, text)
    return text


def rename_in_literals(text):
    return LITERAL.sub(lambda m: rename(m.group(0)), text)


def files():
    for base, dirs, names in os.walk(ROOT):
        dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
        for n in names:
            yield os.path.join(base, n)


def kind(path):
    low = path.replace("\\", "/")
    base = os.path.basename(low)
    if base in KEEP:
        return None
    if "/i18n/" in low and low.endswith(".json"):
        return "i18n"
    if "/res/values" in low and low.endswith(".xml") and "strings" in base:
        return "xml"
    if base.startswith("README") and low.endswith(".md"):
        return "readme"
    if low.endswith(".md") or low.endswith(".txt"):
        return "doc"
    if low.endswith(SOURCE_EXT) or low.endswith("airweb.html"):
        return "source"
    return None


def main():
    total = 0
    for path in files():
        k = kind(path)
        if not k:
            continue
        with io.open(path, encoding="utf-8") as f:
            before = f.read()
        if "AirBridge" not in before and "AirWeb" not in before:
            continue
        after = rename_in_literals(before) if k == "source" else rename(before)
        if after == before:
            continue
        changed = sum(1 for a, b in zip(before.split("\n"), after.split("\n")) if a != b)
        print(f"{os.path.relpath(path, ROOT)}: {changed} lines")
        total += changed
        if APPLY:
            with io.open(path, "w", encoding="utf-8", newline="") as f:
                f.write(after)
    print(f"{'applied' if APPLY else 'would change'}: {total} lines")
    if not APPLY:
        print("run again with --apply to write the files")


if __name__ == "__main__":
    main()
