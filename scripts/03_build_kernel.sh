#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
KERNEL_DIR="${KERNEL_DIR:-$PWD/src/linux}"
OUT_DIR="${OUT_DIR:-$PWD/build/kernel-arm64-mte}"
JOBS="${JOBS:-2}"
mkdir -p logs
make -C "$KERNEL_DIR" O="$OUT_DIR" ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- -j"$JOBS" Image 2>&1 | tee logs/03_build_kernel.log
ls -lh "$OUT_DIR/arch/arm64/boot/Image" | tee -a logs/03_build_kernel.log
