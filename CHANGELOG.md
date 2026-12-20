# Changelog

## v0.2.2 — 2026-12-20

- Ignore the virtual desktop macOS can leave behind after the last external monitor disconnects, so the built-in display can turn back on.
- Retry recovery with the lid open when no physical display is online and the screen wake notification is missing. Pause recovery during system sleep.

## v0.2.1 — 2026-12-17

- Use DisplayNest throughout the app, installer archive and documentation.
- Keep existing display rules and language preferences.
- Add English and Simplified Chinese screenshots of the display settings.

## v0.2.0 — 2026-12-15

- Add per-display brightness controls with native, DDC/CI, gamma and overlay support.
- Add display identification, individual display switching and single-display mode.
- Improve automatic display switching, recovery and settings controls.
- Add display policy and DDC response tests.
