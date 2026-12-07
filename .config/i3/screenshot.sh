#!/usr/bin/env bash
# ==============================================================================
# Screenshot ke file (~/Pictures/Screenshots) sekaligus ke clipboard.
#
# Pemakaian:
#   screenshot.sh area     # pilih area dengan mouse
#   screenshot.sh full     # seluruh layar
#   screenshot.sh window   # jendela yang sedang fokus
# ==============================================================================

DIR="${SCREENSHOT_DIR:-$HOME/Pictures/Screenshots}"
mkdir -p "$DIR"
FILE="$DIR/$(date +%Y-%m-%d_%H-%M-%S).png"

case "$1" in
    area)   maim -s -u "$FILE" ;;
    full)   maim -u "$FILE" ;;
    window) WIN=$(xprop -root _NET_ACTIVE_WINDOW | awk '{print $NF}')
            maim -u -i "$WIN" "$FILE" ;;
    *) echo "Pemakaian: $0 {area|full|window}" >&2; exit 1 ;;
esac || exit 0   # dibatalkan (mis. Esc saat memilih area)

xclip -selection clipboard -t image/png -i "$FILE"
notify-send -a screenshot -u low -i "$FILE" "󰄀  Screenshot tersimpan" "$(basename "$FILE")\n(juga disalin ke clipboard)"
