#!/system/bin/sh
umask 077
cd /data/adb/modules/starxlz4_mgr || exit 1
case "$(uname -r)" in *Starxlz4-v1.0-RC3-KSU332*) ;; *) echo 'Unsupported kernel'; exit 1;; esac
id=$(cat /proc/sys/kernel/random/boot_id)
[ -n "$id" ] || exit 1
dir=state
mkdir -p "$dir" || exit 1
if [ "$(cat state/boot 2>/dev/null)" != "$id" ]; then
 rm -f state/*.orig state/profile state/manual state/telemetry state/discharge state/session
 echo "$id" >state/boot
fi
. ./extras.sh || exit 1
. ./adaptive.sh || exit 1
cpu=/sys/devices/system/cpu/cpufreq
gpu=/sys/kernel/gpu
rgb=/sys/class/mdnie/mdnie/whiteRGB
tap=/sys/android_touch/doubletap2wake
io=/sys/block/sda/queue/scheduler
tcp=/proc/sys/net/ipv4/tcp_congestion_control
snd=/sys/class/misc/moro_sound
param=/sys/module/cpufreq_schedutil/parameters/star_state
suspend=/sys/module/cpufreq_schedutil/parameters/star_sleep
adaptive=/sys/module/vmscan/parameters/star_adaptive
age=/sys/module/vmscan/parameters/star_age
timing=/sys/module/zram/parameters/star_timing
perf=/sys/block/zram0/star_perf
readval(){ cat "$1" 2>/dev/null || echo n/a; }
active(){ sed -n 's/.*\[\([^]]*\)\].*/\1/p' "$io" 2>/dev/null; }
orig(){
 [ -s "state/$1.orig" ] || printf '%s\n' "$2" > "state/$1.orig"
 cat "state/$1.orig"
}
num(){ case "$1" in ''|*[!0-9]*) return 1;; esac; }
writeval(){
 [ -w "$1" ] && printf '%s\n' "$2" > "$1" 2>/dev/null && [ "$(readval "$1")" = "$2" ]
}
adjust(){
 [ -w "$1" ] || return
 current=$(readval "$1"); num "$current" || return
 baseline=$(orig "$2" "$current")
 num "$baseline" || return
 value=${3:-$baseline}
 if [ "$2" = top ] && [ -n "$3" ] && [ "$3" -gt 0 ] && [ "$value" -lt "$baseline" ];then value=$baseline;fi
 writeval "$1" "$value" || echo "$2 unavailable"
}
profile(){
 case "$1" in Stock) mode=0;; Eco) mode=1;; Balanced) mode=2;; Performance) mode=3;; Gaming) mode=4;; *) return 1;; esac
 hits=0
 curves=0
 before=""
 for folder in "$cpu"/policy*/schedutil "$cpu"/schedutil;do
  [ -d "$folder" ] || continue
  file=$folder/star_profile
  current=$(readval "$file")
  case "$current" in 0|1|2|3|4) ;; *) echo "Profile unavailable on $folder";return 1;; esac
  [ -w "$file" ] || { echo "Read-only policy";return 1; }
  before="$before $file:$current"
 done
 for entry in $before;do
  if ! writeval "${entry%:*}" "$mode";then
   for restore in $before;do writeval "${restore%:*}" "${restore#*:}" || echo 'Check CPU policy';done
   echo "Profile rejected";return 1
  fi
  curves=$((curves+1))
 done
 [ "$curves" -gt 0 ] || { echo "No active schedutil policy";return 1; }
 for folder in "$cpu"/policy*/schedutil "$cpu"/schedutil; do
  [ -d "$folder" ] || continue
  for key in up down; do
   file="$folder/$(printf %s "$key")_rate_limit_us"
   value=$(readval "$file"); num "$value" || continue
   base=$(orig "$(basename "$(dirname "$folder")")-$key" "$value")
   num "$base" || continue
   case "$1-$key" in
    Performance-up) val=$((base*4/5));;
    Performance-down) val=$((base*9/8));;
    Gaming-up) val=$((base*2/3));;
    Gaming-down) val=$((base*5/4));;
    Eco-up) val=$((base*3/2));;
    Eco-down) val=$((base*3/4));;
    *) val=$base;;
   esac
   [ "$val" -gt 0 ] || val=$base
   writeval "$file" "$val" && hits=$((hits+1))
  done
 done
 case "$1" in Eco) ra=128; boost=0; swap=80;; Gaming) ra=512; boost=10; swap=60;; Performance) ra=256; boost=5; swap=70;; *) ra=; boost=; swap=;; esac
 adjust /sys/block/sda/queue/read_ahead_kb read_ahead "$ra"
 adjust /dev/stune/top-app/schedtune.boost top "$boost"
 adjust /dev/stune/top-app/schedtune.prefer_idle idle "$([ "$boost" -gt 0 ] 2>/dev/null && echo 1)"
 if grep -q zram /proc/swaps;then
  [ "$(readval /proc/sys/vm/swappiness)" != 0 ] || swap=
  adjust /proc/sys/vm/swappiness swap "$swap"
 fi
 echo "$1" >state/profile;echo "$1 · $curves curves / $hits timings verified"
}
case "$1" in
 history7) tail -12 state/thermal7 2>/dev/null || echo "Auto history unavailable";;
 switch7)
  case "$2" in wifi7|zstd7|lmk7|doze7) ;; *) exit 1;; esac
  case "$3" in on) [ ! -e state/safe ] || exit 1;touch state/"$2";;
   off) rm -f state/"$2"
    case "$2" in lmk7) lmk7 normal;;wifi7) wifi7 off;;esac;;
   *) exit 1;;esac
  echo "$2 $3 requested";;
 floor7)
  uint6 "$2" || exit 1
  if [ "$2" != 0 ];then
   [ "$2" -le 385000 ] && grep -qw "$2" "$gpu/gpu_freq_table" || exit 1
   [ ! -e state/safe ] || exit 1
  fi
  echo "$2" >"$gpu/gpu_min_clock" && echo "GPU floor $(readval "$gpu/gpu_min_clock")";;
 Stock|Eco|Gaming|Balanced|Performance) profile "$1" && echo "$1" >state/manual;;
 cycle) case "$(cat state/profile 2>/dev/null)" in Gaming) next=Eco;; Eco) next=Balanced;; Balanced) next=Performance;; *) next=Gaming;; esac; sh control.sh "$next";;
 automatic) [ -f state/auto ] || exit 0
 case "$2" in Stock|Eco|Balanced|Performance|Gaming) target=$2;; *) target=$(cat state/manual 2>/dev/null || echo Balanced);; esac
 [ "$target" = "$(cat state/profile 2>/dev/null)" ] || profile "$target";;
 auto) [ ! -f state/safe ] || { echo "Clear safe mode first";exit 1; }
 touch state/auto; echo "Auto on";;
 manual) rm -f state/auto state/telemetry state/session;cleanup7;bg_restore;writeval "$param" 0; profile "$(cat state/manual 2>/dev/null || echo Balanced)";;
 save) cat state/manual 2>/dev/null >state/saved || echo Balanced >state/saved; echo "Profile saved";;
 unlock) rm -f state/safe;echo "Safe mode cleared. Enable Auto manually.";;
 map)
 case "$2" in ''|*[!a-zA-Z0-9_.]*) exit 1;;esac
 case "$3" in Stock|Eco|Balanced|Performance|Gaming|Remove) ;; *) exit 1;;esac
 touch state/apps
 awk -v pkg="$2" '$1!=pkg' state/apps >state/mapping.$$ || exit 1
 [ "$3" = Remove ] || echo "$2 $3" >>state/mapping.$$
 mv state/mapping.$$ state/apps || exit 1
 echo "App profiles updated";;
 mappings) if [ -s state/apps ];then cat state/apps;else echo "No app profiles";fi;;
 adapt|fixed) val=N;[ "$1" = adapt ] && val=Y;writeval "$adaptive" "$val" && echo Verified || echo Unavailable;;
 reset) echo 0 >"$gpu/gpu_min_clock" 2>/dev/null;rm -f state/wifi7 state/zstd7 state/doze7 state/lmk7 state/auto state/nolimit state/nonight state/nolow state/session;cleanup7;bg_restore;writeval "$pocket" N;writeval "$param" 0;writeval "$adaptive" Y;rm -f state/apps state/telemetry state/games state/auto state/saved state/manual; writeval "$age" Y;writeval "$timing" N;profile Balanced; echo "Reboot to reset all session controls";;
 game)
 case "$2" in ''|*[!a-zA-Z0-9_.]*) exit 1;; esac
 grep -Fxq "$2" state/games 2>/dev/null || echo "$2" >> state/games
 echo "Game registered";;
 clear) rm -f state/apps state/games;echo "Game list cleared";;
 ageon|ageoff|timeon|timeoff)
 case "$1" in age*) path=$age;; *) path=$timing;; esac
 case "$1" in *on) v=Y;; *) v=N;; esac
 writeval "$path" "$v" && echo Verified || echo "Control unavailable";;
 options)
 for n in 0 4;do echo "$n $(cat "$cpu/policy$n/scaling_available_frequencies" 2>/dev/null)";done
 echo "gpu $(readval "$gpu/gpu_freq_table")"
 echo "gov $(readval "$gpu/gpu_available_governor")";;
 limit)
 num "$3" || exit 1
 case "$2" in
  0|4) file=$cpu/policy$2/scaling_max_freq
   grep -qw "$3" "$cpu/policy$2/scaling_available_frequencies" || exit 1
   [ "$3" -ge "$(cat "$cpu/policy$2/scaling_min_freq")" ] || exit 1
   max=$(orig "limit$2" "$(cat "$file")")
   [ "$3" -le "$max" ] || { echo "Above initial limit";exit 1; };;
  gpu) file=$gpu/gpu_max_clock
   if [ "$3" != 0 ];then [ "$3" -ge 385000 ] && grep -qw "$3" "$gpu/gpu_freq_table" || exit 1;fi;;
  *) exit 1;;
 esac
 writeval "$file" "$3" && echo OK || echo "Read back: $(readval "$file")";;
 gov) case "$2" in ''|*[!a-zA-Z0-9_]*) exit 1;; esac
 tr ' ' '\n' < "$gpu/gpu_available_governor" |grep -Fxq "$2" && writeval "$gpu/gpu_governor" "$2" && echo OK || echo Unavailable;;
 bbr|cubic|westwood) grep -qw "$1" /proc/sys/net/ipv4/tcp_available_congestion_control && writeval "$tcp" "$1" && echo OK || echo 'TCP unavailable';;
 deadline|cfq|bfq|noop) grep -qw "$1" "$io" && echo "$1" >"$io" && [ "$(active)" = "$1" ] && echo OK || echo 'Scheduler unavailable';;
 wake|sleep) val=0; [ "$1" = wake ] && val=1; writeval "$tap" "$val" && echo OK || echo 'Double tap unavailable';;
 rgb) for val in "$2" "$3" "$4";do num "$val" && [ "$val" -le 40 ] || exit 1; done
 writeval "$rgb" "$((0-$2)) $((0-$3)) $((0-$4))" && echo OK || echo 'RGB unavailable';;
 soundon|soundoff) val=0;[ "$1" = soundon ] && val=1;writeval "$snd/moro_sound" "$val" && echo OK || echo 'Moro unavailable';;
 hp) num "$2" && [ "$2" -ge 90 ] && [ "$2" -le 128 ] || exit 1
 [ "$(readval "$snd/moro_sound")" = 1 ] && writeval "$snd/headphone_gain" "$2 $2" && echo OK || echo 'Enable Moro Sound first';;
 pocketon|pocketoff)
 val=N;[ "$1" = pocketon ] && val=Y
 writeval "$pocket" "$val" && echo Verified || echo "Gesture control unavailable";;
 nighton|nightoff|lowon|lowoff|limiton|limitoff)
 case "$1" in night*) feature=night;;low*) feature=low;;limit*) feature=limit;;esac
 case "$1" in *on) rm -f "state/no$feature";;*) touch "state/no$feature";;esac
 [ "$1" != limitoff ] || bg_restore
 echo Updated;;
 stereo)
 num "$2" && num "$3" && [ "$2" -ge 90 ] && [ "$2" -le 128 ] && [ "$3" -le 40 ] || exit 1
 left=$2;right=$2
 if [ "$3" -lt 20 ];then right=$((right-20+$3));else left=$((left+20-$3));fi
 [ "$(readval "$snd/moro_sound")" = 1 ] && writeval "$snd/headphone_gain" "$left $right" && echo "L $left / R $right" || echo "Enable Moro Sound first";;
 wakes) wakes6;;
 status)
 echo "$(cat state/profile 2>/dev/null || echo Balanced) | $(getprop ro.bootloader) | $(uname -r)"
 for p in "$cpu"/policy*;do [ -f "$p/scaling_cur_freq" ] && echo "$(basename "$p")  $(( $(cat "$p/scaling_cur_freq") / 1000 )) MHz  $(readval "$p/scaling_governor")";done
 for f in "$cpu"/policy*/schedutil "$cpu"/schedutil;do
  [ -e "$f/star_profile" ] && echo "$(basename "$(dirname "$f")") curve $(readval "$f/star_profile") / up $(readval "$f/up_rate_limit_us") / down $(readval "$f/down_rate_limit_us") us"
 done
 if [ -r "$suspend" ];then
  awk '$2>0{printf "Suspend %dh %02dm %02ds / %.1f%% since boot\n",int($1/3600),int($1/60)%60,$1%60,100*$1/$2}' "$suspend"
 fi
 echo "Boot guard $([ -f state/safe ] && echo SAFE || { [ -f state/pending ] && echo monitoring || echo ready; })"
 echo "Adaptive LRU $(readval "$adaptive") / Swappiness $(readval /proc/sys/vm/swappiness)"
 if [ -f state/telemetry ];then
  read -r screen heat valid soc <state/telemetry
  case "$heat" in 4) thermal=hot;; 2) thermal=warm;; *) thermal=normal;; esac
  [ "$valid" = yes ] || thermal="sensor incomplete"
  echo "Screen $screen / $thermal / ~$((soc/1000)) C"
 fi
 bits=$(readval "$param")
 if num "$bits";then
  echo "CPU boost $([ $((bits&8)) -ne 0 ] && echo armed || echo off) / GPU boost $([ $((bits&16)) -ne 0 ] && echo armed || echo off)"
 fi
 echo "Generations $(readval "$age") | Timing $(readval "$timing")"
 if [ -r "$perf" ];then
  awk '{printf "ZRAM reads %s / writes %s\n",$1,$2; if ($3>0)printf "Sync read %.2f us (%s)\n",$4/$3/1000,$3; if ($5>0)printf "Sync write %.2f us (%s)\n",$6/$5/1000,$5}' "$perf"
 fi
 if [ -r /sys/block/zram0/mm_stat ];then
  awk '$2>0{printf "ZRAM ratio %.2fx / %.1f MiB data\n",$1/$2,$1/1048576}' /sys/block/zram0/mm_stat
 fi
 echo "CPU governors  $(readval "$cpu/policy0/scaling_available_governors")"
 battery6;stamp6=$(uptime6)
 drain6
 echo "Session $(cat state/session 2>/dev/null || echo manual) / Battery $capacity%"
 echo "Pocket $(readval "$pocket") / blocked $(readval "$blocked")"
 echo "Night $([ -f state/nonight ] && echo off || echo on) / Low battery $([ -f state/nolow ] && echo off || echo on)"
 echo "Background $([ -e state/nolimit ] && echo off || { [ -s state/bg.orig ] && echo limited || { [ -w "$quota" ] && echo ready || echo unavailable; }; })"
 if num "$bits";then
  echo "Touch $([ $((bits&64)) -ne 0 ] && echo armed || echo off) / GPU idle $([ $((bits&128)) -ne 0 ] && echo on || echo off)"
 fi
 echo "GPU  $(readval "$gpu/gpu_clock") kHz  $(readval "$gpu/gpu_governor")"
 echo "Caps  $(readval "$cpu/policy0/scaling_max_freq") / $(readval "$cpu/policy4/scaling_max_freq") / $(readval "$gpu/gpu_max_clock") kHz"
 temp=$(awk '{printf "%.1f", $1/10}' /sys/class/power_supply/battery/temp 2>/dev/null || echo n/a)
 echo "Battery  $temp C  $(readval /sys/class/power_supply/battery/current_now) mA"
 awk '/^(MemAvailable|MemTotal|SwapFree|SwapTotal):/{printf "%s %d MiB  ",$1,$2/1024} END{print ""}' /proc/meminfo
 report7
 echo "Doze assist $([ -e state/doze7 ] && echo requested || echo off)"
 echo "ZRAM used  $(awk '{print int($3/1048576)}' /sys/block/zram0/mm_stat 2>/dev/null) MiB"
 echo "Read ahead $(readval /sys/block/sda/queue/read_ahead_kb) KiB / Swappiness $(readval /proc/sys/vm/swappiness)"
 echo "Auto $([ -f state/auto ] && echo on || echo off) / Boot $(cat state/saved 2>/dev/null || echo default)"
 echo "TCP  $(readval "$tcp")   I/O  $(active)"
 echo "ZRAM  $(readval /sys/block/zram0/comp_algorithm)"
 echo "RGB  $(readval "$rgb")   DT2W  $(readval "$tap")"
 echo "Moro  $(readval "$snd/moro_sound")   HP  $(readval "$snd/headphone_gain")"
 ;;
 *) exit 1;;
esac


