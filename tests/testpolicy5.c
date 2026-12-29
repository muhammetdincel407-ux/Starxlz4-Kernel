#include <stdio.h>
#include <assert.h>
#define msecs_to_jiffies(x) (x)
#define time_before(a,b) ((long)((a)-(b)) < 0)
#include "star_policy.h"
int main(void){
 unsigned int s,x;
 unsigned long t=0;
 for(s=0;s<64;s++){
   unsigned int last=0;
   for(x=0;x<=100;x++){
    unsigned int now=star_gpu_load(x,s);
    assert(now>=x&&now<=100&&now>=last);
    if(!(s&16)||(s&7))assert(now==x);
    last=now;
   }
   for(x=0;x<=1024;x++){
    unsigned long b=star_burst(x,1024,s,0,200,&t);
    assert(b>=x&&b<=1024);
    if(!(s&8)||(s&7))assert(b==x);
    assert(star_ceiling(x*3000,2300000,4,s)<=2300000);
   }
 }
 assert(star_ceiling(2100000,2300000,4,33)==1469000);
 assert(star_ceiling(1700000,1700000,0,33)==1248000);
 assert(star_ceiling(1700000,1700000,0,0)==1700000);
 assert(star_ceiling(2000000,2300000,4,4)==1640000);
 assert(star_trim(10,4)==0 && star_trim(10,2)==5 && star_trim(-5,4)==-5);
 assert(star_gpu_load(80,24)==90);
 assert(star_burst(600,1000,8,12,400,&t)==650&&t==520);
 assert(star_burst(600,1000,8,60,519,&t)==650);
 assert(star_burst(600,1000,8,60,520,&t)==600);
 assert(star_burst(600,1000,12,10,521,&t)==600);
 puts("PASS CPU/GPU mask sweep, boost expiry and thermal overrides");
}
