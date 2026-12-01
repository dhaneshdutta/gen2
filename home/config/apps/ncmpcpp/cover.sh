#!/usr/bin/env bash
set -euo pipefail

MUSIC_DIR="${HOME}/music"
COVER_PATH="/tmp/album_cover.png"

# Fetch currently playing file from MPD
CURRENT_SONG="$(mpc current -f "%file%" 2>/dev/null || true)"
if [ -z "$CURRENT_SONG" ]; then
    exit 0
fi

FULL_PATH="${MUSIC_DIR}/${CURRENT_SONG}"
SONG_DIR="$(dirname "${FULL_PATH}")"

# 1. Search for image file in song directory
FOUND_IMAGE=""
for name in cover.jpg cover.png folder.jpg folder.png front.jpg front.png; do
    if [ -f "${SONG_DIR}/${name}" ]; then
        FOUND_IMAGE="${SONG_DIR}/${name}"
        break
    fi
done

if [ -z "$FOUND_IMAGE" ]; then
    for img in "${SONG_DIR}"/*.jpg "${SONG_DIR}"/*.png; do
        if [ -f "$img" ]; then
            FOUND_IMAGE="$img"
            break
        fi
    done
fi

if [ -n "$FOUND_IMAGE" ]; then
    cp -f "$FOUND_IMAGE" "$COVER_PATH"
else
    # 2. Extract embedded album art from audio file via ffmpeg
    ffmpeg -y -i "$FULL_PATH" -an -vcodec png "$COVER_PATH" >/dev/null 2>&1 || rm -f "$COVER_PATH"
fi

# Sync CAVA visualizer color gradient to match the album art
if [ -f "$COVER_PATH" ]; then
    python3 "${HOME}/.config/cava/sync_colors.py" "$COVER_PATH" >/dev/null 2>&1 &
fi

# Touch timestamp for local viewers if needed (no system notification)
touch /tmp/ncmpcpp_cover_updated

