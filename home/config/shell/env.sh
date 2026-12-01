# =============================================================================
# ~/.config/shell/env.sh
# Shared environment for zsh & bash — single source of truth.
# Sourced by both rc files. Secrets live in ~/.config/secrets.env (chmod 600).
# GUI-session env still lives in ~/.config/hypr/env.lua (wayland) + ~/.xinitrc (x11).
# =============================================================================

# --- Dupe-safe PATH helpers -----------------------------------------------
path_add() { case ":$PATH:" in *":$1:"*) ;; *) [ -d "$1" ] && export PATH="$1:$PATH" ;; esac }
path_add_end() { case ":$PATH:" in *":$1:"*) ;; *) [ -d "$1" ] && export PATH="$PATH:$1" ;; esac }

path_add "$HOME/.local/bin"
path_add "$HOME/.pixi/bin"
path_add_end "$HOME/.foundry/bin"
path_add_end "/opt/flutter/bin"

# --- Android SDK -----------------------------------------------------------
export ANDROID_HOME="$HOME/.config/Android/Sdk"
export ANDROID_SDK_ROOT="$HOME/.config/Android/Sdk"
path_add_end "$ANDROID_HOME/cmdline-tools/latest/bin"
path_add_end "$ANDROID_HOME/platform-tools"
path_add_end "$ANDROID_HOME/emulator"
export CHROME_EXECUTABLE="$HOME/.local/bin/helium"

# --- Defaults ---------------------------------------------------------------
export BROWSER="helium"
export EDITOR="zed --wait"
export VISUAL="zed --wait"
export LLAMA_ARG_MODEL_DIR="$HOME/.models/llm"
export CLASSPATH=".:/usr/share/java-libs/sqlite-jdbc-3.51.0.0.jar"

# --- Wine / Esync file descriptor limit -------------------------------------
ulimit -n 1048576 2>/dev/null || ulimit -n 524288 2>/dev/null

# --- GNOME Keyring SSH agent (only when not already set) --------------------
if [ -z "$SSH_AUTH_SOCK" ]; then
  _keyring_sock=$(ls -t "${XDG_CACHE_HOME:-$HOME/.cache}"/keyring-*/ssh 2>/dev/null | head -n1)
  if [ -n "$_keyring_sock" ] && [ -S "$_keyring_sock" ]; then
    export SSH_AUTH_SOCK="$_keyring_sock"
  fi
  unset _keyring_sock
fi

# --- REA analysis engines ----------------------------------------------------
export GHIDRA_INSTALL_DIR="$HOME/tools/ghidra_12.1.4_PUBLIC"
export REA_JADX_MCP_JAR="$HOME/.local/share/rea/jadx/jadx-headless-mcp-0.7.1-all.jar"
export REA_APKTOOL_COMMAND="$HOME/.local/share/rea/apktool/apktool"

# --- Secrets (last — may override anything above) ---------------------------
[ -r "$HOME/.config/secrets.env" ] && . "$HOME/.config/secrets.env"
