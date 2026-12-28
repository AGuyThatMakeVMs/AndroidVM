# AndroidVM

AndroidVM starts a temporary Android phone emulator in GitHub Actions and lets you view and control it from a browser.

## Current setup

- Android 15 / API 35 emulator with Google Play services and Play Store.
- Portrait phone layout (540 × 960).
- Browser display through scrcpy, Xvfb, VNC and noVNC.
- Touch input from a touchscreen browser, plus keyboard input.
- HTTPS tunnel protected by ngrok Basic Auth.
- KVM hardware acceleration is enabled on supported GitHub-hosted Linux runners.
- No Roblox or other third-party apps are preinstalled.

## One-time setup

The remote browser endpoint must be protected. Do not remove authentication or publish an unauthenticated VNC port.

1. Create an ngrok account and copy its agent authtoken.
2. In this GitHub repository, open **Settings → Secrets and variables → Actions**.
3. Add these repository secrets:
   - `NGROK_AUTHTOKEN`: your ngrok agent authtoken.
   - `ANDROIDVM_AUTH`: a login in the format `username:password`. Use a unique password of at least 8 characters.
4. Never put either value in a commit, issue, screenshot, or workflow log.

## Start AndroidVM

1. Open the **Actions** tab.
2. Select **AndroidVM session**.
3. Press **Run workflow**.
4. Choose 1–5 hours and start it.
5. Open the workflow run, expand **Boot Android and publish secure browser session**, and find the HTTPS address printed under **ANDROIDVM IS READY**.
6. Open the address and enter the username and password configured in `ANDROIDVM_AUTH`.

On a phone, open the page in landscape or portrait as you prefer; noVNC scales the Android display to the browser. Tap and swipe on the Android screen to interact. Keyboard input is also available.

## Important limits

- This is a temporary emulator, not a permanently hosted Android phone.
- The workflow stops after the selected duration, if cancelled, or when GitHub's job limit is reached. It does not auto-restart or bypass GitHub limits.
- The workflow now checks for `/dev/kvm` and fails early with a clear message if the runner does not expose it. Supported GitHub-hosted Linux runners can provide Android hardware acceleration.
- This is an x86_64 Android emulator image. App compatibility varies; this project does not promise that every app or game will run.
- Roblox is not included. Install apps only from their official, trusted distribution sources and follow their age and account requirements.
- The first workflow run can take several minutes while Android components and display packages are installed.

## Troubleshooting

- **KVM unavailable:** the workflow checks `/dev/kvm` before starting Android. Use a GitHub-hosted Linux runner that supports hardware-accelerated Android virtualization.
- **Missing secret:** check both repository Actions secrets and their exact names.
- **ngrok authentication error:** verify the authtoken in your ngrok dashboard.
- **Android does not boot:** inspect the emulator launch output before the ADB `device not found` messages. Those ADB messages are symptoms; the first emulator `ERROR` or `PANIC` line usually identifies the cause.
- **Black screen:** inspect the `scrcpy`, `x11vnc` and `websockify` logs in the workflow output.

## Project structure

- `.github/workflows/androidvm.yml`: manual session workflow.
- `.github/scripts/run-session.sh`: emulator display, secure tunnel and session lifetime.
