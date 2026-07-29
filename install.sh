#!/usr/bin/env bash

set -euo pipefail

PREFIX="/usr/local/bin"
MODULE_DIR="/lib/modules/$(uname -r)/extra"
STATE_DIR="/var/lib/hid-switcher"
APP_DIR="/usr/share/applications"

if [[ $EUID -ne 0 ]]; then
    echo "Run this installer as root."
    echo "Example:"
    echo "  sudo ./install.sh"
    exit 1
fi


echo "Installing Blaze HID Switcher..."


# -------------------------
# Check requirements
# -------------------------

if ! command -v depmod >/dev/null; then
    echo "depmod not found."
    exit 1
fi


if [[ -f blaze_hid.ko ]]; then
    echo "Using prebuilt module."
elif [[ -f blaze_hid.c && -f Makefile ]]; then
    echo "Source detected. Building module."
    make clean
    make
else
    echo "No driver source or compiled module found."
    exit 1
fi


if [[ ! -f hid-switcher ]]; then
    echo "Missing hid-switcher script."
    exit 1
fi


# -------------------------
# Install switcher
# -------------------------

echo "Installing switcher..."

install -Dm755 \
    hid-switcher \
    "$PREFIX/hid-switcher"

# -------------------------
# Build kernel module
# -------------------------

echo "Checking Blaze HID module..."

if [[ ! -f blaze_hid.ko ]]; then

    echo "blaze_hid.ko not found. Building..."

    if [[ ! -d "/lib/modules/$(uname -r)/build" ]]; then
        echo
        echo "Kernel headers not installed."
        echo
        echo "Install them with:"
        echo
        echo "  Arch:"
        echo "    sudo pacman -S linux-headers"
        echo
        echo "  Debian/Ubuntu:"
        echo "    sudo apt install linux-headers-\$(uname -r)"
        echo
        exit 1
    fi


    if ! command -v make >/dev/null; then
        echo "make not installed."
        exit 1
    fi


    make clean
    make


    if [[ ! -f blaze_hid.ko ]]; then
        echo
        echo "Build failed: blaze_hid.ko was not created."
        exit 1
    fi

else
    echo "Found existing blaze_hid.ko"
fi

# -------------------------
# Install kernel module
# -------------------------

echo "Installing Blaze HID module..."

mkdir -p "$MODULE_DIR"

install -Dm644 \
    blaze_hid.ko \
    "$MODULE_DIR/blaze_hid.ko"


depmod -a


# -------------------------
# State directory
# -------------------------

echo "Creating state directory..."

mkdir -p "$STATE_DIR"

chmod 755 "$STATE_DIR"


touch "$STATE_DIR/devices.conf"

chmod 644 "$STATE_DIR/devices.conf"


# -------------------------
# Load module
# -------------------------

echo "Loading module..."

modprobe blaze_hid || {
    echo "Warning: could not load blaze_hid."
    echo "You may need to reboot."
}


# -------------------------
# Desktop launcher
# -------------------------

echo "Creating application launcher..."


install -Dm644 /dev/stdin \
"$APP_DIR/hid-switcher.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=HID Driver Switcher
Comment=Switch PlayStation HID drivers
Exec=pkexec $PREFIX/hid-switcher
Icon=input-gaming
Terminal=true
Categories=Utility;Game;
EOF


echo
echo "Installation complete."
echo
echo "Run:"
echo
echo "  hid-switcher"
echo