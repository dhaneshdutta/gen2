-- =============================================================================
-- MONITORS
-- =============================================================================
-- See https://wiki.hypr.land/Configuring/Basics/Monitors/
-- Native 8-bit pipeline matches the panel's physical depth and avoids driver-level truncation banding

hl.monitor({
    output   = "eDP-1",
    mode     = "preferred",
    position = "auto",
    scale    = 1,
})

-- Fallback for any connected external displays
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = 1,
})
