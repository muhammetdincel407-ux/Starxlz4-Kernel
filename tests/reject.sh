set -eu
set -- 3 3 outputs/Starxlz4-Kernel-v1.0-RC3-KSU332-Universal.zip
getprop(){
 case "$1" in
 ro.bootloader) echo G960FXXU;;
 ro.product.device) echo starlte;;
 ro.board.platform) echo "$platform";;
 esac
}
blockdev(){ echo "$cap"; }
unzip(){
 if [ "$testcase" = corrupt ];then
   python3 -c 'import sys,zipfile;b=zipfile.ZipFile(sys.argv[1]).read(sys.argv[2]);sys.stdout.buffer.write(b[:-1]+b"?")' "$2" "$3"
 else echo partial;fi
}
for testcase in unsupported small wrongheader partial corrupt;do
 platform=exynos9810;cap=41943040
 echo 'ANDROID!original' >work/star7.mock
 case "$testcase" in
 unsupported) platform=sdm845;;
 small) cap=1000;;
 wrongheader) echo invalid >work/star7.mock;;
 esac
 before=$(sha256sum work/star7.mock)
 if ( . work/startest7.sh ) 3>&1;then exit 5;fi
 test "$before" = "$(sha256sum work/star7.mock)"
done
echo 'negative checks passed'
