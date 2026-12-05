#!/bin/sh
# Build a fully static Node.js for aarch64 (musl) inside Alpine.
# Runs on an arm64 host, so toolchain and target are the same architecture.
set -eu

VER="${NODE_VER:-v24.23.0}"
INTL="${INTL_MODE:-full-icu}"
JOBS="$(nproc)"
OUT=/out

echo "== build parameters =="
echo "node   : $VER"
echo "intl   : $INTL"
echo "arch   : $(uname -m)"
echo "jobs   : $JOBS"

echo "== install toolchain =="
apk add --no-cache \
  build-base \
  python3 \
  linux-headers \
  binutils \
  file \
  curl \
  xz \
  tar \
  coreutils

mkdir -p /tmp/build "$OUT"
cd /tmp/build

echo "== fetch source =="
curl -fsSL -o "node-$VER.tar.xz" "https://nodejs.org/dist/$VER/node-$VER.tar.xz"
curl -fsSL -o "SHASUMS256.txt" "https://nodejs.org/dist/$VER/SHASUMS256.txt"
grep " node-$VER.tar.xz\$" SHASUMS256.txt | sha256sum -c -

tar -xf "node-$VER.tar.xz"
cd "node-$VER"

echo "== configure =="
# --fully-static      => adds -static to the link line
# --with-intl=$INTL   => full-icu embeds ICU data, no external .dat file needed
./configure \
  --prefix=/usr/local \
  --fully-static \
  --with-intl="$INTL" \
  --dest-cpu=arm64

echo "== compile =="
make -j"$JOBS"

echo "== inspect built binary =="
file out/Release/node
echo "-- dynamic section ------------------------------------------"
if readelf -d out/Release/node | grep -q NEEDED; then
  echo "FAIL: binary has dynamic dependencies:"
  readelf -d out/Release/node | grep NEEDED
  exit 1
else
  echo "OK: no NEEDED entries (statically linked)"
fi
echo "-------------------------------------------------------------"

echo "== stage install tree =="
make install DESTDIR=/tmp/stage

# strip debug symbols to shrink the artifact (keeps binary functional)
find /tmp/stage -type f -name 'node' -exec strip --strip-all {} \;
find /tmp/stage -type f \( -name '*.so' -o -name '*.node' \) -exec strip --strip-unneeded {} \; 2>/dev/null || true

echo "== package =="
STAGE=/tmp/stage/usr/local
cp out/Release/node "$OUT/node-$VER-linux-arm64-static"

cd /tmp/stage
tar -cJf "$OUT/node-$VER-linux-arm64-static-full.tar.xz" usr

cd "$OUT"
sha256sum node-*.tar.xz node-*-static | tee SHA256SUMS.txt
ls -l "$OUT"