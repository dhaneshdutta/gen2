#!/usr/bin/env bash
XML="/tmp/usb-mouse-toggle.xml"
cat << 'EOF' > "$XML"
<hostdev mode='subsystem' type='usb' managed='yes'>
  <source>
    <vendor id='0x1c4f'/>
    <product id='0x0048'/>
  </source>
</hostdev>
EOF

if virsh dumpxml win11 2>/dev/null | grep -q "0x1c4f"; then
    virsh detach-device win11 "$XML" --live >/dev/null 2>&1
    notify-send -t 1500 -a "VM Input" "Mouse -> Linux Host" "USB Mouse switched to Linux" 2>/dev/null || true
else
    virsh attach-device win11 "$XML" --live >/dev/null 2>&1
    notify-send -t 1500 -a "VM Input" "Mouse -> Windows VM" "USB Mouse switched to Windows VM" 2>/dev/null || true
fi
