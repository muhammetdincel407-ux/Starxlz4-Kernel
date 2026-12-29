#!/system/bin/sh
umask 077
cd /data/adb/modules/starxlz4_mgr || exit 1
case "$(uname -r)" in *Starxlz4-v1.0-RC3-KSU332*) ;; *) exit 0;; esac
mkdir -p state || exit 1
read -r boot < /proc/sys/kernel/random/boot_id || exit 1
[ -n "$boot" ] || exit 1
if [ -s state/pending ];then
 read -r last < state/pending
 if [ "$last" != "$boot" ];then
  touch state/safe
  rm -f state/auto state/saved state/pending
 fi
fi
if [ ! -f state/safe ] && { [ -f state/auto ] || [ -s state/saved ]; };then
 echo "$boot" >state/pending
fi

if [ ! -e state/safe ] && [ -e state/zstd7 ];then
 z=/sys/block/zram0
 if [ "$(cat "$z/disksize" 2>/dev/null)" = 0 ] && grep -qw zstd "$z/comp_algorithm";then
  echo zstd >"$z/comp_algorithm"
 fi
fi
