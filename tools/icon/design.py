# The Nexo icon, in numbers. Change these and run tools/icon/make_icons.py again.
#
# Variant "knot": a dark rounded square, two dots - two devices, green on the left, blue on the right - joined by
# one line that fades from one colour into the other. All coordinates are 0..1 of the icon's side.

BG_TOP = (0x1B, 0x1F, 0x2A)        # background gradient, top
BG_BOTTOM = (0x09, 0x0A, 0x0E)     # background gradient, bottom
ACCENT_A = (0x3E, 0xE7, 0xC8)      # green: the bottom-left device
ACCENT_B = (0x2E, 0x9B, 0xFF)      # blue: the top-right device

CORNER = 0.225                     # radius of the rounded square
DOT_R = 0.115                      # radius of each dot
LINE_HW = 0.034                    # half thickness of the line between them
C1 = (0.335, 0.675)                # bottom-left dot
C2 = (0.665, 0.325)                # top-right dot
