# OpenWrt community build for Cudy WR5000 v1

**Unofficial experimental build. Use at your own risk.** Tested on one
previously modified Cudy WR5000 v1/R124. This repository is not an official
OpenWrt device-support announcement.

Project version **snapshot v0.2** uses OpenWrt SNAPSHOT **r38602-5fb8f35f60**,
Linux **6.18.64**, mt76/mt7996e, MT7992 2+3 firmware, full wpad-mbedtls and LuCI.

## Downloads and installation

Firmware and compiled package assets belong in [Releases](https://github.com/Makmerfy/openwrt-cudy-wr5000/releases),
not in the Git source tree. The initial release tag is `wr5000-snapshot-v0.2`;
if it is not listed yet, publishing is still in progress.

Read [installation scope and instructions](docs/INSTALL_RU.md) and
[release notes](docs/RELEASE_NOTES_EN.md). Do not upload this sysupgrade BIN
directly to stock Cudy. Clean first installation with `owrt_data` absent
has **not** yet been hardware-tested.

BIN SHA256:

```text
e2565ffe48b8054bbe7d4870dbe7c138ee40d1e661f63419f668d881ac9d128e
```

## Test status

Owner tests on one unit passed for boot/LuCI, WAN PHY initialization,
WAN DHCP behind an upstream router, DNS/internet, 2.4/5 GHz client access,
software reboot with settings retained, same-image web sysupgrade with
settings retained, and reset through LuCI.

See [TEST_STATUS](docs/TEST_STATUS.md) and [VALIDATION_STATUS](VALIDATION_STATUS.json).
MLO, WPA3, mesh, 160 MHz, throughput/offload, long-term stability, cold boot,
physical reset-button behaviour and other hardware revisions are unvalidated.
The independent [offline review](OFFLINE_REVIEW.json) is separate from owner
hardware evidence.

## Build with GitHub Actions

Open **Actions → Build Cudy WR5000 OpenWrt → Run workflow** and select the branch to build. After a successful run, download the **cudy-wr5000-v1-sysupgrade** artifact for the verified sysupgrade BIN, its SHA256 checksum and build metadata. Later runs can reuse downloaded sources. The image is for the installation scenarios described in [docs/INSTALL_RU.md](docs/INSTALL_RU.md).

## Source and build

- `source-kit/WR5000-Snapshot-Port-v0.2/`: locked OpenWrt/feed revisions,
  patches, board overlay, build scripts and image verifier.
- `actual-source/`: source diff and board files collected from the tested build.
- `build-metadata/`: build configuration, manifest and revision information.
- `public-keys/`: public APK key. Private signing keys are not included.

On an appropriately prepared Linux/WSL build machine:

```sh
git clone https://github.com/Makmerfy/openwrt-cudy-wr5000.git
cd openwrt-cudy-wr5000
bash source-kit/WR5000-Snapshot-Port-v0.2/prepare-from-wsl.sh
bash source-kit/WR5000-Snapshot-Port-v0.2/build-from-wsl.sh
```

The build scripts use a separate `~/wr5000-snapshot-5fb8f35` tree. See the
[source kit instructions](source-kit/WR5000-Snapshot-Port-v0.2/README_RU.md)
for dependencies, first-boot handling and the WAN module correction.
The new seed supplies the hardware/UI baseline; the exact collected build
configuration is in `build-metadata/`.

## Licensing and contributions

Preserve the original component licenses and SPDX notices. Project-specific
new helper scripts use GPL-2.0-only unless marked otherwise; see [COPYING](COPYING).
The board DTS keeps its dual GPL/MIT SPDX identifier. Component source
locations and revisions are recorded in the source lock/build metadata.

When reporting a problem, include image SHA256, board/revision, operation and
relevant logs. Never post passwords, private signing keys or flash/calibration dumps.

Maintained by [Makmerfy](https://github.com/Makmerfy).
