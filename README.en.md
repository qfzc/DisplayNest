<p align="center"><img src="assets/LidOpen.png" width="128" alt="LidOpen macOS display utility"></p>

# LidOpen · Turn off the MacBook screen with the lid open

[简体中文](README.md)

Use your external monitors while keeping the built-in microphone, camera and keyboard accessible. LidOpen is a SwiftUI menu bar app that disconnects the built-in display from the macOS desktop. Windows and the pointer stay on your active screens.

## Build and install

Tested on an M1 Pro MacBook Pro running macOS 15.7.3. Install Xcode Command Line Tools with `xcode-select --install` if needed. Quit any existing instance before upgrading.

```sh
git clone https://github.com/qfzc/LidOpen.git
cd LidOpen
bash build.sh
open ~/Applications/LidOpen.app
```

## Choose your displays

The interface is in Simplified Chinese. Open **内屏 → 显示器设置…** in the menu bar.

- **自动关闭 MacBook 内屏** enables automatic switching. Check the external monitors that should trigger it. Any selected monitor active in extended desktop mode turns off the internal display. LidOpen attempts to restore it when none remain active.
- Use the switch beside a display to toggle it manually. Toggling the internal display pauses automatic switching. Mirroring and the last active screen have restrictions.
- **全部开启** pauses automation and attempts to restore screens disabled in this session.

On first launch, current extended displays are selected. Choose physical displays only. Selections use display UUIDs and may need updating after changing docks or ports. Closing the window keeps the app running.

## Compatibility and recovery

LidOpen uses the private CoreGraphics function `CGSConfigureDisplayEnabled`. Compatibility may vary by Mac and macOS version. The app leaves audio settings unchanged. External monitor standby behavior depends on the hardware.

Choose **恢复全部并退出** to restore displays and quit before uninstalling. Manual external display state only lasts for the current run. After an unexpected exit, reconnect the monitor or log out and back in if necessary.
