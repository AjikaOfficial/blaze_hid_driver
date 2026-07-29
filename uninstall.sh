#!/usr/bin/env bash

set -euo pipefail

PREFIX="/usr/local/bin"
MODULE_NAME="blaze_hid"
MODULE_PATH="/lib/modules/$(uname -r)/extra/blaze_hid.ko"

STATE_DIR="/var/lib/hid-switcher"
STATE_FILE="$STATE_DIR/state"

APP_FILE="/usr/share/applications/hid-switcher.desktop"


if [[ $EUID -ne 0 ]]; then
    echo "Run this script as root."
    exit 1
fi


echo "Restoring HID devices..."

if [[ -f "$STATE_FILE" ]]; then

    while IFS='|' read -r HID_ID OLD_DRIVER; do

        [[ -z "$HID_ID" ]] && continue

        SYSDEV=$(grep -rl "$HID_ID" /sys/bus/hid/devices/*/uevent \
            | sed 's#/uevent##' \
            | head -n1)

        if [[ -z "$SYSDEV" ]]; then
            echo "Device $HID_ID no longer present"
            continue
        fi


        echo "Restoring $HID_ID -> $OLD_DRIVER"


        # unbind blaze if currently attached
        if [[ -e "$SYSDEV/driver" ]]; then
            CURRENT=$(basename "$(readlink "$SYSDEV/driver")")

            if [[ "$CURRENT" == "$MODULE_NAME" ]]; then
                echo "$SYSDEV" | \
                    tee "/sys/bus/hid/drivers/$MODULE_NAME/unbind" >/dev/null
            fi
        fi


        # rebind previous driver
        if [[ -e "/sys/bus/hid/drivers/$OLD_DRIVER/bind" ]]; then
            echo "$(basename "$SYSDEV")" \
                > "/sys/bus/hid/drivers/$OLD_DRIVER/bind"
        else
            echo "Driver $OLD_DRIVER unavailable"
        fi

    done < "$STATE_FILE"

else
    echo "No HID state found."
fi


echo
echo "Removing Blaze driver..."


if lsmod | grep -q "^$MODULE_NAME"; then
    rmmod "$MODULE_NAME" || true
fi


if [[ -f "$MODULE_PATH" ]]; then
    rm -f "$MODULE_PATH"
    depmod -a
fi


echo "Removing switcher..."

rm -f "$PREFIX/hid-switcher"


echo "Removing state..."

rm -rf "$STATE_DIR"


echo "Removing launcher..."

rm -f "$APP_FILE"


echo
echo "Blaze HID cleanup complete."