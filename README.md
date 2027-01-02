# Serum IDE

![Serum IDE](docs/brand/serum-hero.svg)

<div align="center">

<p align="center">
  <a href="https://blood-lang.org/"><img alt="Blood 0.0.30" src="https://img.shields.io/badge/Blood-0.0.30-ff6156?style=flat-square"></a>
  <a href="https://github.com/anomalyco/blood"><img alt="Canonical Blood repository" src="https://img.shields.io/badge/Canonical-anomalyco%2Fblood-dc1f3a"></a>
  <a href="#windows-desktop-installer"><img alt="Windows x64 installation" src="https://img.shields.io/badge/Windows-x64-22252c?style=flat-square"></a>
  <a href="#install-from-the-command-line"><img alt="Linux x64 installation" src="https://img.shields.io/badge/Linux-x64-22252c?style=flat-square"></a>
  <a href="LICENSE"><img alt="AGPL-3.0-only license" src="https://img.shields.io/badge/License-AGPL--3.0--only-22252c?style=flat-square"></a>
  <a href="docs/blood-scan.md"><img alt="Blood Scanner 0.20.2 · 91/100 (A) · local scan" src="https://img.shields.io/badge/Blood%20Scanner%200.20.2-91%2F100%20(A)-238636?style=flat-square"></a>
  <a href="https://github.com/CoreyRo/Serum/actions/workflows/blood-scan.yml"><img alt="Blood scan on main" src="https://github.com/CoreyRo/Serum/actions/workflows/blood-scan.yml/badge.svg?branch=main"></a>
</p>

