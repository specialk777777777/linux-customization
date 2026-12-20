# PETREL design language

One look for every tool: SketchCAD, Relief Studio, TubeCam and the PETREL desktop.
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
| [`logo/petrel-logo.svg`](logo/petrel-logo.svg) | The Petrel logo: the insignia with the PETREL wordmark (bone; `-ink` for paper) |

Copy a file into an app, don't import across repos. Each app keeps working on its own.

## Six rules

1. **Petrol-black console, bone lettering.** Every app is dark by default. Panels are enamelled
   petrol-black; lettering is bone, never pure white.
2. **Amber means live.** A value the machine is reading or you are setting, the focused control,
   the tool in hand. Nothing decorative is amber.
3. **Turquoise means where you are.** The MiG-cockpit turquoise marks position, never values: the
   selected row, the open tab, the active tool's slot, ruler scales, section labels, journal times.
4. **Red means do it.** One red key per view: the command the view exists for (Build, Render,
   Export, Record). Destructive commands are red outlines, never filled.
5. **Green means signal.** Running, present, done. Only on lamps and the monitor, never on keys.
6. **Engraved, not printed; precise, not busy.** Nameplates in GOST drafting capitals, numbered
   stations (01, 02, ...), the Russian name beside the English one, 1px engraved rules, no soft
   shadows. Texture comes from materials, not from fake hardware: a fine matte grain over the
   window, knurled hairline dividers, milled rulers. Competence comes from what the screen tells
   you: tolerances, units, keyboard keys, a journal of what happened.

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
| petrol | `#1B5153` | brand; insignia ground |
| cockpit | `#4FA6A8` | where you are: index bars, open tab, ruler majors |
| cockpit-hi | `#7FC4C2` | turquoise lettering: section labels, ruler numbers |
| cockpit-glass | `#143334` | behind the selected row or active tool |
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
- **Index bar**: a 3px turquoise bar on the left of the selected row (lists, menus, sidebars, the tool rail).
- **Open tab**: a 3px turquoise line across its top.
- **Station numbers**: panels are numbered `01`, `02`... in the mono face.
- **Logo**: the Petrel logo (insignia and PETREL wordmark) is the home key at the top left of every
  app (`P.home_button`), opening the app's recent files. The insignia alone stays the app icon's frame.
- **Grain**: a fine warm noise over the whole window, about 7% (`P.Grain(central)`, `.p-grain`).
- **Knurl**: a 6px knurled hairline divider between groups in a side panel (`P.Knurl()`, `.p-knurl`).
- **Rulers**: milled ticks along the top and left edge of a drawing canvas, turquoise every major
  step, in the canvas's own units (`P.draw_rulers` from `drawForeground`).
- **Keyboard chips**: the key beside a tool or command (`P.kbd`, `.p-kbd`); tool rails show them.
- **Journal**: a timestamped log of what the app did, newest last, done ✓ / in progress … / failed !
  (`P.Journal`, fed from the status bar with `P.journal_state`).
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
| List row selected | cockpit-glass fill, turquoise index bar | |
| Tab open | panel fill, turquoise line on top, bone-hi nameplate | |
| Tool rail | vertical toolbar `#rail`; active tool cockpit-glass, turquoise bar, amber label | keys shown beside names |
| Section label | `#section`, turquoise nameplate | `02 · EXTRUDE · ВЫДАВЛИВАНИЕ` |
| Big value | `#big`, 26pt amber mono | the one value a panel is about |

## Voice

Short instrument labels, verbs on keys (Build, Render, Export), sentence case in help text,
capitals only on nameplates and lamps. Russian names are a second line of engraving, never the
only label.
