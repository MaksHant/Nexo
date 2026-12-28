#!/usr/bin/env python3
"""Puts the neon look on the Mac panel and settings: a few exact replacements, nothing else is touched.

    python3 tools/neon_panel.py            # show what would change
    python3 tools/neon_panel.py --apply

Panel (AirBridgeApp.swift): the page is dark, action tiles glow in the accent gradient, the "Nexo" title is a
gradient, section headers are the green of the icon, the status dot of a connected device glows.
Settings (SettingsUI.swift): tiles and the picked tab are the gradient, switches glow when on.
"""
import io
import os
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
APPLY = "--apply" in sys.argv

PANEL = "macOS/AirBridge/AirBridgeApp.swift"
SETTINGS = "macOS/AirBridge/SettingsUI.swift"

EDITS = [
    # --- the panel ---
    (PANEL,
     """        .frame(maxWidth: .infinity)
        .padding(.vertical, 9)
        .background(RoundedRectangle(cornerRadius: 9).fill(Color.primary.opacity(hovering ? 0.10 : 0.06)))
        .contentShape(RoundedRectangle(cornerRadius: 9))
        .onHover { hovering = $0 }""",
     """        .frame(maxWidth: .infinity)
        .padding(.vertical, 9)
        .background(RoundedRectangle(cornerRadius: 9).fill(Theme.gradient.opacity(hovering ? 0.30 : 0.16)))
        .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(Theme.gradient.opacity(hovering ? 0.85 : 0.45), lineWidth: 1))
        .shadow(color: hovering ? Theme.glow : .clear, radius: 10)
        .contentShape(RoundedRectangle(cornerRadius: 9))
        .onHover { hovering = $0 }"""),

    (PANEL,
     """            Image(systemName: icon).font(.system(size: 17, weight: .regular)).frame(height: 20)""",
     """            Image(systemName: icon).font(.system(size: 17, weight: .semibold)).frame(height: 20).foregroundStyle(Theme.accent)"""),

    (PANEL,
     """        Text(title.uppercased())
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.secondary)
            .tracking(0.6)
            .accessibilityAddTraits(.isHeader)""",
     """        Text(title.uppercased())
            .font(.caption2.weight(.semibold))
            .foregroundStyle(Theme.accent)
            .tracking(0.8)
            .accessibilityAddTraits(.isHeader)"""),

    (PANEL,
     """        HStack(alignment: .firstTextBaseline) {
            Text("Nexo").font(.headline)""",
     """        HStack(alignment: .firstTextBaseline) {
            Text("Nexo")
                .font(.system(size: 17, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.gradient)
                .shadow(color: Theme.glow, radius: 8)"""),

    (PANEL,
     """        .padding(Theme.md)
        .frame(width: 320)
        .animation(reduceMotion ? nil : Theme.motion, value: model.controlStatus)""",
     """        .padding(Theme.md)
        .frame(width: 320)
        .background(Theme.page)
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Theme.gradient.opacity(0.30), lineWidth: 1))
        .animation(reduceMotion ? nil : Theme.motion, value: model.controlStatus)"""),

    # the dot beside a connected device lights up
    (PANEL,
     """                Circle()
                    .fill(d.connected ? Theme.accent : Color.secondary.opacity(0.5))
                    .frame(width: 8, height: 8)
                    .overlay(Circle().strokeBorder(.background, lineWidth: 1.5))""",
     """                Circle()
                    .fill(d.connected ? Theme.accent : Color.secondary.opacity(0.5))
                    .frame(width: 8, height: 8)
                    .overlay(Circle().strokeBorder(.background, lineWidth: 1.5))
                    .shadow(color: d.connected ? Theme.glow : .clear, radius: 5)"""),

    # --- settings ---
    (SETTINGS,
     """            .background(Capsule().fill(Color.primary.opacity(hovering ? 0.10 : 0.05)))
            .overlay(Capsule().strokeBorder(Color.primary.opacity(0.08)))""",
     """            .background(Capsule().fill(Theme.gradient.opacity(hovering ? 0.30 : 0.16)))
            .overlay(Capsule().strokeBorder(Theme.gradient.opacity(hovering ? 0.85 : 0.45), lineWidth: 1))
            .shadow(color: hovering ? Theme.glow : .clear, radius: 8)"""),

    (SETTINGS,
     """            Capsule().fill(isOn ? Color.primary.opacity(0.85) : Color.primary.opacity(0.14))""",
     """            Capsule().fill(isOn ? AnyShapeStyle(Theme.gradient) : AnyShapeStyle(Color.primary.opacity(0.14)))"""),

    (SETTINGS,
     """                        .foregroundStyle(on ? Color(nsColor: .windowBackgroundColor) : .primary)""",
     """                        .foregroundStyle(on ? Color.black.opacity(0.85) : .primary)"""),

    (SETTINGS,
     """                            if on { Capsule().fill(Color.primary.opacity(0.85)).matchedGeometryEffect(id: "tab", in: pill) }""",
     """                            if on {
                                Capsule().fill(Theme.gradient)
                                    .matchedGeometryEffect(id: "tab", in: pill)
                                    .shadow(color: Theme.glow, radius: 8)
                            }"""),
]


def main():
    total = 0
    by_file = {}
    for rel, old, new in EDITS:
        by_file.setdefault(rel, []).append((old, new))
    for rel, pairs in by_file.items():
        path = os.path.join(ROOT, rel)
        with io.open(path, encoding="utf-8") as f:
            text = f.read()
        changed = 0
        for old, new in pairs:
            if new in text:
                continue
            if old not in text:
                print(f"{rel}: не нашёл кусок:\n{old[:120]}…")
                continue
            text = text.replace(old, new, 1)
            changed += 1
        print(f"{rel}: {changed} замен")
        total += changed
        if APPLY and changed:
            with io.open(path, "w", encoding="utf-8", newline="") as f:
                f.write(text)
    print(f"{'applied' if APPLY else 'would change'}: {total}")
    if not APPLY:
        print("run again with --apply")


if __name__ == "__main__":
    main()
