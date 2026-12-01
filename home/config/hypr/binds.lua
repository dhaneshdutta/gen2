-- =============================================================================
-- KEYBINDINGS
-- =============================================================================
-- See https://wiki.hypr.land/Configuring/Basics/Binds/

local home = os.getenv("HOME")
local mainMod = "ALT" -- Main modifier key

-- Application definitions
local terminal    = "kitty"
local fileManager = "thunar"

-- -----------------------------------------------------------------------------
-- Core Application Binds
-- -----------------------------------------------------------------------------
hl.bind(mainMod .. " + Return",    hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + B",         hl.dsp.exec_cmd("helium"))
hl.bind(mainMod .. " + Q",         hl.dsp.window.close())
hl.bind(mainMod .. " + CTRL + Q",  hl.dsp.exec_cmd("hyprctl kill")) -- Interactive kill mode for stuck windows
hl.bind(mainMod .. " + SHIFT + C", hl.dsp.exit())
hl.bind(mainMod .. " + T",         hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + V", function()
    hl.dispatch(hl.dsp.window.float({ action = "toggle" }))
    hl.exec_cmd("bash -c 'w=$(hyprctl activewindow -j); if [ \"$(echo \"$w\" | jq -r .floating)\" = \"true\" ]; then width=$(echo \"$w\" | jq -r \".size[0]\"); if [ \"$width\" -gt 1500 ]; then hyprctl dispatch \"hl.dsp.window.resize({ x = 1150, y = 720, relative = false })\"; fi; hyprctl dispatch \"hl.dsp.window.center()\"; fi'")
end)
hl.bind(mainMod .. " + C",         hl.dsp.window.center())
hl.bind(mainMod .. " + SHIFT + V", hl.dsp.exec_cmd("dshell msg panel-toggle clipboard"))
hl.bind(mainMod .. " + CTRL + P",  hl.dsp.window.pseudo())
hl.bind(mainMod .. " + F",         hl.dsp.window.fullscreen(0))

-- -----------------------------------------------------------------------------
-- dshell Integration
-- -----------------------------------------------------------------------------
hl.bind(mainMod .. " + D",         hl.dsp.exec_cmd("dshell msg panel-toggle launcher"))
hl.bind(mainMod .. " + N",         hl.dsp.exec_cmd("dshell msg panel-toggle control-center"))
hl.bind(mainMod .. " + Tab",       hl.dsp.exec_cmd("dshell msg window-switcher"))
hl.bind(mainMod .. " + Escape",    hl.dsp.exec_cmd("dshell msg session lock"))
hl.bind(mainMod .. " + SHIFT + W", hl.dsp.exec_cmd("dshell msg wallpaper-random"))
hl.bind(mainMod .. " + SHIFT + T", hl.dsp.exec_cmd("dshell msg theme-mode-toggle"))
hl.bind(mainMod .. " + SHIFT + N", hl.dsp.exec_cmd("dshell msg nightlight-force-toggle"))
hl.bind(mainMod .. " + SHIFT + D", hl.dsp.exec_cmd("dshell msg notification-dnd-toggle"))

-- -----------------------------------------------------------------------------
-- Custom Utilities & Scripts
-- -----------------------------------------------------------------------------
hl.bind(mainMod .. " + SHIFT + G", hl.dsp.exec_cmd(home .. "/.local/bin/powersave-toggle.sh"))
hl.bind("SUPER + SHIFT + G",       hl.dsp.exec_cmd(home .. "/.local/bin/powersave-toggle.sh"))
hl.bind(mainMod .. " + SHIFT + R", hl.dsp.exec_cmd(home .. "/.local/bin/loq-rgb-preset cycle"))
hl.bind("SUPER + SHIFT + I",       hl.dsp.exec_cmd(home .. "/.local/bin/keyviz-toggle"))
hl.bind("SUPER + P",               hl.dsp.exec_cmd(home .. "/.local/bin/desktop-pet toggle"))
hl.bind(mainMod .. " + G",         hl.dsp.exec_cmd(home .. "/.local/bin/console-deck toggle"))
hl.bind("SUPER + G",               hl.dsp.exec_cmd(home .. "/.local/bin/console-deck toggle"))


-- -----------------------------------------------------------------------------
-- Move Focus with mainMod + Arrow keys & Vim keys (H, J, K, L)
-- -----------------------------------------------------------------------------
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }))
hl.bind(mainMod .. " + H",     hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + L",     hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + K",     hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + J",     hl.dsp.focus({ direction = "down" }))

-- -----------------------------------------------------------------------------
-- Swap Active Window with mainMod + SHIFT + Arrow keys & Vim keys
-- -----------------------------------------------------------------------------
hl.bind(mainMod .. " + SHIFT + left",  hl.dsp.window.swap({ direction = "left" }))
hl.bind(mainMod .. " + SHIFT + right", hl.dsp.window.swap({ direction = "right" }))
hl.bind(mainMod .. " + SHIFT + up",    hl.dsp.window.swap({ direction = "up" }))
hl.bind(mainMod .. " + SHIFT + down",  hl.dsp.window.swap({ direction = "down" }))
hl.bind(mainMod .. " + SHIFT + H",     hl.dsp.window.swap({ direction = "left" }))
hl.bind(mainMod .. " + SHIFT + L",     hl.dsp.window.swap({ direction = "right" }))
hl.bind(mainMod .. " + SHIFT + K",     hl.dsp.window.swap({ direction = "up" }))
hl.bind(mainMod .. " + SHIFT + J",     hl.dsp.window.swap({ direction = "down" }))

-- -----------------------------------------------------------------------------
-- Resize Active Window with mainMod + CTRL + Arrow keys & Vim keys
-- -----------------------------------------------------------------------------
hl.bind(mainMod .. " + CTRL + left",  hl.dsp.window.resize({ x = -25, y = 0,   relative = true }), { repeating = true })
hl.bind(mainMod .. " + CTRL + right", hl.dsp.window.resize({ x = 25,  y = 0,   relative = true }), { repeating = true })
hl.bind(mainMod .. " + CTRL + up",    hl.dsp.window.resize({ x = 0,   y = -25, relative = true }), { repeating = true })
hl.bind(mainMod .. " + CTRL + down",  hl.dsp.window.resize({ x = 0,   y = 25,  relative = true }), { repeating = true })
hl.bind(mainMod .. " + CTRL + H",     hl.dsp.window.resize({ x = -25, y = 0,   relative = true }), { repeating = true })
hl.bind(mainMod .. " + CTRL + L",     hl.dsp.window.resize({ x = 25,  y = 0,   relative = true }), { repeating = true })
hl.bind(mainMod .. " + CTRL + K",     hl.dsp.window.resize({ x = 0,   y = -25, relative = true }), { repeating = true })
hl.bind(mainMod .. " + CTRL + J",     hl.dsp.window.resize({ x = 0,   y = 25,  relative = true }), { repeating = true })

-- -----------------------------------------------------------------------------
-- Switch Workspaces [1-10] and Move Windows to Workspaces
-- -----------------------------------------------------------------------------
for i = 1, 10 do
    local key = i % 10 -- 10 maps to 0
    hl.bind(mainMod .. " + " .. key,             hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key,     hl.dsp.window.move({ workspace = i }))
end

-- Special workspaces: Dropdown terminal / scratchpad (ALT + ` or ALT + -)
hl.bind(mainMod .. " + grave",         hl.dsp.workspace.toggle_special("term"))
hl.bind(mainMod .. " + SHIFT + grave", hl.dsp.window.move({ workspace = "special:term" }))
hl.bind(mainMod .. " + minus",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + minus", hl.dsp.window.move({ workspace = "special:magic" }))

-- Scroll through existing workspaces with mainMod + scroll
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mainMod + LMB/RMB and dragging
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- -----------------------------------------------------------------------------
-- Laptop Multimedia Keys with Noctalia / dshell Frosted Glass OSD
-- -----------------------------------------------------------------------------
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("dshell msg volume-up"),       { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("dshell msg volume-down"),     { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("dshell msg volume-mute"),     { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("dshell msg mic-mute"),        { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("dshell msg brightness-up 2%"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("dshell msg brightness-down 2%"), { locked = true, repeating = true })

-- -----------------------------------------------------------------------------
-- Media Player Controls (playerctl)
-- -----------------------------------------------------------------------------
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })

-- -----------------------------------------------------------------------------
-- Screenshot Bindings (Matches dwm ALT+SHIFT+S & Print keys)
-- -----------------------------------------------------------------------------
hl.bind("Print",                   hl.dsp.exec_cmd(home .. "/.local/bin/screenshot-wayland"))
hl.bind("SHIFT + Print",           hl.dsp.exec_cmd(home .. "/.local/bin/screenshot-wayland region"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd(home .. "/.local/bin/screenshot-wayland region"))
hl.bind("SUPER + SHIFT + S",       hl.dsp.exec_cmd(home .. "/.local/bin/screenshot-wayland region"))

-- -----------------------------------------------------------------------------
-- Windows VM Virtualization Hotplug & Mouse Passthrough
-- -----------------------------------------------------------------------------
hl.bind(mainMod .. " + M", hl.dsp.exec_cmd(home .. "/.local/bin/toggle-mouse-vm"))
hl.bind(mainMod .. " + U", hl.dsp.exec_cmd(home .. "/.local/bin/usb-hotplug menu"))

-- -----------------------------------------------------------------------------
-- Submaps: Passthrough Mode for Windows 11 VM / Fullscreen Gaming
-- -----------------------------------------------------------------------------
hl.define_submap("passthrough", function()
    -- Only allow exiting passthrough mode back to Hyprland
    hl.bind(mainMod .. " + Escape", hl.dsp.submap("reset"))
    hl.bind("SUPER + Escape",       hl.dsp.submap("reset"))
end)

hl.bind(mainMod .. " + SHIFT + P", hl.dsp.submap("passthrough"))
hl.bind("SUPER + SHIFT + P",       hl.dsp.submap("passthrough"))
