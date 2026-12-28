<div align="center">

<img src="assets/images/icon.png" alt="FlClash Quality" width="88">

# FlClash Quality

**FlClash Quality** 是基于 [FlClash](https://github.com/concord-net/FlClash) 的独立构建，增加了线路质量检测。

[English](README.md) · **简体中文**

[![Release](https://img.shields.io/github/v/release/yuluo25/FlClash?include_prereleases&style=flat-square&label=release)](https://github.com/yuluo25/FlClash/releases)
[![Downloads](https://img.shields.io/github/downloads/yuluo25/FlClash/total?style=flat-square&logo=github)](https://github.com/yuluo25/FlClash/releases)
[![License](https://img.shields.io/github/license/yuluo25/FlClash?style=flat-square)](LICENSE)

[下载](#下载) · [更新日志](CHANGELOG.md) · [从源码构建](#从源码构建)

</div>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="snapshots/preview-dark.png">
    <img alt="FlClash 在 MacBook 与手机上的仪表盘" src="snapshots/preview.png" width="92%">
  </picture>
</p>

## 功能

- **一个应用覆盖 Android、Windows、macOS 和 Linux**，桌面端同时提供 x64 与 ARM64 版本。
- **Concord 内核**：规则分流、代理组、延迟测试、系统代理与 TUN 模式。
- **配置管理**：通过订阅链接或文件导入配置，内置编辑器，支持覆写脚本以及自定义规则、代理和代理组。
- **实时查看**连接、请求、DNS 查询和日志。
- **Material You 设计，融合 Apple 式交互**：支持动态取色、浅色与深色主题，连续曲率圆角，弹出面板可在几档高度间吸附，布局随屏幕从手机到桌面自适应；界面组件来自 [prism_ui](https://github.com/chen08209/prism_ui)。
- **备份与恢复**：通过 WebDAV 或本地文件。
- **平台细节**：Android 上有快捷设置磁贴、分应用代理和 Android TV 支持；桌面端有托盘菜单和全局快捷键。
- **开源无广告**，以 GPL-3.0 协议发布。

## 下载

从 [GitHub Releases](https://github.com/yuluo25/FlClash/releases) 下载 FlClash Quality。

| 平台 | 安装包 | 说明 |
| --- | --- | --- |
| Android | `arm64`（arm64-v8a）、`armv7`（armeabi-v7a）、`amd64`（x86_64）三种 APK | 绝大多数手机选 `arm64`。 |
| Windows 10 及以上 | 安装版（`.exe`）或便携版（`.zip`），分 x64 与 ARM64 | 骁龙等 ARM 架构笔记本选 ARM64。 |
| macOS 12 及以上 | Apple Silicon 与 Intel 两种 DMG | 打开 FlClash Quality.app。 |
| Linux | `.deb`、`.rpm` 和 AppImage，分 x64 与 ARM64 | 托盘依赖见下方说明。 |

<p>
  <a href="https://github.com/yuluo25/FlClash/releases"><img alt="Get it on GitHub" src="snapshots/get-it-on-github.svg" height="56"></a>
</p>

**从原版或旧预览版切换**

请先从托盘退出旧版。Windows 安装版请选择独立目录，便携版请解压到新文件夹，再打开 `FlClashQuality.exe`。两个 Windows 版本共用 Quality 自己的设置。macOS 打开 `FlClash Quality.app`，Linux 包名和命令都是 `flclash-quality`。

首次启动时，如果检测到原版和旧预览版共用的数据目录，可以选择复制订阅、配置、规则和脚本。请只导入可信内容。原文件保留，系统代理、TUN、开机自启、历史和证书不随之导入。跳过后仍可从旧版导出本地备份，在 Quality 的“备份与恢复”里选择“仅恢复配置文件”。

两个桌面客户端请分开运行。Quality 检测到旧版占用数据目录时，会提示完全退出旧版后重试。旧更新器如果跳转到发布页，请手动下载对应的 Quality 安装包。Android 沿用独立包名 `com.follow.clash.quality` 和原有的 Quality 签名。

**macOS 首次打开**

应用未经 Apple 公证，macOS 第一次会拒绝打开。拖进“应用程序”后运行
`xattr -dr com.apple.quarantine "/Applications/FlClash Quality.app"`，或在“系统设置 > 隐私与安全性”里点“仍要打开”。之后的更新在应用内直接安装。

**Linux 托盘图标**

托盘图标是 StatusNotifierItem。KDE Plasma、XFCE 和多数面板直接显示；GNOME 需要安装 AppIndicator and KStatusNotifierItem Support 扩展。

**无人值守的桌面环境**

FlClash Quality 要在免责声明被接受后才会启动核心。在容器等无人点击的环境里，可在应用的环境变量中设置
`FLCLASH_ACCEPT_DISCLAIMER=1`，首次启动时即视为接受。

## 使用

**通过链接导入配置。** 使用 `flclash-quality://` 链接可直接打开 Quality。桌面端保留原有链接的系统关联，应用内仍能识别 `clash://`、`clashmeta://` 和 `flclash://` 链接。

```text
flclash-quality://install-config?url=<经过 URL 编码的订阅链接>
```

**Android 自动化。** Tasker、MacroDroid 等应用可以用下面的 Action 启动 Activity，从而启动、停止或切换代理：

```text
com.follow.clash.quality.action.START
com.follow.clash.quality.action.STOP
com.follow.clash.quality.action.TOGGLE
```

在电脑上也可以通过 adb 触发：

```bash
adb shell am start -a com.follow.clash.quality.action.TOGGLE
```

## 从源码构建

需要 [Flutter](https://docs.flutter.dev/get-started/install) 3.50（正式版构建使用 3.50.3）、[Go](https://go.dev/dl/) 1.27，
以及通过 rustup 安装的 [Rust](https://rustup.rs/)。桌面端需要在对应系统上构建，Android 在任意系统上都能构建。

```bash
git clone --recursive https://github.com/yuluo25/FlClash.git
cd FlClash
flutter pub get
dart run tool/package.dart android   # 或 windows、macos、linux
```

安装包输出到 `dist/`。Go 内核和 Rust 库会在 Flutter 构建过程中一并编译。

| 平台 | 额外依赖 |
| --- | --- |
| Android | 带 NDK 的 Android SDK。加上 `--arch arm64` 可以只构建单个 ABI。 |
| Windows | 编译内核用的 GCC（MinGW-w64），以及打包安装程序用的 [Inno Setup](https://jrsoftware.org/isinfo.php) 6。 |
| macOS | Xcode 与 Node.js。脚本会通过 npm 安装 `appdmg`。 |
| Linux | Debian 或 Ubuntu。脚本会用 apt 安装构建所需的软件包，并下载 `appimagetool`。 |

其余选项可以运行 `dart run tool/package.dart --help` 查看，例如用 `--targets` 只构建部分安装包格式，用 `--dry-run` 列出这次会生成的文件。

## 支持

FlClash Quality 的问题和功能建议请提交到 [GitHub Issues](https://github.com/yuluo25/FlClash/issues)。

<a href="https://star-history.com/#yuluo25/FlClash&Date">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=yuluo25/FlClash&type=Date&theme=dark">
    <img alt="Star history" src="https://api.star-history.com/svg?repos=yuluo25/FlClash&type=Date" width="640">
  </picture>
</a>

## 许可证

FlClash Quality 以 [GPL-3.0 协议](LICENSE)发布。
