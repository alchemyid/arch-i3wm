#!/usr/bin/env bash
# ==============================================================================
# Shortcut i3 (Mod+Shift+b): toggle batas pengisian baterai.
#   ON  : baterai dibatasi (default 60%; HP ~80%), laptop memakai daya adaptor.
#   OFF : batas dilepas, baterai diisi sampai 100% (mis. sebelum pergi keluar).
# Butuh helper root /usr/local/bin/battery-charge-limit (setup-battery-limit.sh).
# ==============================================================================

HELPER=/usr/local/bin/battery-charge-limit
TAG="x-dunst-stack-tag:charge-limit"

notify() { notify-send -a battery -u "${3:-normal}" -h "string:$TAG" "$1" "$2"; }

if [[ ! -x "$HELPER" ]]; then
    notify "󰂃  Batas Charge" "Helper belum terpasang.\nJalankan: ./setup-battery-limit.sh" critical
    exit 1
fi

ACTION="${1:-toggle}"
if ! out=$(sudo -n "$HELPER" "$ACTION" 2>&1); then
    notify "󰂃  Batas Charge" "Gagal: $out" critical
    exit 1
fi

read -r mode limit backend reboot <<<"$out"
extra=""
[[ "$reboot" == reboot ]] && extra="\n⚠ BIOS HP: perubahan aktif setelah reboot."

# Minta status bar atas refresh segera
pkill -USR1 -f 'i3status -c .*top.conf' 2>/dev/null

if [[ "$mode" == on ]]; then
    notify "󱈑  Batas Charge: ON" "Baterai dibatasi ${limit}.\nSaat penuh, laptop memakai daya adaptor.${extra}"
else
    notify "󰂅  Batas Charge: OFF" "Baterai akan diisi sampai 100%.\nAktifkan lagi dengan Mod+Shift+b saat kembali.${extra}"
fi
