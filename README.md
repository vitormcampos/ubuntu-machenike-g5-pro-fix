# Machenike G5 Pro — Linux Fix

> Forces **XInput (Xbox 360 Controller)** mode on the Machenike G5 Pro wireless gamepad.
> Fixes the **HOME button**, **rumble/vibration**, and **gyroscope** on Linux.

## The Problem

The Machenike G5 Pro is a multi-mode controller (Switch, Xbox 360, Android/HID).
On Linux, it falls back to **HID/DInput fallback mode** (`2345:e02e`)
because the USB descriptors for the other modes are malformed and rejected by the kernel.

This causes:

| Symptom | Cause |
|---|---|
| HOME button does nothing in Steam | Controller is in DInput, not XInput |
| No vibration/rumble | `xpad` driver is not bound to the device |
| Gyroscope unavailable | Missing driver support in fallback mode |

## How It Works

The script applies a 5-step fix:

```
Controller connects
  → tries Switch mode (057e:2009)
  → kernel accepts it (USB quirks :i)
  → udev unbinds HID interface
  → controller re-enumerates as XInput (2345:e02f for wireless)
  → xpad driver binds to it
  → ✅ Recognized as Xbox 360 Controller
```

## Quick Start

```bash
chmod +x machenike-g5pro-linux-fix.sh
sudo ./machenike-g5pro-linux-fix.sh
sudo reboot
```

After rebooting, plug in the dongle and open Steam.
The HOME button should open the Steam overlay.

## What the Script Does

| Step | Action |
|---|---|
| **1** | Creates udev rules — unbinds Switch mode + binds `xpad` on XInput modes |
| **2** | Applies USB quirks (`:i` flag) at runtime — ignores broken descriptors |
| **3** | Makes quirks permanent via GRUB kernel parameters (with automatic backup) |
| **4** | Blacklists `hid_nintendo` — prevents the Switch driver from claiming the device |
| **5** | Reloads udev, removes `hid_nintendo` (if loaded), loads `xpad`, and verifies |

### Device IDs

| Connection | Mode | VID:PID |
|---|---|---|
| **2.4 GHz dongle** | Fallback (DInput) | `2345:e02e` |
| **2.4 GHz dongle** | Switch Pro Controller | `057e:2009` |
| **2.4 GHz dongle** | **XInput (Xbox 360)** ✅ | `2345:e02f` |
| USB wired | Fallback (DInput) | `0079:181c` |
| USB wired | **XInput (Xbox 360)** ✅ | `2345:e00b` |
| USB wired | Switch Pro Controller | `057e:2009` |

## Requirements

- Linux with GRUB bootloader (most distros)
- `sudo` access
- Machenike G5 Pro controller (any revision)
- 2.4 GHz dongle or USB cable

### Tested Distros

- Zorin OS 18.1 (Ubuntu 24.04 Noble)
- Should work on: Ubuntu, Debian, Fedora, Arch Linux, Pop!_OS, Linux Mint

## Files Created

| File | Purpose |
|---|---|
| `/etc/udev/rules.d/98-joystick.rules` | udev rules for unbind + xpad binding |
| `/etc/modprobe.d/blacklist-nintendo.conf` | Prevents `hid_nintendo` from loading |
| GRUB kernel cmdline | `usbcore.quirks=2345:e00b:i,057e:2009:i,2345:e02f:i,2345:e02d:i` |

## Verification

After setup, run:

```bash
lsusb | grep -i machenike
```

**Expected output:**
- `ID 2345:e02f` — wireless dongle (XInput mode) ✅
- `ID 2345:e00b` — USB cable (XInput mode) ✅

You can also check that `xpad` is loaded:

```bash
lsmod | grep xpad
```

And test vibration:

```bash
sudo apt install fftest   # Debian/Ubuntu
fftest /dev/input/by-id/usb-*-event-joystick
```

## Troubleshooting

### Still showing as Switch Pro Controller (`057e:2009`)

Try removing the `hid_nintendo` module manually:

```bash
sudo modprobe -r hid_nintendo
sleep 3
lsusb | grep -i machenike
```

If it still doesn't switch, physically unplug and replug the dongle.

### Still in fallback mode (`2345:e02e`)

Make sure the quirks are loaded:

```bash
cat /sys/module/usbcore/parameters/quirks
```

If empty, apply them manually:

```bash
echo "2345:e00b:i,057e:2009:i,2345:e02f:i,2345:e02d:i" | sudo tee /sys/module/usbcore/parameters/quirks
```

Then unplug and replug the dongle.

### Controller not detected at all

Check `dmesg` for USB errors:

```bash
dmesg | grep -i "machenike\|xpad\|hid_nintendo"
```

## Complete Reversal

```bash
# Remove created files
sudo rm -f /etc/udev/rules.d/98-joystick.rules
sudo rm -f /etc/modprobe.d/blacklist-nintendo.conf

# Restore original GRUB (the script creates a backup)
sudo cp /etc/default/grub.bak.g5pro.* /etc/default/grub 2>/dev/null || true

# Or manually remove quirks: edit /etc/default/grub and delete usbcore.quirks=
# Then:
sudo update-grub      # Debian/Ubuntu
sudo update-initramfs -u
sudo reboot
```

## Credits

- **u/Artewar67** — Original quirk + udev research on Reddit
- **u/DarkBRl** — Testing and documenting the wired solution
- **u/Tuconeves** — Wireless dongle fix and `hid_nintendo` blacklist approach
- **u/PlasticAd5352** — Epomaker guide coordination
- **Arch Wiki** — [Gamepad#Multi-mode_wired_gamepads](https://wiki.archlinux.org/title/Gamepad#Multi-mode_wired_gamepads)
- **Epomaker** — [Official Linux guide](https://epomaker.com/blogs/guides/machenike-g5-pro-vibration-when-used-on-linux)

## License

MIT — Free to use, share, and modify.
