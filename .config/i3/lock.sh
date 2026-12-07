#!/bin/bash

# Simpan screenshot di direktori runtime privat (bukan /tmp yang bisa dibaca user lain)
IMG="$(mktemp --tmpdir="${XDG_RUNTIME_DIR:-/tmp}" i3lock.XXXXXX.png)"
trap 'rm -f "$IMG"' EXIT

# Jangan jalankan dua instance i3lock sekaligus (mis. xss-lock + shortcut manual)
pgrep -x i3lock >/dev/null && exit 0

# 1. Ambil screenshot dan manipulasi piksel (efek pixelate ringan)
scrot -o "$IMG"
magick "$IMG" -scale 10% -scale 1000% "$IMG"

# 2. Palet Warna (Diambil dari hex i3status Anda + transparansi)
# Format i3lock-color adalah RRGGBBAA (AA adalah transparansi)
MERAH="fb4934ff"    # color_bad
KUNING="fabd2fff"   # color_degraded
HIJAU="b8bb26ff"    # color_good
KOSONG="00000000"   # Transparan

# 3. Eksekusi i3lock-color dengan indikator visual
i3lock -i "$IMG" \
  --insidever-color=$KOSONG   \
  --ringver-color=$KUNING     \
  \
  --insidewrong-color=$KOSONG \
  --ringwrong-color=$MERAH    \
  \
  --inside-color=$KOSONG      \
  --ring-color=$HIJAU         \
  --line-color=$KOSONG        \
  --separator-color=$HIJAU    \
  \
  --verif-color=$KUNING       \
  --wrong-color=$MERAH        \
  --time-color=$HIJAU         \
  --date-color=$HIJAU         \
  --layout-color=$HIJAU       \
  --keyhl-color=$KUNING       \
  --bshl-color=$MERAH         \
  \
  --clock               \
  --indicator           \
  --time-str="%H:%M:%S" \
  --date-str="%Y-%m-%d" \
  --radius=120          \
  --ring-width=5

# 4. Gambar sementara dihapus otomatis oleh trap EXIT
