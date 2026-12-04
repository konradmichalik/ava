# Screen designs

The reference designs live on a design canvas: https://claude.ai/artifact/JNiWwHQakuy9CBY1QSMzcS. The canvas is private to its owner until it is shared from its Share menu. Values, file names and sizes on the boards are examples.

The rules behind these screens are in [rules.md](rules.md). Where a board and the rules disagree, the rules win.

| Board | Screen | What it settles |
|---|---|---|
| Main | Design rules | Principles, colour tokens with contrast, type scale, spacing, icons, components |
| Empty | Drop zone | Dashed stage, upload tile, Open Video button, hint for `⌘O` and Open With |
| Editor | Editor | Stage with trim bar, Output card, Formats card with sizes and bars, Export button |
| Crop | Cropping | Crop overlay, crop toolbar with aspect presets, expanded AVIF row with quality, chroma and encoder |
| Exported | After export | Exact sizes, result with Copy File, Copy `<picture>` (two or more formats), Show in Finder |
| Preview | Format preview | Sheet with the sample on a checkerboard |

## Deviations in the app

- The preview sheet shows one format. The board's AVIF / WebP / Original switch is not built
- Bounce is its own switch row in Output instead of part of the Loop control
- Bit depth is not in the UI; the model keeps it at 8 bit
