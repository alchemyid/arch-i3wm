#!/usr/bin/env bash
# Setup OpenVPN sekali jalan: install paket, izin sudoers, profil, dan kredensial login.
# Pemakaian: ./setup-openvpn.sh [file-profil.conf|.ovpn]   (default: ./wad.conf)
# Kredensial ditanyakan interaktif dan TIDAK disimpan di repo.
set -euo pipefail

SRC="${1:-$(dirname "$(readlink -f "$0")")/wad.conf}"
DEST_DIR=/etc/openvpn/client

[[ -f "$SRC" ]] || { echo "Profil tidak ditemukan: $SRC" >&2; exit 1; }
NAME="$(basename "${SRC%.*}")"

echo "==> Profil: $SRC  ->  $DEST_DIR/$NAME.conf"
sudo -v

echo "==> Install openvpn"
sudo pacman -S --needed --noconfirm openvpn

echo "==> Sudoers (/etc/sudoers.d/30-openvpn)"
TMP="$(mktemp)"
echo '%wheel ALL=(ALL) NOPASSWD: /usr/bin/systemctl start openvpn-client@*, /usr/bin/systemctl stop openvpn-client@*, /usr/bin/ls /etc/openvpn/client' > "$TMP"
sudo visudo -c -f "$TMP" >/dev/null
sudo install -m 440 -o root -g root "$TMP" /etc/sudoers.d/30-openvpn
rm -f "$TMP"

echo "==> Kredensial login VPN"
read -r -p "Username VPN: " VPN_USER
read -r -s -p "Password VPN: " VPN_PASS; echo
sudo install -d -m 750 "$DEST_DIR"
printf '%s\n%s\n' "$VPN_USER" "$VPN_PASS" | sudo tee "$DEST_DIR/$NAME.auth" >/dev/null
sudo chmod 600 "$DEST_DIR/$NAME.auth"
unset VPN_USER VPN_PASS

echo "==> Pasang profil"
sudo install -m 600 "$SRC" "$DEST_DIR/$NAME.conf"
if sudo grep -qE '^\s*auth-user-pass' "$DEST_DIR/$NAME.conf"; then
    sudo sed -i -E "s|^\s*auth-user-pass.*|auth-user-pass $DEST_DIR/$NAME.auth|" "$DEST_DIR/$NAME.conf"
else
    echo "auth-user-pass $DEST_DIR/$NAME.auth" | sudo tee -a "$DEST_DIR/$NAME.conf" >/dev/null
fi

echo
echo "Selesai. Tekan Mod+o untuk connect/disconnect (profil: $NAME)."
echo "Jika gagal: journalctl -u openvpn-client@$NAME -n 30 --no-pager"
