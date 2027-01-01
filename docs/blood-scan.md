# Serum source scan

[Blood Scanner 0.19.0](https://github.com/hashgraph-online/blood-scanner/releases/tag/v0.19.0) gave [Serum commit 635424e8](https://github.com/CoreyRo/Serum/commit/635424e84c57c985e71c05696e6c828069d7bf24) **91/100 (A)** with a **clear** gate and high confidence. The README grade records this local scan. The adjacent [GitHub Actions badge](https://github.com/CoreyRo/Serum/actions/workflows/blood-scan.yml) tracks the scan on `main`.

The scanner completed all required checks. This scan covers the source archive. Verify release executables and installers separately.

| Severity | Findings | What the scanner flagged |
| --- | ---: | --- |
| Critical or high | 0 | None |
| Medium | 5 | Native permissions for the UI and terminal, native symbols in the PTY package and the Git process used to find merge conflicts |
| Low | 61 | Tests that exercise Git, shell commands and native terminal functions |

The native terminal can run commands with your account’s permissions. Review the [terminal worker](../app/terminal/terminal_worker.blood), [native PTY package](../vendor/pty/README.md) and [Git command](../app/source-control/scm.blood) before working with untrusted projects.

## Repeat the scan

Run these commands from a Serum checkout on Linux x86-64. Place the scanner executable outside the repository and set `scanner` to its path. The checksum matches the [pinned Linux scanner](../scripts/scan-blood.sh).

~~~bash
set -euo pipefail
scanner=/path/to/blood-scanner-linux-x86_64
printf '%s  %s\n' d9bc2eb4d8fe52df0425fff0ac9dee65c7c9a5022612ac961c61a0935d8ef31e "$scanner" | sha256sum --check
source_dir=$(mktemp -d)
git archive 635424e84c57c985e71c05696e6c828069d7bf24 | tar -x -C "$source_dir"
"$scanner" scan "$source_dir" --profile default --fail-on-severity high --format json
~~~
