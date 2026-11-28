#!/bin/bash
set -euo pipefail
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
kit=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
cd "$kit"
sha256sum -c SHA256SUMS.txt --quiet
commit=$(python3 -c 'import json;print(json.load(open("SOURCE_LOCK.json"))["openwrt"]["commit"])')
tree="$HOME/wr5000-snapshot-${commit:0:7}"
python3 "$kit/tools/verify_config.py" "$tree"
cd "$tree"
mkdir -p wr5000-logs
make download -j4 2>&1 | tee wr5000-logs/download.log
make -j"${WR5000_JOBS:-4}" V=s 2>&1 | tee wr5000-logs/build.log
python3 "$kit/tools/verify_image.py" "$tree" "$kit"
echo "BUILD COMPLETE: $tree/bin/targets/mediatek/filogic/"
echo 'No firmware was sent to a router. This snapshot still needs a hardware test.'
