#!/bin/bash
# Smart Windows 11 VM Launcher for Hyprland and X11 (dwm)

export PATH="$HOME/.local/bin:$PATH"

# Ensure host-guest services are running
if [ -x /home/dutta/.config/win11/samba/manage-smb.sh ]; then
    /home/dutta/.config/win11/samba/manage-smb.sh start >/dev/null 2>&1
fi

if ! pgrep -f "hypr-vm-bridge.py" >/dev/null 2>&1; then
    /home/dutta/.config/win11/hypr-vm-bridge.py >/dev/null 2>&1 &
fi

GPU_DRIVER=$(basename $(readlink /sys/bus/pci/devices/0000:01:00.0/driver 2>/dev/null) 2>/dev/null)

if [ "$GPU_DRIVER" = "vfio-pci" ]; then
    # In VFIO passthrough mode:
    # Ensure VM is defined with full GPU passthrough + Looking Glass IVSHMEM
    virsh define /home/dutta/.config/win11/win11-gpu.xml >/dev/null 2>&1
    
    STATE=$(virsh domstate win11 2>/dev/null)
    if [ "$STATE" != "running" ]; then
        virsh start win11
    fi
    
    # Wait for QEMU IVSHMEM and Windows display driver to initialize
    sleep 2
    if [ -x /home/dutta/.local/bin/looking-glass-client ]; then
        exec /home/dutta/.local/bin/looking-glass-client
    else
        exec looking-glass-client
    fi
else
    # In standard Linux mode (NVIDIA driver active on host):
    # Ensure VM is defined with safe VirtIO display
    virsh define /home/dutta/.config/win11/win11-clean.xml >/dev/null 2>&1
    
    STATE=$(virsh domstate win11 2>/dev/null)
    if [ "$STATE" != "running" ]; then
        virsh start win11
    fi
    
    sleep 2
    SPICE_URI=$(virsh domdisplay win11 2>/dev/null)
    if [ -n "$SPICE_URI" ] && command -v spicy >/dev/null 2>&1; then
        exec spicy -f --uri="$SPICE_URI"
    else
        exec virt-manager --connect qemu:///system --show-domain-console win11
    fi
fi
