# PawDash

`macOS 13+` · `Apple silicon` · `Swift` · `MIT`

A pixel cat lives in your menu bar. The busier your CPU gets, the faster it runs.

Click the cat to open a terminal-style system monitor.

<img src="preview.png" width="360" alt="PawDash showing a CPU graph, memory and disk usage bars, and network speeds">

## Download

**[Download PawDash for Apple silicon (.zip)](https://github.com/itsjh1242/PawDash/releases/latest/download/PawDash-macOS-arm64.zip)** · [Release notes](https://github.com/itsjh1242/PawDash/releases/latest)

Requires macOS 13 or later on an Apple silicon Mac. No build tools needed.

1. Unzip the download and move `PawDash.app` to Applications.
2. Open PawDash and click the cat in the menu bar.

> [!NOTE]
> This build is ad hoc signed and has not been notarized by Apple. If macOS cannot verify the developer, review [Apple’s guidance](https://support.apple.com/en-us/102445). Only proceed if you trust the download.

## What it shows

| Metric | Readout |
| :--- | :--- |
| `CPU` | Current load and the last 60 seconds of activity |
| `MEM` | Memory in use, total memory, and usage percentage |
| `DISK` | Available space and percentage used |
| `NET` | Download and upload speeds |

## Build from source

Install the Xcode Command Line Tools, then run these commands on an Apple silicon Mac.

```sh
git clone https://github.com/itsjh1242/PawDash.git
cd PawDash
./build.sh
open PawDash.app
```

The build script compiles and signs the app locally. For launch at login, quit PawDash, move `PawDash.app` to Applications, and reopen it there.

## Settings

- **Show CPU in menu bar** keeps the percentage at a fixed width so nearby icons stay put.
- **Animate cat** toggles the animation while monitoring continues.
- **Launch at login** starts PawDash when you sign in.

## Development

Run the checks after building. The panel and width checks require a graphical macOS session.

```sh
app=./PawDash.app/Contents/MacOS/PawDash
"$app" --test
"$app" --check-panel
"$app" --check-width
```

## License

[MIT](LICENSE) © 2026 Junhyeon Kim
