# v4 · ПЭТРЭЛ (Caravaggio)

Chiaroscuro and streamline moderne. Caravaggio's *David with the Head of Goliath* in warm black,
linen type, and analogue-display amber for anything live. The two-bird emblem draws itself in on
the boot screen and keeps watch from then on. Dark only; titles are English with Cyrillic beneath.

![desktop](previews/desktop.jpg)

| | |
| --- | --- |
| ![boot](previews/boot-animation.gif) | ![lock](previews/lock-and-pre-login.jpg) |
| ![firefox](previews/firefox-start-page.jpg) | ![icons](previews/icons.jpg) |

## What each script does

**`bureau-theme.sh`** (your normal user)
- Wallpaper: the painting at full height, its darkness carried across the screen, the emblem in amber with its eyes lit. Nothing else on the desktop.
- Top bar in smoked glass with amber type; the emblem at the left (click it for the overview); clock as `11:48 · ВС 13.XII`.
- Lock screen: the painting sunk into shadow, the emblem above the clock.
- Lettering: Cormorant Garamond for titles, Montserrat for the interface, IBM Plex Mono for code. All have Cyrillic and come from Fedora's own packages.
- App colours, Settings framed in gilt hairlines, enamel-badge icons with a cusped baroque frame, translucent terminal with the painting glowing through, sounds, and a matching VS Code theme.

**`bureau-login-boot.sh`** (asks for your password)
- Boot: the emblem draws itself outward from its heart in amber, the eyes flicker on, then `ПЭТРЭЛ` fades in under it. The disk passphrase prompt reads DISK PASSPHRASE with ПАРОЛЬ ДИСКА beneath.
- Pre-login clock screen (the one before you pick a user): the painting, the emblem above the clock, and type that fits (it was being cut off before).
- Login screen: dark, amber accent, 24-hour clock, the emblem as the logo.

**`bureau-firefox.sh`** (with Firefox closed)
- Dark frame with the painting glowing faintly through the tab strip, rounded tabs with an amber line on the open one, a pill-shaped address bar, and an amber focus line.
- Start page with the painting, the emblem, the time, the date in English and Russian, and six bookmarks. Edit the list at the top of `~/.local/share/petrel/start.html`.

## Install

```bash
cd ~/linux-customization/v4-caravaggio
bash bureau-theme.sh
bash bureau-login-boot.sh
bash bureau-firefox.sh
```

Log out and back in, then restart once to see the boot screen. Run `bureau-theme.sh` first: the other two use its copy of the painting.
If another version is installed, undo it with its own scripts first (see the main README).

## Credits

- Michelangelo Merisi da Caravaggio, *David with the Head of Goliath*, c. 1607, Kunsthistorisches Museum, Vienna. Public domain.
- Cormorant Garamond and Montserrat (SIL Open Font License) and IBM Plex, all from Fedora's packages.
