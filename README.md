<p align="center">
  <img src="assets/cover.svg" width="100%" alt="LidOpen for macOS — two external monitors active, MacBook display off">
</p>

<h1 align="center">Turn off your MacBook screen with the lid open</h1>

<p align="center">
  Keep your desk monitors on and your built-in mic, camera and keyboard within reach.<br>
  LidOpen removes the laptop screen from your desktop so windows and the pointer stay where you can see them.
</p>

<p align="center">
  <strong>English</strong> · <a href="README.zh-CN.md">简体中文</a> &nbsp; / &nbsp;
  <a href="#install">Install</a> · <a href="#display-controls">Display controls</a> · <a href="#faq">FAQ</a> · <a href="https://github.com/qfzc/LidOpen/issues">Issues</a>
</p>

## Install

LidOpen is a native macOS menu bar app built with SwiftUI. The interface follows your preferred language, with English and Simplified Chinese available.

**Build from source** with Xcode Command Line Tools. If you need the tools, run `xcode-select --install` first. Quit any previous version before rebuilding.

```sh
git clone https://github.com/qfzc/LidOpen.git
cd LidOpen
bash build.sh
open ~/Applications/LidOpen.app
```

> [!NOTE]
> Tested on a MacBook Pro with M1 Pro and macOS 15.7.3. LidOpen uses the private CoreGraphics function `CGSConfigureDisplayEnabled`. Other Macs and macOS versions may behave differently.

## Display controls

<img align="right" width="44%" src="assets/settings-en.png" alt="LidOpen settings showing two active 4K monitors and the built-in display switched off">

### At your desk

Open **LidOpen → Display Settings…** in the menu bar. Enable **Automatically turn off the built-in display** and select your desk monitors.

Any selected monitor extending the desktop triggers the rule. When the last one disconnects, LidOpen tries to restore the laptop screen.

### On a video call

Leave the lid open to use the built-in camera and microphone. Select the MacBook microphone in your call app if another input is active. LidOpen leaves audio settings unchanged.

### Back to three screens

Click **Enable All** to pause automation and restore displays. You can also toggle one screen at a time. Manually switching the built-in display pauses automation.

<br clear="right">

## FAQ

<details>
<summary><strong>How is this different from setting brightness to zero?</strong></summary>

A dimmed display still occupies desktop space. LidOpen disconnects the display in macOS, so you can’t lose windows on a dark screen. An external monitor’s standby behavior depends on its hardware.

</details>

<details>
<summary><strong>Can I use two external monitors and ignore a projector?</strong></summary>

Yes. On first launch, LidOpen selects the current extended displays. Check only your desk monitors and leave the projector unchecked. Use extended desktop mode. Mirroring limits which displays can be switched. LidOpen remembers display UUIDs, which can change when you switch docks or ports.

</details>

<details>
<summary><strong>How do I restore a screen or uninstall LidOpen?</strong></summary>

Closing the window leaves the menu bar app running. Choose **Restore All and Quit** before removing the app from your Applications folder. Manual external display state lasts only for the current run. After an unexpected exit, reconnect the monitor or log out and back in if needed.

</details>

[Report a display issue](https://github.com/qfzc/LidOpen/issues/new) with your Mac model, macOS version, connection type and steps to reproduce.
