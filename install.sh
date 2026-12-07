#!/usr/bin/env bash
# ==============================================================================
# Arch Linux + i3wm Setup & Dependency Installer
# Automated provisioning script for fresh Arch Linux installation
# ==============================================================================

set -eo pipefail

# --- Warna Output ---
C_RESET="\e[0m"
C_BOLD="\e[1m"
C_GREEN="\e[32m"
C_BLUE="\e[34m"
C_YELLOW="\e[33m"
C_RED="\e[31m"
C_CYAN="\e[36m"

log_info()    { echo -e "${C_BLUE}${C_BOLD}[INFO]${C_RESET} $*"; }
log_success() { echo -e "${C_GREEN}${C_BOLD}[OK]${C_RESET} $*"; }
log_warn()    { echo -e "${C_YELLOW}${C_BOLD}[WARN]${C_RESET} $*"; }
log_error()   { echo -e "${C_RED}${C_BOLD}[ERROR]${C_RESET} $*"; }
log_step()    { echo -e "\n${C_CYAN}${C_BOLD}==>${C_RESET} ${C_BOLD}$*${C_RESET}"; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ------------------------------------------------------------------------------
# 1. Pre-flight Checks
# ------------------------------------------------------------------------------
log_step "Memeriksa lingkungan eksekusi..."

if [[ "$EUID" -eq 0 ]]; then
    log_error "Script TIDAK boleh dijalankan sebagai root / sudo langsung!"
    log_error "Jalankan sebagai user biasa: ./install.sh (sudo prompt akan diminta otomatis)."
    exit 1
fi

# Pastikan sudo tersedia
if ! command -v sudo >/dev/null 2>&1; then
    log_error "Perintah 'sudo' tidak ditemukan. Pasang sudo dan berikan izin wheel terlebih dahulu."
    exit 1
fi

# Refresh sudo timestamp
sudo -v
while true; do sudo -n true; sleep 60; kill -0 "$$" || exit; done 2>/dev/null &

# ------------------------------------------------------------------------------
# 2. Daftar Dependensi Paket Arch Linux (Official Repo)
# ------------------------------------------------------------------------------
log_step "Menyiapkan daftar paket dependensi..."

PKGS_BASE=(
    base-devel
    git
    curl
    wget
    python
    psmisc
    pciutils
)

PKGS_XORG=(
    xorg-server
    xorg-xinit
    xorg-xrdb
    xorg-xset
    xf86-input-libinput
    xorg-xinput
    xorg-xprop
    mesa
)

PKGS_I3WM=(
    i3-wm
    i3status
    conky
    rofi
    dmenu
)

PKGS_FONTS=(
    ttf-jetbrains-mono-nerd
    ttf-dejavu
    noto-fonts
    noto-fonts-cjk
    noto-fonts-emoji
    ttf-liberation
)

PKGS_TERMINAL_SHELL=(
    xterm
    zsh
    zsh-autosuggestions
    zsh-syntax-highlighting
    neovim
    openssh
)

PKGS_HARDWARE_AUDIO_NET=(
    networkmanager
    network-manager-applet
    pipewire
    pipewire-pulse
    pipewire-alsa
    wireplumber
    rtkit
    playerctl
    bluez
    bluez-utils
    brightnessctl
    tailscale
    openfortivpn
    openvpn
)

PKGS_UTILITIES=(
    feh
    dex
    xss-lock
    scrot
    imagemagick
    maim
    xclip
    libnotify
    polkit-gnome
    dunst
    picom
    redshift
    fastfetch
)

PKGS_DEV_LANGUAGES=(
    nodejs
    npm
    go
    rust
)

PKGS_BROWSERS=(
    firefox
)

# ------------------------------------------------------------------------------
# 2b. Deteksi Hardware (CPU, GPU, Laptop, RAM)
#     Supaya satu repo cocok untuk laptop baru maupun lama (mis. ThinkPad X220).
#     Opsi override via environment:
#       USE_TLP=auto|yes|no   (default auto: hanya di laptop & jika power-profiles-daemon tidak terpasang)
#       USE_ZRAM=auto|yes|no  (default auto: hanya jika belum ada konfigurasi zram)
#       CHARGE_LIMIT=60       (batas pengisian baterai default, 40-100)
# ------------------------------------------------------------------------------
log_step "Mendeteksi hardware..."

USE_TLP="${USE_TLP:-auto}"
USE_ZRAM="${USE_ZRAM:-auto}"
PKGS_HW=()

# CPU microcode (penting untuk patch stabilitas & keamanan, terutama CPU lama)
CPU_VENDOR="$(awk -F': ' '/^vendor_id/{print $2; exit}' /proc/cpuinfo)"
case "$CPU_VENDOR" in
    GenuineIntel) PKGS_HW+=(intel-ucode); log_info "CPU: Intel -> intel-ucode" ;;
    AuthenticAMD) PKGS_HW+=(amd-ucode);   log_info "CPU: AMD -> amd-ucode" ;;
    *)            log_warn "Vendor CPU tidak dikenali ($CPU_VENDOR), microcode dilewati." ;;
