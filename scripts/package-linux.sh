#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")/.."
: "${WGPU_PREFIX:?Set WGPU_PREFIX to the verified wgpu-native v29.0.1.1 used for this build}"
mkdir -p dist
stage=$(mktemp -d dist/.serum-XXXXXXXX)
trap 'rm -rf -- "$stage"' EXIT
app=$stage/Serum
for file in LICENSE README.md TRADEMARKS.md THIRD_PARTY_NOTICES.md assets/{Serum.ico,Serum.svg,Serum-icon.svg} docs/brand/serum-hero.svg docs/screenshots/serum-editor.png docs/screenshots/serum-merge.png \
    licenses/blood/{LICENSE,THIRD-PARTY-NOTICES.md,UNICODE-LICENSE.txt} licenses/fonts/Montserrat-OFL.txt licenses/wgpu-deps/NOTICE.txt; do
    [[ -s "$file" && ! -L "$file" ]]
    install -Dm644 "$file" "$app/$file"
done
[[ -x serum && ! -L serum && $(LC_ALL=C file -b serum) == "ELF 64-bit LSB "*"executable, x86-64"* ]]
cmp lib/libwgpu_native.so "$WGPU_PREFIX/lib/libwgpu_native.so"
echo "be0d8270dd9d78e1039eeb413ee21be8a89776a752e56d6b0f57eefbbc2d749c  lib/libwgpu_native.so" | sha256sum --check
install -Dm755 serum "$app/serum"
install -Dm755 scripts/install.sh "$app/install.sh"
install -Dm644 lib/libwgpu_native.so "$app/lib/libwgpu_native.so"
for file in LICENSE.MIT LICENSE.APACHE; do install -Dm644 "$WGPU_PREFIX/$file" "$app/licenses/wgpu-native/$file"; done
name=Serum-linux-x86_64.tar.gz
tar -czf "$stage/$name" -C "$stage" Serum
(cd "$stage" && sha256sum "$name" > "$name.sha256")
mv -f -- "$stage/$name" "$stage/$name.sha256" dist/
printf 'Packaged %s\n' "$name"
