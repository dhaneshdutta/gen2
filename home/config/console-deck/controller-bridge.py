#!/usr/bin/env python3
"""
Controller Bridge Daemon for Hyprland & Noctalia (dshell)
Provides seamless 10-foot controller navigation across:
1. Console Deck (native dshell 10-foot Big Picture dashboard via direct IPC)
2. YouTube TV & Web Media apps (Leanback TV interface via Wayland virtual keyboard)
3. Global desktop controls (Guide button / Xbox button / Start+Select to toggle Console Deck)
Uses evdev for direct zero-latency gamepad polling and dshell Unix domain socket for instant IPC.
"""

import os
import sys
import time
import json
import signal
import select
import socket
import subprocess
from pathlib import Path

# Deadzone for analog sticks (range -32768 to 32767)
ANALOG_DEADZONE = 14000
REPEAT_DELAY = 0.28  # Initial delay before repeat (seconds)
REPEAT_INTERVAL = 0.12  # Interval between repeats when holding

try:
    import evdev
    from evdev import ecodes
except ImportError:
    print("Error: python-evdev is required for controller-bridge.", file=sys.stderr)
    sys.exit(1)

HOME = os.getenv("HOME", "/home/dutta")
LOG_FILE = f"{HOME}/.config/console-deck/bridge.log"

def log(msg: str):
    timestamp = time.strftime("%Y-%m-%d %H:%M:%S")
    try:
        with open(LOG_FILE, "a") as f:
            f.write(f"[{timestamp}] {msg}\n")
    except Exception:
        pass

def get_socket_path():
    runtime = os.getenv("XDG_RUNTIME_DIR", "/run/user/1000")
    display = os.getenv("WAYLAND_DISPLAY", "wayland-1")
    default_p = f"{runtime}/dshell-{display}.sock"
    if os.path.exists(default_p):
        return default_p
    socks = sorted(Path(runtime).glob("dshell-*.sock"))
    if socks:
        return str(socks[0])
    return default_p

def is_console_deck_open():
    """Query Noctalia (dshell) socket to check if Console Deck panel is active."""
    sock_path = get_socket_path()
    try:
        with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as s:
            s.settimeout(0.08)
            s.connect(sock_path)
            s.sendall(b"/tmp\x1estatus")
            s.shutdown(socket.SHUT_WR)
            resp = s.recv(2048).decode("utf-8")
            data = json.loads(resp)
            return data.get("panelOpen") is True and data.get("activePanelId") == "custom/console:deck"
    except Exception:
        return False

def send_deck_ipc(event: str):
    """Directly dispatch an IPC event to custom/console:deck with 0ms latency."""
    sock_path = get_socket_path()
    try:
        with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as s:
            s.settimeout(0.08)
            s.connect(sock_path)
            cmd = f"/tmp\x1eplugin custom/console:deck all {event}"
            s.sendall(cmd.encode("utf-8"))
            s.shutdown(socket.SHUT_WR)
            resp = s.recv(1024)
            return True
    except Exception as e:
        log(f"Error sending deck IPC {event}: {e}")
        return False

def get_active_window():
    """Retrieve currently focused window class and title from Hyprland."""
    try:
        out = subprocess.check_output(["hyprctl", "activewindow", "-j"], stderr=subprocess.DEVNULL)
        data = json.loads(out)
        return (data.get("class") or "").lower(), (data.get("title") or "").lower()
    except Exception:
        return "", ""

