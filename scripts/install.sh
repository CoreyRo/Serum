#!/bin/sh
# Install a previously verified Serum release for the current Linux user.
set -eu
umask 077
unset TAR_OPTIONS
fail() { printf 'Serum: %s\n' "$*" >&2; exit 1; }
usage() { printf '%s\n' 'sh install.sh --local DIRECTORY | --repo OWNER/REPO [--version TAG] | --uninstall'; }
local_dir= repo= version=latest remove=no
while [ "$#" -gt 0 ]; do
    case "$1" in
        --help|-h) usage; exit 0 ;;
        --uninstall) remove=yes; shift ;;
        --local|--repo|--version)
            [ "$#" -ge 2 ] && [ -n "$2" ] || fail "Missing value for $1."
            case "$1" in --local) local_dir=$2 ;; --repo) repo=$2 ;; --version) version=$2 ;; esac; shift 2 ;;
        *) usage >&2; exit 1 ;;
    esac
done
if [ "$remove" = yes ]; then
    [ -z "$local_dir$repo" ] && [ "$version" = latest ] || fail 'Use --uninstall alone.'
elif [ -n "$local_dir" ]; then
    [ -z "$repo" ] && [ "$version" = latest ] || fail 'Use --local alone.'
else
    case "$repo" in ''|*[!A-Za-z0-9_./-]*|/*|*/|*/*/*|-*) fail 'Specify --local or a GitHub owner/repository.' ;; */*) ;; *) fail 'Expected owner/repository.' ;; esac
    case "$version" in ''|-*|*[!A-Za-z0-9_.+-]*) fail 'Invalid release tag.' ;; esac
