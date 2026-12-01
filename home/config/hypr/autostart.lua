-- =============================================================================
-- AUTOSTART
-- =============================================================================
-- See https://wiki.hypr.land/Configuring/Basics/Autostart/

local home = os.getenv("HOME")

hl.on("hyprland.start", function()
    -- D-Bus & Keyring environment
    hl.exec_cmd("dbus-update-activation-environment --all WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
    hl.exec_cmd("sh -c 'eval $(gnome-keyring-daemon --start --components=secrets,pkcs11,ssh) && dbus-update-activation-environment --all SSH_AUTH_SOCK GNOME_KEYRING_CONTROL'")

    -- Authentication Agent
    hl.exec_cmd("/usr/libexec/polkit-gnome-authentication-agent-1")

    -- Cursor
    hl.exec_cmd("hyprctl setcursor macOS 25")

    -- Desktop Shell (dshell)
    hl.exec_cmd('sh -c "sleep 2 && dshell -d"')

    -- Audio subsystem
    hl.exec_cmd("gentoo-pipewire-launcher")

    -- Music Player Daemon (MPD) & MPRIS Bridge for dshell
    hl.exec_cmd("sh -c 'pgrep -x mpd >/dev/null || mpd ~/.config/mpd/mpd.conf; pgrep -x mpd-mpris >/dev/null || setsid -f mpd-mpris -no-instance </dev/null >/dev/null 2>&1'")

    -- Device hotplug notifications
    hl.exec_cmd(home .. "/.config/hypr/scripts/device-notifier.py")

    -- Ensure keyboard backlight is turned off on startup (delayed slightly so libseat/elogind finishes device binding)
    hl.exec_cmd('sh -c "sleep 1.5 && ' .. home .. '/.local/bin/loq-rgb -m static -b low -1 \'#000000\' -2 \'#000000\' -3 \'#000000\' -4 \'#000000\'"')

    -- Keep key press overlay (keyviz) hidden on startup - only via SUPER+SHIFT+I
    hl.exec_cmd('sh -c "sleep 3 && echo 0 > \\"${XDG_STATE_HOME:-$HOME/.local/state}/keyviz_enabled\\" && dshell msg plugin h-jangra/keyviz:keylistener all disable >/dev/null 2>&1"')

    -- Hyprland VM Bridge (workspace switching from Windows VM)
    hl.exec_cmd(home .. "/.config/win11/hypr-vm-bridge.py")

    -- Console Deck Gamepad Controller Bridge
    hl.exec_cmd(home .. "/.config/console-deck/controller-bridge.py")


    -- Ensure NVIDIA device nodes (/dev/nvidia*) are created on login ONLY when dGPU is active and not bound to vfio-pci
    local vfio_bound = io.open("/sys/bus/pci/drivers/vfio-pci/0000:01:00.0", "r")
    if vfio_bound then
        vfio_bound:close()
    else
        hl.exec_cmd("/usr/bin/nvidia-modprobe -c 0 -u -m >/dev/null 2>&1")
    end

    -- Pre-spawn dropdown terminal into special:term scratchpad
    hl.exec_cmd("[workspace special:term silent] foot --title=dropdown-terminal")
end)
