<p align="center">
  <img src="assets/LidOpen.svg" width="128" height="128" alt="LidOpen – MacBook 开盖息屏工具">
</p>

# LidOpen · MacBook 开盖息屏

**保持 MacBook 开盖，关闭内置屏幕，只用外接显示器。** LidOpen 是一款用 Swift 和 SwiftUI 编写的 macOS 菜单栏工具。你可以让内屏退出桌面，继续使用内置麦克风、摄像头和键盘，鼠标和窗口也不会跑到已关闭的屏幕上。

[English guide](README.en.md) · [安装](#安装) · [使用](#使用) · [常见问题](#常见问题)

**Turn off your MacBook display with the lid open.** Choose which external monitors trigger automatic display switching, or toggle each screen from the macOS menu bar.

## 安装

已在 Apple M1 Pro、macOS 15.7.3 上验证。需要 Xcode Command Line Tools。首次安装开发工具可运行 `xcode-select --install`。升级前请先从菜单栏退出旧版。

```sh
git clone https://github.com/qfzc/LidOpen.git
cd LidOpen
bash build.sh
open ~/Applications/LidOpen.app
```

应用安装到当前用户的「应用程序」目录，无需 BetterDisplay。界面默认跟随系统，支持简体中文、繁体中文、英语、日语、韩语、法语、德语、西班牙语和葡萄牙语。可在设置窗口底部的「语言」菜单切换，选择会立即生效并自动保存。

## 使用

打开 LidOpen，或点击菜单栏「内屏」→「显示器设置…」。关闭窗口后，应用继续在后台运行。

- **只用外接屏**：打开「自动关闭 MacBook 内屏」，勾选办公桌上的外接显示器。任一勾选的屏幕处于活动扩展模式时，内屏自动关闭。最后一台匹配的屏幕断开后，应用会尝试恢复内屏。
- **单独关闭一块屏幕**：使用对应名称旁的开关。手动切换内屏会暂停自动模式。镜像模式和最后一块活动屏幕有切换限制。
- **恢复全部屏幕**：点击「全部开启」，暂停自动模式并尝试恢复本次运行中关闭的显示器。

首次启动默认选择当前扩展屏，建议只勾选实体显示器。选择按显示器 UUID 保存，更换接口或扩展坞后可能需要重新勾选。

## 常见问题

### 开盖息屏和把亮度调到零有什么区别？

LidOpen 让屏幕退出 macOS 桌面。外接显示器失去信号后是否进入待机取决于硬件。工具不会修改系统音频输入或麦克风权限。

### 如果屏幕没有恢复怎么办？

重新连接外接屏，选择「全部开启」。外接屏手动关闭记录仅在本次运行中有效。异常退出后可重新插拔外接屏，必要时重新登录。卸载前请在菜单栏选择「恢复全部并退出」，再移除应用。

### 支持哪些 Mac？

目前仅验证了上述 M1 Pro 环境。LidOpen 使用非公开的 CoreGraphics 接口 `CGSConfigureDisplayEnabled`，其他机型或 macOS 更新可能影响兼容性。反馈问题时请附上机型、macOS 版本、显示器连接方式和复现步骤。
