#!/bin/bash
# Dynamic USB Hotplug & Controller Tool for Windows 11 VM
# Supports CLI, Gamepads, Rofi, and Wofi interactive menus

VM_NAME="win11"

get_attached_ids() {
    virsh dumpxml "$VM_NAME" 2>/dev/null | awk '
        /<hostdev mode=.subsystem. type=.usb./ { in_hostdev=1; vid=""; pid="" }
        in_hostdev && /<vendor id=.0x[0-9a-fA-F]+/ {
            match($0, /id=.0x([0-9a-fA-F]+)/, v)
            vid=tolower(v[1])
        }
        in_hostdev && /<product id=.0x[0-9a-fA-F]+/ {
            match($0, /id=.0x([0-9a-fA-F]+)/, p)
            pid=tolower(p[1])
        }
        in_hostdev && /<\/hostdev>/ {
            if (vid != "" && pid != "") {
                printf "%04s:%04s\n", vid, pid
            }
            in_hostdev=0
        }
    ' | tr ' ' '0'
}

is_gamepad() {
    local desc="$1"
    local id="$2"
    if echo "$desc" | grep -qi -E "controller|gamepad|joystick|xbox|dualsense|dualshock|switch pro|8bitdo"; then
        return 0
    fi
    # Match known vendor IDs for controllers: 045e (Microsoft), 054c (Sony), 057e (Nintendo), 2dc8 (8BitDo)
    if echo "$id" | grep -qi -E "^(045e|054c|057e|2dc8):"; then
        return 0
    fi
    return 1
}

generate_xml() {
    local vid="$1"
    local pid="$2"
    cat <<EOF
<hostdev mode='subsystem' type='usb' managed='yes'>
  <source>
    <vendor id='0x${vid}'/>
    <product id='0x${pid}'/>
  </source>
</hostdev>
EOF
}

cmd_attach() {
    local dev="$1"
    local vid=$(echo "$dev" | cut -d':' -f1 | tr '[:upper:]' '[:lower:]')
    local pid=$(echo "$dev" | cut -d':' -f2 | tr '[:upper:]' '[:lower:]')
    local desc=$(lsusb -d "${vid}:${pid}" 2>/dev/null | sed -E 's/^Bus [0-9]+ Device [0-9]+: ID [0-9a-fA-F:]+ //')
    [ -z "$desc" ] && desc="${vid}:${pid}"

    local tmpfile=$(mktemp /tmp/usb-attach-XXXXXX.xml)
    generate_xml "$vid" "$pid" > "$tmpfile"

    if virsh attach-device "$VM_NAME" "$tmpfile" --live >/dev/null 2>&1; then
        notify-send -i input-gaming -a "Win11 VM" "USB Attached" "$desc ($vid:$pid) connected to Windows 11"
        echo "Attached $desc ($vid:$pid) to $VM_NAME"
    else
        notify-send -u critical -a "Win11 VM" "USB Attach Failed" "Could not attach $desc"
        echo "Failed to attach $vid:$pid" >&2
    fi
    rm -f "$tmpfile"
}

cmd_detach() {
    local dev="$1"
    local vid=$(echo "$dev" | cut -d':' -f1 | tr '[:upper:]' '[:lower:]')
    local pid=$(echo "$dev" | cut -d':' -f2 | tr '[:upper:]' '[:lower:]')
    local desc=$(lsusb -d "${vid}:${pid}" 2>/dev/null | sed -E 's/^Bus [0-9]+ Device [0-9]+: ID [0-9a-fA-F:]+ //')
    [ -z "$desc" ] && desc="${vid}:${pid}"

    local tmpfile=$(mktemp /tmp/usb-detach-XXXXXX.xml)
    generate_xml "$vid" "$pid" > "$tmpfile"

    if virsh detach-device "$VM_NAME" "$tmpfile" --live >/dev/null 2>&1; then
        notify-send -i input-gaming -a "Win11 VM" "USB Detached" "$desc ($vid:$pid) returned to Linux"
        echo "Detached $desc ($vid:$pid) from $VM_NAME"
    else
        notify-send -u critical -a "Win11 VM" "USB Detach Failed" "Could not detach $desc"
        echo "Failed to detach $vid:$pid" >&2
    fi
    rm -f "$tmpfile"
}

