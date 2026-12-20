# Design rules

[guidelines.md](guidelines.md) is the design source and wins on every conflict. This page says how the app implements it in SwiftUI and lists what it cannot follow yet. When a change needs to break a rule, change it here first, in the same commit, and say why.

The screens these rules produce are listed in [screens.md](screens.md). The colour tokens live in `Ava/Sources/Views/Components/Color+Ava.swift`.

## Principles

1. **Two panes, nothing floats.** Stage left (video, playback, trim, crop), inspector right (output, formats, export). No tabs, no extra windows except the preview sheet and the system panels. The title bar carries only the logo mark and the file name.
2. **One accent.** Ava Violet marks selection, trim handles, size bars, format icons and the primary button. Everything else is a system colour.
3. **The answer before export.** Every enabled format row shows its size, without an approximation sign, and a bar against the original file (a full bar is as large as the original), so the smallest file is obvious at a glance. Each row leads with the share saved against the original ("−96 %"), the size follows smaller. Hover compares it with the original and says when the size is an estimate. After an export the exact size replaces the estimate.
4. **One primary action.** One filled button per window or sheet: Open Video in the empty window, Export in the editor, Done in the preview sheet (`avaPrimaryButton()`). After an export a status line in the export bar confirms it, and the inspector offers a Copy menu (a file per format, the `<picture>` element with two or more formats) and Show in Finder.

## Logo

A violet squircle with two white dots (first and last frame) and a downward Play triangle as a smile. Only Ava Violet and white, so it reads at 16 px. Dark mode swaps to `#A897FF` with `#17141F` ink. The mark is `AvaLogo`, drawn on the 128-unit grid of the design board; `scripts/make-app-icon.swift` renders the app icon from the same geometry: the PNG set, and the Icon Composer bundle `Ava/AppIcon.icon` (violet fill, the dots and the smile as two white layers) that macOS 26 and later mask and light themselves.

Launch animation, once in the empty window, about 0.9 s: the tile pops in, the dots follow, the smile drops in, both dots blink once. Under Reduce Motion the logo appears without it.

## Colour

| Token | Light | Dark | Use | Contrast |
|---|---|---|---|---|
| `avaAccent` | `#5B3FD9` | `#A897FF` | Handles, size bars, format icons, logo tile | 6.65:1 on white |
| `avaAccentStrong` | `#4B32B8` | `#5B3FD9` | Fill of the primary button under white text | 8.58:1 with white |
| `avaTint` | `#ECE7FF` | `#2E2650` | Selected segment, play button, drop highlight | |
| `avaAccentText` | `#4B32B8` | `#C3B8FF` | Text links and accent text on tint | 7.13:1 on tint |
| `avaLogoInk` | `#FFFFFF` | `#17141F` | Dots and smile of the logo | |
| `avaGridDot`, `avaDropBorder` | `#DCD4F8`, `#E2DCFA` | `#3A3166` | Empty-window dot grid and dashed border, decorative | |

Text, cards and separators use system semantic colours (`.primary`, `.secondary`, `.quaternary`, `controlBackgroundColor`). Never a literal colour in a view, with two exceptions: black behind the video, white for the crop frame, grid and handles over the video. No second hue, not even for success: the export checkmark uses `avaAccentText`, which keeps 3:1 in dark mode where `avaAccentStrong` does not. The preview checkerboard (`#ccc` / `#fff`) is a transparency convention and stays the same in dark mode. A disabled control drops the accent and uses `.secondary`.

## Type

SF Pro through `.system(size:)`, no custom fonts.

| Size and weight | Use |
|---|---|
| 20 semibold | Empty-state title |
| 13 semibold | Window title |
| 13 medium, semibold when expanded | Format name |
| 13 regular | Rows, buttons |
| 13 monospaced digits | Sizes |
| 11 semibold, uppercase, tracking 0.66 | Section labels (`SectionCard`) |
| 11 regular, monospaced digits for numbers | Captions, option labels, segments (the selected one bold) |

## Spacing and shape

- Layout spacing steps 4, 8, 12, 16, 24. Inside a single control (icon to word, a row to its caption, segment padding 3 × 10) tighter values are fine; between controls and sections only the steps
- Radius 24 for the drop zone, 16 for the stage, 14 for cards, 3 for the trim handles. Capsule for every button, segmented controls and bars. Text fields, steppers, menus and switches keep their system shape
- Setting rows are 32 pt high with a divider between them
- The inspector is 340 pt wide. Every control in it has a width that fits; never a native control with `.fixedSize()` that can grow past it, because one wide row widens and clips the whole column. Format rows open like an accordion, one at a time, so the inspector is designed not to scroll. A `ScrollView` stays as a fallback for small windows

## Icons

