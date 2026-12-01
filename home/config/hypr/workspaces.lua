-- =============================================================================
-- WINDOW AND WORKSPACE RULES
-- =============================================================================
-- See https://wiki.hypr.land/Configuring/Basics/Window-Rules/
-- and https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/

-- -----------------------------------------------------------------------------
-- 1. Layout Stability, XWayland & Global Floating Sanity
-- -----------------------------------------------------------------------------
hl.window_rule({
    name           = "suppress-maximize",
    match          = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name     = "fix-xwayland-drags",
    match    = {
        xwayland = true,
        class    = "^$",
        title    = "^$",
    },
    no_focus = true,
})

hl.window_rule({
    name         = "idle-inhibit-fullscreen",
    match        = { class = ".*" },
    idle_inhibit = "fullscreen",
})

-- Automatically center any window that opens in floating mode and clamp max size
-- (excludes Picture-in-Picture and desktop pet/mascot overlays so they keep custom coordinates)
hl.window_rule({
    name     = "global-floating-center",
    match    = {
        float = true,
        class = "^(?!(?i)(codex|.*pet.*|.*overlay.*|.*mascot.*|wpets.*|openpets.*|shimeji.*|oneko.*|vpet.*|bongocat.*|desktop-puppet.*)).*$",
        title = "^(?!(?i)(Picture-in-Picture|desktop-pet.*|Codex Pet.*|Pet Surface.*|.*overlay.*)).*$",
    },
    center   = true,
    max_size = "1680 940",
})

-- Desktop Pets & Transparent Character Overlays (Codex Pet, desktop-pet, wpets, OpenPets, Shimeji, etc.)
-- Eliminates rectangular blur, drop shadow, border, and dimming so ONLY the character sprite renders
hl.window_rule({
    name             = "desktop-pets-and-overlays",
    match            = {
        class = "^(?i)(.*pet.*|.*mascot.*|wpets.*|openpets.*|shimeji.*|oneko.*|vpet.*|bongocat.*|desktop-puppet.*|dev\\.noctalia\\.desktoppet.*)$",
    },
    float            = true,
    pin              = true,
    no_blur          = true,
    no_shadow        = true,
    no_dim           = true,
    border_size      = 0,
    no_anim          = true,
    no_initial_focus = true,
})

hl.window_rule({
    name             = "codex-pet-surface-overlay",
    match            = {
        title = "^(?i)(Codex Pet.*|Pet Surface.*|desktop-pet.*)$",
    },
    float            = true,
    pin              = true,
    no_blur          = true,
    no_shadow        = true,
    no_dim           = true,
    border_size      = 0,
    no_anim          = true,
    no_initial_focus = true,
})

-- Automatically float and center all toolkit modal dialogs
hl.window_rule({
    name   = "global-modal-dialogs",
    match  = { modal = true },
    float  = true,
    center = true,
})

-- -----------------------------------------------------------------------------
-- 2. File Pickers, Portals & Save/Open Dialogs (Centered & Properly Sized)
-- -----------------------------------------------------------------------------
hl.window_rule({
    name   = "float-xdg-portals",
    match  = { class = "^(?i)(xdg-desktop-portal-gtk|xdg-desktop-portal-gnome|xdg-desktop-portal-hyprland|org\\.freedesktop\\.impl\\.portal\\..*)$" },
    float  = true,
    center = true,
    size   = "1050 680",
})

hl.window_rule({
    name   = "float-file-pickers",
    match  = { title = "^(?i)(Open File|Save File|Save As|Save Image|Open Folder|Select a Folder|Select a File|Choose Files|File Upload|Enter name of file to save to.*|Library)$" },
    float  = true,
    center = true,
    size   = "1050 680",
})

-- Thunar / File Manager sub-dialogs (Progress, Rename, Replace confirmation, Properties)
hl.window_rule({
    name   = "float-file-operations",
    match  = { title = "^(?i)(File Operation Progress|Confirm to replace files|Rename.*|Create New Folder|Create Document|Extracting files|Copying files|Moving files|Properties|Preferences)$" },
    float  = true,
    center = true,
})

-- -----------------------------------------------------------------------------
-- 3. System Utilities, Control Panels & Small Apps (Float + Center + Intended Size)
-- -----------------------------------------------------------------------------
hl.window_rule({
    name   = "float-control-panels",
    match  = { class = "^(?i)(pavucontrol|org\\.pulseaudio\\.pavucontrol|nm-connection-editor|blueman-manager|blueman-assistant|blueman-services|blueman-sendto|nwg-look|lxappearance|qt5ct|qt6ct|kvantummanager|arandr|wdisplays|nwg-displays)$" },
    float  = true,
    center = true,
    size   = "920 620",
})

hl.window_rule({
    name   = "float-small-utilities",
    match  = { class = "^(?i)(file-roller|org\\.gnome\\.FileRoller|xarchiver|engrampa|ark|gnome-calculator|org\\.gnome\\.Calculator|galculator|qalculate-gtk|zenity|yad|kdialog|xev)$" },
    float  = true,
    center = true,
})

hl.window_rule({
    name         = "float-auth-prompts",
    match        = { class = "^(?i)(polkit-gnome-authentication-agent-1|lxqt-policykit-agent|gcr-prompter|pinentry.*)$" },
    float        = true,
    center       = true,
    stay_focused = true,
})

