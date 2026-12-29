/* SPDX-License-Identifier: GPL-2.0 */
#ifndef STAR_POLICY_H
#define STAR_POLICY_H
#define STAR_OFF 1U
#define STAR_WARM 2U
#define STAR_HOT 4U
#define STAR_CPU 8U
#define STAR_GPU 16U
#define STAR_LIMIT 32U
#define STAR_TOUCH 64U
#define STAR_IDLE 128U

static inline unsigned long star_contact(unsigned long util, unsigned long cap,
                                         unsigned int state, int repeated)
{
        if (!(state & STAR_TOUCH) || (state & (STAR_OFF | STAR_HOT | STAR_WARM)) ||
            !util || util >= cap)
                return util;
        return util + (cap - util) / (repeated ? 6 : 10);
}

static inline unsigned int star_idle_load(unsigned int load, unsigned int state,
                                         unsigned int *samples)
{
        if (!(state & STAR_IDLE) || load > 12) {
                *samples = 0;
                return load;
        }
        if (*samples < 3)
                ++*samples;
        return *samples >= 3 ? load / 2 : load;
}

static inline unsigned int star_gpu_load(unsigned int load, unsigned int state)
{
        unsigned int delta;

        if (!(state & STAR_GPU) || (state & (STAR_OFF | STAR_WARM | STAR_HOT)) ||
            load <= 55 || load >= 100)
                return load;
        delta = (load - 55) / 2;
        if (delta > 10)
                delta = 10;
        return load + delta > 100 ? 100 : load + delta;
}
static inline int star_trim(int boost, unsigned int state)
{
        if (boost <= 0)
                return boost;
        if (state & STAR_HOT)
                return 0;
        return state & STAR_WARM ? boost / 2 : boost;
}
static inline unsigned long star_burst(unsigned long util, unsigned long cap,
                                      unsigned int state, unsigned int last,
                                      unsigned long now, unsigned long *until)
{
        unsigned int pct;
        if (!cap || util >= cap || !(state & STAR_CPU) ||
            (state & (STAR_OFF | STAR_WARM | STAR_HOT))) {
                *until = 0;
                return util;
        }
        pct = util * 100 / cap;
        if (pct >= 35 && pct >= last + 18)
                *until = now + msecs_to_jiffies(120);
        if (*until && time_before(now, *until) && pct >= 25)
                util += (cap - util) / 8;
        return util;
}
static inline unsigned int star_ceiling(unsigned int freq, unsigned int cap,
                                        unsigned int cpu, unsigned int state)
{
        unsigned int limit = cap;
        if ((state & (STAR_LIMIT | STAR_OFF)) == (STAR_LIMIT | STAR_OFF))
                limit = cpu < 4 ? 1248000U : 1469000U;
        if (state & STAR_HOT)
                freq = freq * (cpu < 4 ? 93U : 82U) / 100;
        else if ((state & STAR_WARM) && cpu >= 4)
                freq = freq * 94U / 100;
        return freq > limit ? limit : freq;
}
#endif