def send_key(key: str):
    """Dispatch keystroke into active Wayland window using wtype."""
    try:
        subprocess.run(["wtype", "-k", key], check=False, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except Exception as e:
        log(f"Error sending key {key}: {e}")

def close_active_window():
    """Close active window cleanly via Hyprland dispatcher."""
    try:
        subprocess.run(["hyprctl", "dispatch", "killactive"], check=False, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except Exception as e:
        log(f"Error closing window: {e}")

def toggle_console_deck():
    """Toggle the native Console Deck dashboard."""
    try:
        subprocess.Popen([f"{HOME}/.local/bin/console-deck", "toggle"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except Exception as e:
        log(f"Error toggling console deck: {e}")

def open_console_deck():
    """Open the native Console Deck dashboard."""
    try:
        subprocess.Popen([f"{HOME}/.local/bin/console-deck", "open"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except Exception as e:
        log(f"Error opening console deck: {e}")

def find_gamepad():
    """
    Find a true gamepad/controller device.
    Strictly ignores laptop keyboard hotkeys (e.g. Ideapad extra buttons) and touchpads.
    Requires genuine gamepad buttons (BTN_A/BTN_SOUTH/BTN_GAMEPAD) and analog axes.
    """
    try:
        for path in evdev.list_devices():
            dev = evdev.InputDevice(path)
            name_lower = dev.name.lower()
            
            # Explicit blacklist of non-gamepad devices
            if any(b in name_lower for b in ["ideapad", "touchpad", "keyboard", "mouse", "headphone", "microphone"]):
                continue

            caps = dev.capabilities()
            if ecodes.EV_KEY not in caps or ecodes.EV_ABS not in caps:
                continue

            keys = caps[ecodes.EV_KEY]
            gamepad_buttons = [
                ecodes.BTN_SOUTH,  # BTN_A
                ecodes.BTN_EAST,   # BTN_B
                ecodes.BTN_GAMEPAD,
                ecodes.BTN_JOYSTICK,
            ]

            if any(b in keys for b in gamepad_buttons):
                return dev
    except Exception as e:
        log(f"Error scanning for gamepad: {e}")
    return None

class GamepadState:
    def __init__(self):
        self.dpad_x = 0
        self.dpad_y = 0
        self.stick_x = 0
        self.stick_y = 0
        self.btn_start = False
        self.btn_select = False
        self.last_dir = None
        self.last_dir_time = 0
        self.repeat_active = False

def process_events(device):
    state = GamepadState()
    log(f"Attached to controller: {device.name} ({device.path})")

    TV_WINDOW_CLASSES = ["youtube-tv", "helium-tv", "twitch-tv", "jellyfin-tv"]

    last_poll_time = 0
    cached_is_deck = False
    cached_is_tv = False

    while True:
        try:
            r, _, _ = select.select([device.fd], [], [], 0.04)
            now = time.time()

            # Refresh mode context every 100ms
            if now - last_poll_time >= 0.10:
                last_poll_time = now
                cached_is_deck = is_console_deck_open()
                w_class, w_title = get_active_window()
                cached_is_tv = any(c in w_class for c in TV_WINDOW_CLASSES) or ("youtube" in w_title and "helium" in w_class)

            # Handle held directional repeat
            if (cached_is_tv or cached_is_deck) and state.last_dir:
                elapsed = now - state.last_dir_time
                if not state.repeat_active and elapsed >= REPEAT_DELAY:
                    state.repeat_active = True
                    state.last_dir_time = now
                    if cached_is_deck:
                        send_deck_ipc("next" if state.last_dir in ("Right", "Down") else "prev")
                    else:
                        send_key(state.last_dir)
                elif state.repeat_active and elapsed >= REPEAT_INTERVAL:
                    state.last_dir_time = now
                    if cached_is_deck:
                        send_deck_ipc("next" if state.last_dir in ("Right", "Down") else "prev")
                    else:
                        send_key(state.last_dir)

            if not r:
                continue

            for event in device.read():
                # EV_KEY: Buttons
                if event.type == ecodes.EV_KEY:
                    code = event.code
                    val = event.value  # 1 = press, 0 = release

                    # Track Start & Select for emergency combo exit
                    if code == ecodes.BTN_START:
                        state.btn_start = (val == 1)
                    elif code == ecodes.BTN_SELECT:
                        state.btn_select = (val == 1)

                    # Guide / Xbox Button OR Start+Select combo
                    if (code == ecodes.BTN_MODE and val == 1) or (state.btn_start and state.btn_select):
                        log("Guide button / Exit combo triggered")
                        if cached_is_tv:
                            close_active_window()
                            time.sleep(0.2)
                            open_console_deck()
                        else:
                            toggle_console_deck()
                        continue

                    # Instant state refresh on button press if previously idle
                    if val == 1 and not cached_is_deck:
                        cached_is_deck = is_console_deck_open()

                    # MODE 1: Console Deck is active (Use instant direct IPC)
                    if cached_is_deck and val == 1:
                        if code in (ecodes.BTN_A, ecodes.BTN_SOUTH, ecodes.BTN_X, ecodes.BTN_NORTH):
                            send_deck_ipc("launch")
                        elif code in (ecodes.BTN_B, ecodes.BTN_EAST):
                            send_deck_ipc("close")
                        elif code in (ecodes.BTN_TL, getattr(ecodes, "BTN_DPAD_LEFT", 546), getattr(ecodes, "BTN_DPAD_UP", 544)):
                            send_deck_ipc("prev")
                        elif code in (ecodes.BTN_TR, getattr(ecodes, "BTN_DPAD_RIGHT", 547), getattr(ecodes, "BTN_DPAD_DOWN", 545)):
                            send_deck_ipc("next")

                    # MODE 2: YouTube TV Leanback mode (Use virtual keyboard keys)
                    elif cached_is_tv and val == 1:
                        if code in (ecodes.BTN_A, ecodes.BTN_SOUTH):
                            send_key("Return")
                        elif code in (ecodes.BTN_B, ecodes.BTN_EAST):
                            send_key("Escape")
                        elif code in (ecodes.BTN_X, ecodes.BTN_NORTH):
                            send_key("space")
                        elif code in (ecodes.BTN_Y, ecodes.BTN_WEST):
                            send_key("slash")
                        elif code == ecodes.BTN_TL:
                            send_key("Left")
                        elif code == ecodes.BTN_TR:
                            send_key("Right")
                        elif code == ecodes.BTN_THUMBL:
                            send_key("m")
                        elif code == ecodes.BTN_THUMBR:
                            send_key("f")

                # EV_ABS: D-Pad and Analog Sticks
                elif event.type == ecodes.EV_ABS:
                    # Instant state refresh if needed
                    if not cached_is_deck and not cached_is_tv:
                        cached_is_deck = is_console_deck_open()

                    if not (cached_is_tv or cached_is_deck):
                        continue

                    code = event.code
                    val = event.value
                    new_dir = None

                    # D-Pad Horizontal (ABS_HAT0X)
                    if code == ecodes.ABS_HAT0X:
                        state.dpad_x = val
                        if val == -1: new_dir = "Left"
                        elif val == 1: new_dir = "Right"

                    # D-Pad Vertical (ABS_HAT0Y)
                    elif code == ecodes.ABS_HAT0Y:
                        state.dpad_y = val
                        if val == -1: new_dir = "Up"
                        elif val == 1: new_dir = "Down"

                    # Left Analog Stick X (ABS_X)
                    elif code == ecodes.ABS_X:
                        if val < -ANALOG_DEADZONE:
                            if state.stick_x >= 0: new_dir = "Left"
                            state.stick_x = -1
                        elif val > ANALOG_DEADZONE:
                            if state.stick_x <= 0: new_dir = "Right"
                            state.stick_x = 1
                        else:
                            state.stick_x = 0

                    # Left Analog Stick Y (ABS_Y)
                    elif code == ecodes.ABS_Y:
                        if val < -ANALOG_DEADZONE:
                            if state.stick_y >= 0: new_dir = "Up"
                            state.stick_y = -1
                        elif val > ANALOG_DEADZONE:
                            if state.stick_y <= 0: new_dir = "Down"
                            state.stick_y = 1
                        else:
                            state.stick_y = 0

                    if new_dir:
                        state.last_dir = new_dir
                        state.last_dir_time = now
                        state.repeat_active = False
                        if cached_is_deck:
                            send_deck_ipc("next" if new_dir in ("Right", "Down") else "prev")
                        else:
                            send_key(new_dir)
                    elif state.dpad_x == 0 and state.dpad_y == 0 and state.stick_x == 0 and state.stick_y == 0:
                        state.last_dir = None
                        state.repeat_active = False

        except OSError:
            log("Controller disconnected.")
            break
        except Exception as e:
            log(f"Loop error: {e}")
            time.sleep(0.5)

def main():
    log("Controller Bridge Daemon starting...")
    last_not_found_log = 0
    while True:
        dev = find_gamepad()
        if dev:
            try:
                process_events(dev)
            except Exception as e:
                log(f"Bridge session error: {e}")
        else:
            now = time.time()
            if now - last_not_found_log >= 30:
                log("Scanning for connected controller...")
                last_not_found_log = now
        time.sleep(1)

if __name__ == "__main__":
    main()