-- -----------------------------------------------------------------------------
-- 4. Steam, Lutris & Gaming Subwindows / Popups
-- -----------------------------------------------------------------------------
hl.window_rule({
    name   = "float-steam-dialogs",
    match  = {
        class = "^(?i)(steam)$",
        title = "^(?i)(Friends List|Steam - Settings|Settings|Steam - News|Steam - Self Updater|CD key|Screenshot Uploader|Steam Guard|Steam - Update News|Properties|Music Player|Servers|Mini Mode|Sign in to Steam)$",
    },
    float  = true,
    center = true,
})

hl.window_rule({
    name   = "float-lutris-dialogs",
    match  = {
        class = "^(?i)(lutris|net\\.lutris\\.Lutris)$",
        title = "^(?i)(Configure.*|Preferences|Add game.*|Installing.*|Wine.*)$",
    },
    float  = true,
    center = true,
})

-- -----------------------------------------------------------------------------
-- 5. Media Viewers & Picture-in-Picture
-- -----------------------------------------------------------------------------
hl.window_rule({
    name              = "picture-in-picture",
    match             = { title = "^(Picture-in-Picture|Picture in picture)$" },
    float             = true,
    pin               = true,
    keep_aspect_ratio = true,
    size              = "480 270",
    move              = "100%-w-24 100%-h-24",
    opaque            = true,
    no_blur           = true,
    no_dim            = true,
})

hl.window_rule({
    name    = "telegram-media-viewer",
    match   = {
        class = "^(org\\.telegram\\.desktop)$",
        title = "^(Media viewer)$",
    },
    float   = true,
    center  = true,
    opaque  = true,
    no_blur = true,
    no_dim  = true,
})

-- -----------------------------------------------------------------------------
-- 6. Browser & Media Player Exemptions (Solid color, zero blur/dim for videos)
-- -----------------------------------------------------------------------------
hl.window_rule({
    name    = "solid-browsers",
    match   = { class = "^(?i)(firefox|librewolf|chromium|brave-browser|helium|zen|zen-browser)$" },
    opaque  = true,
    no_blur = true,
    no_dim  = true,
})

hl.window_rule({
    name    = "solid-players",
    match   = { class = "^(?i)(mpv|vlc|nsxiv|feh|imv)$" },
    opaque  = true,
    no_blur = true,
    no_dim  = true,
})

hl.window_rule({
    name    = "solid-jellyfin-class",
    match   = { class = "^(?i)(.*jellyfin.*)$" },
    opaque  = true,
    no_blur = true,
    no_dim  = true,
})

hl.window_rule({
    name    = "solid-jellyfin-title",
    match   = { title = "^(?i)(.*jellyfin.*)$" },
    opaque  = true,
    no_blur = true,
    no_dim  = true,
})

-- -----------------------------------------------------------------------------
-- 7. Looking Glass & Windows 11 VM: Fullscreen, Solid, Zero Latency
-- -----------------------------------------------------------------------------
hl.window_rule({
    name       = "looking-glass-gaming",
    match      = { class = "^(?i)(looking-glass-client|spicy)$" },
    fullscreen = true,
    opaque     = true,
    no_blur    = true,
    no_dim     = true,
    immediate  = true, -- Zero-latency direct scanout tearing
})

-- -----------------------------------------------------------------------------
-- 8. Scratchpads (special:term & special:magic)
-- -----------------------------------------------------------------------------
hl.window_rule({
    name   = "special-workspace-floating",
    match  = { workspace = "s[true]" },
    float  = true,
    center = true,
    size   = "1200 720",
})

hl.window_rule({
    name      = "dropdown-terminal-style",
    match     = { title = "^(dropdown-terminal)$" },
    workspace = "special:term",
    float     = true,
    center    = true,
    size      = "1200 720",
})

-- -----------------------------------------------------------------------------
-- 9. ROS 2 / Robotics Simulation windows directly to workspace 5
-- -----------------------------------------------------------------------------
hl.window_rule({
    name      = "ros-rviz-class",
    match     = { class = "^(?i)(.*rviz.*)$" },
    workspace = 5,
})

hl.window_rule({
    name      = "ros-gz-class",
    match     = { class = "^(?i)(.*gz.*)$" },
    workspace = 5,
})

hl.window_rule({
    name      = "ros-gazebo-class",
    match     = { class = "^(?i)(.*gazebo.*)$" },
    workspace = 5,
})

hl.window_rule({
    name      = "ros-rviz-title",
    match     = { title = "^(?i)(.*rviz.*)$" },
    workspace = 5,
})

hl.window_rule({
    name      = "ros-gazebo-title",
    match     = { title = "^(?i)(.*gazebo.*)$" },
    workspace = 5,
})

-- -----------------------------------------------------------------------------
-- 10. Console Deck, YouTube TV & Emulators (Fullscreen, Opaque, Zero Latency)
-- -----------------------------------------------------------------------------
hl.window_rule({
    name       = "console-deck-tv",
    match      = { class = "^(?i)(console-deck|youtube-tv)$" },
    fullscreen = true,
    opaque     = true,
    no_blur    = true,
    no_dim     = true,
    immediate  = true,
})

hl.window_rule({
    name         = "emulators-console",
    match        = { class = "^(?i)(pcsx2-qt|rpcs3)$" },
    opaque       = true,
    no_blur      = true,
    no_dim       = true,
    immediate    = true,
    idle_inhibit = "always",
})

