# Serum source scan

[Blood Scanner 0.20.2](https://github.com/hashgraph-online/blood-scanner/releases/tag/v0.20.2) gave [Serum commit 2ef7433b](https://github.com/CoreyRo/Serum/commit/2ef7433bec4d82a1bd3b46fa51666c3a30a7cd7b) **91/100 (A)** with a **clear** gate and high confidence. The README grade records this local scan. The adjacent [GitHub Actions badge](https://github.com/CoreyRo/Serum/actions/workflows/blood-scan.yml) tracks the scan on `main`.

The offline Linux x86-64 release completed all required checks using the default profile and ruleset 2.9.0. It inspected 121 of 124 files and skipped the application icon and two screenshots. The source tree digest was `sha256:38673b43dca3bf0b8524010ceb1e9ef3069a7f7ab8639d90efa58596b1cb5293`.

| Severity | Findings | What the scanner flagged |
| --- | ---: | --- |
| Critical or high | 0 | None |
| Medium | 6 | Native permissions for the UI and terminal, native symbols in the PTY package, Git conflict detection and the local Blood language server |
| Low | 62 | 37 native-library calls outside Blood’s service interface, 23 shell wrappers and two process launches |

The [symbol lookup worker](../app/language/compiler_protocol.blood) sends unsaved Blood text to the local compiler through a pipe. The native terminal can run commands with your account’s permissions. Review the [terminal worker](../app/terminal/terminal_worker.blood), [native PTY package](../vendor/pty/README.md) and [Git command](../app/source-control/scm.blood) before working with untrusted projects.

## Repeat the scan

Run these commands from a Serum checkout on Linux x86-64. Place the scanner executable outside the repository and set `scanner` to its path. The checksum matches the [pinned Linux scanner](../scripts/scan-blood.sh).

~~~bash
set -euo pipefail
scanner=/path/to/blood-scanner-linux-x86_64
printf '%s  %s\n' 4ed9dc6b03c88496964c24e12078ae9400be73bc483f4da3c7c0b6dd24a9aa89 "$scanner" | sha256sum --check
source_dir=$(mktemp -d)
git archive 2ef7433bec4d82a1bd3b46fa51666c3a30a7cd7b | tar -x -C "$source_dir"
"$scanner" scan "$source_dir" --profile default --min-score 90 --fail-on-severity high --format json
~~~
