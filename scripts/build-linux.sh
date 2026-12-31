#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "$0")/toolchain-linux.sh"

cd -- "$root/app"
"$compiler" build --frozen --offline -o "$stage/serum"
[[ -x "$stage/serum" ]]
install -m 644 "$prefix/lib/libwgpu_native.so" "$stage/libwgpu_native.so"
mkdir -p -- "$root/lib"
mv -fT -- "$stage/libwgpu_native.so" "$root/lib/libwgpu_native.so"
mv -fT -- "$stage/serum" "$root/serum"
echo 'Built serum and lib/libwgpu_native.so.'
