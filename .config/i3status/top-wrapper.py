#!/usr/bin/env python3
import glob
import json
import os
import subprocess
import sys

# Jalankan i3status
config_path = os.path.expanduser("~/.config/i3status/top.conf")
proc = subprocess.Popen(
    ["i3status", "-c", config_path],
    stdout=subprocess.PIPE,
    universal_newlines=True
)

def get_interface_ip(ifname):
    """Ambil alamat IPv4 dari antarmuka jaringan."""
    try:
        out = subprocess.check_output(
            ["ip", "-4", "-o", "addr", "show", "dev", ifname],
            stderr=subprocess.DEVNULL,
            timeout=1
        ).decode().strip()
        for line in out.splitlines():
            parts = line.split()
            if len(parts) >= 4 and parts[2] == "inet":
                return parts[3].split("/")[0]
    except Exception:
        pass
    return None

def get_vpn_status():
    """
    Deteksi koneksi VPN multi-protocol:
    - Tailscale
    - OpenFortiVPN (ppp0, ppp*)
    - Wireguard / OpenVPN (wg*, tun*)
    Menghasilkan 1 blok status terpadu di i3bar.
    """
    active_vpns = []

    # 1. Pengecekan Tailscale
    try:
        # Cukup cek interface tailscale0 (tanpa spawn proses) lalu ambil IP-nya
        if os.path.exists("/sys/class/net/tailscale0"):
            ip = get_interface_ip("tailscale0")
            if ip:
                active_vpns.append(f"TS: {ip}")
    except Exception:
        pass

    # 2. Pengecekan OpenFortiVPN / PPP (Fortinet SSL-VPN)
    try:
        ppp_devs = glob.glob("/sys/class/net/ppp*")
        for dev in ppp_devs:
            ifname = os.path.basename(dev)
            ip = get_interface_ip(ifname)
            if ip:
                active_vpns.append(f"FORTI: {ip}")
    except Exception:
        pass

    # 3. Pengecekan Wireguard / OpenVPN (wg*, tun* selain tailscale)
    try:
        other_devs = glob.glob("/sys/class/net/tun*") + glob.glob("/sys/class/net/wg*")
        for dev in other_devs:
            ifname = os.path.basename(dev)
            if ifname.startswith("tailscale"):
                continue
            ip = get_interface_ip(ifname)
            if ip:
                label = "OVPN" if ifname.startswith("tun") else ifname.upper()
                active_vpns.append(f"{label}: {ip}")
    except Exception:
        pass

    if active_vpns:
        return {
            "name": "vpn",
            "full_text": "󰖂 " + " | ".join(active_vpns),
            "color": "#b8bb26"
        }
    return {
        "name": "vpn",
        "full_text": "󰖂 VPN down",
        "color": "#fb4934"
    }

HP_BHM = "/sys/class/firmware-attributes/hp-bioscfg/attributes/Battery Health Manager/current_value"

def read_file(path):
    try:
        with open(path) as f:
            return f.read().strip()
    except OSError:
        return None

def get_charge_limit_status():
    """
    Status batas pengisian baterai (toggle: Mod+Shift+b).
    Dibaca langsung dari sysfs tanpa spawn proses. None jika tidak didukung.
    """
    for bat in sorted(glob.glob("/sys/class/power_supply/BAT*")):
        end = read_file(os.path.join(bat, "charge_control_end_threshold"))
        if end and end.isdigit():
            if int(end) < 100:
                return {"name": "charge_limit", "full_text": f"󱈑 Limit {end}%", "color": "#b8bb26"}
            return {"name": "charge_limit", "full_text": "󰂅 Full 100%", "color": "#fabd2f"}

    hp = read_file(HP_BHM)
    if hp:
        if hp.startswith("Maximize"):
            return {"name": "charge_limit", "full_text": "󱈑 Limit ~80%", "color": "#b8bb26"}
        if hp.startswith("Minimize"):
            return {"name": "charge_limit", "full_text": "󰂅 Full 100%", "color": "#fabd2f"}
        return {"name": "charge_limit", "full_text": "󰂄 Auto"}
    return None

# Teruskan header i3bar
try:
    header = proc.stdout.readline()
    sys.stdout.write(header)
    prefix = proc.stdout.readline()
    sys.stdout.write(prefix)
    sys.stdout.flush()

    while True:
        line = proc.stdout.readline()
        if not line:
            break
        comma = ""
        clean = line.strip()
        if clean.startswith(","):
            comma = ","
            clean = clean[1:]
        try:
            data = json.loads(clean)
            vpn_block = get_vpn_status()
            # Sisipkan persis sebelum tztime (jam)
            idx = next((i for i, x in enumerate(data) if x.get("name") == "tztime"), len(data))
            data.insert(idx, vpn_block)
            # Indikator batas charge tepat sebelum blok baterai
            limit_block = get_charge_limit_status()
            if limit_block:
                bidx = next((i for i, x in enumerate(data) if x.get("name") == "battery"), len(data))
                data.insert(bidx, limit_block)
            sys.stdout.write(comma + json.dumps(data, ensure_ascii=False) + "\n")
            sys.stdout.flush()
        except Exception:
            sys.stdout.write(line)
            sys.stdout.flush()
except (KeyboardInterrupt, BrokenPipeError):
    pass
finally:
    proc.terminate()
