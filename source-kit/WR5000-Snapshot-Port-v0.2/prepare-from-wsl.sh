#!/bin/bash
set -euo pipefail
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
kit=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
cd "$kit"
sha256sum -c SHA256SUMS.txt --quiet
commit=$(python3 -c 'import json;print(json.load(open("SOURCE_LOCK.json"))["openwrt"]["commit"])')
tree="$HOME/wr5000-snapshot-${commit:0:7}"
if [[ ! -e "$tree" ]]; then
    git clone --filter=blob:none --no-checkout "${WR5000_GIT_URL:-https://git.openwrt.org/openwrt/openwrt.git}" "$tree"
    git -C "$tree" checkout --detach "$commit"
    printf '%s\n' "$commit" > "$tree/.wr5000-port-owned"
fi
[[ -f "$tree/.wr5000-port-owned" ]] || { echo "Existing unrelated directory: $tree"; exit 1; }
python3 "$kit/tools/apply_port.py" "$tree"
cd "$tree"
mkdir -p wr5000-logs
{
    ./scripts/feeds update -a
    ./scripts/feeds install -a
    make defconfig
    python3 "$kit/tools/verify_config.py" "$tree"
} 2>&1 | tee wr5000-logs/prepare.log
echo "READY: $tree . Build with bash $kit/build-from-wsl.sh"
