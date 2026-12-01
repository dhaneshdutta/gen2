-- =============================================================================
-- INPUT CONFIGURATION
-- =============================================================================
-- See https://wiki.hypr.land/Configuring/Basics/Variables/#input

hl.config({
    input = {
        kb_layout  = "us",
        kb_variant = "",
        kb_model   = "",
        kb_options = "",
        kb_rules   = "",

        follow_mouse = 1,
        sensitivity  = 0, -- -1.0 - 1.0, 0 means no modification.

        touchpad = {
            natural_scroll          = true,
            disable_while_typing    = false,
            tap_to_click            = true,
            tap_and_drag            = true,
            middle_button_emulation = true,
        },
    },
})

-- Touch gestures
hl.gesture({
    fingers   = 3,
    direction = "horizontal",
    action    = "workspace",
})

-- Specific touchpad device override
hl.device({
    name                    = "gxtp5100:00-27c6:01e0-touchpad",
    enabled                 = true,
    natural_scroll          = true,
    tap_to_click            = true,
    tap_and_drag            = true,
    middle_button_emulation = true,
})
