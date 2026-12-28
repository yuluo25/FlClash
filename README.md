<div align="center">

<img src="assets/images/icon.png" alt="FlClash Quality" width="88">

# FlClash Quality

**FlClash Quality** is an independent build of [FlClash](https://github.com/concord-net/FlClash) with network and proxy quality tests.

**English** · [简体中文](README_zh_CN.md)

[![Release](https://img.shields.io/github/v/release/yuluo25/FlClash?include_prereleases&style=flat-square&label=release)](https://github.com/yuluo25/FlClash/releases)
[![Downloads](https://img.shields.io/github/downloads/yuluo25/FlClash/total?style=flat-square&logo=github)](https://github.com/yuluo25/FlClash/releases)
[![License](https://img.shields.io/github/license/yuluo25/FlClash?style=flat-square)](LICENSE)

[Download](#download) · [Changelog](CHANGELOG.md) · [Build from source](#build-from-source)

</div>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="snapshots/preview-dark.png">
    <img alt="FlClash dashboard on a MacBook and a phone" src="snapshots/preview.png" width="92%">
  </picture>
</p>

## Features

- **One app for Android, Windows, macOS and Linux**, with x64 and ARM64 builds on the desktop.
- **Concord core** with rule routing, proxy groups, latency tests, system proxy and TUN mode.
- **Profiles** from a subscription link or a file, with a built-in editor, override scripts, and custom rules,
  proxies and proxy groups.
- **Live views** of connections, requests, DNS queries and logs.
- **Material You design with Apple-style interaction**: dynamic color, light and dark themes, continuous corners,
  sheets that snap between heights, and layouts that adapt from phones to desktops, built on the
  [prism_ui](https://github.com/chen08209/prism_ui) component library.
- **Backup and restore** through WebDAV or a local file.
- **Platform touches**: a Quick Settings tile, per-app proxy and Android TV support on Android; a tray menu and
  global hotkeys on the desktop.
- **Open source and ad-free**, licensed under GPL-3.0.

## Download

Download FlClash Quality from [GitHub Releases](https://github.com/yuluo25/FlClash/releases).

| Platform | Packages | Notes |
| --- | --- | --- |
| Android | APK for `arm64` (arm64-v8a), `armv7` (armeabi-v7a) and `amd64` (x86_64) | Most phones use `arm64`. |
| Windows 10 and later | Installer (`.exe`) or portable `.zip`, for x64 and ARM64 | Pick ARM64 on Snapdragon and other ARM laptops. |
| macOS 12 and later | DMG for Apple Silicon and Intel | Open FlClash Quality.app. |
| Linux | `.deb`, `.rpm` and AppImage, for x64 and ARM64 | See the tray note below. |

<p>
  <a href="https://github.com/yuluo25/FlClash/releases"><img alt="Get it on GitHub" src="snapshots/get-it-on-github.svg" height="56"></a>
</p>

**Moving from FlClash or an earlier preview**

Quit the old app from the tray first. On Windows, install Quality in its own directory or extract the portable ZIP into a new folder and open `FlClashQuality.exe`. The installer and portable build share the same Quality settings. The Linux package and command are `flclash-quality`. Use `FlClash Quality.app` on macOS.

On first launch, Quality can copy subscriptions, profiles, rules and scripts from the folder shared by FlClash and the earlier preview. Import only trusted content. The original files stay in place. System proxy, TUN, startup settings, history and certificates stay separate. To import later, export a local backup from the previous app and use the profiles-only restore option in Quality.

Run one desktop client at a time. When Quality detects a locked FlClash data folder it waits for the old client to exit. If the old updater opens the release page, download the Quality package there. Android keeps its separate `com.follow.clash.quality` application ID and signing key.

**macOS first launch**

The app is not notarized, so macOS refuses to open it the first time. After dragging it to Applications, run
`xattr -dr com.apple.quarantine "/Applications/FlClash Quality.app"`, or choose Open Anyway under System Settings > Privacy &
Security. Later updates install from inside the app.

**Linux tray icon**

The tray icon is a StatusNotifierItem. KDE Plasma, XFCE and most panels show it as is; GNOME needs the
AppIndicator and KStatusNotifierItem Support extension.

**Unattended desktop**

FlClash Quality starts the core only after the disclaimer is accepted. Where nobody can click it, such as a container, set
`FLCLASH_ACCEPT_DISCLAIMER=1` in the app's environment to accept it on first launch.

## Usage

**Import a profile from a link.** Open a `flclash-quality://` link to send a subscription to Quality. The desktop app leaves the original handlers alone. It still accepts `clash://`, `clashmeta://` and `flclash://` links pasted into the app.

```text
flclash-quality://install-config?url=<URL-encoded subscription link>
```

**Automate on Android.** Tasker, MacroDroid and similar apps can start, stop or toggle the proxy by starting an
activity with one of these actions:

```text
com.follow.clash.quality.action.START
com.follow.clash.quality.action.STOP
com.follow.clash.quality.action.TOGGLE
```

From a computer, the same works over adb:

```bash
adb shell am start -a com.follow.clash.quality.action.TOGGLE
```

## Build from source

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.50 (release builds use 3.50.3),
[Go](https://go.dev/dl/) 1.27 and [Rust](https://rustup.rs/) installed through rustup. Each platform builds on its own
host, except Android, which builds anywhere.

```bash
git clone --recursive https://github.com/yuluo25/FlClash.git
cd FlClash
flutter pub get
dart run tool/package.dart android   # or windows, macos, linux
```

Packages land in `dist/`. The Go core and the Rust libraries are compiled as part of the Flutter build.

| Platform | Also needed |
| --- | --- |
| Android | Android SDK with the NDK. Add `--arch arm64` to build a single ABI. |
| Windows | GCC (MinGW-w64) for the core and [Inno Setup](https://jrsoftware.org/isinfo.php) 6 for the installer. |
| macOS | Xcode and Node.js. The script installs `appdmg` through npm. |
| Linux | Debian or Ubuntu. The script installs the build packages with apt and downloads `appimagetool`. |

Run `dart run tool/package.dart --help` for the remaining options, such as `--targets` to build only some package formats or `--dry-run` to list the files a run would write.

## Support

Report problems with FlClash Quality in [GitHub Issues](https://github.com/yuluo25/FlClash/issues).

<a href="https://star-history.com/#yuluo25/FlClash&Date">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=yuluo25/FlClash&type=Date&theme=dark">
    <img alt="Star history" src="https://api.star-history.com/svg?repos=yuluo25/FlClash&type=Date" width="640">
  </picture>
</a>

## License

FlClash Quality is released under the [GPL-3.0 license](LICENSE).
