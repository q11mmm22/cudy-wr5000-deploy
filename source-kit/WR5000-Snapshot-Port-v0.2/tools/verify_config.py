#!/usr/bin/env python3
import json
import subprocess
import sys
from pathlib import Path

tree=Path(sys.argv[1]);kit=Path(__file__).resolve().parents[1]
lock=json.loads((kit/'SOURCE_LOCK.json').read_text())
head=subprocess.check_output(['git','-C',str(tree),'rev-parse','HEAD'],text=True).strip()
assert head==lock['openwrt']['commit'],'Wrong core revision'
config=(tree/'.config').read_text().splitlines()
for key in ['TARGET_mediatek','TARGET_mediatek_filogic','TARGET_mediatek_filogic_DEVICE_cudy_wr5000-v1',
            'PACKAGE_kmod-mt7996e','PACKAGE_kmod-mt7992-23-firmware','PACKAGE_mt7987-2p5g-phy-firmware',
            'PACKAGE_kmod-phy-mediatek-2p5g','PACKAGE_wpad-mbedtls','PACKAGE_luci-ssl','PACKAGE_ubi-utils','PACKAGE_uboot-envtools',
            'PACKAGE_tachyon','PACKAGE_tachyon-core']:
    assert 'CONFIG_'+key+'=y' in config,'Missing required package/target: '+key
for key in ['PACKAGE_kmod-mt7915e','PACKAGE_kmod-mt7981-firmware','PACKAGE_wpad-basic-mbedtls','TARGET_ROOTFS_INITRAMFS']:
    assert 'CONFIG_'+key+'=y' not in config,'Unexpected selection: '+key
for name,data in lock['feeds'].items():
    path=tree/'feeds'/name
    actual=subprocess.check_output(['git','-C',str(path),'rev-parse','HEAD'],text=True).strip()
    assert actual==data['commit'],'Wrong feed revision: '+name
phy=(tree/'target/linux/mediatek/filogic/config-6.18').read_text()
assert 'CONFIG_MEDIATEK_2P5GE_PHY=y' not in phy, 'Remove forced built-in WAN PHY'
print('PASS: locked core/feeds, WR5000 profile, Wi-Fi firmware, WAN PHY setting and LuCI selected.')
