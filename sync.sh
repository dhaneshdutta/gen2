#!/usr/bin/env bash
# Sync live Gentoo system and user configs into ~/dev/git/gen2 (public-safe, no AI harnesses, no secrets).
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SYS_DIR="$REPO_DIR/system"
HOME_DIR="$REPO_DIR/home"

echo "[gen2] Syncing system Portage & /etc configs..."
rm -rf "$SYS_DIR"
mkdir -p "$SYS_DIR/portage" "$SYS_DIR/etc/default" "$SYS_DIR/etc/grub.d" \
         "$SYS_DIR/etc/modprobe.d" "$SYS_DIR/etc/udev/rules.d" \
         "$SYS_DIR/etc/sysctl.d" "$SYS_DIR/etc/security/limits.d" \
         "$SYS_DIR/etc/modules-load.d" "$SYS_DIR/etc/conf.d" "$SYS_DIR/etc/env.d"

# Portage
cp -a /etc/portage/make.conf "$SYS_DIR/portage/"
for d in repos.conf package.use package.accept_keywords package.mask package.env env patches; do
    if [ -e "/etc/portage/$d" ]; then
        cp -a "/etc/portage/$d" "$SYS_DIR/portage/"
    fi
done
cp -a /var/lib/portage/world "$SYS_DIR/portage/world"
sed -i -E '/^(app-editors\/antigravity|dev-util\/antigravity|dev-util\/claude-code)/d' "$SYS_DIR/portage/world"
eselect profile show > "$SYS_DIR/portage/profile.txt" 2>/dev/null || true
eselect repository list -i > "$SYS_DIR/portage/repositories.txt" 2>/dev/null || true