[Open a project](#open-a-project) &nbsp; · &nbsp; [Install](#install-serum) &nbsp; · &nbsp; [Build from source](#build-from-source) &nbsp; · &nbsp; [Work with agents](#work-with-agents)

</div>

Serum is a native code editor for Windows and Linux, written in the [Blood programming language](https://github.com/anomalyco/blood). Open a local file directly from your shell without an AI account. For AI development with coding agents, use Serum IDE inside [Sinus](https://github.com/CoreyRo/Sinus).

The screenshots show the standalone editor built from this source tree, using the built-in Blood theme and the Signal Atlas sample project.

![Serum editing observations.blood in the Blood theme, with a signal-strength function, its test, and the project outline visible](docs/screenshots/serum-editor.png)

Imagine a parser test that passes on Linux and fails on Windows. You spot a path separator in the test fixture and start typing a fix. In another window, your coding agent saves a different change to the same file.

**What happens when you press Ctrl+S?** Serum compares the file on disk with the copy you opened. If they differ, it keeps your draft open and stops the save. Copy your draft before reopening the file, then bring back the edits you want to keep.

### Blood workspace references and rename

Use **Go → Find References** on an identifier. With the pinned Blood compiler available, Serum compares definition locations across workspace files and open drafts. If it cannot verify every match, the status bar identifies the results as identifier matches.

Use **Edit → Rename Symbol** on a workspace function. Review the listed locations, enter an unused identifier and choose **Apply to drafts**. Serum checks the proposed bindings with Blood, opens the changed files as unsaved tabs and preserves their original line endings. Review the changes and use Save in each affected tab. Incomplete indexes, changed files, name conflicts and unsupported declarations leave the drafts untouched. The compiler verification budget is 256 candidate locations and 1 MiB of request input.


## Open a project

After [installing Serum](#install-serum), try either command from the root of this Blood workspace.

~~~sh
serum .
serum core/document/document.blood
~~~

With no argument, Serum opens the current folder. On Linux, use `serum --help` to check the syntax or `serum --version` to identify the build.

### Your first edit

In a narrow window, the editor starts with the project browser collapsed. Use the Explorer button or **Ctrl+B** to show it. Serum remembers separate choices for narrow and wide windows during the session.

Choose a file in the browser. Press **Enter** to split a line or **Backspace** at the start of a line to join it to the previous one. Move with **↑** and **↓** or jump with **Page Up** and **Page Down**. Press **Ctrl+S** or select **Save** to write the file. Open another file in its own tab to switch between drafts. Closing a tab or the window prompts you to review unsaved edits.

| What you want to do | Where to start |
| --- | --- |
| Check a small fix | Point Serum at a single file. Its parent folder becomes the project browser, so you can follow the change into a neighboring file. |
| Keep a diff easy to read | Serum preserves each existing LF or CRLF line ending, so a change to one line stays on that line. |
| Keep edits inside your project | Serum checks every folder on the way to the file and rejects paths through symbolic links. |
| Review work from a coding agent | Open **View → Serum IDE** in Sinus. Compare your draft with the last saved copy in **Changes**, then inspect saved edits against Git in **Source Control**. |

Each file can contain `UTF-8` text up to 1 MiB and 30,000 lines. Files can mix LF and CRLF. New line breaks inherit the nearby line ending.

### Inspect Blood symbols

Open a folder containing `workspace.blood` or `package.blood`. Hover over an identifier or choose **Go → Show Symbol Info** to see its signature. **F12** follows the definition, including a local binding that shadows another name.

Serum looks for Blood 0.0.30 through `BLOOD_BIN` or `PATH` outside the project. It uses the compiler’s built-in `blood lsp --stdio` locally and offline. The active Blood buffer and other unsaved Blood tabs go to the compiler through a pipe. Serum leaves your drafts unsaved. If the compiler is missing, takes longer than 3.5 seconds, or the request exceeds 32 documents or 1 MiB, Serum uses its local name index.

To resolve a Git conflict, open **Source Control** and select a file under **Merge Changes**. In the editor, choose **Current**, **Incoming** or **Both** at a conflict, or choose **Resolve in Merge Editor** to compare the two sides and edit **Result**. Once all conflicts are resolved, **Accept Merge** returns the result to your unsaved draft. Review it, press **Ctrl+S** to save, then stage the file separately with Git.

![Serum’s Merge Editor comparing signal-strength thresholds of 45 and 40 in the Blood theme, with the editable result below](docs/screenshots/serum-merge.png)

### Choose a theme

Serum follows your Sinus theme by default. At startup it reads theme names, authors and colors from `serum-themes.json`, a separate file that Sinus exports without conversation history. If the export is missing or invalid, Serum uses **Material Dark+**. Choose **Blood** for the same palette with red accents, keywords and properties. **One Dark Pro** is also built in.

Select **Theme** in the toolbar to choose a color scheme for Serum alone. Serum saves your choice in its own `theme.json` in your user profile. To reset it, open **Theme** and select **Follow Sinus**. Restart Serum to pick up later changes from Sinus.

## Install Serum

This source tree identifies the standalone editor as **0.2.0**. Published downloads and their checksums are listed by release.

You can [build Serum from source](#build-from-source) or check [GitHub Releases](https://github.com/CoreyRo/Serum/releases) for downloadable builds. Use the installer or archive for your platform and its matching checksums from the same release.

### Windows desktop installer

**Windows installers are unsigned.** Windows may show an unknown publisher. [Verify the installer](#verify-a-public-windows-installer) against an independently obtained SHA-256 digest before running it.

On Windows x64, install the [Visual C++ runtime](https://aka.ms/vc14/vc_redist.x64.exe) if needed. Run `Serum-Setup-windows-x86_64.exe` to install Serum for your account. The default folder is `%LOCALAPPDATA%\Programs\Serum Desktop`. Launch Serum from that folder or the optional shortcut under **Start → Serum Desktop → Serum**.

### Install from the command line

Look for the script, archive and `SHA256SUMS.txt` from the same trusted build. Open a terminal in the folder that contains them. The scripts check the archive against the manifest before installing.

**PowerShell 7 on Windows**

Use `Serum-windows-x86_64.zip` and [install.ps1](scripts/install.ps1). The same Windows runtime applies.

~~~powershell
./install.ps1 -Local .
& "$env:LOCALAPPDATA\Programs\SerumCLI\Serum.exe" .
~~~

To use `serum` from any project, add `%LOCALAPPDATA%\Programs\SerumCLI` to your user `PATH`.

**Linux**

Use `Serum-linux-x86_64.tar.gz` and [install.sh](scripts/install.sh). You need a graphical desktop with Vulkan and FreeType.

~~~sh
sh ./install.sh --local .
"$HOME/.local/bin/serum" .
~~~

The launcher runs the program under `~/.local/opt/serum`. Add `~/.local/bin` to your `PATH` to use `serum` from any project.

### Build a Windows installer

After a [Windows source build](#windows-source-build), install [Inno Setup 6.3 or newer](https://jrsoftware.org/isinfo.php) and open PowerShell 7.3 or newer in the repository root. These commands create the portable ZIP and the desktop installer in `dist/`.

~~~powershell
pwsh -NoProfile -File ./scripts/package-windows.ps1
pwsh -NoProfile -File ./scripts/package-inno.ps1 -CompilerPath 'C:\Program Files (x86)\Inno Setup 6\ISCC.exe'
~~~

### Verify a public Windows installer

Obtain the SHA-256 digest for the installer independently of the download. A checksum shipped alongside the executable cannot establish who supplied it. Set `$approvedInstaller` to the trusted digest and run the [installer check](scripts/verify-public-installer.ps1) in PowerShell 7 on Windows from the repository root. Adjust the installer path to match your download.

~~~powershell
./scripts/verify-public-installer.ps1 -Installer ./dist/Serum-Setup-windows-x86_64.exe -ApprovedInstallerSha256 $approvedInstaller
~~~

The check requires the expected filename, an exact SHA-256 match and an unsigned installer. Stop if the check fails.

### Update or uninstall

Close Serum before updating. Run the new Windows installer into the same folder, or rerun your command line install with the new archive and its matching checksums.

For the desktop installer, open **Windows Settings → Apps → Installed apps**, find **Serum** and select **Uninstall**. For a command line installation, use the matching script in your extracted build folder.

~~~powershell
./install.ps1 -Uninstall
~~~

~~~sh
sh ./install.sh --uninstall
~~~

## Work with agents

You can use Serum alongside any tool that edits local files. [Sinus](https://github.com/CoreyRo/Sinus) integrates agent conversations, a terminal, debugging and project review alongside its embedded editor. The following steps and guides require access to Sinus.

1. Open the same project folder in Sinus and select **View → Serum IDE**.
2. Ask a connected coding agent to explain a failing test and name the file it would change. For the example above, try *Which part of the fixture assumes a Linux path separator? Show me the smallest change that also handles Windows.*
3. Open the file and inspect the proposed edit. If the agent uses a Git worktree, open that checkout to see its version.
4. Review the saved diff in **Source Control** and run the test from the project terminal.

[Connect agents in Sinus](https://github.com/CoreyRo/Sinus/blob/main/docs/help.md#agents-and-models) · [Use the embedded editor](https://github.com/CoreyRo/Sinus/blob/main/docs/help.md#serum-ide)

## Build from source

GitHub Actions builds and tests Serum on GitHub-hosted [Windows](.github/workflows/build.yml) and [Ubuntu](.github/workflows/linux.yml) runners for pushes to `main` and pull requests targeting `main`. The [Blood scan workflow](https://github.com/CoreyRo/Serum/actions/workflows/blood-scan.yml) runs Blood Scanner 0.20.2 on pushes to `main` and all pull requests. The live badge shows the latest result on `main`. See the [local report](docs/blood-scan.md) for reproduction steps.

Install [Blood 0.0.30](https://github.com/anomalyco/blood/releases/tag/v0.0.30) and add its compiler directory to `PATH`. The [editor core](core/) handles documents and project file access. The [desktop app](app/) supplies the native window and controls. Start with [the application entry point](app/shell/main.blood) or open a feature folder such as [the terminal](app/terminal/) or [document editing](core/document/). Each folder keeps its tests beside the implementation and shares the parent package manifest.

Clone the public repository with Git.

~~~sh
git clone https://github.com/CoreyRo/Serum.git
cd Serum
~~~

If you work on Serum with a coding agent, start with [AGENTS.md](AGENTS.md) and the [Aorta skill](.agents/skills/aorta/SKILL.md). On Windows, follow the [local setup](.agents/skills/aorta/SKILL.md#set-up-the-tools) to install Aorta 0.3.2 and verify Blood. After the doctor step sets `$H`, run these local checks at the workspace root.

~~~powershell
& $H context serum.save_document
& $H verify 'shared document'
& $H finish
~~~

### Windows source build

Use PowerShell 7 in an x64 Visual Studio developer shell with C++ build tools, the Windows SDK, LLVM, the [Visual C++ runtime](https://aka.ms/vc14/vc_redist.x64.exe) and Aorta 0.3.2. Run these commands from the repository root.

~~~powershell
blood pkg fetch
pwsh -NoProfile -File ./scripts/test-windows.ps1
pwsh -NoProfile -File ./scripts/build-windows.ps1
./Serum.exe .
~~~

### Linux source build

On x86_64 Linux, install Clang 19, LLD 19 and [wgpu native 29.0.1.1](https://github.com/gfx-rs/wgpu-native/releases/tag/v29.0.1.1). Set `WGPU_PREFIX` to the folder containing `lib/libwgpu_native.so` and `include/webgpu/`. The [Linux toolchain check](scripts/toolchain-linux.sh) requires identical copies of `webgpu.h` and `wgpu.h` in `/usr/local/include/webgpu/`. Run these commands from the repository root.

~~~sh
blood pkg fetch
bash ./scripts/test-linux.sh
bash ./scripts/build-linux.sh
./serum .
~~~

For local Aorta checks, use a trusted Linux build and install it at `~/.local/bin/aorta`, add its directory to PATH, or set `AORTA_BIN` to its absolute path. When installed, the test and build scripts use Python 3 to validate `aorta doctor` and select the Blood 0.0.30 compiler it reports. See the [Linux host instructions](.agents/skills/aorta/SKILL.md#linux-host).

Keep `lib/libwgpu_native.so` with the Linux executable.

## License and trademarks

[Report a security issue privately](SECURITY.md)

Copyright © 2026 Corey Rodems. Serum’s own code is licensed under the [GNU Affero General Public License version 3 only](LICENSE) (`AGPL-3.0-only`). The Sinus and Serum IDE names and logos are covered by the [trademark policy](TRADEMARKS.md). Bundled components retain their [respective licenses and notices](THIRD_PARTY_NOTICES.md).
