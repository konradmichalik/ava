# Ava Design Guidelines

Ava is a small macOS app that turns a video or screen recording into AVIF, WebP and GIF and shows every file size before export. The design is minimal and a little playful: one window, one accent, sizes always in sight.

Target: macOS 15+, SF Pro, Tabler outline icons.

## 1. Principles

1. **Two panes, nothing floats.** Stage on the left (video, trim, crop), inspector on the right (output, formats, export). No toolbars, no tabs.
2. **One accent.** Ava Violet marks selection, trim handles, size bars, icons in format rows and the primary button. Everything else is system grey.
3. **The answer before export.** Every format row shows its size and a bar on one shared scale, so the smallest file is obvious at a glance. Hovering a size shows the share of the original.
4. **One primary action.** Export is the only filled button per window or sheet. Everything else is bordered or tinted.
5. **Quiet delight.** Playfulness comes from shape (pills, round corners), the logo smile, a dot grid and one short launch animation. Never from extra colour, emoji or noise.

## 2. Logo

- **Mark:** a violet rounded square (`#5B3FD9`, corner radius about 23 % of the side) with two white dots and a white downward-pointing play triangle. Read together they form a small smile. "a · v · a" is also a palindrome.
- **Meaning:** the dots are the first and last frame, the triangle is Play turned into a smile.
- **Wordmark:** "ava", lowercase, SF Pro Rounded Bold, letter spacing -0.03em.
- **Dark variant:** tile `#A897FF`, dots and triangle `#17141F`.
- **Minimum size:** 16 px. Below that, use the mark only.
- **Placement:** large in the empty state (slightly tilted, -6°), 14 px in window title bars next to the file name, in the landing page header and footer.
- **Launch animation (about 0.9 s, once at app start):** the tile pops in with a small overshoot, the two dots pop in one after the other, the triangle drops in with a bounce, then both dots blink once. Disable it when Reduce Motion is on.

## 3. Colour

| Token | Light | Dark | Use |
| --- | --- | --- | --- |
| `avaAccent` | `#5B3FD9` | `#A897FF` | Handles, bars, rings, icons. 6.6:1 on white |
| `avaAccentStrong` | `#4B32B8` | `#5B3FD9` | Primary fill under white text, active text. 8.6:1 |
| `avaTint` | `#ECE7FF` | `#2E2650` | Active segment, Play button, Done pill, empty-state tile |
| System greys | system | system | Text, cards, separators, never a literal colour in a view |

Supporting values used in mockups: ink `#1D1D1F`, secondary text `#6E6E73`, hairline `#E5E5EA`, inspector background `#F6F6F8`, stage background `#111114`.

Rules:

- Use only the accent family plus greys. No second hue, not even for success. The success state uses the tint and the strong accent.
- Colour alone never carries meaning. Selected states also change weight or add a ring.

## 4. Typography (SF Pro)

| Role | Size and weight |
| --- | --- |
| Empty-state title | 20 semibold |
| Window title, section titles in cards | 13 to 15 semibold |
| Format name | 13 medium |
| Rows, buttons, body | 13 regular |
| File sizes | 13, monospaced digits (`tabular-nums`) |
| Section label | 11 semibold, uppercase, tracking 0.06em, secondary colour |
| Captions, hints | 11 regular, secondary colour |

Sizes are written without an approximation sign: "412 KB", "2,3 MB". Before export they are estimates, which the section label states ("FORMATS · ESTIMATED"). After export they are exact.

## 5. Shape, spacing, elevation

- **Spacing scale:** 4, 8, 12, 16, 24.
- **Radius:** 14 for cards, 16 for the stage, 24 for hero tiles and landing cards, capsule for buttons, segmented controls and bars. The window keeps the system radius of 10.
- **Elevation:** only the window shadow and sheets. Cards use a 1 px hairline, no shadow.
- **Background pattern:** a dot grid (1.5 px dots, 24 px spacing, tint-coloured) in the empty state and on the landing page, fading out toward the centre so text stays calm. Never behind the editor.

## 6. Icons

