#!/system/bin/sh
umask 077
cd /data/adb/modules/starxlz4_mgr || exit 1
case "$(uname -r)" in *Starxlz4-v1.0-RC3-KSU332*) ;; *) exit 0;; esac
sh post-fs-data.sh || exit 1
. ./logic.sh || exit 1
. ./extras.sh || exit 1
. ./adaptive.sh || exit 1
boot6=$(cat /proc/sys/kernel/random/boot_id)
[ -n "$boot6" ] || exit 1
if [ "$(cat state/boot 2>/dev/null)" != "$boot6" ];then
 rm -f state/big.rc7 state/mali.rc7 state/bgidle.rc7 state/pulse.rc7 state/launch7 state/armed7 state/wifiowned state/lastpulse state/bg.orig state/discharge state/session
fi
bg_restore
trap 'cleanup7; bg_restore' EXIT
trap 'exit 0' TERM INT
low=no
lastsession=
tick6=0
until [ "$(getprop sys.boot_completed)" = 1 ];do sleep 8;done
sleep 15
rm -f state/armed7
lmk7 normal
rm -f state/pulse.rc7.lock
sh pulse.sh launch $$ &
sh pulse.sh worker $$ &
idleSince=0
lastLmk=0
if [ ! -f state/safe ];then
 saved=$(cat state/saved 2>/dev/null)
 case "$saved" in Stock|Eco|Balanced|Gaming|Performance) sh control.sh "$saved";; esac
fi
param=/sys/module/cpufreq_schedutil/parameters/star_state
swap=/proc/sys/vm/swappiness
previous=
game=no
heat=0
stable=0
zones=
for f in /sys/class/thermal/thermal_zone*/type;do
 [ -r "$f" ] || continue
 read -r name < "$f"
 case "$name" in BIG|LITTLE|G3D|big|little|g3d) zones="$zones $(dirname "$f")/temp";;esac
