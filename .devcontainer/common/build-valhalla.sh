#!/bin/sh
set -eu

version="${1:?Usage: build-valhalla.sh VERSION}"

git clone --branch "${version}" --depth 1 --recurse-submodules --shallow-submodules https://github.com/valhalla/valhalla.git /tmp/valhalla
cd /tmp/valhalla
cmake -S . -B build -G "Unix Makefiles" \
  -DBUILD_SHARED_LIBS=ON \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX=/usr/local \
  -DENABLE_DATA_TOOLS=OFF \
  -DENABLE_PYTHON_BINDINGS=OFF \
  -DENABLE_SERVICES=OFF \
  -DENABLE_TESTS=OFF \
  -DENABLE_TOOLS=OFF \
  -DENABLE_WERROR=OFF \
  -DENABLE_SINGLE_FILES_WERROR=OFF
cmake --build build --parallel "$(nproc)"
cd build
cmake --install .
cd /
rm -rf /tmp/valhalla
