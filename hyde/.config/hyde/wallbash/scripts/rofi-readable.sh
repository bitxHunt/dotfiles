#!/usr/bin/env bash
# Make the generated rofi colours readable for ANY wallpaper.
#
# Same problem as kitty-readable.sh: with a bright wallpaper and dark mode forced,
# wallbash gives rofi a saturated dark-red background and dark text on top.
# This runs right after wallbash writes ~/.config/rofi/theme.rasi (see ../theme/rofi.dcol):
#   - background: near-black with a hint of the hue, nearly opaque
#   - text, border, accent: lifted to a contrast floor against that background
#   - selected row: a lighter surface with text that reads on it
# User file: HyDE updates do not overwrite ~/.config/hyde/wallbash/.
theme="$HOME/.config/rofi/theme.rasi"

python3 - "$theme" <<'PY'
import colorsys, re, sys

path = sys.argv[1]
text = open(path, encoding="utf-8").read()
ROW = re.compile(r"^(\s*)([\w-]+):(\s*)#([0-9A-Fa-f]{6})([0-9A-Fa-f]{2})?;", re.M)

def rgb(h): return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
def hexs(c): return "".join(f"{round(max(0, min(1, v)) * 255):02X}" for v in c)

def luminance(c):
    lin = [v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4 for v in c]
    return 0.2126 * lin[0] + 0.7152 * lin[1] + 0.0722 * lin[2]

def contrast(a, b):
    la, lb = sorted((luminance(a), luminance(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)

def lift(c, bg, want, max_sat=1.0):
    """Lighten c (same hue) until it has `want` contrast against bg."""
    h, l, s = colorsys.rgb_to_hls(*c)
    s = min(s, max_sat)
    out = colorsys.hls_to_rgb(h, l, s)
    while contrast(out, bg) < want and l < 0.97:
        l += 0.02
        out = colorsys.hls_to_rgb(h, l, s)
    return out

cols = {m.group(2): rgb(m.group(4)) for m in ROW.finditer(text)}
if "main-bg" not in cols:
    sys.exit(0)

h, l, s = colorsys.rgb_to_hls(*cols["main-bg"])
bg = colorsys.hls_to_rgb(h, min(l, 0.075), min(s, 0.30))
new = {"main-bg": (bg, "F2")}
new["main-fg"] = (lift(cols.get("main-fg", (1, 1, 1)), bg, 11, max_sat=0.25), "FF")
new["main-br"] = (lift(cols.get("main-br", (1, 1, 1)), bg, 5), "FF")
new["main-ex"] = (lift(cols.get("main-ex", (1, 1, 1)), bg, 4.5), "FF")
# Selected row: a solid surface a few steps above the background, near-white text on it.
sel = colorsys.hls_to_rgb(h, 0.30, min(s, 0.45))
new["select-bg"] = (sel, "FF")
new["select-fg"] = (lift(cols.get("select-fg", (1, 1, 1)), sel, 7, max_sat=0.25), "FF")

def swap(m):
    if m.group(2) not in new:
        return m.group(0)
    c, a = new[m.group(2)]
    return f"{m.group(1)}{m.group(2)}:{m.group(3)}#{hexs(c)}{a};"
open(path, "w", encoding="utf-8").write(ROW.sub(swap, text))
PY

"$(dirname "$(realpath "$0")")/crimson-soft.sh" "$theme"
