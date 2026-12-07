# Screen designs

The reference designs live on a design canvas: https://claude.ai/artifact/JNiWwHQakuy9CBY1QSMzcS. The canvas is private to its owner until it is shared from its Share menu. Values, file names and sizes on the boards are examples.

The design source is [guidelines.md](guidelines.md), its SwiftUI mapping is [rules.md](rules.md). Where a board and the guidelines disagree, the guidelines win.

| Board | Screen | What it settles |
|---|---|---|
| Main | Design rules | Principles, colour tokens with contrast, type scale, spacing, icons, components |
| Logo | Logo | Mark, dark variant, word mark, small sizes, launch animation |
| Empty | Drop zone | Tilted logo over a fading dot grid, pill button, `⌘O` hint |
| Editor | Editor | Logo in the title bar, play button and playhead, compact Output card, accordion format rows with icons and size tooltip, pill Export button |
| Crop | Cropping | Crop overlay, crop toolbar with aspect presets, expanded AVIF row with quality, chroma and encoder |
| Exported | After export | Export status line, exact sizes, Copy menu (a file per format, `<picture>`), Show in Finder |
| Preview | Format preview | Sheet with the sample on a checkerboard |

Crop, Exported and Preview still show the earlier shapes (square buttons, radius 10, no logo mark). The app uses the newer shapes from Editor and Empty everywhere.

## Deviations in the app

- GIF options show Quality, not Colours and Dither as the guidelines ask: gifski has no setting for either (`Vendor/src/gifski/gifski.h`)
- Preview sits at the end of an open format row instead of an eye icon in the row header, which the Editor board dropped
- The export status sits above the buttons in the export bar, where the progress ran, and the trim bar stays, so trimming stays possible after an export
- Copy File has no `⌘C`, see [rules.md](rules.md)
- The preview sheet shows one format on a checkerboard. The guidelines' AVIF / WebP / Original segment is not built
- The size tooltip opens on hover and on keyboard focus of the format row, see [rules.md](rules.md)
- Bounce sits in the Speed · Loop menu
- Bit depth is not in the UI; the model keeps it at 8 bit
- The word mark "ava" in rounded bold is not used in the app
