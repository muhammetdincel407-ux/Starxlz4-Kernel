# Source provenance

Starxlz4 Kernel v1.0 RC3 for Exynos 9810 is derived from [duhansysl/exynos9810-kernel V1.16](https://github.com/duhansysl/exynos9810-kernel/tree/V1.16). The upstream history remains the parent of this branch. The root Linux license and upstream notices remain in place.

- The local standard [KernelSU](https://github.com/tiann/KernelSU) 3.3.2 port includes Linux 4.9 compatibility work in KernelSU/kernel/compat49 and ARM64 integration. Its license is in KernelSU/kernel/LICENSE. The official Android Manager is separate.
- The virtual address monitor adapts Linux v5.15 mm/damon and the corresponding headers. See [Linux v5.15 DAMON](https://github.com/torvalds/linux/tree/v5.15/mm/damon).
- Starxlz4 modifications include panel brightness behavior based on DS-ACK 1.12, CPU and GPU policies, four-generation aging, ZRAM statistics, device configurations, Manager controls and packaging tools. See CHANGELOG.md and the Git diff from V1.16.
- Historical configuration deltas record changes in enabled options only. The active configurations are in configs/.
- The original boot ramdisk is a separate input. Private ROM files, other projects, build logs and binary releases are excluded.