esac

# GPU: driver akselerasi video (VA-API) untuk decode video hemat CPU di browser/mpv
GPU_INFO="$(lspci 2>/dev/null | grep -iE 'vga|3d|display' || true)"
if grep -qi intel <<<"$GPU_INFO"; then
    # libva-intel-driver: GPU lama (Sandy Bridge s/d Haswell, mis. X220 HD 3000)
    # intel-media-driver: GPU Broadwell ke atas. Dipasang keduanya, libva memilih otomatis.
    PKGS_HW+=(libva-intel-driver intel-media-driver)
    log_info "GPU: Intel -> mesa + libva-intel-driver + intel-media-driver"
fi
if grep -qiE '\b(amd|ati|radeon)\b' <<<"$GPU_INFO"; then
    # VA-API untuk AMD sudah termasuk di paket mesa (dulu libva-mesa-driver)
    log_info "GPU: AMD -> mesa (sudah termasuk VA-API)"
fi
if grep -qi nvidia <<<"$GPU_INFO"; then
    log_warn "GPU NVIDIA terdeteksi: driver proprietary tidak dipasang otomatis (pilih nvidia/nvidia-open/nouveau secara manual)."
fi

# Laptop? (ada baterai)
IS_LAPTOP=0
compgen -G "/sys/class/power_supply/BAT*" >/dev/null && IS_LAPTOP=1

# RAM total (MB)
RAM_MB=$(( $(awk '/^MemTotal/{print $2}' /proc/meminfo) / 1024 ))
log_info "RAM: ${RAM_MB} MB, Laptop: $([[ $IS_LAPTOP -eq 1 ]] && echo ya || echo tidak)"

# TLP (manajemen daya baterai). Bentrok dengan power-profiles-daemon -> jangan pasang keduanya.
INSTALL_TLP=0
if [[ "$USE_TLP" == "yes" ]] || [[ "$USE_TLP" == "auto" && $IS_LAPTOP -eq 1 ]]; then
    if pacman -Qi power-profiles-daemon >/dev/null 2>&1 || pacman -Qi tuned >/dev/null 2>&1; then
        log_info "power-profiles-daemon/tuned sudah terpasang -> TLP dilewati (keduanya bentrok)."
    else
        INSTALL_TLP=1
        PKGS_HW+=(tlp tlp-rdw)
    fi
fi

# zram (swap terkompresi di RAM) - sangat membantu laptop RAM kecil (4-8 GB)
INSTALL_ZRAM=0
if [[ "$USE_ZRAM" == "yes" ]] || [[ "$USE_ZRAM" == "auto" && ! -f /etc/systemd/zram-generator.conf ]]; then
    INSTALL_ZRAM=1
    PKGS_HW+=(zram-generator)
