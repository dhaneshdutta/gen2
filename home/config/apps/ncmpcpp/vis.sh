#!/usr/bin/env bash
# =============================================================================
# Visualizer Wrapper for ncmpcpp Split
# Runs cava with ncmpcpp theme, exits cleanly
# =============================================================================

cava -p "${HOME}/.config/cava/ncmpcpp_cava.conf" 2>/dev/null || true
tmux kill-session 2>/dev/null || true
