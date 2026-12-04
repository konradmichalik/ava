# Design rules

These rules are binding for every change to the Ava UI. When a change needs to break one, change the rule here first, in the same commit, and say why.

The screens these rules produce are listed in [screens.md](screens.md). The colour tokens live in `Ava/Sources/Views/Components/Color+Ava.swift`.

## Principles

1. **Two panes, nothing floats.** Stage left (video, trim, crop), inspector right (output, formats, export). No toolbars, no tabs, no extra windows except the preview sheet and the system panels.
2. **One accent.** Ava Violet marks selection, trim handles, size bars and the primary button. Everything else is a system colour.
3. **The answer before export.** Every enabled format row shows `≈ size` and a bar on one shared scale, so the smallest file is obvious at a glance. After an export the exact size replaces the estimate.
4. **One primary action.** Export is the only filled button in the window. After an export the inspector offers Copy File, Copy `<picture>` (with two or more formats) and Show in Finder.

## Colour

| Token | Light | Dark | Use | Contrast |
|---|---|---|---|---|
| `avaAccent` | `#5B3FD9` | `#A897FF` | Handles, size bars, rings, icon buttons | 6.65:1 on white |
| `avaAccentStrong` | `#4B32B8` | `#5B3FD9` | Fill of the primary button under white text | 8.58:1 with white |
| `avaTint` | `#ECE7FF` | `#2E2650` | Drop highlight, empty-state tile | |
| `avaAccentText` | `#4B32B8` | `#C3B8FF` | Text links and accent text on tint | 7.13:1 on tint |

Text, cards and separators use system semantic colours (`.primary`, `.secondary`, `.quaternary`, `controlBackgroundColor`). Never a literal colour in a view, with three exceptions: black behind the video, white for the crop frame and handles over the video, and system green for the export checkmark. A disabled control drops the accent and uses `.secondary`.

## Type

SF Pro through `.system(size:)`, no custom fonts.

| Size and weight | Use |
|---|---|
| 15 semibold | Empty-state title |
| 13 medium, semibold when expanded | Format name |
| 13 regular | Rows, buttons |
| 13 monospaced digits | Sizes |
| 11 semibold, uppercase, tracking 0.66 | Section labels (`SectionCard`) |
| 11 regular, monospaced digits for numbers | Captions, option labels |

## Spacing and shape

- Layout spacing steps 4, 8, 12, 16, 24. Inside a single control (icon to word, a row to its caption) tighter values from 2 to 6 are fine; between controls and sections only the steps
- Radius 10 for cards, the stage and the drop zone, 14 for the empty-state icon tile, 3 for the trim handles, capsule for bars. Controls keep their system shape
- The inspector is 340 pt wide. Format options open in place, one row at a time, so the inspector is designed not to scroll. A `ScrollView` stays as a fallback for small windows

## Icons

[Tabler](https://tabler.io/icons) outline at 16 pt (32 pt in the empty-state tile), as template images tinted by the surrounding style. Add an icon by putting its name in `scripts/fetch-tabler-icons.sh`, running the script and adding a case to `TablerIcon`. `TablerIconTests` checks that every case resolves.

An icon sits next to a word (`TablerLabel`). An icon-only button carries `.help` and an `accessibilityLabel`.

## Components

- **Section card** (`SectionCard`): uppercase label over a grouped card. One per inspector section: Output, Formats
- **Setting row** (`SettingRow`): title leading, control trailing
- **Format row**: mini switch, name (button that expands the row), size label, eye preview button, size bar. Disabled rows say `off` and hide the bar
- **Buttons**: one filled primary per screen (Open Video in the drop zone, Export in the editor) (`.borderedProminent`, `avaAccentStrong`). Secondary buttons bordered, icon plus word; Done and Cancel stay text only, as in system dialogs. Text actions plain in `avaAccentText`
- **Segmented pickers**: crop aspect, chroma, encoder effort. Short labels, `.fixedSize()`
- **Trim bar**: two violet handles, the selected range in `avaAccent` at 35 % opacity, times in tenths below. Each handle takes focus and moves by 0.1 s with the arrow keys. VoiceOver gets two sliders through `accessibilityRepresentation`, with times as values
- **Crop overlay**: the area outside the crop dimmed, the crop rect movable and resizable from its corners. While cropping, the crop toolbar replaces the trim bar

## Accessibility

- Every control reachable by keyboard; `⌘O` opens, `⌘S` exports, Return ends cropping. No window-wide `⌘C`: it would take Copy away from text fields
- Known gap: the crop rect moves and resizes by mouse only; the aspect presets are the keyboard path
- A finished export is announced to VoiceOver
- No information by colour alone: sizes are text, the bar is decorative and hidden from VoiceOver
- Contrast as in the colour table, checked in light and dark
