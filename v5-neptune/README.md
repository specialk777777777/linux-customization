# v5 · ПЭТРЭЛ display (Neptune)

A Cold War weapons-display look after the Soyuz "Neptune" screens: black screens, orange vector lettering and boxed cells.
- **Yellow** marks whatever is in focus.
- **Turquoise** is the accent.
- **Red** is used for every warning and notice.

When nothing else is open, Caravaggio's *David with the Head of Goliath* fills the screen. Dark only. Titles are English with Cyrillic beneath wherever the theme draws its own text.

![desktop](previews/desktop.jpg)

| | |
| --- | --- |
| ![display](previews/system-display-warning.jpg) | ![boot](previews/boot-animation.gif) |
| ![firefox](previews/firefox-start-page.jpg) | ![icons](previews/icons.jpg) |

The two display images and the boot animation are drawn by the scripts' own code. The terminal, Files, Settings, lock and login images (`previews/mockup-*.jpg`) are mock-ups of the intended look; the real windows are drawn by GNOME from the styling.

## What each script does

**`bureau-theme.sh`** (run as your normal user)
- **Wallpaper:** the painting across the full width, with nothing on it.
- **System display:** a Soyuz-style screen centred over the painting. Super+Shift+C, or the emblem's menu at the top left, shows and hides it. Its readings:
  - a clock;
  - a message strip that turns red with the most important warning;
  - a day/night map with sunrise and sunset;
  - 12 warning lights;
  - CPU, battery, memory, disk and network shown as boxed digits;
  - what's playing, the silver price, and what the machine is busy with.
- **Top bar:** every item is a boxed cell, with the clock as `12:11:46  ВС 13.XII`. A red CHECK lamp appears when something needs attention.
- **App windows:**
  - an orange rule around each window, with buttons drawn as boxed soft keys;
  - square switch lamps and segmented progress bars;
  - selection in turquoise, and warnings and destructive buttons in red.
- **Lock screen:** the clean painting, with the clock in a small boxed display.
- **Icons:** very simple ones. Each of 40 apps gets a line glyph on a black tile, file types show as a sheet with their short code, and folders are plain outlines.
- **Lettering:** GOST 2.304 (OpenGost Type B) for the interface and IBM Plex Mono for code.
- **Other apps:** a black terminal with orange text and a status-line prompt, a matching VS Code theme, and sounds.

**`bureau-login-boot.sh`** (asks for your password)
- **Boot:** a display screen in which the emblem draws itself in and its eyes light. Five stage cells and a 40-segment bar follow boot progress, and the percentage counts up. The disk passphrase box matches.
- **Pre-login clock screen:** the clean painting, with the clock in a boxed display.
- **Login screen:** black, with the users and the password as boxed cells.

**`bureau-firefox.sh`** (run with Firefox closed)
- Tabs as boxed cells, with the open tab in yellow. Toolbar buttons are soft keys and the web address shows in turquoise.
- **Start page:**
  - the clock and the date in English and Russian;
  - a search line (press `/` to jump to it);
  - three columns of bookmarks, opened with keys 1–9 and A–C.

  The bookmarks and the search address are at the top of `~/.local/share/petrel/start.html`.

## Install

If another version is installed, undo it with its own scripts first (see the main README). Then:

```bash
cd ~/linux-customization/v5-neptune
bash bureau-theme.sh
bash bureau-login-boot.sh
bash bureau-firefox.sh      # with Firefox closed
```

Then:
1. Log out and back in.
2. Restart once to see the boot screen.

Sunrise and sunset are set for Vancouver. If you're elsewhere, change `latitude` and `longitude` in `~/.local/share/gnome-shell/extensions/petrel-display@kell.local/config.json`.

## Credits

- Michelangelo Merisi da Caravaggio, *David with the Head of Goliath*, c. 1607, Kunsthistorisches Museum, Vienna. Public domain.
- [OpenGost](https://codeberg.org/nadevko/opengostfonts) (SIL Open Font License), downloaded at install time. IBM Plex comes from Fedora's packages.
- Silver price (optional): [xaus.com](https://xaus.com) public spot API.
