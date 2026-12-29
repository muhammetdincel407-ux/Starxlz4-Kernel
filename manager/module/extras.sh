#!/system/bin/sh
pocket=/sys/module/wake_gestures/parameters/star_pocket
blocked=/sys/module/wake_gestures/parameters/star_blocked
battery=/sys/class/power_supply/battery
queue=/sys/block/sda/queue/read_ahead_kb
bg=/dev/cpuctl/background
quota=$bg/cpu.cfs_quota_us
period=$bg/cpu.cfs_period_us
uint6(){ case "$1" in ''|*[!0-9]*) return 1;; esac; }
uptime6(){ read -r now6 rest6 </proc/uptime || return 1;echo "$now6"|cut -d. -f1; }
battery6(){
 capacity=;power=
 [ ! -r "$battery/capacity" ] || read -r capacity <"$battery/capacity"
 [ ! -r "$battery/status" ] || read -r power <"$battery/status"
 if ! uint6 "$capacity" || [ "$capacity" -gt 100 ];then capacity=;fi
}
drain6(){
 local begin level elapsed delta
 if [ "$power" != Discharging ] || [ -z "$capacity" ] || ! uint6 "$stamp6";then
  [ ! -e state/discharge ] || rm -f state/discharge
  echo "Drain unavailable / $power";return
 fi
 if [ -r state/discharge ];then read -r begin level <state/discharge;fi
 if ! uint6 "$begin" || ! uint6 "$level" || [ "$stamp6" -lt "$begin" ] || [ "$capacity" -gt "$level" ];then
  echo "$stamp6 $capacity" >state/discharge.$$
  mv state/discharge.$$ state/discharge
  begin=$stamp6;level=$capacity
 fi
 elapsed=$((stamp6-begin));delta=$((level-capacity))
 if [ "$elapsed" -lt 600 ];then echo "Drain sampling / $((elapsed/60)) of 10 min"
 else awk -v d="$delta" -v t="$elapsed" 'BEGIN{printf "Drain %.2f %%/h over %d min\n",d*3600/t,int(t/60)}';fi
}
predict6(){
 # Largest observed SoC temperature. Extrapolate twelve seconds and bound spikes.
 forecast=no
 if [ "$valid" = yes ] && uint6 "$lasttime" && uint6 "$stamp6" && uint6 "$lastsoc";then
  interval=$((stamp6-lasttime))
  if [ "$interval" -ge 3 ] && [ "$interval" -le 18 ] && [ "$soc" -ge 60000 ] && [ "$soc" -lt 70000 ] && [ "$soc" -gt "$lastsoc" ] && [ $((soc+(soc-lastsoc)*12/interval)) -ge 70000 ];then
   forecast=yes
  fi
 fi
 if [ "$valid" = yes ];then lastsoc=$soc;lasttime=$stamp6;else lastsoc=;lasttime=;fi
}
bg_restore(){
 local old ours existing
 [ -s state/bg.orig ] || return 0
 read -r old ours <state/bg.orig || return 1
 [ "$old" = -1 ] || uint6 "$old" || return 1
 [ -w "$quota" ] && read -r existing <"$quota" || return 1
 if [ "$ours" = "$existing" ];then echo "$old" >"$quota" || return 1;fi
 rm -f state/bg.orig
}
bg_apply(){
 local existing per desired
 if [ "$1" = normal ] || [ -e state/nolimit ];then bg_restore;return;fi
 [ -r "$period" ] && [ -w "$quota" ] || return 0
 read -r per <"$period" && read -r existing <"$quota" || return 0
 uint6 "$per" && [ "$per" -ge 1000 ] && [ "$per" -le 1000000 ] || return 0
 desired=$((per*2))
 [ "$1" != night ] || desired=$per
 if [ -s state/bg.orig ];then
  read -r historical held <state/bg.orig
  [ "$existing" = "$held" ] || return 0
  [ "$desired" != "$held" ] || return 0
  bg_restore || return 0
  read -r existing <"$quota" || return 0
 fi
 [ "$existing" = -1 ] || { uint6 "$existing" && [ "$existing" -gt "$desired" ]; } || return 0
 echo "$existing $desired" >state/bg.orig || return 0
 echo "$desired" >"$quota" || rm -f state/bg.orig
}
read_ahead6(){
 local ios sectors done6 blocks desired actual
 [ -w "$queue" ] && [ -s state/read_ahead.orig ] && [ -r /sys/block/sda/stat ] || return 0
 read -r ios unused sectors remain </sys/block/sda/stat || return 0
 if uint6 "$ios" && uint6 "$sectors" && uint6 "$oldios" && uint6 "$oldsectors";then
  done6=$((ios-oldios));blocks=$((sectors-oldsectors))
  desired=
  case "$session" in night) desired=64;; low|idle) desired=128;; esac
  if [ "$curr" != Stock ] && [ -z "$desired" ] && [ "$done6" -ge 8 ] && [ "$blocks" -ge 0 ];then
   if [ "$blocks" -ge $((128*done6)) ];then desired=512
   elif [ "$blocks" -le $((32*done6)) ];then desired=128
   else desired=256;fi
  fi
  if [ -n "$desired" ] && read -r actual <"$queue" && [ "$actual" != "$desired" ];then echo "$desired" >"$queue";fi
 fi
 oldios=$ios;oldsectors=$sectors
}
wakes6(){
 local file
 for file in /sys/kernel/debug/wakeup_sources /d/wakeup_sources /proc/wakelocks;do
  [ -r "$file" ] || continue
  awk 'NR==1{for(i=1;i<=NF;i++)if($i=="total_time"){col=i;tail=NF-i};next}
  col&&NF>=col+tail{pos=NF-tail;name=$1;for(i=2;i<=NF-tail-col+1;i++)name=name" "$i;gsub(/["~]/,"",name);if($pos+0>0)printf "%.0f %s\n",$pos,name}' "$file" 2>/dev/null |
  sort -rn |head -6|awk -v src="$file" '{n=$1;$1="";printf "%.1f s %s\n",n/(src=="/proc/wakelocks"?1000000000:1000),$0}END{if(!NR)print "No wake time recorded"}'
  return
 done
 echo "Active Android locks / kernel totals unavailable"
 dumpsys power 2>/dev/null |awk '/Wake Locks: size=/{active=1;next} active&&/^$/{exit}
 active&&/WAKE_LOCK/{gsub(/~/," ");print substr($0,1,84);if(++shown>=6)exit} END{if(!shown)print "No active locks reported"}' 
}

