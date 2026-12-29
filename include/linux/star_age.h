/* SPDX-License-Identifier: GPL-2.0 */
/* Starxlz4: four generations per evictable 4.9 LRU. pgdat->lru_lock
 * serializes all queue access. No extra bits in struct page. Generation
 * zero is the original list. Splicing changes neither class nor charge.
 */
#ifndef _STAR_AGE_H
#define _STAR_AGE_H
extern bool star_age_enabled;

static inline void star_age_rotate(struct lruvec *v, enum lru_list lru,
                                   unsigned long now)
{
        struct list_head *g = v->star_young[lru];
        unsigned long elapsed = now - v->star_stamp[lru];
        unsigned int ticks;

        if (elapsed < HZ)
                return;
        ticks = elapsed >= 3 * HZ ? 3 : elapsed / HZ;
        v->star_stamp[lru] = now;
        while (ticks--) {
                list_splice_init(&g[0], &v->lists[lru]);
                list_splice_init(&g[1], &g[0]);
                list_splice_init(&g[2], &g[1]);
        }
}

static inline void star_age_drain(struct lruvec *v, enum lru_list lru)
{
        int i;

        for (i = 0; i < 3; ++i)
                list_splice_init(&v->star_young[lru][i], &v->lists[lru]);
}

static inline struct list_head *star_age_target(struct lruvec *v,
                                    enum lru_list lru, struct page *page)
{
        if (lru >= LRU_UNEVICTABLE || !READ_ONCE(star_age_enabled))
                return &v->lists[lru];
        star_age_rotate(v, lru, jiffies);
        /* A reused page gets the youngest generation. Avoid admitting
         * streaming reads at the same priority as workingset refaults. */
        if (is_active_lru(lru) || PageReferenced(page))
                return &v->star_young[lru][2];
        if (PageWorkingset(page) || !is_file_lru(lru))
                return &v->star_young[lru][1];
        return &v->star_young[lru][0];
}

/* Never hide pages from direct reclaim or hard pressure. If no cold
 * entries remain, take the oldest nonempty cohort immediately. */
static inline bool star_age_ready(struct lruvec *v, enum lru_list lru)
{
        int i;

        if (!list_empty(&v->lists[lru]))
                return true;
        if (lru >= LRU_UNEVICTABLE)
                return false;
        for (i = 0; i < 3; ++i) {
                struct list_head *q = &v->star_young[lru][i];

                if (!list_empty(q)) {
                        list_splice_init(q, &v->lists[lru]);
                        return true;
                }
        }
        return false;
}
#endif
