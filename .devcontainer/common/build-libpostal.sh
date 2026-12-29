#!/bin/sh
set -eu

version="${1:?Usage: build-libpostal.sh VERSION}"

git clone --branch "${version}" --depth 1 https://github.com/openvenues/libpostal.git /tmp/libpostal
cd /tmp/libpostal
./bootstrap.sh
./configure --datadir=/usr/local/share/libpostal --disable-data-download
make -j"$(nproc)"
make install
rm -rf /tmp/libpostal
