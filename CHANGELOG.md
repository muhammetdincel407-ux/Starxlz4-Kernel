# Starxlz4 development history

V1 to V4 were internal development names. The public release-candidate line starts again at 1.0 RC1. This is a cumulative source export. It does not reconstruct a Git commit history.

## Standard KernelSU variant

- Integrated the local KernelSU 3.3.2 code and Linux 4.9 compatibility sources. Replaced the previous root provider and its call sites. Kept manager authentication and policy support enabled.
- Updated the six configs, kernel release name, module compatibility checks and boot packaging. RC3 scheduling, telemetry, brightness, memory and thermal changes are retained.
- Removed provider-specific legacy module snapshots from this export.

## Base and display

- DS-ACK 1.16 base for Exynos 9810 with SELinux enforcing boot arguments.
- Adapted 1.12-style panel brightness handling in drivers/video/fbdev/exynos/panel/panel_bl.c. Charger and recovery paths retain panel units.
- Separate F and N configurations, camera selection and regional wireless configuration. Per-model boot packaging.

## V1

- Enabled Deadline, TCP BBR, FQ, FQ-CoDel, ZSTD compression and decompression, and xxHash.
- Added CPU, GPU, TCP and storage selection controls in the Manager. Available choices depend on the running drivers.

## V2

- Enabled power-efficient workqueues by default and wake lock garbage collection.
- Extended automatic profiles, frequency caps, display white balance, double-tap wake and Moro Sound controls.

## V3

- Integrated star_profile in kernel/sched/cpufreq_schedutil.c. Separate mid-load curves for Cortex-A55 and Exynos M3. Stock, Eco, Balanced, Performance and Gaming modes.

## V4

- Added four age queues and reclaim handling to the Linux 4.9 memory subsystem. See include/linux/star_age.h and mm/vmscan.c. This custom implementation covers part of the multigenerational LRU idea. Full upstream MGLRU is absent.
- Added LZ4HC, ZRAM measurement controls, block throttling, additional CPU and devfreq governors, MultiQ, SFQ, TBF and CoDel.

## 1.0 RC1

- Thermal-aware boosts, adaptive GPU load, dynamic CPU burst and screen-off CPU requests. Kernel policy hints expire after 30 seconds.
- Per-package profiles, automatic game detection, pressure-aware swappiness and adaptive age queues.
- Suspend duration estimate and module startup guard. The guard requires working module scripts and cannot recover an early kernel panic.

## 1.0 RC2

- Added touch event boosts, proximity-based wake gesture filtering and GPU idle load adjustment.
- Added temperature trend forecasting, game session policy, background CPU quotas, night idle, low battery policy and dynamic read-ahead.
- Added battery drain estimates, wake source reporting and wired Moro Sound stereo balance.

## 1.0 RC3

- Integrated a single-context virtual address DAMON backport from Linux v5.15. Added idle page tracking, debugfs controls and a tracepoint. DAMON defaults off. Physical address monitoring and DAMOS are absent.
- Added Manager-side launch and frame timing boosts, adaptive M3 core budgets, gaming thermal fallback, schedtune adjustments and manual GPU minimum control.
- Added optional Light Doze and wlan0 power saving, thermal history, battery readings, slower screen-off polling and runtime GPU power management requests.
- Added ZRAM efficiency-aware swappiness and optional ZSTD startup and LMKD controls. PSI, BFQ and ZSTD support already existed in the preceding kernel.
- No adaptive undervolting, forced overclock, charge limit or active SUSFS integration.