fi

# Gabungkan seluruh paket resmi
ALL_OFFICIAL_PKGS=(
    "${PKGS_BASE[@]}"
    "${PKGS_XORG[@]}"
    "${PKGS_I3WM[@]}"
    "${PKGS_FONTS[@]}"
    "${PKGS_TERMINAL_SHELL[@]}"
    "${PKGS_HARDWARE_AUDIO_NET[@]}"
    "${PKGS_UTILITIES[@]}"
    "${PKGS_DEV_LANGUAGES[@]}"
    "${PKGS_BROWSERS[@]}"
    "${PKGS_HW[@]}"
)

# ------------------------------------------------------------------------------
# 3. Update Mirror & Install Paket Resmi
# ------------------------------------------------------------------------------
log_step "Memperbarui database pacman dan menginstal paket resmi..."

sudo pacman -Syu --needed --noconfirm "${ALL_OFFICIAL_PKGS[@]}"
log_success "Semua paket resmi berhasil dipasang!"

# ------------------------------------------------------------------------------
# 4. Deteksi / Pasang AUR Helper (yay)
# ------------------------------------------------------------------------------
log_step "Memeriksa AUR Helper..."

AUR_HELPER=""
if command -v yay >/dev/null 2>&1; then
    AUR_HELPER="yay"
elif command -v paru >/dev/null 2>&1; then
    AUR_HELPER="paru"
else
    log_info "AUR helper tidak ditemukan. Mengunduh dan meng-compile yay..."
    TEMP_DIR=$(mktemp -d)
    git clone https://aur.archlinux.org/yay.git "$TEMP_DIR/yay"
    (cd "$TEMP_DIR/yay" && makepkg -si --noconfirm)
    rm -rf "$TEMP_DIR"
    AUR_HELPER="yay"
fi

log_success "AUR Helper siap digunakan: $AUR_HELPER"

# ------------------------------------------------------------------------------
# 5. Pasang Paket AUR (i3lock-color)
# ------------------------------------------------------------------------------
log_step "Memasang dependensi dari AUR..."

PKGS_AUR=(
    i3lock-color
    google-chrome
)

for pkg in "${PKGS_AUR[@]}"; do
    if pacman -Qi "$pkg" >/dev/null 2>&1; then
        log_info "Paket AUR '$pkg' sudah terpasang."
    else
        log_info "Memasang paket AUR '$pkg' via $AUR_HELPER..."
        $AUR_HELPER -S --needed --noconfirm "$pkg"
    fi
done

log_success "Paket AUR berhasil dipasang!"

# ------------------------------------------------------------------------------
# 6. Setup Helper Script (/usr/local/bin/toggle-tailscale) & Sudoers NOPASSWD
# ------------------------------------------------------------------------------
log_step "Mengonfigurasi helper toggle-tailscale dan izin sudoers..."

# Helper script dengan deteksi IP aktif dan parameter opsional
sudo bash -c 'cat << "EOF" > /usr/local/bin/toggle-tailscale
#!/usr/bin/env bash
# Helper script to toggle Tailscale VPN connection with desktop notifications

ACTION="$1"

do_down() {
    tailscale down 2>/dev/null || sudo -n tailscale down 2>/dev/null || sudo tailscale down
    command -v notify-send >/dev/null && notify-send -u normal -i network-vpn-disconnected "Tailscale" "VPN Disconnected"
}

do_up() {
    tailscale up --accept-routes 2>/dev/null || sudo -n tailscale up --accept-routes 2>/dev/null || sudo tailscale up --accept-routes
    command -v notify-send >/dev/null && notify-send -u normal -i network-vpn "Tailscale" "VPN Connected"
}

if [[ "$ACTION" == "down" ]]; then
    do_down
elif [[ "$ACTION" == "up" ]]; then
    do_up
else
    if tailscale ip -4 &>/dev/null; then
        do_down
    else
        do_up
    fi
