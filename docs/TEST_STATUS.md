# Hardware test record — 2026-11-29

Source: console output, uploaded build logs and owner confirmations in the
WR5000 project conversation. Single development unit; no independent second
unit validation. Project label: snapshot v0.2, core 5fb8f35f600bd62eae98e20783343972ecfd96ed.

| Item | Status | Scope |
|---|---|---|
| v0.2 source build and included image verifier | Owner build PASS; independent offline review PASS | Final v0.2 BIN/JSON attached and checked; see OFFLINE_REVIEW.json |
| Boot and LuCI | Passed by owner | On previously modified WR5000 v1/R124 |
| WAN PHY fix | Confirmed by console | Firmware v7.10; specific MT7987 PHY driver bound |
| WAN DHCP | Confirmed by console | 192.168.10.206/24, upstream 192.168.10.1; behind router |
| ICMP from router | Confirmed by console | 3/3 replies from external IP; not a load/latency benchmark |
| DNS | Confirmed by console | Local resolver returned A and AAAA records |
| Client Wi-Fi 2.4/5 GHz internet | Owner confirmed | Pixel; no speed or feature measurements |
| Software reboot and Wi-Fi persistence | Owner confirmed | SSID/password retained; client internet worked |
| v0.2 → same v0.2 via LuCI | Owner confirmed | Settings retained; client access worked |
| Reset via LuCI | Owner confirmed | Configuration cleared |
| First boot with owrt_data absent | Pending | Preinit fixture tests only |
| MLO, WPA3, mesh, 160 MHz | Pending | Earlier MLO observations on other project build do not validate v0.2 |
| Throughput, offload and sustained load | Pending | No benchmark claim |
| Physical reset button / cold boot | Pending | Software reset/reboot do not establish these |
| Other units/revisions | Pending | No broad compatibility claim |

The independently inspected BIN SHA256
5888b9ae845a76744a1c7e4b1ddbe01288ef183b9cc489e1e85fce5edb696400
belongs to **v0.1**, whose WAN firmware request timed out. It is not the
v0.2 release hash and must not be attached under the v0.2 label.

Final v0.2 image SHA256:

```text
e2565ffe48b8054bbe7d4870dbe7c138ee40d1e661f63419f668d881ac9d128e
```

All 115 entries in the collected archive checksum list matched. The source
diff applied without fuzz to the locked core. The module, firmware, LuCI,
overlay hook and reset code were inspected in the actual v0.2 BIN. The public
APK key matches the key inside the firmware. Offline review does not expand
the scope of the separately recorded owner hardware tests.
