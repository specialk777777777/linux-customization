# v3 · PETREL

Goya's *The sleep of reason produces monsters* across the full screen, a petrol-green console on the right
with bone markings and amber for every live reading, and the PETREL insignia (triangle, crescent sail,
speed line) carried through boot, login, lock screen, top bar, icons, Settings and Firefox.
Day shows the etching as printed; night tints it petrol.

![night](previews/desktop-night.jpg)
![day](previews/desktop-day.jpg)
![console hidden](previews/desktop-console-hidden.jpg)

## What's in it

- **Console** (right side), every lamp and needle a real reading: insignia header with model, kernel and BIOS;
  the 24-hour solar dial; twelve annunciator lamps with the master lamp **СМОТРИ ТАБЛО** (mirrored in the top bar);
  CPU, battery, network and memory gauges; a radio tuning scale for whatever is playing; silver on a chart
  recorder; moon phase; running operations.
- **Show or hide the console:** press **Super+Shift+C**, or use the switch in the insignia's menu at the left of
  the top bar. The choice is remembered. Warnings still reach the top-bar lamp while it's hidden.
- **Boot:** the insignia assembles itself (triangle traces from its apex, the crescent rises, the hull streaks out,
  PETREL sets in) above an amber progress line. [Preview](previews/boot-animation.gif)
- **Lock screen:** the night Goya with the insignia's crescent; the clock sits inside its triangle.
  [Preview](previews/lock-screen.jpg)
- **Login screen:** the same picture with the full insignia.
- **Firefox:** a PETREL start page with slow orbits, the time and six bookmarks (edit them at the top of
  `~/.local/share/petrel/start.html`). [Preview](previews/firefox-start-page.png)
- **Icons:** enamel badges framed by the triangle, in petrol, bone and amber. [Preview](previews/icons.png)
- **Settings and other preferences pages:** framed lists with a small amber gusset, triangle index marks on group
  titles, and a faint triangle behind each page.
- GOST lettering, amber focus line on the active window, sound theme ([sampler](previews/sounds-sampler.wav)),
  terminal prompt and VS Code themes in the same palette.

## Install

```bash
bash bureau-theme.sh            # then log out and back in
bash bureau-login-boot.sh       # boot and login screens (asks for your password); run after bureau-theme.sh
bash bureau-firefox.sh          # with Firefox closed
```

Useful options for `bureau-theme.sh` (see `--help` for all): `--console-hidden` (start with the full Goya),
`--lat 49.28 --lon -123.12`, `--no-panel`, `--no-silver`, `--no-topbar-mark`, `--no-lock-art`,
`--no-auto-daynight`, `--no-sounds`, `--no-caution-sound`, `--no-preflight`, `--undo`.
`bureau-firefox.sh --no-start-page` keeps your own home page.
