#!/usr/bin/env bash
# Toggle OpenVPN (systemd openvpn-client@<profil>) dengan notifikasi desktop.
# Profil: /etc/openvpn/client/<nama>.conf  (salin file .ovpn dan ubah ekstensi jadi .conf)
# Jika ada lebih dari satu profil, pilih lewat dmenu/rofi.

ACTION="$1"
PROFILE_DIR="/etc/openvpn/client"

notify() {
    command -v notify-send >/dev/null && notify-send -u "${3:-normal}" -i "$2" "OpenVPN" "$1" 2>/dev/null || true
}

refresh_bar() { killall -SIGUSR1 i3status 2>/dev/null || true; }

active_units() {
    systemctl list-units --state=active,activating --no-legend 'openvpn-client@*.service' 2>/dev/null | awk '{print $1}'
}

is_running() { [[ -n "$(active_units)" ]]; }

list_profiles() {
    # sudo diperlukan karena direktori profil biasanya root-only (mode 750)
    sudo -n ls "$PROFILE_DIR" 2>/dev/null | sed -n 's/\.conf$//p' | sort
}

do_down() {
    local units
    units=$(active_units)
    [[ -z "$units" ]] && { notify "VPN sudah mati" network-vpn-disconnected; return 0; }
    for u in $units; do sudo -n systemctl stop "$u" 2>/dev/null; done
    sleep 1; refresh_bar
    notify "VPN Disconnected" network-vpn-disconnected
}

do_up() {
    is_running && { notify "VPN sudah aktif" network-vpn; return 0; }

    mapfile -t profiles < <(list_profiles)
    if [[ ${#profiles[@]} -eq 0 ]]; then
        notify "Tidak ada profil di $PROFILE_DIR/*.conf" dialog-error critical
        return 1
    fi

    local profile
    if [[ ${#profiles[@]} -eq 1 ]]; then
        profile="${profiles[0]}"
    elif command -v rofi >/dev/null; then
        profile=$(printf '%s\n' "${profiles[@]}" | rofi -dmenu -p "OpenVPN")
    else
        profile=$(printf '%s\n' "${profiles[@]}" | dmenu -p "OpenVPN")
    fi
    [[ -z "$profile" ]] && return 0

    notify "Menghubungkan ke $profile..." network-vpn
    if ! sudo -n systemctl start "openvpn-client@$profile" 2>/dev/null; then
        notify "Gagal memulai openvpn-client@$profile" dialog-error critical
        return 1
    fi

    # Tunggu interface tun* naik (maks ~15 detik)
    for _ in $(seq 15); do
        ip -o link show 2>/dev/null | grep -qE ': tun[0-9]+' && break
        systemctl is-failed --quiet "openvpn-client@$profile" && {
            notify "Koneksi $profile gagal (cek: journalctl -u openvpn-client@$profile)" dialog-error critical
            return 1
        }
        sleep 1
    done
    if ! ip -o link show 2>/dev/null | grep -qE ': tun[0-9]+'; then
        sudo -n systemctl stop "openvpn-client@$profile" 2>/dev/null
        notify "Timeout: $profile tidak terhubung dalam 15 detik (cek: journalctl -u openvpn-client@$profile)" dialog-error critical
        return 1
    fi
    refresh_bar
    notify "Terhubung ke $profile" network-vpn
}

case "$ACTION" in
    down) do_down ;;
    up)   do_up ;;
    *)    if is_running; then do_down; else do_up; fi ;;
esac
