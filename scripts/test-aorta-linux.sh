#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "$0")/aorta-linux.sh"
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
unset AORTA_BIN
export HOME="$scratch/home"
mkdir -p -- "$HOME/.local/bin" "$scratch/path with spaces"
cat > "$scratch/path with spaces/aorta" <<'HOST'
#!/bin/bash
[[ $# == 1 && $1 == doctor && $AORTA_NO_UPDATE_CHECK == 1 ]] || exit 2
echo "$TEST_DOCTOR"
HOST
chmod +x "$scratch/path with spaces/aorta"
export PATH="$scratch/path with spaces:$PATH"
[[ $(serum_aorta_path) == "$scratch/path with spaces/aorta" ]]
cp -- "$scratch/path with spaces/aorta" "$HOME/.local/bin/aorta"
[[ $(serum_aorta_path) == "$HOME/.local/bin/aorta" ]]
export AORTA_BIN="$scratch/path with spaces/aorta"
[[ $(serum_aorta_path) == "$AORTA_BIN" ]]
export TEST_DOCTOR='{"ok":true,"aorta":"0.3.2","version":"blood 0.0.30 (test)","executable":"/bin/true"}'
[[ $(serum_aorta_compiler "$AORTA_BIN") == /bin/true ]]
TEST_DOCTOR=${TEST_DOCTOR/0.0.30/0.0.300}
if serum_aorta_compiler "$AORTA_BIN" >/dev/null 2>&1; then exit 1; fi
AORTA_BIN=./aorta
if serum_aorta_path; then exit 1; fi
unset AORTA_BIN
if HOME=relative PATH=.:relative serum_aorta_path; then exit 1; fi
echo 'Linux Aorta discovery and doctor fixtures passed.'
