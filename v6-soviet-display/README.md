# v6 · ПЭТРЭЛ (Soviet display)

An old Soviet-style digital and analogue display, kept simple and easy on the eyes:
- warm black, muted orange lettering and thin rules;
- **amber** for whatever is in focus, **turquoise** as the accent, **red** for every warning and notice;
- GOST 2.304 lettering everywhere it can go. That includes a fixed-width GOST, built on your machine, for the terminal, code and the boot screen.

When nothing else is open, Caravaggio's *David with the Head of Goliath* fills the screen, a little darkened. Dark only. Titles are English with Cyrillic beneath wherever the theme draws its own text.

![top bar](previews/top-bar-and-clock.jpg)

| | |
| --- | --- |
| ![dropdowns](previews/dropdowns.jpg) | ![boot](previews/boot.gif) |
| ![start page](previews/firefox-start-page.jpg) | ![icons](previews/icons.jpg) |

The emulation layer is on in every preview. The boot animation, the dial, the clock digits and the price trace are drawn by the scripts' own code. The Files, login and clock-screen images (`previews/mockup-*.jpg`) are mock-ups of the intended look.

## What each script does

**`bureau-theme.sh`** (run as your normal user)
- **Top bar instruments.** Each readout has a dropdown:
  - **CPU:** load, temperature, fan, the NVIDIA GPU, top processes, and the power mode with a switch.
  - **Memory:** memory, swap, top processes, and storage.
  - **Battery:** charge, state, time left, power draw and battery health.
  - **Network:** link, speeds and totals.
  - **Silver:** price in CAD per ounce and per gram, the 24-hour change and range, and a price trace.
  - **What's playing:** title and artist, with playback controls.

  A red **CHECK** cell appears when something needs attention. The emblem at the far left opens a menu with the overview, the emulation switch and a pre-flight check.
- **Clock:** seven-segment digits in the middle of the bar. Its dropdown has:
  - a 24-hour sun dial (day and night, the current time);
  - sunrise, sunset, the moon phase and the next full moon;
  - uptime and a stopwatch.

  GNOME's calendar is gone. Notifications move to a small **LOG** cell on the right, which turns red when something is unread.
- **Display emulation:** fine scan lines, a soft phosphor bloom, gentler contrast and a gentle vignette.
  - **Super+Shift+D** turns it off and on.
  - It pauses by itself for fullscreen windows and for video, photo and 3D editors. The list of editors is in the extension's `config.json`.
- **App windows:** a thin rule round each window and quiet boxed keys. The open page in a sidebar gets an amber bar; selected files go turquoise; destructive buttons get a red hazard stripe.
- **Lock screen:** the painting, darkened, with a plain clock.
- **Other pieces:** very simple icons, a soft terminal palette with a status-line prompt, sounds, and a VS Code theme in fixed-width GOST.

**`bureau-login-boot.sh`** (asks for your password)
- **Boot:** a text-mode start-up.
  - Checks type out line by line: firmware, processor, memory, graphics, storage, system, services and display. The script reads these from your laptop when you run it.
  - Each check is marked OK as boot progress passes it.
  - The last lines draw the emblem in ASCII, followed by `PETREL-4 READY` and a blinking cursor.
  - The disk passphrase prompt is a text line too.
- **Login screens:** plain text on warm black, with the time in amber and no logo.

**`bureau-firefox.sh`** (run with Firefox closed)
- GOST lettering, with web addresses in fixed-width GOST and turquoise, and an amber line under the open tab.
- Pages that leave the font choice to the browser are shown in GOST too.
- **Start page:**
  - a seven-segment clock and the date in English and Russian;
  - a search line (press `/` to jump to it);
  - three numbered bookmark columns, opened with keys 1–9 and A–C.

## Install

If another version is installed, undo it with its own scripts first (see the main README). Then:

```bash
cd ~/linux-customization/v6-soviet-display
bash bureau-theme.sh
bash bureau-login-boot.sh
bash bureau-firefox.sh      # with Firefox closed
```

Then:
1. Log out and back in.
2. Restart once to see the boot screen.

Options:
- `bash bureau-theme.sh --no-emulation` starts with the emulation off.
- `bash bureau-theme.sh --no-instruments` keeps GNOME's own top bar and clock.

## Credits

- Michelangelo Merisi da Caravaggio, *David with the Head of Goliath*, c. 1607, Kunsthistorisches Museum, Vienna. Public domain.
- [OpenGost](https://codeberg.org/nadevko/opengostfonts) (SIL Open Font License), downloaded at install time. "Petrel GOST Mono" is a fixed-width version made from it on your machine. IBM Plex comes from Fedora's packages and is the fallback.
- Silver price: [xaus.com](https://xaus.com) public spot API.
