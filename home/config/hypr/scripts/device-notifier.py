#!/usr/bin/env python3
"""
Device Hotplug Notifier for Hyprland / Wayland.
Monitors USB/Type-C and Bluetooth connect/disconnect events
and displays desktop notifications with clean device names and icons.
"""

import os
import sys
import time
import glob
import signal
import subprocess
import threading

def send_notification(title, message, icon="preferences-system-devices", urgency="normal"):
    """Send a desktop notification via notify-send."""
    try:
        subprocess.run([
            "notify-send",
            "-a", "Device Notifier",
            "-u", urgency,
            "-i", icon,
            title,
            message
        ], check=False)
    except Exception as e:
        print(f"Error sending notification: {e}", file=sys.stderr)

def get_device_name_and_icon(props):
    """Determine friendly display name and icon from udev properties."""
    vendor = props.get("ID_VENDOR_FROM_DATABASE") or props.get("ID_VENDOR", "").strip()
    model = props.get("ID_MODEL_FROM_DATABASE") or props.get("ID_MODEL", "").strip()
    
    if not model and not vendor:
        name = props.get("PRODUCT", "USB Device")
    else:
        model_clean = model.replace("_", " ").strip()
        vendor_clean = vendor.replace("_", " ").strip()
        
        # Don't repeat vendor if it's already in the model name or generic
        if (vendor_clean 
            and vendor_clean.lower() not in ["generic", "unknown"] 
            and vendor_clean.lower() not in model_clean.lower()):
            name = f"{vendor_clean} {model_clean}".strip()
        else:
            name = model_clean or vendor_clean or "USB Device"
            
    interfaces = props.get("ID_USB_INTERFACES", "")
    name_lower = name.lower()
    
    # Select appropriate Adwaita / Freedesktop icon
    if (":01" in interfaces 
        or "audio" in name_lower 
        or "headset" in name_lower 
        or "headphone" in name_lower 
        or "dac" in name_lower):
        icon = "audio-headphones"
    elif ":08" in interfaces or "storage" in name_lower or "flash" in name_lower:
        icon = "drive-removable-media"
    elif ":0e" in interfaces or "camera" in name_lower or "webcam" in name_lower:
        icon = "camera-web"
    elif "mouse" in name_lower:
        icon = "input-mouse"
    elif "keyboard" in name_lower:
        icon = "input-keyboard"
    elif ":03" in interfaces or "controller" in name_lower or "gamepad" in name_lower:
        icon = "input-gaming"
    else:
        icon = "preferences-system-devices"
        
    return name, icon

def parse_udev_info(devpath):
    """Run udevadm info to get full properties for a sysfs path."""
    try:
        res = subprocess.run(
            ["udevadm", "info", "-p", devpath],
            capture_output=True, text=True, check=True
        )
        props = {}
        for line in res.stdout.splitlines():
            if line.startswith("E: ") and "=" in line:
                k, v = line[3:].split("=", 1)
                props[k] = v
        return props
    except Exception:
        return {}

