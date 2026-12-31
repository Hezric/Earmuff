<div align="center">
  <h1>🎧 Earmuff</h1>
  <p>A quiet guard for sudden volume jumps.</p>
  <p><a href="https://github.com/Hezric/Earmuff/actions/workflows/ci.yml"><img src="https://github.com/Hezric/Earmuff/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a> <a href="https://github.com/Hezric/ScoopZephyr#install"><img src="https://img.shields.io/badge/Scoop-Zephyr-blue" alt="Scoop Zephyr"></a> <a href="https://github.com/Hezric/Earmuff/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT license"></a></p>
  <p>English · <a href="README.zh-CN.md">中文</a></p>
</div>

<p align="center"><img src="docs/images/flyout.en.png" width="864" alt="Earmuff flyout in light and dark themes"><br><sub>Browser preview with simulated devices. Windows uses its native material.</sub></p>

Plug in headphones, switch an output, or wake from a system reset, and Windows can suddenly jump back to 100%—loud enough to sting. Earmuff sits quietly in the tray and lowers the volume when it detects a spike. New devices are protected by default: full volume drops to 10%, and anything above 42% is pulled back to the cap. Each device keeps its own switch.

| Capability | Earmuff | Windows Volume Mixer | EarTrumpet / SoundSwitch |
| --- | :---: | :---: | :---: |
| Automatically catches sudden jumps to 100% | ✓ | ✗ | ✗ |
| Applies one adjustable ceiling to protected outputs | ✓ | ✗ | ✗ |
| Protects newly connected outputs by default | ✓ | ✗ | ✗ |
| Timed pause with automatic resume | ✓ | ✗ | ✗ |

## Install

On Windows 11 with WebView2, install from [ScoopZephyr](https://github.com/Hezric/ScoopZephyr):

```powershell
scoop bucket add zephyr https://github.com/Hezric/ScoopZephyr
scoop install zephyr/earmuff
```

Or download the Windows x64 archive from [Releases](https://github.com/Hezric/Earmuff/releases/latest), verify `SHA256SUMS`, and extract it. Launching enables protection immediately. Manage login startup separately; with Scoop, point it at the `current` executable.

## Use with an agent

Copy this installation prompt to your agent.

```text
Install Earmuff from https://github.com/Hezric/Earmuff/releases/latest.
Verify the Windows x64 archive against SHA256SUMS, extract it, and check
earmuff.exe exists and read (Get-Item <path-to-earmuff.exe>).VersionInfo.FileVersion
without launching. Preserve settings and startup registration.
Launching enables volume protection; ask for authorization before launch.
Install the earmuff Skill separately through my existing Skill manager. If I have
none, ask first and recommend npx skills add Hezric/Earmuff -g (Vercel skills CLI,
https://github.com/vercel-labs/skills; Node.js 22.20+). Verify its path and contents.
```

## Default settings

A volume level that feels comfortable on speakers can hurt when you switch to headphones. Windows Volume Mixer sets the current level. Earmuff can lower it again if another program turns it up. Here is what happens with the default settings.

| Incoming volume | Protected output | Unprotected output |
| --- | --- | --- |
| 30% | 30% | 30% |
| 60% | 42% | 60% |
| 100% | 10% | 100% |

The slider percentage does not measure sound pressure.

Click the tray icon to choose which devices to protect. Right-click to pause, resume or quit. Restarting resumes protection. Settings are saved in `%APPDATA%\Earmuff\Earmuff.toml` by default.

## Portable settings

Scoop enables portable data automatically. Outside Scoop, stop the app and create an empty `portable` file beside the executable; settings then use `data/Earmuff.toml`. See the behavior guide below before migrating existing settings or checking click and pause details.

[Usage and behavior](https://github.com/Hezric/Earmuff/blob/main/docs/features/volume-guard.md)

The portable archive includes license notices in `licenses/`.
