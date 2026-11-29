# NppShell local build

This directory vendors the official Notepad++ shell extension source:

- upstream: `https://github.com/notepad-plus-plus/nppShell`
- commit: `9a8aeb6` (NppShell v1.6)
- license: GPL-3.0 (see `LICENSE`)

## Local changes

The clean build ships the classic Explorer command handler only. It does not
ship or register the Windows 11 sparse MSIX package.

Changes from upstream:

1. `Installer.cpp` checks whether `NppShell.msix` exists before registering or
   unregistering the sparse package. Without the file, only the classic
   `Edit with Notepad++` command is registered.
2. `NppShell.vcxproj` no longer runs `makeappx` after build, because no MSIX is
   packaged.

The classic menu works on Windows 10 and Windows 11. On Windows 11 it may appear
under **Show more options** rather than the top-level context menu, because the
latter requires a signed sparse package.
