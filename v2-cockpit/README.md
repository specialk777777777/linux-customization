# v2 · ПЭТРЭЛ cockpit

A drafting-sheet wallpaper with a Soviet-turquoise cockpit instrument panel on the left and the
24-hour solar dial in its mount on the right. Day: drafting paper and turquoise. Night: black panel,
phosphor-mint markings, lit red. Signal red is the accent.

![day](previews/desktop-day.png)
![night](previews/desktop-night.png)
![warnings](previews/desktop-warnings.png)

## What's in it

- **Annunciator panel (табло):** twelve lamps, each lit by a real condition: on mains, low battery,
  overheating, performance fan mode, NVIDIA awake, mic live, no network, memory or disk low, reboot due,
  updates installing, Caps Lock. The master lamp **СМОТРИ ТАБЛО** is mirrored in the top bar
  (click it for details) and chimes when something turns red.
- **Gauges:** CPU load with temperature sub-dial, battery as a fuel gauge with time left, network in/out on
  twin needles, memory/swap/disk tapes.
- **Radio:** a valve-radio tuning scale shows whatever is playing (VLC, Firefox, any MPRIS player).
- Silver spot price on a chart recorder, moon phase, running operations, a data plate with model, kernel and BIOS.
- Once per login: a lamp test and a pre-flight check notification.
- Day/Night follows sunrise and sunset; a manual switch holds until the next one.
- Enamel-badge app icons, case-file folders, GOST lettering, a synthesized sound theme
  ([sampler](previews/sounds-sampler.wav)), terminal prompt and VS Code themes.
- Boot screen: a gauge whose needle sweeps with boot progress.

## Install

```bash
bash bureau-theme.sh            # then log out and back in
bash bureau-login-boot.sh       # boot and login screens (asks for your password)
bash bureau-firefox.sh          # with Firefox closed
```

Useful options for `bureau-theme.sh` (see `--help` for all): `--lat 49.28 --lon -123.12`,
`--no-panel`, `--no-silver`, `--currency USD`, `--no-auto-daynight`, `--no-sounds`,
`--no-caution-lamp`, `--no-caution-sound`, `--no-preflight`, `--undo`.
