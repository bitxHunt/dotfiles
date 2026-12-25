#!/usr/bin/env bash

#// source variables
cacheDir="${cacheDir:-$XDG_CACHE_HOME/hyde}"
obsidian_hex="${cacheDir}/wallbash/obsidian.hex"
obsidian_css="${cacheDir}/wallbash/obsidian.css"
obsidian_registry="$HOME/.config/obsidian/obsidian.json"

[ -f "$obsidian_hex" ] || exit 0
[ -f "$obsidian_registry" ] || exit 0

read -r accent hover onaccent inverted graphline graphunresolved graphtag graphattachment <"$obsidian_hex"

#// Obsidian's own themes (Border, Minimal, etc.) mostly key off the
#// --accent-h/-s/-l triplet, which Obsidian sets inline on <body> from the
#// stored accentColor setting. Inline styles beat an external stylesheet
#// unless we use !important, so convert our accent hex to HSL and override
#// the triplet with !important, on top of the flat hex vars for anything
#// that reads --interactive-accent/--text-accent directly.

read -r accent_h accent_s accent_l < <(python3 -c "
import colorsys, sys
hexcode = sys.argv[1].lstrip('#')
r, g, b = (int(hexcode[i:i + 2], 16) / 255 for i in (0, 2, 4))
h, l, s = colorsys.rgb_to_hls(r, g, b)
print(round(h * 360), round(s * 100), round(l * 100))
" "$accent")

cat >"$obsidian_css" <<CSS
.theme-dark, .theme-light {
    --accent-h: ${accent_h} !important;
    --accent-s: ${accent_s}% !important;
    --accent-l: ${accent_l}% !important;
    --interactive-accent: #${accent#\#};
    --interactive-accent-hover: #${hover#\#};
    --text-accent: #${accent#\#};
    --text-accent-hover: #${hover#\#};
    --text-on-accent: #${onaccent#\#};
    --text-on-accent-inverted: #${inverted#\#};

    --graph-line: #${graphline#\#};
    --graph-node: #${accent#\#};
    --graph-node-unresolved: #${graphunresolved#\#};
    --graph-node-focused: #${hover#\#};
    --graph-node-tag: #${graphtag#\#};
    --graph-node-attachment: #${graphattachment#\#};
    --graph-text: #${inverted#\#};
}
CSS

#// find every vault Obsidian knows about

readarray -t vaults < <(jq -r '.vaults[].path' "$obsidian_registry" 2>/dev/null)

#// drop the snippet in each vault and make sure it's enabled

for vault in "${vaults[@]}"; do
    [ -d "$vault/.obsidian" ] || continue

    mkdir -p "$vault/.obsidian/snippets"
    cp "$obsidian_css" "$vault/.obsidian/snippets/wallbash.css"

    appearance="$vault/.obsidian/appearance.json"
    [ -f "$appearance" ] || echo '{}' >"$appearance"

    tmp="$(mktemp)"
    jq '.enabledCssSnippets = ((.enabledCssSnippets // []) + ["wallbash"] | unique)' \
        "$appearance" >"$tmp" && mv "$tmp" "$appearance"

    echo "[wallbash] obsidian :: synced accent in $vault"
done
