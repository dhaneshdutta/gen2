#!/usr/bin/env bash
# =============================================================================
# NCMPCPP ALBUM ART & NOW PLAYING DISPLAY
# Renders cover art and playback details in the right pane of the split
# =============================================================================

COVER_PATH="/tmp/album_cover.png"
COVER_SCRIPT="${HOME}/.config/ncmpcpp/cover.sh"

LAST_COLS=""
LAST_LINES=""
LAST_SONG=""

# Hide cursor on start, restore on exit
trap 'tput cnorm; exit 0' INT TERM EXIT
tput civis

center_text() {
    local text="$1"
    local width="$2"
    local raw_len
    # Strip ANSI escape sequences for length calculation
    raw_len=$(printf "%b" "$text" | sed 's/\x1b\[[0-9;]*m//g' | wc -m)
    local pad=$(( (width - raw_len) / 2 ))
    if [ "$pad" -gt 0 ]; then
        printf "%*s%b\033[K\n" "$pad" "" "$text"
    else
        printf "%b\033[K\n" "$text"
    fi
}

draw_screen() {
    local cols lines img_h img_w
    cols=$(tput cols 2>/dev/null || echo 40)
    lines=$(tput lines 2>/dev/null || echo 24)

    # Fetch current song info from MPD
    local current_file
    current_file="$(mpc current -f "%file%" 2>/dev/null || true)"
    
    if [ -z "$current_file" ]; then
        printf "\033[2J\033[H"
        echo ""
        center_text "\033[90mNo song playing\033[0m" "$cols"
        return
    fi

    local title artist album elapsed total percent
    title="$(mpc current -f "%title%" 2>/dev/null || true)"
    artist="$(mpc current -f "%artist%" 2>/dev/null || true)"
    album="$(mpc current -f "%album%" 2>/dev/null || true)"

    # Fallback to file name if tags are empty
    if [ -z "$title" ]; then
        title="$(basename "$current_file" 2>/dev/null || echo "Unknown Track")"
    fi
    [ -z "$artist" ] && artist="Unknown Artist"
    [ -z "$album" ] && album="Unknown Album"

    # Parse progress from mpc status if available
    local mpc_status
    mpc_status="$(mpc status 2>/dev/null || true)"
    elapsed="$(echo "$mpc_status" | grep -oE '[0-9]+:[0-9]+/[0-9]+:[0-9]+' | cut -d'/' -f1 || echo "0:00")"
    total="$(echo "$mpc_status" | grep -oE '[0-9]+:[0-9]+/[0-9]+:[0-9]+' | cut -d'/' -f2 || echo "0:00")"
    percent="$(echo "$mpc_status" | grep -oE '\([0-9]+%\)' | tr -d '(%)' || echo "0")"

    # Make sure cover art exists
    if [ ! -f "$COVER_PATH" ] && [ -x "$COVER_SCRIPT" ]; then
        "$COVER_SCRIPT" >/dev/null 2>&1 || true
    fi

    # Redraw screen buffer without black flicker
    local current_song_key="${title}-${artist}-${album}"
    if [ "$cols" != "$LAST_COLS" ] || [ "$lines" != "$LAST_LINES" ] || [ "$current_song_key" != "$LAST_SONG" ]; then
        printf "\033[2J\033[H"
        LAST_COLS="$cols"
        LAST_LINES="$lines"
        LAST_SONG="$current_song_key"
    else
        printf "\033[H"
    fi

    # Trigger color sync if song changed
    if [ "$current_song_key" != "$LAST_SONG" ]; then
        if [ -f "$COVER_PATH" ]; then
            python3 "${HOME}/.config/cava/sync_colors.py" "$COVER_PATH" >/dev/null 2>&1 &
        fi
    fi

    # Responsive scale calculations:
    # Monospace cells in vhalf are 1x2 (width = 2 * height for 1:1 square)
    # Metadata (empty line, title, artist, album, bar, time) = 6 lines
    local reserved_h=6

    local avail_h=$(( lines - reserved_h - 1 ))
    [ "$avail_h" -lt 6 ] && avail_h=6
    local avail_w=$(( cols - 4 ))
    [ "$avail_w" -lt 12 ] && avail_w=12

    # In Iosevka Nerd Font (size 18), character cells have a 3.36:1 height:width ratio.
    # To render a true 1:1 physical square with half-blocks (2 pixels vertical per cell),
    # target_w must be 3.36 * target_h columns.
    local max_h_for_w=$(( avail_w * 100 / 336 ))
    local target_h=$avail_h
    [ "$target_h" -gt "$max_h_for_w" ] && target_h=$max_h_for_w

    # Enlarge album art: scale up to 18 rows max, min 8 rows
    if [ "$target_h" -gt 18 ]; then
        target_h=18
    elif [ "$target_h" -lt 8 ]; then
        target_h=8
    fi
    # Use 3.36 multiplier for a physically accurate 1:1 square
    local target_w=$(( target_h * 336 / 100 ))
    [ "$target_w" -gt "$avail_w" ] && target_w=$avail_w

    # Vertical centering & positioning:
    # Drag down so artwork sits lower down in the section as requested
    local total_content_h=$(( target_h + reserved_h ))
    local remaining_space=$(( lines - total_content_h ))
    local top_pad=0
    if [ "$remaining_space" -gt 0 ]; then
        # Bias padding downward: push album art section down
        top_pad=$(( (remaining_space / 2) + 1 ))
        [ "$top_pad" -ge "$remaining_space" ] && top_pad=$(( remaining_space - 1 ))
        [ "$top_pad" -lt 0 ] && top_pad=0
    fi
    if [ "$top_pad" -gt 0 ]; then
        for ((p=0; p<top_pad; p++)); do echo ""; done
    fi

    # Horizontal centering indent for album art
    local h_pad=$(( (cols - target_w) / 2 ))
    local pad_spaces=""
    if [ "$h_pad" -gt 0 ]; then
        pad_spaces="$(printf "%*s" "$h_pad" "")"
    fi

    # Draw album cover using fast native half-block renderer (falls back to chafa)
    if [ -f "$COVER_PATH" ]; then
        if [ -x "${HOME}/.config/ncmpcpp/render_cover.py" ]; then
            python3 "${HOME}/.config/ncmpcpp/render_cover.py" "$COVER_PATH" "$target_w" "$target_h" "$pad_spaces" 2>/dev/null || true
        else
            chafa --format=symbols --symbols=vhalf --size="${target_w}x${target_h}" "$COVER_PATH" 2>/dev/null | sed "s/^/${pad_spaces}/"
        fi
    else
        # Placeholder box when no album art exists
        echo ""
        center_text "\033[90m[ No Album Art ]\033[0m" "$cols"
        echo ""
    fi

    # Draw Metadata & Progress Bar
    echo ""
    center_text "\033[1;37m${title}\033[0m" "$cols"
    center_text "\033[36m${artist}\033[0m" "$cols"
    center_text "\033[35m${album}\033[0m" "$cols"

    # Responsive progress bar matching album art width
    local bar_w=$target_w
    [ "$bar_w" -lt 16 ] && bar_w=16
    local filled=$(( bar_w * percent / 100 ))
    local empty=$(( bar_w - filled ))
    local bar=""
    local i
    for ((i=0; i<filled; i++)); do bar="${bar}─"; done
    bar="${bar}╼"
    for ((i=1; i<empty; i++)); do bar="${bar}─"; done

    center_text "\033[33m${bar}\033[0m" "$cols"
    if [ -n "$elapsed" ] && [ -n "$total" ]; then
        center_text "\033[90m${elapsed} / ${total}\033[0m" "$cols"
    fi
}

if [ "${1:-}" = "--once" ]; then
    draw_screen
    exit 0
fi

while true; do
    draw_screen
    if [ -t 0 ] && read -t 1 -n 1 -r key 2>/dev/null; then
        case "$key" in
            q|Q) tmux kill-session 2>/dev/null; exit 0 ;;
            p|P|" ") mpc toggle >/dev/null 2>&1 ;;
            ">"|n) mpc next >/dev/null 2>&1 ;;
            "<"|N) mpc prev >/dev/null 2>&1 ;;
            2|$'\t'|m|M) tmux select-window -t 1 2>/dev/null ;;
            1) tmux select-window -t 0 2>/dev/null ;;
        esac
    else
        sleep 1
    fi
done
