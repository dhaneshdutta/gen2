#!/usr/bin/env python3
"""
VM Workspace Bridge Daemon (Hyprland & DWM / X11)
Listens on 127.0.0.1:50505 for commands from the Windows VM (via QEMU gateway 10.0.2.2).
Dynamically detects whether Hyprland (Wayland) or dwm (X11) is active and executes
the corresponding workspace/tag switching commands.
"""

import socket
import subprocess
import sys
import os
import time
import signal
import ctypes

HOST = "127.0.0.1"
PORT = 50505
PID_FILE = "/home/dutta/.config/win11/bridge.pid"
LOG_FILE = "/home/dutta/.config/win11/bridge.log"

CURRENT_DWM_TAG = 1

# X11 Keysyms
XK_Alt_L = 0xFFE9
XK_Tab   = 0xFF09

def log(msg: str):
    timestamp = time.strftime("%Y-%m-%d %H:%M:%S")
    line = f"[{timestamp}] {msg}\n"
    try:
        with open(LOG_FILE, "a") as f:
            f.write(line)
    except Exception:
        pass

def cleanup(*args):
    try:
        if os.path.exists(PID_FILE):
            with open(PID_FILE, "r") as f:
                saved_pid = int(f.read().strip())
            if saved_pid == os.getpid():
                os.remove(PID_FILE)
    except Exception:
        pass
    sys.exit(0)

signal.signal(signal.SIGTERM, cleanup)
signal.signal(signal.SIGINT, cleanup)

def detect_wm() -> str:
    uid = os.getuid()
    # 1. Process lookup for current user
    try:
        res = subprocess.run(["pgrep", "-u", str(uid), "-x", "Hyprland"], capture_output=True)
        if res.returncode == 0:
            return "hyprland"
    except Exception:
        pass

    try:
        res = subprocess.run(["pgrep", "-u", str(uid), "-x", "dwm"], capture_output=True)
        if res.returncode == 0:
            return "dwm"
    except Exception:
        pass

    # 2. XDG_CURRENT_DESKTOP check
    desktop = os.environ.get("XDG_CURRENT_DESKTOP", "").lower()
    if "hyprland" in desktop:
        return "hyprland"
    if "dwm" in desktop:
        return "dwm"

    # 3. Socket / Runtime dir detection
    runtime_dir = os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{uid}")
    hypr_dir = os.path.join(runtime_dir, "hypr")
    if os.path.isdir(hypr_dir):
        sigs = [d for d in os.listdir(hypr_dir) if os.path.isdir(os.path.join(hypr_dir, d)) and "_" in d]
        if sigs:
            return "hyprland"

    # 4. X11 socket fallback
    if os.path.exists("/tmp/.X11-unix/X0") or os.environ.get("DISPLAY"):
        return "dwm"

    return "hyprland"

def get_hypr_env():
    env = os.environ.copy()
    uid = os.getuid()
    if "XDG_RUNTIME_DIR" not in env:
        env["XDG_RUNTIME_DIR"] = f"/run/user/{uid}"

    # Auto-detect newest HYPRLAND_INSTANCE_SIGNATURE
    hypr_dir = os.path.join(env["XDG_RUNTIME_DIR"], "hypr")
    if os.path.isdir(hypr_dir):
        sigs = [d for d in os.listdir(hypr_dir) if os.path.isdir(os.path.join(hypr_dir, d)) and "_" in d]
        if sigs:
            sigs.sort(key=lambda s: os.path.getmtime(os.path.join(hypr_dir, s)))
            env["HYPRLAND_INSTANCE_SIGNATURE"] = sigs[-1]

    if "WAYLAND_DISPLAY" not in env:
        for w in ("wayland-1", "wayland-0"):
            if os.path.exists(os.path.join(env["XDG_RUNTIME_DIR"], w)):
                env["WAYLAND_DISPLAY"] = w
                break
    return env

