<p align="center">
  <img src="assets/cover.svg" width="100%" alt="LidOpen 开盖息屏，两台外接显示器工作，MacBook 内屏关闭">
</p>

<h1 align="center">MacBook 开盖息屏，只用外接显示器</h1>

<p align="center">
  开着盖子使用麦克风、摄像头和键盘，让内屏退出 macOS 桌面。<br>
  窗口和鼠标都留在看得见的屏幕上。
</p>

<p align="center">
  <a href="README.md">English</a> · <strong>简体中文</strong> &nbsp; / &nbsp;
  <a href="#安装">安装</a> · <a href="#显示器设置">显示器设置</a> · <a href="#常见问题">常见问题</a> · <a href="https://github.com/qfzc/LidOpen/issues">反馈</a>
</p>

## 安装

LidOpen 是用 SwiftUI 编写的 macOS 菜单栏应用，支持简体中文和英文，跟随系统语言偏好。

**从源码构建**需要 Xcode Command Line Tools。若尚未安装，请先运行 `xcode-select --install`。升级前请退出旧版。

```sh
git clone https://github.com/qfzc/LidOpen.git
cd LidOpen
bash build.sh
open ~/Applications/LidOpen.app
```

> [!NOTE]
> 已在搭载 M1 Pro 的 MacBook Pro 和 macOS 15.7.3 上验证。应用使用非公开的 CoreGraphics 接口 `CGSConfigureDisplayEnabled`，其他机型和系统版本的表现可能不同。

## 显示器设置

<img align="right" width="44%" src="assets/settings-zh-Hans.png" alt="LidOpen 中文设置窗口，两台 4K 外接屏保持开启，内置显示屏已关闭">

### 在办公桌前只用外接屏

点击菜单栏「内屏」→「显示器设置…」，开启「自动关闭 MacBook 内屏」，勾选办公桌上的显示器。

任意一台选中的显示器处于扩展模式时，内屏就会关闭。最后一台选中的显示器断开后，应用会尝试恢复内屏。

### 开会时用内置麦克风

保持开盖，就能继续使用内置摄像头和麦克风。若会议软件正在用其他输入设备，请在其中选择 MacBook 麦克风。LidOpen 不会改动音频设置。

### 随时切回三屏

点击「全部开启」即可暂停自动模式并恢复屏幕。也可以按名称单独开关某一块屏幕。手动切换内屏会暂停自动模式。

<br clear="right">

## 常见问题

<details>
<summary><strong>开盖息屏和把亮度调到零有什么区别？</strong></summary>

亮度调到零后，屏幕仍占用桌面空间。LidOpen 在 macOS 中断开这块屏幕，窗口就不会跑到黑屏上。外接屏失去信号后是否待机取决于硬件。

</details>

<details>
<summary><strong>怎样让办公桌上的两台显示器触发息屏，连接会议室投影仪时保留内屏？</strong></summary>

首次启动默认选择当前扩展屏。只勾选办公桌上的两台显示器，取消勾选投影仪。请使用扩展桌面模式，镜像模式下部分开关受限。设置按显示器 UUID 保存，更换接口或扩展坞后可能需要重新勾选。

</details>

<details>
<summary><strong>如何恢复屏幕或卸载应用？</strong></summary>

关闭窗口后应用仍在菜单栏运行。卸载前请选择「恢复全部并退出」，再从个人应用程序目录移除应用。手动关闭外接屏的记录仅在本次运行中有效。异常退出后可以重新插拔外接屏，必要时重新登录。

</details>

[反馈显示器问题](https://github.com/qfzc/LidOpen/issues/new)时，请附上机型、macOS 版本、显示器连接方式和复现步骤。
