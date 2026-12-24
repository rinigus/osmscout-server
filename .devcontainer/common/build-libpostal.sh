#!/bin/sh
set -eu

version="${1:?Usage: build-libpostal.sh VERSION}"

git clone --branch "${version}" --depth 1 https://github.com/openvenues/libpostal.git /tmp/libpostal
cd /tmp/libpostal
./bootstrap.sh
./configure --datadir=/usr/local/share/libpostal --disable-data-download
make -C src -j"$(nproc)" libpostal.la
make -C src install-libLTLIBRARIES install-pkgincludeHEADERS
make install-pkgconfigDATA
rm -f /usr/local/lib/libpostal.a /usr/local/lib/libpostal.la
rm -rf /tmp/libpostal
