# Bandit TV Launcher

A home screen for Android TV with large tiles, made for older 1080p TVs (Android 7 and up). It is a
fork of [FLauncher](https://github.com/osrosal/flauncher), under the same GPL-3.0 license.

What differs from FLauncher:

- Boxes on HDMI that name themselves over CEC get their own tile.
- Rows keep their order and shape after a restart.
- Disabled apps lose their tile, and newly installed ones get one.
- The network icon is right on Android 7.
- Danish translation.

The apps on the first home screen are listed in `lib/default_layout.dart`.

## Build

Needs Flutter 3.24.5, Java 17 and the Android SDK.

```bash
scripts/setup-local.sh   # once: makes the signing key
adb connect <tv address>:5555
scripts/run.sh           # build, install and open it on the TV
scripts/shot.sh          # screenshot
scripts/release.sh       # publish main; TVs download it and offer to install
```
