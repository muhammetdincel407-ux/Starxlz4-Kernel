#!/system/bin/sh
cd /data/adb/modules/starxlz4_mgr || exit 0
. ./extras.sh
. ./adaptive.sh
rm -f state/auto state/lmk7
cleanup7
bg_restore
