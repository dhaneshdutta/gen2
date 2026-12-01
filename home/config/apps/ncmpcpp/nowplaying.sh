#!/usr/bin/env bash
# =============================================================================
# NCMPCPP & NOW PLAYING SPLIT LAUNCHER
# Window 0 (Now Playing): Synced Lyrics on the Left, Album Art & Status on Right
# Window 1 (Library): Full ncmpcpp Media Library for browsing & shuffling
# =============================================================================

set -e

# Ensure MPD and mpd-mpris are active
pgrep -x mpd >/dev/null || mpd ~/.config/mpd/mpd.conf >/dev/null 2>&1 || true
pgrep -x mpd-mpris >/dev/null || setsid -f mpd-mpris -no-instance </dev/null >/dev/null 2>&1 || true

SESSION="ncmpcpp_$$"

cleanup() {
    tmux kill-session -t "$SESSION" 2>/dev/null || true
}
trap cleanup EXIT INT TERM

# 1. Window 0: Now Playing (Left: Synced Lyrics, Right: Album Art)
tmux new-session -d -s "$SESSION" -n "NowPlaying" "python3 ${HOME}/.config/ncmpcpp/lyrics.py"

# Configure clean aesthetic: no status bar, subtle divider borders, mouse support
tmux set -t "$SESSION" status off
tmux set -t "$SESSION" mouse on
tmux set -t "$SESSION" pane-border-style "fg=#303030"
tmux set -t "$SESSION" pane-active-border-style "fg=#505050"
tmux set -t "$SESSION" allow-passthrough on

# Split Window 0 right column (38% width) running album art viewer
tmux split-window -h -t "$SESSION:0" -p 38 "bash ${HOME}/.config/ncmpcpp/art.sh"

# Split bottom-right (5 rows) running audio visualizer (cava)
tmux split-window -v -t "$SESSION:0.1" -l 5 "bash ${HOME}/.config/ncmpcpp/vis.sh"

# Select left pane (lyrics) so user has immediate keyboard focus
tmux select-pane -t "$SESSION:0.0"

# 2. Window 1: ncmpcpp Media Library (for browsing & shuffling artist discography)
tmux new-window -t "$SESSION:1" -n "Library" "/usr/bin/ncmpcpp"

# 3. Global hotkeys to seamlessly switch between Now Playing and Library
tmux bind-key -n F1 select-window -t 0 2>/dev/null || true
tmux bind-key -n F2 select-window -t 1 2>/dev/null || true
tmux bind-key -n M-1 select-window -t 0 2>/dev/null || true
tmux bind-key -n M-2 select-window -t 1 2>/dev/null || true

# Start focused on Window 0 (Now Playing)
tmux select-window -t "$SESSION:0"

# Attach to session in foreground
tmux attach-session -t "$SESSION"
