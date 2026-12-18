# v7 · PETREL (GOST console)

_Current: v7.9 — see the notes for each version below._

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
| ![start page](previews/firefox-start-page.jpg) | ![lock](previews/mockup-lock.jpg) |
| ![cursors](previews/cursors.png) | ![power-down](previews/power-down.jpg) |
| ![more icons](previews/icons-more.png) | ![daily dispatch](previews/daily-dispatch.png) |

All previews use the real slanted GOST. The emulation layer is on in the desktop previews. The boot frames, icons, start page, dial and clock digits come from the scripts' own code. The top bar and dropdown frames and the login and lock screens (`mockup-*.jpg`) are mock-ups of the intended look.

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

## v7.9

- **Daily Dispatch** (new). A one-page briefing typed out in the terminal at teleprinter pace while the teleprinter chatters, ending on a bell. It covers:
  - the machine: uptime, kernel, updates waiting, free storage, battery;
  - the sky over your city: sunrise, sunset, daylight, moon and next full moon;
  - the weather;
  - **fine silver in CAD** per troy ounce and per gram, plus what 5, 10, 25 and 50 g come to;
  - a date from the Soviet space archive (today's anniversary if there is one, otherwise the next).

  Run `petrel-brief`, open **Daily Dispatch** from the app grid, or choose it from the PETREL menu on the top bar. Options: `--fast` (no typing delay), `--quiet` (no sound). See `previews/daily-dispatch.png`; its readings are sample figures.
- **Sound theme, industrial and analogue.** No synthetic beeps left.
  - **The sounds:**
    - struck alarm bells with a clapper tick;
    - the teleprinter's carriage bell for messages;
    - knife switches and relays for devices;
    - a contactor and a transformer thump-and-hum for the charger;
    - a cloth shutter and a rotary detent;
    - teleprinter chatter with a carriage return for emptying the bin;
    - a vibrating-armature buzzer for warnings, a rougher one for errors;
    - a rubber stamp and a light bell for "done".
  - **Login and logout:** the breaker, transformer hum and a cooling fan spinning up, relays stepping through, a bell. Logout runs it all down.
  - **Shared character:** everything goes through the same analogue chain: valve saturation, a small cabinet speaker, a spring tank and a faint hiss.
  - New listening reel in `previews/sound-reel.wav`.
- **SketchCAD** icon (a drafting compass over a sketched arc), and a teleprinter icon for Daily Dispatch.

## v7.8

- **Sound theme reworked as a Soviet equipment console.** Everything is synthesized on your machine, and there's a listening reel in `previews/sound-reel.wav`. Every sound has a little spring-reverb ring, like a speaker in a metal cabinet.
  - **Login:** the main switch, the 50 Hz hum swelling up, a CRT degauss thunk, then two time-signal pips and a ready tone.
  - **Logout:** the reverse.
  - **Alerts:** warm square-wave panel buzzers in place of bells.
  - **Messages:** 1 kHz pips like a radio time signal.
  - **Devices:** heavy toggle switches with rising or falling buzzer steps.
  - **Charger:** a contactor, with transformer hum swelling or winding down.
  - **Screenshot:** a cloth focal-plane shutter.
  - **Volume:** a rotary switch detent.
  - **Emptying the bin:** teleprinter chatter.
  - **Warning:** a two-tone warble.
  - **Error:** three low buzzes.
  - **Task complete:** a rising buzzer.
  - **Network up/down:** two quick pips.

## v7.7

- **SolidCraft** icon: a solid block with a bored hole, under `ai.storyteller.solidcraft`, matched like the other Craft apps.

## v7.6

- **44 more icons** (86 apps in all), in the same lit-window style:
  - **GNOME Web** (Epiphany).
  - **ArtCraft Launcher and all 13 Craft apps:** PhotoCraft, VectorCraft, FilmCraft, LightCraft, PdfCraft, EffectCraft, DesignCraft, FigCraft, WordCraft, SoundCraft, DeckCraft, CADCraft, GridCraft. They're written under their `ai.storyteller.<app>` icon names. AppImage launchers that point at a picture file get a copy pointed at the PETREL icon, just like Tubecam and Relief Studio. If the ArtCraft launcher rewrites a launcher when it updates an app, re-run the script.
  - **Other apps:** Thunderbird, Krita, darktable/RawTherapee, Kdenlive/Shotcut, OBS, Audacity, FreeCAD, Plasticity, PrusaSlicer/OrcaSlicer/Bambu Studio/Cura, HandBrake, Signal, Discord, Spotify, Telegram, KeePassXC/Bitwarden/Secrets, Proton VPN/Mullvad, Proton Mail, Flatseal, Gear Lever, Warehouse, Document Scanner, Firewall, Obsidian, qBittorrent/Transmission, LibreOffice Draw and Start Center, Tour, Problem Reporting, Pinta, Upscayl.

## v7.5

- **Dash:** no grey rounded boxes behind the icons, since each icon is already its own lit window. Hover and focus get a thin square frame instead, and the open app grid gets a blue-green one.
- **App grid key:** GNOME's white dots are replaced by a lit 3 × 3 bank of square lamps, the middle one brighter.

## v7.4

- **Cursors:** a full Xcursor theme, "Petrel-Cursors", in the console style:
  - dark glass with a lit amber edge and a faint glow;
  - the crosshair as a gun-sight reticle;
  - "not allowed" in red;
  - busy as a ring of lamps stepping round;
  - help, copy, link and menu badges in blue-green.

  It's drawn on your machine (no downloads) and also used on the login screen.
- **Soviet instrument blue-green as a second accent**, for things that are on, open or current:
  - switches, checks, progress bars and sliders;
  - the selected sidebar row and tab;
  - the open top-bar cell, the clock's date, quick-settings toggles that are on, and the dotted leaders.
- **Power-down screen.** At shutdown and restart, Plymouth runs a short checklist (session, services, storage, volume, power). Then the picture collapses to a bright line and a dot that fades, like an old tube set. It's re-installed by `bureau-login-boot.sh`.
- **Firefox start page** is now a single search line on the framed console screen. Words are searched; an address is opened.
- **Weather on the top bar** (WX, from open-meteo.com, no key, every 20 minutes):
  - the dropdown shows now, feels-like, wind, humidity, pressure, the chance of rain over the next 6 hours, today, tomorrow, and the update time;
  - set `place`, `latitude`, `longitude` and `units` in `~/.local/share/gnome-shell/extensions/petrel-instruments@kell.local/config.json`.
- **Now playing** (AIR) and weather sit on the right by LOG, so the left side keeps room for the instruments.

## v7.3

- **The real crash.** Opening any top-bar dropdown aborted GNOME Shell 51 inside its layout code. The dotted leader in each `NAME . . . VALUE` row was given a natural width smaller than its minimum width, which older GNOME tolerated and GNOME 51 does not. The leader is now a plain label that's cut off normally when space runs out.

## v7.2

- **The crash when opening a top-bar menu.** On GNOME 51 the shell went down (which logs you out) soon after the bar appeared, when a dropdown was opened. GNOME then switched the theme's extensions off at the next login. The prime suspect is the new GNOME 51 path of the display emulation: the effect was created over and over as focus moved, and that path is new and untested. Now:
  - the effect is created once and only switched on and off after that;
  - on GNOME 51 it starts **off** at every login and isn't remembered across logins, so if it ever misbehaves, logging out clears it. Turn it on with Super+Shift+D or from the emblem's menu.
  - On GNOME 45–50 nothing changes.
- **More reliable top bar.** Shadows are single (the shell doesn't take comma lists).
- **petrel-doctor** now also shows the last GNOME Shell crash, if one was recorded.
- **Two new icons:**
  - **Tubecam:** a three-tube broadcast camera.
  - **Relief Studio:** a framed relief panel with contour lines.

  They're matched by launcher file name or by the app's Name. If a launcher points at a picture file instead of an icon name, a copy in `~/.local/share/applications` points it at the PETREL icon; `--undo` puts the original back.

## v7.1

**The fix.** GNOME 51 removed `Shell.GLSLEffect`, which the display emulation was built on. Because that module was loaded up front, its failure stopped the whole top-bar extension from starting: no instruments, no emblem, and GNOME's own clock and calendar stayed. Now:
- the emulation uses `Clutter.ShaderEffect` with a Cogl snippet on GNOME 51 and keeps `Shell.GLSLEffect` on 45–50;
- each part of the bar (emblem, readouts, CHECK lamp, clock, date-menu takeover, emulation) starts on its own, so one failure can't empty the bar again;
- the install ends with a check-up, and installs `petrel-doctor`. Run it if anything is missing after logging back in: it prints what GNOME makes of each part, plus any errors.

**More console:**
- **Top bar:** every readout, the emblem (now with PETREL beside it), the clock and LOG sit in their own small framed window with a faint inner glow. The readings and status icons have a soft phosphor glow, and a double rule runs under the bar.
- **Clock:** the segment digits get a backlit halo.
- **Menus:** a double inner rule, glowing plates and readings, and square sub-menus.
- **Quick settings:** square keys, titles in capitals, and an amber bar on the ones that are on.
- **Notifications:** console messages with a red rule down the left, the source in capitals and the body in the fixed-width GOST.
- **Dialogs, overview, app grid and Alt+Tab:** square frames, plates and labels in capitals.
- **Lock screen:** the same console frame as the login screen (PETREL-4 OPERATOR TERMINAL, the host, and a red TERMINAL LOCKED status), with a glowing clock in a framed panel.
- **Apps:**
  - windows get a double rule;
  - group titles become lit label plates;
  - window titles, headings and readings glow slightly;
  - entries, property values, tooltips and the Files path bar use the fixed-width GOST;
  - every corner is square.
- **Display emulation:** a touch more: slightly deeper scan lines and a faint warm phosphor cast on bright areas. Super+Shift+D still turns it off.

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
