#!/usr/bin/env bash
# ==============================================================================
# Setup batas pengisian baterai sekali jalan:
#   - pasang helper /usr/local/bin/battery-charge-limit
#   - izin sudoers NOPASSWD agar shortcut i3 (Mod+Shift+b) tidak minta password
#   - service systemd untuk menerapkan mode terakhir saat boot
#   - aktifkan batas (default 60%)
#
# Pemakaian: ./setup-battery-limit.sh [LIMIT]     contoh: ./setup-battery-limit.sh 60
# ==============================================================================
set -euo pipefail

DIR="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
LIMIT="${1:-60}"
[[ "$LIMIT" =~ ^[0-9]+$ ]] && (( LIMIT >= 40 && LIMIT <= 100 )) || { echo "LIMIT harus 40-100" >&2; exit 1; }

sudo -v

echo "==> Helper /usr/local/bin/battery-charge-limit"
sudo install -m 755 -o root -g root "$DIR/system/battery-charge-limit" /usr/local/bin/battery-charge-limit

echo "==> Konfigurasi /etc/battery-charge-limit.conf (LIMIT=$LIMIT)"
printf '# Dikelola oleh battery-charge-limit\nLIMIT=%s\nMODE=on\n' "$LIMIT" | sudo tee /etc/battery-charge-limit.conf >/dev/null

echo "==> Sudoers (/etc/sudoers.d/40-battery-charge-limit)"
TMP="$(mktemp)"
echo '%wheel ALL=(ALL) NOPASSWD: /usr/local/bin/battery-charge-limit' > "$TMP"
sudo visudo -c -f "$TMP" >/dev/null
sudo install -m 440 -o root -g root "$TMP" /etc/sudoers.d/40-battery-charge-limit
rm -f "$TMP"

echo "==> Service systemd (terapkan mode terakhir saat boot)"
sudo install -m 644 -o root -g root "$DIR/system/battery-charge-limit.service" /etc/systemd/system/battery-charge-limit.service
sudo systemctl daemon-reload
sudo systemctl enable battery-charge-limit.service

echo "==> Shortcut i3"
install -m 755 "$DIR/.config/i3/toggle-charge-limit.sh" "$HOME/.config/i3/toggle-charge-limit.sh"

echo "==> Status"
if out=$(sudo /usr/local/bin/battery-charge-limit on 2>&1); then
    echo "   $out   (format: mode limit backend [reboot])"
    [[ "$out" == *" hp"* ]] && echo "   Catatan: laptop HP memakai Battery Health Manager BIOS, batas ~80% (tidak bisa diatur ke angka lain)."
    [[ "$out" == *reboot* ]] && echo "   Perubahan BIOS HP aktif setelah reboot."
else
    echo "   $out"
    echo "   Hardware ini tidak mendukung batas charge dari Linux. Shortcut tetap terpasang tapi tidak berefek."
fi
echo "Selesai. Toggle dengan Mod+Shift+b (reload i3 dulu: Mod+Shift+c)."
