<div align="center">
<img src="docs/images/icon.png" width="120" height="120" alt="Ava app icon">

# Ava
</div>

A native macOS app that turns a video into animated AVIF, WebP or GIF. Drop a clip, trim, crop and resize it, and see how large each format will be before you export. A web export writes all formats side by side and copies a ready `<picture>` element.

## 🔥 Installation

### Homebrew

```bash
brew install konradmichalik/tap/ava
```

> Not published yet, see the [roadmap](docs/roadmap.md). Until then, see [CONTRIBUTING.md](CONTRIBUTING.md) to build from source.

### Requirements

- macOS 15 or later on Apple Silicon
- To build: Xcode 16+ and Rust (`rustup`), see [CONTRIBUTING.md](CONTRIBUTING.md)

## 🚀 Quick start

```bash
make setup && make run
```

1. Drop a video on the window or the Dock icon, open it with <kbd>⌘O</kbd>, or right-click it in Finder and choose Open With → Ava, or "Open in Ava" among the services at the bottom of the menu.
2. Trim with the two handles, crop with the crop button, pick width, frame rate, speed and loop.
3. Switch formats on or off. Each row shows the estimated size; open a row to change its options and preview a sample at final quality.
4. Export with <kbd>⌘S</kbd>. Afterwards "Copy" puts the first exported file (AVIF before WebP before GIF) on the pasteboard, and with two or more formats "Copy &lt;picture&gt;" copies the snippet.

| Page | What's inside |
|---|---|
| [Concept](docs/concept.md) | The design document |
| [Roadmap](docs/roadmap.md) | Milestones and decisions |
| [Spike results](docs/spike.md) | Encoder sizes and timings against ffmpeg |
| [Design guidelines](docs/design/guidelines.md) | The binding design source: principles, logo, colour, type, components |
| [Design rules](docs/design/rules.md) | How the guidelines map onto SwiftUI, known gaps |
| [Release process](docs/release.md) | Versioning, tagging, what the workflow automates |

## 💎 Credits

Encoders: [libavif](https://github.com/AOMediaCodec/libavif) with [SVT-AV1](https://gitlab.com/AOMediaCodec/SVT-AV1) and [libaom](https://aomedia.googlesource.com/aom), [libwebp](https://chromium.googlesource.com/webm/libwebp), [gifski](https://github.com/ImageOptim/gifski). The app's shape follows [Gifski](https://github.com/sindresorhus/Gifski). Icons: [Tabler Icons](https://tabler.io/icons) (MIT).

## ⭐ License

The source code in this repository is [MIT](LICENSE). The distributed app bundles the gifski library, which is AGPL-3.0-or-later, so the app binary as a whole is distributed under AGPL-3.0-or-later terms. libavif, SVT-AV1, libaom and libwebp are BSD-style.