fi
[ "$(uname -s)/$(uname -m)" = Linux/x86_64 ] || fail 'Requires Linux x86_64.'
case "$HOME" in /*) ;; *) fail 'HOME must be absolute.' ;; esac
opt=$HOME/.local/opt
bin=$HOME/.local/bin
app=$opt/serum
launcher=$bin/serum
archive=Serum-linux-x86_64.tar.gz
marker=.serum-cli-files
for path in "$HOME" "$HOME/.local" "$opt" "$bin" "$app" "$opt/.serum-cli.lock"; do
    [ ! -L "$path" ] || fail "Move the linked path $path before continuing."
done
mkdir -p -- "$opt"
exec 9>>"$opt/.serum-cli.lock"
flock -n 9 || fail 'Another Serum installer is active.'
stage=$(mktemp -d "$opt/.serum-XXXXXXXX")
old=no
published=no
done=no
added_launcher=no
cleanup() {
    if [ "$done" = no ]; then
        if [ "$added_launcher" = yes ] && [ -L "$launcher" ] && [ "$(readlink -- "$launcher")" = "$app/serum" ]; then rm -f -- "$launcher"; fi
        if [ "$published" = yes ] && [ ! -e "$stage/Serum" ] && [ -d "$app" ]; then mv -T -- "$app" "$stage/rejected" || { echo "Recovery files: $stage" >&2; return; }; fi
        if [ "$old" = yes ] && [ -d "$stage/previous" ]; then mv -T -- "$stage/previous" "$app" || { echo "Recovery files: $stage" >&2; return; }; fi
        if [ -L "$stage/previous-launcher" ]; then mv -T -- "$stage/previous-launcher" "$launcher" || { echo "Recovery files: $stage" >&2; return; }; fi
    fi
    rm -rf -- "$stage"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
inventory() (
    cd -- "$1" || exit 1
    # Include directories so empty user additions are preserved as well.
    [ -z "$(find . -mindepth 1 ! -type d ! -type f -print -quit)" ] || exit 1
    printf '%s\n' 'Serum CLI installation v1'
    find . -mindepth 1 -type d -print0 | LC_ALL=C sort -z | tr '\000' '\n'
    find . -type f ! -path "./$marker" -print0 | LC_ALL=C sort -z | xargs -0 -r sha256sum --
)
if [ -e "$app" ]; then
    [ -d "$app" ] && [ -f "$app/$marker" ] && [ ! -L "$app/$marker" ] && [ -f "$app/serum" ] ||
        fail "The contents of $app differ from a managed installation. Move your files before continuing."
elif [ "$remove" = yes ]; then
    [ ! -e "$launcher" ] && [ ! -L "$launcher" ] || fail "An unmanaged launcher exists at $launcher."
    echo 'Serum CLI is already uninstalled.'; exit 0
fi
if [ -e "$launcher" ] || [ -L "$launcher" ]; then
    [ -d "$app" ] && [ -L "$launcher" ] && [ "$(readlink -- "$launcher")" = "$app/serum" ] ||
        fail "An unmanaged launcher exists at $launcher."
fi
if [ "$remove" = no ]; then
    if [ -n "$local_dir" ]; then
        cp -- "$local_dir/$archive" "$local_dir/SHA256SUMS.txt" "$stage/"
    else
        set -- --repo "$repo" --dir "$stage" --pattern "$archive" --pattern SHA256SUMS.txt
        if [ "$version" != latest ]; then set -- "$@" -- "$version"; fi
        gh release download "$@"
    fi
    (
        cd -- "$stage"
        awk -v name="$archive" '
          { sub(/\r$/,"") }
          $NF==name || $NF=="*" name {
            if (NF!=2 || length($1)!=64 || $1 ~ /[^a-fA-F0-9]/) bad=1
            print $1 "  " name; n++
          }
          END { if (n!=1 || bad) exit 1 }' SHA256SUMS.txt > checksum || fail "Expected one checksum for $archive."
        sha256sum --check --status checksum || fail 'Archive hash mismatch.'
        LC_ALL=C tar --quoting-style=escape --numeric-owner -tzvf "$archive" > entries
        awk '
          { path=$6; sub(/\/$/,"",path); total+=$3 }
          NF!=6 || $1 !~ /^[-d]/ || path !~ /^Serum(\/[a-zA-Z0-9_-][a-zA-Z0-9_.-]*)*$/ || seen[path]++ || NR>4096 || total>1073741824 { exit 1 }
          END { if (NR==0) exit 1 }' entries || fail 'Unsafe archive member.'
        tar --keep-old-files --no-same-owner --no-same-permissions -xzf "$archive"
        for f in serum install.sh lib/libwgpu_native.so LICENSE TRADEMARKS.md THIRD_PARTY_NOTICES.md \
            licenses/blood/LICENSE licenses/blood/THIRD-PARTY-NOTICES.md licenses/blood/UNICODE-LICENSE.txt \
            licenses/fonts/Montserrat-OFL.txt licenses/wgpu-native/LICENSE.MIT licenses/wgpu-native/LICENSE.APACHE \
            licenses/wgpu-deps/NOTICE.txt; do
            [ -f "Serum/$f" ] && [ -s "Serum/$f" ] || fail "Missing or empty file: $f."
        done
        find Serum -type f -exec chmod 600 {} +
        find Serum -type d -exec chmod 700 {} +
        chmod 700 Serum/serum Serum/install.sh
    )
    inventory "$stage/Serum" > "$stage/files" || fail 'Unexpected package contents.'
    mv -- "$stage/files" "$stage/Serum/$marker"
    mkdir -p -- "$bin"
fi
if [ -d "$app" ]; then
    old=yes; mv -T -- "$app" "$stage/previous"
    inventory "$stage/previous" > "$stage/current" && cmp -s "$stage/current" "$stage/previous/$marker" ||
        fail "The contents of $app have changed. Move your files before continuing."
fi
if [ "$remove" = yes ]; then
    if [ -L "$launcher" ]; then mv -T -- "$launcher" "$stage/previous-launcher"; fi
    done=yes; echo 'Removed Serum CLI.'
else
    published=yes; mv -T -- "$stage/Serum" "$app"
    if [ ! -L "$launcher" ]; then added_launcher=yes; ln -s -- "$app/serum" "$launcher"; fi
    done=yes
    printf 'Installed %s. Add %s to PATH to run serum.\n' "$launcher" "$bin"
fi
