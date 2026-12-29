#!/system/bin/sh
# Short foreground boosts, with a fresh thermal lease from the main service.
. ./extras.sh
. ./adaptive.sh
armed7(){
 [ -f state/auto ] && [ ! -f state/safe ] && [ ! -f disable ] && [ ! -f remove ] && [ -s state/armed7 ] || return 1
 read -r when7 mode7 pkg7 <state/armed7 || return 1
 read -r now7 rest7 </proc/uptime || return 1
 now7=${now7%%.*}
 uint6 "$when7" && [ "$now7" -ge "$when7" ] && [ $((now7-when7)) -lt 8 ]
}
release7(){
 if [ -s state/pulse.rc7 ];then
  read -r old7 want7 <state/pulse.rc7
  read -r got7 <"$boost7" && [ "$got7" = "$want7" ] && echo "$old7" >"$boost7"
  rm -f state/pulse.rc7
 fi
}
pulse7(){
 armed7 || return 0
 [ -w "$boost7" ] || return 0
 read -r b7 <"$boost7" && uint6 "$b7" && [ "$b7" -lt 20 ] || return 0
 (set -C; echo "$$" >state/pulse.rc7.lock) 2>/dev/null || return 0
 echo "$b7 20" >state/pulse.rc7
 if echo 20 >"$boost7";then
  echo "Last boost $1 / uptime $now7" >state/lastpulse
  sleep 0.32
 fi
 release7
 rm -f state/pulse.rc7.lock
}
# Exclude startup, stale records, non-presented frames and long pauses.
frames7(){
 awk -v last="$1" 'NR==1{period=$1+0;next}
 NF==3 && $2~/^[0-9]+$/ && $2>0 && $2<9e18{
 if(prev>0 && $2>last && $2-prev>period*1.5 && $2-prev<period*6)miss++
 prev=$2}
 END{if(period>=5000000 && period<=40000000 && prev>0)printf "%.0f %d\n",prev,miss+0}'
}
case "$1" in
 launch)
 logcat -b events -T 1 -v brief wm_create_activity:I am_proc_start:I '*:S' 2>/dev/null |
 while read -r evt7;do
  kill -0 "$2" 2>/dev/null || break
  case "$evt7" in *wm_create_activity*|*am_proc_start*activity*) ;; *)continue;;esac
  armed7 || continue
  [ $((now7-ll7)) -ge 2 ] || continue
  ll7=$now7
  pulse7 launch
 done;;
 worker)
 trap 'if [ "$(cat state/pulse.rc7.lock 2>/dev/null)" = "$$" ];then release7;rm -f state/pulse.rc7.lock;fi' EXIT
 trap 'exit' TERM INT
 while kill -0 "$2" 2>/dev/null && [ ! -e disable ] && [ ! -e remove ];do
  if ! armed7;then lastpkg7=;sleep 2;continue;fi
  if [ "$mode7" = Gaming ] && [ -n "$pkg7" ];then
   if [ "$pkg7" != "$lastpkg7" ] || [ $((now7-probe7)) -ge 15 ];then
    layer7=$(dumpsys SurfaceFlinger --list |awk -v pkg="$pkg7" 'index($0,pkg)&&/SurfaceView/{print;exit}')
    probe7=$now7;lastpkg7=$pkg7;last7=0
   fi
   if [ -n "$layer7" ];then
    data7=$(dumpsys SurfaceFlinger --latency "$layer7" |frames7 "$last7")
    if [ -n "$data7" ];then
     set -- "$1" "$2" $data7
     if [ "$last7" != 0 ] && [ "$4" -ge 3 ] && [ $((now7-lf7)) -ge 3 ];then pulse7 frames;lf7=$now7;fi
     last7=$3
    fi
   fi
  else lastpkg7=;fi
  if [ "$mode7" = Gaming ];then sleep 1;else sleep 3;fi
 done;;
esac
