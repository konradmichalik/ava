# Spike results

Milestone 1 asked for one XCFramework with libavif, SVT-AV1, libwebp and gifski, a CLI that encodes one video to all three formats, and a comparison against ffmpeg. Measured on 2026-12-04 on an Apple Silicon Mac with the release build of the spike CLI (`make cli`) and ffmpeg 9.0.2.

## Input

A synthetic 10 s clip, 1280 × 720, 30 fps, H.264 (ffmpeg `testsrc2`). Every run scales to 800 px wide at 15 fps, which gives 150 frames. Synthetic content is busier than a screen recording, so absolute sizes are pessimistic; the comparisons hold.

## All three formats, default settings

```bash
ava in.mp4 --avif --webp --gif --width 800 --estimate
```

| Format | Encoder | Size | Estimate | Estimate error |
|---|---|---|---|---|
| AVIF (quality 60, 4:2:0) | libavif + SVT-AV1 | 1,160,229 B | 1.6 MB | +35 % |
| WebP (quality 75) | libwebp | 2,112,150 B | 2.5 MB | +20 % |
| GIF (quality 90) | gifski | 4,340,764 B | 4.4 MB | +2 % |

The export (measured before the streaming change, when it decoded once) encodes the three formats in parallel: 3.35 s in total. The estimate (1.5 s sample from the middle of the range, draft speed) took 0.39 s.

The estimate overshoots because draft speed compresses worse than the final encode. The UI titles the section "Formats · Estimated" and replaces the estimate with the exact size after export. Calibrating it per format is open in the [roadmap](roadmap.md).

## AVIF against ffmpeg

At about the same quantizer: libavif quality 49 maps to quantizer 32, compared with SVT-AV1 CRF 32 in ffmpeg.

```bash
ava in.mp4 --avif --width 800 --quality 49
ffmpeg -i in.mp4 -vf "fps=15,scale=800:-2" -c:v libsvtav1 -crf 32 -pix_fmt yuv420p out.avif
```

| Tool | Size | Wall time |
|---|---|---|
| ava | 572 KB | 0.72 s |
| ffmpeg | 565,890 B | 0.36 s |

Same size within about 1 %. ava's time includes the Core Image render of every frame (crop, Lanczos scale) and the AVIF container with one timescale of 1000; ffmpeg uses its own scaler. Fast enough for clips of a few seconds; long clips are where it would matter.

## GIF against ffmpeg

```bash
ava in.mp4 --gif --width 800
ffmpeg -i in.mp4 -vf "fps=15,scale=800:-1:flags=lanczos,split[a][b];[a]palettegen[p];[b][p]paletteuse" out.gif
```

gifski at quality 90: 4,340,764 B. ffmpeg palettegen: 5,450,614 B in 1.96 s. gifski is 20 % smaller.

## 4:4:4 AVIF

SVT-AV1 refuses 4:4:4 (`Svt[error]: Only support 420 now`), so `--444` encodes with libaom. Same clip, quality 60: 1.2 MB in 3.46 s, about four to five times slower than SVT-AV1 at 4:2:0. That is why libaom is in the build and why 4:4:4 is an option, not the default.

## Loop and bounce

A `--bounce --loop 2` export wrote 38 frames: 20 forward, then 18 backward without repeating the end frames. The GIF's NETSCAPE extension had a loop count of 1, which means two plays.

## Result

The build chain works: `Vendor/build.sh` produces one static arm64 XCFramework from pinned tags in about three minutes. No Homebrew library is linked. AVIF from ava matches ffmpeg in size; GIF from gifski beats ffmpeg. The estimate is fast enough for live updates but systematically high.
