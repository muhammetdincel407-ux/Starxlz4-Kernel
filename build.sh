#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
root=$PWD
export LC_ALL=C ARCH=arm64 LLVM=1 LLVM_IAS=1 LOCALVERSION=-Starxlz4-v1.0-RC3-KSU332
export KBUILD_BUILD_USER=builder KBUILD_BUILD_HOST=local KBUILD_BUILD_VERSION=1
jobs=${JOBS:-8}
if [[ $# == 0 || $1 == all ]]; then set -- G960F G960N G965F G965N N960F N960N; fi
m(){ make -j"$jobs" CC=clang HOSTCC="${HOSTCC:-clang -Wno-error=implicit-function-declaration}" "$@"; }
for model in "$@"; do
 model=${model#SM-}
 case $model in
 G960F|G960N) phone=STARLTE;;
 G965F|G965N) phone=STAR2LTE;;
 N960F|N960N) phone=CROWNLTE;;
 *) echo "Unsupported model $model" >&2; exit 2;;
 esac
 region=EUR_OPEN; [[ $model != *N ]] || region=KOR
 machine=CONFIG_MACH_EXYNOS9810_${phone}_$region
 export "$machine=y"
 cp "$root/configs/$model.config" .config
 m olddefconfig
 for feature in KSU DAMON DAMON_VADDR PSI STAR_LRU_GEN CRYPTO_LZ4HC IOSCHED_BFQ SECURITY_SELINUX; do
  grep -qx "CONFIG_$feature=y" .config
 done
 [[ "$(grep '^CONFIG_' "$root/configs/$model.config" | sort)" == "$(grep '^CONFIG_' .config | sort)" ]] || { echo "Config mismatch for $model" >&2; exit 1; }
 m Image dtb.img
 out="$root/out/$model"
 mkdir -p "$out"
 cp arch/arm64/boot/{Image,dtb.img} .config System.map "$out/"
 (cd "$out"; sha256sum Image dtb.img > SHA256SUMS)
 echo FINISHED-$model
 unset "$machine"
done