fi
EOF'
sudo chmod +x /usr/local/bin/toggle-tailscale
log_success "Script /usr/local/bin/toggle-tailscale siap digunakan."

# Berikan izin NOPASSWD untuk tailscale agar shortcut i3 tidak meminta password
log_info "Menambahkan izin NOPASSWD tailscale ke /etc/sudoers.d/10-tailscale..."
sudo bash -c 'echo "%wheel ALL=(ALL) NOPASSWD: /usr/bin/tailscale, /usr/local/bin/toggle-tailscale" > /etc/sudoers.d/10-tailscale'
sudo chmod 440 /etc/sudoers.d/10-tailscale

# Set Tailscale operator ke user saat ini jika tailscaled aktif
if systemctl is-active --quiet tailscaled.service 2>/dev/null; then
    sudo tailscale set --operator="$USER" 2>/dev/null || true
fi

# Berikan izin NOPASSWD untuk openfortivpn agar shortcut i3 tidak meminta password jika tanpa OTP
log_info "Menambahkan izin NOPASSWD openfortivpn ke /etc/sudoers.d/20-openfortivpn..."
sudo bash -c 'echo "%wheel ALL=(ALL) NOPASSWD: /usr/bin/openfortivpn, /usr/bin/pkill, /usr/bin/systemctl start openfortivpn@*, /usr/bin/systemctl stop openfortivpn@*" > /etc/sudoers.d/20-openfortivpn'
sudo chmod 440 /etc/sudoers.d/20-openfortivpn

# Berikan izin NOPASSWD untuk OpenVPN (systemd openvpn-client@*) agar shortcut i3 tidak meminta password
log_info "Menambahkan izin NOPASSWD openvpn ke /etc/sudoers.d/30-openvpn..."
sudo bash -c 'echo "%wheel ALL=(ALL) NOPASSWD: /usr/bin/systemctl start openvpn-client@*, /usr/bin/systemctl stop openvpn-client@*, /usr/bin/ls /etc/openvpn/client" > /etc/sudoers.d/30-openvpn'
sudo chmod 440 /etc/sudoers.d/30-openvpn

# Berikan izin ke grup video & input untuk kontrol kecerahan layar
log_info "Menambahkan user $USER ke grup video dan input (brightnessctl)..."
sudo usermod -aG video,input "$USER" 2>/dev/null || true

# Pastikan Bluetooth tidak boros baterai saat boot (hanya aktif saat dipanggil)
log_info "Mengonfigurasi Bluetooth AutoEnable=false..."
sudo sed -i 's/#AutoEnable=true/AutoEnable=false/' /etc/bluetooth/main.conf 2>/dev/null || true

# ------------------------------------------------------------------------------
# 7. Setup Konfigurasi Touchpad (Tap-to-Click & Natural Scrolling)
# ------------------------------------------------------------------------------
log_step "Mengonfigurasi Touchpad (Tap-to-Click & Natural Scrolling)..."

sudo mkdir -p /etc/X11/xorg.conf.d
sudo bash -c 'cat << "EOF" > /etc/X11/xorg.conf.d/30-touchpad.conf
Section "InputClass"
    Identifier "touchpad"
    Driver "libinput"
    MatchIsTouchpad "on"
    Option "Tapping" "on"
    Option "TappingDrag" "on"
    Option "NaturalScrolling" "true"
    Option "ScrollMethod" "twofinger"
    Option "DisableWhileTyping" "on"
EndSection
EOF'
log_success "Konfigurasi /etc/X11/xorg.conf.d/30-touchpad.conf berhasil diterapkan."

# ------------------------------------------------------------------------------
# 7b. Manajemen Daya & Memori (TLP, zram)
# ------------------------------------------------------------------------------
if [[ $INSTALL_TLP -eq 1 ]]; then
    log_step "Mengonfigurasi TLP (manajemen daya baterai)..."
    sudo mkdir -p /etc/tlp.d
    sudo bash -c 'cat << "EOF" > /etc/tlp.d/10-arch-i3wm.conf