[Tabler](https://tabler.io/icons) at 16 pt (14 for the row chevron, 20 for the logo in the export status), stroke 1.75, outline unless the asset is named `-filled` (play and pause), as template images tinted by the surrounding style. Add an icon by putting its name in `scripts/fetch-tabler-icons.sh` (prefix `filled:` for the filled set), running the script and adding a case to `TablerIcon`. `TablerIconTests` checks that every case resolves and that no image set is orphaned.

An icon sits next to a word (`TablerLabel`), or next to the format name in a format row. An icon-only button carries a tooltip (`avaTooltip`) and an `accessibilityLabel`.

## Components

- **Section card** (`SectionCard`): uppercase label over a grouped card. One per inspector section: Input, Output, Formats
- **Frame rate**: a number field (typed values stay between 1 and 50) with a stepper for single steps, so reaching 24 fps is one entry, not twelve clicks
- **Setting row** (`SettingRow`): Tabler icon and title leading, control trailing, the icon in `avaAccent`. Speed, loop count and bounce share one menu row (`1× · Forever`)
- **Input card** (`InputSection`): read only, two rows. Video: container and size. Clip: duration, frame rate, file size. The values are secondary text and can be selected.
- **Presets**: a small "Presets" menu right of the output summary line (`Preset`: Screen recording, Small file, Smooth motion). A preset sets frame rate, a width limit, quality and AVIF chroma, never enlarges a width the user chose and leaves speed, loop, bounce, crop and the format switches alone.
- **Tooltip** (`avaTooltip`): a popover after 0.5 s of hover and on keyboard focus of a focusable control, dismissed with Esc, and also spoken as the accessibility hint. Use it on focusable controls; on a non-focusable view it opens on hover only.
- **Format row**: mini switch, format icon (AVIF bolt, WebP photo, GIF film strip), the share saved ("−96 %") and the size, smaller (one button that opens the row, and the one that carries the size tooltip), chevron, size bar against the original. Rows start collapsed. Open, AVIF shows Quality, Chroma and Encoder; WebP and GIF show Quality; every format ends with Preview. The size's tooltip reads "412 KB of 18,4 MB" over "2,2 % of the original · 97,8 % smaller". Disabled rows say `off` and hide the bar
- **Segmented choice** (`AvaSegmented`): grey capsule track, the selected segment a tint capsule with bold `avaAccentText`. Crop aspect, chroma, encoder effort
- **Buttons**: the Copy menu and Show in Finder share one shape (`avaSecondaryChrome`: controlBackground fill, hairline border, capsule, 28 pt high) and split the row 50/50. One filled primary per window or sheet (Open Video in the drop zone, Export in the editor, Done in the preview sheet), `.borderedProminent` in `avaAccentStrong`, capsule. Secondary buttons bordered capsules, icon plus word; Cancel stays text only. Tint buttons (`avaTint` with `avaAccentText`): Done while cropping, Play. Text actions plain in `avaAccentText`
- **Playback**: a round play and pause button in `avaTint` left of the trim bar, Space toggles it, and so does a click on the video outside crop mode. The crop corner and the crop rectangle also show the grab cursor. The playhead is a 2 pt line on the trim bar with a 20 pt grab area and a grab cursor, a click or drag on the track moves it, and the current time sits under the bar. Starting or stopping playback flashes the new state in the middle of the video
- **Trim bar**: two violet handles, the selected range in `avaAccent` at 35 % opacity, times in tenths below. Each handle takes focus and moves by 0.1 s with the arrow keys. Handles and playhead use the grab cursor, and a handle drag releases the focus ring afterwards. VoiceOver gets three sliders (start, end, playhead) through `accessibilityRepresentation`, with times as values
- **Export progress**: while exporting, the export bar grows to four parts and the inspector above collapses so it never scrolls. Input becomes one 11 pt line (container, size, clip), and stays one line after the export while the Done status is shown, Output one 13 pt line (width, frame rate, speed and loop, crop) with a chevron. The bar shows, top to bottom: an accent-coloured spinner (`AvaSpinner`, static with Reduce Motion) and the phase in 13 semibold ("Encoding AVIF and WebP", every format decodes on its own) with "Frame 272 of 510" (the slowest format) in 11 secondary beside it, a made-up remark in 11 secondary that changes every 3.5 s (`ExportStatus.quips`, crossfaded, static under Reduce Motion), the 8 pt bar with the percentage in 13 semibold and a text Cancel, the disabled primary button "Exporting 2 files…" and a time estimate in 11 secondary ("About 18 s left", its line stays reserved so nothing moves; it counts down second by second and only follows a new estimate when it differs clearly, `ExportStatus.settle`). VoiceOver gets one element with the phase and the percentage, never the remarks
- **Export status**: after an export, a plain block at the top of the export bar (no background, so it reads as a message and not a button): the logo at 40 pt, popping in with a spring once and then blinking every 2.4 s (both static with Reduce Motion), and "Done!" in 17 semibold over "2 files exported" in 11 secondary. The block is 20 pt taller than a one-line status, so the window minimum height is 660 pt. No percentage, because the savings differ per format and the rows show them. The folder is not shown, Show in Finder opens it.
- **Crop overlay**: the area outside the crop dimmed, a white frame with a thirds grid, one violet-ringed handle at the corner that resizes it, the rect itself moves by dragging. While cropping, the crop toolbar replaces the trim bar

## Accessibility

- Every control reachable by keyboard; `⌘O` opens, `⌘S` exports, Space plays and pauses, Return ends cropping. No window-wide `⌘C`: it would take Copy away from text fields
- Known gap: the crop rect moves and resizes by mouse only; the aspect presets are the keyboard path
- Space is a window key equivalent on the play button. Unverified with Full Keyboard Access whether a focused switch or segment still gets Space
- Known gap: `AvaSegmented` is one Tab stop per segment, without arrow keys
- Known gap: mini switches, small buttons and segments are below the 28 pt target; Done while cropping, the crop button and the trim handles meet it
- The size tooltip opens on keyboard focus of the format row. The share of the original is also part of the row's accessibility value
- Reduce Motion: no launch animation, and the video starts paused
- A finished export is announced to VoiceOver
- No information by colour alone: sizes are text, the bar is decorative and hidden from VoiceOver, the share of the original is part of the row's value
- Contrast as in the colour table, checked in light and dark
