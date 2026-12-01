#!/bin/bash
# Passive GPU Power Status Monitor (Does not wake up the GPU)

GPU_PCI="0000:01:00.0"
AUDIO_PCI="0000:01:00.1"

echo "=============================================="
echo "         NVIDIA GPU POWER STATUS              "
echo "=============================================="

POWER_STATE=$(cat /sys/bus/pci/devices/$GPU_PCI/power_state 2>/dev/null || echo "Unknown")
RUNTIME_STATUS=$(cat /sys/bus/pci/devices/$GPU_PCI/power/runtime_status 2>/dev/null || echo "Unknown")
CONTROL=$(cat /sys/bus/pci/devices/$GPU_PCI/power/control 2>/dev/null || echo "Unknown")

echo "PCI Device:         $GPU_PCI (RTX 4060 Mobile)"
echo "Power State:        $POWER_STATE"
echo "Runtime Status:     $RUNTIME_STATUS"
echo "Power Management:   $CONTROL"

echo ""
if [ "$POWER_STATE" = "D3cold" ] || [ "$RUNTIME_STATUS" = "suspended" ]; then
    echo ">> STATE: ASLEEP (D3cold / 0 Watts) <<"
    echo ">> The NVIDIA GPU is completely powered down to save battery."
else
    echo ">> STATE: AWAKE ($POWER_STATE) <<"
    echo ">> Checking if any processes are currently using NVIDIA:"
    HOLDERS=$(lsof /dev/nvidia* 2>/dev/null | grep -v "COMMAND")
    if [ -n "$HOLDERS" ]; then
        echo "$HOLDERS"
    else
        echo "   (No direct processes found; GPU will sleep shortly if idle)"
    fi
fi

echo "=============================================="
echo "Tip: Run any game or heavy app on NVIDIA with:"
echo "     prime-run <command>"
echo "=============================================="
