#!/usr/bin/env bash
set -euo pipefail
# Run this inside Cubic's chroot terminal (as root).
# Assumes overlay files were copied to /opt/souwede-overlay/

OVERLAY=/opt/souwede-overlay
LIVE_USER=souwede

apt-get update
apt-get install -y --no-install-recommends \
  hyprland xwayland xdg-desktop-portal-hyprland xdg-desktop-portal-gtk \
  polkit-kde-agent-1 kitty swaybg grim slurp wl-clipboard brightnessctl playerctl \
  pipewire wireplumber pipewire-pulse network-manager network-manager-gnome blueman \
  fonts-noto fonts-noto-color-emoji papirus-icon-theme rsync sudo dbus-user-session \
  qt6-wayland qt6-qpa-plugins qml6-module-qtquick qml6-module-qtquick-controls \
  qml6-module-qtquick-layouts qml6-module-qtquick-effects qml6-module-qtquick-shapes \
  qml6-module-qt5compat-graphicaleffects qml6-module-qtqml-workerscript \
  qml6-module-qtquick-templates quickshell python3 python3-pil || true

# User
if ! id "$LIVE_USER" >/dev/null 2>&1; then
  useradd -m -s /bin/bash -G sudo,adm,video,audio,input,render "$LIVE_USER"
fi
echo "$LIVE_USER:$LIVE_USER" | chpasswd
echo "$LIVE_USER ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/$LIVE_USER
chmod 0440 /etc/sudoers.d/$LIVE_USER

# Boot to a text console instead of starting the graphical session.
ln -sfn /usr/lib/systemd/system/multi-user.target /etc/systemd/system/default.target

# Autologin tty1
mkdir -p /etc/systemd/system/getty@tty1.service.d
cat > /etc/systemd/system/getty@tty1.service.d/autologin.conf << 'EOF'
[Service]
ExecStart=
ExecStart=-/sbin/agetty --autologin souwede --noclear %I $TERM
EOF

# Start in a text console after autologin.
install -d -o "$LIVE_USER" -g "$LIVE_USER" /home/$LIVE_USER
cat > /home/$LIVE_USER/.bash_profile << 'EOF'
if [ -f "$HOME/.profile" ]; then
  . "$HOME/.profile"
fi
EOF
chown $LIVE_USER:$LIVE_USER /home/$LIVE_USER/.bash_profile

# Copy configs
rsync -a "$OVERLAY/skel/" /home/$LIVE_USER/
mkdir -p /usr/lib/x86_64-linux-gnu/qt6/qml
[ -d "$OVERLAY/qml/Caelestia" ] && rsync -a "$OVERLAY/qml/Caelestia/" /usr/lib/x86_64-linux-gnu/qt6/qml/Caelestia/
PYVER=$(python3 -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}")')
mkdir -p "/usr/local/lib/python${PYVER}/dist-packages"
[ -d "$OVERLAY/python/caelestia" ] && cp -a "$OVERLAY/python/caelestia" "/usr/local/lib/python${PYVER}/dist-packages/"
cp -a "$OVERLAY/python"/caelestia-*.dist-info "/usr/local/lib/python${PYVER}/dist-packages/" 2>/dev/null || true
[ -f "$OVERLAY/bin/caelestia" ] && install -m 0755 "$OVERLAY/bin/caelestia" /usr/local/bin/caelestia

chown -R $LIVE_USER:$LIVE_USER /home/$LIVE_USER
echo "Souwede overlay applied."