done
while [ ! -e disable ] && [ ! -e remove ];do
 if [ "$stable" -lt 120 ];then
  stable=$((stable+6))
 else
  [ ! -f state/pending ] || rm -f state/pending
 fi
 battery6;stamp6=$(uptime6)
 if [ "$tick6" = 0 ] || [ "$power" != "$waspower" ];then drain6 >/dev/null;fi
 waspower=$power;tick6=$(((tick6+1)%10))
 if [ ! -f state/auto ] || [ -f state/safe ];then cleanup7;bg_restore;summary=;lastsession=;lastsoc=;sleep 6;continue;fi
 target=base
 screen=unknown
 wake=$(dumpsys power |sed -n 's/.*mWakefulness=\([A-Za-z]*\).*/\1/p'|head -1)
 case "$wake" in
 Asleep|Dozing) screen=off;target=Eco;;
 Awake)
  screen=on
  app=$(dumpsys activity activities |sed -nE 's/.*(mResumedActivity|topResumedActivity|ResumedActivity).* u[0-9]+ ([a-zA-Z0-9_.]+)\/.*/\2/p'|head -1)
  if [ "$app" != "$previous" ];then
   previous=$app
   game=no
   if [ -n "$app" ] && dumpsys package "$app" |grep -Eq 'category=0([^0-9]|$)|CATEGORY_GAME|[[:space:]]IS_GAME[[:space:]]';then game=yes;fi
  fi
  target=$(resolve_app "$app" "$game");;
 esac
 soc=0;valid=yes;seen=0
 for f in $zones;do
  read -r t < "$f" || { valid=no;continue; }
  case "$t" in ''|*[!0-9]*) valid=no;continue;; esac
  [ "$t" -gt 150 ] || t=$((t*1000))
  [ "$t" -ge 1000 ] && [ "$t" -lt 150000 ] || { valid=no;continue; }
  seen=$((seen+1))
  [ "$t" -le "$soc" ] || soc=$t
 done
 [ "$seen" -ge 3 ] || valid=no
 bat=0
 read -r bat </sys/class/power_supply/battery/temp || bat=0
 case "$bat" in ''|*[!0-9]*) bat=0;;esac
 [ "$bat" -gt 0 ] && [ "$bat" -lt 900 ] || valid=no
 heat=$(thermal_level "$soc" "$bat" "$heat")
 if [ "$target" = base ] && [ "$(cat state/manual 2>/dev/null)" = Gaming ];then target=Gaming;fi
 if [ "$target" = Gaming ] && [ "$heat" = 0 ] && { [ "$soc" -ge 66000 ] || [ "$bat" -ge 390 ]; };then heat=2;fi
 predict6
 session=normal
 if [ "$forecast" = yes ] && [ "$heat" = 0 ];then heat=2;session=forecast;fi
 if [ "$power" != Discharging ] || [ -z "$capacity" ] || [ -e state/nolow ];then low=no
 elif [ "$capacity" -le 20 ];then low=yes
 elif [ "$capacity" -ge 25 ];then low=no;fi
 if [ "$screen" = off ];then
  session=idle
  hour=$(date +%H |sed 's/^0//')
  if [ ! -e state/nonight ] && uint6 "$hour" && { [ "$hour" -ge 23 ] || [ "$hour" -lt 7 ]; };then session=night;fi
 elif [ "$low" = yes ];then session=low;target=Eco
 elif [ "$target" = Gaming ] && [ "$heat" = 0 ];then session=game;fi
 if [ "$heat" = 4 ];then target=Eco;session=hot;fi
 if [ "$heat" = 2 ] && [ "$session" = normal ];then session=warm;fi
 if [ "$target" = Gaming ] && { [ "$heat" = 2 ] || [ "$valid" != yes ]; };then target=Balanced;session=warm;fi
 sh control.sh automatic "$target"
 curr=$(cat state/profile 2>/dev/null || echo Balanced)
 mask=$(policy_bits "$heat" "$screen" "$curr" "$valid")
 if [ -f state/auto ] && [ ! -f state/safe ];then
  if [ "$curr" != Stock ];then
   mask=$((mask+128))
   if [ "$valid" = yes ] && [ "$heat" = 0 ] && [ "$screen" = on ] && [ "$curr" != Eco ];then mask=$((mask+64));fi
  fi
  case "$session" in
   game|night|low) bg_apply "$session";;
   *) bg_restore;;
  esac
  if [ "$lastsession" != "$session" ] || [ ! -s state/session ];then
   echo "$session" >state/session;lastsession=$session
  fi
  tick7
  if [ "$screen" = off ] && [ "$power" = Discharging ] && [ "$wake" = Asleep ];then
   [ "$idleSince" != 0 ] || idleSince=$stamp6
   if [ -e state/doze7 ] && [ "$idleSince" -gt 0 ] && [ $((stamp6-idleSince)) -ge 180 ];then
    if [ "$(cmd deviceidle get light)" = INACTIVE ] && dumpsys power |grep -q 'mIsPowered=false' && ! dumpsys audio |grep -q 'state:started';then
     cmd deviceidle step light >/dev/null
    fi
    idleSince=-1
   fi
  else idleSince=0;fi
  read_ahead6
  echo "$mask" >"$param" || exit 1
  sample="$screen $heat $valid $((soc/5000))"
  if [ "$sample" != "$summary" ] || [ ! -s state/telemetry ];then
   summary=$sample
   echo "$screen $heat $valid $soc" >state/telemetry.tmp && mv state/telemetry.tmp state/telemetry
  fi
  if [ -s state/swap.orig ] && grep -q zram /proc/swaps;then
   avail=$(awk '/^MemTotal:/{t=$2}/^MemAvailable:/{a=$2}END{if(t>0&&a>0)print int(100*a/t)}' /proc/meminfo)
   psi=$(awk '/^some /{split($2,x,"=");print int(x[2]);exit}' /proc/pressure/memory 2>/dev/null)
   read -r orig <state/swap.orig
   case "$orig" in ''|*[!0-9]*) sleep 6;continue;; esac
   if [ -f state/auto ] && [ -n "$avail" ] && [ "$orig" -le 200 ];then
    goal=$(swap_target "$curr" "$avail" "$(echo "$psi"|awk '{print int($1)}')" "$orig")
    if [ "$curr" != Stock ] && [ -r "$z7/mm_stat" ] && [ -r "$z7/disksize" ];then
     new7=$(zgoal7 "$goal" "$psi" "$(cat "$z7/disksize")")
     uint6 "$new7" && goal=$new7
    fi
    if [ $((stamp6-lastLmk)) -ge 60 ];then
     lastLmk=$stamp6
     if [ "$curr" != Stock ] && [ "$avail" -le 12 ] && [ "$psi" -ge 10 ];then lmk7 high
     elif [ "$avail" -ge 18 ] || [ "$psi" -lt 5 ] || [ "$curr" = Stock ];then lmk7 normal;fi
    fi
    read -r now <"$swap"
    [ "$now" = "$goal" ] || echo "$goal" >"$swap"
   fi
  fi
 fi
 if [ "$screen" = off ] && [ "$stable" -ge 120 ];then sleep 12;else sleep 6;fi
done
echo 0 >"$param"
