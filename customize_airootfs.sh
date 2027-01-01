#!/usr/bin/env bash
set -euo pipefail

# --- 1. SilentSDDM Git Setup ---
THEME_DIR="/usr/share/sddm/themes/silent"
rm -rf "$THEME_DIR"
git clone --depth 1 https://github.com/uiriansan/SilentSDDM.git "$THEME_DIR"
rm -rf "$THEME_DIR/.git"
cp -r "$THEME_DIR/fonts/"* /usr/share/fonts/
chmod -R 755 "$THEME_DIR"

mkdir -p /etc/sddm.conf.d
cat <<EOF > /etc/sddm.conf.d/theme.conf
[General]
InputMethod=qtvirtualkeyboard
GreeterEnvironment=QML2_IMPORT_PATH=/usr/share/sddm/themes/silent/components/,QT_IM_MODULE=qtvirtualkeyboard

[Theme]
Current=silent
EOF

cat <<EOF > "$THEME_DIR/theme.conf"
[General]
color_scheme="catppuccin"
layout_style="Center"
background_type="image"
background_path="/usr/share/backgrounds/default.jpg"
greeting_text="Welcome to Infinity Linux!"
EOF

# --- 2. Chaotic-AUR Setup ---
pacman-key --init
pacman-key --populate archlinux
pacman-key --recv-key 3056513887B78AEB --keyserver keyserver.ubuntu.com
pacman-key --lsign-key 3056513887B78AEB
pacman -U --noconfirm 'https://cdn-mirror.chaotic.cx/chaotic-aur/chaotic-keyring.pkg.tar.zst'
pacman -U --noconfirm 'https://cdn-mirror.chaotic.cx/chaotic-aur/chaotic-mirrorlist.pkg.tar.zst'
cat >> /etc/pacman.conf <<EOF
[chaotic-aur]
Include = /etc/pacman.d/chaotic-mirrorlist
EOF
pacman -Syu --noconfirm

# --- 3. Seed /home/live from pre-staged /etc/skel (includes your default wallpaper) ---
mkdir -p /home/live
cp -rT /etc/skel /home/live
chown -R 1010:1010 /home/live

# --- 4. Install ArchEclipse packages via yay as 'live' ---
su - live -c 'yay -S --needed --noconfirm \
  aylurs-gtk-shell-git gst-libav libastal-meta bat bc figlet git p7zip wl-clipboard lsd cron \
  socat btop dart-sass sassc fd jq translate-shell python-requests python-pillow fish \
  bluez bluez-utils blueman-git network-manager-applet networkmanager pamixer pavucontrol \
  playerctl pipewire brightnessctl hyprcursor hyprland swayimg kitty grimblast-git grim \
  wf-recorder vlc imagemagick mpvpaper zenity sddm cwal fastfetch starship gtk4 libadwaita \
  gnome-themes-extra gvfs hyprlock hyprpaper hyprpolkitagent ttf-jetbrains-mono-nerd \
  noto-fonts-emoji phinger-cursors whitesur-gtk-theme whitesur-icon-theme kvantum \
  kvantum-theme-whitesur-git qt5ct qt6ct-kde c-lolcat cmake meson cpio pkg-config gcc libwebp-utils noto-fonts noto-fonts-emoji ttf-dejavu ttf-jetbrains-mono-nerd opendesktop-fonts gsfonts ftgl cantarell-fonts adwaita-fonts ttf-carlito ttf-font-awesome ttf-jetbrains-mono-nerd ttf-nerd-fonts-symbols'

fc-cache -fv


# --- 5. Checkout ArchEclipse-AGS-Revived directly into /home/live ---
git clone --depth 1 --single-branch --branch main \
  https://github.com/EvansOgala/ArchEclipse-AGS-Revived.git /tmp/ArchEclipse
git --git-dir=/tmp/ArchEclipse/.git --work-tree=/home/live checkout --force HEAD
rm -rf /tmp/ArchEclipse /home/live/.zshrc
chown -R 1010:1010 /home/live

# --- 6. Run non-interactive ArchEclipse setup modules as 'live' ---
su - live -s /bin/bash -c 'python3 - <<'\''EOF'\''
import importlib
import sys
import traceback
from pathlib import Path

sys.path.insert(0, str(Path.home() / ".config/hypr/maintenance"))

steps = [
    ("components.defaults", "apply_defaults"),
    ("components.plugins", "install_plugins"),
    ("components.tweaks", "apply_tweaks"),
]

for mod_name, fn_name in steps:
    try:
        print(f"Running {mod_name}.{fn_name}()...")
        mod = importlib.import_module(mod_name)
        getattr(mod, fn_name)()
    except Exception as exc:
        print(f"WARNING: {mod_name}.{fn_name}() failed: {exc}", file=sys.stderr)
        traceback.print_exc()
EOF'

# --- 7. Make all ArchEclipse scripts executable & sync /home/live back to /etc/skel ---
find /home/live/.config -type f \( -name "*.sh" -o -name "*.py" \) -exec chmod +x {} +
chown -R 1010:1010 /home/live
# Inject initial wallpaper setter & Calamares autostart inside hl.on("hyprland.start", ...)
sed -i '/hl.exec_cmd("blueman-applet")/a \    hl.exec_cmd(home .. "/.config/hypr/wallpaper-daemon/set-wallpaper.sh")\n    hl.exec_cmd("sleep 4 && sudo -E calamares")' /home/live/.config/hypr/config/exec.lua

cat <<'EOF' > /etc/sudoers.d/live
live ALL=(ALL:ALL) NOPASSWD: SETENV: ALL
EOF
chmod 440 /etc/sudoers.d/live
cat <<'EOF' > /home/live/.config/hypr/hyprpaper.conf
splash = false
preload = ~/.config/wallpapers/defaults/default.png
wallpaper = ,~/.config/wallpapers/defaults/default.png
EOF

rm -rf /etc/skel/.config /etc/skel/.icons /etc/skel/.local /etc/skel/.zshrc
cp -a /home/live/.config /etc/skel/
[ -d /home/live/.icons ] && cp -a /home/live/.icons /etc/skel/
[ -d /home/live/.local ] && cp -a /home/live/.local /etc/skel/
chown -R root:root /etc/skel

groupadd -rf autologin
usermod -aG autologin live


# --- 8. Default Shell (Fish) & Systemd Services ---
chsh -s /usr/bin/fish live
sed -i 's|/usr/bin/bash|/usr/bin/fish|g' /etc/default/useradd
systemctl disable plasmalogin 2>/dev/null || true
systemctl enable bluetooth
systemctl enable sddm
systemctl enable cronie

# --- 9. Flatpak, Plymouth & dconf ---
flatpak remote-delete --force flathub 2>/dev/null || true
flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
curl -fsSL https://dl.flathub.org/repo/flathub.gpg -o /tmp/flathub.gpg
flatpak remote-modify --gpg-import=/tmp/flathub.gpg flathub
rm -f /tmp/flathub.gpg

flatpak install -y flathub org.gtk.Gtk3theme.adw-gtk3 org.gtk.Gtk3theme.adw-gtk3-dark
plymouth-set-default-theme infinity-bgrt
dconf update
paccache -rk0
rm -rf /home/live/.cache/yay/
