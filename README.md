# Blaze HID Driver

## Overview

The Blaze HID Driver is a custom Linux kernel driver for the Blaze TwinShock PS1/PS2 arcade stick when connected through a USB adapter that identifies itself as a Sony PlayStation 3 controller.

The primary goal of this driver is to expose the controller as a digital arcade stick rather than a standard DualShock controller. The Blaze TwinShock controller itself reports its joystick and button inputs as both digital controls and analog stick movements, causing games and emulators to detect unwanted analog stick input. This driver removes those unnecessary analog mappings and presents the controller in a format that is better suited for arcade games and emulators.

**Current Status**

This project is still under development.

Although the driver successfully removes the unwanted analog stick mappings at the HID level, it is **not yet fully SDL-compliant**. SDL applications (including MAME, RetroArch, Steam Input, and many modern games) may not detect the controller correctly.

Until SDL compatibility is completed, the recommended workaround is to use `interception-tools` and `uinput` to create a filtered virtual device.

---

# Features

* Custom HID driver for Blaze TwinShock PS1/PS2 USB adapters
* Removes duplicated analog stick mappings
* Presents the controller as a traditional joystick
* Switchable with the stock `hid_sony` driver
* Open-source and easily customizable

---

# Dependencies

## Build Dependencies

* Linux kernel headers
* GNU Make
* GCC


## Runtime Dependencies

Only required if using the temporary SDL workaround.

* interception-tools
* uinput

Ensure the `uinput` kernel module is loaded:

```bash
sudo modprobe uinput
```

---

# Installation
## Install Script
Make the install script executable:

```bash
chmod +x install.sh
```

Run the install script
```bash
./install.sh
```

## Build from source
Clone the repository:

```bash
git clone https://github.com/AjikaOfficial/blaze_hid_driver.git
cd blaze-hid
```

Build the driver:

```bash
make
```

Load the module:

```bash
sudo insmod blaze_hid.ko
```

or, after installing:

```bash
sudo modprobe blaze_hid
```

If using the included driver switcher:

```bash
sudo hid-switcher
```

The switcher can toggle between the stock Sony driver and the Blaze driver without rebooting.

---

# SDL Workaround

Until SDL compatibility is implemented, use a virtual input device created with `interception-tools`.

### 1. Find the controller event device

List all input devices:

```bash
cat /proc/bus/input/devices
```

Locate the section for:

```
Sony PLAYSTATION(R)3 Controller
```

Then note the corresponding event device, for example:

```
Handlers=eventXX jsY
```

The event device is:

```
/dev/input/eventXX
```

You can also list available event devices with:

```bash
ls -l /dev/input/by-id/
```

or test devices using:

```bash
sudo evtest
```

---

### 2. Start the virtual device

Replace `eventXX` with the correct event number.

```bash
sudo intercept -g /dev/input/eventXX | sudo uinput -d /dev/input/eventXX
```

Applications should use the newly-created virtual controller instead of the original device.

---

# Uninstallation
## Uninstall Script
Make the uninstall script executable:

```bash
chmod +x uninstall.sh
```

Run the uninstall script
```bash
./uninstall.sh
```

## Manual uninstallation
Unload the driver:

```bash
sudo rmmod blaze_hid
```

or

```bash
sudo modprobe -r blaze_hid
```

If the driver was installed under `/lib/modules`:

```bash
sudo rm /lib/modules/$(uname -r)/extra/blaze_hid.ko
sudo depmod -a
```

If using the driver switcher, simply switch back to the stock Sony driver:

```bash
sudo hid-switcher
```

and select **hid_sony**.

---

# Known Issues

* SDL compatibility is incomplete.
* Only tested with the Blaze TwinShock PS1/PS2 arcade stick using a USB adapter that identifies as a Sony PlayStation 3 controller.
* Additional USB adapters may require descriptor modifications.

---

# Future Plans

* Full SDL compatibility
* Automatic virtual device creation
* Improved descriptor cleanup
* Support for additional PS1/PS2 USB adapters
* Packaging for common Linux distributions
