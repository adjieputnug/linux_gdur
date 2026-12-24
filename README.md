# Linux GDUR

Automated installer and uninstaller for **GDU (Go Disk Usage Analyzer)** configured with `sudo` root privileges for scanning full drives across **Linux distributions** (Debian/Ubuntu, Fedora/RHEL, Arch/Manjaro, openSUSE, and immutable/OSTree systems).

## Features

- **Multi-Distro Dependency Handling**: Checks for required system tools (`curl`, `git`, `sudo`) and installs missing dependencies via `apt`, `dnf`, `pacman`, `zypper`, or guides installation on immutable OSTree systems (`rpm-ostree`).
- **Automated Homebrew Setup**: Installs **Homebrew** (Linuxbrew) if not present and ensures `brew shellenv` is configured in existing shell rc files (`~/.bashrc` and `~/.zshrc`).
- **GDU Installation**: Installs `gdu` via Homebrew and automatically detects the `gdu-go` or `gdu` binary path.
- **Application Launcher Shortcut**: Creates a desktop entry (`~/.local/share/applications/gdu-root.desktop`) named **GDU Disk Analyzer (Root)** that runs `sudo <gdu_bin> -i /proc,/sys,/dev,/run[,/sysroot] /` (dynamically excluding `/sysroot` when present on immutable systems).
- **Bash & Zsh Alias (`gdur`)**: Adds an idempotent `gdur` alias to `~/.bashrc` and `~/.zshrc` (when present) for quick root disk scanning from the terminal.
- **Clean Uninstallation**: Includes a `--uninstall` option that removes the desktop shortcut, the `gdur` alias, and the Homebrew `gdu` package while preserving Homebrew itself.

## Installation

1. Clone this repository:
   ```bash
   git clone https://github.com/adjieputnug/linux_gdur.git
   cd linux_gdur
   ```
2. Run the installer (do **not** run with `sudo`; the script will prompt for `sudo` only when needed):
   ```bash
   ./gdu-root-installer.sh
   ```

## Usage

- **GUI / Application Launcher**: Open your application launcher / start menu and search for `GDU Disk Analyzer (Root)`.
- **Terminal**: Run `source ~/.bashrc` (or `source ~/.zshrc` for Zsh, first time only), then run:
  ```bash
  gdur
  ```

## Uninstallation

To remove the desktop shortcut, `gdur` terminal alias, and the `gdu` Homebrew package:

```bash
./gdu-root-installer.sh --uninstall
```

## Upstream Tools & Licenses

This repository only provides an automated installer and configuration wrapper script. It does not bundle, modify, redistribute, or claim ownership of any upstream software.

- **gdu (Go Disk Usage Analyzer)**: [https://github.com/dundee/gdu](https://github.com/dundee/gdu) — Licensed under the **MIT License**. Installed unmodified via Homebrew (`brew install gdu`).
- **Homebrew**: [https://brew.sh](https://brew.sh) ([https://github.com/Homebrew/brew](https://github.com/Homebrew/brew)) — Licensed under the **BSD 2-Clause License**. Installed via the official Homebrew install script (`Homebrew/install`).

All copyrights and trademarks belong to their respective authors and maintainers.

