#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/shell-initramfs-root downloads logs
ROOT="$PWD/build/shell-initramfs-root"
rm -rf "$ROOT"
mkdir -p "$ROOT"/{bin,sbin,etc,proc,sys,dev,tmp}

if [ ! -x downloads/busybox-aarch64 ]; then
  workdir="$(mktemp -d)"
  trap 'rm -rf "$workdir"' EXIT
  deb=downloads/busybox-static-arm64.deb
  if [ ! -f "$deb" ]; then
    wget -O "$deb" "http://ports.ubuntu.com/ubuntu-ports/pool/main/b/busybox/busybox-static_1.30.1-7ubuntu3.1_arm64.deb"
  fi
  dpkg-deb -x "$deb" "$workdir"
  cp "$workdir/bin/busybox" downloads/busybox-aarch64
  chmod +x downloads/busybox-aarch64
fi

cp downloads/busybox-aarch64 "$ROOT/bin/busybox"
chmod +x "$ROOT/bin/busybox"
for app in sh mount cat echo dmesg uname ls pwd ps sleep poweroff reboot; do
  ln -s busybox "$ROOT/bin/$app" 2>/dev/null || true
done
cat > "$ROOT/init" <<'EOF'
#!/bin/sh
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev 2>/dev/null || true
clear 2>/dev/null || true
echo "=== ARM64 MTE shell kernel ==="
uname -a
echo
echo "MTE/KASAN boot lines:"
dmesg | grep -E 'Memory Tagging|MTE:|kasan:' || true
echo
echo "You are now inside the QEMU ARM64 kernel. Try:"
echo "  dmesg | grep -E 'Memory Tagging|MTE:|kasan:'"
echo "  cat /proc/cpuinfo"
echo "  poweroff"
echo
exec /bin/sh
EOF
chmod +x "$ROOT/init"
( cd "$ROOT" && find . -print0 | cpio --null -ov --format=newc | gzip -9 ) > build/shell-initramfs.cpio.gz
ls -lh build/shell-initramfs.cpio.gz | tee logs/04b_build_shell_initramfs.log
