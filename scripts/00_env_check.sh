#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p logs
{
  echo "# Environment check"
  date -Is
  echo
  uname -a
  echo
  cat /etc/os-release || true
  echo
  for cmd in qemu-system-aarch64 aarch64-linux-gnu-gcc make gcc wget curl xz cpio gzip bc flex bison openssl pahole; do
    printf '%-26s' "$cmd:"
    command -v "$cmd" || true
  done
  echo
  qemu-system-aarch64 --version || true
  aarch64-linux-gnu-gcc --version | head -1 || true
  echo
  df -h .
  free -h
} | tee logs/00_env_check.log