# Dibuat oleh arch-i3wm/install.sh
# Bluetooth tetap dikelola manual lewat Mod+b (toggle-bluetooth.sh)
RESTORE_DEVICE_STATE_ON_STARTUP=0

# Batas pengisian baterai dikelola oleh battery-charge-limit (toggle Mod+Shift+b,
# konfigurasi /etc/battery-charge-limit.conf). Jangan set START/STOP_CHARGE_THRESH
# di sini agar tidak saling menimpa.
EOF'
    sudo systemctl enable --now tlp.service || log_warn "Gagal mengaktifkan tlp.service"
    # Sesuai anjuran TLP: cegah konflik dengan systemd-rfkill
    sudo systemctl mask systemd-rfkill.service systemd-rfkill.socket 2>/dev/null || true
    sudo systemctl enable NetworkManager-dispatcher.service 2>/dev/null || true
    log_success "TLP aktif. Cek status: sudo tlp-stat -s"
fi

if [[ $INSTALL_ZRAM -eq 1 ]]; then
    log_step "Mengonfigurasi zram swap..."
    if [[ -f /etc/systemd/zram-generator.conf ]]; then
        log_info "Konfigurasi zram sudah ada, tidak ditimpa."
    else
        # Ukuran: setengah RAM, maksimal 8 GB. zstd = rasio kompresi baik & cepat.
        sudo bash -c 'cat << "EOF" > /etc/systemd/zram-generator.conf
[zram0]
zram-size = min(ram / 2, 8192)
compression-algorithm = zstd
EOF'
        sudo systemctl daemon-reload
        sudo systemctl start systemd-zram-setup@zram0.service || log_warn "zram akan aktif setelah reboot"
        log_success "zram swap dikonfigurasi."
    fi
fi

# ------------------------------------------------------------------------------
# 8. Aktifkan Layanan Systemd (Services)
# ------------------------------------------------------------------------------
log_step "Mengaktifkan layanan systemd..."

SERVICES=(
    NetworkManager.service
    bluetooth.service
    tailscaled.service
)

for srv in "${SERVICES[@]}"; do
    log_info "Mengaktifkan $srv..."
    sudo systemctl enable "$srv"
    sudo systemctl start "$srv" || log_warn "Gagal memulai $srv (akan aktif saat reboot)"
done

log_success "Layanan systemd dikonfigurasi!"

# ------------------------------------------------------------------------------
# 8. Deploy & Sinkronisasi Konfigurasi (Dotfiles)
# ------------------------------------------------------------------------------
log_step "Menyinkronkan file konfigurasi ke \$HOME ($HOME)..."

mkdir -p "$HOME/.config/i3"
mkdir -p "$HOME/.config/i3status"
mkdir -p "$HOME/.config/conky/daemon.d"
mkdir -p "$HOME/.config/picom"
mkdir -p "$HOME/.config/dunst"
mkdir -p "$HOME/.config/rofi"
mkdir -p "$HOME/Pictures/Screenshots"
mkdir -p "$HOME/Pictures"

# Helper fungsi backup & copy/link
deploy_file() {
    local src="$1"
    local dest="$2"

    if [[ -f "$dest" || -L "$dest" ]]; then
        if cmp -s "$src" "$dest"; then
            log_info "Sudah sesuai: $dest"
            return
        fi
        local backup="${dest}.bak.$(date +%s)"
        log_warn "File $dest sudah ada, membuat backup: $backup"
        cp -a "$dest" "$backup"
    fi

    cp -a "$src" "$dest"
    log_success "Disalin: $src -> $dest"
}

# Deploy root dotfiles
deploy_file "$SCRIPT_DIR/.xinitrc" "$HOME/.xinitrc"
deploy_file "$SCRIPT_DIR/.Xresources" "$HOME/.Xresources"
deploy_file "$SCRIPT_DIR/.zshrc" "$HOME/.zshrc"

