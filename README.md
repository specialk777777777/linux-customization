# linux-customization

Desktop themes for Fedora Workstation (GNOME) on an ASUS ROG Strix G531GT.
Each version is a separate, self-contained set of scripts: nothing is shared
between the folders, and any version can be installed or removed on its own.

| Version | Folder | Look |
| --- | --- | --- |
| v2 · ПЭТРЭЛ cockpit | [`v2-cockpit/`](v2-cockpit/) | Drafting-paper wallpaper, Soviet-turquoise instrument panel on the left, 24-hour solar dial on the right |
| v3 · PETREL | [`v3-petrel/`](v3-petrel/) | Goya across the full screen, petrol-green console with amber readings, the PETREL insignia throughout |

![v2](v2-cockpit/previews/desktop-day.png)
![v3](v3-petrel/previews/desktop-night.jpg)

## Design language

[`design-language/`](design-language/) holds PETREL as a design language for the apps too
(SketchCAD, Relief Studio, TubeCam, the Burnout log): the colours, type, marks and parts, plus
`petrel_qt.py` for Qt apps and `petrel.css` for web pages.

## Each version has three scripts

| Script | What it styles | Needs |
| --- | --- | --- |
| `bureau-theme.sh` | Desktop, apps, top bar, icons, sounds, terminal, VS Code | your normal user |
| `bureau-login-boot.sh` | Boot screen, login screen, lock-screen lettering | asks for your password (sudo) |
| `bureau-firefox.sh` | Firefox (and, in v3, the start page) | Firefox closed |

Install in that order, from a terminal inside your GNOME session, then log out and back in.
Restart once to see the boot screen.

```bash
cd ~/linux-customization/v3-petrel      # or v2-cockpit
bash bureau-theme.sh
bash bureau-login-boot.sh
bash bureau-firefox.sh
```

Every script prints its options with `--help`.

## Switching between versions

The two versions install to the same places, so remove the one you have before installing the other.
Undo with the scripts **of the version that is installed now**:

```bash
cd ~/linux-customization/v3-petrel      # the version you're leaving
bash bureau-firefox.sh --undo           # with Firefox closed
bash bureau-login-boot.sh --undo
bash bureau-theme.sh --undo
```

Then install the other version as above, and log out and back in.
The fonts (OpenGost Type B, IBM Plex) stay installed; both versions use them.

## Credits

- Wallpaper in v3: Francisco Goya, *El sueño de la razón produce monstruos*
  (Los Caprichos, plate 43, 1799). Public domain.
- Lettering: [OpenGost](https://codeberg.org/nadevko/opengostfonts) (SIL Open Font License),
  downloaded at install time; IBM Plex from Fedora's packages.
- Silver price (optional): [xaus.com](https://xaus.com) public spot API.
