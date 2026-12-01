-- =============================================================================
-- HYPRLAND IN-PROCESS EVENT HANDLERS
-- =============================================================================
-- Native compositor event listeners powered by Hyprland 0.56's Lua runtime

-- -----------------------------------------------------------------------------
-- 1. Fullscreen Gaming & Media: Automatic Do-Not-Disturb (DND)
-- -----------------------------------------------------------------------------
-- Automatically mutes desktop notification popups when playing a fullscreen
-- game or watching fullscreen video, and restores notifications on exit.
hl.on("window.fullscreen", function(win)
    if win and win.fullscreen_mode and win.fullscreen_mode > 0 then
        hl.exec_cmd("dshell msg notification-dnd-set on")
    else
        hl.exec_cmd("dshell msg notification-dnd-set off")
    end
end)

-- -----------------------------------------------------------------------------
-- 2. Submap State HUD Feedback
-- -----------------------------------------------------------------------------
-- Sends a visual confirmation when entering or leaving specialized submaps
-- (e.g. Passthrough Mode for Windows 11 VM).
hl.on("keybinds.submap", function(submap)
    if submap == "passthrough" then
        hl.exec_cmd("notify-send -a 'Hyprland' -u normal 'Passthrough Mode ACTIVE' 'All Hyprland hotkeys suspended for VM. Press Super+Escape or Alt+Escape to exit.'")
    elseif submap == "" or submap == "reset" then
        hl.exec_cmd("notify-send -a 'Hyprland' -u low -t 1500 'Passthrough Mode EXITED' 'Hyprland hotkeys restored.'")
    end
end)

-- -----------------------------------------------------------------------------
-- 3. Display Hotplug Notifications
-- -----------------------------------------------------------------------------
hl.on("monitor.added", function(mon)
    local name = (type(mon) == "table" and mon.name) or "External Display"
    hl.exec_cmd("notify-send -a 'Hyprland' -u low -t 3000 'Display Connected' '" .. name .. " detected'")
end)

hl.on("monitor.removed", function(mon)
    local name = (type(mon) == "table" and mon.name) or "Display"
    hl.exec_cmd("notify-send -a 'Hyprland' -u low -t 3000 'Display Disconnected' '" .. name .. " removed'")
end)