# Deploy i3 configs
deploy_file "$SCRIPT_DIR/.config/i3/config" "$HOME/.config/i3/config"
deploy_file "$SCRIPT_DIR/.config/i3/lock.sh" "$HOME/.config/i3/lock.sh"
deploy_file "$SCRIPT_DIR/.config/i3/toggle-bluetooth.sh" "$HOME/.config/i3/toggle-bluetooth.sh"
deploy_file "$SCRIPT_DIR/.config/i3/toggle-redshift.sh" "$HOME/.config/i3/toggle-redshift.sh"
deploy_file "$SCRIPT_DIR/.config/i3/toggle-tailscale.sh" "$HOME/.config/i3/toggle-tailscale.sh"
deploy_file "$SCRIPT_DIR/.config/i3/toggle-openfortivpn.sh" "$HOME/.config/i3/toggle-openfortivpn.sh"
deploy_file "$SCRIPT_DIR/.config/i3/toggle-openvpn.sh" "$HOME/.config/i3/toggle-openvpn.sh"
deploy_file "$SCRIPT_DIR/.config/i3/osd.sh" "$HOME/.config/i3/osd.sh"
deploy_file "$SCRIPT_DIR/.config/i3/screenshot.sh" "$HOME/.config/i3/screenshot.sh"
deploy_file "$SCRIPT_DIR/.config/i3/toggle-charge-limit.sh" "$HOME/.config/i3/toggle-charge-limit.sh"

# Deploy i3status configs
deploy_file "$SCRIPT_DIR/.config/i3status/top.conf" "$HOME/.config/i3status/top.conf"
deploy_file "$SCRIPT_DIR/.config/i3status/top-wrapper.py" "$HOME/.config/i3status/top-wrapper.py"
deploy_file "$SCRIPT_DIR/.config/i3status/bottom.conf" "$HOME/.config/i3status/bottom.conf"
deploy_file "$SCRIPT_DIR/.config/i3status/wrapper.sh" "$HOME/.config/i3status/wrapper.sh"

# Deploy compositor & notifikasi
deploy_file "$SCRIPT_DIR/.config/picom/picom.conf" "$HOME/.config/picom/picom.conf"
deploy_file "$SCRIPT_DIR/.config/dunst/dunstrc" "$HOME/.config/dunst/dunstrc"
deploy_file "$SCRIPT_DIR/.config/rofi/config.rasi" "$HOME/.config/rofi/config.rasi"

# Deploy Conky Desktop HUD configs (Left & Right)
deploy_file "$SCRIPT_DIR/.config/conky/conky.conf" "$HOME/.config/conky/conky.conf"
deploy_file "$SCRIPT_DIR/.config/conky/conky-left.conf" "$HOME/.config/conky/conky-left.conf"
deploy_file "$SCRIPT_DIR/.config/conky/logo.png" "$HOME/.config/conky/logo.png"
deploy_file "$SCRIPT_DIR/.config/conky/daemon" "$HOME/.config/conky/daemon"
deploy_file "$SCRIPT_DIR/.config/conky/daemon.d/10-weather.sh" "$HOME/.config/conky/daemon.d/10-weather.sh"
deploy_file "$SCRIPT_DIR/.config/conky/daemon.d/20-fastfetch.sh" "$HOME/.config/conky/daemon.d/20-fastfetch.sh"

# Deteksi interface wireless lokal untuk conky.conf jika berbeda
WIFI_IF_DETECTED=$(ip -o link show | awk -F': ' '{print $2}' | grep -E '^wl' | head -n 1)
if [[ -n "$WIFI_IF_DETECTED" && "$WIFI_IF_DETECTED" != "wlp2s0" ]]; then
    sed -i "s/wlp2s0/$WIFI_IF_DETECTED/g" "$HOME/.config/conky/conky.conf" 2>/dev/null || true
