-- =============================================================================
-- LOOK AND FEEL
-- =============================================================================
-- Refer to https://wiki.hypr.land/Configuring/Basics/Variables/

hl.config({
    general = {
        gaps_in  = 6,
        gaps_out = 13,

        border_size = 1,

        -- Matte, low-contrast borders
        col = {
            active_border   = "rgba(181818ff)",
            inactive_border = "rgba(101010ff)",
        },

        -- Resize windows by clicking and dragging on borders and gaps
        resize_on_border = false,

        -- Tearing (enabled for low-latency direct scanout on gaming / VM windows)
        allow_tearing = true,

        layout = "dwindle",
    },

    decoration = {
        rounding       = 8,
        rounding_power = 2,

        -- Glass Opacity Differentiation:
        -- Active window has lower blur transmission (0.94) for crisp text clarity & zero background bleed
        -- Inactive window has higher frosted blur diffusion (0.78) to easily differentiate focus
        active_opacity   = 0.94,
        inactive_opacity = 0.78,

        -- Subtle smoked glass dimming on inactive windows
        dim_inactive = true,
        dim_strength = 0.08,

        shadow = {
            enabled      = true,
            range        = 6,
            render_power = 2,
            color        = "rgba(00000088)",
        },

        blur = {
            enabled            = true,
            size               = 6,
            passes             = 2,
            new_optimizations  = true,
            ignore_opacity     = false, -- Scales blur with opacity: active has lower blur, inactive has higher blur!
            xray               = false,
            noise              = 0.035, -- Calibrated anti-banding spatial dither: dissolves concentric rings & contour spirals
            contrast           = 1.0,   -- Linear color response without gradient compression
            brightness         = 1.0,
            vibrancy           = 0.0,   -- Disabled nonlinear sigmoid that causes concentric color threshold steps
            vibrancy_darkness  = 0.0,
            popups             = true,
            popups_ignorealpha = 0.2,
        },
    },

    cursor = {
        no_hardware_cursors  = 0,
        enable_hyprcursor     = true,
        sync_gsettings_theme = true,
    },

    animations = {
        enabled = true,
    },

    dwindle = {
        preserve_split      = true,
        force_split         = 2,   -- Always split to the right/bottom (never randomly based on mouse position)
        default_split_ratio = 1.0, -- Exact 50/50 split ratio for new tiled windows
    },

    master = {
        new_status = "master",
    },

    xwayland = {
        force_zero_scaling = true,
    },

    misc = {
        force_default_wallpaper  = 0, -- Set to 0 or 1 to disable the anime mascot wallpapers
        disable_hyprland_logo    = true, -- Disables the random hyprland logo / anime background
        disable_splash_rendering = true,
        enable_swallow           = false,
        swallow_regex            = "^(kitty|foot)$",
        vrr                      = 2, -- Adaptive Sync / VRR enabled for fullscreen games & applications
        focus_on_activate        = false, -- Prevent background apps from stealing focus
        on_focus_under_fullscreen = 2, -- Unfullscreen cleanly when focusing another window/dialog
        mouse_move_enables_dpms  = true,
        key_press_enables_dpms   = true,
    },
})

-- Animation Curves (Beziers)
hl.curve("easeOutSoft",   { type = "bezier", points = { {0.16, 0.9}, {0.23, 1.0} } })
hl.curve("easeInOutSoft", { type = "bezier", points = { {0.42, 0.0}, {0.58, 1.0} } })
hl.curve("linear",        { type = "bezier", points = { {0.0,  0.0}, {1.0,  1.0} } })

-- Animations Choreography
hl.animation({ leaf = "global",        enabled = true,  speed = 7,   bezier = "easeInOutSoft" })
hl.animation({ leaf = "border",        enabled = true,  speed = 4,   bezier = "easeOutSoft" })
hl.animation({ leaf = "windows",       enabled = true,  speed = 4,   bezier = "easeOutSoft" })
hl.animation({ leaf = "windowsIn",     enabled = true,  speed = 3.5, bezier = "easeOutSoft" })
hl.animation({ leaf = "windowsOut",    enabled = true,  speed = 3.2, bezier = "easeOutSoft" })
hl.animation({ leaf = "fadeIn",        enabled = true,  speed = 3,   bezier = "easeInOutSoft" })
hl.animation({ leaf = "fadeOut",       enabled = true,  speed = 3,   bezier = "easeInOutSoft" })
hl.animation({ leaf = "fade",          enabled = true,  speed = 3,   bezier = "easeInOutSoft" })
hl.animation({ leaf = "layers",        enabled = true,  speed = 3.2, bezier = "easeOutSoft" })
hl.animation({ leaf = "layersIn",      enabled = true,  speed = 3,   bezier = "easeOutSoft",  style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true,  speed = 3,   bezier = "easeOutSoft",  style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true,  speed = 3,   bezier = "easeInOutSoft" })
hl.animation({ leaf = "fadeLayersOut", enabled = true,  speed = 3,   bezier = "easeInOutSoft" })
hl.animation({ leaf = "workspaces",    enabled = true,  speed = 3.2, bezier = "easeInOutSoft", style = "fade" })
hl.animation({ leaf = "workspacesIn",  enabled = true,  speed = 3,   bezier = "easeInOutSoft", style = "fade" })
hl.animation({ leaf = "workspacesOut", enabled = true,  speed = 3,   bezier = "easeInOutSoft", style = "fade" })
hl.animation({ leaf = "zoomFactor",    enabled = false, speed = 7,   bezier = "easeOutSoft" })

-- dshell Layer Rules (Frosted glass blur on bar, panels, widgets)
hl.layer_rule({
    name         = "dshell-frosted-glass",
    match        = { namespace = "^(dshell-bar.*|dshell-attached-panel.*|dshell-panel.*|dshell-desktop-widget.*|dshell-osd.*|noctalia-bar.*|noctalia-attached-panel.*|noctalia-desktop-widget.*|noctalia-osd.*|quickshell.*)$" },
    blur         = true,
    ignore_alpha = 0.2,
})

-- Desktop Pet / Sprite Overlay Layer Rule (Zero blur box, zero animation distortion)
hl.layer_rule({
    name    = "desktop-pet-overlay",
    match   = { namespace = "^(desktop-pet.*|wpets.*|bongocat.*)$" },
    blur    = false,
    no_anim = true,
})
