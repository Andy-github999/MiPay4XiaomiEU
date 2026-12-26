#!/system/bin/sh
MODDIR=${0%/*}
STAGE=/dev/.orig_sysapp_stage
BB=/data/adb/ksu/bin/busybox

if mount | grep -q " on /system/app type tmpfs"; then
    exit 0
fi

find "$MODDIR/system" -type d -exec chmod 0755 {} \;
find "$MODDIR/system" -type f -exec chmod 0644 {} \;
chcon -R u:object_r:system_file:s0 "$MODDIR/system" 2>/dev/null

mkdir -p "$STAGE"
mount --bind /system/app "$STAGE" || exit 1
# 彻底双向隔离传播，保证原目录不受后续挂载影响
"$BB" mount --make-rprivate "$STAGE" || { umount "$STAGE"; exit 1; }

mount -t tmpfs -o mode=755 tmpfs /system/app || { umount "$STAGE"; exit 1; }
chcon u:object_r:system_file:s0 /system/app 2>/dev/null

for item in "$STAGE"/*; do
    [ -e "$item" ] || continue
    name=${item##*/}
    if [ -d "$item" ]; then
        mkdir -p "/system/app/$name"
    else
        touch "/system/app/$name"
    fi
    mount --bind "$item" "/system/app/$name"
done

for app in MINextpay MITSMClient UPTsmService MIUISuperMarket; do
    if [ -d "$MODDIR/system/app/$app" ]; then
        mkdir -p "/system/app/$app"
        chcon u:object_r:system_file:s0 "/system/app/$app" 2>/dev/null
        mount --bind "$MODDIR/system/app/$app" "/system/app/$app"
    fi
done

umount "$STAGE"
rmdir "$STAGE" 2>/dev/null
exit 0
