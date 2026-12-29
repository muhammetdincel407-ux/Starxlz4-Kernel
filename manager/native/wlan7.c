/* Minimal ARM64 nl80211 client for an existing wlan0 station. GPL-2.0 */
typedef unsigned int __u32;typedef unsigned short __u16;typedef unsigned char __u8;typedef signed char __s8;typedef signed int __s32;
#include "nl80211-rc3.h"
typedef unsigned int u32;
typedef unsigned short u16;
typedef unsigned char u8;
static long call(long n,long a,long b,long c,long d,long e,long f){
 register long x0 asm("x0")=a,x1 asm("x1")=b,x2 asm("x2")=c,x3 asm("x3")=d,x4 asm("x4")=e,x5 asm("x5")=f,x8 asm("x8")=n;
 asm volatile("svc 0":"+r"(x0):"r"(x1),"r"(x2),"r"(x3),"r"(x4),"r"(x5),"r"(x8):"memory","cc");
 return x0;
}
struct addr {u16 family,pad;u32 pid,groups;};
struct pkt {u32 len;u16 type,flags;u32 seq,pid;u8 cmd,ver;u16 pad;u8 data[8172];};
struct attr {u16 len,type;u8 data[];};
static struct pkt tx,rx;
static int fd;
static void start(u16 family,u8 cmd){
 tx.len=20; tx.type=family;tx.flags=1;tx.seq++;tx.cmd=cmd;tx.ver=1;
}
static void put(u16 key,const void *val,u16 size){
 struct attr *a=(void *)((u8 *)&tx+tx.len);
 a->len=4+size;a->type=key;
 for(int i=0;i<size;++i)a->data[i]=((const u8 *)val)[i];
 tx.len+=(a->len+3)&~3;
}
static const void *field(u16 key,u16 size){
 for(u32 off=20;off+4<=rx.len;){
  struct attr *a=(void *)((u8 *)&rx+off);
  if(a->len<4||a->len>rx.len-off)return 0;
  if(a->type==key&&a->len==size+4)return a->data;
  off+=(a->len+3)&~3;
 }
 return 0;
}
static int sendreq(int ack){
 struct addr dst={16,0,0,0};u32 sz=sizeof(dst);
 if(ack)tx.flags|=4;
 if(call(206,fd,(long)&tx,tx.len,0,(long)&dst,sz)!=tx.len)return 0;
 long got=call(207,fd,(long)&rx,sizeof(rx),0,(long)&dst,(long)&sz);
 if(got<20||rx.len<20||rx.len>got||rx.seq!=tx.seq||dst.pid||sz!=12)return 0;
 if(ack)return rx.type==2&&*(int *)((u8 *)&rx+16)==0;
 return rx.type==tx.type;
}
static int run(char **argv){
 long timeout[2]={1,0};
 u32 index=0,enable;
 if(!argv[1]||!argv[2]||argv[3])return 2;
 for(char *s=argv[1];*s;++s){
  if(*s<'0'||*s>'9'||index>1000000)return 2;
  index=index*10+*s-'0';
 }
 if(!index||!argv[2][0]||argv[2][1])return 2;
 char mode=argv[2][0];
 if(mode!='0'&&mode!='1'&&mode!='?')return 2;
 fd=call(198,16,3,16,0,0,0);
 if(fd<0||call(208,fd,1,20,(long)timeout,16,0))return 3;
 start(16,3);put(2,"nl80211",8);
 if(!sendreq(0))return 4;
 const u16 *id=field(1,2);if(!id||*id<16)return 5;
 u16 family=*id;
 start(family,NL80211_CMD_GET_INTERFACE);put(NL80211_ATTR_IFINDEX,&index,4);
 if(!sendreq(0))return 6;
 const char *name=field(NL80211_ATTR_IFNAME,6);
 const u32 *kind=field(NL80211_ATTR_IFTYPE,4);
 if(!name||!kind||*kind!=NL80211_IFTYPE_STATION)return 7;
 for(int i=0;i<6;i++)if(name[i]!="wlan0"[i])return 7;
 if(mode!='?'){
  enable=mode=='1'?NL80211_PS_ENABLED:NL80211_PS_DISABLED;
  start(family,NL80211_CMD_SET_POWER_SAVE);put(NL80211_ATTR_IFINDEX,&index,4);put(NL80211_ATTR_PS_STATE,&enable,4);
  if(!sendreq(1))return 8;
  return 0;
 }
 start(family,NL80211_CMD_GET_POWER_SAVE);put(NL80211_ATTR_IFINDEX,&index,4);
 if(!sendreq(0))return 9;
 const u32 *ps=field(NL80211_ATTR_PS_STATE,4);
 if(!ps||*ps>1)return 10;
 return call(64,1,(long)(*ps?"1\n":"0\n"),2,0,0,0)==2?0:11;
}
__attribute__((used)) void invoke(char **args){call(93,run(args),0,0,0,0,0);}
asm(".global _start\n_start:\nadd x0, sp, #8\nbl invoke\nbrk #0\n");

