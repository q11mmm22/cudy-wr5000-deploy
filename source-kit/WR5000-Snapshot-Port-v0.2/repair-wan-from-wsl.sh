#!/bin/bash
set -euo pipefail
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
kit=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
cd "$kit"
sha256sum -c SHA256SUMS.txt --quiet
commit=$(python3 -c 'import json;print(json.load(open("SOURCE_LOCK.json"))["openwrt"]["commit"])')
tree="$HOME/wr5000-snapshot-${commit:0:7}"
[[ "$(git -C "$tree" rev-parse HEAD)" = "$commit" ]] || { echo 'Wrong source tree'; exit 1; }
python3 - "$tree" <<'PY'
from pathlib import Path
import sys
tree=Path(sys.argv[1])
p=tree/'target/linux/mediatek/filogic/config-6.18'
s=p.read_text();old='CONFIG_MEDIATEK_2P5GE_PHY=y';new='# CONFIG_MEDIATEK_2P5GE_PHY is not set'
assert old in s or new in s,'Unexpected target WAN PHY configuration'
p.write_text(s.replace(old,new))
p=tree/'.config';lines=p.read_text().splitlines()
lines=[l for l in lines if not l.startswith('CONFIG_PACKAGE_kmod-phy-mediatek-2p5g=') and l!='# CONFIG_PACKAGE_kmod-phy-mediatek-2p5g is not set']
lines.append('CONFIG_PACKAGE_kmod-phy-mediatek-2p5g=y')
p.write_text('\n'.join(lines)+'\n')
print('Removed forced built-in WAN PHY; selected standard module package.')
PY
cd "$tree"
mkdir -p wr5000-logs
make defconfig 2>&1 | tee wr5000-logs/wan-defconfig.log
python3 "$kit/tools/verify_config.py" "$tree"
make target/linux/clean 2>&1 | tee wr5000-logs/wan-kernel-clean.log
bash "$kit/build-from-wsl.sh"
