#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
KERNEL_VERSION="${1:-6.6.141}"
KERNEL_MAJOR="${KERNEL_VERSION%%.*}"
URL="https://cdn.kernel.org/pub/linux/kernel/v${KERNEL_MAJOR}.x/linux-${KERNEL_VERSION}.tar.xz"
mkdir -p downloads src logs build
if [ ! -f "downloads/linux-${KERNEL_VERSION}.tar.xz" ]; then
  echo "Downloading $URL"
  wget -O "downloads/linux-${KERNEL_VERSION}.tar.xz" "$URL"
fi
if [ ! -d "src/linux-${KERNEL_VERSION}" ]; then
  echo "Extracting linux-${KERNEL_VERSION}"
  tar -C src -xf "downloads/linux-${KERNEL_VERSION}.tar.xz"
fi
ln -sfn "linux-${KERNEL_VERSION}" src/linux
{
  echo "KERNEL_VERSION=$KERNEL_VERSION"
  echo "KERNEL_URL=$URL"
  echo "KERNEL_SRC=$PWD/src/linux-${KERNEL_VERSION}"
} | tee logs/01_fetch_kernel.log
