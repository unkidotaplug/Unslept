<div align="center">
  <img src="assets/icon.png" width="120" alt="Unslept">
  <h1>Unslept</h1>
  <p><b>Keep your Mac awake while AI writes code — even with the lid closed.</b></p>

  <p>
    <a href="https://github.com/unkidotaplug/Unslept/releases/latest/download/Unslept.dmg"><b>⬇️ Download Unslept.dmg</b></a> ·
    <a href="https://unkidotaplug.github.io/Unslept/"><b>🌐 Website</b></a>
  </p>

  <p>
    <img src="https://img.shields.io/badge/macOS-13%2B-blue" alt="macOS 13+">
    <img src="https://img.shields.io/badge/Windows-10%2F11-blue" alt="Windows 10/11">
    <img src="https://img.shields.io/badge/Linux-systemd-blue" alt="Linux systemd">
    <img src="https://img.shields.io/badge/deps-none-brightgreen" alt="no deps">
    <img src="https://img.shields.io/badge/version-1.3.0-blueviolet" alt="version">
  </p>

  <img src="assets/screenshot.png" width="300" alt="Unslept menu bar popover">
</div>

---

## What is this

Unslept lives in the menu bar and keeps your Mac awake, including with the lid closed. macOS requires one administrator approval to install its small system helper; after that, turning sleep protection on or off does not ask for a password.

## Features

- 🔒 **Stays awake with the lid closed** — one-time administrator approval for the system helper
- 🌙 **Menu bar icon** — the lock toggles between on and off
- ⏱ **Auto-off** — the Mac sleeps on its own after 1 / 2 / 4 / 8 hours
- ⚡ **Launch at login**
- 🪶 **No dependencies** — native Swift, ~600 KB, nothing to install

## Installation

1. **[Download Unslept.dmg](https://github.com/unkidotaplug/Unslept/releases/latest/download/Unslept.dmg)** and open it.
2. Drag **Unslept** into your **Applications** folder (the shortcut is in the same window).
3. First launch: **right-click Unslept → “Open” → “Open”**.
   _The app isn't signed with a paid Apple certificate, so macOS asks for confirmation — only on the first launch._

   If macOS says the app is “damaged”, run this in Terminal:
   ```bash
   xattr -dr com.apple.quarantine /Applications/Unslept.app
   ```
4. A lock icon appears in the menu bar — that's Unslept.

## Usage

| Action | What it does |
|---|---|
| **Turn on** | Prevents system sleep, including when the lid is closed; the helper is installed with one-time administrator approval |
| **Turn off** / **Quit** | Restores normal sleep behavior |
| **Auto-off** | Auto-disables on a timer (1–8 hours) |
| **Launch at login** | Starts Unslept when you log in |

> On first use, macOS asks once to authorize installation of Unslept's sleep helper. After setup, toggling sleep protection does not ask for a password. Turn Unslept off via **Turn off** or **Quit** to restore normal sleep behavior.

To remove the privileged helper, run `sudo /bin/bash "/Applications/Unslept.app/Contents/Resources/uninstall-sleep-helper.sh"` in Terminal before deleting the app.

## How it works

Unslept uses `caffeinate -i -d` for idle sleep and a narrowly scoped, administrator-installed helper for `pmset disablesleep`. The helper accepts only on/off requests from the active console user and resets the setting if the app disconnects or the Mac restarts.

## Cross-platform CLI (Windows / Linux)

The polished menu-bar app above is macOS-only. For **Windows** and **Linux** there's a lightweight command-line version that uses the same idea — block idle sleep *and* the lid-close action separately — written in pure Python (standard library only, no third-party packages).

```bash
pipx install git+https://github.com/unkidotaplug/Unslept
unslept                 # keep awake until Ctrl+C
unslept --timer 120     # auto-off after 120 minutes
```

| OS | Idle sleep | Lid-close | Privileges |
|---|---|---|---|
| **macOS** | `caffeinate -i -d` | `pmset disablesleep` | `sudo` for the lid part |
| **Windows 10/11** | `SetThreadExecutionState` | `powercfg` LIDACTION → *Do nothing* (backed up & restored) | **Administrator** terminal |
| **Linux (systemd)** | `systemd-inhibit` | `--what=handle-lid-switch` inhibitor lock | none |

On every platform the original sleep/lid behavior is **always restored** on exit — clean quit, `Ctrl+C`, or crash. On Windows the original lid action is saved to disk before being changed, so even a hard kill is recovered on the next launch.

> ⚠️ **Windows:** run the terminal *as Administrator*, otherwise the lid-close action can't be changed and closing the lid will still sleep the PC.

## Build from source

```bash
git clone https://github.com/unkidotaplug/Unslept.git
cd Unslept
bash build.sh        # compile + assemble the .app (ad-hoc signed)
open build/Unslept.app
bash dist.sh         # (optional) build the .dmg for distribution
```

Requirements: macOS 13+, Xcode Command Line Tools (Swift 6).

## License

Unslept is licensed under the **GNU General Public License v3.0** — see [LICENSE](LICENSE).

You're free to use, study, and modify the code. But any **distributed** derivative work must also be open-sourced under GPLv3 and **retain the original copyright/attribution**. You cannot take this code into a closed-source product.

The name **“Unslept”** and its icon are project branding.

---

<div align="center"><sub>Made for vibe coders · 2026</sub></div>
