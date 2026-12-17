# ScreenPilot · Multi-display controls for the Mac menu bar

[简体中文](README.md) · [Download](#install) · [Display controls](#display-controls) · [Changelog](CHANGELOG.md) · [FAQ](#faq)

**Choose which displays to use and adjust the brightness of each one from the macOS menu bar.** On a MacBook, you can also choose which external monitors automatically turn off the built-in screen.

- **Balance a bright monitor and a dim one.** Each display has its own slider. On compatible external monitors, ScreenPilot adjusts the backlight directly over DDC/CI.
- **Focus on one screen.** Choose **Use Only This Display**, then **Restore Previous Displays** to bring the others back.
- **Move between your desk and a meeting room.** Select only your desk monitors for automatic switching. At your desk, keep the lid open and use the MacBook keyboard, camera and microphone with the built-in screen off. Connect just the projector and the laptop screen stays on.

<p align="center">
  <img src="assets/settings-en.png" width="507" alt="ScreenPilot settings with the MacBook display off and separate gamma and DDC brightness sliders for two external displays">
</p>

ScreenPilot was formerly LidOpen. The screenshot and v0.2.0 download still use the old name. Quit LidOpen before running ScreenPilot. Your settings carry over.

## Install

**[Download LidOpen v0.2.0 for Apple Silicon](https://github.com/qfzc/ScreenPilot/releases/tag/v0.2.0)**. Unzip `LidOpen-v0.2.0-macOS-arm64.zip` and move `LidOpen.app` to Applications. This build requires macOS 15.0 or later. It is ad-hoc signed and has not been notarized by Apple. macOS may warn that it cannot verify the developer.

> **Compatibility** · Tested on a MacBook Pro with M1 Pro and macOS 15.7.3. ScreenPilot uses the private CoreGraphics function `CGSConfigureDisplayEnabled`. Other Macs and macOS versions may behave differently.

**Build from source** with Xcode Command Line Tools. Run `xcode-select --install` if needed. Quit any previous version before rebuilding.

```sh
git clone https://github.com/qfzc/ScreenPilot.git
cd ScreenPilot
bash build.sh
open ~/Applications/ScreenPilot.app
```

The build script also updates an existing writable copy of ScreenPilot in /Applications.

## Display controls

Click the laptop or display icon in the menu bar for quick controls. Right-click for settings, recovery and quit. Hover for status. ScreenPilot follows the system language by default. Use **Language** at the bottom of the window to switch between English, Simplified Chinese, Traditional Chinese, Japanese, Korean, French, German, Spanish and Portuguese. Changes apply immediately and are saved.

- **Brightness** sliders in the menu bar panel and Settings adjust each active, non-mirrored display from 1% to 100%. ScreenPilot prefers native brightness or DDC/CI hardware control. External DDC/CI requires Apple Silicon, a compatible connection and DDC/CI enabled on the monitor. If hardware control is unavailable or identical models cannot be distinguished, ScreenPilot tries gamma dimming before using an overlay. Set software dimming to 100% or quit to restore the original image. Hardware settings stay on the monitor.
- **Identify Displays** shows names and matching IDs on active screens for three seconds. Display rows include logical resolution, HiDPI and refresh rate when available.
- Choose **Use Only This Display** from the ellipsis menu, then **Restore Previous Displays** to reconnect the screens that were active. This does not save window positions. Mirrored screens and the last usable display are protected.
- **Auto-disable Built-in Display** starts off for new users. Review the preselected extended displays in Settings before enabling it. A stable match turns off the built-in display. Losing the last match restores it. UUIDs may change when switching docks or ports.
- **Pause for 30 min** attempts to restore the built-in screen until the timer expires. Manually toggling it pauses automation until the external display set changes. **Enable All** and single-display mode pause automation until you click **Resume**. Pauses last at most until quit.

## FAQ

### Why does the mouse still move onto my MacBook screen after I dim it?

A dark panel still occupies desktop space. ScreenPilot disconnects the internal display from the macOS desktop, so the pointer and windows stay on active screens. This setup is sometimes called open-lid clamshell mode.

### Can I use two external monitors with the lid open?

Yes, if your Mac and dock already support that extended desktop configuration. ScreenPilot does not increase the hardware display limit. Select both desk monitors and leave the projector unchecked. Connecting only the projector will then leave the laptop display on.

### Do I need BetterDisplay to turn off the laptop screen?

No. ScreenPilot works independently. It does not provide virtual displays or custom HiDPI resolutions.

### Why is my MacBook screen still on?

Check that automation is enabled and a selected monitor is extending the desktop. Mirroring limits switching. Screen UUIDs can change when you switch docks or ports, so you may need to select the monitor again. The last usable display cannot be switched off manually.

### Can I use the MacBook microphone and webcam on a video call?

Yes. Keep the lid open and select the built-in microphone and camera in your call app. ScreenPilot leaves audio settings and app permissions unchanged.

### How do I restore the built-in display or uninstall ScreenPilot?

Reconnect the external monitor and click **Enable All**. Closing settings leaves ScreenPilot running. Choose **Restore All and Quit** before removing the app. Manual external display state lasts only for the current run. After an unexpected exit, reconnect the display or log out and back in if needed.

[Report a display issue](https://github.com/qfzc/ScreenPilot/issues/new) with your Mac model, macOS version, connection type and steps to reproduce.

## License

ScreenPilot is released under the [MIT License](LICENSE).
