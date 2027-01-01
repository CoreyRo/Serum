# Serum source scan

Scan from the repository root so the report covers the editor in `app/`, the library in `core/`, the workspace lockfile, the workflows and the packaging scripts. Keep the JSON report local because evidence can include source fragments and paths.

## Current terminal permissions

Serum uses [the local PTY package](../vendor/pty/README.md) for terminal I/O and cleanup. Only this package declares the native PTY operations. The editor supplies `pty.PtySys` without general libc access. The earlier results below describe the original terminal integration.

## Original terminal integration result

Windows x64 and Linux x86-64 returned the same tree digest, gate and nine finding IDs on the private development snapshot with the terminal. Both scanners reported **91/100, grade A** with high confidence and zero high or critical findings. All required checks completed. The scanner checked 83 of 85 files. Seven findings were medium and two were low. Both low findings are terminal test fixtures.

## Earlier editor snapshot

Before adding the terminal, the standalone source snapshot scored **96/100, grade A** with high confidence. The gate returned `clear` and exit 0. The scanner reported two medium findings for the UI permissions below. It reported zero critical, high or low findings. The scanner checked 48 of 50 files with complete required coverage. The two optional binary gaps were the application icon and the editor screenshot.

The source snapshot contained every tracked file present on disk and all nonignored new files. The scanner ran offline in a read-only Ubuntu 24.04 container. A separate scan of the development directory also found the generated `Serum.exe`, triggering `NATIVE_BINARY_COMMITTED` and a 69/D review result. Git ignores that build output and `dist/`. Check the actual source archive for unexpected executables and verify packaged binaries separately.

## Run the gate

Both launchers use [Blood Scanner 0.19.0](https://github.com/hashgraph-online/blood-scanner/releases/tag/v0.19.0) with the default profile. They block high or critical findings, missing required coverage and scanner errors. The [hosted workflow](../.github/workflows/blood-scan.yml) also requires a score of at least 90 and enables the signed known-problems feed for informational matches.

**Linux x86-64.** Set `BLOOD_SCANNER_BIN` to the absolute path of the verified local Linux executable for an offline run. Without that setting, the script looks on PATH and can download the pinned public release if needed. It checks the executable’s SHA-256 before running it.

```bash
bash scripts/scan-blood.sh --test-gate .
```

**Windows x64.** Use PowerShell 7.3 or later. Set `BLOOD_SCANNER_WINDOWS_BIN` to the absolute path of the verified native build or install `blood-scanner.exe` on PATH. The launcher checks a private copy against the reference digest. For a separately verified build of the same [pinned source](https://github.com/hashgraph-online/blood-scanner/tree/v0.19.0), provision its reviewed SHA-256 in `BLOOD_SCANNER_WINDOWS_SHA256` before the job starts.

```powershell
./scripts/scan-blood.ps1 -Project .
./scripts/test-scan-blood.ps1
```

Each platform runs eight disposable fixtures. A valid workspace passes. Damaging only the library source must produce exit 3 even when the application source is readable. The other fixtures check a valid package, a high-severity workflow, unreadable source, a missing manifest, a missing executable and a checksum mismatch. A successful fixture suite returns zero after testing all expected failures.

## Original UI permissions

The initial scan found an empty native declaration on the application and two native dependency grants. In an isolated copy with Blood 0.0.28, the original application and the one without the empty declaration both passed the frozen offline check. The latter built a native Windows executable, printed its version and passed all four tests present in that copy. This earlier check predates the PTY integration.

The following checks changed one permission at a time in a private copy, with the corresponding lockfile edge updated for each case.

| Finding ID prefix | Manifest entry | Evidence and disposition |
| --- | --- | --- |
| `cf1fd6a57654` | Root `ffi: Ffi {}` | Removed in the earlier editor. The original terminal integration restored it. |
| `f820c8f3e605` | `ui` | Retained. The compiler rejected the missing native grant. An independent check removing only `blood_ui_live_relayout_cb` failed at the package’s window layout callback. Keep this single permitted callback. |
| `7e71379cd809` | `ui.app` | Retained. The compiler rejected `ui.app.Runner.next` because the window host requires native access. |

### Original terminal permissions

Adding the terminal changed the service requirements. The previous decision to remove the empty native declaration applied to the editor before the terminal landed. Native access can reach the host outside the filesystem service. Treat the terminal as interactive access to the selected folder and the user’s account.

Blood 0.0.28 passed the frozen offline check on the integrated manifest. In private copies with corresponding dependency lock changes, removing either UI grant or the PTY grant failed. The single layout callback also failed independently when removed. Removing the root declaration then failed service wiring at `serumapp.main` because it provided `std.os.Libc`. Restoring the exact grants passed the check. Retain the two UI permissions already identified above and review these seven additional IDs.

| ID prefix | Level | Source | Reviewed use |
| --- | --- | --- | --- |
| `cf1fd6a57654` | Medium | `app/package.blood:5` | The restored root declaration supplies the native terminal service. It lists no custom symbols. |
| `e5ce996995cf` | Medium | `app/package.blood:10` | The PTY dependency creates a pseudoterminal. The compiler explicitly rejected the absent grant. |
| `658320607483` | Medium | `app/shell/main.blood:170` | The desktop entry point provides the native service to the terminal worker. |
| `51d16098f0d8` | Medium | `app/terminal/terminal_worker.blood:25` | The interactive session reads and writes the PTY. Deferred cleanup kills and closes the child on exit. |
| `3395a530e670` | Medium | `app/terminal/terminal_worker.blood:74` | The worker opens the PTY in the selected project and calls the session. |
| `aabfc22b2740` | Low | `app/terminal/terminal_tests.blood:39` | A temporary project exercises shell startup and explicit stop. |
| `d71fc98d03b8` | Low | `app/terminal/terminal_tests.blood:127` | A fresh project exercises a reviewed Blood check without shell expansion. |

The [application manifest](../app/package.blood) confines these permissions to the native host. The [library](../core/package.blood) declares filesystem access. Recheck the exact pinned dependencies whenever UI versions or callbacks change.

## Assets and release evidence

The two binary coverage gaps matched the actual files in the clean source snapshot. The inspector decoded all ten images in `assets/Serum.ico` and verified that its directory accounts for the entire payload. The PNG in `docs/screenshots/serum-editor.png` decoded to 1280 × 800, with a valid end chunk and no trailing bytes or text chunks. See the [asset and font notices](../THIRD_PARTY_NOTICES.md). Inspect screenshot content separately for private names and paths before publication.


Rerun the gate against the frozen release checkout. Review binary assets separately for source, licensing and packaging consistency.
