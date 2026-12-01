#!/usr/bin/env bash
# Restore gen2 configs onto a fresh Gentoo installation (run as normal user; uses doas for /etc).
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SYS_DIR="$REPO_DIR/system"
HOME_DIR="$REPO_DIR/home"

echo "[gen2] Installing user dotfiles & configs..."
mkdir -p "$HOME/.config/shell" "$HOME/.config/xdg-desktop-portal" \
         "$HOME/.local/bin" "$HOME/.local/share/applications"

cp -a "$HOME_DIR/shell/." "$HOME/"
cp -a "$HOME_DIR/config/shell/env.sh" "$HOME_DIR/config/shell/aliases.sh" "$HOME/.config/shell/"
if [ ! -f "$HOME/.config/secrets.env" ]; then
    cp -a "$HOME_DIR/config/shell/secrets.env.example" "$HOME/.config/secrets.env"
    chmod 600 "$HOME/.config/secrets.env"
    echo "[gen2] Created ~/.config/secrets.env from template (fill in your private keys)."
fi

for dir in hypr dshell quickshell gtk-3.0 gtk-4.0 qt5ct qt6ct xdg-desktop-portal win11 console-deck; do
    [ -d "$HOME_DIR/config/$dir" ] && mkdir -p "$HOME/.config/$dir" && cp -a "$HOME_DIR/config/$dir/." "$HOME/.config/$dir/"
done

for app_dir in "$HOME_DIR/config/apps/"*; do
    app="$(basename "$app_dir")"
    mkdir -p "$HOME/.config/$app"
    cp -a "$app_dir/." "$HOME/.config/$app/"
done

cp -a "$HOME_DIR/local/bin/." "$HOME/.local/bin/"
cp -a "$HOME_DIR/local/share/applications/." "$HOME/.local/share/applications/"
update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true

read -rp "[gen2] Apply system Portage & /etc configs via doas? [y/N] " ans
if [[ "${ans,,}" == "y" ]]; then
    doas sh -c "
        cp -a '$SYS_DIR/portage/make.conf' /etc/portage/ &&
        cp -a '$SYS_DIR/portage/'{package.use,package.accept_keywords,package.mask,package.env,env,repos.conf} /etc/portage/ &&
        cp -a '$SYS_DIR/etc/sysctl.d/'* /etc/sysctl.d/ &&
        cp -a '$SYS_DIR/etc/security/limits.d/'* /etc/security/limits.d/ &&
        cp -a '$SYS_DIR/etc/modprobe.d/'* /etc/modprobe.d/ &&
        cp -a '$SYS_DIR/etc/udev/rules.d/'* /etc/udev/rules.d/ &&
        cp -a '$SYS_DIR/etc/modules-load.d/'* /etc/modules-load.d/ &&
        cp -a '$SYS_DIR/etc/conf.d/'* /etc/conf.d/ &&
        cp -a '$SYS_DIR/etc/env.d/98qt6ct' /etc/env.d/ &&
        env-update && sysctl --system
    "
    echo "[gen2] System configs applied. Review system/etc/fstab and system/etc/grub.d/40_custom manually before copying (UUIDs are hardware-specific)."
    echo "[gen2] To restore packages: doas emerge --noreplace \$(cat '$SYS_DIR/portage/world')"
fi
