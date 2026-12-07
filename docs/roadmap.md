# Roadmap

## Milestones

| # | Deliverable | State |
|---|---|---|
| M1 | Spike: one XCFramework with libavif, SVT-AV1, libaom, libwebp, gifski; CLI; comparison with ffmpeg | done, see [spike.md](spike.md) |
| M2 | App shell: drop, preview, trim, crop, AVIF export, settings persistence | builds |
| M3 | WebP and GIF, size estimates, format preview, web bundle with `<picture>` snippet | builds |
| M4 | Share extension, Services, app icon, Homebrew cask | Finder Open With, the "Open in Ava" service, Dock progress, app icon (Icon Composer bundle for macOS 26, PNG set before), release workflow and the tap's cask template done; share extension open |
| v1.1 | Batch queue, public CLI, MP4 loop output, WebM input | open |

`concept.md` holds the design.

## Verified so far

- Core: 44 unit tests, including real encodes per format and frame extraction from a synthetic H.264 file
- App: 29 unit tests for crop geometry, export file naming, preference persistence, presets, size comparisons and icons
- Launch, drop zone, the editor with the Input card, presets and export result checked with screenshots. Clicks and drags (crop, trim, export panel, preview sheet) are only covered by the logic tests, not by UI automation

## Decisions

- **WebM is out** (2026-12-04). It adds a fourth encoder and a video container for little gain over AVIF and WebP
- **libaom is in.** SVT-AV1 only does 4:2:0, so 4:4:4 AVIF for screen recordings with coloured text needs libaom
- **License:** MIT for the source, the distributed app under AGPL-3.0-or-later because it bundles gifski
- **CLI** stays a spike tool in v1; a public CLI is v1.1
- **Bit depth** stays in the model at 8 bit, not in the UI, to keep the AVIF options to quality, chroma and encoder
- **Apple Silicon only**, so the release builds one architecture

## Open

- Estimate calibration: the draft-speed sample overshoots by up to 35 % for AVIF ([spike.md](spike.md)). A per-format correction factor would close most of it
- Preview sheet with a switch between formats and the original, as on the Preview board
- Accessibility: move and resize the crop rect by keyboard
- GIF Colours and Dither from the Editor board: gifski has no such settings; a palette size would need another quantizer
- Share extension and Services
- Homebrew: the tap needs an `ava` branch, see [release.md](release.md)
- Name: overlap with the JavaScript test runner AVA; the cask name `ava` is still to check in the tap
