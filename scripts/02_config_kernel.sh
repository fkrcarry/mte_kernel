#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
KERNEL_DIR="${KERNEL_DIR:-$PWD/src/linux}"
OUT_DIR="${OUT_DIR:-$PWD/build/kernel-arm64-mte}"
mkdir -p "$OUT_DIR" logs
make -C "$KERNEL_DIR" O="$OUT_DIR" ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- defconfig

CONFIG_TOOL="$KERNEL_DIR/scripts/config"
# Baseline MTE support for userspace: kernel advertises HWCAP2_MTE when hardware/QEMU has MTE.
"$CONFIG_TOOL" --file "$OUT_DIR/.config" -e ARM64_MTE
# Keep the QEMU boot simple and observable.
"$CONFIG_TOOL" --file "$OUT_DIR/.config" -e IKCONFIG -e IKCONFIG_PROC -e DEVTMPFS -e DEVTMPFS_MOUNT -e PROC_FS -e SYSFS -e TMPFS
"$CONFIG_TOOL" --file "$OUT_DIR/.config" -e VIRTIO -e VIRTIO_MMIO -e SERIAL_AMBA_PL011 -e SERIAL_AMBA_PL011_CONSOLE
# Hardware tag-based KASAN is the kernel-memory-protection side of MTE. Enable if this kernel/toolchain accepts it.
"$CONFIG_TOOL" --file "$OUT_DIR/.config" -e KASAN || true
"$CONFIG_TOOL" --file "$OUT_DIR/.config" -d KASAN_GENERIC -d KASAN_SW_TAGS || true
"$CONFIG_TOOL" --file "$OUT_DIR/.config" -e KASAN_HW_TAGS || true
"$CONFIG_TOOL" --file "$OUT_DIR/.config" -e KASAN_INLINE || true
"$CONFIG_TOOL" --file "$OUT_DIR/.config" -e KASAN_VMALLOC || true

make -C "$KERNEL_DIR" O="$OUT_DIR" ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- olddefconfig
{
  echo "# Selected kernel config"
  grep -E 'CONFIG_(ARM64_MTE|KASAN|KASAN_HW_TAGS|KASAN_SW_TAGS|KASAN_GENERIC|KASAN_INLINE|KASAN_VMALLOC|IKCONFIG|DEVTMPFS|PROC_FS|SYSFS|TMPFS|VIRTIO|VIRTIO_MMIO)=' "$OUT_DIR/.config" || true
} | tee logs/02_kernel_config.log
