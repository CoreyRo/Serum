#!/usr/bin/env bash
set -euo pipefail
bash "$(dirname -- "$0")/test-aorta-linux.sh"
source "$(dirname -- "$0")/toolchain-linux.sh"

"$compiler" check --frozen --offline
"$compiler" lint --frozen
LD_LIBRARY_PATH="$prefix/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" \
    "$compiler" test --frozen --offline --no-color | tee "$stage/tests.log"
if ! grep -Eq '^ok .*passed=[1-9][0-9]*( |$)' "$stage/tests.log"; then
    echo 'The Serum workspace did not report any passing tests.' >&2
    exit 1
fi
