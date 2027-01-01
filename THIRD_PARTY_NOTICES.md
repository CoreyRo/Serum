# Serum IDE copyright and notices

Copyright © 2026 Corey Rodems. The Serum IDE application and shared Serum source are licensed under the GNU Affero General Public License, version 3 only (`AGPL-3.0-only`). The names and marks have a separate trademark policy. [Software license](LICENSE) · [Trademarks](TRADEMARKS.md)

## Blood

Serum uses Blood 0.0.30. The desktop application uses the local Serum core package and Blood's `ui`, `ui.app`, `pty` and `vt` packages. The terminal uses a modified copy of the [Blood 0.0.30 PTY package](https://github.com/anomalyco/blood/tree/c28f09053cb2fdabfd3bd6ee6aa8222ad3614309/pkg/pty) for pseudoterminal sessions and `vt` to interpret terminal output. The copy in `vendor/pty` keeps descriptor I/O and cleanup inside the PTY service so the editor does not require direct libc access. Blood's runtime, standard library and packages carry the Blood MIT license and upstream component notices, including the Unicode data notice. The upstream notice also identifies material used in Blood's own tools and tests. [Blood MIT license](licenses/blood/LICENSE) · [Blood component notices](licenses/blood/THIRD-PARTY-NOTICES.md) · [Unicode License V3](licenses/blood/UNICODE-LICENSE.txt)

## Native graphics and installers

The Linux x86-64 package uses wgpu-native v29.0.1.1. Its `lib/libwgpu_native.so` has SHA-256 `be0d8270dd9d78e1039eeb413ee21be8a89776a752e56d6b0f57eefbbc2d749c`. The binary package includes the upstream `licenses/wgpu-native/LICENSE.MIT` and `licenses/wgpu-native/LICENSE.APACHE`. The notice inventory covers Rust and graphics components identified in this library. Linux uses system FreeType. Portions of this software are copyright © The FreeType Project (www.freetype.org). All rights reserved. [Graphics dependency notices](licenses/wgpu-deps/NOTICE.txt) · [wgpu-native release](https://github.com/gfx-rs/wgpu-native/releases/tag/v29.0.1.1)

Windows uses the separately installed Microsoft Visual C++ x64 runtime. The Windows setup wizard uses Inno Setup by Jordan Russell and Martijn Laan and retains its installer notices. [Microsoft runtime](https://learn.microsoft.com/en-us/cpp/windows/latest-supported-vc-redist) · [Inno Setup](https://jrsoftware.org/isinfo.php)

## Artwork and typography

Corey Rodems confirmed ownership of the Aorta icon and logo and authorized their use in Sinus and Serum IDE under the existing [brand policy](TRADEMARKS.md).

The Serum IDE wordmark and editor mark come from the Sinus project. The wordmark uses outlined Montserrat SemiBold lettering, also used in the README illustration. Montserrat is copyright 2024 The Montserrat.Git Project Authors and is licensed under the SIL Open Font License, version 1.1. The editor uses system fonts. [Serum wordmark](assets/Serum.svg) · [Editor mark](assets/Serum-icon.svg) · [Montserrat copyright and license](licenses/fonts/Montserrat-OFL.txt)

## Material Dark+

The built-in Material Dark+ colors are adapted from [MaterialDarkPlus 0.0.1](https://marketplace.visualstudio.com/items?itemName=SteveSevetS.materialdarkplus).

MIT License

Copyright (c) 2019 Stefano Golzio

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
