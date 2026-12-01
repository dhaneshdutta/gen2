#!/usr/bin/env bash
set -e

echo "==> Configuring Libinput Quirk for Goodix GXTP5100 (27C6:01E0)..."

# Ensure /etc/libinput directory exists
mkdir -p /etc/libinput

# Write local-overrides.quirks
cat << 'QUIRK' > /etc/libinput/local-overrides.quirks
# Quirk for Lenovo Goodix GXTP5100 Haptic Pressure Touchpad
[Goodix Haptic Touchpad (27C6:01E0)]
MatchName=*GXTP5100*
MatchBus=i2c
MatchVendor=0x27C6
MatchProduct=0x01E0
MatchUdevType=touchpad
AttrInputProp=+INPUT_PROP_PRESSUREPAD
QUIRK

chmod 644 /etc/libinput/local-overrides.quirks

echo "==> Validating libinput quirk on touchpad device..."
libinput quirks list /dev/input/event6 || true

echo "==> Adding kernel module parameter for ideapad_laptop touchpad control..."
mkdir -p /etc/modprobe.d
cat << 'MOD' > /etc/modprobe.d/ideapad.conf
options ideapad_laptop touchpad_ctrl_via_ec=1
MOD

echo "==> Reloading udev..."
udevadm control --reload 2>/dev/null || true
udevadm trigger --action=change /sys/class/input/event6 2>/dev/null || true

echo ""
echo "Successfully applied touchpad quirks!"
echo "If cursor movement is still paused, press Fn + F10 (or F10) once to toggle hardware EC state."
