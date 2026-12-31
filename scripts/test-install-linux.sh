#!/usr/bin/env bash
set -euo pipefail
installer=$(realpath "$(dirname "$0")/install.sh")
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
export HOME="$fixture/profile with spaces"
mkdir -p "$HOME" "$fixture/pkg/Serum/lib" "$fixture/release"
app="$HOME/.local/opt/serum"
launcher="$HOME/.local/bin/serum"
archive=Serum-linux-x86_64.tar.gz
build() {
    printf '%s' "$1" > "$fixture/pkg/Serum/serum"
    for file in LICENSE install.sh lib/libwgpu_native.so TRADEMARKS.md THIRD_PARTY_NOTICES.md \
        licenses/blood/{LICENSE,THIRD-PARTY-NOTICES.md,UNICODE-LICENSE.txt} licenses/fonts/Montserrat-OFL.txt \
        licenses/wgpu-native/{LICENSE.MIT,LICENSE.APACHE} licenses/wgpu-deps/NOTICE.txt; do
        mkdir -p "$fixture/pkg/Serum/$(dirname "$file")"
        printf fixture > "$fixture/pkg/Serum/$file"
    done
    tar -czf "$fixture/release/$archive" -C "$fixture/pkg" Serum
    (cd "$fixture/release" && sha256sum "$archive" > SHA256SUMS.txt)
}
reject() { if "$@" >/dev/null 2>&1; then echo "Expected rejection" >&2; exit 1; fi; }
build one
sh "$installer" --local "$fixture/release"
[[ $(cat "$launcher") == one ]]
build two
(cd "$fixture/release" && cat SHA256SUMS.txt SHA256SUMS.txt > duplicate && mv duplicate SHA256SUMS.txt)
reject sh "$installer" --local "$fixture/release"
printf 'bad\n' > "$fixture/release/SHA256SUMS.txt"
reject sh "$installer" --local "$fixture/release"
printf '%064d  %s\n' 0 "$archive" > "$fixture/release/SHA256SUMS.txt"
reject sh "$installer" --local "$fixture/release"
ln -s "$HOME" "$fixture/pkg/Serum/unsafe"
build two
reject sh "$installer" --local "$fixture/release"
rm "$fixture/pkg/Serum/unsafe"
for notice in THIRD_PARTY_NOTICES.md licenses/blood/{LICENSE,THIRD-PARTY-NOTICES.md,UNICODE-LICENSE.txt} \
        licenses/fonts/Montserrat-OFL.txt licenses/wgpu-native/{LICENSE.MIT,LICENSE.APACHE} licenses/wgpu-deps/NOTICE.txt; do
    : > "$fixture/pkg/Serum/$notice"
    tar -czf "$fixture/release/$archive" -C "$fixture/pkg" Serum
    (cd "$fixture/release" && sha256sum "$archive" > SHA256SUMS.txt)
    reject sh "$installer" --local "$fixture/release"
    [[ $(cat "$app/$notice") == fixture && $(cat "$launcher") == one ]]
    printf fixture > "$fixture/pkg/Serum/$notice"
done
[[ $(cat "$launcher") == one ]]
build two
sh "$installer" --local "$fixture/release"
[[ $(cat "$launcher") == two ]]
printf keep > "$app/user document"
reject sh "$installer" --uninstall
[[ $(cat "$app/user document") == keep ]]
rm "$app/user document"
sh "$installer" --uninstall
sh "$installer" --uninstall
[[ ! -e "$app" && ! -L "$launcher" ]]
mkdir -p "$HOME/.local/bin"
printf foreign > "$launcher"
reject sh "$installer" --local "$fixture/release"
[[ $(cat "$launcher") == foreign ]]
echo 'Linux installer fixture passed.'
