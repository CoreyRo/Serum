# Serum source scan

[Blood Scanner 0.17.0](https://github.com/hashgraph-online/blood-scanner/releases/tag/v0.17.0) gave [Serum commit 367d465e](https://github.com/CoreyRo/Serum/tree/367d465ee1bad39932929ea69fac46397c4cbda7) **88/100 (B)** with a **clear** gate and high confidence. The README badge records this local scan. It does not track later commits or the registry’s nightly results.

The scanner completed all required checks. It inspected 95 of 98 files and skipped three optional binaries, the application icon and two screenshots. This source check did not inspect release executables or installers.

| Severity | Findings | What the scanner flagged |
| --- | ---: | --- |
| Critical or high | 0 | None |
| Medium | 8 | Native permissions for the UI and terminal, calls into the system C library, and the Git process used to find merge conflicts |
| Low | 3 | Tests that exercise Git and the terminal |

The native terminal can run commands with your account’s permissions. Review the [terminal worker](../app/terminal/terminal_worker.blood), [Git command](../app/source-control/scm.blood) and [earlier permission review](blood-scanner-review.md) before working with untrusted projects.

## Repeat the scan

Run these commands from a Serum checkout on Linux x86-64. Place the scanner executable outside the repository and set `scanner` to its path. The checksum comes from [Awesome Blood’s pinned release](https://github.com/hashgraph-online/awesome-blood/blob/a0a187d721e1c6dbf04f9c53956e2bcb807e86cf/.github/actions/blood-scanner/scanner-release.json).

~~~bash
set -euo pipefail
scanner=/path/to/blood-scanner-linux-x86_64
printf '%s  %s\n' 905da3e829519e92d0d50a439f1e8b84902f435b7d393b22f9336243b96c6b0d "$scanner" | sha256sum --check
source_dir=$(mktemp -d)
git archive 367d465ee1bad39932929ea69fac46397c4cbda7 | tar -x -C "$source_dir"
"$scanner" scan "$source_dir" --profile default --fail-on-severity high --format json
~~~

The report used ruleset `2.7.0` and returned tree digest `sha256:17fd90e4a16bbc7001a7a6172ab08ce697e30f41489f894664100f8b30ca2dca`.
