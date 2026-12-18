# PETREL design language

One look for every tool: SketchCAD, Relief Studio, TubeCam, the Burnout log and the PETREL desktop.
They should feel like instruments mounted in the same console: an alternate present where Soviet
instrument design carried on, built by one bureau.

The desktop theme in [`v3-petrel/`](../v3-petrel/) is where it started; this folder is the shared
source the apps copy from.

| File | For |
| --- | --- |
| [`petrel_qt.py`](petrel_qt.py) | PySide6 apps: tokens, palette, fonts, base stylesheet, lamps, insignia, icon badge |
| [`petrel.css`](petrel.css) | Web pages: the same tokens as CSS variables, night and day, and the parts |
| [`tokens.json`](tokens.json) | The tokens on their own, for anything else (Gradio, Pyto, curses, VS Code) |
| [`insignia.svg`](insignia.svg) | The PETREL insignia: triangle, crescent sail, speed line |

Copy a file into an app, don't import across repos. Each app keeps working on its own.

## Five rules

1. **Petrol-black console, bone lettering.** Every app is dark by default. Panels are enamelled
   petrol-black; lettering is bone, never pure white.
2. **Amber means live.** A value the machine is reading or you are setting, the focused control,
   the selected thing. Nothing decorative is amber.
3. **Red means do it.** One red key per view: the command the view exists for (Build, Render,
   Export, Start burnout). Destructive commands are red outlines, never filled.
4. **Green means signal.** Running, present, done. Only on lamps and the monitor, never on keys.
5. **Engraved, not printed.** Nameplates in GOST drafting capitals, numbered stations
   (01, 02, ...), the Russian name beside the English one, 1px engraved rules, no soft shadows.

## Colour

Night (default)

| Token | Hex | Use |
| --- | --- | --- |
| room | `#0B1516` | window background, toolbars |
| panel | `#132426` | panels, groups, dialogs |
| raised | `#1D3B3D` | keys |
| inset | `#071112` | inputs, lists, image wells |
| glass | `#060909` | screens, monitor faces |
| rule | `#1D4144` | engraved lines |
| bone | `#E6E0D0` | lettering |
| bone-hi | `#F3EFE5` | strong lettering, text on red |
| label | `#8FA3A0` | help text, nameplates |
| dim | `#5F7C7A` | disabled, placeholders |
| petrol | `#1B5153` | brand; selection fill |
| amber | `#F2A93B` | live values, focus, selection marks |
| amber-glass | `#1C170D` | behind an amber readout |
| red | `#C03C28` | the primary command; alarms |
| go | `#5FD0A2` | signal present, running, done |
| caution | `#F5C542` | needs a look |
| alarm | `#E8452F` | failed, stopped |

Day (web pages in light mode) swaps to bone paper `#E8E3D6`, petrol ink `#141B1C`, darker amber
`#8A5A0E` for text and brick `#B23A26` for the primary key. See `tokens.json`.

Contrast: bone on panel 12.2:1, label on panel 6.1:1, amber on panel 8.0:1, bone-hi on red 4.7:1 (all pass WCAG AA).

## Type

| Role | Family | Fallback | Use |
| --- | --- | --- | --- |
| Nameplate | OpenGost Type B (GOST 2.304) | IBM Plex Sans Condensed, Arial Narrow | panel names, tabs, lamps, the app name; capitals, tracked +0.12em |
| Text | IBM Plex Sans | Segoe UI, system-ui | everything you read |
| Readout | IBM Plex Mono | JetBrains Mono, Consolas | numbers, values, status line, logs; tabular figures |

The desktop installs OpenGost and Plex, so apps pick them up by name; elsewhere they fall back.

Sizes (Qt points / web px): label 8 / 12, text 9 / 15, heading 11 / 20, brand 14 / 28, big readout — / 64+.

## Shape

- Radius: keys 2, panels 3, screen bezels 10. Nothing pill-shaped.
- Keys have a 2px darker lip below and sink 1px when pressed.
- Inputs and wells are recessed (inset shadow); panels are flat with a 1px rule.
- Spacing on a 4px grid: 4 within a control, 8 between controls, 12 inside a panel, 16 between panels.

## Marks

- **Index triangle**: a small amber triangle, apex up, before a section title or on the active station.
- **Index bar**: a 3px amber bar on the left of the selected row (lists, menus, sidebars).
- **Open tab**: a 3px amber line across its top.
- **Station numbers**: panels are numbered `01`, `02`... in the mono face.
- **Insignia**: in each app's header, bone on petrol; and as the app icon's frame (a petrol enamel
  triangle with a bone rim and an amber gusset at the apex, the app's own glyph inside).
- **Lamps**: annunciator lamps for state (off / go / amber / caution / alarm), with short Russian
  captions where the app already uses them (СИГНАЛ, ЗАПИСЬ, ПЕРЕГРУЗКА).

## Components

| Component | Night | Notes |
| --- | --- | --- |
| Primary key | red fill, bone-hi text, red-lo lip | one per view |
| Key | raised fill, rule border, inset lip | |
| Toggle on | amber-glass fill, amber text and border | segmented keys, tool buttons |
| Danger key | transparent, red-hi text, red border | |
| Input | inset fill, rule border, amber border on focus | spin boxes show their value in amber mono |
| Slider | inset groove, amber fill to the handle, bone handle | |
| Progress | inset trough, amber fill; go when finished | |
| Readout | amber mono on amber-glass | live values |
| Status line | amber mono on inset, along the bottom | |
| List row selected | petrol fill, amber index bar | |
| Tab open | panel fill, amber line on top, bone-hi nameplate | |

## Voice

Short instrument labels, verbs on keys (Build, Render, Export), sentence case in help text,
capitals only on nameplates and lamps. Russian names are a second line of engraving, never the
only label.
