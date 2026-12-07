#!/usr/bin/env bash
# ==============================================================================
# OSD volume & kecerahan: ubah nilai lalu tampilkan notifikasi dunst dengan
# progress bar. Notifikasi lama diganti (stack tag), jadi tidak menumpuk.
#
# Pemakaian:
#   osd.sh volume up|down|mute
#   osd.sh mic mute
#   osd.sh brightness up|down
# ==============================================================================

STEP=5
exec 2>/dev/null   # wpctl kadang menulis warning (RTKit) ke stderr
TAG="x-dunst-stack-tag:osd"

notify() { # $1=judul $2=isi $3=nilai(0-100, opsional)
    local args=(-a osd -u low -t 1500 -h "string:$TAG")
    [[ -n "$3" ]] && args+=(-h "int:value:$3")
    notify-send "${args[@]}" "$1" "$2"
}

volume_state() { # cetak "<persen> <muted:0|1>" untuk sink/source default
    local out
    out=$(wpctl get-volume "$1" 2>/dev/null) || return 1
    # Contoh output: "Volume: 0.45" atau "Volume: 0.45 [MUTED]"
    awk '{ printf "%d %d\n", $2 * 100 + 0.5, ($3 == "[MUTED]") }' <<<"$out"
}

case "$1:$2" in
    volume:up)   wpctl set-mute @DEFAULT_AUDIO_SINK@ 0
                 wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ "${STEP}%+" ;;
    volume:down) wpctl set-volume @DEFAULT_AUDIO_SINK@ "${STEP}%-" ;;
    volume:mute) wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle ;;
    mic:mute)    wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle ;;
    brightness:up)   brightnessctl -q set "+${STEP}%" ;;
    brightness:down) brightnessctl -q --min-value=1 set "${STEP}%-" ;;
    *) echo "Pemakaian: $0 {volume up|down|mute | mic mute | brightness up|down}" >&2; exit 1 ;;
esac

case "$1" in
    volume)
        read -r pct muted < <(volume_state @DEFAULT_AUDIO_SINK@) || exit 0
        if (( muted )); then
            notify "󰝟  Volume" "Mute" 0
        else
            icon="󰕾"; (( pct < 34 )) && icon="󰕿"; (( pct >= 34 && pct < 67 )) && icon="󰖀"
            notify "$icon  Volume" "${pct}%" "$pct"
        fi ;;
    mic)
        read -r _ muted < <(volume_state @DEFAULT_AUDIO_SOURCE@) || exit 0
        if (( muted )); then notify "󰍭  Mikrofon" "Mute"; else notify "󰍬  Mikrofon" "Aktif"; fi ;;
    brightness)
        # brightnessctl -m: device,class,current,percent%,max
        pct=$(brightnessctl -m | cut -d, -f4 | tr -d '%')
        notify "󰃠  Kecerahan" "${pct}%" "$pct" ;;
esac
