#include <stdbool.h>
#include <stddef.h>
#include <stdio.h>
#include <assert.h>
#include <limits.h>
#define HZ 250UL
#define READ_ONCE(v) (v)
unsigned long jiffies;
struct list_head {struct list_head *next,*prev;};
struct page {struct list_head node;int ref,ws,id,where;};
enum lru_list { IA, AA, IF, AF, LRU_UNEVICTABLE };
struct zone_reclaim_stat {unsigned long recent_scanned[2],recent_rotated[2];};
struct lruvec {struct zone_reclaim_stat reclaim_stat;struct list_head star_young[4][3];unsigned long star_stamp[4];struct list_head lists[5];};
#define is_active_lru(l) ((l)&1)
#define is_file_lru(l) ((l)&2)
#define PageReferenced(p) ((p)->ref)
#define PageWorkingset(p) ((p)->ws)
static void init(struct list_head *h){h->next=h->prev=h;}
static bool list_empty(struct list_head *h){return h->next==h;}
static void list_splice_init(struct list_head *s,struct list_head *d){
 if(list_empty(s))return;
 struct list_head *a=s->next,*b=s->prev;
 b->next=d->next;d->next->prev=b;a->prev=d;d->next=a;init(s);
}
static void add(struct list_head *p,struct list_head *h){
 p->next=h->next;p->prev=h;h->next->prev=p;h->next=p;
}
static void del(struct list_head *p){p->prev->next=p->next;p->next->prev=p->prev;init(p);}
bool star_age_enabled=true;
#include "star_age.h"

#define CONFIG_STAR_LRU_GEN 1
#define SWAP_CLUSTER_MAX 32
static bool star_adaptive=true;
struct scan_control {int priority;};
static void prepare(struct lruvec *lruvec, enum lru_list lru, struct scan_control *sc){
 struct list_head *src=&lruvec->lists[lru];

#ifdef CONFIG_STAR_LRU_GEN
        if (lru < LRU_UNEVICTABLE) {
                if (!READ_ONCE(star_age_enabled) || sc->priority < 4)
                        star_age_drain(lruvec, lru);
                else {
                        int file = is_file_lru(lru) ? 1 : 0;
                        struct zone_reclaim_stat *stat = &lruvec->reclaim_stat;

                        star_age_rotate(lruvec, lru, jiffies);
                        /* Under pressure, fold older cohorts first when
                         * references are sparse. Keep hot pages eligible
                         * through star_age_ready() even during direct reclaim. */
                        if (READ_ONCE(star_adaptive) && sc->priority <= 8 &&
                            stat->recent_scanned[file] >= SWAP_CLUSTER_MAX &&
                            stat->recent_rotated[file] < stat->recent_scanned[file] / 4) {
                                struct list_head *g = lruvec->star_young[lru];

                                list_splice_init(&g[0], src);
                                if (sc->priority <= 6)
                                        list_splice_init(&g[1], src);
                        }
                }
        }
#endif

}
int main(void){
 int enabled,prio,l,hot,ad;
 for(enabled=0;enabled<2;enabled++)for(prio=0;prio<=12;prio++)for(l=0;l<4;l++)for(hot=0;hot<2;hot++)for(ad=0;ad<2;ad++){
  struct lruvec v={0}; struct page pages[3]={0};struct scan_control sc={prio};
  int n=0;
  star_age_enabled=enabled;star_adaptive=ad;
  init(&v.lists[l]);
  for(int i=0;i<3;i++){init(&v.star_young[l][i]);add(&pages[i].node,&v.star_young[l][i]);}
  v.reclaim_stat.recent_scanned[l/2]=100;v.reclaim_stat.recent_rotated[l/2]=hot?40:1;
  prepare(&v,l,&sc);
  for(struct list_head *p=v.lists[l].next;p!=&v.lists[l];p=p->next)n++;
  assert(n==((!enabled||prio<4)?3:(!ad||hot||prio>8)?0:prio<=6?2:1));
  for(int i=0;i<3;i++){assert(star_age_ready(&v,l));assert(v.lists[l].prev==&pages[i].node);del(v.lists[l].prev);}
  assert(!star_age_ready(&v,l));
 }
 puts("PASS adaptive reclaim: 416 pressure, rotation, enable and class combinations");
}