# /etc system configs
cp -a /etc/fstab "$SYS_DIR/etc/fstab"
cp -a /etc/rc.conf "$SYS_DIR/etc/rc.conf"
cp -a /etc/default/grub "$SYS_DIR/etc/default/grub"
cp -a /etc/grub.d/40_custom "$SYS_DIR/etc/grub.d/40_custom"
cp -a /etc/modprobe.d/* "$SYS_DIR/etc/modprobe.d/" 2>/dev/null || true
cp -a /etc/udev/rules.d/* "$SYS_DIR/etc/udev/rules.d/" 2>/dev/null || true
cp -a /etc/sysctl.d/*.conf "$SYS_DIR/etc/sysctl.d/" 2>/dev/null || true
cp -a /etc/security/limits.d/*.conf "$SYS_DIR/etc/security/limits.d/" 2>/dev/null || true
cp -a /etc/modules-load.d/*.conf "$SYS_DIR/etc/modules-load.d/" 2>/dev/null || true
cp -a /etc/env.d/98qt6ct "$SYS_DIR/etc/env.d/98qt6ct" 2>/dev/null || true
for f in zram-init earlyoom keymaps hwclock hostname; do
    [ -e "/etc/conf.d/$f" ] && cp -a "/etc/conf.d/$f" "$SYS_DIR/etc/conf.d/"
done
rc-update show > "$SYS_DIR/etc/openrc-services.txt" 2>/dev/null || true

echo "[gen2] Syncing user dotfiles & desktop configs (excluding AI harnesses & secrets)..."
rm -rf "$HOME_DIR"
mkdir -p "$HOME_DIR/shell" "$HOME_DIR/config/shell" "$HOME_DIR/config/apps" \
         "$HOME_DIR/local/bin" "$HOME_DIR/local/share/applications"

# Shell & top-level dotfiles
cp -a "$HOME/.bash_profile" "$HOME/.gitconfig" "$HOME/.gtkrc-2.0" "$HOME_DIR/shell/" 2>/dev/null || true
# Sanitize .zshrc and .bashrc (strip AI harness wrappers & qoder block)
python3 - "$HOME" "$HOME_DIR" <<'PY'
import re, sys, os
home, home_dir = sys.argv[1], sys.argv[2]
for rc in (".zshrc", ".bashrc"):
    src = os.path.join(home, rc)
    if not os.path.exists(src):
        continue
    with open(src, "r", encoding="utf-8") as f:
        txt = f.read()
    txt = re.sub(r'# Auto-start OpenCode bridge.*?\n\}\n*', '', txt, flags=re.S)
    txt = re.sub(r'# QODER_DISPATCHER_PATH.*?# END QODER_DISPATCHER_PATH v1\n*', '', txt, flags=re.S)
    with open(os.path.join(home_dir, "shell", rc), "w", encoding="utf-8") as f:
        f.write(txt.rstrip() + "\n")
PY

# ~/.config/shell (sanitized env.sh + aliases.sh + secrets template)
cp -a "$HOME/.config/shell/aliases.sh" "$HOME_DIR/config/shell/aliases.sh"
python3 - "$HOME" "$HOME_DIR" <<'PY'
import re, sys, os
home, home_dir = sys.argv[1], sys.argv[2]
with open(os.path.join(home, ".config/shell/env.sh"), "r", encoding="utf-8") as f:
    txt = f.read()
txt = re.sub(r'# --- Claude Code via local OpenCode bridge.*?export ANTHROPIC_DEFAULT_FABLE_MODEL_DESCRIPTION=.*?\n+', '', txt, flags=re.S)
txt = re.sub(r'^export INFRON_API_KEY=.*\n?', '', txt, flags=re.M)
txt = re.sub(r'^path_add "\$HOME/\.opencode/bin"\n?', '', txt, flags=re.M)
with open(os.path.join(home_dir, "config/shell/env.sh"), "w", encoding="utf-8") as f:
    f.write(txt.rstrip() + "\n")
PY
cat <<'EOF' > "$HOME_DIR/config/shell/secrets.env.example"
# Copy to ~/.config/secrets.env (chmod 600) and fill in your private keys.
# export EXAMPLE_API_KEY=""
EOF

# Hyprland (exclude legacy_conf; strip AI bridge autostart line)
rsync -a --exclude='legacy_conf' --exclude='*.bak*' "$HOME/.config/hypr/" "$HOME_DIR/config/hypr/"
python3 - <<PY
import re
p = "$HOME_DIR/config/hypr/autostart.lua"
with open(p, "r", encoding="utf-8") as f:
    txt = f.read()
txt = re.sub(r'\s*-- OpenCode bridge.*?\n\s*hl\.exec_cmd\(home \.\. "/\.local/bin/claude-opencode-bridge.*?\)\n', '\n', txt, flags=re.S)
with open(p, "w", encoding="utf-8") as f:
    f.write(txt)
PY

# Quickshell & dshell
rsync -a --exclude='Assets/Screenshots' --exclude='.git' --exclude='__pycache__' --exclude='*.log' "$HOME/.config/quickshell/" "$HOME_DIR/config/quickshell/"
rsync -a --exclude='*.log' --exclude='*.pid' "$HOME/.config/dshell/" "$HOME_DIR/config/dshell/"

# GTK, Qt, Portals
rsync -a --exclude='*.bak*' "$HOME/.config/gtk-3.0/" "$HOME_DIR/config/gtk-3.0/"
rsync -a --exclude='*.bak*' --exclude='assets' --exclude='windows-assets' "$HOME/.config/gtk-4.0/" "$HOME_DIR/config/gtk-4.0/"
rsync -a "$HOME/.config/qt5ct/" "$HOME_DIR/config/qt5ct/"
rsync -a "$HOME/.config/qt6ct/" "$HOME_DIR/config/qt6ct/"
mkdir -p "$HOME_DIR/config/xdg-desktop-portal"
cp -a "$HOME/.config/xdg-desktop-portal/portals.conf" "$HOME_DIR/config/xdg-desktop-portal/"

# Win11 VFIO & Console Deck (scripts & XMLs only)
mkdir -p "$HOME_DIR/config/win11" "$HOME_DIR/config/console-deck"
for f in check_gpu_passthrough.sh gpu-passthrough-backup.xml gpu-power-status.sh hypr-vm-bridge.py mouse-attach.xml start-windows.sh usb-hotplug.sh win11-clean.xml win11-gpu.xml windows-11.desktop; do
    [ -e "$HOME/.config/win11/$f" ] && cp -a "$HOME/.config/win11/$f" "$HOME_DIR/config/win11/"
done
cp -a "$HOME/.config/console-deck/controller-bridge.py" "$HOME_DIR/config/console-deck/" 2>/dev/null || true

# App configs
for app in foot nvim yazi mpd ncmpcpp cmus cava fastfetch vkBasalt; do
    if [ -d "$HOME/.config/$app" ]; then
        rsync -a --exclude='__pycache__' --exclude='*.log' --exclude='*.pid' --exclude='database' --exclude='sticker.sql' \
            "$HOME/.config/$app/" "$HOME_DIR/config/apps/$app/"
    fi
done

# Custom scripts in ~/.local/bin (text/scripts/symlinks only, no AI tools, no binaries)
for f in boost-headset-audio captive-portal-notify console-deck desktop-pet fix-touchpad.sh helium imdb-dl keyviz-toggle loq-rgb-preset loq-rgb-wallpaper ncmpcpp ncmpcpp-player noctalia osd pcsx2 powersave-toggle.sh screenshot screenshot-wayland toggle-vm-mouse.sh usb-hotplug vcf-view youtube-tv; do
    if [ -e "$HOME/.local/bin/$f" ]; then
        cp -a "$HOME/.local/bin/$f" "$HOME_DIR/local/bin/"
    fi
done

# Custom .desktop entries (no AI tools, no auto-generated wine/mimeinfo)
for f in console-deck.desktop dev.dshell.dshell.desktop dev.zed.Zed.desktop ganache.desktop god-of-war.desktop helium.desktop io.github.switch_bros.EasySCSModManager.desktop org.vinegarhq.Sober.desktop pcsx2.desktop simple-camera.desktop start_audio.desktop steam.desktop windows-11.desktop; do
    if [ -e "$HOME/.local/share/applications/$f" ]; then
        cp -a "$HOME/.local/share/applications/$f" "$HOME_DIR/local/share/applications/"
    fi
done

echo "[gen2] Sync complete."
