# Shared by the two Linux entry points. All prerequisites are local.
if [[ $(uname -sm) != 'Linux x86_64' ]]; then
    echo 'Run these Serum scripts on x86_64 Linux.' >&2
    exit 1
fi
# A source-built Aorta installation is optional. Select the compiler its doctor verified.
source "$(dirname -- "${BASH_SOURCE[0]}")/aorta-linux.sh"
if host=$(serum_aorta_path); then
    compiler=$(serum_aorta_compiler "$host")
    export BLOOD_BIN="$compiler"
else
    if [[ -n ${AORTA_BIN:-} ]]; then
        echo 'AORTA_BIN must be an absolute executable file.' >&2
        exit 1
    fi
    compiler=$(type -P blood)
fi
version=$("$compiler" --version)
if [[ ! $version =~ ^blood[[:space:]]0\.0\.29([[:space:]]|$) ]]; then
    echo "Expected Blood 0.0.29, found $version." >&2
    exit 1
fi
echo "$version"
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
cd -- "$root"
: "${WGPU_PREFIX:?Set WGPU_PREFIX to the verified wgpu-native v29.0.1.1 installation.}"
prefix=$(realpath -- "$WGPU_PREFIX")
if [[ ! -s "$prefix/lib/libwgpu_native.so" ]]; then
    echo "Missing $prefix/lib/libwgpu_native.so" >&2
    exit 1
fi
for header in webgpu.h wgpu.h; do
    target="/usr/local/include/webgpu/$header"
    if [[ -L "$target" ]] || ! cmp -s "$prefix/include/webgpu/$header" "$target"; then
        echo "Provision the matching $target before running the Serum build." >&2
        exit 1
    fi
done

# Blood selects the clang driver by filename. Use the same renderer for UI
# tests and the executable, resolving the shared library beside the binary.
stage=$(mktemp -d "$root/.serum-native.XXXXXXXX")
trap 'rm -rf -- "$stage"' EXIT
driver=${BLOOD_CC:-${CC:-clang-19}}
export BLOOD_CC="$stage/wgpu-clang"
{
    echo '#!/usr/bin/env bash'
    printf 'prefix=%q\ndriver=%q\n' "$prefix" "$driver"
    cat <<'DRIVER'
exec "$driver" -DUI_LINUX_HAS_WGPU=1 -L"$prefix/lib" -Wl,-rpath,'$ORIGIN/lib' "$@"
DRIVER
} > "$BLOOD_CC"
chmod +x "$BLOOD_CC"
