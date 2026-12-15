# LidOpen — Turn off the MacBook screen with the lid open

[简体中文 · MacBook 不合盖关闭内屏，只用外接显示器](README.zh-CN.md) · [Download](#install) · [Display controls](#display-controls) · [FAQ](#faq)

**How do I use only an external monitor without closing my MacBook?** Set the external monitor to extend your desktop, then use LidOpen to disable the built-in display. Your pointer and windows stay on the external monitor while the built-in keyboard, camera and microphone remain available.

LidOpen is a macOS menu bar app that lets you choose **which monitors trigger automatic switching**. Use two external displays at your desk and keep the laptop screen on when you connect a meeting-room projector.

<p align="center">
  <img src="assets/cover.svg" width="100%" alt="LidOpen for macOS — two external monitors active, MacBook display off">
</p>

## Install

**[Download LidOpen v0.1.0 for Apple Silicon](https://github.com/qfzc/LidOpen/releases/tag/v0.1.0)**. Unzip `LidOpen-v0.1.0-macOS-arm64.zip` and move `LidOpen.app` to Applications. This build requires macOS 15.0 or later. It is ad-hoc signed and has not been notarized by Apple. macOS may warn that it cannot verify the developer.

> **Compatibility** · Tested on a MacBook Pro with M1 Pro and macOS 15.7.3. LidOpen uses the private CoreGraphics function `CGSConfigureDisplayEnabled`. Other Macs and macOS versions may behave differently.

**Build from source** with Xcode Command Line Tools. Run `xcode-select --install` if needed. Quit any previous version before rebuilding.

```sh
git clone https://github.com/qfzc/LidOpen.git
cd LidOpen
bash build.sh
open ~/Applications/LidOpen.app
```

## Display controls

<img align="right" width="44%" src="assets/settings-en.png" alt="LidOpen settings with the MacBook display off and two external monitors active">

### How do I automatically disable the built-in display when an external monitor connects?

1. Leave the lid open. In macOS **System Settings → Displays**, use an extended desktop.
2. Launch LidOpen. On first launch, automation is on and current extended displays are selected, so the MacBook screen may turn off immediately.
3. Open **LidOpen → Display Settings…** in the menu bar. Under **Automatically turn off the built-in display**, select only the monitors that should trigger the rule.

Any selected monitor extending the desktop triggers the rule. When the last matching display disconnects, LidOpen tries to turn the built-in screen back on.

### Can I turn off the internal screen just once?

Disable automation, then switch off **Built-in Display**. **Enable All** restores displays and turns automation off. Manually toggling the built-in display also turns automation off. Re-enable it when you want the rule to run again.

<br clear="right">

## FAQ

### Why does the mouse still move onto my MacBook screen at zero brightness?

A dark panel still occupies desktop space. LidOpen disconnects the internal display from the macOS desktop, so the pointer and windows stay on active screens. This setup is sometimes called open-lid clamshell mode.

### Can I use two external monitors with the lid open?

Yes, if your Mac and dock already support that extended desktop configuration. LidOpen does not increase the hardware display limit. Select both desk monitors and leave the projector unchecked. Connecting only the projector will then leave the laptop display on.

### Do I need BetterDisplay to turn off the laptop screen?

No. LidOpen runs independently and focuses on connecting and disconnecting displays. It does not provide DDC brightness controls, virtual displays or custom HiDPI resolutions.

### Why is my MacBook screen still on?

Check that automation is enabled and a selected monitor is extending the desktop. Mirroring limits switching. Screen UUIDs can change when you switch docks or ports, so you may need to select the monitor again. The last usable display cannot be switched off manually.

### Can I use the MacBook microphone and webcam on a video call?

Yes. Keep the lid open and select the built-in microphone and camera in your call app. LidOpen leaves audio settings and app permissions unchanged.

### How do I restore the built-in display or uninstall LidOpen?

Reconnect the external monitor and click **Enable All**. Closing settings leaves LidOpen running. Choose **Restore All and Quit** before removing the app. Manual external display state lasts only for the current run. After an unexpected exit, reconnect the display or log out and back in if needed.

[Report a display issue](https://github.com/qfzc/LidOpen/issues/new) with your Mac model, macOS version, connection type and steps to reproduce.
