#!/usr/bin/env bash
# Modified by Starxlz4 on 2026-12-29 for the Exynos 9810 RC3 release.
set -eu
cd "$(dirname "$0")"
exec bash build.sh "$@"
