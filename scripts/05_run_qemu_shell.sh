#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
KERNEL_IMAGE="${KERNEL_IMAGE:-$PWD/prebuilt/kernel/Image-6.6.141-arm64-mte}"
INITRD="${INITRD:-$PWD/prebuilt/initramfs/shell-initramfs.cpio.gz}"
if [ ! -f "$INITRD" ]; then
  echo "Missing $INITRD, run: scripts/04b_build_shell_initramfs.sh" >&2
  exit 1
fi
exec qemu-system-aarch64 \
  -machine virt,mte=on \
  -cpu max \
  -m "${MEM:-1024}" \
  -smp "${SMP:-1}" \
  -nographic \
  -kernel "$KERNEL_IMAGE" \
  -initrd "$INITRD" \
  -append "console=ttyAMA0 earlycon=pl011,0x09000000 loglevel=8 nokaslr panic=-1 init=/init kasan=on"
