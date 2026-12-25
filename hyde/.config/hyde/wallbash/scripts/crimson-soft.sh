#!/usr/bin/env bash
# Mute the wallpaper colours in generated files, for the themes listed below only.
# Crimson Blade's wallpapers give a strong purple in the rofi menus and in Qt windows (Dolphin).
# Usage: crimson-soft.sh <generated file>   (called from ../theme/rofi.dcol and ../theme/kvantum/*.dcol)
# User file: HyDE updates do not overwrite ~/.config/hyde/wallbash/.
theme_name="${HYDE_THEME:-$(sed -n 's/^HYDE_THEME="\(.*\)"/\1/p' "$HOME/.local/state/hyde/staterc")}"
case "$theme_name" in
"Crimson Blade") ;;
*) exit 0 ;;
esac

python3 - "$1" <<'PY'
import colorsys, re, sys

path = sys.argv[1]
text = open(path, encoding="utf-8").read()

def soften(m):
    r, g, b = (int(m.group(1)[i:i + 2], 16) / 255 for i in (0, 2, 4))
    h, l, s = colorsys.rgb_to_hls(r, g, b)
    if l < 0.60:                    # backgrounds, buttons, selected rows
        s = min(s, 0.14)
        l = l if l < 0.12 else 0.12 + (l - 0.12) * 0.55
    else:                           # highlights and text
        s = min(s, 0.40)
    return "#" + "".join(f"{round(v * 255):02X}" for v in colorsys.hls_to_rgb(h, l, s)) + (m.group(2) or "")

text = re.sub(r"#([0-9A-Fa-f]{6})([0-9A-Fa-f]{2})?\b", soften, text)
open(path, "w", encoding="utf-8").write(text)
PY
