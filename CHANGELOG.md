# Changelog

All notable changes to AndroidVM are documented here.

## [0.1.1] - 2026-12-28

### Fixed
- Removed the forced `-accel off` setting so the Android emulator can use KVM on supported GitHub-hosted Linux runners.
- Added an explicit KVM availability and permission check before emulator startup.
- Updated troubleshooting guidance to distinguish the initial emulator error from later ADB connection symptoms.

## [0.1.0] - 2026-12-28

### Added
- Initial GitHub Actions workflow to start an Android 15 / API 35 Google Play emulator on demand.
- Portrait phone resolution and browser-based display using scrcpy and noVNC.
- Touchscreen interaction and keyboard input through the browser.
- HTTPS remote access protected by ngrok Basic Auth.
- Configurable 1–5 hour session duration.
- Setup instructions and explicit GitHub Actions runtime/runner limitations.

### Not included
- Roblox is not preinstalled.
- No automatic restart or mechanism to bypass GitHub Actions runtime limits.
