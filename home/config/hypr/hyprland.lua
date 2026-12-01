-- =============================================================================
-- Hyprland Lua Configuration
-- Entry point for native Lua configuration in Hyprland 0.56+
-- =============================================================================

-- Ensure package.path includes ~/.config/hypr for clean require() calls
local config_dir = os.getenv("HOME") .. "/.config/hypr"
package.path = config_dir .. "/?.lua;" .. config_dir .. "/?/init.lua;" .. package.path

-- Load modular configuration components in logical order
require("monitors")
require("env")
require("autostart")
require("lookfeel")
require("input")
require("workspaces")
require("binds")
require("events")