fi

# Pastikan script dapat dieksekusi
chmod +x "$HOME/.config/i3/lock.sh"
chmod +x "$HOME/.config/i3/toggle-bluetooth.sh"
chmod +x "$HOME/.config/i3/toggle-redshift.sh"
chmod +x "$HOME/.config/i3/toggle-tailscale.sh"
chmod +x "$HOME/.config/i3/toggle-openfortivpn.sh"
chmod +x "$HOME/.config/i3/toggle-openvpn.sh"
chmod +x "$HOME/.config/i3/osd.sh"
chmod +x "$HOME/.config/i3/screenshot.sh"
chmod +x "$HOME/.config/i3/toggle-charge-limit.sh"

# Batas pengisian baterai (hanya laptop): helper root, sudoers, service boot
if [[ $IS_LAPTOP -eq 1 ]]; then
    log_step "Mengonfigurasi batas pengisian baterai (Mod+Shift+b)..."
    "$SCRIPT_DIR/setup-battery-limit.sh" "${CHARGE_LIMIT:-60}" || log_warn "Setup batas charge gagal / tidak didukung hardware ini."
fi
chmod +x "$HOME/.config/i3status/top-wrapper.py"
chmod +x "$HOME/.config/i3status/wrapper.sh"
chmod +x "$HOME/.config/conky/daemon"
chmod +x "$HOME/.config/conky/daemon.d/"*

# Generate cache awal daemon Conky Left
"$HOME/.config/conky/daemon" > "/tmp/.${USER}_i3_daemon" 2>&1 || true

# Deteksi dan sesuaikan sensor temperatur CPU secara otomatis di mesin target
log_info "Mendeteksi sensor temperatur CPU..."
CPU_TEMP_DETECTED=""
for t in x86_pkg_temp coretemp TCPU k10temp; do
    for type_file in /sys/class/thermal/thermal_zone*/type; do
        if [[ -f "$type_file" ]] && grep -qi "^$t" "$type_file" 2>/dev/null; then
            dir=$(dirname "$type_file")
            if [[ -f "$dir/temp" ]]; then
                CPU_TEMP_DETECTED="$dir/temp"
                break 2
            fi
        fi
    done
done
if [[ -z "$CPU_TEMP_DETECTED" ]]; then
    for h in /sys/class/hwmon/hwmon*; do
        if [[ -f "$h/name" ]] && grep -qE "(coretemp|k10temp)" "$h/name" 2>/dev/null; then
            for temp_input in "$h"/temp*_input; do
                if [[ -f "$temp_input" ]]; then
                    CPU_TEMP_DETECTED="$temp_input"
                    break 2
                fi
            done
        fi
    done
fi
if [[ -n "$CPU_TEMP_DETECTED" ]]; then
    log_success "Sensor CPU terdeteksi: $CPU_TEMP_DETECTED"
    sed -i -E "s|path[[:space:]]*=.*|path          = \"$CPU_TEMP_DETECTED\"|" "$HOME/.config/i3status/bottom.conf" 2>/dev/null || true
fi

# Load Xresources jika di sesi X
if [[ -n "$DISPLAY" ]]; then
    xrdb -merge "$HOME/.Xresources" 2>/dev/null || true
fi

# Salin wallpaper default repositori ke ~/Pictures/wallpaper.jpg
if [[ -f "$SCRIPT_DIR/wallpaper.jpg" ]]; then
    deploy_file "$SCRIPT_DIR/wallpaper.jpg" "$HOME/Pictures/wallpaper.jpg"
elif [[ ! -f "$HOME/Pictures/wallpaper.jpg" ]]; then
    log_warn "Wallpaper belum ditemukan di $HOME/Pictures/wallpaper.jpg"
    log_info "Membuat placeholder wallpaper dengan ImageMagick..."
    magick -size 1920x1080 xc:"#282828" \
        -gravity center -pointsize 48 -fill "#ebdbb2" \
        -annotate +0+0 "Arch Linux + i3wm" \
        "$HOME/Pictures/wallpaper.jpg" 2>/dev/null || true
