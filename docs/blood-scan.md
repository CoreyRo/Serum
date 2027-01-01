# Serum source scan

[Blood Scanner 0.20.2](https://github.com/hashgraph-online/blood-scanner/releases/tag/v0.20.2) gave [Serum commit bbd5697d](https://github.com/CoreyRo/Serum/commit/bbd5697d96933404845e5de22a31ae126a2fa1a1) **91/100 (A)** with a **clear** gate and high confidence. The README grade records this local scan. The adjacent [GitHub Actions badge](https://github.com/CoreyRo/Serum/actions/workflows/blood-scan.yml) tracks the scan on `main`.

The offline Linux x86-64 release completed all required checks using the default profile and ruleset 2.9.0. It inspected 118 of 121 files and skipped the application icon and two screenshots. The source tree digest was `sha256:c2c228f0acf6a8193079a8f820b0b3a5854e24f9cc4ea878b307422b0a7e17f5`.

| Severity | Findings | What the scanner flagged |
| --- | ---: | --- |
| Critical or high | 0 | None |
| Medium | 5 | Native permissions for the UI and terminal, native symbols in the PTY package and the Git process used to find merge conflicts |
| Low | 62 | 37 native-library calls outside Blood’s service interface, 23 shell wrappers and two process launches |

The native terminal can run commands with your account’s permissions. Review the [terminal worker](../app/terminal/terminal_worker.blood), [native PTY package](../vendor/pty/README.md) and [Git command](../app/source-control/scm.blood) before working with untrusted projects.

## Repeat the scan

Run these commands from a Serum checkout on Linux x86-64. Place the scanner executable outside the repository and set `scanner` to its path. The checksum matches the [pinned Linux scanner](../scripts/scan-blood.sh).

~~~bash
set -euo pipefail
scanner=/path/to/blood-scanner-linux-x86_64
printf '%s  %s\n' 4ed9dc6b03c88496964c24e12078ae9400be73bc483f4da3c7c0b6dd24a9aa89 "$scanner" | sha256sum --check
source_dir=$(mktemp -d)
git archive bbd5697d96933404845e5de22a31ae126a2fa1a1 | tar -x -C "$source_dir"
"$scanner" scan "$source_dir" --profile default --min-score 90 --fail-on-severity high --format json
~~~
