# PawDash

A macOS menu bar cat that runs faster as CPU usage rises. Click the cat to see the last minute of CPU activity, memory and disk usage, and network transfer rates.

<img src="preview.png" width="360" alt="PawDash dashboard with CPU history, memory and storage bars, and network speeds">

## Build and run

Use an Apple silicon Mac running macOS 13 or later with a recent Swift compiler and the Xcode Command Line Tools installed.

```sh
git clone https://github.com/itsjh1242/PawDash.git
cd PawDash
./build.sh
open PawDash.app
```

The script builds and ad hoc signs the app locally. For regular use, quit any running copy, move PawDash.app to your Applications folder, then open it from there.

## Settings

Click the cat and choose **Settings** to show a fixed-width CPU percentage, pause the animation, or launch at login. The app runs in the menu bar without a Dock icon.

## Checks

Run these commands after building. The panel and width checks require a graphical macOS session.

```sh
./PawDash.app/Contents/MacOS/PawDash --test
./PawDash.app/Contents/MacOS/PawDash --check-panel
./PawDash.app/Contents/MacOS/PawDash --check-width
```