def send_x11_keys(keysyms: list) -> bool:
    try:
        x11 = ctypes.CDLL("libX11.so.6")
        xtst = ctypes.CDLL("libXtst.so.6")
    except Exception as e:
        log(f"Failed to load X11 libraries: {e}")
        return False

    x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
    x11.XOpenDisplay.restype = ctypes.c_void_p
    x11.XCloseDisplay.argtypes = [ctypes.c_void_p]
    x11.XCloseDisplay.restype = ctypes.c_int
    x11.XFlush.argtypes = [ctypes.c_void_p]
    x11.XFlush.restype = ctypes.c_int
    x11.XKeysymToKeycode.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
    x11.XKeysymToKeycode.restype = ctypes.c_uint8
    xtst.XTestFakeKeyEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint, ctypes.c_int, ctypes.c_ulong]
    xtst.XTestFakeKeyEvent.restype = ctypes.c_int

    disp_str = os.environ.get("DISPLAY", ":0")
    if not disp_str:
        disp_str = ":0"

    # Ensure XAUTHORITY is configured
    if "XAUTHORITY" not in os.environ:
        user_xauth = os.path.expanduser("~/.Xauthority")
        if os.path.exists(user_xauth):
            os.environ["XAUTHORITY"] = user_xauth

    dpy = x11.XOpenDisplay(disp_str.encode())
    if not dpy:
        log(f"Failed to open X display '{disp_str}'")
        return False

    try:
        keycodes = []
        for ks in keysyms:
            kc = x11.XKeysymToKeycode(dpy, ks)
            if kc == 0:
                log(f"Could not resolve keycode for keysym {hex(ks)}")
                return False
            keycodes.append(kc)

        # Press keys in order
        for kc in keycodes:
            xtst.XTestFakeKeyEvent(dpy, kc, 1, 0)

        # Release keys in reverse order
        for kc in reversed(keycodes):
            xtst.XTestFakeKeyEvent(dpy, kc, 0, 0)

        x11.XFlush(dpy)
        return True
    except Exception as e:
        log(f"Error during XTestFakeKeyEvent: {e}")
        return False
    finally:
        x11.XCloseDisplay(dpy)

def get_dwm_current_desktop() -> int:
    try:
        out = subprocess.check_output(["xprop", "-root", "_NET_CURRENT_DESKTOP"], text=True)
        if "=" in out:
            return int(out.split("=")[1].strip())
    except Exception:
        pass
    return 0

def dwm_switch_tag(tag_num: int) -> bool:
    global CURRENT_DWM_TAG
    if 1 <= tag_num <= 9:
        CURRENT_DWM_TAG = tag_num
        desktop_idx = tag_num - 1
        # Primary: native EWMH message via wmctrl (not blocked by keyboard grab)
        res = subprocess.run(["wmctrl", "-s", str(desktop_idx)], capture_output=True)
        # Secondary fallback: XTest fake key event
        ks_num = 0x0030 + tag_num
        send_x11_keys([XK_Alt_L, ks_num])
        log(f"dwm: switched to tag {tag_num} (desktop {desktop_idx}) -> {'ok' if res.returncode == 0 else 'fallback'}")
        return True
    return False

def dwm_toggle_tag() -> bool:
    res = subprocess.run(["wmctrl", "-s", "99"], capture_output=True)
    send_x11_keys([XK_Alt_L, XK_Tab])
    log("dwm: toggled previous tag -> ok")
    return True

def dwm_next_tag() -> bool:
    cur = get_dwm_current_desktop()
    next_tag = ((cur + 1) % 9) + 1
    return dwm_switch_tag(next_tag)

def dwm_prev_tag() -> bool:
    cur = get_dwm_current_desktop()
    prev_tag = 9 if cur <= 0 else cur
    return dwm_switch_tag(prev_tag)

def dwm_switch_to_linux() -> bool:
    cur = get_dwm_current_desktop()
    log(f"dwm: current desktop is {cur + 1}")
    if cur == 8:  # Currently on Tag 9 (Windows VM)
        return dwm_switch_tag(1)  # Switch to Tag 1 (Linux)
    elif cur == 0:  # Currently on Tag 1
        return dwm_toggle_tag()
    else:
        return dwm_switch_tag(1)

def hypr_get_active_workspace() -> int:
    env = get_hypr_env()
    try:
        out = subprocess.check_output(["hyprctl", "activeworkspace", "-j"], env=env, text=True)
        import json
        data = json.loads(out)
        return int(data.get("id", 1))
    except Exception as e:
        log(f"Error getting active workspace: {e}")
        return 1

