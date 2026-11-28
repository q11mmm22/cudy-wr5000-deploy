#!/bin/bash
set -euo pipefail
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
kit=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
cd "$kit"
sha256sum -c SHA256SUMS.txt --quiet
commit=$(python3 -c 'import json;print(json.load(open("SOURCE_LOCK.json"))["openwrt"]["commit"])')
python3 "$kit/tools/verify_image.py" "$HOME/wr5000-snapshot-${commit:0:7}" "$kit"
