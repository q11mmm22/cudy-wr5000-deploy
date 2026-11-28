# WR5000 v1.5.2: resize named slot-0 volumes to the incoming image.
# Loaded by the normal sysupgrade validator and RAM stage2.
REQUIRE_IMAGE_METADATA=1
RAMFS_COPY_BIN="${RAMFS_COPY_BIN:-} ubiupdatevol ubirsvol ubimkvol ubiblock sha256sum head mktemp fw_printenv fw_setenv"

wr_log() { echo "WR5000: $*" >&2; }
wr_fail() { wr_log "$*"; return 1; }
wr_halt() {
    wr_log "RAM stage stopped: $*"
    sync
    while :; do sleep 60; done
}
wr_volume() {
    local p
    for p in /sys/class/ubi/ubi0_*; do
        [ -r "$p/name" ] || continue
        if [ "$(cat "$p/name")" = "$1" ]; then
            echo "${p##*/}"
            return 0
        fi
    done
    return 1
}
wr_source() {
    case "$(board_name)" in cudy,wr5000|cudy,wr5000-v1) ;; *) wr_fail 'Not WR5000'; return 1;; esac
    [ "$(cat /sys/class/ubi/ubi0/mtd_num)" = "$(find_mtd_index ubi)" ] || return 1
    WR_SLOT=
    for WR_TOKEN in $(cat /proc/cmdline); do
        case "$WR_TOKEN" in boot_param.boot_image_slot=*) WR_SLOT=${WR_TOKEN#*=};; esac
    done
    case "$WR_SLOT" in
        0) grep -qw 'ubi.rootfs_volume=rootfs' /proc/cmdline || return 1;;
        1)
            grep -qw 'ubi.rootfs_volume=rootfs2' /proc/cmdline || return 1
            [ -s /etc/fw_env.config ] || { wr_fail 'Slot 1 requires existing fw_env.config'; return 1; }
            [ "$(fw_printenv -n dual_boot.current_slot 2>/dev/null)" = 1 ] || return 1
            [ "$(fw_printenv -n dual_boot.slot_0_invalid 2>/dev/null)" = 0 ] || return 1
            ;;
        *) wr_fail 'Boot slot is unknown'; return 1;;
    esac
    WR_KVOL=$(wr_volume kernel) && WR_RVOL=$(wr_volume rootfs) || return 1
    wr_volume u-boot-env >/dev/null && wr_volume kernel2 >/dev/null && wr_volume rootfs2 >/dev/null || return 1
    WR_OVOL=$(wr_volume owrt_data) || WR_OVOL=
    WR_LEB=$(cat /sys/class/ubi/ubi0/eraseblock_size) || return 1
    [ "$WR_LEB" -gt 0 ] || return 1
}
wr_unpack() {
    local image="$1" ctl
    ctl=$(tar -xOf "$image" sysupgrade-cudy_wr5000-v1/CONTROL 2>/dev/null) || return 1
    [ "$ctl" = BOARD=cudy_wr5000-v1 ] || return 1
    tar -xOf "$image" sysupgrade-cudy_wr5000-v1/kernel > "$WR_DIR/kernel" 2>/dev/null &&
        tar -xOf "$image" sysupgrade-cudy_wr5000-v1/root > "$WR_DIR/root" 2>/dev/null || return 1
    WR_KSIZE=$(wc -c < "$WR_DIR/kernel"); WR_RSIZE=$(wc -c < "$WR_DIR/root")
    [ "$WR_KSIZE" -gt 1000000 ] && [ "$WR_RSIZE" -gt 1000000 ] || return 1
    [ "$(head -c 4 "$WR_DIR/kernel" | hexdump -v -e '1/1 "%02x"')" = d00dfeed ] || return 1
    [ "$(head -c 4 "$WR_DIR/root" | hexdump -v -e '1/1 "%02x"')" = 68737173 ] || return 1
    ! grep -aq initrd-1 "$WR_DIR/kernel" || return 1
    WR_KLEBS=$(((WR_KSIZE + WR_LEB - 1) / WR_LEB))
    WR_RLEBS=$(((WR_RSIZE + WR_LEB - 1) / WR_LEB))
    WR_OLDK=$(cat /sys/class/ubi/$WR_KVOL/reserved_ebs)
    WR_OLDR=$(cat /sys/class/ubi/$WR_RVOL/reserved_ebs)
    WR_FREE=$(cat /sys/class/ubi/ubi0/avail_eraseblocks)
    WR_NEWOVERLAY=0
    [ -n "$WR_OVOL" ] || WR_NEWOVERLAY=64
    [ $((WR_FREE + WR_OLDK + WR_OLDR)) -ge $((WR_KLEBS + WR_RLEBS + WR_NEWOVERLAY)) ] || {
        wr_fail 'Insufficient free UBI space'; return 1;
    }
}
wr152_check_image() {
    [ "$#" = 1 ] || return 1
    wr_source || return 1
    # Cudy/forum settings must not be imported into the different owrt_data overlay.
    if ! grep -qw fstools_overlay_name=owrt_data /proc/cmdline; then
        if type notify_firmware_no_backup >/dev/null 2>&1; then notify_firmware_no_backup; fi
        [ "${SAVE_CONFIG:-0}" != 1 ] || { wr_fail 'Use upgrade without keeping settings'; return 1; }
    fi
    WR_DIR=$(mktemp -d /tmp/wr5000-image.XXXXXX) || return 1
    local result=0
    wr_unpack "$1" || result=1
    if [ "$result" = 0 ]; then
        wr_log "slot $WR_SLOT -> 0; kernel $WR_OLDK->$WR_KLEBS LEB; rootfs $WR_OLDR->$WR_RLEBS LEB; new owrt_data=$WR_NEWOVERLAY LEB"
    fi
    rm -rf "$WR_DIR"
    return "$result"
}
wr_resize() {
    ubirsvol /dev/ubi0 -N "$1" -S "$2" || wr_halt "resize $1"
}
wr_write() {
    local name="$1" file="$2" vol="$3" size="$4" wanted got
    wanted=$(sha256sum "$file" | cut -d' ' -f1)
    ubiupdatevol "/dev/$vol" "$file" || wr_halt "write $name"
    got=$(head -c "$size" "/dev/$vol" | sha256sum | cut -d' ' -f1)
    [ "$got" = "$wanted" ] || wr_halt "readback $name"
}
wr152_do_upgrade() {
    wr_source || wr_halt 'source changed'
    WR_DIR=$(mktemp -d /tmp/wr5000-write.XXXXXX) || wr_halt 'RAM directory'
    wr_unpack "$1" || wr_halt 'image or capacity'
    # All volume mutations belong to stage2 after leaving flash filesystems.
    if awk '$2 == "/rom" || $2 == "/overlay" || ($2 == "/" && $3 == "overlay") { bad=1 } END { exit !bad }' /proc/mounts; then
        wr_halt 'flash filesystems still mounted'
    fi
    if [ -e "/sys/class/block/ubiblock${WR_RVOL#ubi}" ]; then
        ubiblock -r "/dev/$WR_RVOL" || wr_halt 'detach rootfs block device'
    fi
    [ ! -e "/sys/class/block/ubiblock${WR_RVOL#ubi}" ] || wr_halt 'rootfs block device remains'
    # Release any excess first, then grow; capacity calculation includes both.
    [ "$WR_KLEBS" -ge "$WR_OLDK" ] || wr_resize kernel "$WR_KLEBS"
    [ "$WR_RLEBS" -ge "$WR_OLDR" ] || wr_resize rootfs "$WR_RLEBS"
    [ "$WR_KLEBS" -le "$WR_OLDK" ] || wr_resize kernel "$WR_KLEBS"
    [ "$WR_RLEBS" -le "$WR_OLDR" ] || wr_resize rootfs "$WR_RLEBS"
    if [ -z "$WR_OVOL" ]; then
        ubimkvol /dev/ubi0 -N owrt_data -s "$((64 * WR_LEB))" || wr_halt 'create owrt_data'
        WR_OVOL=$(wr_volume owrt_data) || wr_halt 'find owrt_data'
    elif [ -z "${UPGRADE_BACKUP:-}" ]; then
        ubiupdatevol -t "/dev/$WR_OVOL" || wr_halt 'clear owrt_data'
    fi
    wr_write rootfs "$WR_DIR/root" "$WR_RVOL" "$WR_RSIZE"
    wr_write kernel "$WR_DIR/kernel" "$WR_KVOL" "$WR_KSIZE"
    if [ "$WR_SLOT" = 1 ]; then
        fw_setenv dual_boot.current_slot 0 || wr_halt 'select slot 0'
        [ "$(fw_printenv -n dual_boot.current_slot)" = 0 ] || wr_halt 'slot readback'
    fi
    wr_log 'Written and read back. Rebooting into slot 0.'
    sync
    reboot -f
    wr_halt 'reboot returned'
}
# Existing owrt_data is preserved when UPGRADE_BACKUP exists; never put the
# Cudy backup into rootfs_data. With -n, owrt_data is reset above.
wr152_copy_config() { :; }
