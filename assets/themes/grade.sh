#!/usr/bin/env bash
set -euo pipefail
SRC="${1:?usage: grade.sh <source-image> [width]}"
W="${2:-2560}"
HERE="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$HERE/dawn" "$HERE/moon"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

ffmpeg -y -loglevel error -i "$SRC" -vf "scale=${W}:-1" "$TMP/base.png"

grade() {
  local out="$1" d="$2" l="$3" mod="$4" fill="$5" pct="$6"
  magick "$TMP/base.png" -colorspace Gray \
    \( -size 1x256 gradient:"$d-$l" \) -clut "$TMP/duo.png"
  magick "$TMP/base.png" -modulate "$mod" -fill "$fill" -colorize "$pct" "$TMP/tint.png"
  magick "$TMP/duo.png" "$TMP/tint.png" \
    -compose blend -define compose:args=58,42 -composite "$out"
}

grade "$HERE/moon/wallpaper.png" "#232136" "#e0def4" "78,85,100" "#232136" "22%"
grade "$HERE/dawn/wallpaper.png" "#575279" "#faf4ed" "118,70,100" "#faf4ed" "25%"
echo "wrote $HERE/{moon,dawn}/wallpaper.png"
