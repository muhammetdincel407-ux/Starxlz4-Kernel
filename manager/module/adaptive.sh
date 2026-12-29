# Starxlz4 RC3. Only release settings still owned by this service.
park7=/sys/power/cpuhotplug/big_max_online_cpu
gpu7=/sys/kernel/gpu
boost7=/dev/stune/top-app/schedtune.boost
z7=/sys/block/zram0
lkey7=swap_free_low_percentage
policy7(){
 local node="$1" id7="$2" goal7="$3" old7 set7 now7 f7="state/$2.rc7"
 [ -r "$node" ] && [ -w "$node" ] || return 0
 read -r now7 <"$node" || return 0
 old7=$now7
 if [ -s "$f7" ];then
  read -r old7 set7 <"$f7"
  if [ "$now7" != "$set7" ];then rm -f "$f7";return 0;fi
 fi
 if [ -z "$goal7" ];then
  [ -s "$f7" ] || return 0
  echo "$old7" >"$node" && rm -f "$f7"
  return 0
 fi
 [ "$now7" != "$goal7" ] || return 0
 if [ "$id7" = big ];then
  uint6 "$old7" && [ "$goal7" -lt "$old7" ] || { policy7 "$node" big "";return 0; }
 fi
 echo "$old7 $goal7" >"$f7"
 echo "$goal7" >"$node" || rm -f "$f7"
}
wifi7(){
 local idx7 prev7
 [ -e state/wifiowned ] || { [ "$1" = on ] && [ -e state/wifi7 ]; } || return 0
 [ -r /sys/class/net/wlan0/ifindex ] || return 0
 read -r idx7 </sys/class/net/wlan0/ifindex
 uint6 "$idx7" || return 0
 if [ -s state/wifiowned ];then
  read -r prev7 <state/wifiowned
  if [ "$prev7" != "$idx7" ];then rm -f state/wifiowned;return 0;fi
 fi
 if [ "$1" = on ] && [ -e state/wifi7 ];then
  if [ "$(./wlan7 "$idx7" '?')" = 0 ];then
   ./wlan7 "$idx7" 1 && echo "$idx7" >state/wifiowned
  fi
 elif [ -s state/wifiowned ];then
  ./wlan7 "$idx7" 0 && rm -f state/wifiowned
 fi
 return 0
}
lmk7(){
 local cur7 orig7 goal7
 [ -s state/lmk.rc7 ] || [ -e state/lmk7 ] || return 0
 command -v device_config >/dev/null || return 0
 [ -r /system/etc/init/lmkd.rc ] && grep -q "lmkd_native.$lkey7=" /system/etc/init/lmkd.rc || return 0
 cur7=$(device_config get lmkd_native "$lkey7" 2>/dev/null)
 if [ -s state/lmk.rc7 ];then
  read -r orig7 goal7 <state/lmk.rc7
  [ -n "$cur7" ] || return 0
  if [ "$cur7" != "$goal7" ];then rm -f state/lmk.rc7 state/lmk7;return 0;fi
  if [ "$1" != high ] || [ ! -e state/lmk7 ];then
   if [ "$orig7" = null ];then device_config delete lmkd_native "$lkey7"
   else device_config put lmkd_native "$lkey7" "$orig7";fi
   [ "$(device_config get lmkd_native "$lkey7")" != "$goal7" ] && rm -f state/lmk.rc7
  fi
 elif [ "$1" = high ] && [ -e state/lmk7 ];then
  orig7=$cur7
  if [ "$cur7" = null ];then cur7=$(getprop ro.lmk.swap_free_low_percentage);fi
  uint6 "$cur7" && [ "$cur7" -ge 1 ] && [ "$cur7" -le 25 ] || return 0
  goal7=$((cur7+2))
  echo "$orig7 $goal7" >state/lmk.rc7
  device_config put lmkd_native "$lkey7" "$goal7" || rm -f state/lmk.rc7
 fi
 return 0
}
cleanup7(){
 policy7 "$park7" big ""
 policy7 /dev/stune/background/schedtune.prefer_idle bgidle ""
 for p7 in /sys/class/misc/mali0/device/power/control /sys/bus/platform/devices/*.gpu/power/control;do
  [ -e "$p7" ] || continue
  policy7 "$p7" mali "";break
 done
 wifi7 off
 lmk7 normal
 rm -f state/armed7
}
zgoal7(){
 # Swappiness follows compression efficiency, PSI and occupancy without swapoff.
 awk -v goal="$1" -v pressure="$2" -v total="$3" '{
 if(goal>0 && total>0 && $1>0 && $3>0){
 if($1/total>=0.85 || $1/$3<1.3)goal-=15
 else if(pressure>=5 && $1/$3>=2 && $1/total<0.65)goal+=10
 if(goal<1)goal=1;if(goal>200)goal=200}
 print int(goal);exit}' "$z7/mm_stat"
}
tick7(){
 local cap7="" idle7="" pm7="" w7=off p7
 if [ "$valid" = yes ];then
  if [ "$tick6" = 1 ] || [ ! -s state/thermal7 ];then
   echo "$(date +%m-%dT%H:%M) $soc $bat $session" >>state/thermal7
   tail -120 state/thermal7 >state/h7 && mv state/h7 state/thermal7
  fi
 fi
 if [ "$curr" != Stock ];then
  if [ "$screen" = off ];then
   cap7=2;idle7=0;pm7=auto
   [ "$session" != night ] || cap7=1
   if [ "$power" = Discharging ] && [ "$wake" = Asleep ];then w7=on;fi
  elif [ "$heat" = 4 ] || [ "$low" = yes ];then cap7=2;idle7=0
  elif [ "$heat" = 2 ];then cap7=3;idle7=0
  elif [ "$curr" = Gaming ];then idle7=0;fi
 fi
 policy7 "$park7" big "$cap7"
 policy7 /dev/stune/background/schedtune.prefer_idle bgidle "$idle7"
 for p7 in /sys/class/misc/mali0/device/power/control /sys/bus/platform/devices/*.gpu/power/control;do
  [ -e "$p7" ] || continue
  policy7 "$p7" mali "$pm7";break
 done
 wifi7 "$w7"
 if [ "$screen" = on ] && [ "$valid" = yes ] && [ "$heat" = 0 ] && [ "$low" = no ];then
  case "$curr" in Balanced|Performance|Gaming) echo "$stamp6 $curr $app" >state/armed7;return 0;;esac
 fi
 rm -f state/armed7
}
report7(){
 echo "M3 budget $(readval "$park7") / GPU floor $(readval "$gpu7/gpu_min_clock")"
 echo "Health $(readval /sys/class/power_supply/battery/health) / cycles $(readval /sys/class/power_supply/battery/cycle_count)"
 echo "Full / design (raw) $(readval /sys/class/power_supply/battery/charge_full) / $(readval /sys/class/power_supply/battery/charge_full_design)"
 for r7 in cpu memory io;do
  awk -v name="$r7" '/^some /{print "PSI "name" "$2;exit}' "/proc/pressure/$r7" 2>/dev/null
 done
 echo "DAMON $(readval /sys/kernel/debug/damon/monitor_on)"
 for r7 in wifi7 lmk7 zstd7;do echo "${r7%7} $([ -e state/$r7 ] && echo requested || echo off)";done
 [ ! -s state/lmk.rc7 ] || echo "LMKD override present"
 [ ! -s state/lastpulse ] || cat state/lastpulse
 return 0
}
