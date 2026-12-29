#include <stdio.h>
#include <assert.h>
#define msecs_to_jiffies(x) (x)
#define time_before(a,b) ((long)((a)-(b)) < 0)
#include "star_policy.h"
int main(void){
 unsigned int s,n,x;
 for(s=0;s<256;s++)for(x=0;x<=1024;x++){
  unsigned long first=star_contact(x,1024,s,0),more=star_contact(x,1024,s,1);
  assert(first>=x&&more>=first&&more<=1024);
  if(!(s&64)||(s&7)||!x)assert(more==x);
  n=0;
  assert(star_idle_load(x,s,&n)==x);
  assert(star_idle_load(x,s,&n)==x);
  assert(star_idle_load(x,s,&n)==((s&128)&&x<=12?x/2:x));
  assert(star_idle_load(70,s,&n)==70&&n==0);
 }
 assert(star_contact(400,1000,64,0)==460);
 assert(star_contact(400,1000,64,1)==500);
 puts("PASS RC2 adaptive touch and GPU idle");
}
