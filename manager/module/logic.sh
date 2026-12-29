#!/system/bin/sh
# max observed BIG/LITTLE/G3D in millidegrees, battery in tenths C
thermal_level(){
 if [ "$1" -ge 80000 ] || [ "$2" -ge 430 ];then echo 4
 elif [ "$3" = 4 ] && { [ "$1" -ge 74000 ] || [ "$2" -ge 410 ]; };then echo 4
 elif [ "$1" -ge 70000 ] || [ "$2" -ge 400 ];then echo 2
 elif [ "$3" != 0 ] && { [ "$1" -ge 65000 ] || [ "$2" -ge 380 ]; };then echo 2
 else echo 0;fi
}
policy_bits(){
 bits=$1
 if [ "$2" = off ];then bits=$((bits+33))
 elif [ "$2" = on ] && [ "$1" = 0 ] && [ "$4" = yes ];then
  case "$3" in Gaming) bits=24;; Performance) bits=8;; esac
 fi
 echo "$bits"
}
swap_target(){
 [ "$4" -gt 0 ] || { echo 0;return; }
 ceiling=100
 [ "$4" -le 100 ] || ceiling=200
 case "$1" in Gaming) base=60;; Performance) base=70;; Eco) base=80;; Stock) echo "$4";return;; *) base=$4;; esac
 if [ "$2" -lt 10 ] || [ "$3" -ge 12 ];then base=$((base+15))
 elif [ "$2" -lt 18 ] || [ "$3" -ge 5 ];then base=$((base+5));fi
 [ "$base" -le "$ceiling" ] || base=$ceiling
 echo "$base"
}
resolve_app(){
 pick=$(awk -v pkg="$1" '$1==pkg{print $2;exit}' state/apps 2>/dev/null)
 case "$pick" in Stock|Eco|Balanced|Performance|Gaming) echo "$pick";return;;esac
 if [ "$2" = yes ] || { [ -n "$1" ] && grep -Fxq "$1" state/games 2>/dev/null; };then echo Gaming;else echo base;fi
}
