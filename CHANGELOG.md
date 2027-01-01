# Serum changelog

## Unreleased

- Source builds now use Blood 0.0.29. Windows checks use Aorta 0.3.1.

- Restricted the terminal worker to its pseudo-terminal interface. The editor no longer grants it general access to the C runtime.

- Reorganized the application and shared editor core into feature folders, with tests alongside the code they exercise. The [source build guide](README.md#build-from-source) reflects the new layout.

## [0.1.0](https://github.com/CoreyRo/Serum/releases/tag/v0.1.0) · 2026-12-31

- Open a local project without an AI account. Browse files, edit in tabs and navigate a file by symbol.
- Resolve merge conflicts side by side. Choose incoming, current or both changes for each conflict and edit the result before saving. Staging is a separate action.
- Windows x64 downloads include an unsigned installer and a portable ZIP. Linux x86-64 has a portable tarball. The release includes SHA-256 checksums.
- Windows installation, opening a file and uninstalling were checked on an existing system. Clean Windows installations and upgrades remain unverified. Linux package testing covered Ubuntu.