Tabler outline, stroke 1.75, 16 pt in the app, 20 to 24 on the landing page. Icons sit next to a word. Icon-only buttons carry a tooltip and an accessibility label.

| Meaning | Icon |
| --- | --- |
| AVIF | bolt (small, modern) |
| WebP | photo |
| GIF | movie strip |
| Crop | crop |
| Copy file | copy |
| Copy picture tag | code |
| Show in Finder | folder |
| Export | file-export |
| Reset | arrow-back-up |
| Play | player-play (filled glyph in the round button) |
| Row expand | chevron-right (closed), chevron-down (open) |

## 7. Components

**Window.** Standard macOS traffic lights, title centred with the 14 px logo mark left of the file name.

**Empty state.** Dashed 24 px drop zone on `#FAFAFC` with the dot grid, tilted logo (96 px), title "Drop a video", one line of help, a pill button "Open Video…" and the hint "or ⌘O".

**Trim bar.** Two violet handles (10 × 24, radius 3), the range tinted at 35 %, a thin dark playhead, times in tenths below with the current time shown. A round tint Play/Pause button (32 px) sits left of the bar. Space toggles playback.

**Format rows (accordion).**

- Layout: switch, format icon, name, size, chevron. A 4 px bar on one shared scale sits underneath.
- All rows start collapsed. Opening one closes the other, so the list never scrolls.
- Opened content: AVIF has Quality, Chroma and Encoder; WebP has Quality; GIF has Colours and Dither.
- Hover or keyboard focus on the size shows a dark tooltip: "412 KB of 18,4 MB", then "2,2 % of the original · 97,8 % smaller".
- A disabled format keeps its row in grey with "off".

**Buttons.**

- Primary: filled `avaAccentStrong`, white text, capsule, 36 px high in the inspector. One per window.
- Secondary: white, 1 px border `#D1D1D6`, capsule, 28 px, icon plus word.
- Tint: `avaTint` with strong accent text, used for Done in crop mode, Play and the success pill.

**Segmented control.** Grey track `#EDEDF0`, capsule. The active segment gets the tint and bold strong-accent text.

**Success pill.** After export, a small tint pill under the video with a check disc and one line: "Done! 2 files, 97 % smaller than the original". It is a status message, not a dialog, and it never replaces the actions in the inspector.

**After export.** The inspector shows exact sizes, a "Exported 2 files" line with the folder, Copy AVIF, Copy `<picture>`, Show in Finder and the filled Export Again.

**Crop.** The stage dims outside the crop, shows a white frame with a thirds grid and one violet-ringed handle. A ratio segment (Free, 1:1, 4:3, 16:9, 9:16), pixel readout, Reset and Done sit below. Export stays available in the inspector.

**Preview sheet.** A white 20 px sheet on a grey backdrop with a checkerboard canvas, a format segment (AVIF, WebP, Original), size readout and a filled Done.

## 8. Landing page

- Fluid, centred column, max width 1120. Content stacks on narrow screens.
- Header: logo and wordmark left, tint "Download" pill right.
- Hero: tilted logo that floats gently, headline "Videos, small and smiling.", one sentence of copy, a filled "Download for Mac" pill and a line with the requirement.
- Product shot: a simplified editor window with the three size bars (labelled as an example).
- Three format cards, then three feature lines (trim and crop, preview, copy the picture tag).
- Footer: small logo, name and links.
- Placeholders to fill before launch: download link, price or "Free", GitHub link, imprint link.
- No decorative floating shapes. Motion is limited to the hero logo float and respects Reduce Motion.

## 9. Voice

Short, friendly, concrete. Say what happens and what it costs ("Ava shows the sizes before you export"). No exclamation marks except in the success pill. No emoji.

## 10. Accessibility

- Text contrast of at least 4.5:1, including 11 px captions on grey.
- Use real buttons and inputs, with labels or `aria-label` on icon-only controls.
- Tooltips also open on keyboard focus.
- Respect Reduce Motion for the launch animation and the hero float.
- Touch and click targets are at least 28 pt in the app, 44 px on the landing page.
