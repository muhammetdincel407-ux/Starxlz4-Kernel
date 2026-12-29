set -e
getprop() {
 case "$1" in ro.bootloader) echo "${model}XXU";; ro.product.device) echo "$device";; esac
}
blockdev() { echo 68149248; }
unzip() { python3 -c 'import zipfile,sys;sys.stdout.buffer.write(zipfile.ZipFile(sys.argv[1]).read(sys.argv[2]))' "$2" "$3"; }
set -- 3 3 outputs/Starxlz4-Kernel-v1.0-RC3-KSU332-Universal.zip
for model in G960F G960N G965F G965N N960F N960N G960U N960F; do
 case "$model" in G960*) device=starlte;; G965*) device=star2lte;; N960*) device=crownlte;; esac
 echo ANDROID!empty > work/star7.mock
 if [ "$model" = G960U ] || [ "$bad" = yes ]; then
  device=star2lte
  if ( . work/startest7.sh ) 3>&1; then exit 8; fi
  grep -q empty work/star7.mock || exit 9
  bad=yes
 else
  ( . work/startest7.sh ) 3>&1 || exit 10
 fi
done
echo passed