fi

# ------------------------------------------------------------------------------
# 9. Konfigurasi Shell (Zsh)
# ------------------------------------------------------------------------------
log_step "Memeriksa shell default user..."

USER_SHELL="$(getent passwd "$USER" | cut -d: -f7)"
ZSH_PATH="$(which zsh 2>/dev/null || echo '/usr/bin/zsh')"

if [[ "$USER_SHELL" != "$ZSH_PATH" ]]; then
    log_info "Mengubah shell default ke zsh untuk user $USER..."
    sudo chsh -s "$ZSH_PATH" "$USER" || chsh -s "$ZSH_PATH" "$USER" || log_warn "Gagal mengubah shell otomatis. Jalankan manual: chsh -s $ZSH_PATH"
    log_success "Shell default berhasil diubah ke: $ZSH_PATH"
else
    log_info "Shell default user $USER sudah menggunakan zsh ($USER_SHELL)."
fi

# ------------------------------------------------------------------------------
# 10. Clone / Setup Konfigurasi Neovim (alchemyid/nvim)
# ------------------------------------------------------------------------------
log_step "Menyiapkan konfigurasi Neovim ($HOME/.config/nvim)..."

NVIM_DIR="$HOME/.config/nvim"
NVIM_REPO="https://github.com/alchemyid/nvim.git"

if [[ -d "$NVIM_DIR/.git" ]]; then
    log_info "Konfigurasi Neovim sudah ada di $NVIM_DIR. Menjalankan git pull..."
    git -C "$NVIM_DIR" pull --ff-only 2>/dev/null || log_warn "Gagal git pull otomatis di $NVIM_DIR"
elif [[ -d "$NVIM_DIR" ]]; then
    log_warn "Direktori $NVIM_DIR sudah ada tetapi bukan repositori git. Membuat backup..."
    mv "$NVIM_DIR" "${NVIM_DIR}.bak.$(date +%s)"
    log_info "Meng-clone konfigurasi Neovim dari $NVIM_REPO..."
    git clone "$NVIM_REPO" "$NVIM_DIR"
    log_success "Konfigurasi Neovim berhasil di-clone ke $NVIM_DIR."
else
    log_info "Meng-clone konfigurasi Neovim dari $NVIM_REPO..."
    git clone "$NVIM_REPO" "$NVIM_DIR"
    log_success "Konfigurasi Neovim berhasil di-clone ke $NVIM_DIR."
fi

# ------------------------------------------------------------------------------
# Selesai
# ------------------------------------------------------------------------------
echo -e "\n${C_GREEN}${C_BOLD}======================================================${C_RESET}"
echo -e "${C_GREEN}${C_BOLD}   INSTALASI & KONFIGURASI SELESAI DENGAN SUKSES!    ${C_RESET}"
echo -e "${C_GREEN}${C_BOLD}======================================================${C_RESET}"
echo -e "Catatan penting:"
echo -e " 1. Mulai X session dengan perintah: ${C_CYAN}startx${C_RESET}"
echo -e " 2. Letakkan wallpaper pilihan Anda di: ${C_CYAN}$HOME/Pictures/wallpaper.jpg${C_RESET}"
echo -e " 3. Jalankan login Tailscale: ${C_CYAN}sudo tailscale up${C_RESET}"
echo -e " 4. Reboot sistem disarankan jika baru pertama kali memasang driver, microcode & audio."
if [[ $IS_LAPTOP -eq 1 ]]; then
echo -e " 5. Batas pengisian baterai: toggle ${C_CYAN}Mod+Shift+b${C_RESET} (ubah angka: ${C_CYAN}./setup-battery-limit.sh 70${C_RESET})"
fi
echo ""
