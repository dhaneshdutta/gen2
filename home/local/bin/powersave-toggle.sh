#!/usr/bin/env bash
# Powersave Toggle for Hyprland (Lua Engine compatible)
# Toggles between full eye-candy mode and a stripped-down powersave mode.
# State is tracked via a flag file.

FLAG="$HOME/.cache/hypr-powersave-on"

if [[ -f "$FLAG" ]]; then
    # ── RESTORE full eye-candy ──────────────────────────────────
    hyprctl eval 'hl.config({
        decoration = {
            rounding = 8,
            active_opacity = 0.94,
            inactive_opacity = 0.78,
            dim_inactive = true,
            shadow = {
                enabled = true,
            },
            blur = {
                enabled = true,
                size = 6,
                passes = 2,
                noise = 0.035,
                ignore_opacity = false,
                new_optimizations = true,
                popups = true,
            },
        },
        animations = {
            enabled = true,
        },
    })'

    rm -f "$FLAG"
    notify-send -a "Hyprland" -u low -t 2500 "Eye-candy restored"
else
    # ── POWERSAVE: strip everything ─────────────────────────────
    hyprctl eval 'hl.config({
        decoration = {
            rounding = 0,
            active_opacity = 1.0,
            inactive_opacity = 1.0,
            dim_inactive = false,
            shadow = {
                enabled = false,
            },
            blur = {
                enabled = false,
            },
        },
        animations = {
            enabled = false,
        },
    })'

    touch "$FLAG"
    "$HOME/.local/bin/loq-rgb" -m static -b low -1 '#000000' -2 '#000000' -3 '#000000' -4 '#000000' >/dev/null 2>&1 || true
    notify-send -a "Hyprland" -u low -t 2500 "Powersave mode" "RGB off, eye-candy stripped"
fi
