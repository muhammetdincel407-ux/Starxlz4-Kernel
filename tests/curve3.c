/* Exynos 9810: leave idle and saturation unchanged. Adjust the
 * middle of the utilization curve independently on A55 and M3.
 * All slopes are positive and limits remain with cpufreq/thermal.
 */
static inline unsigned long star_curve(unsigned long util, unsigned long cap,
                                      unsigned int cpu, unsigned int mode)
{
        unsigned long span;
        int gain;

        if (!mode || util >= cap || !util)
                return util;
        span = util < cap - util ? util : cap - util;
        switch (mode) {
        case 1: gain = cpu < 4 ? -6 : -14; break; /* Eco */
        case 2: gain = cpu < 4 ? 4 : -4; break;   /* Balanced */
        case 3: gain = cpu < 4 ? 9 : 6; break;    /* Performance */
        case 4: gain = cpu < 4 ? 10 : 12; break;  /* Gaming */
        default: return util;
        }
        if (gain < 0)
                return util - span * (-gain) / 100;
        return util + span * gain / 100;
}


int main(void){
 unsigned int cap,mode,cpu,u;
 for(cap=1;cap<=1024;cap++)
 for(mode=0;mode<=5;mode++)
 for(cpu=0;cpu<8;cpu+=4){
 unsigned long prev=0;
 for(u=0;u<=cap;u++){
 unsigned long cur=star_curve(u,cap,cpu,mode);
 if(cur<prev||cur>cap||((!u||u==cap||mode==0||mode==5)&&cur!=u))return 1;
 prev=cur;
 }}
 return 0;
}
