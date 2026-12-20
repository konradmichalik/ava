# ava: video to animated image converter for macOS

Concept · 2026-12-04 · Konrad Michalik

## Summary

Build a small native Mac app that does for animated AVIF what [Gifski](https://github.com/sindresorhus/Gifski) does for GIF: drop a video, trim, crop and resize it, export. No polished native tool covers this today. The options are an upload site (ezgif) or ffmpeg/avifenc pipelines on the command line.

Other formats: yes, but only three in v1. AVIF is the primary output. Animated WebP is the safe fallback. GIF stays for places that accept nothing else (Slack, GitHub comments, email). Skip APNG, JPEG XL and HEIC sequences for now.

The differentiator is not one more encoder. It is a side-by-side size comparison across formats before export, plus a "web bundle" export: AVIF + WebP (+ GIF) in one go, with a ready `<picture>` snippet on the clipboard.

## Landscape and the Gifski reference

The tools that exist today are either online, scripted, or GIF-only.

| Tool | What it does | Gap |
| --- | --- | --- |
| [Gifski](https://github.com/sindresorhus/Gifski) | Native SwiftUI app, video to GIF via the Rust gifski encoder | GIF only; WebM not supported; no parallel conversions |
| [ezgif video-to-avif](https://ezgif.com/video-to-avif) | Web tool: trim, resize, fps, quality, animated AVIF | Upload required, 200 MB limit |
| ffmpeg / [avifenc](https://github.com/AOMediaCodec/libavif/wiki/Sequences) | CLI pipelines, full control | No preview, no size comparison, flags to remember |
| [Vifpics Light](https://github.com/drequeary/Vifpics-Light) | PowerShell menu around ffmpeg and gifski, GIF/APNG/WebP/AVIF | Windows-oriented script |
| [Nibbles](https://apps.apple.com/app/id6447463510) | Mac app, video to GIF/APNG/WebP | No AVIF |

### What to take from Gifski

- **Shape of the app:** one window, drop a video, preview with trim and crop, a few sliders (dimensions, speed, fps, quality, loop, bounce), export.
- **Entry points:** Share extension (works on the screen-recording thumbnail), Services menu, Shortcuts action, Finder Quick Action.
- **Keyboard after export:** Cmd+C copies, Cmd+S saves; arrow keys nudge dimensions.
- **Repo layout:** app target, `Share Extension`, `Tests`, and the encoder as a separate library folder (`gifski-api`).
- **Stack:** Swift + SwiftUI, `Defaults` for settings, `DockProgress` for Dock progress.

### Where to deliberately differ

- More than one output format, compared side by side before export.
- Remember the last export settings for the next video (a recurring wish in Gifski reviews).
- A batch queue later (Gifski runs one conversion at a time).
- macOS 15+ on Apple Silicon instead of macOS 26, matching your other Mac apps.

### Fork or build fresh?

The Gifski app is MIT, so a fork is legally easy. Build fresh anyway: Gifski's UI and state are built around one GIF encoder. Its maintainer scopes it tightly as a converter, so upstreaming multi-format export is unlikely to land. Borrow its structure and UX patterns, not its code.

## Formats: which ones go in

Ship AVIF, WebP and GIF in v1, add a silent MP4 loop in v1.1, and leave the rest out. Each format must answer "where will this file be used". A format nobody can embed where they need it is dead weight.

| Format | Use case | Support caveats | Encoder | Verdict |
| --- | --- | --- | --- | --- |
| AVIF (animated) | Smallest files for the web, alpha, 10-bit | Safari has supported animated AVIF since 16.1 on macOS Ventura ([release notes](https://developer.apple.com/documentation/safari-release-notes/safari-16_1-release-notes)). Some Safari versions decode slowly or show black instead of transparency ([forum](https://developer.apple.com/forums/thread/794196)) | libavif + SVT-AV1 (libaom optional) | v1, primary |
| WebP (animated) | Fallback inside `<picture>`, CMS uploads, chat apps | Broad support, 8-bit only | libwebp (`WebPAnimEncoder`) | v1 |
| GIF | Slack, GitHub comments, email, anything legacy | Universal, but large | [gifski](https://github.com/ImageOptim/gifski) library | v1 |
| MP4 / HEVC loop | `<video autoplay muted loop playsinline>`, often the best web answer | Not an `<img>`; no alpha with H.264 | AVAssetWriter (native, free) | v1.1 |
| APNG | Lossless animation with alpha | Files are very large; niche | — | Out |
| JPEG XL (animated) | Future-proof stills and animation | Not supported in every major browser | — | Out, revisit |
| HEIC sequence | Apple-only contexts | Barely usable outside Apple apps | — | Out |

GIF looks redundant next to Gifski, but leaving it out breaks the "one tool for every place I paste a clip" promise. It costs little because the gifski library does the hard part.

## Scope v1 and non-goals

v1 converts one video at a time into up to three formats, with a live size comparison.

**In v1**

- Input: whatever AVFoundation decodes (MP4/MOV with H.264, HEVC, ProRes; screen recordings). ProRes 4444 alpha carries through to AVIF and WebP.
- Edit: trim, crop (free and aspect presets), width/height, fps, speed, loop count, bounce.
- Quality: one slider per format, mapped to sane encoder settings. An "Advanced" disclosure exposes AVIF speed preset, chroma (4:2:0 / 4:4:4) and bit depth.
- Output: AVIF, WebP, GIF, any combination. Web bundle writes all selected files next to each other and copies a `<picture>` snippet.
- Settings persist per format between videos.

**Later (v1.1+)**

- Batch queue with one preset applied to many files.
- CLI on the same core (`ava in.mov --avif --webp --width 800`).
- MP4/HEVC loop output.
- WebM input (needs an ffmpeg-based decoder).

**Non-goals**

- Editing: no text, stickers, filters. It stays a converter.
- Animated image to video or format-to-format conversion of existing animations.
- App Store, signing and notarization; distribution via a Homebrew cask.
- Windows/Linux.

## UX

The main window answers one question before export: "which format gives me the smallest file that still looks right here?"

**Flow**

1. Drop a video on the window or Dock icon, or send it via Share, Services or Finder "Open With".
2. Preview loops in the left pane, with a trim bar underneath and a crop overlay on demand.
3. The right pane holds the shared settings: width, fps, speed, loop, bounce.
4. Below them sits one row per format: toggle, quality slider, estimated size, a small preview button.
5. Export writes the selected files. Cmd+S saves, the Copy menu copies a file per format or the `<picture>` snippet.

**Live size estimate**

- Encode a 1–2 second sample from the middle of the trimmed range with a fast preset, then extrapolate by duration.
- Re-run debounced (about 300 ms) after any setting change, cancelling the previous run.
- Show sizes as a compact bar per format, so the AVIF vs WebP vs GIF gap is visible at a glance.
- Sizes carry no "≈"; the size tooltip says when a size is an estimate, until the export replaces it with the exact size. The final encode uses a slower preset and usually lands a bit smaller.

**Format preview**

A "Preview" button per format encodes the sample at final settings and shows it in a sheet at 100 % zoom. That is where blocky AVIF at low quality, WebP banding or GIF dithering become visible.

**Defaults that fit screen recordings**

UI captures contain sharp colored text. 4:2:0 chroma smears it, so offer a "Screen recording" preset: AVIF 4:4:4, lower fps (10–15), width capped at 1200 px.

## Architecture and encoders

No new encoder library is needed. The app is a thin Swift core over existing C libraries.

### Why Gifski needs its own library and this app does not

GIF allows only 256 colors per frame. Making video look good under that limit is the hard problem, and [gifski](https://github.com/ImageOptim/gifski) solves it with pngquant's cross-frame palettes and temporal dithering. That is why the Gifski app is mostly UI on top of it.

AVIF and WebP have no palette limit. Animated AVIF is AV1 video in an image container, and the encoders already exist in mature form:

- **AVIF:** [libavif](https://github.com/AOMediaCodec/libavif) for the container and sequence API, with SVT-AV1 as the fast encoder and libaom as the optional high-quality one.
- **WebP:** libwebp's `WebPAnimEncoder`.
- **GIF:** the gifski library itself, via its C API (`gifski.h`, built as a static lib with Cargo).
- **MP4 (v1.1):** AVAssetWriter, no dependency.

The only "library" worth writing is your own core package: frame pipeline, encoder adapters behind one protocol, quality mapping and size estimation. The app and the later CLI both use it.

### Pipeline

1. **Decode:** AVAssetReader yields BGRA or 4:2:0 frames (hardware-accelerated, incl. HEVC/ProRes).
2. **Transform:** trim, crop, scale, fps resample, speed, bounce. Core Image or vImage, run per format.
3. **Encode:** one `AnimatedEncoder` protocol (`add(frame:pts:)`, `finish() -> Data`). Formats run in parallel, each streaming its own decode, so memory barely depends on clip length.
4. **Write:** files plus the optional `<picture>` snippet.

```mermaid
flowchart LR
    D["Decode<br/>AVAssetReader"] --> T
    subgraph Core["Core package, shared by app and CLI"]
        T["Transform<br/>trim, crop, scale, fps"] --> A["AVIF<br/>libavif + SVT-AV1"]
        T --> W["WebP<br/>libwebp"]
        T --> G["GIF<br/>gifski (Rust, C API)"]
    end
    A --> F["Files<br/>+ picture snippet"]
    W --> F
    G --> F
```

Decoding and transforming run per format and share no buffer; only the encoders differ, which keeps adding MP4 later a one-adapter change.

Apple Silicon has no AV1 hardware encoder, so AVIF encoding is CPU-bound. SVT-AV1 presets around 8–10 suit previews and estimates; the final export can use a slower preset.

### Stack and packaging

- Swift + SwiftUI, macOS 15+, Apple Silicon only.
- Native libs built by one script into an XCFramework and wrapped as SwiftPM binary targets. Pinned versions, rebuilt in CI.
- Repo layout after Gifski: `App/`, `ShareExtension/`, `Core/` (Swift package), `Vendor/` (build scripts, no checked-in binaries), `Tests/`.
- Distribution: Homebrew cask, no notarization.

### Licensing

libavif, libaom, SVT-AV1 and libwebp use BSD-style licenses. The gifski library is AGPL-3.0-or-later, with commercial licenses on request. Bundling it fits a GPL-3.0-or-later app (GPLv3 allows combining with AGPLv3 code), but the distributed app then carries AGPL terms for that part. Gifski's route also works: MIT for your own source, while the shipped binary falls under AGPL because it bundles gifski.

## Risks and open questions

- **Viewer support for animated AVIF:** Safari users report [slow decoding](https://developer.apple.com/forums/thread/772356) and black instead of transparent backgrounds in some versions ([slow decoding](https://developer.apple.com/forums/thread/772356), [transparency](https://developer.apple.com/forums/thread/794196)). Mitigation: always offer WebP alongside. Firefox's current animated AVIF state needs a fresh check.
- **Encode time:** CPU-only AV1 on long or high-res clips can take minutes. Cap preview work and show honest progress (Dock progress, as in Gifski).
- **Native build chain:** SVT-AV1, libaom, libwebp and Rust-built gifski in one XCFramework is the riskiest engineering task. Spike it first.
- **Estimate accuracy:** extrapolating from a middle sample misjudges clips with static and busy parts. Measure the error during the spike.
- **Open:** app license (GPL-3.0-or-later vs MIT + AGPL binary), CLI in v1 or v1.1, and whether to include libaom at all or ship SVT-AV1 only.

## Name and milestones

**Name:** ava. Known overlap: the JavaScript test runner AVA (`avajs/ava`), also on npm. Repo, cask and bundle ID still to check.

**Milestones**

1. **Spike:** build libavif + SVT-AV1, libwebp and gifski into one XCFramework. A CLI encodes one MP4 to all three formats. Compare size and time against the ffmpeg command.
2. **App shell:** drop, preview, trim, crop, AVIF export, settings persistence.
3. **Multi-format:** WebP and GIF, size estimates, format preview, web bundle with `<picture>` snippet.
4. **Integration and release:** Share extension, Services, Finder, Dock progress, Homebrew cask.
5. **v1.1:** batch queue, public CLI, MP4 loop output, WebM input.

## Sources

- [Gifski app repo](https://github.com/sindresorhus/Gifski)
- [gifski library](https://github.com/ImageOptim/gifski)
- [libavif: encoding sequences](https://github.com/AOMediaCodec/libavif/wiki/Sequences)
- [Safari 16.1 release notes](https://developer.apple.com/documentation/safari-release-notes/safari-16_1-release-notes)
- [ezgif video to AVIF](https://ezgif.com/video-to-avif)