class USBMonitor:
    def __init__(self):
        self.devices = {}  # devpath -> (name, icon)
        self.lock = threading.Lock()
        self.proc = None
        self._initial_scan()

    def _initial_scan(self):
        """Pre-populate currently attached USB devices to avoid startup spam."""
        for p in glob.glob("/sys/bus/usb/devices/[0-9]*"):
            real_path = os.path.realpath(p)
            devpath = real_path.replace("/sys", "")
            props = parse_udev_info(devpath)
            
            # Only consider physical usb_device, ignore hubs
            if props.get("DEVTYPE") != "usb_device" or props.get("ID_VENDOR_ID") == "1d6b":
                continue
                
            name, icon = get_device_name_and_icon(props)
            self.devices[devpath] = (name, icon)
            print(f"[Init] Discovered existing USB device: {name} ({devpath})")

    def run(self):
        """Monitor udev events via udevadm monitor."""
        cmd = ["udevadm", "monitor", "--property", "--udev", "-s", "usb/usb_device"]
        self.proc = subprocess.Popen(
            cmd, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True
        )
        
        current_props = {}
        for line in self.proc.stdout:
            line = line.strip()
            if not line:
                if current_props:
                    self._handle_event(current_props)
                    current_props = {}
                continue
            if "=" in line:
                k, v = line.split("=", 1)
                current_props[k] = v
                
        if current_props:
            self._handle_event(current_props)

    def _handle_event(self, props):
        action = props.get("ACTION")
        devpath = props.get("DEVPATH")
        devtype = props.get("DEVTYPE")
        vendor_id = props.get("ID_VENDOR_ID")
        
        if devtype != "usb_device" or vendor_id == "1d6b" or not devpath:
            return

        with self.lock:
            if action in ("add", "bind"):
                if devpath not in self.devices:
                    # Give udev database a brief moment to settle properties if needed
                    full_props = parse_udev_info(devpath) or props
                    name, icon = get_device_name_and_icon(full_props)
                    self.devices[devpath] = (name, icon)
                    print(f"[Event] Connected: {name} ({devpath})")
                    send_notification("Device Connected", name, icon=icon)
                    if vendor_id == "10c4" and (full_props.get("ID_MODEL_ID") == "0005" or "0005" in devpath):
                        try:
                            res = subprocess.run(["virsh", "domstate", "win11"], capture_output=True, text=True)
                            if "running" in res.stdout:
                                subprocess.run(["virsh", "attach-device", "win11", "/home/dutta/.config/win11/mouse-attach.xml", "--live"], stderr=subprocess.DEVNULL)
                        except Exception:
                            pass
                    if vendor_id == "001f" or "AB13X" in name:
                        try:
                            subprocess.Popen(["/home/dutta/.local/bin/boost-headset-audio"])
                        except Exception:
                            pass
            elif action in ("remove", "unbind"):
                if devpath in self.devices:
                    name, icon = self.devices.pop(devpath)
                    print(f"[Event] Disconnected: {name} ({devpath})")
                    send_notification("Device Disconnected", name, icon=icon)

    def stop(self):
        if self.proc:
            try:
                self.proc.terminate()
            except Exception:
                pass

def start_bluetooth_monitor():
    """Monitor Bluetooth device connections using BlueZ D-Bus signals."""
    try:
        import dbus
        import dbus.mainloop.glib
        from gi.repository import GLib

        dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
        bus = dbus.SystemBus()

        known_bt_devices = {}  # path -> (name, icon)

        def get_device_props(path):
            try:
                dev_obj = bus.get_object("org.bluez", path)
                props_iface = dbus.Interface(dev_obj, "org.freedesktop.DBus.Properties")
                all_props = props_iface.GetAll("org.bluez.Device1")
                name = str(all_props.get("Alias") or all_props.get("Name") or "Bluetooth Device")
                icon = str(all_props.get("Icon") or "")
                if not icon:
                    if any(k in name.lower() for k in ["headphone", "headset", "earbud", "airpod", "buds", "wh-"]):
                        icon = "audio-headphones"
                    else:
                        icon = "bluetooth-active"
                return name, icon, bool(all_props.get("Connected", False))
            except Exception:
                return "Bluetooth Device", "bluetooth-active", False

        def on_properties_changed(interface, changed, invalidated, path):
            if interface == "org.bluez.Device1" and "Connected" in changed:
                is_connected = bool(changed["Connected"])
                name, icon, _ = get_device_props(path)
                
                if is_connected:
                    known_bt_devices[path] = (name, icon)
                    print(f"[Bluetooth] Connected: {name}")
                    send_notification("Bluetooth Connected", name, icon=icon)
                else:
                    cached_name, cached_icon = known_bt_devices.pop(path, (name, icon))
                    print(f"[Bluetooth] Disconnected: {cached_name}")
                    send_notification("Bluetooth Disconnected", cached_name, icon="bluetooth-disabled")

        bus.add_signal_receiver(
            on_properties_changed,
            bus_name="org.bluez",
            signal_name="PropertiesChanged",
            path_keyword="path"
        )
        print("[Init] Bluetooth monitor listening on D-Bus...")
        loop = GLib.MainLoop()
        loop.run()
    except Exception as e:
        print(f"[Bluetooth] Could not initialize Bluetooth monitoring: {e}", file=sys.stderr)

def main():
    usb_mon = USBMonitor()

    # Start Bluetooth monitor in a daemon thread
    bt_thread = threading.Thread(target=start_bluetooth_monitor, daemon=True)
    bt_thread.start()

    def handle_signal(sig, frame):
        print("\nStopping device notifier...")
        usb_mon.stop()
        sys.exit(0)

    signal.signal(signal.SIGINT, handle_signal)
    signal.signal(signal.SIGTERM, handle_signal)

    try:
        usb_mon.run()
    except Exception as e:
        print(f"Monitor error: {e}", file=sys.stderr)
    finally:
        usb_mon.stop()

if __name__ == "__main__":
    main()
