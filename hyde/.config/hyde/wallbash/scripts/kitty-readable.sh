#!/usr/bin/env bash
# Make the generated kitty colours readable for ANY wallpaper, then reload kitty.
#
# Why: wallbash builds the terminal palette straight from the wallpaper. With a
# bright or very saturated image (and dark mode forced), the "darkest" colour it
# picks can be a strong red, and the greys end up dark on dark. This runs right
# after wallbash writes ~/.config/kitty/theme.conf (see ../theme/kitty.dcol) and:
#   - pulls the background down to a near-black that keeps a hint of the hue
#   - makes sure every text colour has enough contrast against it
# User file: HyDE updates do not overwrite ~/.config/hyde/wallbash/.
theme="${confDir:-$HOME/.config}/kitty/theme.conf"

python3 - "$theme" <<'PY'
import colorsys, re, sys

path = sys.argv[1]
lines = open(path, encoding="utf-8").read().splitlines()
ROW = re.compile(r"^(\w+)(\s+)#([0-9A-Fa-f]{6})\s*$")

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

def set_contrast(c, bg, want, max_sat=1.0):
    """Same hue, lightness chosen so the contrast against bg is `want` (lighter or darker)."""
    h, _, s = colorsys.rgb_to_hls(*c)
    s = min(s, max_sat)
    lo, hi = 0.0, 1.0
    for _ in range(24):
        mid = (lo + hi) / 2
        if contrast(colorsys.hls_to_rgb(h, mid, s), bg) < want:
            lo = mid
        else:
            hi = mid
    return colorsys.hls_to_rgb(h, hi, s)

cols = {m.group(1): rgb(m.group(3)) for m in map(ROW.match, lines) if m}
if "background" not in cols:
    sys.exit(0)

# Background: near-black, keeping a little of the wallpaper's hue.
h, l, s = colorsys.rgb_to_hls(*cols["background"])
bg = colorsys.hls_to_rgb(h, min(l, 0.075), min(s, 0.30))
new = {"background": bg}

new["foreground"] = lift(cols.get("foreground", (1, 1, 1)), bg, 13, max_sat=0.25)
# color0 is used as a surface (tab bars, highlights): a step above the background.
new["color0"] = colorsys.hls_to_rgb(h, 0.17, min(s, 0.30))
# color8 is the "grey". It has two jobs, so it must sit in the middle:
#   - as text: shell suggestions, comments, key hints (needs to stand out from the background)
#   - as a highlight behind white text: some apps (Claude Code's own messages) paint it
#     as a background, so it must stay dark enough for white text on top.
# Contrast 3.6 against the background leaves about 5 for white text on it.
new["color8"] = set_contrast(cols.get("color8", (0.5, 0.5, 0.5)), bg, 3.6, max_sat=0.30)
for n in list(range(1, 8)) + list(range(9, 16)):
    key = f"color{n}"
    if key in cols:
        new[key] = lift(cols[key], bg, 6.5)

new["selection_foreground"] = bg
new["selection_background"] = new["foreground"]
if "cursor" in cols:
    new["cursor"] = lift(cols["cursor"], bg, 4.5)
    new["cursor_text_color"] = bg
if "active_tab_background" in cols:
    new["active_tab_background"] = lift(cols["active_tab_background"], bg, 4.5)
    new["active_tab_foreground"] = bg
    new["inactive_tab_background"] = new["color0"]
    new["inactive_tab_foreground"] = new["color8"]

out = []
for line in lines:
    m = ROW.match(line)
    out.append(f"{m.group(1)}{m.group(2)}#{hexs(new[m.group(1)])}" if m and m.group(1) in new else line)
open(path, "w", encoding="utf-8").write("\n".join(out) + "\n")
PY

# HyDE's own step: keeps the include line in kitty.conf and reloads every kitty window.
stock="${XDG_DATA_HOME:-$HOME/.local/share}/wallbash/scripts/kitty.sh"
if [ -x "$stock" ] || [ -f "$stock" ]; then bash "$stock"; else killall -SIGUSR1 kitty 2>/dev/null; fi
