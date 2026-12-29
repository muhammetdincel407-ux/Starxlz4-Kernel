#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -f "$tmp"/{curve3,age_test5,testpolicy5,testpolicy6}; rmdir "$tmp"' EXIT
for unit in curve3 age_test5 testpolicy5 testpolicy6; do
 "${CC_FOR_BUILD:-cc}" -O2 -iquote include/linux "tests/$unit.c" -o "$tmp/$unit"
 "$tmp/$unit"
done
for script in manager/module/*.sh ; do sh -n "$script"; done
test -f drivers/kernelsu/core/init.c
test -f drivers/kernelsu/compat49/base.h
test -f drivers/kernelsu/include/uapi/supercall.h
grep -q 'me.weishu.kernelsu' drivers/kernelsu/Kbuild
grep -q 'k49_execve' arch/arm64/kernel/sys.c
grep -q 'k49_private_mount' fs/namespace.c
for f in control.sh service.sh post-fs-data.sh; do
 grep -q 'Starxlz4-v1.0-RC3-KSU332' "manager/module/$f"
done
python3 - <<'PY'
import json,hashlib
from pathlib import Path
root=Path('.')
boards=json.loads(Path('packaging/boards.json').read_text())
assert set(boards)=={'G960F','G960N','G965F','G965N','N960F','N960N'}
for model,dt in boards.items():
    config=Path('configs',model+'.config').read_text().splitlines()
    camera={'G960':'STAR','G965':'STAR2','N960':'CROWN'}[model[:4]]
    assert 'CONFIG_KSU=y' in config and 'CONFIG_KPROBES=y' in config
    assert not any(x in config for x in ('CONFIG_KSU_DISABLE_MANAGER=y','CONFIG_KSU_DISABLE_POLICY=y','CONFIG_KSU_DEBUG=y'))
    assert 'CONFIG_CAMERA_'+camera+'=y' in config
    assert 'CONFIG_WLAN_REGION_CODE='+('100' if model[-1]=='F' else '200') in config
    assert len(dt['sha256'])==64
    for flag in 'KSU DAMON DAMON_VADDR STAR_LRU_GEN PSI CRYPTO_ZSTD IOSCHED_BFQ'.split():
        assert 'CONFIG_'+flag+'=y' in config
if Path('packaging/ramdisk.cpio.gz').is_file():
    assert hashlib.sha256(Path('packaging/ramdisk.cpio.gz').read_bytes()).hexdigest()==Path('packaging/ramdisk.sha256').read_text().strip()
print('PASS six configs, policies and shell syntax')
PY
