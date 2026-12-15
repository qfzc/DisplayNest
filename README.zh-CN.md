# LidOpen · MacBook 不合盖关闭内屏，只用外接显示器

[English](README.md) · [下载与安装](#安装) · [显示器设置](#显示器设置) · [常见问题](#常见问题)

**MacBook 外接显示器时，怎么开盖息屏，还能用自带键盘和摄像头？** 在 macOS 中把外接屏设为扩展显示器，再用 LidOpen 关闭 MacBook 内置显示屏。内屏会退出桌面，鼠标和窗口留在外接屏上，内置键盘、摄像头和麦克风仍可用。

LidOpen 是一款 macOS 菜单栏工具。你可以指定哪些外接显示器触发自动关屏，例如在办公桌前只用两台显示器，去会议室接投影仪时保留内屏。

<p align="center">
  <img src="assets/cover.svg" width="100%" alt="LidOpen 开盖息屏，两台外接显示器工作，MacBook 内屏关闭">
</p>

## 安装

**[下载 LidOpen v0.1.0（Apple Silicon）](https://github.com/qfzc/LidOpen/releases/tag/v0.1.0)**。选择 `LidOpen-v0.1.0-macOS-arm64.zip`，解压后把 `LidOpen.app` 拖入「应用程序」。此版本需要 macOS 15.0 或更高版本，采用临时签名，未经 Apple 公证。macOS 可能提示无法验证开发者。

> **兼容性**　已验证的环境为 M1 Pro MacBook Pro、macOS 15.7.3。LidOpen 使用非公开的 CoreGraphics 接口 `CGSConfigureDisplayEnabled`，其他机型或系统版本可能表现不同。

**从源码构建**需要 Xcode Command Line Tools。若尚未安装，请先运行 `xcode-select --install`。升级前请退出旧版。

```sh
git clone https://github.com/qfzc/LidOpen.git
cd LidOpen
bash build.sh
open ~/Applications/LidOpen.app
```

## 显示器设置

<img align="right" width="44%" src="assets/settings-zh-Hans.png" alt="LidOpen 设置中 MacBook 内屏关闭，两台外接显示器保持开启">

### 怎样在接上外接显示器时自动关闭 MacBook 内屏？

1. 保持开盖，连接外接显示器，在 macOS「系统设置」的「显示器」中使用扩展桌面模式。
2. 打开 LidOpen。首次启动会默认启用自动模式，当前扩展屏会被选中，内屏可能随即关闭。
3. 点击菜单栏「内屏」→「显示器设置…」，在「自动关闭 MacBook 内屏」下只勾选需要触发规则的显示器。

任一勾选的外接屏处于扩展模式时，内屏就会关闭。最后一台匹配的显示器断开后，LidOpen 会尝试重新开启内屏。

### 只想临时关掉内屏怎么办？

关闭自动模式，再关掉「MacBook 内置显示屏」旁的开关。「全部开启」会恢复屏幕并关闭自动模式。手动切换内屏也会关闭自动模式，需要时请重新开启。

<br clear="right">

## 常见问题

### 亮度调到零后，鼠标为什么还会跑到黑屏上？

亮度只影响显示效果，macOS 仍把内屏当作桌面的一部分。LidOpen 会在系统中断开内屏，让指针和窗口只能移动到仍然活动的屏幕上。

### 可以同时使用两台外接显示器吗？

可以，前提是 Mac 和扩展坞本身支持这套扩展桌面配置。LidOpen 不增加硬件支持的显示器数量。只勾选办公桌上的两台屏幕，保留投影仪未勾选；当只有投影仪连接时，自动规则不会关闭内屏。

### 不装 BetterDisplay 能实现开盖息屏吗？

可以。LidOpen 独立运行，适合按外接屏自动开关内屏。它不提供 DDC 亮度调节、虚拟显示器或自定义 HiDPI 分辨率。

### 为什么接上显示器后内屏没有关闭？

确认已启用自动模式，外接屏处于扩展而非镜像模式，并已勾选正确的屏幕。更换扩展坞或接口后，显示器 UUID 可能变化，请重新勾选。最后一块可用屏幕不能手动关闭。

### 视频会议能继续用 MacBook 的麦克风吗？

可以。保持开盖，在会议软件中选择 MacBook 麦克风或内置摄像头。LidOpen 不会更改音频输入或授予应用权限。

### 怎么恢复内屏或卸载 LidOpen？

重新接上外接屏，点击「全部开启」。关闭设置窗口后应用仍在菜单栏运行，卸载前请选择「恢复全部并退出」，再删除应用。手动关闭外接屏的记录仅在本次运行中有效。异常退出后可尝试重新插拔显示器，必要时重新登录。

[反馈显示器问题](https://github.com/qfzc/LidOpen/issues/new)时，请附上机型、macOS 版本、连接方式和复现步骤。
