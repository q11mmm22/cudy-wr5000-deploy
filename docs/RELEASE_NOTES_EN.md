# WR5000 community snapshot v0.2 — experimental

Base: OpenWrt SNAPSHOT r38602-5fb8f35f60 / Linux 6.18.64.
Device: Cudy WR5000 v1/R124, one previously modified unit tested.

The v0.2 change is the WAN PHY fix: remove the forced built-in
CONFIG_MEDIATEK_2P5GE_PHY=y and build the standard driver module, so rootfs
firmware is available when the driver loads. The build verifier requires
the module, its package and both MT7987 PHY firmware files.

The project also includes a WR5000 DTS/profile, mt7996e with MT7992 2+3
firmware, LuCI, an owrt_data overlay/reset path and a slot-0 sysupgrade
handler which sizes volumes to the image and checks payload readback.

Functional owner tests passed for boot, web UI, WAN DHCP/DNS/internet,
2.4/5 GHz client access, software reboot, same-image web sysupgrade with
settings retained, and reset through LuCI. See TEST_STATUS.md for scope.

Fresh installation without owrt_data, other revisions, cold boot, physical
reset-button behaviour, MLO/WPA3/mesh, throughput and long-term stability
are not established. This is not an official OpenWrt-supported-device release.

Final v0.2 BIN SHA256: `e2565ffe48b8054bbe7d4870dbe7c138ee40d1e661f63419f668d881ac9d128e`.
The final image, collected metadata and source export have passed independent
offline review. See OFFLINE_REVIEW.json and VALIDATION_STATUS.json.
