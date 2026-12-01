#!/bin/bash
# GPU Passthrough Status Diagnostic Script

echo "=== GPU STATUS CHECK ==="
echo "--- PCI Device Drivers ---"
lspci -nnk -d 10de:28e0 -d 10de:22be

echo ""
echo "--- Processes holding /dev/dri/card1 or /dev/nvidia* ---"
HOLDERS=$(lsof /dev/dri/card1 /dev/nvidia* 2>/dev/null | grep -v "COMMAND")
if [ -z "$HOLDERS" ]; then
    echo "[OK] No processes are holding the NVIDIA GPU! Ready for VM launch."
else
    echo "[WARNING] Processes still holding GPU:"
    echo "$HOLDERS"
fi

echo ""
echo "--- Looking Glass Shared Memory ---"
ls -la /dev/shm/looking-glass 2>/dev/null || echo "[MISSING] /dev/shm/looking-glass"

echo ""
echo "--- VM Domain Status ---"
virsh domstate win11 2>/dev/null || virsh list --all
