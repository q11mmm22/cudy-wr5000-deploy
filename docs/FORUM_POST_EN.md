<!-- Draft: post this topic only after the GitHub release wr5000-snapshot-v0.2 has been published. -->

# [Experimental] Cudy WR5000 v1 — OpenWrt SNAPSHOT with mt7996e, LuCI and web sysupgrade

I have been testing a community build for the **Cudy WR5000 v1 / R124**.
The current project revision is **v0.2**, based on **OpenWrt SNAPSHOT
r38602-5fb8f35f60 / Linux 6.18.64**. It uses the mt76/mt7996e Wi-Fi stack;
it is separate from the vendor-SDK OpenWrt 21.02 / Linux 5.4 work.

**This is an unofficial, experimental build. Flashing, resetting and modifying
your router are entirely at your own risk. Recovery may be required if an
installation fails. The results below are from one previously modified unit.**

## Hardware and contents

- MediaTek MT7987A, MT7992 Wi-Fi and AN8855 switch.
- 512 MiB RAM and 128 MiB SPI-NAND on the tested unit.
- LuCI with HTTPS support and full wpad-mbedtls.
- kmod-mt7996e and the MT7992 2+3 firmware variant.
- The MT7987 2.5G WAN PHY driver is loaded as a module with its firmware.
- The stock bootloader and MTD partition layout are retained by the project's
  sysupgrade handler. It updates slot 0, sizes kernel/rootfs to the incoming
  image and verifies written payloads before rebooting.
- OpenWrt settings use a separate UBI volume named `owrt_data`.

## Tested so far

On the development unit, v0.2 has booted with working LuCI. The following
checks have also passed:

| Check | Observation |
|---|---|
| WAN PHY | Firmware loaded successfully; the specific MediaTek driver bound |
| WAN DHCP | Address, default route and DNS received from an upstream router |
| Router internet access | Three successful ICMP replies; DNS resolution worked |
| Wi-Fi 2.4 and 5 GHz | Pixel client connected on each band and accessed the internet |
| Software reboot | Wi-Fi settings retained; client reconnected and internet worked |
| Web sysupgrade | Reflashing the same v0.2 image through LuCI with settings retained worked |
| Reset through LuCI | User configuration cleared; the router returned to its defaults |

The WAN test was **behind another router using DHCP**, not a direct ISP,
PPPoE or VLAN test. These are functional checks, not performance measurements.

## Important first-install limitation

The device had already been used for earlier WR5000 builds and already had
an `owrt_data` volume. Earlier project v1.5.2 was installed through the stock
Cudy → official Cudy intermediate → project firmware web route on this same
device. This does **not** establish a clean first install of snapshot v0.2
on an untouched retail router.

v0.2 includes a preinit hook which creates a missing `owrt_data` volume before
mount_root, without deleting existing volumes. That creation path has only
been tested with fixtures and has **not yet been hardware-tested with the
volume absent**. I am not presenting a validated no-SSH first-install guide
for a new unit yet. Do not upload this sysupgrade image directly to stock Cudy.

## Current limitations

MLO, WPA3, 160 MHz operation, mesh, throughput, hardware offload, long-term
stability, physical reset-button behaviour and cold-boot persistence have not
been established by these tests. Working single-band client access is not a
claim that all Wi-Fi 7 features work. Other hardware revisions are untested.
Stock-return/recovery is not packaged as a validated general procedure here.

The earlier **snapshot v0.1 had a WAN firmware-loading timeout** because the
PHY driver was forced built-in and requested rootfs firmware too early.
v0.2 removes that forced setting and checks that the resulting driver is a
module. Please do not use the v0.1 image as this release.

## Downloads and source

- **Release/downloads:** https://github.com/Makmerfy/openwrt-cudy-wr5000/releases/tag/wr5000-snapshot-v0.2
- **Source and build instructions:** https://github.com/Makmerfy/openwrt-cudy-wr5000
- Verify the image against `SHA256SUMS.txt` from the same release.

The release source package records the OpenWrt and feed commits, board DTS,
kernel/fstools patches, upgrade code, build configuration and verification
tools. The final v0.2 image has been independently checked against its source kit,
FIT hashes, metadata and included files. Its SHA256 is:

```text
e2565ffe48b8054bbe7d4870dbe7c138ee40d1e661f63419f668d881ac9d128e
```

The v0.1 hash is deliberately not reused. Matching built kernel-package files are
included where available; compatibility with changing official snapshot
kernel packages is not assumed.

Feedback from owners of the exact same revision is welcome. Please include
the project version, image SHA256, `ubus call system board`, the operation
tested and relevant logs. Do not post calibration dumps, raw flash backups,
passwords or private signing keys.
