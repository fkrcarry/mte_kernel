# ARM64 MTE Linux Kernel on QEMU

This repository provides a runnable ARM64 Linux kernel demo for Arm Memory Tagging Extension (MTE). It includes a prebuilt Linux `6.6.141` ARM64 kernel with MTE and hardware tag-based KASAN enabled, plus two initramfs images:

- `prebuilt/initramfs/mte-probe-initramfs.cpio.gz`: automatically runs an MTE verification program.
- `prebuilt/initramfs/shell-initramfs.cpio.gz`: boots into a BusyBox shell inside the QEMU ARM64 kernel.

The host kernel is not modified. Everything runs inside QEMU.

## Quick Start: Boot Interactive Shell

Install QEMU on Ubuntu/Debian:

```bash
sudo apt-get update
sudo apt-get install -y qemu-system-arm
```

Boot the prebuilt MTE kernel:

```bash
./scripts/05b_run_qemu_shell.sh
```

Expected prompt:

```text
/ #
```

Inside the QEMU shell, verify MTE and hardware tag-based KASAN:

```sh
dmesg | grep -E 'Memory Tagging|MTE:|kasan:'
uname -a
cat /proc/cpuinfo
poweroff
```

Expected boot lines include:

```text
CPU features: detected: Memory Tagging Extension
MTE: enabled in synchronous mode at EL1
kasan: KernelAddressSanitizer initialized (hw-tags, mode=sync, vmalloc=on, stacktrace=on)
```

## Quick Start: Automatic MTE Test

```bash
./scripts/05_run_qemu.sh
cat logs/06_mte_highlights.log
```

Expected output includes:

```text
[mte-probe] HWCAP2=... HWCAP2_MTE=yes
[mte-probe] mmap(PROT_MTE)=...
[mte-probe] OK: mismatched tag access trapped
QEMU_EXIT=0
```

## Rebuild from Source

Install dependencies:

```bash
sudo apt-get update
sudo apt-get install -y \
  qemu-system-arm gcc-aarch64-linux-gnu binutils-aarch64-linux-gnu \
  build-essential libncurses-dev flex bison bc openssl libssl-dev \
  libelf-dev dwarves cpio rsync xz-utils ca-certificates wget curl make git python3
```

Rebuild Linux `6.6.141` and rerun the test:

```bash
KERNEL_VERSION=6.6.141 JOBS=2 ./scripts/all.sh
```

Or step by step:

```bash
./scripts/00_env_check.sh
./scripts/01_fetch_kernel.sh 6.6.141
./scripts/02_config_kernel.sh
JOBS=2 ./scripts/03_build_kernel.sh
./scripts/04_build_initramfs.sh
./scripts/04b_build_shell_initramfs.sh
./scripts/05_run_qemu.sh
```

## Key QEMU Command

```bash
qemu-system-aarch64 \
  -machine virt,mte=on \
  -cpu max \
  -m 1024 \
  -smp 1 \
  -nographic \
  -kernel prebuilt/kernel/Image-6.6.141-arm64-mte \
  -initrd prebuilt/initramfs/shell-initramfs.cpio.gz \
  -append "console=ttyAMA0 earlycon=pl011,0x09000000 loglevel=8 nokaslr panic=-1 init=/init kasan=on"
```

## Important Kernel Config

See `configs/linux-6.6.141-arm64-mte.config` and `logs/02_kernel_config.log`.

```text
CONFIG_ARM64_MTE=y
CONFIG_KASAN=y
CONFIG_KASAN_HW_TAGS=y
CONFIG_KASAN_VMALLOC=y
```

## Project Layout

```text
configs/                 Kernel config used for the build
prebuilt/kernel/          Prebuilt ARM64 Linux Image
prebuilt/initramfs/       Probe and shell initramfs images
scripts/                  Build and run scripts
docs/                     Reproduction guide and PPT material
src/                      MTE verification program
logs/                     Example logs and evidence
```

## References

- Linux arm64 MTE documentation: https://www.kernel.org/doc/html/latest/arch/arm64/memory-tagging-extension.html
- Linux KASAN documentation: https://www.kernel.org/doc/html/latest/dev-tools/kasan.html
- QEMU Arm virt machine documentation: https://www.qemu.org/docs/master/system/arm/virt.html
