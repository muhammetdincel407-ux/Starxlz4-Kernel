# Starxlz4 Kernel 1.0 RC3 · Standard KernelSU 3.3.2 for Linux 4.9

Starxlz4 · Samsung Exynos 9810 · Linux 4.9.337 · One UI 6 / 7 / 8 / 9

**Supported One UI versions** — One UI 6, One UI 7, One UI 8 and One UI 9

Starxlz4 brings standard KernelSU 3.3.2 to the Exynos Galaxy S9, S9+ and Note9, including Korean variants. Feature availability depends on the ROM and device drivers.

## What's changed since DS-ACK V1.16

- **Performance** — Separate CPU frequency curves for the Cortex-A55 and Exynos M3 clusters, adaptive touch boost and temperature-aware gaming profiles.
- **Memory** — Four-generation page aging, a Linux 5.15 DAMON backport and ZRAM tuning based on memory pressure.
- **Power** — Screen-off CPU limits, automatic night and low-battery modes, and battery drain monitoring.
- **Display and audio** — Brightness handling adapted from DS-ACK 1.12, proximity filtering for wake gestures and wired headphone balance.
- **Controls** — The optional Starxlz4 Manager WebUI provides per-app profiles, GPU frequency controls and thermal history.

See the [full changelog](CHANGELOG.md) for implementation details.

## Supported devices

| Galaxy | International | Korea | Device |
| --- | --- | --- | --- |
| S9 | G960F | G960N | starlte |
| S9+ | G965F | G965N | star2lte |
| Note9 | N960F | N960N | crownlte |

Only these Exynos models are targeted. Snapdragon devices are excluded.

## Upstream

Based on [DS-ACK V1.16 by duhansysl](https://github.com/duhansysl/exynos9810-kernel/tree/V1.16) at commit 47c4430e1b2f. The Linux source tree is at the repository root.

The kernel and control module build directly from this repository. Repacking a complete boot image additionally requires the matching local ramdisk, which the included extractor verifies against the release digest.

## Root integration

This variant uses the local standard KernelSU 3.3.2 port for Linux 4.9. Use the official KernelSU Android Manager (me.weishu.kernelsu) separately. The included Starxlz4 Manager is an optional module for performance controls. The Android APK is not included. Before switching, keep a Boot backup and disable old root modules. The original RC3 source package remains separate. Runtime root detection and physical boot are unverified.

## Build on Linux

From the extracted repository root, use Bash and a case-sensitive filesystem with symlinks. See [build requirements](BUILD.md) first.

```sh
bash tests/run.sh
bash build.sh N960F
python3 packaging/package.py manager
```

To build the entire release instead, run the following commands.

```sh
bash build.sh all
python3 packaging/extract_ramdisk.py /path/to/original-RC3-boot.img
python3 packaging/package.py universal manager
python3 tests/installer.py
```

Outputs are placed in `out/`. These commands do not flash a device. The recovery installer replaces the entire Boot partition including its ramdisk. Keep a restorable backup before testing any new build.

## Source map

| Path | Contents |
| --- | --- |
| Repository root | DS-ACK based 4.9.337 kernel with the Starxlz4 changes applied |
| KernelSU/ | Integrated KernelSU kernel source and UAPI. The relative link from drivers/kernelsu must be preserved |
| configs/ | Six complete RC3 kernel configurations and six release input defconfigs |
| manager/module/ | Root module scripts, settings, WebUI and boot guard |
| manager/native/ | ARM64 Wi-Fi helper and nl80211 header |
| packaging/ | Boot image builder, device tree identifiers, ramdisk checksum and installer template |
| tests/ | Host policy tests, configuration checks and simulated recovery tests |
| docs/ | Release guides and source notes |
| history/ | Per-model configuration deltas |

Read [CHANGELOG.md](CHANGELOG.md) for the development history and [the RC3 guide](docs/guide-rc3.txt) for optional controls, units, thresholds and limitations. [Source notes](docs/SOURCES.md) describe the source layout.

## Attribution and redistribution

Project integration and modifications by Starxlz4. Credit remains with the Linux, Samsung, DS-ACK, KernelSU and other upstream contributors for their respective work. See [Linux COPYING](COPYING), [KernelSU LICENSE](KernelSU/kernel/LICENSE) and individual file notices. The top-level LICENSE is a copy of Linux COPYING. The package retains third-party notices. Review separate distribution rights for the binary boot ramdisk and other upstream components before any public release.
