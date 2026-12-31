# Serum source scan

[Blood Scanner 0.17.0](https://github.com/hashgraph-online/blood-scanner/releases/tag/v0.17.0) gave [Serum commit bcf4aded](https://github.com/CoreyRo/Serum/commit/bcf4adedf8dcfd149fef17290a15aa81406e44e8) **91/100 (A)** with a **clear** gate and high confidence. The README grade records this local scan. The adjacent [GitHub Actions badge](https://github.com/CoreyRo/Serum/actions/workflows/blood-scan.yml) tracks the scan on `main`.

The scanner completed all required checks. It inspected 105 of 108 files (97%) and skipped the application icon and two screenshots. This scan covers the source archive. Verify release executables and installers separately.

| Severity | Findings | What the scanner flagged |
| --- | ---: | --- |
| Critical or high | 0 | None |
| Medium | 5 | Native permissions for the UI and terminal, native symbols in the PTY package and the Git process used to find merge conflicts |
| Low | 61 | Tests that exercise Git, shell commands and native terminal functions |

The native terminal can run commands with your account’s permissions. Review the [terminal worker](../app/terminal/terminal_worker.blood), [native PTY package](../vendor/pty/README.md) and [Git command](../app/source-control/scm.blood) before working with untrusted projects.

## Repeat the scan

Run these commands from a Serum checkout on Linux x86-64. Place the scanner executable outside the repository and set `scanner` to its path. The checksum comes from [Awesome Blood’s pinned release](https://github.com/hashgraph-online/awesome-blood/blob/a0a187d721e1c6dbf04f9c53956e2bcb807e86cf/.github/actions/blood-scanner/scanner-release.json).

~~~bash
set -euo pipefail
scanner=/path/to/blood-scanner-linux-x86_64
printf '%s  %s\n' 905da3e829519e92d0d50a439f1e8b84902f435b7d393b22f9336243b96c6b0d "$scanner" | sha256sum --check
source_dir=$(mktemp -d)
git archive bcf4adedf8dcfd149fef17290a15aa81406e44e8 | tar -x -C "$source_dir"
"$scanner" scan "$source_dir" --profile default --fail-on-severity high --format json
~~~

The report used ruleset `2.7.0` and returned tree digest `sha256:acc391e6ddf5e8e9c60bfac5183b710438dbf8d38113f9065c65119826e86bdb`.
