# v7 · PETREL (GOST console)

v6's soft old-display look, pushed further toward a plain weapons-and-machinery console:
- **The lettering is the main character.** GOST 2.304 type B, slanted 15° the way a draughtsman letters a drawing, everywhere it can go. Both cuts are built on your machine from OpenGost:
  - "Petrel GOST" for the interface and documents;
  - "Petrel GOST Mono" (fixed-width) for the terminal, code, the boot screen and readouts.
- **No Cyrillic.** Plain English everywhere: PETREL, not ПЭТРЭЛ.
- **Menus read like an equipment console.** Each section has a lit label plate, rows run `NAME . . . . VALUE`, and actions sit in `[ BRACKETS ]`.
- **Icons are small lit display windows.** Dark glass with a faint lamp glow behind, the glyph lit in amber with a soft bloom, and a fine display mesh over the top.
- **Console-style boot, disk unlock and login.**

Everything else is as in v6: warm black, muted orange, amber for focus, turquoise as the accent, red for warnings; Caravaggio full width when nothing is open; dark only.

![top bar](previews/top-bar-and-clock.jpg)

| | |
| --- | --- |
| ![dropdowns](previews/dropdowns.jpg) | ![boot and unlock](previews/boot-and-unlock.jpg) |
| ![login](previews/mockup-login.jpg) | ![icons](previews/icons.jpg) |
| ![start page](previews/firefox-start-page.jpg) | |

All previews use the real slanted GOST. The emulation layer is on in the desktop previews. The boot frames, icons, start page, dial and clock digits come from the scripts' own code. The top bar and dropdown frames and the login screen (`mockup-login.jpg`) are mock-ups of the intended look.

## What changed from v6

**`bureau-theme.sh`**
- Builds Petrel GOST and Petrel GOST Mono, both slanted, and sets them as the interface, document, title-bar and monospace fonts. It falls back to upright OpenGost, then IBM Plex.
- The top-bar readouts have single-line tags: CPU, MEM, BAT, NET, AG, AIR, CHECK, LOG.
- Every dropdown uses console layout: plates, dotted leader rows and bracketed actions. The stopwatch has `[START]`, `[STOP]` and `[RESET]` keys.
- The sun dial reads LOCAL TIME and SUNRISE · SUNSET.
- App windows show button labels and headings in capitals.
- Icons are lit display windows, file-type codes are in GOST, and the trash and drives are lit too.

**`bureau-login-boot.sh`**
- **Boot:**
  - Single-line console log with CONSOLE 01 in the header.
  - Character width measured from the font, so columns line up.
  - The ASCII emblem, then `PETREL-4 READY`.
- **Disk unlock:** a framed **STORAGE ACCESS** panel under the log.
  - It shows the volume, state LOCKED, ENTER KEY TO DECRYPT and an asterisk field with the cursor.
  - The log pauses while it waits.
  - When the key is taken, the panel reads UNLOCKED / KEY ACCEPTED for a second, then the log carries on.
- **Login screen** (and the clock screen before it): an operator terminal.
  - A small login-screen-only extension, `petrel-console@kell.local`, draws the frame and lines. It only draws and never takes input:
    - a thin rule round the screen with bracketed corners;
    - PETREL-4 OPERATOR TERMINAL, the host and the system along the top;
    - a status line at the bottom.
  - The user list and password field sit in framed panels with square, uppercase keys.

**`bureau-firefox.sh`**
- Slanted GOST in the toolbars and for pages that leave the font choice to the browser.
- The start page is a framed console screen: segment clock, the date, a boxed search line, three labelled bookmark banks with `[1]`–`[C]` keys and dotted leaders, and a READY lamp.

## Install

If another version is installed, undo it with its own scripts first (see the main README). Then:

```bash
cd ~/linux-customization/v7-gost-console
bash bureau-theme.sh
bash bureau-login-boot.sh
bash bureau-firefox.sh      # with Firefox closed
```

Then:
1. Log out and back in.
2. Restart once to see the boot, unlock and login screens.

The options are the same as v6: `--no-emulation`, `--no-instruments`, `--no-boot`, `--no-login`, `--no-start-page` and `--undo`. See `--help` on each script.

If the login screen ever fails to appear, press Ctrl+Alt+F3, sign in on the text screen, and run `bash bureau-login-boot.sh --undo`, then `sudo reboot`.

## Credits

- Michelangelo Merisi da Caravaggio, *David with the Head of Goliath*, c. 1607, Kunsthistorisches Museum, Vienna. Public domain.
- [OpenGost](https://codeberg.org/nadevko/opengostfonts) (SIL Open Font License), downloaded at install time. "Petrel GOST" and "Petrel GOST Mono" are slanted versions made from its type B on your machine. IBM Plex comes from Fedora's packages and is the fallback.
- Silver price: [xaus.com](https://xaus.com) public spot API.
