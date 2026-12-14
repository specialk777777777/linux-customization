# linux-customization

Desktop themes for Fedora Workstation (GNOME) on an ASUS ROG Strix G531GT.
Each version is a separate, self-contained set of scripts: nothing is shared
between the folders, and any version can be installed or removed on its own.

| Version | Folder | Look |
| --- | --- | --- |
| v2 · ПЭТРЭЛ cockpit | [`v2-cockpit/`](v2-cockpit/) | Drafting-paper wallpaper, Soviet-turquoise instrument panel on the left, 24-hour solar dial on the right |
| v3 · PETREL | [`v3-petrel/`](v3-petrel/) | Goya across the full screen, petrol-green console with amber readings, the PETREL insignia throughout |
| v4 · ПЭТРЭЛ Caravaggio | [`v4-caravaggio/`](v4-caravaggio/) | Caravaggio in chiaroscuro, analogue-display amber, the two-bird emblem drawn in on boot and keeping watch; dark only |
| v5 · ПЭТРЭЛ display | [`v5-neptune/`](v5-neptune/) | Soyuz "Neptune" display look: black screens, orange lettering, boxed cells, turquoise accent, red warnings; Caravaggio full width; hideable system display; dark only |
| v6 · ПЭТРЭЛ Soviet display | [`v6-soviet-display/`](v6-soviet-display/) | Softer old-display look in GOST everywhere: top bar instruments with dropdowns (incl. silver in CAD/oz), segment clock with sun dial, text-mode boot ending in an ASCII emblem, optional scan-line emulation (Super+Shift+D); dark only |
| v7 · PETREL GOST console | [`v7-gost-console/`](v7-gost-console/) | Slanted GOST type B as the system lettering, no Cyrillic; console-style dropdowns, boot log, framed disk-unlock panel and operator-terminal login; icons as lit display windows with a soft bloom; dark only |

![v2](v2-cockpit/previews/desktop-day.png)
![v3](v3-petrel/previews/desktop-night.jpg)
![v4](v4-caravaggio/previews/desktop.jpg)
![v5](v5-neptune/previews/system-display-warning.jpg)
![v6](v6-soviet-display/previews/top-bar-and-clock.jpg)
![v7](v7-gost-console/previews/top-bar-and-clock.jpg)

## Each version has three scripts

| Script | What it styles | Needs |
| --- | --- | --- |
| `bureau-theme.sh` | Desktop, apps, top bar, icons, sounds, terminal, VS Code | your normal user |
| `bureau-login-boot.sh` | Boot screen, login screen, lock-screen lettering | asks for your password (sudo) |
| `bureau-firefox.sh` | Firefox (and, from v3 on, the start page) | Firefox closed |

Install in that order, from a terminal inside your GNOME session, then log out and back in.
Restart once to see the boot screen.

```bash
cd ~/linux-customization/v7-gost-console   # or v6-soviet-display, v5-neptune, v4-caravaggio, v3-petrel, v2-cockpit
bash bureau-theme.sh
bash bureau-login-boot.sh
bash bureau-firefox.sh
```

Every script prints its options with `--help`.

## Switching between versions

The versions install to the same places, so remove the one you have before installing the other.
Undo with the scripts **of the version that is installed now**:

```bash
cd ~/linux-customization/v3-petrel      # the version you're leaving
bash bureau-firefox.sh --undo           # with Firefox closed
bash bureau-login-boot.sh --undo
bash bureau-theme.sh --undo
```

Then install the other version as above, and log out and back in.
Fonts stay installed after an undo: OpenGost Type B and IBM Plex for v2, v3, v5 and v6 (plus Petrel GOST Mono for v6, and Petrel GOST and Petrel GOST Mono for v7); Cormorant Garamond, Montserrat and IBM Plex for v4.

## Credits

- Wallpaper in v3: Francisco Goya, *El sueño de la razón produce monstruos*
  (Los Caprichos, plate 43, 1799). Public domain.
- Wallpaper in v4, v5, v6 and v7: Caravaggio, *David with the Head of Goliath* (c. 1607, Kunsthistorisches Museum, Vienna). Public domain.
- Lettering: [OpenGost](https://codeberg.org/nadevko/opengostfonts) (SIL Open Font License),
  downloaded at install time; IBM Plex from Fedora's packages.
- Silver price (optional): [xaus.com](https://xaus.com) public spot API.
