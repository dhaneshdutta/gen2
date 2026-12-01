#!/usr/bin/env bash
# Live Album Cover & Song Details Viewer for ncmpcpp
set -euo pipefail

COVER_PATH="/tmp/album_cover.png"
LAST_MOD=""

clear
echo "Waiting for music playback..."

while true; do
    if [ -f "$COVER_PATH" ]; then
        CURRENT_MOD="$(stat -c %Y "$COVER_PATH" 2>/dev/null || echo "")"
        if [ "$CURRENT_MOD" != "$LAST_MOD" ]; then
            LAST_MOD="$CURRENT_MOD"
            clear
            # Display cover using chafa auto-detecting terminal graphics (kitty/sixel/symbols)
            chafa --size "$(tput cols)x$(( $(tput lines) - 4 ))" "$COVER_PATH" 2>/dev/null || true
            echo ""
            mpc current -f "%title% - %artist% (%album%)" 2>/dev/null || true
        fi
    fi
    sleep 1
done
