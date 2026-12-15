# LidOpen — Turn off the MacBook screen with the lid open

[简体中文 · MacBook 不合盖关闭内屏，只用外接显示器](README.md) · [Download](#install) · [Display controls](#display-controls) · [FAQ](#faq)

**How do I use only an external monitor without closing my MacBook?** Set the external monitor to extend your desktop, then use LidOpen to disable the built-in display. Your pointer and windows stay on the external monitor while the built-in keyboard, camera and microphone remain available.

LidOpen is a macOS menu bar app that lets you choose **which monitors trigger automatic switching**. Use two external displays at your desk and keep the laptop screen on when you connect a meeting-room projector.

<p align="center"><img src="assets/LidOpen.svg" width="128" alt="LidOpen macOS display utility"></p>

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

The build script also updates an existing writable copy of LidOpen in /Applications.

The v0.1.0 download supports English and Simplified Chinese and starts with automation enabled. The controls below describe the newer local source build.

## Display controls

Click the laptop or display icon in the menu bar for quick controls. Right-click for settings, recovery and quit. Hover for status. LidOpen follows the system language by default. Use **Language** at the bottom of the window to switch between English, Simplified Chinese, Traditional Chinese, Japanese, Korean, French, German, Spanish and Portuguese. Changes apply immediately and are saved.

- **Brightness** sliders in the menu bar panel and Settings adjust each active, non-mirrored display from 1% to 100%. LidOpen prefers native brightness or DDC/CI hardware control. External DDC/CI requires Apple Silicon, a compatible connection and DDC/CI enabled on the monitor. If hardware control is unavailable or identical models cannot be distinguished, LidOpen tries gamma dimming before using an overlay. Set software dimming to 100% or quit to restore the original image. Hardware settings stay on the monitor.
- **Identify Displays** shows names and matching IDs on active screens for three seconds. Display rows include logical resolution, HiDPI and refresh rate when available.
- Choose **Use Only This Display** from the ellipsis menu, then **Restore Previous Displays** to reconnect the screens that were active. This does not save window positions. Mirrored screens and the last usable display are protected.
- **Auto-disable Built-in Display** starts off for new users. Review the preselected extended displays in Settings before enabling it. A stable match turns off the built-in display. Losing the last match restores it. UUIDs may change when switching docks or ports.
- **Pause for 30 min** attempts to restore the built-in screen until the timer expires. Manually toggling it pauses automation until the external display set changes. **Enable All** and single-display mode pause automation until you click **Resume**. Pauses last at most until quit.

## FAQ

### Why does the mouse still move onto my MacBook screen at zero brightness?

A dark panel still occupies desktop space. LidOpen disconnects the internal display from the macOS desktop, so the pointer and windows stay on active screens. This setup is sometimes called open-lid clamshell mode.

### Can I use two external monitors with the lid open?

Yes, if your Mac and dock already support that extended desktop configuration. LidOpen does not increase the hardware display limit. Select both desk monitors and leave the projector unchecked. Connecting only the projector will then leave the laptop display on.

### Do I need BetterDisplay to turn off the laptop screen?

No. LidOpen runs independently and focuses on connecting and disconnecting displays. It does not provide virtual displays or custom HiDPI resolutions.

### Why is my MacBook screen still on?

Check that automation is enabled and a selected monitor is extending the desktop. Mirroring limits switching. Screen UUIDs can change when you switch docks or ports, so you may need to select the monitor again. The last usable display cannot be switched off manually.

### Can I use the MacBook microphone and webcam on a video call?

Yes. Keep the lid open and select the built-in microphone and camera in your call app. LidOpen leaves audio settings and app permissions unchanged.

### How do I restore the built-in display or uninstall LidOpen?

Reconnect the external monitor and click **Enable All**. Closing settings leaves LidOpen running. Choose **Restore All and Quit** before removing the app. Manual external display state lasts only for the current run. After an unexpected exit, reconnect the display or log out and back in if needed.

[Report a display issue](https://github.com/qfzc/LidOpen/issues/new) with your Mac model, macOS version, connection type and steps to reproduce.
