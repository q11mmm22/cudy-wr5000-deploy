#!/usr/bin/env python3
"""Check the compiled artifact, not just Kconfig selections. No flashing."""
import hashlib
import io
import json
import struct
import subprocess
import sys
import tarfile
import tempfile
import zlib
from pathlib import Path

tree=Path(sys.argv[1]).resolve();kit=Path(sys.argv[2]).resolve()
output=tree/'bin/targets/mediatek/filogic'
image=output/'openwrt-mediatek-filogic-cudy_wr5000-v1-squashfs-sysupgrade.bin'
raw=image.read_bytes()
magic,crc,kind,size=struct.unpack('>IIB3xI',raw[-16:])
assert magic==0x46577830 and kind==1 and size<=len(raw)
assert crc==(zlib.crc32(raw[:-16])^0xffffffff),'fwtool CRC'
metadata=json.loads(raw[len(raw)-size+8:-16])
assert 'cudy,wr5000-v1' in metadata['supported_devices']
with tarfile.open(fileobj=io.BytesIO(raw)) as archive:
    base='sysupgrade-cudy_wr5000-v1/'
    assert archive.extractfile(base+'CONTROL').read().strip()==b'BOARD=cudy_wr5000-v1'
    kernel=archive.extractfile(base+'kernel').read();root=archive.extractfile(base+'root').read()
assert kernel[:4]==bytes.fromhex('d00dfeed') and root[:4]==b'hsqs'
assert b'initrd-1' not in kernel,'Unexpected initramfs image'
klebs=(len(kernel)+126975)//126976;rlebs=(len(root)+126975)//126976
assert klebs+rlebs<=250,'Image exceeds space plan observed on test unit'
unsquash=next((p for p in [tree/'staging_dir/host/bin/unsquashfs4',
                          tree/'staging_dir/host/bin/unsquashfs'] if p.is_file()), None)
assert unsquash is not None,'Host unsquashfs4/unsquashfs missing'
kernelconfigs=list((tree/'build_dir').glob('target-*/linux-mediatek_filogic/linux-6.18.64/.config'))
assert len(kernelconfigs)==1,'Compiled kernel configuration not located uniquely'
cfg=kernelconfigs[0].read_text().splitlines()
phy_module='CONFIG_MEDIATEK_2P5GE_PHY=m' in cfg
assert phy_module,'WAN PHY must be a module to load firmware after rootfs is available'
with tempfile.TemporaryDirectory(dir=tree/'tmp') as tmp:
    squash=Path(tmp)/'root.squashfs';squash.write_bytes(root)
    def read(path):
        return subprocess.check_output([str(unsquash),'-cat',str(squash),path],stderr=subprocess.PIPE)
    for rel in ['lib/upgrade/wr5000.sh','lib/preinit/76_wr5000_overlay']:
        source=kit/'overlay/target/linux/mediatek/filogic/base-files'/rel
        assert read(rel)==source.read_bytes(),'Wrong or missing '+rel
    assert b'wr152_do_upgrade' in read('lib/upgrade/platform.sh')
    for path in ['www/index.html','www/cgi-bin/luci','usr/sbin/uhttpd']:
        assert read(path),'LuCI/web component missing: '+path
    for name in ['mt7992_rom_patch_23.bin','mt7992_wm_23.bin','mt7992_wa_23.bin','mt7992_dsp_23.bin']:
        assert read('lib/firmware/mediatek/mt7996/'+name),'Missing Wi-Fi firmware '+name
    for name in ['i2p5ge-phy-pmb.bin','i2p5ge-phy-DSPBitTb.bin']:
        assert read('lib/firmware/mediatek/mt7987/'+name),'WAN firmware missing: '+name
    reset=read('sbin/factoryreset')
    assert b'fstools_overlay_name' in reset,'factoryreset does not select overlay'
    if phy_module:
        assert read('lib/modules/6.18.64/mtk-2p5ge.ko'),'WAN PHY kernel module missing'
manifest=image.with_suffix('.manifest')
if not manifest.exists():manifest=output/'openwrt-mediatek-filogic-cudy_wr5000-v1.manifest'
packages={line.split()[0] for line in manifest.read_text().splitlines() if line.strip()}
for name in ['kmod-mt7996e','kmod-mt7992-23-firmware','wpad-mbedtls','luci-ssl']:
    assert name in packages,'Missing installed package '+name
if phy_module:
    assert 'kmod-phy-mediatek-2p5g' in packages,'WAN PHY module package missing'
for line in ['CONFIG_NET_DSA_AN8855=y','CONFIG_MTD_UBI_BLOCK=y','CONFIG_MTD_ROOTFS_ROOT_DEV=y']:
    assert line in cfg,'Kernel driver missing: '+line
report={'image':image.name,'sha256':hashlib.sha256(raw).hexdigest(),'bytes':len(raw),
        'kernel_LEBs':klebs,'rootfs_LEBs':rlebs,'fwtool_crc_valid':True,
        'compiled_files_checked':True,'wan_phy':'module' if phy_module else 'built-in',
        'hardware_tested':False,'source_lock':json.loads((kit/'SOURCE_LOCK.json').read_text())}
(output/'WR5000_BUILD_VERIFICATION.json').write_text(json.dumps(report,indent=2)+'\n')
(output/'WR5000_SHA256SUMS.txt').write_text(report['sha256']+'  '+image.name+'\n')
print('PASS: compiled sysupgrade TAR, metadata, LuCI, Wi-Fi firmware, overlay/reset code and kernel drivers.')
print('Hardware test remains pending. '+str(image))