cmd_toggle() {
    local dev="$1"
    local attached=$(get_attached_ids)
    local vid=$(echo "$dev" | cut -d':' -f1 | tr '[:upper:]' '[:lower:]')
    local pid=$(echo "$dev" | cut -d':' -f2 | tr '[:upper:]' '[:lower:]')
    local target=$(printf "%04s:%04s" "$vid" "$pid" | tr ' ' '0')

    if echo "$attached" | grep -qi "^${target}$"; then
        cmd_detach "$target"
    else
        cmd_attach "$target"
    fi
}

cmd_gamepad() {
    local gp_id=""
    while IFS= read -r line; do
        dev_id=$(echo "$line" | grep -o -E '[0-9a-fA-F]{4}:[0-9a-fA-F]{4}')
        desc=$(echo "$line" | sed -E 's/^Bus [0-9]+ Device [0-9]+: ID [0-9a-fA-F:]+ //')
        if is_gamepad "$desc" "$dev_id"; then
            gp_id="$dev_id"
            break
        fi
    done < <(lsusb)

    if [ -n "$gp_id" ]; then
        cmd_toggle "$gp_id"
    else
        notify-send -a "Win11 VM" "Gamepad Passthrough" "No USB gamepad detected on host"
        echo "No gamepad detected" >&2
    fi
}

cmd_list() {
    local attached=$(get_attached_ids)
    echo "=== USB Devices & VM Passthrough Status ==="
    lsusb | while read -r line; do
        dev_id=$(echo "$line" | grep -o -E '[0-9a-fA-F]{4}:[0-9a-fA-F]{4}')
        desc=$(echo "$line" | sed -E 's/^Bus [0-9]+ Device [0-9]+: ID [0-9a-fA-F:]+ //')
        if [[ "$desc" =~ "root hub" ]]; then
            continue
        fi
        
        target=$(echo "$dev_id" | tr '[:upper:]' '[:lower:]')
        if echo "$attached" | grep -qi "^${target}$"; then
            status="[VM: ATTACHED]"
        else
            status="[HOST ONLY  ]"
        fi

        badge=""
        if is_gamepad "$desc" "$dev_id"; then
            badge=" [GAMEPAD]"
        fi

        printf "%-15s %s%s  (%s)\n" "$status" "$desc" "$badge" "$dev_id"
    done
}

cmd_menu() {
    local attached=$(get_attached_ids)
    local items=()

    while IFS= read -r line; do
        dev_id=$(echo "$line" | grep -o -E '[0-9a-fA-F]{4}:[0-9a-fA-F]{4}')
        desc=$(echo "$line" | sed -E 's/^Bus [0-9]+ Device [0-9]+: ID [0-9a-fA-F:]+ //')
        if [[ "$desc" =~ "root hub" ]]; then
            continue
        fi
        
        target=$(echo "$dev_id" | tr '[:upper:]' '[:lower:]')
        if echo "$attached" | grep -qi "^${target}$"; then
            icon="[VM Attached]"
        else
            icon="[Host Only]  "
        fi

        badge=""
        if is_gamepad "$desc" "$dev_id"; then
            badge=" [GAMEPAD]"
        fi

        items+=("${icon}${badge} ${desc} [${dev_id}]")
    done < <(lsusb)

    if [ ${#items[@]} -eq 0 ]; then
        notify-send -a "Win11 VM" "No USB devices found"
        exit 0
    fi

    local selected=""
    if command -v rofi >/dev/null 2>&1; then
        selected=$(printf "%s\n" "${items[@]}" | rofi -dmenu -i -p "Win11 USB Passthrough" -width 60)
    elif command -v wofi >/dev/null 2>&1; then
        selected=$(printf "%s\n" "${items[@]}" | wofi --dmenu --prompt "Win11 USB Passthrough")
    elif command -v fzf >/dev/null 2>&1; then
        selected=$(printf "%s\n" "${items[@]}" | fzf --prompt "Select USB device: ")
    fi

    [ -z "$selected" ] && exit 0

    local chosen_id=$(echo "$selected" | grep -o -E '\[[0-9a-fA-F]{4}:[0-9a-fA-F]{4}\]' | tr -d '[]')
    if [ -n "$chosen_id" ]; then
        cmd_toggle "$chosen_id"
    fi
}

case "$1" in
    attach)
        cmd_attach "$2"
        ;;
    detach)
        cmd_detach "$2"
        ;;
    toggle)
        cmd_toggle "$2"
        ;;
    gamepad)
        cmd_gamepad
        ;;
    list)
        cmd_list
        ;;
    menu|"")
        cmd_menu
        ;;
    *)
        echo "Usage: $0 {menu|list|gamepad|attach <vid:pid>|detach <vid:pid>|toggle <vid:pid>}"
        exit 1
        ;;
esac
