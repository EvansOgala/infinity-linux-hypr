#!/usr/bin/env bash
set -euo pipefail

# Only act if root filesystem is btrfs
if ! findmnt -n -o FSTYPE / | grep -q '^btrfs$'; then
    exit 0
fi

# If /etc/fstab is missing subvol=/@home, rebuild it cleanly
if ! grep -q 'subvol=/@home' /etc/fstab; then
    ROOT_UUID=$(findmnt -n -o UUID /)
    BTRFS_OPTS="defaults,noatime,nodiscard,noautodefrag,compress=zstd"
    [[ "$(cat /sys/block/$(lsblk -no pkname $(findmnt -n -o SOURCE /) 2>/dev/null || echo sda)/queue/rotational 2>/dev/null)" == "0" ]] && BTRFS_OPTS="${BTRFS_OPTS},ssd"

    # Keep non-root mounts (/efi, /boot, swap partition, etc.) intact
    grep -vE '[[:space:]]+/[[:space:]]+btrfs' /etc/fstab | grep -vE 'subvol=' > /tmp/fstab.clean || true

    # Append explicit subvolume mounts for every subvolume that actually exists on the partition
    SUBVOLS=$(btrfs subvolume list / | awk '{print $NF}')
    for entry in "/:@" "/home:@home" "/var/cache:@cache" "/var/log:@log" "/swap:@swap"; do
        mnt="${entry%%:*}"
        sv="${entry##*:}"
        if echo "$SUBVOLS" | grep -qx "$sv"; then
            echo "UUID=${ROOT_UUID}  ${mnt}  btrfs  subvol=/${sv},${BTRFS_OPTS}  0 0" >> /tmp/fstab.clean
        fi
    done

    # Ensure /tmp tmpfs is present
    grep -qE '[[:space:]]+/tmp[[:space:]]+tmpfs' /tmp/fstab.clean || \
        echo "tmpfs  /tmp  tmpfs  defaults,noatime,mode=1777  0 0" >> /tmp/fstab.clean

    mv /tmp/fstab.clean /etc/fstab
fi