def hypr_dispatch(target) -> bool:
    env = get_hypr_env()
    # Hyprland 0.56+ with Lua config requires hl.dsp.focus dispatcher syntax
    if isinstance(target, int) or (isinstance(target, str) and target.isdigit()):
        lua_dsp = f"hl.dsp.focus({{ workspace = {target} }})"
    else:
        lua_dsp = f"hl.dsp.focus({{ workspace = '{target}' }})"

    res = subprocess.run(["hyprctl", "dispatch", lua_dsp], env=env, capture_output=True, text=True)
    if res.returncode == 0 and "ok" in res.stdout:
        log(f"hyprctl dispatch {lua_dsp} -> ok")
        return True

    # Fallback to hyprctl eval if direct Lua dispatch fails
    eval_expr = f"hl.dispatch({lua_dsp})"
    res_eval = subprocess.run(["hyprctl", "eval", eval_expr], env=env, capture_output=True, text=True)
    log(f"hyprctl eval {eval_expr} -> {res_eval.stdout.strip()}")
    return res_eval.returncode == 0

def hypr_switch_to_linux() -> bool:
    cur = hypr_get_active_workspace()
    log(f"hyprland: current workspace is {cur}")
    if cur == 1:
        # Already on Linux workspace 1 -> toggle to previous workspace
        return hypr_dispatch("previous")
    else:
        # Switch to Linux workspace 1
        return hypr_dispatch(1)

def handle_command(cmd: str):
    cmd = cmd.strip()
    wm = detect_wm()
    log(f"Received command: '{cmd}' | Active WM: {wm}")

    if wm == "hyprland":
        if cmd in ("workspace_next", "next"):
            hypr_dispatch("+1")
        elif cmd in ("workspace_prev", "prev"):
            hypr_dispatch("-1")
        elif cmd in ("toggle", "workspace_toggle", "previous"):
            hypr_dispatch("previous")
        elif cmd.startswith("workspace "):
            target = cmd.split(" ", 1)[1].strip()
            try:
                target_num = int(target)
                hypr_dispatch(target_num)
            except ValueError:
                hypr_dispatch(target)
        else:
            # Default "workspace" (Switch to Linux shortcut)
            hypr_switch_to_linux()

    elif wm == "dwm":
        if cmd in ("workspace_next", "next"):
            dwm_next_tag()
        elif cmd in ("workspace_prev", "prev"):
            dwm_prev_tag()
        elif cmd in ("toggle", "workspace_toggle", "previous"):
            dwm_toggle_tag()
        elif cmd.startswith("workspace "):
            target = cmd.split(" ", 1)[1].strip()
            try:
                tag_num = int(target)
                dwm_switch_tag(tag_num)
            except ValueError:
                dwm_switch_to_linux()
        else:
            # Default "workspace" (Switch to Linux shortcut)
            dwm_switch_to_linux()
    else:
        log(f"Unsupported or unrecognized WM: {wm}")

def daemonize():
    if os.path.exists(PID_FILE):
        try:
            with open(PID_FILE, "r") as f:
                old_pid = int(f.read().strip())
            os.kill(old_pid, 0)
            log(f"Bridge already running with PID {old_pid}")
            sys.exit(0)
        except (ProcessLookupError, ValueError):
            pass

    if os.fork() > 0:
        sys.exit(0)
    os.setsid()
    if os.fork() > 0:
        sys.exit(0)

    with open(PID_FILE, "w") as f:
        f.write(str(os.getpid()))

def run_server():
    wm = detect_wm()
    log(f"VM Workspace Bridge started (PID: {os.getpid()}) on {HOST}:{PORT} [Active WM: {wm}]")
    s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    try:
        s.bind((HOST, PORT))
    except OSError as e:
        log(f"Error binding to {HOST}:{PORT}: {e}")
        sys.exit(1)

    s.listen(5)
    log("Listening for incoming connections from Windows VM...")

    while True:
        try:
            conn, addr = s.accept()
            with conn:
                data = conn.recv(1024)
                if data:
                    cmd = data.decode("utf-8", errors="replace")
                    handle_command(cmd)
                    conn.sendall(b"OK\n")
        except Exception as e:
            log(f"Connection exception: {e}")
            time.sleep(0.1)

if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "--foreground":
        run_server()
    else:
        daemonize()
        run_server()
