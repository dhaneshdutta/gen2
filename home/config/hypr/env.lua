-- =============================================================================
-- ENVIRONMENT VARIABLES
-- =============================================================================
-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Environment-variables/

-- Aquamarine backend & libinput tuning
hl.env("AQ_LIBINPUT_NO_PLUGINS", "1")

-- Hardware & Multi-GPU: Run desktop and default apps on Intel UHD Graphics
-- NVIDIA GPU stays in D3cold (or bound to vfio-pci for Windows VM)
local is_vfio = io.open("/sys/bus/pci/drivers/vfio-pci/0000:01:00.0", "r")
if is_vfio then
    is_vfio:close()
    hl.env("AQ_DRM_DEVICES", "/dev/dri/by-name/igpu")
else
    local has_dgpu = io.open("/dev/dri/by-name/dgpu", "r")
    if has_dgpu then
        has_dgpu:close()
        hl.env("AQ_DRM_DEVICES", "/dev/dri/by-name/igpu:/dev/dri/by-name/dgpu")
    else
        hl.env("AQ_DRM_DEVICES", "/dev/dri/by-name/igpu")
    end
end

-- Keep desktop apps (dshell, Helium, GTK4) on Intel Mesa by default so RTX 4060 can sleep in D3cold.
-- prime-run explicitly overrides these variables when launching GPU-accelerated apps/games.
hl.env("__GLX_VENDOR_LIBRARY_NAME", "mesa")
hl.env("__EGL_VENDOR_LIBRARY_FILENAMES", "/usr/share/glvnd/egl_vendor.d/50_mesa.json")
hl.env("MESA_VK_DEVICE_SELECT", "8086:a78b!")

-- Cursors
hl.env("XCURSOR_THEME", "macOS")
hl.env("XCURSOR_SIZE", "25")
hl.env("HYPRCURSOR_THEME", "macOS")
hl.env("HYPRCURSOR_SIZE", "25")

-- Desktop & Session
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")

-- Toolkit Backends
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1")
hl.env("CLUTTER_BACKEND", "wayland")

-- Electron / Chromium Apps (Obsidian, VS Code, Discord, etc.) & Default Browser
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
hl.env("BROWSER", "helium")
hl.env("CHROME_EXECUTABLE", "/home/dutta/.local/bin/helium")
