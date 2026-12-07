# Arch Linux + i3wm Dotfiles & Automation

Dokumentasi arsitektur, dependensi paket, konfigurasi perangkat keras, dan panduan otomasi instalasi ulang untuk lingkungan desktop **Arch Linux + i3wm** (dioptimalkan untuk laptop HP ProBook / Intel Graphics).

---

## 1. Analisa Konfigurasi Sistem & File

Berikut adalah pembedahan teknis seluruh komponen konfigurasi yang ada di dalam repositori ini:

### A. Display Server & X11
* **File:** [`.xinitrc`](file:///home/girirahayu/arch-i3wm/.xinitrc)
  * Menjalankan `xrdb -merge ~/.Xresources` untuk memuat basis data styling X11.
  * Menjalankan `exec i3 > /dev/null 2>&1` sebagai sesi window manager utama saat `startx` dieksekusi.
* **File:** [`.Xresources`](file:///home/girirahayu/arch-i3wm/.Xresources)
  * Font terminal: `JetBrainsMono Nerd Font` ukuran **9**.
  * Skema warna: **Gruvbox Dark** (kontras lembut dan ramah di mata).
  * Pengaturan buffer clipboard Xterm (`Ctrl+Shift+C` untuk copy dan `Ctrl+Shift+V` untuk paste).

### B. Shell & Lingkungan Terminal
* **File:** [`.zshrc`](file:///home/girirahayu/arch-i3wm/.zshrc)
  * Shell: **Zsh** dengan prompt dinamis yang mendeteksi status X11 (`$DISPLAY`) dan git branch (`vcs_info`).
  * Plugin aktif:
    * `zsh-autosuggestions` (rekomendasi perintah otomatis dari history).
    * `zsh-syntax-highlighting` (pewarnaan sintaks CLI interaktif).
  * Alias penting:
    * `vim` diarahkan ke `nvim` (`neovim`), dengan variabel lingkungan `EDITOR=vim` dan `VISUAL=vim`.
    * `nerdctl` fungsi remote execution container via `ssh`.
    * `k` (`kubectl`), `tf` (`terraform`), `ll` (`ls -lah`), `startx`.

### C. Window Manager (i3wm)
* **File:** [`.config/i3/config`](file:///home/girirahayu/arch-i3wm/.config/i3/config)
  * **Mod Key:** `Mod4` (Tombol **Super / Windows**).
  * **Font Global:** `JetBrainsMono Nerd Font 9` untuk seluruh judul jendela (*window title*) dan bar.
  * **Compositor (Anti-Tearing):** `picom` dengan konfigurasi ringan [`.config/picom/picom.conf`](file:///home/girirahayu/arch-i3wm/.config/picom/picom.conf): backend `glx` + `vsync`, tanpa blur/shadow/fading, dan `unredir-if-possible` untuk video fullscreen. Jika GPU lama tidak mendukung `glx`, i3 otomatis fallback ke backend `xrender` (aman untuk Intel HD 3000 / ThinkPad X220).
  * **Notifikasi:** `dunst` dengan tema Gruvbox [`.config/dunst/dunstrc`](file:///home/girirahayu/arch-i3wm/.config/dunst/dunstrc), muncul di kanan-atas tepat di bawah top bar.
  * **Wallpaper:** Ditangani oleh `feh --bg-scale ~/Pictures/wallpaper.jpg`.
  * **Tampilan Jendela:** Border tipis 2px tanpa title bar (hemat ruang di layar kecil 1366x768), warna Gruvbox (fokus hijau `#b8bb26`), border disembunyikan jika hanya ada satu jendela (`hide_edge_borders smart`). Layout tabbed/stacked tetap menampilkan tab.
  * **Workspace Back-and-Forth:** Menekan nomor workspace yang sedang aktif akan kembali ke workspace sebelumnya.
  * **Launcher (rofi):** [`.config/rofi/config.rasi`](file:///home/girirahayu/arch-i3wm/.config/rofi/config.rasi) bertema Gruvbox Dark dengan pencarian fuzzy & ikon aplikasi. Tema bawaan rofi di-reset (`@theme "/dev/null"`) agar tidak tercampur warna terang; semua pasangan warna memenuhi kontras WCAG AA (teks ketikan 8.5:1, daftar aplikasi 8.6:1, item terpilih kuning di atas abu hangat 5.2:1), dan huruf yang cocok dengan ketikan ditebalkan kuning. `Mod + d` cari aplikasi, `Mod + Shift + d` jalankan perintah, `Mod + Tab` pindah jendela. Jika rofi belum terpasang, otomatis fallback ke `dmenu`.
  * **Kecerahan Layar (Backlight):** `brightnessctl` via tombol fungsi laptop (`XF86MonBrightnessUp/Down`) melalui `osd.sh`, dengan batas minimum agar layar tidak mati total dan notifikasi progress bar.
  * **Audio Control:** `wpctl` (PipeWire/WirePlumber) melalui `osd.sh`: step 5%, dibatasi maksimal 100%, menaikkan volume otomatis meng-unmute, dan notifikasi progress bar dunst. `rtkit` dipasang agar PipeWire mendapat prioritas realtime (mencegah suara kresek di CPU lama).
  * **Kontrol Media:** Tombol `Play/Pause/Next/Prev/Stop` mengontrol Spotify, browser, mpv, dll via `playerctl`.
  * **Screenshot:** Menggunakan `maim` + `xclip` (+ `screenshot.sh` untuk simpan ke file):
    * `Print`: Seleksi area langsung ke clipboard.
    * `Mod + Print`: Seluruh layar langsung ke clipboard.
    * `Shift + Print`: Seleksi area, disimpan ke `~/Pictures/Screenshots/` + clipboard + notifikasi.
    * `Mod + Shift + Print`: Seluruh layar, disimpan ke file + clipboard.
    * `Mod + Shift + s`: Jendela aktif, disimpan ke file + clipboard.
  * **Startup Defaults:**
    * Radio Bluetooth otomatis dimatikan saat boot (`bluetoothctl power off`).
    * Tailscale VPN otomatis dimatikan saat boot (`toggle-tailscale.sh down`).

### D. Fitur Layar Kunci (Screen Lock & Auto-Lock)
* **File:** [`.config/i3/lock.sh`](file:///home/girirahayu/arch-i3wm/.config/i3/lock.sh)
  * **Shortcut Manual:** **`Mod + Shift + x`**.
  * **Auto-Lock (Idle & Suspend):** Dikelola oleh `xset s 300 300` dan `xss-lock`. Layar otomatis terkunci jika laptop didiamkan selama **5 menit** (300 detik) atau saat layar laptop ditutup (*sleep/suspend*).
  * **Mekanisme Kunci:** Mengambil screenshot via `scrot`, mengaburkan (*blur*) gambar dengan `convert` (ImageMagick), lalu menjalankan **`i3lock-color`** (AUR) dengan cincin indikator dan jam bertema Gruvbox.
  * **Membuka Kunci (*Unlock*):** Cukup ketikkan **password akun user Anda**, lalu tekan tombol **Enter**.

### E. Skrip Helper Otomasi (Toggle Scripts)
* **File:** [`.config/i3/toggle-bluetooth.sh`](file:///home/girirahayu/arch-i3wm/.config/i3/toggle-bluetooth.sh)
  * **Shortcut:** **`Mod + b`**.
  * Menyalakan/mematikan radio Bluetooth. Saat dinyalakan, skrip otomatis memberi jeda 2 detik (menunggu controller & audio PipeWire siap) lalu **otomatis menyambungkan ke headset/speaker paired (*WZ-BT5.0*)** lengkap dengan notifikasi desktop, tanpa perlu membuka terminal lagi.
* **File:** [`.config/i3/toggle-tailscale.sh`](file:///home/girirahayu/arch-i3wm/.config/i3/toggle-tailscale.sh)
  * **Shortcut:** **`Mod + t`**.
  * Menghubungkan atau memutuskan VPN Tailscale ke homelab secara instan tanpa dialog password sudo, serta mengirim sinyal pembaruan status ke bar atas.
* **File:** [`.config/i3/toggle-openfortivpn.sh`](file:///home/girirahayu/arch-i3wm/.config/i3/toggle-openfortivpn.sh)
  * **Shortcut:** **`Mod + Shift + t`**.
  * Menghubungkan atau memutuskan OpenFortiVPN. Mendukung koneksi background hening jika NOPASSWD diatur atau otomatis memunculkan jendela terminal interaktif jika dibutuhkan verifikasi password / FortiToken OTP.
* **File:** [`.config/i3/toggle-openvpn.sh`](file:///home/girirahayu/arch-i3wm/.config/i3/toggle-openvpn.sh)
  * **Shortcut:** **`Mod + o`**.
  * Toggle OpenVPN via service `openvpn-client@<profil>`. Letakkan profil di `/etc/openvpn/client/<nama>.conf` (salin `.ovpn`, ganti ekstensi jadi `.conf`; untuk login user/pass tambahkan `auth-user-pass /etc/openvpn/client/<nama>.auth`). Jika profil lebih dari satu, muncul menu pilihan (rofi/dmenu).
* **File:** [`.config/i3/osd.sh`](file:///home/girirahayu/arch-i3wm/.config/i3/osd.sh)
  * **Shortcut:** Tombol volume, mic mute, dan kecerahan.
  * Mengubah volume (`wpctl`) / kecerahan (`brightnessctl`) lalu menampilkan notifikasi dunst dengan progress bar. Notifikasi lama otomatis diganti (tidak menumpuk). Pemakaian: `osd.sh volume up|down|mute`, `osd.sh mic mute`, `osd.sh brightness up|down`.
* **File:** [`.config/i3/screenshot.sh`](file:///home/girirahayu/arch-i3wm/.config/i3/screenshot.sh)
  * **Shortcut:** `Shift + Print`, `Mod + Shift + Print`, `Mod + Shift + s`.
  * Screenshot mode `area|full|window`, disimpan ke `~/Pictures/Screenshots/YYYY-MM-DD_HH-MM-SS.png` (bisa diubah via env `SCREENSHOT_DIR`), disalin ke clipboard, dan menampilkan notifikasi. Batal dengan `Esc` saat memilih area.
* **File:** [`.config/i3/toggle-charge-limit.sh`](file:///home/girirahayu/arch-i3wm/.config/i3/toggle-charge-limit.sh)
  * **Shortcut:** **`Mod + Shift + b`**.
  * Toggle batas pengisian baterai (ON: dibatasi & laptop memakai daya adaptor, OFF: isi penuh 100%). Detail di bagian **I. Batas Pengisian Baterai**.
* **File:** [`.config/i3/toggle-redshift.sh`](file:///home/girirahayu/arch-i3wm/.config/i3/toggle-redshift.sh)
  * **Shortcut:** **`Mod + n`**.
  * Mengaktifkan filter cahaya biru / mode malam **5500K** via `redshift` untuk meredakan mata lelah dan pusing. Tekan kembali untuk mengembalikan ke temperatur normal (6500K).

### F. Status Bar Ganda (Dual i3bar)
* **Top Bar (Bar Atas):**
  * Konfigurasi: [`.config/i3status/top.conf`](file:///home/girirahayu/arch-i3wm/.config/i3status/top.conf)
  * Wrapper Script: [`.config/i3status/top-wrapper.py`](file:///home/girirahayu/arch-i3wm/.config/i3status/top-wrapper.py)
  * Menampilkan: Penggunaan RAM, Disk Root (`/`), Disk Data (`/home`), **Unified Multi-VPN Dinamis** (1 blok cerdas mendeteksi Tailscale, OpenFortiVPN `ppp*`, Wireguard/OpenVPN (`OVPN: 10.x`), misal `󰖂 TS: 100.x | FORTI: 10.x` warna hijau atau `󰖂 VPN down` warna merah), Jam/Kalender, **status batas charge** (`󱈑 Limit 60%` hijau, `󰂅 Full 100%` kuning, atau `󰂄 Auto` untuk mode adaptif HP), dan Persentase Baterai.
  * Persentase baterai dihitung dari kapasitas penuh **saat ini** (`last_full_capacity = true`), bukan kapasitas pabrik, sehingga baterai yang sudah aus tetap tampil 100% saat penuh.
* **Bottom Bar (Bar Bawah):**
  * Konfigurasi: [`.config/i3status/bottom.conf`](file:///home/girirahayu/arch-i3wm/.config/i3status/bottom.conf)
  * Wrapper Script: [`.config/i3status/wrapper.sh`](file:///home/girirahayu/arch-i3wm/.config/i3status/wrapper.sh)
  * Menampilkan: **Status Bluetooth Dinamis** (` ON` warna hijau atau ` OFF` warna merah), Koneksi WiFi, Ethernet LAN, Beban CPU (%), dan Temperatur CPU (°C).

### G. Desktop System Monitor (Dual Conky HUDs)
* **Conky Right HUD (Monitor Sistem):**
  * Konfigurasi: [`.config/conky/conky.conf`](file:///home/girirahayu/arch-i3wm/.config/conky/conky.conf) & [`.config/conky/logo.png`](file:///home/girirahayu/arch-i3wm/.config/conky/logo.png)
  * Menampilkan widget transparan berstruktur diagram pohon (*tree HUD*) di sisi kanan desktop: Logo, Uptime, Beban & frekuensi CPU core, 5 proses teratas CPU, Suhu CPU, Disk read/write I/O, Penggunaan RAM & 5 proses RAM teratas, Partisi disk (`/`, `/home`, `/tmp`, `swap`), Koneksi port TCP aktif, serta Kecepatan & grafik unduh/unggah Wi-Fi (`wlp2s0`).
* **Conky Left HUD (Author, Cuaca, & Spesifikasi Sistem):**
  * Konfigurasi: [`.config/conky/conky-left.conf`](file:///home/girirahayu/arch-i3wm/.config/conky/conky-left.conf), [`.config/conky/daemon`](file:///home/girirahayu/arch-i3wm/.config/conky/daemon), & modul [`.config/conky/daemon.d/`](file:///home/girirahayu/arch-i3wm/.config/conky/daemon.d/)
  * Menampilkan ASCII banner kustom `girirahayu`, tag `[ @author girirahayu ]`, ramalan cuaca live (`10-weather.sh`), dan ringkasan spesifikasi sistem modern via `fastfetch` tanpa blok palet warna (`20-fastfetch.sh`).
* Saat ini hanya Conky kiri yang dimuat otomatis (`conky-left.conf`). Conky kanan (`conky.conf`) dinonaktifkan di i3 config; hapus tanda `#` pada baris `exec ... conky.conf` untuk mengaktifkannya.

### H. Konfigurasi Touchpad (Trackpad)
* **File Sistem:** `/etc/X11/xorg.conf.d/30-touchpad.conf`
  * Dikelola oleh driver `libinput` untuk touchpad laptop HP ProBook (`ELAN0733`).
  * **Tapping (Tap-to-click):** Sentuh ringan 1 jari untuk klik kiri, 2 jari untuk klik kanan, 3 jari untuk klik tengah.
  * **Tapping Drag:** Sentuh ganda dan geser untuk seleksi teks / drag window.
  * **Natural Scrolling & Dua Jari:** Arah scroll dua jari natural seperti layar sentuh.
  * **Disable While Typing:** Otomatis menonaktifkan trackpad saat mengetik untuk mencegah kursor meloncat.

### I. Batas Pengisian Baterai (Charge Limit)
Memperpanjang umur baterai untuk laptop yang lebih sering dicolok ke adaptor. Saat batas tercapai, baterai berhenti diisi dan laptop berjalan dari daya adaptor.
* **Shortcut:** **`Mod + Shift + b`** untuk toggle, dengan notifikasi dan indikator di top bar.
  * **ON** (default): baterai dibatasi **60%**.
  * **OFF**: batas dilepas, baterai diisi sampai **100%**. Pakai sebelum bepergian, lalu aktifkan lagi saat kembali.
* **File:**
  * [`system/battery-charge-limit`](file:///home/girirahayu/arch-i3wm/system/battery-charge-limit): helper root, dipasang ke `/usr/local/bin/`. Perintah: `on|off|toggle|apply|status`.
  * [`system/battery-charge-limit.service`](file:///home/girirahayu/arch-i3wm/system/battery-charge-limit.service): menerapkan mode terakhir saat boot.
  * [`setup-battery-limit.sh`](file:///home/girirahayu/arch-i3wm/setup-battery-limit.sh): setup sekali jalan (helper, sudoers `NOPASSWD` di `/etc/sudoers.d/40-battery-charge-limit`, service, aktifkan batas). Dijalankan otomatis oleh `install.sh` di laptop.
  * Konfigurasi & mode terakhir: `/etc/battery-charge-limit.conf`. Ubah batas dengan `./setup-battery-limit.sh 70` (rentang 40-100).
* **Dukungan hardware (dipilih otomatis):**

| Backend | Laptop | Batas |
| :--- | :--- | :--- |
| `sysfs` (`charge_control_end_threshold`) | ThinkPad (termasuk X220), ASUS, Dell, Huawei, Framework, Lenovo, dll | Bebas (default 60%), mulai isi lagi di bawah batas-5% |
| `tlp` (`tpacpi-bat`) | ThinkPad lama yang tidak mendukung sysfs | Bebas |
| `hp` (BIOS *Battery Health Manager* via `hp-bioscfg`) | HP (mis. ProBook 440 G8) | **~80%**, ditentukan BIOS, tidak bisa diatur ke angka lain |

  Laptop HP: jika BIOS meminta reboot agar perubahan aktif, notifikasi akan memberi tahu. Laptop tanpa dukungan: shortcut menampilkan pesan bahwa hardware tidak mendukung.

---

## 2. Matriks Paket & Dependensi

| Kategori | Paket (Arch Linux Repo) | Sumber | Fungsi / Keterangan |
| :--- | :--- | :--- | :--- |
| **X11 / Display** | `xorg-server`, `xorg-xinit`, `xorg-xrdb`, `xorg-xset` | Official | Display server dasar, `startx`, parser `.Xresources`, pengatur screen timeout idle |
| **Touchpad / Input** | `xf86-input-libinput`, `xorg-xinput` | Official | Driver trackpad libinput (Tap-to-click, gestures, natural scrolling) |
| **Window Manager** | `i3-wm`, `i3status`, `conky`, `rofi`, `dmenu` | Official | Tiling window manager, generator status bar, conky desktop system monitor, launcher `rofi` (dmenu sebagai fallback) |
| **Base / Core Tools** | `base-devel`, `git`, `curl`, `wget`, `psmisc` | Official | Paket esensial sistem, kompilasi software, dan utilitas proses (`killall`) |
| **Typography & Fonts**| `ttf-jetbrains-mono-nerd`, `ttf-dejavu`, `noto-fonts`, `noto-fonts-cjk`, `noto-fonts-emoji`, `ttf-liberation` | Official | JetBrainsMono Nerd Font, Noto CJK (Korea & China/Mandarin), DejaVu, Unicode fallback, & emoji |
| **Terminal & Shell** | `xterm`, `zsh`, `zsh-autosuggestions`, `zsh-syntax-highlighting` | Official | Terminal emulator & interactive shell dengan rekomendasi perintah dan syntax highlight |
| **Editor & Git** | `neovim`, `git`, `openssh` | Official | Editor default (`vim` -> `nvim`), version control, dan remote terminal |
| **Programming & Dev** | `nodejs`, `npm`, `go`, `rust` | Official | Runtime Node.js & npm, compiler Go (Golang), serta toolchain Rust & Cargo |
| **Web Browser** | `firefox` | Official | Web browser open-source default |
| **Web Browser (AUR)** | `google-chrome` | **AUR** | Web browser Google Chrome Stable |
| **Wallpaper & Desktop** | `feh`, `dex`, `picom` | Official | Background manager, autostart XDG, dan compositor pencegah screen tearing |
| **Layar Kunci** | `xss-lock`, `scrot`, `imagemagick` | Official | Idle suspend listener, screen capture, dan efek pengabur blur gambar |
| **Layar Kunci (AUR)** | `i3lock-color` | **AUR** | Versi i3lock khusus dengan indikator cincin jam & palet hex Gruvbox |
| **Audio Modern** | `pipewire`, `pipewire-pulse`, `pipewire-alsa`, `wireplumber`, `rtkit` | Official | Audio server modern pengganti PulseAudio; `rtkit` memberi prioritas realtime agar audio tidak kresek |
| **Kontrol Media** | `playerctl` | Official | Kontrol play/pause/next/prev untuk pemutar media MPRIS (Spotify, browser, mpv) |
| **Network & VPN** | `networkmanager`, `network-manager-applet`, `tailscale`, `openfortivpn`, `openvpn` | Official | Pengelola WiFi/LAN, ikon tray sistem, Tailscale, dan OpenFortiVPN |
| **Hardware Control** | `bluez`, `bluez-utils`, `brightnessctl` | Official | Bluetooth daemon & CLI controller, pengatur kecerahan lampu layar laptop |
| **Kenyamanan Mata** | `redshift` | Official | Pengatur temperatur warna / filter cahaya biru (5500K) |
| **System Info** | `fastfetch` | Official | Tool system fetch modern yang cepat untuk modul widget Conky |
| **Screenshot & Clip** | `maim`, `xclip`, `xorg-xprop` | Official | Utilitas screen capture, integrasi clipboard X11, dan deteksi jendela aktif (screenshot jendela) |
| **Notifikasi Desktop** | `dunst`, `libnotify` | Official | Notification daemon ringan untuk i3wm dan pengirim notifikasi (`notify-send`) |
| **Runtime Wrapper** | `python` | Official | Interpreter untuk mengeksekusi `top-wrapper.py` di i3bar |
| **Grafis** | `mesa`, `pciutils` | Official | Driver OpenGL open-source (Intel/AMD) & `lspci` untuk deteksi GPU |
| **Otomatis per Hardware** | `intel-ucode` / `amd-ucode`, `libva-intel-driver`, `intel-media-driver`, `tlp`, `tlp-rdw`, `zram-generator` | Official | Dipasang sesuai hasil deteksi hardware oleh `install.sh` (lihat bagian 3) |

---

## 3. Panduan Instalasi Ulang (Fresh Install)

Ketika Anda melakukan instalasi ulang Arch Linux dari nol:

### Langkah 1: Pastikan Paket Git Terpasang
```bash
sudo pacman -S --needed git
```

### Langkah 2: Clone Repositori Ini ke `$HOME`
```bash
git clone <URL_REPO_ANDA> ~/arch-i3wm
cd ~/arch-i3wm
```

### Langkah 3: Jalankan Script Otomasi
Jalankan script sebagai **user biasa** (jangan jalankan `sudo ./install.sh` karena pembuatan paket AUR dilarang dijalankan sebagai root):
```bash
chmod +x install.sh
./install.sh
```

### Apa yang Dilakukan oleh `install.sh` Secara Otomatis?
1. **Validasi User:** Menjamin script dijalankan oleh user biasa yang memiliki hak `sudo`.
2. **Deteksi Hardware:** Satu repo untuk laptop baru maupun lama (mis. ThinkPad X220):
   * **Microcode CPU:** `intel-ucode` atau `amd-ucode` sesuai vendor CPU (dimuat lewat hook `microcode` mkinitcpio).
   * **Akselerasi video (VA-API):** GPU Intel mendapat `libva-intel-driver` (Sandy Bridge s/d Haswell) + `intel-media-driver` (Broadwell ke atas); libva memilih otomatis. AMD sudah tercakup di `mesa`. NVIDIA hanya diberi peringatan (pasang driver manual).
   * **TLP:** dipasang hanya di laptop **dan** jika `power-profiles-daemon`/`tuned` belum ada (keduanya bentrok). Batas pengisian baterai TIDAK diatur di TLP, melainkan oleh `battery-charge-limit` (lihat bagian I) agar tidak saling menimpa.
   * **zram swap:** `zram-generator` (setengah RAM, maks 8 GB, `zstd`) hanya jika `/etc/systemd/zram-generator.conf` belum ada.
   * Override: `USE_TLP=yes|no|auto` dan `USE_ZRAM=yes|no|auto`, contoh `USE_TLP=no ./install.sh`.
3. **Instalasi Paket Resmi:** Menginstal seluruh dependensi Xorg, i3, audio PipeWire, Bluetooth, fonts, dan utilitas pendukung via `pacman -Syu --needed`.
4. **Pemasangan AUR Helper (`yay`):** Jika `yay` belum ada, script otomatis meng-clone dan meng-compile `yay` secara mandiri.
5. **Pemasangan Paket AUR:** Menginstal `i3lock-color` untuk kebutuhan `lock.sh`.
6. **Konfigurasi Hak Akses & Sudoers:**
   * Menambahkan user ke grup `video` dan `input` (agar `brightnessctl` dapat mengatur kecerahan tanpa `sudo`).
   * Mengatur `sudo tailscale set --operator=$USER` dan membuat file `/etc/sudoers.d/10-tailscale` dengan `NOPASSWD` agar toggle Tailscale VPN bebas password.
   * Membuat file `/etc/sudoers.d/20-openfortivpn` dengan `NOPASSWD` untuk `openfortivpn`, `pkill`, dan `systemctl` agar toggle OpenFortiVPN (`$mod+Shift+t`) bebas password.
7. **Konfigurasi Touchpad Otomatis:** Membuat `/etc/X11/xorg.conf.d/30-touchpad.conf` sehingga Tap-to-Click dan Natural Scrolling langsung aktif.
8. **Konfigurasi Bluetooth Standby:** Menyetel `AutoEnable=false` di `/etc/bluetooth/main.conf` agar Bluetooth tidak boros baterai saat boot.
9. **Aktivasi Layanan Systemd:** Mengaktifkan dan menyalakan `NetworkManager.service`, `bluetooth.service`, dan `tailscaled.service`.
10. **Deploy Seluruh Dotfiles:** Menyalin seluruh file konfigurasi (`.xinitrc`, `.Xresources`, `.zshrc`, `.config/i3/*`, `.config/i3status/*`, `.config/conky/*`, `.config/picom/picom.conf`, `.config/dunst/dunstrc`, `.config/rofi/config.rasi`) ke direktori `$HOME` dengan mekanisme auto-backup jika file lama sudah ada.
11. **Izin Eksekusi Skrip:** Otomatis memberikan `chmod +x` pada seluruh skrip helper (`lock.sh`, `osd.sh`, `screenshot.sh`, `toggle-bluetooth.sh`, `toggle-tailscale.sh`, `toggle-openfortivpn.sh`, `toggle-openvpn.sh`, `toggle-redshift.sh`, `top-wrapper.py`, `wrapper.sh`).
12. **Deteksi Sensor Suhu CPU Dinamis:** Script otomatis memindai jenis prosesor (Intel `x86_pkg_temp`/`coretemp`, AMD `k10temp`, atau ACPI zone) untuk mendeteksi `thermal_zone` yang tepat dan mengonfigurasi `bottom.conf`. Selain itu, `wrapper.sh` juga melakukan deteksi dinamis setiap kali i3bar dijalankan.
13. **Deploy Wallpaper Default:** Otomatis menyalin `wallpaper.jpg` bawaan repositori ke `~/Pictures/wallpaper.jpg` (lengkap dengan pembuatan direktori `~/Pictures`).
14. **Konfigurasi Shell Default:** Mengubah default shell login user ke `/usr/bin/zsh`.
15. **Batas Pengisian Baterai (khusus laptop):** Menjalankan `setup-battery-limit.sh` (default 60%, ubah via `CHARGE_LIMIT=70 ./install.sh`).
16. **Clone Konfigurasi Neovim:** Otomatis meng-clone repositori konfigurasi Neovim pribadi Anda (`https://github.com/alchemyid/nvim.git`) langsung ke `~/.config/nvim`.

### Langkah 4: Masuk ke Desktop
Setelah instalasi selesai:
```bash
startx
```

---

## 4. Daftar Pintasan Tombol (Keybindings Cheatsheet)

> **Catatan:** Tombol **`Mod`** mengacu pada tombol **Super / Windows** pada keyboard Anda.

| Kombinasi Tombol | Aksi | Keterangan |
| :--- | :--- | :--- |
| **`Mod + Enter`** | Buka Terminal | Membuka terminal Xterm (Gruvbox + Nerd Font 9) |
| **`Mod + d`** | Launcher Aplikasi | Cari & buka aplikasi (`rofi`, fallback `dmenu`) |
| **`Mod + Shift + d`** | Jalankan Perintah | Menjalankan perintah/binary (`rofi -show run`) |
| **`Mod + Tab`** | Pindah Jendela | Window switcher lintas workspace (`rofi -show window`) |
| **`Mod + Shift + q`** | Tutup Jendela | Menutup jendela aplikasi yang sedang aktif (*kill window*) |
| **`Mod + f`** | Toggle Fullscreen | Memperbesar jendela ke ukuran layar penuh |
| **`Mod + Shift + Space`** | Toggle Floating | Mengubah jendela antara mode Tiling (ubin) atau Floating (melayang) |
| **`Mod + h`** | Split Horizontal | Membagi kontainer jendela secara horizontal |
| **`Mod + v`** | Split Vertical | Membagi kontainer jendela secara vertikal |
| **`Mod + j / k / l / ;`** | Pindah Fokus | Berpindah fokus antar jendela (kiri, bawah, atas, kanan) |
| **`Mod + Shift + j / k / l / ;`** | Geser Jendela | Memindahkan posisi jendela aktif |
| **`Mod + 1 s/d 0`** | Pindah Workspace | Beralih ke Workspace 1 sampai 10 (tekan nomor yang sama untuk kembali ke workspace sebelumnya) |
| **`Mod + Shift + 1 s/d 0`** | Pindah ke Workspace | Memindahkan jendela aktif ke Workspace tertentu |
| **`Mod + r`** | Resize Mode | Mode ubah ukuran jendela (gunakan tombol panah atau `j/k/l/;`) |
| **`Mod + Shift + x`** | **Kunci Layar (Lock)** | Mengunci layar dengan efek blur; ketik password login untuk unlock |
| **`PrintScreen`** | Screenshot Area | Menyeleksi area layar dan menyimpannya langsung ke clipboard |
| **`Mod + PrintScreen`** | Screenshot Penuh | Menangkap seluruh tampilan layar ke clipboard |
| **`Shift + PrintScreen`** | Screenshot Area ke File | Simpan ke `~/Pictures/Screenshots/` + clipboard + notifikasi |
| **`Mod + Shift + PrintScreen`** | Screenshot Penuh ke File | Simpan seluruh layar ke file + clipboard |
| **`Mod + Shift + s`** | Screenshot Jendela | Simpan jendela aktif ke file + clipboard |
| **`Mod + b`** | **Toggle Bluetooth** | Menyalakan/mematikan Bluetooth (auto-connect ke headset WZ-BT5.0) |
| **`Mod + Shift + b`** | **Toggle Batas Charge** | ON: baterai dibatasi 60% (HP ~80%) & pakai daya adaptor. OFF: isi penuh 100% sebelum pergi keluar |
| **`Mod + t`** | **Toggle Tailscale** | Menghubungkan/memutuskan koneksi VPN Tailscale ke homelab |
| **`Mod + Shift + t`** | **Toggle OpenFortiVPN** | Menghubungkan/memutuskan OpenFortiVPN |
| **`Mod + o`** | **Toggle OpenVPN** | Menghubungkan/memutuskan OpenVPN (profil di `/etc/openvpn/client/`) |
| **`Mod + n`** | **Toggle Night Light** | Mode dimm hangat 5500K (`redshift`) untuk meredakan mata lelah |
| **`Fn + F3 / F4`** | Kecerahan Layar | Menaikkan/menurunkan kecerahan monitor + notifikasi progress bar (di ThinkPad X220: `Fn + Home / End`) |
| **`Fn + Volume Keys`** | Pengatur Suara | Menaikkan, menurunkan, dan mematikan suara speaker / mic + notifikasi progress bar |
| **`Media Keys`** | Kontrol Media | Play/Pause, Next, Previous, Stop (`playerctl`) |
| **`Mod + Shift + c`** | **Reload Config** | Memuat ulang konfigurasi i3 (bar ikut dimuat ulang) |
| **`Mod + Shift + r`** | **Restart i3wm** | Me-restart sesi i3 secara in-place tanpa menutup aplikasi yang terbuka |
| **`Mod + Shift + e`** | **Logout / Exit** | Menampilkan bilah konfirmasi untuk keluar dari sesi X11 |
