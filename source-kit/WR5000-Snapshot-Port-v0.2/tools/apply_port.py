#!/usr/bin/env python3
"""Apply this locked board port to a separate, matching OpenWrt checkout."""
import hashlib
import json
import shutil
import subprocess
import sys
from pathlib import Path

kit = Path(__file__).resolve().parents[1]
tree = Path(sys.argv[1]).resolve()
lock = json.loads((kit / 'SOURCE_LOCK.json').read_text())
def git(*args, **kwargs):
    return subprocess.run(['git', '-C', str(tree), *args], check=True, **kwargs)
head = subprocess.check_output(['git', '-C', str(tree), 'rev-parse', 'HEAD'], text=True).strip()
assert head == lock['openwrt']['commit'], 'Wrong OpenWrt commit'
patch = str(kit / 'patches/001-wr5000-board-integration.patch')
if subprocess.run(['git','-C',str(tree),'apply','--check',patch],capture_output=True).returncode == 0:
    git('apply', patch)
else:
    git('apply', '--reverse', '--check', patch)
    print('Board integration already applied; resuming.')
for source in (kit / 'overlay').rglob('*'):
    if not source.is_file(): continue
    target = tree / source.relative_to(kit / 'overlay')
    target.parent.mkdir(parents=True, exist_ok=True)
    if target.exists():
        assert target.read_bytes() == source.read_bytes(), 'Different existing port file: ' + str(target)
    else:
        shutil.copy2(source, target)
shutil.copy2(kit / 'feeds.conf', tree / 'feeds.conf')
if not (tree / '.config').exists(): shutil.copy2(kit / 'config.seed', tree / '.config')
shutil.copy2(kit / 'SOURCE_LOCK.json', tree / 'WR5000_SOURCE_LOCK.json')
print('Applied locked WR5000 port. Original ~/openwrt was not used or modified.')
