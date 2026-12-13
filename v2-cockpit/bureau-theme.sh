#!/usr/bin/env bash
# =============================================================================
#  bureau-theme.sh  (v2, "ПЭТРЭЛ")  -  desktop theme for Fedora / GNOME
#
#  One palette in two modes, switching with GNOME's light/dark toggle:
#    Day    drafting paper and ink, Soviet-turquoise top bar, signal-red actions
#    Night  control room: deep green-black, phosphor-mint readouts, lit red actions
#
#  What it sets up:
#    - GOST 2.304 drafting lettering (OpenGost Type B) as the interface font;
#      IBM Plex Mono for the terminal and code (they need a fixed-width font)
#    - app colors (Files, Settings, Text Editor...), top bar, menus, quick settings
#    - a live 24-hour solar dial on the desktop: real time, today's sunrise, sunset
#      and twilight for your location, Russian date window (extension "Petrel dial")
#    - a cockpit instrument panel beside it, every lamp and needle a real reading:
#        annunciator lamps (табло) for low battery, overheating, NVIDIA awake, no network,
#        memory/disk low, reboot due, updates running, mic live, Caps Lock... with a
#        master lamp СМОТРИ ТАБЛО that is mirrored in the top bar (click it for details)
#        gauges: CPU load and temperature, battery as a fuel gauge with time left,
#        network in/out on twin needles, memory/swap/disk tapes
#        a valve-radio tuning scale showing what's playing (VLC, Firefox, any player)
#        silver spot price on a chart recorder, moon phase, running operations,
#        and a data plate with your model, kernel and BIOS
#    - once per login: a lamp test and a pre-flight check notification
#    - matching enamel-badge app icons, case-file folders and file-type icons (icon theme "Petrel")
#    - shared details in GNOME apps (sidebar index bar, squared tabs), a terminal prompt,
#      and VS Code themes with matching file icons
#    - Day/Night that follows the sun: switches at your local sunrise and sunset
#    - a focus lamp (red line under the active window's title bar), styled overview,
#      dock and notifications
#    - an original synthesized sound theme and a short login tone
#    - top bar clock as  11:48 · СБ 12.XII
#    - instrument-panel wallpapers (day/night), terminal colors, VS Code themes
#
#  Usage:  bash bureau-theme.sh                      install / update
#          bash bureau-theme.sh --lat 49.28 --lon -123.12   location for sunrise/sunset
#          bash bureau-theme.sh --no-seconds         dial without the running seconds bead
#          bash bureau-theme.sh --no-dial            no desktop dial or panel
#          bash bureau-theme.sh --no-panel           dial only, no instrument panel
#          bash bureau-theme.sh --no-silver          panel without the silver price (no internet use)
#          bash bureau-theme.sh --currency USD       silver price currency (default CAD)
#          bash bureau-theme.sh --no-caution-lamp    no СМОТРИ ТАБЛО lamp in the top bar
#          bash bureau-theme.sh --no-caution-sound   no chime when a red lamp comes on
#          bash bureau-theme.sh --no-preflight       no lamp test or pre-flight notice at login
#          bash bureau-theme.sh --no-icons           keep the standard app icons
#          bash bureau-theme.sh --no-auto-daynight   switch Day/Night yourself instead of at sunrise/sunset
#          bash bureau-theme.sh --no-sounds          keep GNOME's sounds (also turns off the login tone)
#          bash bureau-theme.sh --no-startup-sound   Petrel sounds, but no login tone
#          bash bureau-theme.sh --no-clock           keep GNOME's top bar clock format
#          bash bureau-theme.sh --undo               back to GNOME defaults
#  Log out and back in once after installing so GNOME loads the extensions.
# =============================================================================
set -Eeuo pipefail

MODE=install; WANT_CLOCK=1; WANT_DIAL=1; SECONDS_BEAD=true; WANT_PANEL=true; WANT_SILVER=true; CURRENCY=CAD; WANT_ICONS=1
AUTO_DAYNIGHT=true; WANT_SOUNDS=1; WANT_STARTUP_SOUND=1; CAUTION_LAMP=true; CAUTION_SOUND=true; PREFLIGHT=true
LAT="49.28"; LON="-123.12"   # Vancouver; change with --lat / --lon
while (( $# )); do
  case "$1" in
    --undo) MODE=undo ;;
    --no-clock) WANT_CLOCK=0 ;;
    --no-dial) WANT_DIAL=0 ;;
    --no-seconds) SECONDS_BEAD=false ;;
    --lat) shift; LAT="${1:-}" ;;
    --lon) shift; LON="${1:-}" ;;
    --no-panel) WANT_PANEL=false ;;
    --no-silver) WANT_SILVER=false ;;
    --currency) shift; CURRENCY="${1:-CAD}" ;;
    --no-icons) WANT_ICONS=0 ;;
    --no-auto-daynight) AUTO_DAYNIGHT=false ;;
    --no-caution-lamp) CAUTION_LAMP=false ;;
    --no-caution-sound) CAUTION_SOUND=false ;;
    --no-preflight) PREFLIGHT=false ;;
    --no-sounds) WANT_SOUNDS=0; WANT_STARTUP_SOUND=0 ;;
    --no-startup-sound) WANT_STARTUP_SOUND=0 ;;
    -h|--help) sed -n '2,/^# ====/p' "$0"; exit 0 ;;
    *) echo "Unknown option: $1 (try --help)"; exit 1 ;;
  esac
  shift
done
[[ "$LAT" =~ ^-?[0-9]+(\.[0-9]+)?$ && "$LON" =~ ^-?[0-9]+(\.[0-9]+)?$ ]] || { echo "--lat and --lon need numbers, e.g. --lat 49.28 --lon -123.12"; exit 1; }
[[ "$CURRENCY" =~ ^[A-Za-z]{3}$ ]] || { echo "--currency needs a 3-letter code, e.g. CAD"; exit 1; }
CURRENCY="${CURRENCY^^}"

c_step=$'\e[1;36m'; c_ok=$'\e[32m'; c_warn=$'\e[33m'; c_bad=$'\e[31m'; c_off=$'\e[0m'
step() { echo; echo "${c_step}==> $*${c_off}"; }
ok()   { echo "    ${c_ok}[ok]${c_off} $*"; }
warn() { echo "    ${c_warn}[!]${c_off}  $*"; }
bad()  { echo "    ${c_bad}[X]${c_off}  $*"; }
trap 'bad "Stopped at line $LINENO: $BASH_COMMAND"' ERR

[[ $EUID -ne 0 ]] || { bad "Run as your normal user, not with sudo."; exit 1; }
[[ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]] || { bad "Run this from a terminal inside your GNOME session."; exit 1; }
[[ -n "${HOME:-}" && -d "$HOME" ]] || { bad "HOME is not set."; exit 1; }

DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
CONF="${XDG_CONFIG_HOME:-$HOME/.config}"
THEMES="$HOME/.themes"
EXT_DIR="$DATA/gnome-shell/extensions"
WALL_DIR="$DATA/backgrounds/bureau"
USER_THEME_UUID="user-theme@gnome-shell-extensions.gcampax.github.com"
CLOCK_UUID="bureau-clock@kell.local"
DIAL_UUID="petrel-dial@kell.local"
ICON_DIR="$DATA/icons/Petrel"
SOUND_DIR="$DATA/sounds/Petrel"
STAMP="$(date +%Y%m%d-%H%M%S)"
MARK="bureau-theme.sh"

ext_list() {  # ext_list add|remove <uuid>  (edits GNOME's enabled list; works before the shell has loaded it)
  python3 - "$1" "$2" <<'PY'
import ast, subprocess, sys
op, uuid = sys.argv[1], sys.argv[2]
raw = subprocess.run(["gsettings", "get", "org.gnome.shell", "enabled-extensions"],
                     capture_output=True, text=True).stdout.strip().replace("@as ", "")
cur = ast.literal_eval(raw) if raw else []
if op == "add" and uuid not in cur:
    cur.append(uuid)
if op == "remove":
    cur = [u for u in cur if u != uuid]
subprocess.run(["gsettings", "set", "org.gnome.shell", "enabled-extensions", str(cur)], check=True)
PY
}

backup_if_foreign() {
  local f="$1"
  if [[ -f "$f" ]] && ! grep -qF "$MARK" "$f"; then
    cp "$f" "$f.before-bureau-$STAMP"
    warn "Saved your existing ${f/#$HOME/\~} as ${f##*/}.before-bureau-$STAMP"
  fi
}

remove_dir() {   # only ever deletes this script's own folders
  local d="$1"
  case "$d" in
    "$HOME"/.themes/Bureau-*|"$HOME"/.local/share/gnome-shell/extensions/bureau-clock@*|"$HOME"/.local/share/gnome-shell/extensions/petrel-dial@*|"$HOME"/.local/share/backgrounds/bureau|"$HOME"/.local/share/icons/Petrel|"$HOME"/.local/share/sounds/Petrel|"$HOME"/.cache/petrel-panel) ;;
    *) warn "Not removing unexpected path: $d"; return 0 ;;
  esac
  if [[ -d "$d" ]]; then rm -r -- "$d"; fi
}

# GOST 2.304 drafting lettering (OpenGost, SIL Open Font License)
install_gost() {
  if grep -qi "opengost" <<<"$(fc-list : family)"; then ok "GOST 2.304 font (OpenGost) already installed"; return 0; fi
  local url="https://codeberg.org/nadevko/opengostfonts/releases/download/v0.4.0/OpenGostFonts-0.4.0.zip"
  local dest="$HOME/.local/share/fonts/opengost"
  local tmp; tmp="$(mktemp -d)"
  if curl -fsSL --max-time 90 -o "$tmp/og.zip" "$url"; then
    mkdir -p "$dest"
    python3 - "$tmp/og.zip" "$dest" <<'PY'
import os, sys, zipfile
z = zipfile.ZipFile(sys.argv[1]); dest = sys.argv[2]
fonts = [n for n in z.namelist() if n.lower().endswith((".ttf", ".otf"))]
pick = [n for n in fonts if n.lower().endswith(".ttf")] or fonts
pick = [n for n in pick if "ostroke" not in n.lower()] or pick
for n in pick:
    base = os.path.basename(n)
    if base and not base.startswith("."):
        with z.open(n) as src, open(os.path.join(dest, base), "wb") as out:
            out.write(src.read())
PY
    fc-cache -f "$dest" >/dev/null 2>&1 || true
  fi
  rm -r -- "${tmp:?}"
  if grep -qi "opengost" <<<"$(fc-list : family)"; then ok "GOST 2.304 font installed (OpenGost)"; else warn "Couldn't download the GOST font - falling back to IBM Plex. Re-run later to retry."; fi
}

# ============================================================================= undo
if [[ "$MODE" == undo ]]; then
  step "Removing the theme"
  for k in font-name document-font-name monospace-font-name accent-color; do gsettings reset org.gnome.desktop.interface "$k"; done
  gsettings reset org.gnome.desktop.wm.preferences titlebar-font 2>/dev/null || true
  for k in picture-uri picture-uri-dark picture-options primary-color; do gsettings reset org.gnome.desktop.background "$k"; done
  gsettings reset org.gnome.shell.extensions.user-theme name 2>/dev/null || true
  ext_list remove "$CLOCK_UUID"
  ext_list remove "$DIAL_UUID"
  systemctl --user disable --now bureau-mode.service >/dev/null 2>&1 || true
  rm -f -- "$CONF/systemd/user/bureau-mode.service" "$HOME/.local/bin/bureau-mode"
  if [[ -f "$CONF/gtk-4.0/gtk.css" ]] && grep -qF "$MARK" "$CONF/gtk-4.0/gtk.css"; then rm -f -- "$CONF/gtk-4.0/gtk.css"; fi
  remove_dir "$THEMES/Bureau-Day"
  remove_dir "$THEMES/Bureau-Night"
  remove_dir "$EXT_DIR/$CLOCK_UUID"
  remove_dir "$EXT_DIR/$DIAL_UUID"
  remove_dir "$WALL_DIR"
  remove_dir "$ICON_DIR"
  remove_dir "$SOUND_DIR"
  gsettings reset org.gnome.desktop.sound theme-name
  systemctl --user disable bureau-chime.service >/dev/null 2>&1 || true
  rm -f -- "$CONF/systemd/user/bureau-chime.service" "$HOME/.local/bin/petrel-chime"
  remove_dir "$HOME/.cache/petrel-panel"
  gsettings reset org.gnome.desktop.interface icon-theme
  uuid="$(gsettings get org.gnome.Ptyxis default-profile-uuid 2>/dev/null | tr -d "'" || true)"
  if [[ -n "$uuid" ]]; then gsettings reset "org.gnome.Ptyxis.Profile:/org/gnome/Ptyxis/Profiles/$uuid/" palette-id 2>/dev/null || true; fi
  rm -f -- "$DATA/org.gnome.Ptyxis/palettes/bureau.palette" "$HOME/.bashrc.d/petrel-prompt.sh"
  if [[ -f "$HOME/.bashrc" ]] && grep -qF ">>> $MARK" "$HOME/.bashrc"; then
    python3 - "$HOME/.bashrc" "$MARK" <<'PY'
import re, sys
p, m = sys.argv[1], sys.argv[2]
s = open(p).read()
s = re.sub(r"\n?# >>> " + re.escape(m) + r".*?# <<< " + re.escape(m) + r"\n?", "\n", s, flags=re.S)
open(p, "w").write(s)
PY
  fi
  gsettings reset org.gnome.Ptyxis cursor-shape 2>/dev/null || true
  if command -v code >/dev/null; then code --uninstall-extension kell.bureau-theme >/dev/null 2>&1 || true; fi
  ok "Back to GNOME defaults (installed fonts are left in place)."
  echo "    Log out and back in to finish."
  exit 0
fi

# ============================================================================= install
step "1. Fonts and helper packages"
sudo dnf install -y --skip-unavailable ibm-plex-sans-fonts ibm-plex-mono-fonts \
  gnome-shell-extension-user-theme gnome-extensions-app librsvg2-tools >/dev/null
fc-cache -f >/dev/null 2>&1 || true
install_gost
GOST_FAMILY="$(fc-list : family | tr ',' '\n' | sed 's/:.*//; s/^ *//' | grep -i '^OpenGost Type B' | sort | head -n1 || true)"
if [[ -z "$GOST_FAMILY" ]]; then GOST_FAMILY="IBM Plex Sans"; fi
HAVE_PLEX_MONO=0
if grep -q "IBM Plex Mono" <<<"$(fc-list)"; then HAVE_PLEX_MONO=1; fi
ok "Interface lettering: $GOST_FAMILY"

step "2. Interface fonts and accent"
gsettings set org.gnome.desktop.interface font-name "$GOST_FAMILY 11"
gsettings set org.gnome.desktop.interface document-font-name "$GOST_FAMILY 11"
gsettings set org.gnome.desktop.wm.preferences titlebar-font "$GOST_FAMILY 11" 2>/dev/null || true
if (( HAVE_PLEX_MONO )); then gsettings set org.gnome.desktop.interface monospace-font-name 'IBM Plex Mono 11'; fi
gsettings set org.gnome.desktop.interface accent-color 'red' 2>/dev/null || true
ok "Interface and documents: $GOST_FAMILY 11 · terminal and code: IBM Plex Mono 11"

# ----------------------------------------------------------------------------- app colors
step "3. App colors"
mkdir -p "$CONF/gtk-4.0"
backup_if_foreign "$CONF/gtk-4.0/gtk.css"
cat > "$CONF/gtk-4.0/gtk.css" <<'CSS'
/* bureau-theme.sh v2 */
/* Day: drafting paper and ink, turquoise, signal red */
:root {
  --accent-bg-color: #C4352B; --accent-fg-color: #F4EFE2; --accent-color: #B02E25;
  --destructive-bg-color: #9E2620; --destructive-fg-color: #F4EFE2; --destructive-color: #9E2620;
  --success-bg-color: #2E5A51; --success-fg-color: #F4EFE2; --success-color: #2E5A51;
  --warning-bg-color: #D89B3A; --warning-fg-color: #1C2220; --warning-color: #8A5F14;
  --error-bg-color: #9E2620; --error-fg-color: #F4EFE2; --error-color: #9E2620;
  --window-bg-color: #E9E2D0; --window-fg-color: #1C2220;
  --view-bg-color: #F4EFE2; --view-fg-color: #1C2220;
  --headerbar-bg-color: #DDD5BF; --headerbar-fg-color: #1C2220; --headerbar-backdrop-color: #E9E2D0;
  --headerbar-shade-color: rgb(28 34 32 / 0.12); --headerbar-darker-shade-color: rgb(28 34 32 / 0.20);
  --sidebar-bg-color: #E1D9C4; --sidebar-fg-color: #1C2220; --sidebar-backdrop-color: #E6DFCB;
  --sidebar-shade-color: rgb(28 34 32 / 0.08); --sidebar-border-color: rgb(46 90 81 / 0.22);
  --secondary-sidebar-bg-color: #E5DECA; --secondary-sidebar-fg-color: #1C2220; --secondary-sidebar-backdrop-color: #E9E2D0;
  --card-bg-color: #F8F4EA; --card-fg-color: #1C2220; --card-shade-color: rgb(28 34 32 / 0.08);
  --dialog-bg-color: #F1EBDE; --dialog-fg-color: #1C2220;
  --popover-bg-color: #F8F4EA; --popover-fg-color: #1C2220; --popover-shade-color: rgb(28 34 32 / 0.14);
  --thumbnail-bg-color: #F8F4EA; --thumbnail-fg-color: #1C2220;
  --shade-color: rgb(28 34 32 / 0.07); --scrollbar-outline-color: #F4EFE2;
}
/* Night: control room, phosphor mint, lit red */
@media (prefers-color-scheme: dark) {
  :root {
    --accent-bg-color: #E25A43; --accent-fg-color: #141A18; --accent-color: #F07A62;
    --destructive-bg-color: #C4352B; --destructive-fg-color: #F4EFE2; --destructive-color: #F07A62;
    --success-bg-color: #5E9585; --success-fg-color: #0F1413; --success-color: #7FE6C4;
    --warning-bg-color: #D89B3A; --warning-fg-color: #141A18; --warning-color: #E8B45A;
    --error-bg-color: #C4352B; --error-fg-color: #F4EFE2; --error-color: #F07A62;
    --window-bg-color: #141A18; --window-fg-color: #DDE6DF;
    --view-bg-color: #18201D; --view-fg-color: #DDE6DF;
    --headerbar-bg-color: #0F1413; --headerbar-fg-color: #DDE6DF; --headerbar-backdrop-color: #141A18;
    --headerbar-shade-color: rgb(0 0 0 / 0.40); --headerbar-darker-shade-color: rgb(0 0 0 / 0.55);
    --sidebar-bg-color: #16201D; --sidebar-fg-color: #DDE6DF; --sidebar-backdrop-color: #141A18;
    --sidebar-shade-color: rgb(0 0 0 / 0.25); --sidebar-border-color: rgb(94 149 133 / 0.22);
    --secondary-sidebar-bg-color: #192320; --secondary-sidebar-fg-color: #DDE6DF; --secondary-sidebar-backdrop-color: #16201D;
    --card-bg-color: #1D2622; --card-fg-color: #DDE6DF; --card-shade-color: rgb(0 0 0 / 0.36);
    --dialog-bg-color: #1A2320; --dialog-fg-color: #DDE6DF;
    --popover-bg-color: #1D2622; --popover-fg-color: #DDE6DF; --popover-shade-color: rgb(0 0 0 / 0.40);
    --thumbnail-bg-color: #1D2622; --thumbnail-fg-color: #DDE6DF;
    --shade-color: rgb(0 0 0 / 0.30); --scrollbar-outline-color: rgb(0 0 0 / 0.5);
  }
}

/* Shared details (Files, Terminal, Settings...): the same marks as the rest of the theme */
/* red index bar on the selected sidebar row */
.navigation-sidebar > row:selected, .navigation-sidebar row:selected { box-shadow: inset 3px 0 0 var(--accent-bg-color); }
/* squared tabs with a red line across the open one */
tabbar tab { border-radius: 3px; }
tabbar tab:selected { box-shadow: inset 0 3px 0 var(--accent-bg-color); }
/* slightly squarer controls and cards */
button:not(.circular):not(.pill):not(.titlebutton), entry, spinbutton, dropdown > button, combobox > box > button { border-radius: 4px; }
.card, list.boxed-list, .boxed-list { border-radius: 6px; }
/* focus lamp: the window you're working in gets a lit red line under its title bar */
window:not(:backdrop) headerbar { box-shadow: inset 0 -2px 0 var(--accent-bg-color); }
CSS
ok "Colors written to ~/.config/gtk-4.0/gtk.css (apps pick them up when reopened)"

# ----------------------------------------------------------------------------- top bar
step "4. Top bar and menus"
mkdir -p "$THEMES/Bureau-Day/gnome-shell" "$THEMES/Bureau-Night/gnome-shell"
write_shell_theme() {   # write_shell_theme <dir> <light|dark>
  local dir="$1" base="$2" lock=""
  if [[ -f "$dir/lockscreen.css" ]]; then lock='@import url("lockscreen.css");'; fi
  {
    echo "/* bureau-theme.sh v2 - deliberately small, so GNOME updates can't break much */"
    echo "@import url(\"resource:///org/gnome/shell/theme/gnome-shell-$base.css\");"
    [[ -n "$lock" ]] && echo "$lock"
    echo "stage { font-family: \"$GOST_FAMILY\", \"IBM Plex Sans\", sans-serif; }"
    echo "#panel .clock { letter-spacing: 2px; }"
    echo "#panel:overview { background-color: transparent; }"
    # notifications as teletype strips, squared dock and tiles, a red bar for running apps
    echo ".message { border-radius: 4px; }"
    echo ".message-title { font-family: \"$GOST_FAMILY\", sans-serif; letter-spacing: 1px; }"
    echo "#dash .dash-background { border-radius: 6px; }"
    echo ".overview-tile, .app-well-app .overview-icon, .grid-search-result .overview-icon { border-radius: 6px; }"
    echo ".app-grid-running-dot, .app-well-app-running-dot { width: 14px; height: 3px; border-radius: 0; }"
    echo ".search-entry { border-radius: 4px; }"
    if [[ "$base" == light ]]; then
      cat <<'CSS'
#panel { background-color: #2E5A51; }
#panel .panel-button { color: #E9E2D0; }
.quick-toggle:checked, .quick-toggle-menu-button:checked { background-color: #C4352B; color: #F4EFE2; }
.quick-toggle:checked:hover, .quick-toggle-menu-button:checked:hover { background-color: #D24A3B; }
.slider { -barlevel-active-background-color: #C4352B; }
.popup-menu-content, .quick-settings { background-color: #F4EFE2; }
.message { box-shadow: inset 3px 0 0 #C4352B; }
.app-grid-running-dot, .app-well-app-running-dot { background-color: #C4352B; }
#overviewGroup { background-color: #17302B; }
#dash .dash-background { background-color: rgba(233, 226, 208, 0.10); }
CSS
    else
      cat <<'CSS'
#panel { background-color: #0F1413; }
#panel .panel-button { color: #7FE6C4; }
.quick-toggle:checked, .quick-toggle-menu-button:checked { background-color: #E25A43; color: #141A18; }
.quick-toggle:checked:hover, .quick-toggle-menu-button:checked:hover { background-color: #F07A62; }
.slider { -barlevel-active-background-color: #E25A43; }
.popup-menu-content, .quick-settings { background-color: #1D2622; }
.message { box-shadow: inset 3px 0 0 #E25A43; }
.app-grid-running-dot, .app-well-app-running-dot { background-color: #E25A43; }
#overviewGroup { background-color: #0B100E; }
#dash .dash-background { background-color: rgba(127, 230, 196, 0.07); }
CSS
    fi
  } > "$dir/gnome-shell.css"
}
write_shell_theme "$THEMES/Bureau-Day/gnome-shell" light
write_shell_theme "$THEMES/Bureau-Night/gnome-shell" dark
ext_list add "$USER_THEME_UUID"
gsettings set org.gnome.shell disable-user-extensions false

mkdir -p "$HOME/.local/bin" "$CONF/systemd/user"
cat > "$HOME/.local/bin/bureau-mode" <<'SH'
#!/usr/bin/env bash
# bureau-theme.sh - keeps the top bar theme in step with GNOME's light/dark style
apply() {
  case "$(gsettings get org.gnome.desktop.interface color-scheme)" in
    *dark*) t=Bureau-Night ;;
    *)      t=Bureau-Day ;;
  esac
  gsettings set org.gnome.shell.extensions.user-theme name "$t" 2>/dev/null || true
}
apply
gsettings monitor org.gnome.desktop.interface color-scheme | while read -r _; do apply; done
SH
chmod +x "$HOME/.local/bin/bureau-mode"
cat > "$CONF/systemd/user/bureau-mode.service" <<'UNIT'
[Unit]
Description=Bureau theme: follow GNOME light/dark style
PartOf=graphical-session.target
After=graphical-session.target

[Service]
ExecStart=%h/.local/bin/bureau-mode
Restart=on-failure

[Install]
WantedBy=graphical-session.target
UNIT
systemctl --user daemon-reload
systemctl --user enable --now bureau-mode.service >/dev/null 2>&1 || warn "The light/dark follower starts at your next login"
systemctl --user restart bureau-mode.service >/dev/null 2>&1 || true
ok "Turquoise / phosphor top bar; follows light and dark automatically"

# ----------------------------------------------------------------------------- top bar clock
if (( WANT_CLOCK )); then
  step "5. Top bar clock (11:48 · СБ 12.XII)"
  mkdir -p "$EXT_DIR/$CLOCK_UUID"
  cat > "$EXT_DIR/$CLOCK_UUID/metadata.json" <<'JSON'
{
  "uuid": "bureau-clock@kell.local",
  "name": "Bureau clock",
  "description": "Shows the top bar clock as 11:48 · СБ 12.XII. Turning it off restores GNOME's clock.",
  "shell-version": ["45", "46", "47", "48", "49", "50", "51", "52"]
}
JSON
  cat > "$EXT_DIR/$CLOCK_UUID/extension.js" <<'JS'
// bureau-theme.sh - rewrites the top bar clock text. If GNOME's internals ever
// change shape it does nothing, so the worst case is the normal clock.
import GLib from 'gi://GLib';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

const MONTHS = ['I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X', 'XI', 'XII'];
const WEEKDAYS = ['ВС', 'ПН', 'ВТ', 'СР', 'ЧТ', 'ПТ', 'СБ'];

export default class BureauClock extends Extension {
    enable() {
        const dm = Main.panel.statusArea?.dateMenu;
        if (!dm || !dm._clock || !dm._clockDisplay)
            return;
        this._dm = dm;
        this._id = dm._clock.connect('notify::clock', () => this._update());
        this._update();
    }

    _update() {
        try {
            const now = GLib.DateTime.new_now_local();
            const wd = WEEKDAYS[now.get_day_of_week() % 7];
            this._dm._clockDisplay.set_text(
                `${now.format('%H:%M')}  ·  ${wd} ${now.get_day_of_month()}.${MONTHS[now.get_month() - 1]}`);
        } catch (e) {
            console.warn(`Bureau clock: ${e}`);
        }
    }

    disable() {
        if (this._dm) {
            if (this._id)
                this._dm._clock.disconnect(this._id);
            this._dm._clockDisplay.set_text(this._dm._clock.clock);
        }
        this._dm = null;
        this._id = 0;
    }
}
JS
  ext_list add "$CLOCK_UUID"
  ok "Installed"
else
  ext_list remove "$CLOCK_UUID"
fi

# ----------------------------------------------------------------------------- desktop dial
if (( WANT_DIAL )); then
  step "6. Desktop solar dial and instrument panel"
  mkdir -p "$EXT_DIR/$DIAL_UUID"
  cat > "$EXT_DIR/$DIAL_UUID/metadata.json" <<'JSON'
{
  "uuid": "petrel-dial@kell.local",
  "name": "Petrel dial and panel",
  "description": "A working 24-hour solar clock and a cockpit-style instrument panel of live system readouts drawn on the desktop, with a master caution lamp in the top bar.",
  "shell-version": ["45", "46", "47", "48", "49", "50", "51", "52"]
}
JSON
  cat > "$EXT_DIR/$DIAL_UUID/dial.js" <<'JS'
// Petrel solar dial - drawing and sun maths (no GNOME imports, so it can be tested on its own).
// Part of bureau-theme.sh.

// ---------------------------------------------------------------- sun times
// Sunrise / sunset / civil twilight for a date and place, in local hours (0-24).
// Algorithm after Vladimir Agafonkin's SunCalc (BSD-2-Clause), itself based on
// the formulas at aa.quae.nl. Returns null fields when the sun doesn't rise/set.
const RAD = Math.PI / 180;
const DAY_MS = 86400000, J1970 = 2440588, J2000 = 2451545, J0 = 0.0009;
const E = RAD * 23.4397;

const toDays = d => d.valueOf() / DAY_MS - 0.5 + J1970 - J2000;
const fromJulian = j => new Date((j + 0.5 - J1970) * DAY_MS);
const meanAnomaly = d => RAD * (357.5291 + 0.98560028 * d);
const eclipticLongitude = M =>
    M + RAD * (1.9148 * Math.sin(M) + 0.02 * Math.sin(2 * M) + 0.0003 * Math.sin(3 * M)) + RAD * 102.9372 + Math.PI;
const declination = l => Math.asin(Math.sin(E) * Math.sin(l));
const julianCycle = (d, lw) => Math.round(d - J0 - lw / (2 * Math.PI));
const approxTransit = (Ht, lw, n) => J0 + (Ht + lw) / (2 * Math.PI) + n;
const transitJ = (ds, M, L) => J2000 + ds + 0.0053 * Math.sin(M) - 0.0069 * Math.sin(2 * L);
const hourAngle = (h, phi, d) => Math.acos((Math.sin(h) - Math.sin(phi) * Math.sin(d)) / (Math.cos(phi) * Math.cos(d)));

function localHours(date) {
    return date.getHours() + date.getMinutes() / 60 + date.getSeconds() / 3600;
}

export function sunTimes(date, lat, lon) {
    const noonish = new Date(date.getFullYear(), date.getMonth(), date.getDate(), 12, 0, 0);
    const lw = RAD * -lon, phi = RAD * lat;
    const d = toDays(noonish);
    const n = julianCycle(d, lw);
    const ds = approxTransit(0, lw, n);
    const M = meanAnomaly(ds);
    const L = eclipticLongitude(M);
    const dec = declination(L);
    const Jnoon = transitJ(ds, M, L);
    const pair = deg => {
        const w = hourAngle(deg * RAD, phi, dec);
        if (Number.isNaN(w))
            return [null, null];
        const Jset = transitJ(approxTransit(w, lw, n), M, L);
        const Jrise = Jnoon - (Jset - Jnoon);
        return [localHours(fromJulian(Jrise)), localHours(fromJulian(Jset))];
    };
    const [rise, set] = pair(-0.833);
    const [dawn, dusk] = pair(-6);
    // Polar day/night: tell which, from the sun's noon altitude
    const noonAlt = Math.asin(Math.sin(phi) * Math.sin(dec) + Math.cos(phi) * Math.cos(dec)) / RAD;
    return {rise, set, dawn, dusk, polarDay: rise === null && noonAlt > 0, noon: localHours(fromJulian(Jnoon))};
}

// ---------------------------------------------------------------- palettes
export const hex = (h, a = 1) => [parseInt(h.slice(1, 3), 16) / 255, parseInt(h.slice(3, 5), 16) / 255, parseInt(h.slice(5, 7), 16) / 255, a];

export const PALETTES = {
    night: {
        face: hex('#18201D', 0.96), bezel: hex('#2E3B36'), rim: hex('#0F1413'), ringLine: hex('#22302B'),
        nightArc: hex('#24453F'), twilight: hex('#7A6431'), day: hex('#D89B3A'),
        tick: hex('#8FB3A6'), tickMinor: hex('#4C6A60'), numeral: hex('#DDE6DF'), numeralMinor: hex('#7E9A90'),
        hand: hex('#DDE6DF'), hour: hex('#E25A43'), seconds: hex('#7FE6C4'),
        window: hex('#0B100E'), readout: hex('#7FE6C4'), label: hex('#5E9585'), labelStrong: hex('#8FB3A6'),
        caption: hex('#5E9585'), captionStrong: hex('#8FB3A6'),
    },
    day: {
        face: hex('#F4EFE2', 0.97), bezel: hex('#2E5A51'), rim: hex('#3A4542'), ringLine: hex('#D6CCB3'),
        nightArc: hex('#2E5A51'), twilight: hex('#C9A35F'), day: hex('#D89B3A'),
        tick: hex('#2E5A51'), tickMinor: hex('#8FAFA4'), numeral: hex('#1C2220'), numeralMinor: hex('#5E7A72'),
        hand: hex('#1C2220'), hour: hex('#C4352B'), seconds: hex('#C4352B'),
        window: hex('#E9E2D0'), readout: hex('#1C2220'), label: hex('#5E9585'), labelStrong: hex('#2E5A51'),
        caption: hex('#D2E5DF'), captionStrong: hex('#FFFFFF'),
    },
};

export const WEEKDAYS = ['ВС', 'ПН', 'ВТ', 'СР', 'ЧТ', 'ПТ', 'СБ'];
export const MONTHS = ['I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X', 'XI', 'XII'];
export const pad = v => String(v).padStart(2, '0');
const fmtH = h => {
    const m = Math.round(h * 60) % 1440;
    return `${pad(Math.floor(m / 60))}:${pad(m % 60)}`;
};

// Angle for a fraction of a turn measured clockwise from 12 o'clock (cairo: 0 = 3 o'clock, y down)
const theta = turn => turn * 2 * Math.PI - Math.PI / 2;
// 24-hour dial: noon at the top, midnight at the bottom
const turn24 = h => ((h - 12) / 24 % 1 + 1) % 1;

export function src(cr, c) { cr.setSourceRGBA(c[0], c[1], c[2], c[3]); }

export function textCentered(cr, str, x, y, size, color, font, spacing = 0) {
    cr.selectFontFace(font, 0, 0);
    cr.setFontSize(size);
    src(cr, color);
    if (!spacing) {
        const e = cr.textExtents(str);
        cr.moveTo(x - e.xAdvance / 2, y);
        cr.showText(str);
        return;
    }
    const chars = [...str];
    const widths = chars.map(ch => cr.textExtents(ch).xAdvance);
    const total = widths.reduce((a, b) => a + b, 0) + spacing * (chars.length - 1);
    let cx = x - total / 2;
    chars.forEach((ch, i) => {
        cr.moveTo(cx, y);
        cr.showText(ch);
        cx += widths[i] + spacing;
    });
}

function ringArc(cr, cx, cy, r, fromTurn, toTurn, width, color) {
    let a1 = theta(fromTurn), a2 = theta(toTurn);
    if (a2 <= a1)
        a2 += 2 * Math.PI;
    cr.newPath();
    cr.arc(cx, cy, r, a1, a2);
    cr.setLineWidth(width);
    src(cr, color);
    cr.stroke();
}

function hand(cr, cx, cy, turn, tail, tip, width, color) {
    const a = theta(turn);
    cr.newPath();
    cr.moveTo(cx - Math.cos(a) * tail, cy - Math.sin(a) * tail);
    cr.lineTo(cx + Math.cos(a) * tip, cy + Math.sin(a) * tip);
    cr.setLineWidth(width);
    cr.setLineCap(1);
    src(cr, color);
    cr.stroke();
}

// ---------------------------------------------------------------- the dial
// s = {now: Date, sun: sunTimes(...), dark: bool, font: string, seconds: bool, cx, cy, R}
export function drawDial(cr, s) {
    const P = s.dark ? PALETTES.night : PALETTES.day;
    const {cx, cy, R, now, sun, font} = s;
    const h = localHours(now);

    // face and bezel
    cr.newPath();
    cr.arc(cx, cy, R * 1.04, 0, 2 * Math.PI);
    src(cr, P.rim);
    cr.fill();
    cr.newPath();
    cr.arc(cx, cy, R, 0, 2 * Math.PI);
    src(cr, P.face);
    cr.fill();
    cr.newPath();
    cr.arc(cx, cy, R, 0, 2 * Math.PI);
    cr.setLineWidth(Math.max(1.5, R * 0.012));
    src(cr, P.bezel);
    cr.stroke();

    // daylight band: night base, twilight, daylight
    const bandR = R * 0.935, bandW = R * 0.05;
    ringArc(cr, cx, cy, bandR, 0, 0.9999, bandW, P.nightArc);
    if (sun && sun.rise !== null) {
        if (sun.dawn !== null) {
            ringArc(cr, cx, cy, bandR, turn24(sun.dawn), turn24(sun.rise), bandW, P.twilight);
            ringArc(cr, cx, cy, bandR, turn24(sun.set), turn24(sun.dusk), bandW, P.twilight);
        }
        ringArc(cr, cx, cy, bandR, turn24(sun.rise), turn24(sun.set), bandW, P.day);
    } else if (sun && sun.polarDay) {
        ringArc(cr, cx, cy, bandR, 0, 0.9999, bandW, P.day);
    }

    // inner reference ring
    cr.newPath();
    cr.arc(cx, cy, R * 0.6, 0, 2 * Math.PI);
    cr.setLineWidth(1);
    src(cr, P.ringLine);
    cr.stroke();

    // ticks: every 15 minutes, longer each hour, longest every 6 hours
    const tOut = R * 0.875;
    for (let q = 0; q < 96; q++) {
        const hr = q / 4;
        const major6 = q % 24 === 0, hour = q % 4 === 0;
        const len = major6 ? R * 0.1 : hour ? R * 0.062 : R * 0.03;
        const a = theta(turn24(hr));
        cr.newPath();
        cr.moveTo(cx + Math.cos(a) * tOut, cy + Math.sin(a) * tOut);
        cr.lineTo(cx + Math.cos(a) * (tOut - len), cy + Math.sin(a) * (tOut - len));
        cr.setLineWidth(major6 ? R * 0.012 : hour ? R * 0.007 : R * 0.004);
        cr.setLineCap(0);
        src(cr, hour ? P.tick : P.tickMinor);
        cr.stroke();
    }

    // numerals: every 2 hours, the four cardinal ones larger
    for (let hr = 0; hr < 24; hr += 2) {
        const a = theta(turn24(hr));
        const big = hr % 6 === 0;
        const r = R * (big ? 0.66 : 0.68);
        const size = R * (big ? 0.11 : 0.072);
        textCentered(cr, String(hr), cx + Math.cos(a) * r, cy + Math.sin(a) * r + size * 0.36, size,
            big ? P.numeral : P.numeralMinor, font);
    }

    // readout window: time over date
    const wW = R * 0.62, wH = R * 0.3, wy = cy + R * 0.17;
    cr.newPath();
    cr.rectangle(cx - wW / 2, wy, wW, wH);
    src(cr, P.window);
    cr.fillPreserve();
    cr.setLineWidth(1);
    src(cr, P.bezel);
    cr.stroke();
    textCentered(cr, `${pad(now.getHours())}:${pad(now.getMinutes())}`, cx, wy + wH * 0.5, R * 0.12, P.readout, font, R * 0.018);
    textCentered(cr, `${WEEKDAYS[now.getDay()]} ${now.getDate()}.${MONTHS[now.getMonth()]}`,
        cx, wy + wH * 0.84, R * 0.062, P.labelStrong, font, R * 0.014);

    // hands: minutes (one turn per hour), hours (one turn per day, noon up)
    hand(cr, cx, cy, now.getMinutes() / 60 + now.getSeconds() / 3600, R * 0.12, R * 0.84, Math.max(2, R * 0.013), P.hand);
    hand(cr, cx, cy, turn24(h), R * 0.1, R * 0.55, Math.max(3, R * 0.03), P.hour);

    // seconds: a small bead running round the tick ring
    if (s.seconds) {
        const a = theta(now.getSeconds() / 60);
        cr.newPath();
        cr.arc(cx + Math.cos(a) * R * 0.79, cy + Math.sin(a) * R * 0.79, Math.max(2.5, R * 0.016), 0, 2 * Math.PI);
        src(cr, P.seconds);
        cr.fill();
    }

    // pivot
    cr.newPath();
    cr.arc(cx, cy, R * 0.045, 0, 2 * Math.PI);
    src(cr, P.hour);
    cr.fill();
    cr.newPath();
    cr.arc(cx, cy, R * 0.016, 0, 2 * Math.PI);
    src(cr, P.rim);
    cr.fill();

    // captions
    textCentered(cr, 'ВРЕМЯ МЕСТНОЕ', cx, cy - R * 1.04 - R * 0.07, R * 0.06, P.captionStrong, font, R * 0.03);
    let sunText = 'ПОЛЯРНАЯ НОЧЬ';
    if (sun && sun.rise !== null)
        sunText = `ВОСХОД ${fmtH(sun.rise)}  ·  ЗАКАТ ${fmtH(sun.set)}`;
    else if (sun && sun.polarDay)
        sunText = 'ПОЛЯРНЫЙ ДЕНЬ';
    textCentered(cr, sunText, cx, cy + R * 1.04 + R * 0.13, R * 0.058, P.caption, font, R * 0.022);
}
JS
  cat > "$EXT_DIR/$DIAL_UUID/panel.js" <<'JS'
// Petrel instrument panel - drawing, maths and parsers (no GNOME imports, testable on its own).
// Part of bureau-theme.sh. Every lamp, needle and counter shows a real reading.
import {hex, src, pad, MONTHS} from './dial.js';

// ---------------------------------------------------------------- layout (reference 1920x1080 pixels)
export const PANEL = {x: 96, y: 168, w: 948, h: 800};
const GRAMS_PER_OZT = 31.1034768;
const PI = Math.PI, DEG = PI / 180;

// ---------------------------------------------------------------- pure maths / parsing
export function fmtDuration(hours) {
    if (!Number.isFinite(hours) || hours <= 0)
        return '--';
    const m = Math.round(hours * 60);
    return `${Math.floor(m / 60)}Ч ${pad(m % 60)}М`;
}

export function fmtRate(bps) {
    if (!Number.isFinite(bps))
        return '--';
    if (bps >= 1e6)
        return `${(bps / 1e6).toFixed(bps >= 1e7 ? 0 : 1)} МБ/С`;
    if (bps >= 1e3)
        return `${(bps / 1e3).toFixed(bps >= 1e4 ? 0 : 1)} КБ/С`;
    return `${Math.round(bps)} Б/С`;
}

const fmtClock = sec => {
    if (!Number.isFinite(sec) || sec < 0)
        return '--:--';
    sec = Math.floor(sec);
    const h = Math.floor(sec / 3600), m = Math.floor(sec / 60) % 60;
    return h ? `${h}:${pad(m)}:${pad(sec % 60)}` : `${pad(m)}:${pad(sec % 60)}`;
};

// Moon age in days since new moon, illuminated fraction, phase name
const SYNODIC = 29.530588853;
export function moonInfo(date) {
    const jd = date.valueOf() / 86400000 + 2440587.5;
    const age = (((jd - 2451550.1) % SYNODIC) + SYNODIC) % SYNODIC;
    const k = Math.cos(2 * PI * age / SYNODIC);
    const lit = (1 - k) / 2;
    const names = [['НОВОЛУНИЕ', 'NEW MOON'], ['РАСТУЩИЙ СЕРП', 'WAXING CRESCENT'], ['ПЕРВАЯ ЧЕТВЕРТЬ', 'FIRST QUARTER'],
        ['РАСТУЩАЯ ЛУНА', 'WAXING GIBBOUS'], ['ПОЛНОЛУНИЕ', 'FULL MOON'], ['УБЫВАЮЩАЯ ЛУНА', 'WANING GIBBOUS'],
        ['ПОСЛЕДНЯЯ ЧЕТВЕРТЬ', 'LAST QUARTER'], ['УБЫВАЮЩИЙ СЕРП', 'WANING CRESCENT']];
    const idx = Math.floor((age / SYNODIC) * 8 + 0.5) % 8;
    const daysToFull = ((SYNODIC / 2 - age) % SYNODIC + SYNODIC) % SYNODIC;
    const nextFull = new Date(date.valueOf() + daysToFull * 86400000);
    return {age, k, lit, waxing: age < SYNODIC / 2, name: names[idx][0], nameEn: names[idx][1], nextFull};
}

// `top -b -n 2` output -> processes of the second (accurate) sample: [{name, cpu, mem}]
export function parseTop(text) {
    const lines = text.split('\n');
    const headers = [];
    lines.forEach((l, i) => {
        if (/^\s*PID\s+USER/.test(l))
            headers.push(i);
    });
    if (!headers.length)
        return [];
    const start = headers[headers.length - 1] + 1;
    const out = [];
    for (let i = start; i < lines.length; i++) {
        const f = lines[i].trim().split(/\s+/);
        if (f.length < 12)
            continue;
        const cpu = parseFloat(f[8].replace(',', '.')), mem = parseFloat(f[9].replace(',', '.'));
        if (!Number.isFinite(cpu))
            continue;
        out.push({name: f.slice(11).join(' '), cpu, mem});
    }
    return out;
}

// Recognise higher-level activity from process names
const OPERATIONS = [
    {re: /^(dnf5?|rpm|dnf5daemon-serv|packagekitd)$/, minCpu: 0.5, label: 'ПАКЕТЫ · PACKAGES', pkg: true},
    {re: /^(akmods|akmodsbuild|kmodtool)$/, minCpu: 0, label: 'СБОРКА ДРАЙВЕРА · DRIVER BUILD', pkg: true},
    {re: /^(dracut|plymouth-set-de)/, minCpu: 0, label: 'ЗАГРУЗЧИК · BOOT IMAGE', pkg: true},
    {re: /^(fwupd|fwupdmgr)$/, minCpu: 0.5, label: 'ПРОШИВКА · FIRMWARE', pkg: true},
    {re: /^(ffmpeg|ffprobe)$/, minCpu: 0, label: 'ВИДЕО · VIDEO ENCODE'},
    {re: /^(magick|convert|exiftool)$/, minCpu: 0, label: 'ИЗОБРАЖЕНИЯ · IMAGES'},
    {re: /^(rsync|tar|zip|unzip|7z|xz|gzip|zstd)$/, minCpu: 0, label: 'КОПИЯ / АРХИВ · COPY / ARCHIVE'},
    {re: /^(node|npm|npx|esbuild|vite)$/, minCpu: 5, label: 'ВЕБ-СБОРКА · WEB BUILD'},
    {re: /^(git|git-remote-http)$/, minCpu: 0, label: 'GIT'},
    {re: /^(python3?|python3\.\d+)$/, minCpu: 5, label: 'PYTHON'},
    {re: /^(flatpak|flatpak-system)/, minCpu: 0.5, label: 'FLATPAK', pkg: true},
    {re: /^(btrfs|btrfs-transacti)/, minCpu: 5, label: 'ДИСК · DISK MAINTENANCE'},
];
export function detectOperations(procs) {
    const found = [];
    for (const op of OPERATIONS) {
        if (procs.some(p => op.re.test(p.name) && p.cpu >= op.minCpu) && !found.includes(op.label))
            found.push(op.label);
    }
    return found;
}
const PKG_LABELS = OPERATIONS.filter(o => o.pkg).map(o => o.label);

export function parseMeminfo(text) {
    const v = k => {
        const m = text.match(new RegExp(`^${k}:\\s+(\\d+)`, 'm'));
        return m ? parseInt(m[1]) * 1024 : 0;
    };
    return {total: v('MemTotal'), available: v('MemAvailable'), swapTotal: v('SwapTotal'), swapFree: v('SwapFree')};
}

// /proc/net/dev -> total received/sent bytes over real interfaces
export function parseNetDev(text) {
    let rx = 0, tx = 0;
    for (const line of text.split('\n').slice(2)) {
        const m = line.match(/^\s*([^:]+):\s*(.*)$/);
        if (!m || m[1] === 'lo' || /^(virbr|veth|docker|br-)/.test(m[1]))
            continue;
        const f = m[2].trim().split(/\s+/).map(Number);
        rx += f[0] || 0;
        tx += f[8] || 0;
    }
    return {rx, tx};
}

// Kernel version order, e.g. 6.18.4-200.fc45.x86_64 vs 6.18.10-200.fc45.x86_64
export function cmpVersion(a, b) {
    const A = String(a).split(/[.\-_+~]/), B = String(b).split(/[.\-_+~]/);
    for (let i = 0; i < Math.max(A.length, B.length); i++) {
        const x = A[i] ?? '', y = B[i] ?? '';
        if (/^\d+$/.test(x) && /^\d+$/.test(y)) {
            const diff = parseInt(x) - parseInt(y);
            if (diff)
                return Math.sign(diff);
        } else if (x !== y) {
            return x < y ? -1 : 1;
        }
    }
    return 0;
}

// ---------------------------------------------------------------- annunciators (табло)
// level: 'go' green (normal state), 'adv' white (advisory), 'caution' amber, 'alarm' red.
// Amber and red light the master lamp СМОТРИ ТАБЛО ("look at the panel"), as in Soviet cockpits.
const CELLS = [
    {id: 'ac', ru: 'ВНЕШ. ПИТАНИЕ', en: 'EXT POWER', test: 'go'},
    {id: 'fuel', ru: 'ОСТАТОК ТОПЛ.', en: 'LOW BATTERY', test: 'caution'},
    {id: 'heat', ru: 'ПЕРЕГРЕВ', en: 'OVERHEAT', test: 'alarm'},
    {id: 'boost', ru: 'ФОРСАЖ', en: 'PERFORMANCE', test: 'adv'},
    {id: 'dgpu', ru: 'ДИСКР. ГРАФИКА', en: 'NVIDIA ACTIVE', test: 'caution'},
    {id: 'mic', ru: 'МИКРОФОН', en: 'MIC LIVE', test: 'adv'},
    {id: 'link', ru: 'НЕТ СВЯЗИ', en: 'NO NETWORK', test: 'caution'},
    {id: 'mem', ru: 'МАЛО ПАМЯТИ', en: 'MEMORY LOW', test: 'caution'},
    {id: 'disk', ru: 'ДИСК ПОЛОН', en: 'DISK FULL', test: 'alarm'},
    {id: 'reboot', ru: 'ПЕРЕЗАГРУЗКА', en: 'REBOOT DUE', test: 'adv'},
    {id: 'pkg', ru: 'ПАКЕТЫ', en: 'UPDATING', test: 'adv'},
    {id: 'caps', ru: 'ЗАГЛАВНЫЕ', en: 'CAPS LOCK', test: 'adv'},
];

// Returns [{id, ru, en, level, why}] with level null when the lamp is dark
export function annunciators(d) {
    const b = d.battery, ac = b ? b.ac : d.ac;
    const c = d.cpu || {}, m = d.memory, k = d.disk;
    const onBattery = b && b.state === 'discharging';
    const rule = {
        ac: () => ac ? ['go', 'Питание от сети · on mains power'] : null,
        fuel: () => {
            if (!onBattery || !Number.isFinite(b.percent))
                return null;
            if (b.percent <= 10)
                return ['alarm', `Батарея ${Math.round(b.percent)}% · battery critical, plug in`];
            return b.percent <= 20 ? ['caution', `Батарея ${Math.round(b.percent)}% · battery low`] : null;
        },
        heat: () => {
            if (!Number.isFinite(c.temp))
                return null;
            if (c.temp >= 95)
                return ['alarm', `Процессор ${Math.round(c.temp)} °C · CPU at its limit`];
            return c.temp >= 85 ? ['caution', `Процессор ${Math.round(c.temp)} °C · CPU running hot`] : null;
        },
        boost: () => d.profile === 'performance' ? ['adv', 'Профиль «производительность» · performance profile'] : null,
        dgpu: () => d.dgpu === 'active'
            ? onBattery ? ['caution', 'Видеокарта NVIDIA работает от батареи · NVIDIA GPU awake on battery'] : ['adv', 'Видеокарта NVIDIA работает · NVIDIA GPU awake']
            : null,
        mic: () => d.mic ? ['adv', 'Микрофон записывает · microphone in use'] : null,
        link: () => d.link === false ? ['caution', 'Нет сетевого маршрута · no network connection'] : null,
        mem: () => {
            if (!m || !m.total)
                return null;
            const free = m.available / m.total;
            if (free < 0.05)
                return ['alarm', `Свободно ${Math.round(free * 100)}% памяти · memory nearly exhausted`];
            return free < 0.10 ? ['caution', `Свободно ${Math.round(free * 100)}% памяти · memory low`] : null;
        },
        disk: () => {
            if (!k || !k.size)
                return null;
            const free = k.free / k.size;
            if (free < 0.05)
                return ['alarm', `Свободно ${Math.round(k.free / 1e9)} ГБ · disk nearly full`];
            return free < 0.10 ? ['caution', `Свободно ${Math.round(k.free / 1e9)} ГБ · disk getting full`] : null;
        },
        reboot: () => d.rebootDue ? ['adv', `Установлено ядро ${d.rebootDue} · new kernel installed, restart to use it`] : null,
        pkg: () => detectOperations(d.procs || []).some(l => PKG_LABELS.includes(l)) ? ['adv', 'Идёт установка пакетов · software being installed'] : null,
        caps: () => d.caps ? ['adv', 'Включены заглавные · Caps Lock on'] : null,
    };
    return CELLS.map(cell => {
        let r = null;
        try {
            r = rule[cell.id]();
        } catch (e) {
            r = null;
        }
        if (d.lampTest)
            r = [cell.test, 'Контроль ламп · lamp test'];
        return {...cell, level: r ? r[0] : null, why: r ? r[1] : ''};
    });
}

export function masterLevel(cells) {
    if (cells.some(c => c.level === 'alarm'))
        return 'alarm';
    return cells.some(c => c.level === 'caution') ? 'caution' : null;
}

// ---------------------------------------------------------------- palettes
const LIT = {go: hex('#5FD08E'), adv: hex('#ECE8DA'), caution: hex('#EDA93A'), alarm: hex('#E8452F')};
const LIT_TEXT = hex('#15110B');

function palette(dark) {
    return dark ? {
        panel: hex('#121816', 0.97), panelEdge: hex('#26312D'), panelHi: hex('#1E2825'),
        engrave: hex('#8FB3A6'), engraveStrong: hex('#BFEBDA'), engraveDim: hex('#4F7066'),
        housing: hex('#080B0A'), flange: hex('#1A211F'), flangeEdge: hex('#2C3834'), screw: hex('#34423D'), slot: hex('#0B100E'),
        bezel: hex('#212926'), bezelHi: hex('#3A4843'), face: hex('#080B0A'),
        mark: hex('#BFF3DE'), markDim: hex('#5E8F80'), needle: hex('#D8FBEA'), needle2: hex('#E8A53A'),
        recess: hex('#0E1412'), recessEdge: hex('#26312D'), placard: hex('#050807'), placardText: hex('#7FE6C4'),
        glass: hex('#1C170D'), glassText: hex('#D89B3A'), glassDim: hex('#6E5628'), pointer: hex('#FF5A3C'),
        paper: hex('#0B1210'), paperGrid: hex('#1A2824'), ink: hex('#7FE6C4'),
        metal: hex('#1C2421'), metalEdge: hex('#33403B'), metalText: hex('#7E9A90'),
        counter: hex('#050807'), counterText: hex('#7FE6C4'),
        readout: hex('#BFEBDA'), label: hex('#5E9585'), up: hex('#7FE6C4'), down: hex('#E25A43'),
        cellOff: hex('#121917'), cellOffText: hex('#3E544C'), key: hex('#1E2724'), keyDown: hex('#0A0E0D'),
        moonDark: hex('#1C2724'), moonLit: hex('#DDE6DF'), glare: hex('#FFFFFF', 0.035),
    } : {
        panel: hex('#4E8C85'), panelEdge: hex('#376661'), panelHi: hex('#7DB5AE'),
        engrave: hex('#E4EEE9'), engraveStrong: hex('#FFFFFF'), engraveDim: hex('#B7D3CC'),
        housing: hex('#1A2120'), flange: hex('#2A3331'), flangeEdge: hex('#1A2120'), screw: hex('#97A39E'), slot: hex('#3A4542'),
        bezel: hex('#3A4542'), bezelHi: hex('#5D6A66'), face: hex('#121615'),
        mark: hex('#F1F1EA'), markDim: hex('#8A9590'), needle: hex('#F7F6EE'), needle2: hex('#EDA93A'),
        recess: hex('#447F78'), recessEdge: hex('#33635E'), placard: hex('#161B1A'), placardText: hex('#F1EEE3'),
        glass: hex('#EFE7CF'), glassText: hex('#1C2220'), glassDim: hex('#9A917B'), pointer: hex('#C4352B'),
        paper: hex('#F4EFE2'), paperGrid: hex('#DDD3BB'), ink: hex('#C4352B'),
        metal: hex('#D3D5CE'), metalEdge: hex('#97A39E'), metalText: hex('#2A302E'),
        counter: hex('#161B1A'), counterText: hex('#F4EFE2'),
        readout: hex('#FFFFFF'), label: hex('#D2E5DF'), up: hex('#C9F2DF'), down: hex('#FFB4A6'),
        cellOff: hex('#1C2624'), cellOffText: hex('#4A5D58'), key: hex('#E7E1CF'), keyDown: hex('#B9B19A'),
        moonDark: hex('#2A3331'), moonLit: hex('#F4EFE2'), glare: hex('#FFFFFF', 0.05),
    };
}

// ---------------------------------------------------------------- drawing helpers
function text(cr, str, x, y, size, color, font, spacing = 0, align = 'left') {
    cr.selectFontFace(font, 0, 0);
    cr.setFontSize(size);
    const chars = [...String(str)];
    const widths = chars.map(ch => cr.textExtents(ch).xAdvance);
    const total = widths.reduce((a, b) => a + b, 0) + spacing * Math.max(0, chars.length - 1);
    let cx = align === 'right' ? x - total : align === 'center' ? x - total / 2 : x;
    src(cr, color);
    chars.forEach((ch, i) => {
        cr.moveTo(cx, y);
        cr.showText(ch);
        cx += widths[i] + spacing;
    });
    return total;
}

function measure(cr, str, size, font, spacing = 0) {
    cr.selectFontFace(font, 0, 0);
    cr.setFontSize(size);
    const chars = [...String(str)];
    return chars.reduce((a, ch) => a + cr.textExtents(ch).xAdvance, 0) + spacing * Math.max(0, chars.length - 1);
}

// Shorten a string with an ellipsis until it fits maxW
function fit(cr, str, maxW, size, font, spacing = 0) {
    str = String(str);
    if (measure(cr, str, size, font, spacing) <= maxW)
        return str;
    let chars = [...str];
    while (chars.length > 1 && measure(cr, `${chars.join('')}…`, size, font, spacing) > maxW)
        chars = chars.slice(0, -1);
    return `${chars.join('').trimEnd()}…`;
}

function rrect(cr, x, y, w, h, r) {
    cr.newPath();
    cr.moveTo(x + r, y);
    cr.lineTo(x + w - r, y);
    cr.arc(x + w - r, y + r, r, -PI / 2, 0);
    cr.lineTo(x + w, y + h - r);
    cr.arc(x + w - r, y + h - r, r, 0, PI / 2);
    cr.lineTo(x + r, y + h);
    cr.arc(x + r, y + h - r, r, PI / 2, PI);
    cr.lineTo(x, y + r);
    cr.arc(x + r, y + r, r, PI, 3 * PI / 2);
    cr.closePath();
}

function box(cr, x, y, w, h, r, fill, stroke, lw = 1) {
    rrect(cr, x, y, w, h, r);
    if (fill) {
        src(cr, fill);
        if (stroke)
            cr.fillPreserve();
        else
            cr.fill();
    }
    if (stroke) {
        cr.setLineWidth(lw);
        src(cr, stroke);
        cr.stroke();
    }
}

function disc(cr, x, y, r, fill, stroke, lw = 1) {
    cr.newPath();
    cr.arc(x, y, r, 0, 2 * PI);
    if (fill) {
        src(cr, fill);
        if (stroke)
            cr.fillPreserve();
        else
            cr.fill();
    }
    if (stroke) {
        cr.setLineWidth(lw);
        src(cr, stroke);
        cr.stroke();
    }
}

function line(cr, x1, y1, x2, y2, color, w) {
    cr.newPath();
    cr.moveTo(x1, y1);
    cr.lineTo(x2, y2);
    cr.setLineWidth(w);
    src(cr, color);
    cr.stroke();
}

// Dzus quarter-turn fastener: a slotted head, each turned a little differently
function screw(cr, x, y, r, turn, P) {
    disc(cr, x, y, r, P.screw, P.slot, 0.8);
    const c = Math.cos(turn) * r * 0.8, s = Math.sin(turn) * r * 0.8;
    line(cr, x - c, y - s, x + c, y + s, P.slot, Math.max(1, r * 0.32));
}

function flange(cr, x, y, w, h, P, s, seed = 0) {
    box(cr, x, y, w, h, 10 * s, P.flange, P.flangeEdge, 1.2 * s);
    const m = 13 * s;
    [[x + m, y + m], [x + w - m, y + m], [x + m, y + h - m], [x + w - m, y + h - m]]
        .forEach(([sx, sy], i) => screw(cr, sx, sy, 4.5 * s, 0.4 + seed * 0.9 + i * 1.3, P));
}

function placard(cr, x, y, ru, en, P, s, font) {
    const w = measure(cr, ru, 10 * s, font, 2 * s) + (en ? measure(cr, en, 8 * s, font, 1.2 * s) + 10 * s : 0) + 16 * s;
    box(cr, x, y, w, 18 * s, 2 * s, P.placard);
    const tw = text(cr, ru, x + 8 * s, y + 13 * s, 10 * s, P.placardText, font, 2 * s);
    if (en)
        text(cr, en, x + 8 * s + tw + 10 * s, y + 13 * s, 8 * s, P.placardText, font, 1.2 * s);
    return w;
}

function counter(cr, x, y, w, h, str, P, s, font) {
    box(cr, x, y, w, h, 3 * s, P.counter);
    text(cr, fit(cr, str, w - 12 * s, 10.5 * s, font, 1.2 * s), x + w / 2, y + h / 2 + 4 * s, 10.5 * s, P.counterText, font, 1.2 * s, 'center');
}

// ---------------------------------------------------------------- instrument parts
const pol = (cx, cy, r, a) => [cx + Math.cos(a) * r, cy + Math.sin(a) * r];

function dialFace(cr, cx, cy, R, P, s) {
    disc(cr, cx, cy, R * 1.1, P.bezel);
    disc(cr, cx, cy, R * 1.04, null, P.bezelHi, 1.2 * s);
    disc(cr, cx, cy, R, P.face);
}

function ticks(cr, cx, cy, r, ang, from, to, step, len, w, color) {
    for (let v = from; v <= to + 1e-9; v += step) {
        const a = ang(v);
        const [x1, y1] = pol(cx, cy, r, a), [x2, y2] = pol(cx, cy, r - len, a);
        line(cr, x1, y1, x2, y2, color, w);
    }
}

function band(cr, cx, cy, r, a1, a2, w, color) {
    cr.newPath();
    cr.arc(cx, cy, r, a1, a2);
    cr.setLineWidth(w);
    src(cr, color);
    cr.stroke();
}

function numerals(cr, cx, cy, r, ang, items, size, color, font) {
    for (const [v, label] of items) {
        const [x, y] = pol(cx, cy, r, ang(v));
        text(cr, label, x, y + size * 0.36, size, color, font, 0, 'center');
    }
}

function needle(cr, cx, cy, a, len, tail, w, color) {
    const c = Math.cos(a), sn = Math.sin(a), px = -sn, py = c;
    cr.newPath();
    cr.moveTo(cx + c * len, cy + sn * len);
    cr.lineTo(cx + px * w / 2, cy + py * w / 2);
    cr.lineTo(cx - c * tail + px * w * 0.7, cy - sn * tail + py * w * 0.7);
    cr.lineTo(cx - c * tail - px * w * 0.7, cy - sn * tail - py * w * 0.7);
    cr.lineTo(cx - px * w / 2, cy - py * w / 2);
    cr.closePath();
    src(cr, color);
    cr.fill();
}

function hub(cr, cx, cy, r, P) {
    disc(cr, cx, cy, r, P.bezel, P.bezelHi, 1);
    disc(cr, cx, cy, r * 0.35, P.face);
}

function glare(cr, cx, cy, R, P) {
    band(cr, cx, cy, R * 0.9, 200 * DEG, 285 * DEG, R * 0.07, P.glare);
}

// ---------------------------------------------------------------- the instruments
// CPU: load on the main 270° scale (×10 %), temperature on a sub-dial
function cpuGauge(cr, cx, cy, R, c, P, s, font) {
    const ang = v => (135 + 270 * v) * DEG;
    dialFace(cr, cx, cy, R, P, s);
    band(cr, cx, cy, R * 0.8, ang(0.8), ang(0.9), R * 0.07, LIT.caution);
    band(cr, cx, cy, R * 0.8, ang(0.9), ang(1), R * 0.07, LIT.alarm);
    ticks(cr, cx, cy, R * 0.93, ang, 0, 1, 0.02, R * 0.06, 1 * s, P.markDim);
    ticks(cr, cx, cy, R * 0.93, ang, 0, 1, 0.1, R * 0.13, 2.2 * s, P.mark);
    numerals(cr, cx, cy, R * 0.66, ang, Array.from({length: 11}, (_, i) => [i / 10, String(i)]), R * 0.15, P.mark, font);
    text(cr, '×10 %', cx, cy - R * 0.3, R * 0.1, P.markDim, font, 1 * s, 'center');
    // temperature sub-dial, 30..110 °C over the upper half
    const sx = cx, sy = cy + R * 0.5, sr = R * 0.31;
    const tang = t => PI + PI * Math.max(0, Math.min(1, (t - 30) / 80));
    band(cr, sx, sy, sr * 0.86, tang(85), tang(95), sr * 0.14, LIT.caution);
    band(cr, sx, sy, sr * 0.86, tang(95), tang(110), sr * 0.14, LIT.alarm);
    ticks(cr, sx, sy, sr, tang, 30, 110, 10, sr * 0.22, 1 * s, P.mark);
    numerals(cr, sx, sy, sr * 0.56, tang, [[30, '30'], [70, '70'], [110, '110']], R * 0.075, P.markDim, font);
    text(cr, '°C', sx, sy + sr * 0.45, R * 0.08, P.markDim, font, 0, 'center');
    if (Number.isFinite(c.temp))
        needle(cr, sx, sy, tang(c.temp), sr * 0.95, sr * 0.15, R * 0.035, P.needle2);
    hub(cr, sx, sy, R * 0.035, P);
    if (Number.isFinite(c.load))
        needle(cr, cx, cy, ang(Math.max(0, Math.min(1, c.load / 100))), R * 0.88, R * 0.2, R * 0.055, P.needle);
    hub(cr, cx, cy, R * 0.085, P);
    glare(cr, cx, cy, R, P);
}

// Battery as a fuel gauge, with a drum counter for time left
function fuelGauge(cr, cx, cy, R, b, P, s, font) {
    const ang = v => PI + PI * Math.max(0, Math.min(1, v));
    dialFace(cr, cx, cy, R, P, s);
    band(cr, cx, cy, R * 0.8, ang(0), ang(0.1), R * 0.07, LIT.alarm);
    band(cr, cx, cy, R * 0.8, ang(0.1), ang(0.2), R * 0.07, LIT.caution);
    ticks(cr, cx, cy, R * 0.93, ang, 0, 1, 0.05, R * 0.06, 1 * s, P.markDim);
    ticks(cr, cx, cy, R * 0.93, ang, 0, 1, 0.25, R * 0.14, 2.2 * s, P.mark);
    numerals(cr, cx, cy, R * 0.66, ang, [[0, '0'], [0.25, '25'], [0.5, '50'], [0.75, '75'], [1, '100']], R * 0.13, P.mark, font);
    text(cr, 'ТОПЛИВО %', cx, cy - R * 0.3, R * 0.09, P.markDim, font, 1.5 * s, 'center');
    // drum counter: hours and minutes left
    const charging = b && b.state === 'charging', draining = b && b.state === 'discharging';
    text(cr, charging ? 'ДО ПОЛНОГО' : 'ОСТАТОК', cx, cy + R * 0.27, R * 0.08, P.markDim, font, 1.5 * s, 'center');
    let digits = '--:--';
    if ((charging || draining) && Number.isFinite(b.hoursLeft) && b.hoursLeft > 0 && b.hoursLeft < 100) {
        const m = Math.round(b.hoursLeft * 60);
        digits = `${pad(Math.floor(m / 60))}:${pad(m % 60)}`;
    }
    const dw = R * 0.17, dh = R * 0.24, n = digits.length, x0 = cx - (n * dw) / 2, y0 = cy + R * 0.34;
    box(cr, x0 - 3 * s, y0 - 3 * s, n * dw + 6 * s, dh + 6 * s, 2 * s, P.bezel);
    [...digits].forEach((ch, i) => {
        const dx = x0 + i * dw;
        if (ch !== ':')
            box(cr, dx + 1 * s, y0, dw - 2 * s, dh, 1.5 * s, hex('#F1F1EA'));
        text(cr, ch, dx + dw / 2, y0 + dh * 0.78, R * 0.19, ch === ':' ? P.mark : hex('#121615'), font, 0, 'center');
    });
    // charge lamp
    const ly = cy + R * 0.76;
    disc(cr, cx - R * 0.3, ly - R * 0.035, R * 0.05, charging ? LIT.go : draining ? LIT.caution : P.bezelHi);
    text(cr, charging ? 'ЗАРЯД' : draining ? 'РАЗРЯД' : b ? 'СЕТЬ' : 'НЕТ БАТ.', cx - R * 0.2, ly, R * 0.085, P.markDim, font, 1 * s);
    if (b && Number.isFinite(b.percent))
        needle(cr, cx, cy, ang(b.percent / 100), R * 0.88, R * 0.18, R * 0.055, P.needle);
    hub(cr, cx, cy, R * 0.085, P);
    glare(cr, cx, cy, R, P);
}

// Network: twin needles on a logarithmic scale, receive (white) and transmit (amber)
function netGauge(cr, cx, cy, R, n, P, s, font) {
    const ang = v => (135 + 270 * v) * DEG;
    const lv = bps => Math.max(0, Math.min(1, (Math.log10(Math.max(100, bps || 0)) - 2) / 6));
    dialFace(cr, cx, cy, R, P, s);
    for (let dec = 0; dec < 6; dec++) {   // minor ticks at 2..9 within each decade
        for (let k = 2; k <= 9; k++) {
            const v = (dec + Math.log10(k)) / 6, a = ang(v);
            const [x1, y1] = pol(cx, cy, R * 0.93, a), [x2, y2] = pol(cx, cy, R * 0.87, a);
            line(cr, x1, y1, x2, y2, P.markDim, 1 * s);
        }
    }
    ticks(cr, cx, cy, R * 0.93, ang, 0, 1, 1 / 6, R * 0.14, 2.2 * s, P.mark);
    numerals(cr, cx, cy, R * 0.66, ang, [[0, '0'], [1 / 6, '1К'], [2 / 6, '10К'], [3 / 6, '100К'], [4 / 6, '1М'], [5 / 6, '10М'], [1, '100М']],
        R * 0.115, P.mark, font);
    text(cr, 'Б/С', cx, cy - R * 0.3, R * 0.1, P.markDim, font, 1 * s, 'center');
    // legend
    const ly = cy + R * 0.62;
    line(cr, cx - R * 0.42, ly - R * 0.03, cx - R * 0.26, ly - R * 0.03, P.needle, 3 * s);
    text(cr, 'ПРМ', cx - R * 0.22, ly, R * 0.085, P.markDim, font, 1 * s);
    line(cr, cx + R * 0.06, ly - R * 0.03, cx + R * 0.22, ly - R * 0.03, P.needle2, 3 * s);
    text(cr, 'ПРД', cx + R * 0.26, ly, R * 0.085, P.markDim, font, 1 * s);
    if (n) {
        needle(cr, cx, cy, ang(lv(n.tx)), R * 0.78, R * 0.15, R * 0.045, P.needle2);
        needle(cr, cx, cy, ang(lv(n.rx)), R * 0.88, R * 0.2, R * 0.055, P.needle);
    }
    hub(cr, cx, cy, R * 0.085, P);
    glare(cr, cx, cy, R, P);
}

// Vertical tape instruments: RAM, ZRAM swap, disk
function tapes(cr, x, y, w, h, d, P, s, font) {
    const fx = x + 22 * s, fy = y + 24 * s, fw = w - 44 * s, fh = h - 48 * s;
    box(cr, fx, fy, fw, fh, 5 * s, P.face, P.bezelHi, 1);
    const m = d.memory, k = d.disk;
    const cols = [
        {label: 'ОЗУ', v: m && m.total ? (m.total - m.available) / m.total : NaN, warn: 0.9, bad: 0.95},
        {label: 'ПОДК.', v: m && m.swapTotal ? (m.swapTotal - m.swapFree) / m.swapTotal : NaN, warn: 0.6, bad: 0.85},
        {label: 'ДИСК', v: k && k.size ? (k.size - k.free) / k.size : NaN, warn: 0.9, bad: 0.95},
    ];
    const cw = fw / cols.length, ty = fy + 30 * s, th = fh - 58 * s;
    cols.forEach((col, i) => {
        const cx = fx + cw * i + cw / 2, tw = 13 * s, tx = cx - tw / 2 + 5 * s;
        for (let t = 0; t <= 10; t++) {
            const yy = ty + th - th * t / 10, major = t % 5 === 0;
            line(cr, tx - (major ? 10 : 6) * s, yy, tx - 2 * s, yy, major ? P.mark : P.markDim, (major ? 1.6 : 1) * s);
        }
        line(cr, tx - 12 * s, ty + th - th * col.warn, tx - 2 * s, ty + th - th * col.warn, LIT.caution, 2 * s);
        box(cr, tx, ty, tw, th, 2 * s, P.bezel);
        if (Number.isFinite(col.v)) {
            const v = Math.max(0, Math.min(1, col.v));
            const color = v >= col.bad ? LIT.alarm : v >= col.warn ? LIT.caution : P.needle;
            box(cr, tx + 2 * s, ty + th - (th - 4 * s) * v - 2 * s, tw - 4 * s, (th - 4 * s) * v, 1 * s, color);
        }
        text(cr, Number.isFinite(col.v) ? String(Math.round(col.v * 100)) : '--', cx, fy + 20 * s, 13 * s, P.mark, font, 1 * s, 'center');
        text(cr, col.label, cx, fy + fh - 10 * s, 9 * s, P.markDim, font, 1 * s, 'center');
    });
    text(cr, '%', fx + fw - 6 * s, fy + 20 * s, 9 * s, P.markDim, font, 0, 'right');
}

// ---------------------------------------------------------------- panel sections
function annunciatorBlock(cr, x, y, w, h, d, P, s, font) {
    box(cr, x, y, w, h, 6 * s, P.housing, P.flangeEdge, 1);
    const cells = annunciators(d);
    const master = masterLevel(cells) || (d.lampTest ? 'alarm' : null);
    // master lamp: СМОТРИ ТАБЛО ("look at the panel")
    const mx = x + 10 * s, my = y + 8 * s, mw = 114 * s, mh = h - 16 * s;
    if (master)
        box(cr, mx - 3 * s, my - 3 * s, mw + 6 * s, mh + 6 * s, 6 * s, [...LIT[master].slice(0, 3), 0.3]);
    box(cr, mx, my, mw, mh, 4 * s, master ? LIT[master] : P.cellOff, P.flangeEdge, 1);
    const mt = master ? LIT_TEXT : P.cellOffText;
    text(cr, 'СМОТРИ', mx + mw / 2, my + mh / 2 - 6 * s, 15 * s, mt, font, 3 * s, 'center');
    text(cr, 'ТАБЛО', mx + mw / 2, my + mh / 2 + 13 * s, 15 * s, mt, font, 3 * s, 'center');
    text(cr, 'MASTER CAUTION', mx + mw / 2, my + mh - 8 * s, 7.5 * s, mt, font, 1 * s, 'center');
    // 2 x 6 cells
    const gx = mx + mw + 14 * s, gap = 6 * s, cols = 6;
    const cw = (x + w - 10 * s - gx - gap * (cols - 1)) / cols, ch = (mh - gap) / 2;
    cells.forEach((c, i) => {
        const cx = gx + (i % cols) * (cw + gap), cy = my + Math.floor(i / cols) * (ch + gap);
        if (c.level)
            box(cr, cx - 2 * s, cy - 2 * s, cw + 4 * s, ch + 4 * s, 4 * s, [...LIT[c.level].slice(0, 3), 0.25]);
        box(cr, cx, cy, cw, ch, 3 * s, c.level ? LIT[c.level] : P.cellOff, P.flangeEdge, 1);
        const tc = c.level ? LIT_TEXT : P.cellOffText;
        text(cr, fit(cr, c.ru, cw - 8 * s, 10.5 * s, font, 0.8 * s), cx + cw / 2, cy + ch / 2 - 1 * s, 10.5 * s, tc, font, 0.8 * s, 'center');
        text(cr, c.en, cx + cw / 2, cy + ch / 2 + 11 * s, 7 * s, tc, font, 0.8 * s, 'center');
    });
    return cells;
}

const SCALE_ROWS = [
    {band: 'ДВ', nums: ['150', '200', '250', '300', '350', '408'], cities: [[0.1, 'МОСКВА'], [0.5, 'ЛОНДОН'], [0.9, 'ВАРШАВА']]},
    {band: 'СВ', nums: ['525', '700', '900', '1100', '1300', '1605'], cities: [[0.1, 'РИГА'], [0.3, 'ПАРИЖ'], [0.7, 'ПРАГА'], [0.9, 'РИМ']]},
    {band: 'КВ', nums: ['5.9', '7.1', '9.5', '11.7', '13.6', '15.1'], cities: [[0.3, 'ТАЛЛИН'], [0.5, 'БЕРЛИН'], [0.7, 'ВЕНА']]},
];

// Now playing, shown as a valve-radio tuning scale: the pointer sweeps across as the track plays
function radio(cr, x, y, w, h, media, now, P, s, font, dark) {
    box(cr, x, y, w, h, 6 * s, P.recess, P.recessEdge, 1);
    placard(cr, x + 10 * s, y + 8 * s, 'РАДИО', 'NOW PLAYING', P, s, font);
    const players = media?.players || [];
    const a = media?.active;
    const playing = a && a.status === 'Playing', paused = a && a.status === 'Paused';
    // ЭФИР (on air) lamp
    const lw = measure(cr, 'ЭФИР · ON AIR', 9 * s, font, 1.2 * s), lx = x + w - 12 * s - lw - 12 * s, ly = y + 17 * s;
    if (playing)
        disc(cr, lx, ly, 9 * s, [...LIT.go.slice(0, 3), 0.3]);
    disc(cr, lx, ly, 5.5 * s, playing ? LIT.go : paused ? LIT.caution : P.cellOff, P.flangeEdge, 1);
    text(cr, 'ЭФИР · ON AIR', lx + 12 * s, ly + 4 * s, 9 * s, P.engrave, font, 1.2 * s);
    // piano keys: one per media player, the playing one pressed
    const kx = x + 12 * s, kw = 78 * s, kh = 22 * s;
    const keys = players.length ? players.slice(0, 3).map(p => ({name: p.name, down: a && p.bus === a.bus}))
        : [{name: 'ДВ'}, {name: 'СВ'}, {name: 'КВ'}];
    keys.forEach((k, i) => {
        const ky = y + 34 * s + i * (kh + 5 * s);
        box(cr, kx, ky + (k.down ? 2 * s : 0), kw, kh, 2 * s, k.down ? P.keyDown : P.key, P.housing, 1);
        if (k.down)
            box(cr, kx, ky + 2 * s, 4 * s, kh, 1 * s, P.pointer);
        text(cr, fit(cr, k.name, kw - 14 * s, 9.5 * s, font, 1 * s), kx + kw / 2 + 2 * s, ky + kh / 2 + 4 * s + (k.down ? 2 * s : 0),
            9.5 * s, dark ? P.engraveStrong : hex('#1C2220'), font, 1 * s, 'center');
    });
    // tuning scale glass
    const gx = x + 100 * s, gy = y + 32 * s, gw = w - 112 * s, gh = 80 * s;
    box(cr, gx, gy, gw, gh, 4 * s, P.glass, P.housing, 1.5 * s);
    const sx0 = gx + 34 * s, sx1 = gx + gw - 12 * s, rh = gh / 3;
    SCALE_ROWS.forEach((row, r) => {
        const ry = gy + rh * r;
        text(cr, row.band, gx + 8 * s, ry + rh * 0.62, 9 * s, P.glassText, font, 1 * s);
        const by = ry + rh - 6 * s;
        line(cr, sx0, by, sx1, by, P.glassDim, 1);
        for (let t = 0; t <= 25; t++) {
            const tx = sx0 + (sx1 - sx0) * t / 25;
            line(cr, tx, by, tx, by - (t % 5 === 0 ? 5 : 2.5) * s, P.glassDim, 1);
        }
        row.nums.forEach((n, i) => text(cr, n, sx0 + (sx1 - sx0) * i / 5, by - 7 * s, 7 * s, P.glassText, font, 0, 'center'));
        row.cities.forEach(([f, name]) => text(cr, name, sx0 + (sx1 - sx0) * f, by - 7 * s, 6.5 * s, P.glassDim, font, 1 * s, 'center'));
    });
    // pointer position = track progress
    let frac = 0, pos = NaN, len = NaN;
    if (a) {
        len = a.length;
        pos = a.position + (playing ? Math.max(0, (now.valueOf() - a.at) / 1000) * (a.rate || 1) : 0);
        if (Number.isFinite(len) && len > 0)
            frac = Math.max(0, Math.min(1, pos / len));
    }
    const px = sx0 + (sx1 - sx0) * frac;
    line(cr, px, gy + 3 * s, px, gy + gh - 3 * s, P.pointer, 2.2 * s);
    // track text
    const ty = y + gh + 58 * s;
    if (a && (a.title || a.artist)) {
        text(cr, fit(cr, a.title || '—', w - 24 * s, 14 * s, font, 1 * s), x + 12 * s, ty, 14 * s, P.readout, font, 1 * s);
        const time = Number.isFinite(len) && len > 0 ? `${fmtClock(pos)} / ${fmtClock(len)}` : Number.isFinite(pos) ? fmtClock(pos) : '';
        const tw = time ? text(cr, time, x + w - 12 * s, ty + 18 * s, 10 * s, P.engrave, font, 1 * s, 'right') : 0;
        text(cr, fit(cr, a.artist || a.name, w - 40 * s - tw, 10 * s, font, 1 * s), x + 12 * s, ty + 18 * s, 10 * s, P.engrave, font, 1 * s);
    } else {
        text(cr, 'НЕТ ВЕЩАНИЯ · NO SIGNAL', x + 12 * s, ty, 12 * s, P.engraveDim, font, 2 * s);
        text(cr, 'Включите музыку или видео · play anything to tune in', x + 12 * s, ty + 18 * s, 9 * s, P.engraveDim, font, 0.8 * s);
    }
}

// Silver spot price as a chart recorder: 24 hours of the panel's own readings in ink on a paper strip
function silver(cr, x, y, w, h, g, P, s, font) {
    box(cr, x, y, w, h, 6 * s, P.recess, P.recessEdge, 1);
    placard(cr, x + 10 * s, y + 8 * s, 'СЕРЕБРО', 'XAG', P, s, font);
    const px = x + 12 * s, py = y + 34 * s, pw = 192 * s, ph = 94 * s;
    box(cr, px, py, pw, ph, 2 * s, P.paper, P.housing, 1);
    for (let i = 1; i < 12; i++)
        line(cr, px + pw * i / 12, py, px + pw * i / 12, py + ph, P.paperGrid, i % 3 ? 0.6 : 1.1);
    for (let i = 1; i < 5; i++)
        line(cr, px, py + ph * i / 5, px + pw, py + ph * i / 5, P.paperGrid, 0.6);
    text(cr, '−24Ч', px + 3 * s, py + ph - 4 * s, 7 * s, P.glassDim, font, 0.5 * s);
    text(cr, 'СЕЙЧАС', px + pw - 3 * s, py + ph - 4 * s, 7 * s, P.glassDim, font, 0.5 * s, 'right');
    const rx = px + pw + 12 * s;
    if (!g || !Number.isFinite(g.usd)) {
        text(cr, 'ОЖИДАНИЕ', rx, y + 74 * s, 11 * s, P.engraveDim, font, 1.5 * s);
        text(cr, 'WAITING', rx, y + 90 * s, 9 * s, P.engraveDim, font, 1.5 * s);
        return;
    }
    const cad = g.fx ? g.usd * g.fx : null, main = cad ?? g.usd, cur = cad ? 'CAD' : 'USD';
    const hist = (g.history || []).filter(p => p.t >= g.now - 24 * 3600e3);
    if (hist.length >= 2) {
        const vals = hist.map(p => p.usd), lo = Math.min(...vals), hi = Math.max(...vals);
        const pad2 = (hi - lo) * 0.15 || 0.5, L = lo - pad2, H = hi + pad2, t0 = g.now - 24 * 3600e3;
        const pt = p => [px + Math.max(0, (p.t - t0) / (24 * 3600e3)) * pw, py + ph - (p.usd - L) / (H - L) * ph];
        cr.newPath();
        hist.forEach((p, i) => {
            const [qx, qy] = pt(p);
            if (i)
                cr.lineTo(qx, qy);
            else
                cr.moveTo(qx, qy);
        });
        cr.setLineWidth(1.6 * s);
        src(cr, P.ink);
        cr.stroke();
        const [ex, ey] = pt(hist[hist.length - 1]);   // the pen
        cr.newPath();
        cr.moveTo(ex, ey);
        cr.lineTo(ex + 7 * s, ey - 4 * s);
        cr.lineTo(ex + 7 * s, ey + 4 * s);
        cr.closePath();
        src(cr, P.ink);
        cr.fill();
        const ch = (g.usd - hist[0].usd) / hist[0].usd * 100;
        text(cr, `24Ч ${ch >= 0 ? '+' : '−'}${Math.abs(ch).toFixed(2)}%`, x + w - 12 * s, y + 21 * s, 10 * s, ch >= 0 ? P.up : P.down, font, 1 * s, 'right');
    } else {
        text(cr, 'ЗАПИСЬ ИДЁТ', px + pw / 2, py + ph / 2, 9 * s, P.glassDim, font, 1.5 * s, 'center');
    }
    text(cr, main.toFixed(2), rx, y + 66 * s, 24 * s, P.readout, font, 1 * s);
    text(cr, `${cur} / OZ`, rx, y + 82 * s, 9.5 * s, P.engrave, font, 1.5 * s);
    text(cr, `${(main / GRAMS_PER_OZT).toFixed(2)} ${cur}/Г`, rx, y + 104 * s, 10 * s, P.engrave, font, 1 * s);
    text(cr, `${g.usd.toFixed(2)} USD/OZ`, rx, y + 120 * s, 10 * s, P.engrave, font, 1 * s);
    const when = g.time ? `${pad(g.time.getHours())}:${pad(g.time.getMinutes())}` : '--:--';
    text(cr, `ОТСЧЁТ ${when}${g.stale ? ' · НЕТ СВЯЗИ' : ''}  ·  ОРИЕНТИРОВОЧНО · INDICATIVE`, px, y + h - 12 * s, 8 * s, P.engraveDim, font, 1 * s);
}

function operations(cr, x, y, w, h, d, P, s, font) {
    box(cr, x, y, w, h, 6 * s, P.recess, P.recessEdge, 1);
    placard(cr, x + 10 * s, y + 8 * s, 'ОПЕРАЦИИ', 'OPERATIONS', P, s, font);
    if (Number.isFinite(d.uptime))
        text(cr, `НАЛЁТ · UPTIME  ${fmtDuration(d.uptime / 3600)}`, x + w - 12 * s, y + 21 * s, 9.5 * s, P.engrave, font, 1.5 * s, 'right');
    const procs = d.procs || [];
    const ops = detectOperations(procs);
    const lx = x + 14 * s;
    let ly = y + 50 * s;
    if (ops.length) {
        let ox = lx;
        ops.slice(0, 3).forEach(o => {
            disc(cr, ox + 4 * s, ly - 4 * s, 4 * s, LIT.caution);
            ox += 14 * s + text(cr, o, ox + 12 * s, ly, 11 * s, P.readout, font, 1.2 * s) + 16 * s;
        });
    } else {
        text(cr, 'НЕТ АКТИВНЫХ ОПЕРАЦИЙ · IDLE', lx, ly, 11 * s, P.engraveDim, font, 1.5 * s);
    }
    ly += 8 * s;
    procs.filter(p => p.name !== 'top').slice(0, 3).forEach(p => {
        ly += 22 * s;
        text(cr, fit(cr, p.name, 200 * s, 11 * s, font, 1 * s), lx, ly, 11 * s, P.engrave, font, 1 * s);
        const bx = lx + 214 * s, bw = w - 28 * s - 214 * s - 52 * s;
        box(cr, bx, ly - 10 * s, bw, 9 * s, 1.5 * s, P.face);
        box(cr, bx + 1 * s, ly - 9 * s, Math.max(0, (bw - 2 * s) * Math.min(1, p.cpu / 100)), 7 * s, 1 * s, p.cpu > 80 ? LIT.caution : P.needle);
        text(cr, `${p.cpu.toFixed(0)}%`, x + w - 14 * s, ly, 11 * s, P.engrave, font, 1 * s, 'right');
    });
}

function moon(cr, x, y, w, h, now, P, s, font) {
    box(cr, x, y, w, h, 6 * s, P.recess, P.recessEdge, 1);
    placard(cr, x + 10 * s, y + 8 * s, 'ЛУНА', 'MOON', P, s, font);
    const mo = moonInfo(now);
    const r = 36 * s, mx = x + 22 * s + r, my = y + 38 * s + r;
    disc(cr, mx, my, r + 7 * s, P.bezel, P.bezelHi, 1);   // porthole
    disc(cr, mx, my, r, P.moonDark);
    cr.newPath();
    const side = mo.waxing ? 1 : -1;
    for (let i = 0; i <= 40; i++) {
        const a = -PI / 2 + PI * i / 40, px = mx + side * r * Math.cos(a), py = my + r * Math.sin(a);
        if (i)
            cr.lineTo(px, py);
        else
            cr.moveTo(px, py);
    }
    for (let i = 40; i >= 0; i--) {
        const a = -PI / 2 + PI * i / 40;
        cr.lineTo(mx + side * mo.k * r * Math.cos(a), my + r * Math.sin(a));
    }
    cr.closePath();
    src(cr, P.moonLit);
    cr.fill();
    const tx = mx + r + 22 * s;
    text(cr, fit(cr, mo.name, x + w - 12 * s - tx, 12 * s, font, 1.5 * s), tx, y + 58 * s, 12 * s, P.readout, font, 1.5 * s);
    text(cr, mo.nameEn, tx, y + 74 * s, 8.5 * s, P.engrave, font, 1.2 * s);
    text(cr, `${Math.round(mo.lit * 100)}%`, tx, y + 104 * s, 22 * s, P.readout, font, 1.5 * s);
    text(cr, `ПОЛНОЛУНИЕ ${mo.nextFull.getDate()}.${MONTHS[mo.nextFull.getMonth()]}`, tx, y + 122 * s, 9 * s, P.engrave, font, 1.2 * s);
}

function dataPlate(cr, x, y, w, h, sys, P, s, font) {
    box(cr, x, y, w, h, 3 * s, P.metal, P.metalEdge, 1);
    disc(cr, x + 12 * s, y + h / 2, 3.5 * s, P.metalEdge);
    disc(cr, x + w - 12 * s, y + h / 2, 3.5 * s, P.metalEdge);
    const parts = [['ПЭТРЭЛ', '']];
    if (sys?.model)
        parts.push(['ИЗДЕЛИЕ', sys.model]);
    if (sys?.kernel)
        parts.push(['ЯДРО', sys.kernel.replace(/\.(x86_64|aarch64)$/, '')]);
    if (sys?.bios)
        parts.push(['BIOS', sys.bios]);
    if (sys?.os)
        parts.push(['СИСТЕМА', sys.os]);
    const str = parts.map(([k, v]) => v ? `${k} ${v}` : k).join('  ·  ').toUpperCase();
    text(cr, fit(cr, str, w - 50 * s, 10 * s, font, 1.2 * s), x + 26 * s, y + h / 2 + 4 * s, 10 * s, P.metalText, font, 1.2 * s);
}

// ---------------------------------------------------------------- the panel
// d = data object assembled by the extension (any field may be missing)
export function drawPanel(cr, d, opts) {
    const s = opts.scale, font = opts.font, dark = opts.dark;
    const P = palette(dark);
    const ox = opts.ox || 0, oy = opts.oy || 0;
    const X = v => ox + v * s, Y = v => oy + v * s;

    // the panel itself, with Dzus fasteners
    box(cr, X(0), Y(0), PANEL.w * s, PANEL.h * s, 14 * s, P.panel, P.panelEdge, 1.5 * s);
    box(cr, X(5), Y(5), (PANEL.w - 10) * s, (PANEL.h - 10) * s, 10 * s, null, P.panelHi, 0.8 * s);
    [[14, 14], [PANEL.w - 14, 14], [14, PANEL.h - 14], [PANEL.w - 14, PANEL.h - 14], [14, 404], [PANEL.w - 14, 404]]
        .forEach(([fx, fy], i) => screw(cr, X(fx), Y(fy), 5 * s, 0.7 + i * 1.7, P));

    annunciatorBlock(cr, X(28), Y(22), 892 * s, 98 * s, d, P, s, font);

    // gauges
    const G = 214, gy = 158, R = G * 0.4 * s;
    const gauges = [
        {x: 28, ru: 'ПРОЦЕССОР', en: 'CPU', draw: (cx, cy) => cpuGauge(cr, cx, cy, R, d.cpu || {}, P, s, font),
            read: () => {
                const c = d.cpu || {};
                const parts = [Number.isFinite(c.load) ? `${Math.round(c.load)}%` : '--%', Number.isFinite(c.temp) ? `${Math.round(c.temp)} °C` : '-- °C'];
                if (Number.isFinite(c.fan))
                    parts.push(`ВЕНТ ${Math.round(c.fan)}`);
                return parts.join(' · ');
            }},
        {x: 258, ru: 'ТОПЛИВО', en: 'BATTERY', draw: (cx, cy) => fuelGauge(cr, cx, cy, R, d.battery, P, s, font),
            read: () => {
                const b = d.battery;
                if (!b)
                    return 'НЕТ БАТАРЕИ';
                const st = b.state === 'charging' ? 'ЗАРЯД' : b.state === 'discharging' ? 'РАЗРЯД' : 'СЕТЬ';
                return `${Math.round(b.percent)}% · ${st}${Number.isFinite(b.watts) && b.watts > 0.5 ? ` · ${b.watts.toFixed(1)} ВТ` : ''}`;
            }},
        {x: 488, ru: 'СВЯЗЬ', en: 'NETWORK', draw: (cx, cy) => netGauge(cr, cx, cy, R, d.net, P, s, font),
            read: () => d.link === false ? 'НЕТ СВЯЗИ' : d.net ? `↓ ${fmtRate(d.net.rx)} · ↑ ${fmtRate(d.net.tx)}` : '--'},
    ];
    for (const [i, g] of gauges.entries()) {
        text(cr, `${g.ru} · ${g.en}`, X(g.x + G / 2), Y(gy - 10), 10.5 * s, P.engraveStrong, font, 2 * s, 'center');
        flange(cr, X(g.x), Y(gy), G * s, G * s, P, s, i);
        g.draw(X(g.x + G / 2), Y(gy + G / 2));
        counter(cr, X(g.x + 14), Y(gy + G + 8), (G - 28) * s, 22 * s, g.read(), P, s, font);
    }
    // memory tapes
    {
        const tx = 718, tw = 202, m = d.memory, k = d.disk;
        text(cr, 'ЗАПАС · RESERVES', X(tx + tw / 2), Y(gy - 10), 10.5 * s, P.engraveStrong, font, 2 * s, 'center');
        flange(cr, X(tx), Y(gy), tw * s, G * s, P, s, 3);
        tapes(cr, X(tx), Y(gy), tw * s, G * s, d, P, s, font);
        const gb = v => (v / 1073741824).toFixed(1);
        const parts = [];
        if (k && k.size)
            parts.push(`ДИСК СВОБ. ${Math.round(k.free / 1e9)} ГБ`);
        else if (m && m.total)
            parts.push(`ОЗУ ${gb(m.total - m.available)} ГБ`);
        const read = parts.join(' · ') || '--';
        counter(cr, X(tx + 14), Y(gy + G + 8), (tw - 28) * s, 22 * s, read, P, s, font);
    }

    radio(cr, X(28), Y(420), 532 * s, 160 * s, d.media, d.now, P, s, font, dark);
    silver(cr, X(576), Y(420), 344 * s, 160 * s, d.silver ? {...d.silver, now: d.now.valueOf()} : null, P, s, font);
    operations(cr, X(28), Y(596), 532 * s, 138 * s, d, P, s, font);
    moon(cr, X(576), Y(596), 344 * s, 138 * s, d.now, P, s, font);
    dataPlate(cr, X(28), Y(750), 892 * s, 30 * s, d.sys, P, s, font);
}
JS
  cat > "$EXT_DIR/$DIAL_UUID/extension.js" <<'JS'
// Petrel dial and instrument panel: a working 24-hour solar clock and a cockpit-style panel of live
// system readouts, drawn on the desktop behind your windows. Part of bureau-theme.sh.
// Settings live in config.json next to this file.
import GLib from 'gi://GLib';
import Gio from 'gi://Gio';
import St from 'gi://St';
import Clutter from 'gi://Clutter';
import Soup from 'gi://Soup?version=3.0';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import * as PanelMenu from 'resource:///org/gnome/shell/ui/panelMenu.js';
import * as PopupMenu from 'resource:///org/gnome/shell/ui/popupMenu.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';
import {drawDial, sunTimes} from './dial.js';
import {drawPanel, parseTop, parseMeminfo, parseNetDev, cmpVersion, annunciators, masterLevel, fmtDuration, PANEL} from './panel.js';

const DEFAULTS = {
    latitude: 49.28, longitude: -123.12,   // for sunrise and sunset
    x: 0.729, y: 0.435, radius: 0.215,     // dial position and size (fractions of the screen)
    seconds: true,                         // running seconds bead on the dial
    panel: true,                           // instrument panel on the left
    silver: true,                          // fetch the silver spot price (xaus.com, every 15 minutes)
    currency: 'CAD',
    autoDayNight: true,                    // switch Day/Night at local sunrise and sunset
    cautionLamp: true,                     // СМОТРИ ТАБЛО lamp in the top bar when something needs attention
    cautionSound: true,                    // warning chime when a red lamp comes on
    preflight: true,                       // lamp test and pre-flight check once per login
    font: 'OpenGost Type B TT',
};
// Remembered for the whole login session (it survives lock/unlock, which re-enables extensions)
let lastAutoScheme = null;
let sessionStarted = false;
const BOX = 2.7;
const SILVER_URL = 'https://xaus.com/api/v1/spot?currency=';
const LAMP_COLORS = {caution: '#EDA93A', alarm: '#E8452F'};
const decoder = new TextDecoder();

function readText(path) {
    try {
        const [ok, bytes] = GLib.file_get_contents(path);
        return ok ? decoder.decode(bytes).trim() : null;
    } catch (e) {
        return null;
    }
}
const readNum = path => {
    const t = readText(path);
    return t === null ? NaN : parseFloat(t);
};
function listDir(path) {
    const out = [];
    try {
        const en = Gio.File.new_for_path(path).enumerate_children('standard::name', Gio.FileQueryInfoFlags.NONE, null);
        let info;
        while ((info = en.next_file(null)))
            out.push(info.get_name());
        en.close(null);
    } catch (e) { /* missing or unreadable */ }
    return out;
}
const exists = path => GLib.file_test(path, GLib.FileTest.EXISTS);

export default class PetrelDial extends Extension {
    enable() {
        this._cfg = {...DEFAULTS, ...this._readConfig()};
        const group = Main.layoutManager._backgroundGroup;
        if (!group)
            return;   // GNOME changed its internals: do nothing rather than break anything
        this._group = group;
        this._iface = new Gio.Settings({schema_id: 'org.gnome.desktop.interface'});
        this._dark = () => this._iface.get_string('color-scheme') === 'prefer-dark';
        this._sources = [];

        // dial
        this._dial = new St.DrawingArea({reactive: false});
        this._dial.connect('repaint', a => this._repaintDial(a));
        group.add_child(this._dial);

        // instrument panel
        if (this._cfg.panel) {
            this._data = {now: new Date()};
            this._prevCpu = null;
            this._prevNet = null;
            this._alarmsOn = new Set();
            this._panel = new St.DrawingArea({reactive: false});
            this._panel.connect('repaint', a => this._repaintPanel(a));
            group.add_child(this._panel);
            if (this._cfg.cautionLamp)
                this._buildLamp();
            try {
                // GNOME 47+ reaches the backend through the stage; older versions through Clutter
                const backend = global.stage?.context?.get_backend?.() ?? global.stage?.get_context?.()?.get_backend?.() ??
                    Clutter.get_default_backend();
                this._keymap = backend.get_default_seat().get_keymap();
                this._capsId = this._keymap.connect('state-changed', () => this._readCaps());
                this._readCaps();
            } catch (e) {
                this._keymap = null;
            }
            this._cacheFile = GLib.build_filenamev([GLib.get_user_cache_dir(), 'petrel-panel', 'silver.json']);
            this._loadSilverCache();
            this._readSystem();
            this._findGpu();
            this._pollKernel();
            this._pollFast();
            this._pollDisk();
            this._pollProcs();
            this._pollMedia();
            this._every(3, () => this._pollFast());
            this._every(3, () => this._pollMedia());
            this._every(60, () => {
                this._pollDisk();
                this._findGpu();
            });
            this._every(10, () => this._pollProcs());
            this._every(600, () => this._pollKernel());
            if (this._cfg.silver) {
                this._session = new Soup.Session({timeout: 20, user_agent: 'petrel-panel/1.0 (GNOME desktop readout)'});
                this._pollSilver();
                this._every(15 * 60, () => this._pollSilver());
            }
            // Once per login: a lamp test (every lamp lights for a moment), then a pre-flight summary
            if (this._cfg.preflight && !sessionStarted) {
                this._once(1500, () => {
                    this._data.lampTest = true;
                    this._panel?.queue_repaint();
                });
                this._once(4500, () => {
                    this._data.lampTest = false;
                    this._updateCaution();
                    this._panel?.queue_repaint();
                });
                this._once(12000, () => this._preflight());
            }
            sessionStarted = true;
        }

        this._schemeId = this._iface.connect('changed::color-scheme', () => this._redraw());
        this._autoScheme();
        this._every(60, () => this._autoScheme());
        this._monId = Main.layoutManager.connect('monitors-changed', () => this._place());
        this._place();
        this._every(this._cfg.seconds ? 1 : 15, () => {
            this._dial?.queue_repaint();
            return true;
        });
    }

    _every(seconds, fn) {
        const id = GLib.timeout_add_seconds(GLib.PRIORITY_DEFAULT, seconds, () => {
            try {
                fn();
            } catch (e) {
                console.warn(`Petrel: ${e}`);
            }
            return GLib.SOURCE_CONTINUE;
        });
        this._sources.push(id);
    }

    _once(ms, fn) {
        const id = GLib.timeout_add(GLib.PRIORITY_DEFAULT, ms, () => {
            this._sources = this._sources.filter(x => x !== id);
            try {
                fn();
            } catch (e) {
                console.warn(`Petrel: ${e}`);
            }
            return GLib.SOURCE_REMOVE;
        });
        this._sources.push(id);
    }

    _readConfig() {
        const t = readText(GLib.build_filenamev([this.path, 'config.json']));
        try {
            return t ? JSON.parse(t) : {};
        } catch (e) {
            console.warn(`Petrel: config.json unreadable (${e}); using defaults`);
            return {};
        }
    }

    _sunToday(now) {
        const key = now.toDateString();
        if (this._sunKey !== key) {   // sunrise and sunset change once a day
            this._sun = sunTimes(now, this._cfg.latitude, this._cfg.longitude);
            this._sunKey = key;
        }
        return this._sun;
    }

    _autoScheme() {
        if (!this._cfg.autoDayNight || !this._iface)
            return;
        const now = new Date();
        const sun = this._sunToday(now);
        const h = now.getHours() + now.getMinutes() / 60;
        const day = sun && sun.rise !== null && sun.set !== null ? h >= sun.rise && h < sun.set : Boolean(sun?.polarDay);
        const want = day ? 'default' : 'prefer-dark';
        if (want === lastAutoScheme)
            return;   // no sunrise/sunset since we last switched: leave any manual choice alone
        lastAutoScheme = want;
        if (this._iface.get_string('color-scheme') !== want)
            this._iface.set_string('color-scheme', want);
    }

    _redraw() {
        this._dial?.queue_repaint();
        this._panel?.queue_repaint();
    }

    _place() {
        const m = Main.layoutManager.primaryMonitor;
        if (!m || !this._dial)
            return;
        const R = m.height * this._cfg.radius;
        const size = Math.ceil(R * BOX);
        this._dial.set_size(size, size);
        this._dial.set_position(Math.round(m.x + m.width * this._cfg.x - size / 2),
            Math.round(m.y + m.height * this._cfg.y - size / 2));
        if (this._panel) {
            this._scale = Math.min(m.width / 1920, m.height / 1080);
            this._panel.set_size(Math.ceil(PANEL.w * this._scale) + 2, Math.ceil(PANEL.h * this._scale) + 2);
            this._panel.set_position(Math.round(m.x + PANEL.x * this._scale), Math.round(m.y + PANEL.y * this._scale));
        }
        // GNOME rebuilds the wallpaper layer when screens change; keep our drawings above it
        if (this._raiseId)
            GLib.source_remove(this._raiseId);
        this._raiseId = GLib.idle_add(GLib.PRIORITY_DEFAULT_IDLE, () => {
            this._raiseId = 0;
            for (const a of [this._panel, this._dial]) {
                if (a && this._group)
                    this._group.set_child_above_sibling(a, null);
            }
            return GLib.SOURCE_REMOVE;
        });
        this._redraw();
    }

    // ------------------------------------------------------------ master caution (top bar)
    _buildLamp() {
        this._lamp = new PanelMenu.Button(0.0, 'Petrel master caution', false);
        this._lampLabel = new St.Label({text: 'СМОТРИ ТАБЛО', y_align: Clutter.ActorAlign.CENTER});
        this._lamp.add_child(this._lampLabel);
        this._lamp.visible = false;
        Main.panel.addToStatusArea('petrel-caution', this._lamp, 0, 'right');
        this._lampKey = '';
    }

    _updateCaution() {
        const d = this._data;
        if (!d || d.lampTest)
            return;
        const cells = annunciators(d);
        const lit = cells.filter(c => c.level === 'caution' || c.level === 'alarm');
        const level = masterLevel(cells);
        // chime once whenever a red lamp comes on
        const alarms = new Set(cells.filter(c => c.level === 'alarm').map(c => c.id));
        const fresh = [...alarms].some(id => !this._alarmsOn.has(id));
        this._alarmsOn = alarms;
        if (fresh && this._cfg.cautionSound) {
            try {
                global.display.get_sound_player().play_from_theme('dialog-warning', 'Petrel: master caution', null);
            } catch (e) { /* no sound player */ }
        }
        if (!this._lamp)
            return;
        const key = `${level}|${lit.map(c => `${c.id}:${c.level}:${c.why}`).join(';')}`;
        if (key === this._lampKey)
            return;
        this._lampKey = key;
        this._lamp.visible = Boolean(level);
        if (!level)
            return;
        this._lampLabel.set_style(`background-color: ${LAMP_COLORS[level]}; color: #15110B; border-radius: 3px; padding: 1px 8px; ` +
            `font-family: "${this._cfg.font}"; font-weight: bold; letter-spacing: 1px;`);
        this._lamp.menu.removeAll();
        for (const c of lit) {
            const item = new PopupMenu.PopupMenuItem(`${c.level === 'alarm' ? '■' : '□'}  ${c.ru} — ${c.why}`, {reactive: false});
            this._lamp.menu.addMenuItem(item);
        }
    }

    _preflight() {
        const d = this._data;
        if (!d)
            return;
        const cells = annunciators({...d, lampTest: false});
        const issues = cells.filter(c => c.level === 'caution' || c.level === 'alarm' || c.id === 'reboot' && c.level);
        const lines = [];
        const b = d.battery;
        if (b && Number.isFinite(b.percent)) {
            lines.push(b.state === 'discharging'
                ? `Топливо ${Math.round(b.percent)}% · остаток ${fmtDuration(b.hoursLeft)}`
                : `Топливо ${Math.round(b.percent)}% · внешнее питание`);
        }
        if (d.disk?.size)
            lines.push(`Диск: свободно ${Math.round(d.disk.free / 1e9)} ГБ`);
        if (Number.isFinite(d.cpu?.temp))
            lines.push(`Процессор ${Math.round(d.cpu.temp)} °C`);
        lines.push(d.link === false ? 'Связи нет' : 'Связь есть');
        for (const c of issues)
            lines.push(`${c.ru}: ${c.why}`);
        const verdict = issues.length ? `ЗАМЕЧАНИЙ: ${issues.length} · ${issues.length} TO CHECK` : 'К ВЫЛЕТУ ГОТОВ · READY';
        try {
            Main.notify(`Предполётный контроль · ${verdict}`, lines.join('\n'));
        } catch (e) {
            console.warn(`Petrel: pre-flight notice: ${e}`);
        }
    }

    // ------------------------------------------------------------ data
    _readCaps() {
        if (!this._keymap || !this._data)
            return;
        const caps = this._keymap.get_caps_lock_state();
        if (caps !== this._data.caps) {
            this._data.caps = caps;
            this._updateCaution();
            this._panel?.queue_repaint();
        }
    }

    _readSystem() {
        const model = (readText('/sys/class/dmi/id/product_name') || '').split('_')[0].trim();
        const bios = readText('/sys/class/dmi/id/bios_version');
        const kernel = readText('/proc/sys/kernel/osrelease');
        let os = null;
        const rel = readText('/etc/os-release');
        if (rel) {
            const v = k => (rel.match(new RegExp(`^${k}="?([^"\\n]*)"?`, 'm')) || [])[1];
            os = [v('NAME'), v('VERSION_ID')].filter(Boolean).join(' ') || null;
        }
        this._data.sys = {model: model || null, bios, kernel, os, host: GLib.get_host_name()};
    }

    // The NVIDIA card, if the system currently exposes it (supergfxctl can remove it in Integrated mode)
    _findGpu() {
        this._gpuPath = null;
        for (const dev of listDir('/sys/bus/pci/devices')) {
            const p = `/sys/bus/pci/devices/${dev}`;
            if (readText(`${p}/vendor`) === '0x10de' && (readText(`${p}/class`) || '').startsWith('0x03')) {
                this._gpuPath = p;
                break;
            }
        }
    }

    // A newer kernel installed than the one running means updates are waiting for a restart
    _pollKernel() {
        const running = readText('/proc/sys/kernel/osrelease');
        const installed = listDir('/lib/modules').filter(v => exists(`/lib/modules/${v}/vmlinuz`));
        installed.sort(cmpVersion);
        const newest = installed[installed.length - 1];
        this._data.rebootDue = running && newest && cmpVersion(newest, running) > 0 ? newest : null;
    }

    _pollFast() {
        const d = this._data;
        d.now = new Date();
        // battery and mains
        let bat = null, acOnline = null;
        for (const name of listDir('/sys/class/power_supply')) {
            const p = `/sys/class/power_supply/${name}`;
            const type = readText(`${p}/type`);
            if (type === 'Battery' && !bat) {
                const pct = readNum(`${p}/capacity`);
                const status = (readText(`${p}/status`) || '').toLowerCase();
                let now = readNum(`${p}/energy_now`), full = readNum(`${p}/energy_full`), rate = readNum(`${p}/power_now`);
                let watts = rate / 1e6;
                if (!Number.isFinite(now)) {
                    now = readNum(`${p}/charge_now`);
                    full = readNum(`${p}/charge_full`);
                    rate = readNum(`${p}/current_now`);
                    watts = rate * readNum(`${p}/voltage_now`) / 1e12;
                }
                let hoursLeft = NaN;
                if (rate > 0)
                    hoursLeft = status === 'charging' ? (full - now) / rate : now / rate;
                bat = {percent: pct, state: status === 'charging' ? 'charging' : status === 'discharging' ? 'discharging' : 'full', hoursLeft, watts};
            } else if (type === 'Mains') {
                acOnline = readText(`${p}/online`) === '1';
            }
        }
        if (bat) {
            if (acOnline && bat.state === 'discharging')
                bat.state = 'full';
            bat.ac = acOnline === null ? bat.state !== 'discharging' : acOnline;
        }
        d.battery = bat;
        d.ac = acOnline;

        // CPU temperature: Intel "coretemp" package sensor, else the x86 package thermal zone, else the hottest zone
        let temp = NaN, fan = NaN;
        const hwmons = listDir('/sys/class/hwmon');
        for (const h of hwmons) {
            const name = readText(`/sys/class/hwmon/${h}/name`);
            if (name === 'coretemp' && !Number.isFinite(temp))
                temp = readNum(`/sys/class/hwmon/${h}/temp1_input`) / 1000;
            if ((name === 'asus' || !Number.isFinite(fan)) && exists(`/sys/class/hwmon/${h}/fan1_input`)) {
                const f = readNum(`/sys/class/hwmon/${h}/fan1_input`);
                if (Number.isFinite(f))
                    fan = f;
            }
        }
        for (let i = 0; i < 16 && !Number.isFinite(temp); i++) {
            if (readText(`/sys/class/thermal/thermal_zone${i}/type`) === 'x86_pkg_temp')
                temp = readNum(`/sys/class/thermal/thermal_zone${i}/temp`) / 1000;
        }
        if (!Number.isFinite(temp)) {
            let hot = -Infinity;
            for (let i = 0; i < 16; i++)
                hot = Math.max(hot, readNum(`/sys/class/thermal/thermal_zone${i}/temp`) / 1000 || -Infinity);
            if (Number.isFinite(hot))
                temp = hot;
        }

        // CPU load from /proc/stat deltas
        let load = NaN;
        const stat = readText('/proc/stat');
        if (stat) {
            const f = stat.split('\n')[0].trim().split(/\s+/).slice(1).map(Number);
            const idle = f[3] + (f[4] || 0), total = f.reduce((a, b) => a + b, 0);
            if (this._prevCpu) {
                const dt = total - this._prevCpu.total, di = idle - this._prevCpu.idle;
                if (dt > 0)
                    load = (1 - di / dt) * 100;
            }
            this._prevCpu = {total, idle};
        }
        d.cpu = {temp, load, fan};

        const mem = readText('/proc/meminfo');
        d.memory = mem ? parseMeminfo(mem) : null;
        const up = readText('/proc/uptime');
        d.uptime = up ? parseFloat(up.split(' ')[0]) : NaN;

        // network throughput and whether there is a route out at all
        const dev = readText('/proc/net/dev');
        if (dev) {
            const n = parseNetDev(dev), t = GLib.get_monotonic_time() / 1e6;
            if (this._prevNet && t > this._prevNet.t) {
                const dt = t - this._prevNet.t;
                d.net = {rx: Math.max(0, (n.rx - this._prevNet.rx) / dt), tx: Math.max(0, (n.tx - this._prevNet.tx) / dt)};
            }
            this._prevNet = {...n, t};
        }
        const r4 = readText('/proc/net/route') || '', r6 = readText('/proc/net/ipv6_route') || '';
        d.link = r4.split('\n').slice(1).some(l => l.split(/\s+/)[1] === '00000000') ||
            r6.split('\n').some(l => {
                const f = l.trim().split(/\s+/);
                return f[0] === '00000000000000000000000000000000' && f[1] === '00' && f[9] && f[9] !== 'lo';
            });

        d.profile = readText('/sys/firmware/acpi/platform_profile');
        d.dgpu = this._gpuPath ? readText(`${this._gpuPath}/power/runtime_status`) : null;

        // microphone: any ALSA capture stream running
        let mic = false;
        for (const card of listDir('/proc/asound').filter(n => /^card\d+$/.test(n))) {
            for (const pcm of listDir(`/proc/asound/${card}`).filter(n => /^pcm\d+c$/.test(n))) {
                for (const sub of listDir(`/proc/asound/${card}/${pcm}`).filter(n => /^sub\d+$/.test(n))) {
                    if (/state:\s*RUNNING/.test(readText(`/proc/asound/${card}/${pcm}/${sub}/status`) || ''))
                        mic = true;
                }
            }
        }
        d.mic = mic;

        this._updateCaution();
        this._panel?.queue_repaint();
    }

    _pollDisk() {
        try {
            const info = Gio.File.new_for_path('/').query_filesystem_info('filesystem::size,filesystem::free', null);
            this._data.disk = {size: info.get_attribute_uint64('filesystem::size'), free: info.get_attribute_uint64('filesystem::free')};
        } catch (e) {
            this._data.disk = null;
        }
    }

    _pollProcs() {
        // `top` twice, half a second apart: the second sample gives current CPU use. Runs in the background.
        if (this._topRunning)
            return;
        try {
            const launcher = new Gio.SubprocessLauncher({flags: Gio.SubprocessFlags.STDOUT_PIPE | Gio.SubprocessFlags.STDERR_SILENCE});
            launcher.setenv('LC_ALL', 'C', true);
            const proc = launcher.spawnv(['top', '-b', '-n', '2', '-d', '0.5', '-o', '%CPU', '-w', '512']);
            this._topRunning = true;
            proc.communicate_utf8_async(null, null, (p, res) => {
                this._topRunning = false;
                try {
                    const [, out] = p.communicate_utf8_finish(res);
                    if (this._data) {
                        this._data.procs = parseTop(out || '').filter(x => x.cpu > 0);
                        this._updateCaution();
                    }
                    this._panel?.queue_repaint();
                } catch (e) {
                    console.warn(`Petrel: top: ${e}`);
                }
            });
        } catch (e) {
            this._topRunning = false;
        }
    }

    // Now playing: any media player on the session bus (MPRIS) - VLC, Firefox, Spotify...
    _pollMedia() {
        if (this._mediaBusy || !this._data)
            return;
        this._mediaBusy = true;
        const bus = Gio.DBus.session;
        const done = players => {
            this._mediaBusy = false;
            if (!this._data)
                return;
            const order = {Playing: 0, Paused: 1};
            const ranked = [...players].sort((a, b) => (order[a.status] ?? 2) - (order[b.status] ?? 2));
            const active = ranked[0] && ranked[0].status !== 'Stopped' ? ranked[0] : null;
            this._data.media = {players: players.map(p => ({bus: p.bus, name: p.name, status: p.status})), active};
            this._panel?.queue_repaint();
        };
        bus.call('org.freedesktop.DBus', '/org/freedesktop/DBus', 'org.freedesktop.DBus', 'ListNames', null,
            new GLib.VariantType('(as)'), Gio.DBusCallFlags.NONE, 1000, null, (conn, res) => {
                let names = [];
                try {
                    names = conn.call_finish(res).deepUnpack()[0].filter(n => n.startsWith('org.mpris.MediaPlayer2.')).sort();
                } catch (e) {
                    done([]);
                    return;
                }
                if (!names.length) {
                    done([]);
                    return;
                }
                const players = [];
                let pending = names.length;
                for (const name of names) {
                    bus.call(name, '/org/mpris/MediaPlayer2', 'org.freedesktop.DBus.Properties', 'GetAll',
                        new GLib.Variant('(s)', ['org.mpris.MediaPlayer2.Player']), new GLib.VariantType('(a{sv})'),
                        Gio.DBusCallFlags.NONE, 1000, null, (c2, r2) => {
                            try {
                                const props = c2.call_finish(r2).recursiveUnpack()[0];
                                const meta = props.Metadata || {};
                                const artist = Array.isArray(meta['xesam:artist']) ? meta['xesam:artist'].join(', ') : meta['xesam:artist'];
                                players.push({
                                    bus: name,
                                    name: name.slice('org.mpris.MediaPlayer2.'.length).split('.')[0].toUpperCase(),
                                    status: props.PlaybackStatus || 'Stopped',
                                    title: meta['xesam:title'] || '',
                                    artist: artist || meta['xesam:album'] || '',
                                    length: Number(meta['mpris:length']) / 1e6,
                                    position: Number(props.Position) / 1e6,
                                    rate: Number(props.Rate) || 1,
                                    at: Date.now(),
                                });
                            } catch (e) { /* player went away */ }
                            if (--pending === 0)
                                done(players);
                        });
                }
            });
    }

    _loadSilverCache() {
        const t = readText(this._cacheFile);
        try {
            const c = t ? JSON.parse(t) : null;
            if (c && Number.isFinite(c.usd))
                this._data.silver = {usd: c.usd, fx: c.fx, time: new Date(c.time), history: c.history || [], stale: true};
        } catch (e) { /* ignore */ }
    }

    _pollSilver() {
        const msg = Soup.Message.new('GET', SILVER_URL + encodeURIComponent(this._cfg.currency));
        if (!msg)
            return;
        this._session.send_and_read_async(msg, GLib.PRIORITY_DEFAULT, null, (session, res) => {
            try {
                const bytes = session.send_and_read_finish(res);
                if (msg.get_status() !== 200)
                    throw new Error(`HTTP ${msg.get_status()}`);
                const j = JSON.parse(decoder.decode(bytes.get_data()));
                const usd = Number(j.silver_usd_oz), fx = Number(j.fx_rate);
                if (!Number.isFinite(usd))
                    throw new Error('no silver price in response');
                const prev = this._data.silver?.history || [];
                const now = Date.now();
                const history = prev.filter(h => h.t >= now - 26 * 3600e3).concat([{t: now, usd}]);
                const cur = String(this._cfg.currency).toUpperCase();
                this._data.silver = {usd, fx: cur === 'USD' || !Number.isFinite(fx) ? null : fx, time: new Date(), history, stale: false};
                GLib.mkdir_with_parents(GLib.path_get_dirname(this._cacheFile), 0o700);
                GLib.file_set_contents(this._cacheFile, new TextEncoder().encode(JSON.stringify({usd, fx: this._data.silver.fx, time: now, history})));
            } catch (e) {
                if (this._data?.silver)
                    this._data.silver.stale = true;
                console.warn(`Petrel: silver price: ${e}`);
            }
            this._panel?.queue_repaint();
        });
    }

    // ------------------------------------------------------------ drawing
    _repaintDial(area) {
        const cr = area.get_context();
        try {
            const [w, h] = area.get_surface_size();
            const now = new Date();
            drawDial(cr, {now, sun: this._sunToday(now), dark: this._dark(), font: this._cfg.font, seconds: this._cfg.seconds,
                cx: w / 2, cy: h / 2, R: Math.min(w, h) / BOX});
        } catch (e) {
            console.warn(`Petrel dial: ${e}`);
        } finally {
            cr.$dispose();
        }
    }

    _repaintPanel(area) {
        const cr = area.get_context();
        try {
            this._data.now = new Date();
            drawPanel(cr, this._data, {scale: this._scale || 1, font: this._cfg.font, dark: this._dark(), ox: 1, oy: 1});
        } catch (e) {
            console.warn(`Petrel panel: ${e}`);
        } finally {
            cr.$dispose();
        }
    }

    disable() {
        for (const id of this._sources || [])
            GLib.source_remove(id);
        this._sources = [];
        if (this._raiseId) {
            GLib.source_remove(this._raiseId);
            this._raiseId = 0;
        }
        if (this._monId) {
            Main.layoutManager.disconnect(this._monId);
            this._monId = 0;
        }
        if (this._schemeId) {
            this._iface.disconnect(this._schemeId);
            this._schemeId = 0;
        }
        if (this._capsId) {
            this._keymap.disconnect(this._capsId);
            this._capsId = 0;
        }
        this._keymap = null;
        this._lamp?.destroy();
        this._lamp = null;
        this._lampLabel = null;
        this._session?.abort();
        this._session = null;
        this._iface = null;
        this._dial?.destroy();
        this._dial = null;
        this._panel?.destroy();
        this._panel = null;
        this._group = null;
        this._data = null;
        this._mediaBusy = false;
    }
}
JS
  python3 - "$EXT_DIR/$DIAL_UUID/config.json" "$LAT" "$LON" "$SECONDS_BEAD" "$GOST_FAMILY" "$WANT_PANEL" "$WANT_SILVER" "$CURRENCY" "$AUTO_DAYNIGHT" \
            "$CAUTION_LAMP" "$CAUTION_SOUND" "$PREFLIGHT" <<'PY'
import json, sys
path, lat, lon, secs, font, panel, silver, cur, auto, lamp, chime, preflight = sys.argv[1:13]
json.dump({"latitude": float(lat), "longitude": float(lon), "x": 0.729, "y": 0.435, "radius": 0.215,
           "seconds": secs == "true", "font": font, "panel": panel == "true", "silver": silver == "true",
           "currency": cur.upper(), "autoDayNight": auto == "true", "cautionLamp": lamp == "true",
           "cautionSound": chime == "true", "preflight": preflight == "true"}, open(path, "w"), indent=2, ensure_ascii=False)
PY
  ext_list add "$DIAL_UUID"
  ok "Dial installed for $LAT, $LON (change with --lat / --lon and re-run)"
  if [[ "$WANT_PANEL" == true ]]; then
    if [[ "$WANT_SILVER" == true ]]; then ok "Instrument panel on; silver price in $CURRENCY from xaus.com every 15 minutes"; else ok "Instrument panel on (no silver price)"; fi
    if [[ "$CAUTION_LAMP" == true ]]; then ok "Master caution lamp in the top bar (appears only when an amber or red lamp is lit)"; fi
    if [[ "$PREFLIGHT" == true ]]; then ok "Lamp test and pre-flight check once per login"; fi
  fi
  if [[ "$AUTO_DAYNIGHT" == true ]]; then ok "Day/Night follows the sun (a manual switch holds until the next sunrise or sunset)"; fi
else
  ext_list remove "$DIAL_UUID"
fi

# ----------------------------------------------------------------------------- icons
if (( WANT_ICONS )); then
  step "7. App icons"
  if [[ -d "$ICON_DIR" ]]; then remove_dir "$ICON_DIR"; fi
  python3 - "$ICON_DIR" <<'PY'
"""Petrel icon theme: original enamel-badge app icons. Usage: python3 icons.py <output-dir>
Writes <out>/scalable/apps/<name>.svg, a symbolic app-grid icon and index.theme."""
import math
import os
import sys

TEAL = dict(plate="#2E5A51", rim="#3E7468", edge="#1E3A35", line="#E9E2D0", soft="#A9CDBF", red="#E25A43")
PAPER = dict(plate="#E9E2D0", rim="#F6F1E6", edge="#B9AE93", line="#2E5A51", soft="#8FAFA4", red="#C4352B")
INK = dict(plate="#141A18", rim="#24302C", edge="#0B0F0E", line="#7FE6C4", soft="#4F7066", red="#E25A43")


def plate(m, body):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">'
            f'<rect x="8" y="10" width="112" height="112" rx="16" fill="{m["edge"]}"/>'
            f'<rect x="8" y="6" width="112" height="112" rx="16" fill="{m["plate"]}"/>'
            f'<rect x="13" y="11" width="102" height="102" rx="12" fill="none" stroke="{m["rim"]}" stroke-width="1.5"/>'
            f'<g fill="none" stroke-linecap="round" stroke-linejoin="round">{body}</g></svg>')


def L(m, d, w=5, col="line"):
    return f'<path d="{d}" stroke="{m[col]}" stroke-width="{w}"/>'


def F(m, d, col="line"):
    return f'<path d="{d}" fill="{m[col]}" stroke="none"/>'


ICONS = {}

# browser: globe with meridians and an orbit
m = TEAL
ICONS["browser"] = plate(m,
    f'<circle cx="64" cy="62" r="34" stroke="{m["line"]}" stroke-width="5"/>'
    f'<ellipse cx="64" cy="62" rx="14" ry="34" stroke="{m["line"]}" stroke-width="3.5"/>'
    + L(m, "M31 50H97M31 74H97", 3.5)
    + f'<ellipse cx="64" cy="62" rx="48" ry="15" transform="rotate(-24 64 62)" stroke="{m["red"]}" stroke-width="3.5"/>'
    + f'<circle cx="101" cy="45" r="5" fill="{m["red"]}" stroke="none"/>')

# files: card-catalogue drawers
m = PAPER
ICONS["files"] = plate(m,
    L(m, "M30 30H98V94H30Z", 5) + L(m, "M30 62H98", 4)
    + L(m, "M54 46H74M54 78H74", 5)
    + F(m, "M46 36h36v7h-36z M46 68h36v7h-36z", "soft")
    + F(m, "M84 34h10v12h-10z", "red"))

# terminal: console screen with prompt
m = INK
ICONS["terminal"] = plate(m,
    f'<rect x="24" y="26" width="80" height="62" rx="6" stroke="{m["soft"]}" stroke-width="3"/>'
    + L(m, "M38 46L52 57L38 68", 6) + L(m, "M58 70H78", 6)
    + F(m, "M50 96h28v6h-28z", "soft") + F(m, "M92 30h8v8h-8z", "red"))

# text editor: ruled sheet and a red pen line
m = PAPER
ICONS["editor"] = plate(m,
    L(m, "M36 22H80L94 36V100H36Z", 5) + L(m, "M80 22V36H94", 4)
    + L(m, "M46 52H84M46 64H84M46 76H72", 4, "soft")
    + L(m, "M46 40H66", 5) + L(m, "M46 88H64", 5, "red"))

# settings: rotary selector switch
m = TEAL
ticks = "".join(
    f'M{64 + 40 * math.cos(math.radians(a)):.1f} {62 + 40 * math.sin(math.radians(a)):.1f}'
    f'L{64 + 32 * math.cos(math.radians(a)):.1f} {62 + 32 * math.sin(math.radians(a)):.1f}'
    for a in range(135, 406, 45))
ICONS["settings"] = plate(m,
    L(m, ticks, 4, "soft")
    + f'<circle cx="64" cy="62" r="24" fill="{m["line"]}" stroke="none"/>'
    + f'<circle cx="64" cy="62" r="18" stroke="{m["plate"]}" stroke-width="2"/>'
    + L(m, "M64 62L80 46", 6, "red"))

# code editor: brackets with cursor
m = INK
ICONS["code"] = plate(m,
    L(m, "M48 34Q38 34 38 44V54Q38 62 30 62Q38 62 38 70V80Q38 90 48 90", 5.5)
    + L(m, "M80 34Q90 34 90 44V54Q90 62 98 62Q90 62 90 70V80Q90 90 80 90", 5.5)
    + F(m, "M58 56h12v14h-12z", "red"))

# image viewer: framed slide with peaks and sun
m = PAPER
ICONS["images"] = plate(m,
    L(m, "M26 32H102V92H26Z", 5)
    + L(m, "M32 86L54 58L70 76L80 66L96 86", 5)
    + f'<circle cx="84" cy="46" r="8" fill="{m["red"]}" stroke="none"/>')

# document viewer: page with folded corner and stamp
m = TEAL
ICONS["documents"] = plate(m,
    L(m, "M36 22H80L94 36V100H36Z", 5) + L(m, "M80 22V36H94", 4)
    + L(m, "M46 50H84M46 60H84M46 70H76", 3.5, "soft")
    + f'<rect x="64" y="78" width="22" height="14" stroke="{m["red"]}" stroke-width="3.5"/>')

# system monitor: oscilloscope
m = INK
grid = "".join(f"M{x} 30V94" for x in (40, 56, 72, 88)) + "".join(f"M26 {y}H102" for y in (46, 62, 78))
ICONS["monitor"] = plate(m,
    f'<rect x="24" y="28" width="80" height="68" rx="6" stroke="{m["soft"]}" stroke-width="3"/>'
    + L(m, grid, 1.2, "soft")
    + L(m, "M28 70L40 70L46 48L54 84L62 56L68 70L80 70L86 62L100 62", 4.5)
    + f'<circle cx="86" cy="62" r="4.5" fill="{m["red"]}" stroke="none"/>')

# disks: platter and read arm
m = TEAL
ICONS["disks"] = plate(m,
    f'<circle cx="58" cy="64" r="34" stroke="{m["line"]}" stroke-width="5"/>'
    f'<circle cx="58" cy="64" r="22" stroke="{m["soft"]}" stroke-width="2.5"/>'
    f'<circle cx="58" cy="64" r="6" fill="{m["line"]}" stroke="none"/>'
    + L(m, "M98 30L76 74", 5) + f'<circle cx="98" cy="30" r="6" fill="{m["red"]}" stroke="none"/>')

# disk usage: segmented ring gauge
m = PAPER
def arc(r, a1, a2):
    x1, y1 = 64 + r * math.cos(math.radians(a1)), 62 + r * math.sin(math.radians(a1))
    x2, y2 = 64 + r * math.cos(math.radians(a2)), 62 + r * math.sin(math.radians(a2))
    return f"M{x1:.1f} {y1:.1f}A{r} {r} 0 {1 if a2 - a1 > 180 else 0} 1 {x2:.1f} {y2:.1f}"
ICONS["usage"] = plate(m,
    f'<path d="{arc(32, -90, 130)}" stroke="{m["line"]}" stroke-width="12" stroke-linecap="butt"/>'
    f'<path d="{arc(32, 136, 214)}" stroke="{m["red"]}" stroke-width="12" stroke-linecap="butt"/>'
    f'<path d="{arc(32, 220, 266)}" stroke="{m["soft"]}" stroke-width="12" stroke-linecap="butt"/>'
    + L(m, "M54 62H74M64 52V72", 3, "line"))

# vector drawing: bezier with handles
m = PAPER
ICONS["vector"] = plate(m,
    L(m, "M28 88C40 40 88 88 100 40", 5)
    + L(m, "M28 88L40 52M100 40L88 76", 2.5, "soft")
    + f'<rect x="23" y="83" width="10" height="10" fill="{m["plate"]}" stroke="{m["line"]}" stroke-width="3"/>'
    + f'<rect x="95" y="35" width="10" height="10" fill="{m["plate"]}" stroke="{m["line"]}" stroke-width="3"/>'
    + f'<circle cx="40" cy="52" r="5" fill="{m["red"]}" stroke="none"/><circle cx="88" cy="76" r="5" fill="{m["red"]}" stroke="none"/>')

# extensions: plug-in module with pins
m = TEAL
ICONS["extensions"] = plate(m,
    L(m, "M36 40H92V86H36Z", 5)
    + L(m, "M48 40V28M64 40V28M80 40V28", 5)
    + L(m, "M48 62H80", 4, "soft") + F(m, "M58 70h12v8h-12z", "red"))

# software / packages: stencilled crate
m = PAPER
ICONS["packages"] = plate(m,
    L(m, "M28 46L64 30L100 46V84L64 100L28 84Z", 5)
    + L(m, "M28 46L64 62L100 46M64 62V100", 4)
    + L(m, "M46 38L82 54", 4, "red"))

# video: film gate with play
m = INK
ICONS["video"] = plate(m,
    f'<rect x="24" y="32" width="80" height="60" rx="6" stroke="{m["soft"]}" stroke-width="3"/>'
    + F(m, "M56 46L80 62L56 78Z", "line")
    + F(m, "M28 36h6v6h-6zM28 52h6v6h-6zM28 68h6v6h-6zM28 82h6v6h-6zM94 36h6v6h-6zM94 52h6v6h-6zM94 68h6v6h-6zM94 82h6v6h-6z", "red"))

# characters: a drawn Ж
m = PAPER
ICONS["characters"] = plate(m,
    L(m, "M64 30V96M34 30L64 62L94 30M34 96L64 62L94 96", 6)
    + F(m, "M58 56h12v12h-12z", "red"))

# ---------------------------------------------------------------- Files: folders, devices, file types
TEALC, PAPERC, PAPER2, EDGE, INKC, REDC, MINT = "#2E5A51", "#E9E2D0", "#F6F1E6", "#B9AE93", "#1C2220", "#C4352B", "#7FE6C4"


def svg128(body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">{body}</svg>'


def stroke(d, col=TEALC, w=4):
    return f'<path d="{d}" fill="none" stroke="{col}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'


def fill(d, col):
    return f'<path d="{d}" fill="{col}"/>'


# Soviet case-file folder: turquoise back with tab, paper front, label window, red ties
def folder(glyph=""):
    return svg128(
        fill("M12 26h38l8 9h58v73H12z", "#1E3A35")
        + fill("M12 24h38l8 9h58v73H12z", TEALC)
        + f'<rect x="12" y="44" width="104" height="66" rx="3" fill="#B9AE93"/>'
        + f'<rect x="12" y="42" width="104" height="66" rx="3" fill="{PAPERC}"/>'
        + f'<rect x="38" y="56" width="52" height="34" fill="{PAPER2}" stroke="{EDGE}" stroke-width="2"/>'
        + f'<rect x="116" y="58" width="7" height="18" rx="1.5" fill="{REDC}"/>'
        + glyph)


GLYPH = {
    "generic": stroke("M46 67H82M46 75H82M46 83H70", TEALC, 3),
    "documents": stroke("M50 62H70L78 70V86H50Z", TEALC, 3) + stroke("M56 73H72M56 79H68", "#8FAFA4", 2.5),
    "download": stroke("M64 60V82M55 74L64 83L73 74M52 87H76", TEALC, 4),
    "pictures": stroke("M48 86L58 72L66 80L72 74L80 86Z", TEALC, 3) + f'<circle cx="74" cy="65" r="4.5" fill="{REDC}"/>',
    "music": stroke("M58 82V64L76 60V78", TEALC, 3.5) + f'<circle cx="54" cy="82" r="5" fill="{TEALC}"/><circle cx="72" cy="78" r="5" fill="{TEALC}"/>',
    "videos": fill("M58 62L76 73L58 84Z", TEALC),
    "desktop": stroke("M48 62H80V80H48ZM60 86H68M64 80V86", TEALC, 3),
    "home": stroke("M50 72L64 61L78 72V86H50ZM60 86V77H68V86", TEALC, 3),
    "templates": stroke("M48 84L80 62M48 62V84H70", TEALC, 3) + f'<rect x="74" y="78" width="6" height="6" fill="{REDC}"/>',
    "public": stroke("M54 73L72 64M54 73L72 82", TEALC, 3) + f'<circle cx="54" cy="73" r="5" fill="{TEALC}"/><circle cx="74" cy="63" r="5" fill="{TEALC}"/><circle cx="74" cy="83" r="5" fill="{REDC}"/>',
    "remote": stroke("M48 80H80M54 80V66H74V80M64 66V60", TEALC, 3),
}

PLACES = {
    "folder": folder(GLYPH["generic"]),
    "folder-documents": folder(GLYPH["documents"]),
    "folder-download": folder(GLYPH["download"]),
    "folder-pictures": folder(GLYPH["pictures"]),
    "folder-music": folder(GLYPH["music"]),
    "folder-videos": folder(GLYPH["videos"]),
    "user-desktop": folder(GLYPH["desktop"]),
    "user-home": folder(GLYPH["home"]),
    "folder-templates": folder(GLYPH["templates"]),
    "folder-publicshare": folder(GLYPH["public"]),
    "folder-remote": folder(GLYPH["remote"]),
    "user-trash": svg128(
        fill("M34 40H94L88 112H40Z", TEALC) + f'<rect x="26" y="30" width="76" height="12" rx="2" fill="{PAPERC}" stroke="{EDGE}" stroke-width="2"/>'
        + f'<rect x="54" y="22" width="20" height="9" fill="{PAPERC}" stroke="{EDGE}" stroke-width="2"/>'
        + stroke("M52 54L54 100M64 54V100M76 54L74 100", "#A9CDBF", 3)),
    "user-trash-full": svg128(
        fill("M44 22L70 16L76 40H48Z", PAPER2) + stroke("M50 26L66 22", REDC, 3)
        + fill("M34 40H94L88 112H40Z", TEALC) + f'<rect x="26" y="34" width="76" height="12" rx="2" fill="{PAPERC}" stroke="{EDGE}" stroke-width="2"/>'
        + stroke("M52 56L54 100M64 56V100M76 56L74 100", "#A9CDBF", 3)),
}

DEVICES = {
    "drive-harddisk": svg128(
        f'<rect x="14" y="42" width="100" height="48" rx="4" fill="#B9AE93"/><rect x="14" y="38" width="100" height="48" rx="4" fill="{PAPERC}"/>'
        + f'<rect x="14" y="38" width="100" height="12" rx="4" fill="{TEALC}"/>'
        + stroke("M28 66H76M28 74H62", "#8FAFA4", 3) + f'<circle cx="98" cy="70" r="5" fill="{REDC}"/>'),
    "drive-removable-media": svg128(
        f'<rect x="40" y="18" width="48" height="24" fill="{PAPERC}" stroke="{EDGE}" stroke-width="2"/>'
        + f'<rect x="52" y="24" width="8" height="8" fill="{TEALC}"/><rect x="68" y="24" width="8" height="8" fill="{TEALC}"/>'
        + f'<rect x="32" y="40" width="64" height="72" rx="8" fill="{TEALC}"/>'
        + f'<rect x="44" y="58" width="40" height="26" fill="{PAPER2}"/>' + stroke("M50 66H78M50 74H70", "#8FAFA4", 3)
        + f'<circle cx="64" cy="98" r="4" fill="{REDC}"/>'),
}
DEVICES["drive-removable-media-usb"] = DEVICES["drive-removable-media"]
DEVICES["drive-harddisk-solidstate"] = DEVICES["drive-harddisk"]
DEVICES["drive-harddisk-usb"] = DEVICES["drive-harddisk"]


# File types: drafting sheet with folded corner and a coloured band
def page(band, glyph, band_glyph=""):
    return svg128(
        fill("M30 14H80L100 34V116H30Z", "#B9AE93").replace('<path', '<path transform="translate(0 2)"')
        + fill("M30 12H80L100 32V114H30Z", "#F4EFE2")
        + fill("M80 12V32H100Z", "#DCD3BC")
        + f'<path d="M30 12H80L100 32V114H30Z" fill="none" stroke="{EDGE}" stroke-width="2"/>'
        + f'<rect x="30" y="94" width="70" height="20" fill="{band}"/>' + band_glyph + glyph)


MIMES = {
    "text-x-generic": page(TEALC, stroke("M42 42H70M42 52H86M42 62H86M42 72H78", "#8FAFA4", 3.5)),
    "text-x-script": page(INKC, stroke("M52 42L42 56L52 70M78 42L88 56L78 70", TEALC, 4.5) + stroke("M60 74L70 38", REDC, 3.5)),
    "text-html": page(TEALC, stroke("M50 44L38 58L50 72M80 44L92 58L80 72", TEALC, 4.5) + stroke("M60 76L70 40", REDC, 3.5)),
    "image-x-generic": page(TEALC, stroke("M40 80L56 56L68 70L76 62L90 80Z", TEALC, 4) + f'<circle cx="80" cy="46" r="6" fill="{REDC}"/>'),
    "audio-x-generic": page(TEALC, stroke("M58 78V48L82 42V72", TEALC, 4.5) + f'<circle cx="52" cy="78" r="7" fill="{TEALC}"/><circle cx="76" cy="72" r="7" fill="{TEALC}"/>'),
    "video-x-generic": page(INKC, fill("M54 44L82 61L54 78Z", TEALC) + f'<rect x="36" y="98" width="6" height="6" fill="{REDC}"/><rect x="88" y="98" width="6" height="6" fill="{REDC}"/>'),
    "package-x-generic": page(TEALC, stroke("M42 52L64 42L86 52V74L64 84L42 74ZM42 52L64 62L86 52M64 62V84", TEALC, 3.5) + stroke("M53 47L75 57", REDC, 3)),
    "x-office-document": page(REDC, stroke("M42 42H86M42 52H86M42 62H86M42 72H70", "#8FAFA4", 3.5) + f'<rect x="72" y="66" width="16" height="12" fill="none" stroke="{REDC}" stroke-width="3"/>'),
    "x-office-spreadsheet": page(TEALC, stroke("M40 40H90V82H40ZM40 54H90M40 68H90M58 40V82M74 40V82", TEALC, 3)),
    "font-x-generic": page(TEALC, stroke("M65 38V84M44 38L65 61L86 38M44 84L65 61L86 84", INKC, 5)),
    "application-x-executable": page(INKC, f'<circle cx="65" cy="60" r="16" fill="none" stroke="{TEALC}" stroke-width="4.5"/>' + stroke("M65 60L75 50", REDC, 4.5)
                                     + stroke("M65 36V40M65 80V84M41 60H45M85 60H89", TEALC, 4)),
}
MIMES["application-pdf"] = MIMES["x-office-document"]
MIMES["text-plain"] = MIMES["text-x-generic"]
MIMES["text-x-python"] = MIMES["text-x-script"]
MIMES["application-x-shellscript"] = MIMES["text-x-script"]
MIMES["text-css"] = MIMES["text-html"]
MIMES["application-javascript"] = MIMES["text-x-script"]

# media player: reel-to-reel
m = INK
ICONS["media"] = plate(m,
    f'<circle cx="42" cy="50" r="17" stroke="{m["line"]}" stroke-width="4.5"/><circle cx="86" cy="50" r="17" stroke="{m["line"]}" stroke-width="4.5"/>'
    f'<circle cx="42" cy="50" r="4" fill="{m["line"]}" stroke="none"/><circle cx="86" cy="50" r="4" fill="{m["line"]}" stroke="none"/>'
    + L(m, "M42 33V40M42 60V67M25 50H32M52 50H59M86 33V40M86 60V67M69 50H76M96 50H103", 2.5, "soft")
    + L(m, "M28 64L42 88H86L100 64", 3, "soft")
    + F(m, "M56 80L72 89L56 98Z", "red"))

# games: joystick
m = TEAL
ICONS["games"] = plate(m,
    f'<rect x="28" y="72" width="72" height="24" rx="5" fill="{m["line"]}" stroke="none"/>'
    + L(m, "M64 72V44", 6) + f'<circle cx="64" cy="38" r="12" fill="{m["red"]}" stroke="none"/>'
    + f'<circle cx="40" cy="84" r="4.5" fill="{m["plate"]}" stroke="none"/><circle cx="88" cy="84" r="4.5" fill="{m["plate"]}" stroke="none"/>'
    + L(m, "M52 84H76", 3, "soft"))

# fonts: metal type sort with a drawn А
m = PAPER
ICONS["fonts"] = plate(m,
    f'<rect x="34" y="24" width="60" height="76" rx="3" fill="#DCD3BC" stroke="{m["line"]}" stroke-width="4"/>'
    + L(m, "M48 86L64 38L80 86M54 70H74", 5.5)
    + f'<rect x="56" y="96" width="16" height="6" fill="{m["red"]}" stroke="none"/>')

# graphics card
m = INK
ICONS["gpu"] = plate(m,
    f'<rect x="22" y="36" width="78" height="48" rx="4" stroke="{m["line"]}" stroke-width="4"/>'
    f'<circle cx="52" cy="60" r="15" stroke="{m["line"]}" stroke-width="3.5"/>'
    + L(m, "M52 45V75M37 60H67M41 49L63 71M63 49L41 71", 2, "soft")
    + L(m, "M80 48V72M88 48V72", 3, "soft")
    + L(m, "M30 84V94M38 84V94M46 84V94M54 84V94M62 84V94", 3, "line")
    + L(m, "M100 36V92", 4, "soft") + f'<circle cx="91" cy="42" r="3.5" fill="{m["red"]}" stroke="none"/>')

# laptop control: turbine fan with power bars
m = TEAL
blades = "".join(
    f'M64 58 Q{64 + 30 * math.cos(math.radians(a - 25)):.1f} {58 + 30 * math.sin(math.radians(a - 25)):.1f} '
    f'{64 + 26 * math.cos(math.radians(a + 20)):.1f} {58 + 26 * math.sin(math.radians(a + 20)):.1f}'
    for a in range(0, 360, 72))
ICONS["fan"] = plate(m,
    f'<circle cx="64" cy="58" r="32" stroke="{m["line"]}" stroke-width="4.5"/>'
    + L(m, blades, 3.5, "soft") + f'<circle cx="64" cy="58" r="6" fill="{m["line"]}" stroke="none"/>'
    + f'<rect x="40" y="96" width="10" height="8" fill="{m["line"]}"/><rect x="54" y="96" width="10" height="8" fill="{m["line"]}"/>'
    + f'<rect x="68" y="96" width="10" height="8" fill="{m["red"]}"/><rect x="82" y="96" width="10" height="8" fill="{m["soft"]}" opacity="0.5"/>')

# app icon name -> design (several names cover renamed/alternative desktop files)
NAMES = {
    "browser": ["firefox", "org.mozilla.firefox"],
    "files": ["org.gnome.Nautilus", "system-file-manager"],
    "terminal": ["org.gnome.Ptyxis", "org.gnome.Terminal", "utilities-terminal"],
    "editor": ["org.gnome.TextEditor", "accessories-text-editor"],
    "settings": ["org.gnome.Settings", "preferences-system"],
    "code": ["vscode", "com.visualstudio.code", "code"],
    "images": ["org.gnome.Loupe", "eog"],
    "documents": ["org.gnome.Papers", "org.gnome.Evince"],
    "monitor": ["org.gnome.SystemMonitor", "utilities-system-monitor"],
    "disks": ["org.gnome.DiskUtility"],
    "usage": ["org.gnome.baobab"],
    "vector": ["org.inkscape.Inkscape", "inkscape"],
    "extensions": ["org.gnome.Extensions"],
    "packages": ["org.gnome.Software", "system-software-install"],
    "video": ["org.gnome.Showtime", "org.gnome.Totem"],
    "characters": ["org.gnome.Characters"],
    "media": ["vlc", "org.videolan.VLC"],
    "games": ["steam", "com.valvesoftware.Steam"],
    "fonts": ["org.gnome.font-viewer", "gnome-font-viewer"],
    "gpu": ["nvidia-settings"],
    "fan": ["rog-control-center", "asusctl"],
}

# Installed apps are matched by their .desktop file name, and our icon is also written
# under whatever icon name that app actually asks for (RPM and Flatpak names differ).
DISCOVER = {
    "browser": r"firefox", "files": r"org\.gnome\.Nautilus", "terminal": r"Ptyxis|org\.gnome\.Terminal",
    "editor": r"org\.gnome\.TextEditor", "settings": r"org\.gnome\.Settings", "code": r"^(code|com\.visualstudio\.code)",
    "images": r"org\.gnome\.Loupe", "documents": r"org\.gnome\.(Papers|Evince)", "monitor": r"SystemMonitor",
    "disks": r"DiskUtility", "usage": r"baobab", "vector": r"[Ii]nkscape", "extensions": r"org\.gnome\.Extensions",
    "packages": r"org\.gnome\.Software", "video": r"org\.gnome\.(Showtime|Totem)", "characters": r"org\.gnome\.Characters",
    "media": r"vlc|VLC", "games": r"[Ss]team", "fonts": r"font-viewer", "gpu": r"nvidia-settings",
    "fan": r"rog-control-center|rog_control_center",
}


def discover(home):
    import glob, re
    dirs = ["/usr/share/applications", "/usr/local/share/applications", os.path.join(home, ".local/share/applications"),
            "/var/lib/flatpak/exports/share/applications", os.path.join(home, ".local/share/flatpak/exports/share/applications")]
    found = {}
    for d in dirs:
        for f in glob.glob(os.path.join(d, "*.desktop")):
            base = os.path.basename(f)[:-8]
            for key, pat in DISCOVER.items():
                if re.search(pat, base):
                    try:
                        for line in open(f, encoding="utf-8", errors="ignore"):
                            if line.startswith("Icon="):
                                icon = line.strip()[5:]
                                if icon and "/" not in icon:
                                    found.setdefault(key, set()).add(icon)
                                break
                    except OSError:
                        pass
    return found

GRID_SYMBOLIC = ('<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 16 16"><g fill="#2e3436">'
                 + "".join(f'<rect x="{x}" y="{y}" width="4" height="4"/>' for x in (1, 6, 11) for y in (1, 6, 11))
                 + '</g></svg>')

INDEX = """[Icon Theme]
Name=Petrel
Comment=Enamel-badge app icons (bureau-theme.sh)
Inherits=Adwaita,hicolor
Directories=scalable/apps,scalable/places,scalable/devices,scalable/mimetypes,symbolic/actions

[scalable/apps]
Size=128
MinSize=16
MaxSize=512
Type=Scalable
Context=Applications

[scalable/places]
Size=128
MinSize=16
MaxSize=512
Type=Scalable
Context=Places

[scalable/devices]
Size=128
MinSize=16
MaxSize=512
Type=Scalable
Context=Devices

[scalable/mimetypes]
Size=128
MinSize=16
MaxSize=512
Type=Scalable
Context=MimeTypes

[symbolic/actions]
Size=16
MinSize=8
MaxSize=512
Type=Scalable
Context=Actions
"""

if __name__ == "__main__":
    out = sys.argv[1]
    apps = os.path.join(out, "scalable", "apps")
    sym = os.path.join(out, "symbolic", "actions")
    os.makedirs(apps, exist_ok=True)
    os.makedirs(sym, exist_ok=True)
    extra = discover(os.path.expanduser("~"))
    for key, names in NAMES.items():
        for n in sorted(set(names) | extra.get(key, set())):
            with open(os.path.join(apps, n + ".svg"), "w") as f:
                f.write(ICONS[key])
    for sub, table in (("places", PLACES), ("devices", DEVICES), ("mimetypes", MIMES)):
        d = os.path.join(out, "scalable", sub)
        os.makedirs(d, exist_ok=True)
        for n, svgtext in table.items():
            with open(os.path.join(d, n + ".svg"), "w") as f:
                f.write(svgtext)
    with open(os.path.join(sym, "view-app-grid-symbolic.svg"), "w") as f:
        f.write(GRID_SYMBOLIC)
    with open(os.path.join(out, "index.theme"), "w") as f:
        f.write(INDEX)
PY
  command -v gtk-update-icon-cache >/dev/null && gtk-update-icon-cache -f -t -q "$ICON_DIR" 2>/dev/null || true
  gsettings set org.gnome.desktop.interface icon-theme 'Petrel'
  ok "Petrel icons on (anything without a custom icon keeps its normal one)"
else
  gsettings reset org.gnome.desktop.interface icon-theme
fi

# ----------------------------------------------------------------------------- terminal
step "8. Terminal colors and prompt"
mkdir -p "$DATA/org.gnome.Ptyxis/palettes"
cat > "$DATA/org.gnome.Ptyxis/palettes/bureau.palette" <<'PAL'
[Palette]
Name=Bureau

[Light]
Background=#F4EFE2
Foreground=#1C2220
Color0=#1C2220
Color1=#C4352B
Color2=#2E5A51
Color3=#9A6A1E
Color4=#2F5673
Color5=#7A3E5E
Color6=#2E7A6E
Color7=#D6CCB3
Color8=#5E7A72
Color9=#E25A43
Color10=#3E7468
Color11=#B9802A
Color12=#4A7396
Color13=#9A5A7C
Color14=#3F8C84
Color15=#F4EFE2

[Dark]
Background=#141A18
Foreground=#DDE6DF
Color0=#1D2622
Color1=#E25A43
Color2=#7FE6C4
Color3=#D89B3A
Color4=#7EA3BF
Color5=#C08AA6
Color6=#6FC8B8
Color7=#C9D3CC
Color8=#4F7066
Color9=#F07A62
Color10=#A6F2D8
Color11=#F0BE5E
Color12=#9DBBD3
Color13=#D6A5BF
Color14=#9CE0D2
Color15=#F2F6F3
PAL
uuid="$(gsettings get org.gnome.Ptyxis default-profile-uuid 2>/dev/null | tr -d "'" || true)"
if [[ -n "$uuid" ]] && gsettings set "org.gnome.Ptyxis.Profile:/org/gnome/Ptyxis/Profiles/$uuid/" palette-id 'bureau' 2>/dev/null; then
  ok "Terminal palette set (open a new terminal window to see it)"
else
  warn "Couldn't set the terminal palette automatically: in Terminal, open Preferences and pick 'Bureau'."
fi

mkdir -p "$HOME/.bashrc.d"
cat > "$HOME/.bashrc.d/petrel-prompt.sh" <<'SH'
# bureau-theme.sh - ПЭТРЭЛ terminal prompt. Delete this file to get the default prompt back.
#
#   12:33  ~/projects/site  ⎇ main  ✕ 1
#   ▸
#
# Time, folder, Git branch (when inside a repository) and the last command's error code
# (only when it failed). Colors come from the terminal palette, so it follows Day/Night.
[[ $- == *i* ]] || return 0

__petrel_prompt() {
  local status=$?
  local reset='\[\e[0m\]' muted='\[\e[90m\]' path='\[\e[1;32m\]' branch='\[\e[36m\]' red='\[\e[31m\]'
  __petrel_branch=""
  if command -v git >/dev/null 2>&1; then
    __petrel_branch="$(git symbolic-ref --short HEAD 2>/dev/null || git rev-parse --short HEAD 2>/dev/null)"
  fi
  # The branch name is referenced, not pasted in, so odd branch names can't run commands.
  local line="${muted}\A${reset}  ${path}\w${reset}"
  if [[ -n "$__petrel_branch" ]]; then line+="  ${branch}⎇ \${__petrel_branch}${reset}"; fi
  if (( status != 0 )); then line+="  ${red}✕ ${status}${reset}"; fi
  PS1="\[\e]0;\w\a\]\n${line}\n${red}▸${reset} "
}

if [[ "$(declare -p PROMPT_COMMAND 2>/dev/null)" == "declare -a"* ]]; then
  PROMPT_COMMAND=(__petrel_prompt "${PROMPT_COMMAND[@]}")
else
  PROMPT_COMMAND="__petrel_prompt${PROMPT_COMMAND:+; $PROMPT_COMMAND}"
fi
SH
if ! grep -q 'bashrc\.d' "$HOME/.bashrc" 2>/dev/null && ! grep -qF ">>> $MARK" "$HOME/.bashrc" 2>/dev/null; then
  printf '\n# >>> %s\n[ -f ~/.bashrc.d/petrel-prompt.sh ] && . ~/.bashrc.d/petrel-prompt.sh\n# <<< %s\n' "$MARK" "$MARK" >> "$HOME/.bashrc"
fi
gsettings set org.gnome.Ptyxis cursor-shape 'block' 2>/dev/null || true
ok "Prompt: time, folder, Git branch, error code; block cursor (open a new terminal to see it)"

# ----------------------------------------------------------------------------- sounds
if (( WANT_SOUNDS )); then
  step "8b. Sounds"
  python3 - "$SOUND_DIR" <<'PY'
"""Petrel sound theme: original, synthesized, quiet system sounds.
Usage: python3 sounds.py <theme-dir>   (writes index.theme and stereo/*.wav)"""
import math
import os
import random
import struct
import sys
import wave

RATE = 44100
rnd = random.Random(1957)


def silence(sec):
    return [0.0] * int(RATE * sec)


def tone(freq, sec, amp=0.5, attack=0.004, decay=None, freq_end=None, partials=((1, 1.0),)):
    """Sine tone with soft attack and exponential decay; optional glide and overtones."""
    n = int(RATE * sec)
    decay = decay or sec / 4
    out, phase = [], [0.0] * len(partials)
    for i in range(n):
        t = i / RATE
        f = freq if freq_end is None else freq + (freq_end - freq) * (i / n)
        env = min(1.0, t / attack) * math.exp(-t / decay)
        v = 0.0
        for k, (mult, gain) in enumerate(partials):
            phase[k] += 2 * math.pi * f * mult / RATE
            v += gain * math.sin(phase[k])
        out.append(amp * env * v)
    return out


def click(sec=0.012, amp=0.6, bright=0.5):
    """Filtered noise burst: relay contacts, shutter blades, detents."""
    n, out, last = int(RATE * sec), [], 0.0
    for i in range(n):
        x = rnd.uniform(-1, 1)
        last = last + bright * (x - last)          # one-pole low-pass
        out.append(amp * last * math.exp(-i / (n / 4)))
    return out


def thump(freq=90, sec=0.06, amp=0.5):
    return tone(freq, sec, amp, attack=0.002, decay=sec / 3)


def mix(*tracks):
    n = max(len(t) for t in tracks)
    return [sum(t[i] for t in tracks if i < len(t)) for i in range(n)]


def seq(*parts):
    out = []
    for p in parts:
        out += p
    return out


def at(offset, track):
    return silence(offset) + track


BELL = ((1, 1.0), (2.76, 0.18), (5.4, 0.06))   # slightly metallic overtones

SOUNDS = {
    # control-room annunciator: two descending tones
    "bell-window-system": mix(tone(1318.5, 0.45, 0.32, decay=0.14, partials=BELL),
                              at(0.11, tone(987.8, 0.5, 0.3, decay=0.18, partials=BELL))),
    # notification: three short pips
    "message-new-instant": seq(tone(1760, 0.07, 0.18, decay=0.03), silence(0.04),
                               tone(1760, 0.07, 0.18, decay=0.03), silence(0.04), tone(2093, 0.09, 0.18, decay=0.04)),
    # USB in: relay clack, then a rising tone
    "device-added": mix(click(0.014, 0.5, 0.35), thump(110, 0.05, 0.35),
                        at(0.05, tone(660, 0.22, 0.22, decay=0.09, freq_end=880, partials=BELL))),
    # USB out: relay clack, then a falling tone
    "device-removed": mix(click(0.014, 0.5, 0.35), thump(100, 0.05, 0.35),
                          at(0.05, tone(880, 0.22, 0.22, decay=0.09, freq_end=620, partials=BELL))),
    # charger in / out: transformer hum swelling up or dying away, with a contact click
    "power-plug": mix(click(0.01, 0.4, 0.4), at(0.01, tone(100, 0.35, 0.22, attack=0.12, decay=0.2, partials=((1, 1), (2, .5), (3, .25)))),
                      at(0.12, tone(1046.5, 0.2, 0.14, decay=0.08))),
    "power-unplug": mix(click(0.01, 0.4, 0.4), at(0.01, tone(100, 0.35, 0.22, decay=0.08, freq_end=60, partials=((1, 1), (2, .5), (3, .25)))),
                        at(0.06, tone(784, 0.18, 0.12, decay=0.06))),
    # screenshot: two shutter blades
    "screen-capture": seq(click(0.018, 0.55, 0.6), silence(0.045), click(0.022, 0.45, 0.45)),
    # volume: rotary switch detent
    "audio-volume-change": mix(click(0.006, 0.45, 0.7), thump(1800, 0.012, 0.12)),
    # emptying the bin: paper slide falling away
    "trash-empty": mix(*[at(i * 0.03, click(0.05, 0.45 - i * 0.05, 0.25 - i * 0.03)) for i in range(6)]),
    # warning (low battery etc.): two low pips
    "dialog-warning": seq(tone(440, 0.14, 0.26, decay=0.06, partials=BELL), silence(0.06), tone(440, 0.14, 0.26, decay=0.06, partials=BELL)),
    # task complete: rising fifth
    "complete": mix(tone(880, 0.25, 0.22, decay=0.1, partials=BELL), at(0.09, tone(1318.5, 0.32, 0.22, decay=0.14, partials=BELL))),
    # login: relay click, then a slow chord swell - "systems online"
    "desktop-login": mix(click(0.016, 0.45, 0.35), thump(80, 0.08, 0.3),
                         at(0.08, tone(220, 1.6, 0.12, attack=0.45, decay=0.7, partials=((1, 1), (2, .3)))),
                         at(0.2, tone(329.6, 1.5, 0.1, attack=0.45, decay=0.7)),
                         at(0.32, tone(440, 1.4, 0.09, attack=0.45, decay=0.7)),
                         at(0.62, tone(1318.5, 0.5, 0.05, decay=0.2, partials=BELL))),
}
ALIASES = {"bell": "bell-window-system", "bell-terminal": "bell-window-system", "message": "message-new-instant",
           "message-new-email": "message-new-instant", "camera-shutter": "screen-capture",
           "battery-low": "dialog-warning", "dialog-error": "dialog-warning", "dialog-information": "message-new-instant"}


def write(path, samples):
    peak = max(1e-9, max(abs(s) for s in samples))
    gain = min(1.0, 0.7 / peak)                   # never louder than -3 dBFS
    tail = int(RATE * 0.03)                       # short fade-out: no clicks at the end
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(RATE)
        frames = bytearray()
        for i, s in enumerate(samples):
            f = 1.0 if i < len(samples) - tail else (len(samples) - i) / tail
            v = int(max(-1, min(1, s * gain * f)) * 32767)
            frames += struct.pack("<hh", v, v)
        w.writeframes(bytes(frames))


INDEX = """[Sound Theme]
Name=Petrel
Comment=Original synthesized system sounds (bureau-theme.sh)
Inherits=freedesktop
Directories=stereo

[stereo]
OutputProfile=stereo
"""

if __name__ == "__main__":
    out = sys.argv[1]
    os.makedirs(os.path.join(out, "stereo"), exist_ok=True)
    for name, samples in SOUNDS.items():
        write(os.path.join(out, "stereo", name + ".wav"), samples)
    for alias, target in ALIASES.items():
        write(os.path.join(out, "stereo", alias + ".wav"), SOUNDS[target])
    with open(os.path.join(out, "index.theme"), "w") as f:
        f.write(INDEX)
PY
  gsettings set org.gnome.desktop.sound theme-name 'Petrel'
  gsettings set org.gnome.desktop.sound event-sounds true
  ok "Petrel sound theme on (alerts, notifications, USB, charger, screenshots, volume)"
  if (( WANT_STARTUP_SOUND )); then
    mkdir -p "$HOME/.local/bin" "$CONF/systemd/user"
    cat > "$HOME/.local/bin/petrel-chime" <<'SH'
#!/usr/bin/env bash
# bureau-theme.sh - plays the Petrel login tone once per login
f="${XDG_DATA_HOME:-$HOME/.local/share}/sounds/Petrel/stereo/desktop-login.wav"
[ -f "$f" ] || exit 0
if command -v pw-play >/dev/null; then exec pw-play --volume 0.6 "$f"
elif command -v paplay >/dev/null; then exec paplay "$f"
elif command -v canberra-gtk-play >/dev/null; then exec canberra-gtk-play -f "$f"; fi
SH
    chmod +x "$HOME/.local/bin/petrel-chime"
    cat > "$CONF/systemd/user/bureau-chime.service" <<'UNIT'
[Unit]
Description=Petrel theme: login tone
PartOf=graphical-session.target
After=graphical-session.target

[Service]
Type=oneshot
ExecStartPre=/usr/bin/sleep 2
ExecStart=%h/.local/bin/petrel-chime

[Install]
WantedBy=graphical-session.target
UNIT
    systemctl --user daemon-reload
    systemctl --user enable bureau-chime.service >/dev/null 2>&1 || warn "Login tone will be set up at your next login"
    ok "Login tone on"
  else
    systemctl --user disable bureau-chime.service >/dev/null 2>&1 || true
    rm -f -- "$CONF/systemd/user/bureau-chime.service" "$HOME/.local/bin/petrel-chime"
  fi
else
  gsettings reset org.gnome.desktop.sound theme-name
  systemctl --user disable bureau-chime.service >/dev/null 2>&1 || true
fi

# ----------------------------------------------------------------------------- wallpapers
step "9. Wallpapers"
mkdir -p "$WALL_DIR"
COORD="$(python3 - "$LAT" "$LON" <<'PY'
import sys
lat, lon = float(sys.argv[1]), float(sys.argv[2])
def dm(v):
    d = int(abs(v)); m = round((abs(v) - d) * 60)
    if m == 60: d, m = d + 1, 0
    return f"{d}°{m:02d}′"
print(f"{dm(lat)} {'С.Ш.' if lat >= 0 else 'Ю.Ш.'} · {dm(lon)} {'В.Д.' if lon >= 0 else 'З.Д.'}")
PY
)"
cat > "$WALL_DIR/petrel-day.svg" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1920 1080" width="1920" height="1080">
<defs><pattern id="mi" width="24" height="24" patternUnits="userSpaceOnUse"><path d="M24 0H0V24" fill="none" stroke="#E2DAC6" stroke-width="1"/></pattern><pattern id="ma" width="120" height="120" patternUnits="userSpaceOnUse"><path d="M120 0H0V120" fill="none" stroke="#D8CEB6" stroke-width="1"/></pattern><clipPath id="sheet"><rect x="58" y="58" width="1804" height="964"/></clipPath></defs>
<rect width="1920" height="1080" fill="#E9E2D0"/>
<rect x="48" y="48" width="1824" height="984" fill="url(#mi)"/><rect x="48" y="48" width="1824" height="984" fill="url(#ma)"/>
<rect x="96" y="100" width="140" height="10" fill="#C4352B"/>
<rect x="244" y="100" width="34" height="10" fill="#2E5A51"/>
<text x="96.0" y="140.0" font-family="OpenGost Type B TT, OpenGost Type B, IBM Plex Mono, monospace" font-size="15" letter-spacing="5" text-anchor="start" fill="#1C2220">ПУЛЬТ 01 · КОНТРОЛЬ</text>
<rect x="1093.2" y="158.7" width="613.0" height="640.9" rx="14" fill="#4E8C85" stroke="#376661" stroke-width="1.5"/>
<rect x="1098.2" y="163.7" width="603.0" height="630.9" rx="10" fill="none" stroke="#7DB5AE" stroke-width="0.8"/>
<circle cx="1111.2" cy="176.7" r="6" fill="#97A39E" stroke="#3A4542" stroke-width="0.8"/><line x1="1107.5" y1="173.6" x2="1114.8" y2="179.7" stroke="#3A4542" stroke-width="1.9"/>
<circle cx="1688.2" cy="176.7" r="6" fill="#97A39E" stroke="#3A4542" stroke-width="0.8"/><line x1="1691.7" y1="173.4" x2="1684.6" y2="179.9" stroke="#3A4542" stroke-width="1.9"/>
<circle cx="1111.2" cy="781.5" r="6" fill="#97A39E" stroke="#3A4542" stroke-width="0.8"/><line x1="1113.9" y1="785.5" x2="1108.4" y2="777.6" stroke="#3A4542" stroke-width="1.9"/>
<circle cx="1688.2" cy="781.5" r="6" fill="#97A39E" stroke="#3A4542" stroke-width="0.8"/><line x1="1683.9" y1="783.8" x2="1692.4" y2="779.3" stroke="#3A4542" stroke-width="1.9"/>
<text x="1127.2" y="785.5" font-family="OpenGost Type B TT, OpenGost Type B, IBM Plex Mono, monospace" font-size="11" letter-spacing="2" text-anchor="start" fill="#D2E5DF">@@COORD@@</text>
<text x="1672.2" y="785.5" font-family="OpenGost Type B TT, OpenGost Type B, IBM Plex Mono, monospace" font-size="11" letter-spacing="2" text-anchor="end" fill="#D2E5DF">ПРИБОР 24Ч</text>
<rect x="1089.2" y="218.7" width="4" height="90" fill="#C4352B"/>
<rect x="48" y="48" width="1824" height="984" fill="none" stroke="#B9AE93" stroke-width="1.5"/>
<rect x="58" y="58" width="1804" height="964" fill="none" stroke="#B9AE93" stroke-width="0.75"/>
<line x1="160" y1="1022" x2="160" y2="1012" stroke="#B9AE93" stroke-width="1"/>
<line x1="224" y1="1022" x2="224" y2="1017" stroke="#B9AE93" stroke-width="1"/>
<line x1="288" y1="1022" x2="288" y2="1017" stroke="#B9AE93" stroke-width="1"/>
<line x1="352" y1="1022" x2="352" y2="1017" stroke="#B9AE93" stroke-width="1"/>
<line x1="416" y1="1022" x2="416" y2="1012" stroke="#B9AE93" stroke-width="1"/>
<line x1="480" y1="1022" x2="480" y2="1017" stroke="#B9AE93" stroke-width="1"/>
<line x1="544" y1="1022" x2="544" y2="1017" stroke="#B9AE93" stroke-width="1"/>
<line x1="608" y1="1022" x2="608" y2="1017" stroke="#B9AE93" stroke-width="1"/>
<line x1="672" y1="1022" x2="672" y2="1012" stroke="#B9AE93" stroke-width="1"/>
<line x1="736" y1="1022" x2="736" y2="1017" stroke="#B9AE93" stroke-width="1"/>
<line x1="800" y1="1022" x2="800" y2="1017" stroke="#B9AE93" stroke-width="1"/>
<line x1="864" y1="1022" x2="864" y2="1017" stroke="#B9AE93" stroke-width="1"/>
<line x1="928" y1="1022" x2="928" y2="1012" stroke="#B9AE93" stroke-width="1"/>
<line x1="992" y1="1022" x2="992" y2="1017" stroke="#B9AE93" stroke-width="1"/>
<line x1="1056" y1="1022" x2="1056" y2="1017" stroke="#B9AE93" stroke-width="1"/>
<line x1="1120" y1="1022" x2="1120" y2="1017" stroke="#B9AE93" stroke-width="1"/>
<line x1="1184" y1="1022" x2="1184" y2="1012" stroke="#B9AE93" stroke-width="1"/>
<line x1="1248" y1="1022" x2="1248" y2="1017" stroke="#B9AE93" stroke-width="1"/>
<line x1="1312" y1="1022" x2="1312" y2="1017" stroke="#B9AE93" stroke-width="1"/>
<line x1="1376" y1="1022" x2="1376" y2="1017" stroke="#B9AE93" stroke-width="1"/>
<rect x="1404" y="924" width="458" height="98" fill="#E9E2D0" stroke="#B9AE93" stroke-width="1.2"/>
<line x1="1404" y1="970" x2="1862" y2="970" stroke="#B9AE93" stroke-width="0.75"/>
<line x1="1654" y1="970" x2="1654" y2="1022" stroke="#B9AE93" stroke-width="0.75"/>
<text x="1420.0" y="957.0" font-family="OpenGost Type B TT, OpenGost Type B, IBM Plex Mono, monospace" font-size="21" letter-spacing="8" text-anchor="start" fill="#1C2220">ПЭТРЭЛ</text>
<text x="1420.0" y="1002.0" font-family="OpenGost Type B TT, OpenGost Type B, IBM Plex Mono, monospace" font-size="13" letter-spacing="2" text-anchor="start" fill="#5E7A72">ПУЛЬТ / CONSOLE</text>
<text x="1670.0" y="1002.0" font-family="OpenGost Type B TT, OpenGost Type B, IBM Plex Mono, monospace" font-size="13" letter-spacing="2" text-anchor="start" fill="#5E7A72">ЛИСТ 1 / 1 · М 1:1</text>
<rect x="1832" y="940" width="14" height="14" fill="#C4352B"/>
<rect x="1812" y="940" width="14" height="14" fill="#2E5A51"/>
</svg>
SVG
cat > "$WALL_DIR/petrel-night.svg" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1920 1080" width="1920" height="1080">
<defs><pattern id="mi" width="24" height="24" patternUnits="userSpaceOnUse"><path d="M24 0H0V24" fill="none" stroke="#171E1B" stroke-width="1"/></pattern><pattern id="ma" width="120" height="120" patternUnits="userSpaceOnUse"><path d="M120 0H0V120" fill="none" stroke="#1C2521" stroke-width="1"/></pattern><clipPath id="sheet"><rect x="58" y="58" width="1804" height="964"/></clipPath></defs>
<rect width="1920" height="1080" fill="#141A18"/>
<rect x="48" y="48" width="1824" height="984" fill="url(#mi)"/><rect x="48" y="48" width="1824" height="984" fill="url(#ma)"/>
<rect x="96" y="100" width="140" height="10" fill="#E25A43"/>
<rect x="244" y="100" width="34" height="10" fill="#5E9585"/>
<text x="96.0" y="140.0" font-family="OpenGost Type B TT, OpenGost Type B, IBM Plex Mono, monospace" font-size="15" letter-spacing="5" text-anchor="start" fill="#8FB3A6">ПУЛЬТ 01 · КОНТРОЛЬ</text>
<rect x="1093.2" y="158.7" width="613.0" height="640.9" rx="14" fill="#121816" stroke="#26312D" stroke-width="1.5"/>
<rect x="1098.2" y="163.7" width="603.0" height="630.9" rx="10" fill="none" stroke="#1E2825" stroke-width="0.8"/>
<circle cx="1111.2" cy="176.7" r="6" fill="#34423D" stroke="#0B100E" stroke-width="0.8"/><line x1="1107.5" y1="173.6" x2="1114.8" y2="179.7" stroke="#0B100E" stroke-width="1.9"/>
<circle cx="1688.2" cy="176.7" r="6" fill="#34423D" stroke="#0B100E" stroke-width="0.8"/><line x1="1691.7" y1="173.4" x2="1684.6" y2="179.9" stroke="#0B100E" stroke-width="1.9"/>
<circle cx="1111.2" cy="781.5" r="6" fill="#34423D" stroke="#0B100E" stroke-width="0.8"/><line x1="1113.9" y1="785.5" x2="1108.4" y2="777.6" stroke="#0B100E" stroke-width="1.9"/>
<circle cx="1688.2" cy="781.5" r="6" fill="#34423D" stroke="#0B100E" stroke-width="0.8"/><line x1="1683.9" y1="783.8" x2="1692.4" y2="779.3" stroke="#0B100E" stroke-width="1.9"/>
<text x="1127.2" y="785.5" font-family="OpenGost Type B TT, OpenGost Type B, IBM Plex Mono, monospace" font-size="11" letter-spacing="2" text-anchor="start" fill="#4F7066">@@COORD@@</text>
<text x="1672.2" y="785.5" font-family="OpenGost Type B TT, OpenGost Type B, IBM Plex Mono, monospace" font-size="11" letter-spacing="2" text-anchor="end" fill="#4F7066">ПРИБОР 24Ч</text>
<rect x="1089.2" y="218.7" width="4" height="90" fill="#E25A43"/>
<rect x="48" y="48" width="1824" height="984" fill="none" stroke="#2E3B36" stroke-width="1.5"/>
<rect x="58" y="58" width="1804" height="964" fill="none" stroke="#2E3B36" stroke-width="0.75"/>
<line x1="160" y1="1022" x2="160" y2="1012" stroke="#2E3B36" stroke-width="1"/>
<line x1="224" y1="1022" x2="224" y2="1017" stroke="#2E3B36" stroke-width="1"/>
<line x1="288" y1="1022" x2="288" y2="1017" stroke="#2E3B36" stroke-width="1"/>
<line x1="352" y1="1022" x2="352" y2="1017" stroke="#2E3B36" stroke-width="1"/>
<line x1="416" y1="1022" x2="416" y2="1012" stroke="#2E3B36" stroke-width="1"/>
<line x1="480" y1="1022" x2="480" y2="1017" stroke="#2E3B36" stroke-width="1"/>
<line x1="544" y1="1022" x2="544" y2="1017" stroke="#2E3B36" stroke-width="1"/>
<line x1="608" y1="1022" x2="608" y2="1017" stroke="#2E3B36" stroke-width="1"/>
<line x1="672" y1="1022" x2="672" y2="1012" stroke="#2E3B36" stroke-width="1"/>
<line x1="736" y1="1022" x2="736" y2="1017" stroke="#2E3B36" stroke-width="1"/>
<line x1="800" y1="1022" x2="800" y2="1017" stroke="#2E3B36" stroke-width="1"/>
<line x1="864" y1="1022" x2="864" y2="1017" stroke="#2E3B36" stroke-width="1"/>
<line x1="928" y1="1022" x2="928" y2="1012" stroke="#2E3B36" stroke-width="1"/>
<line x1="992" y1="1022" x2="992" y2="1017" stroke="#2E3B36" stroke-width="1"/>
<line x1="1056" y1="1022" x2="1056" y2="1017" stroke="#2E3B36" stroke-width="1"/>
<line x1="1120" y1="1022" x2="1120" y2="1017" stroke="#2E3B36" stroke-width="1"/>
<line x1="1184" y1="1022" x2="1184" y2="1012" stroke="#2E3B36" stroke-width="1"/>
<line x1="1248" y1="1022" x2="1248" y2="1017" stroke="#2E3B36" stroke-width="1"/>
<line x1="1312" y1="1022" x2="1312" y2="1017" stroke="#2E3B36" stroke-width="1"/>
<line x1="1376" y1="1022" x2="1376" y2="1017" stroke="#2E3B36" stroke-width="1"/>
<rect x="1404" y="924" width="458" height="98" fill="#141A18" stroke="#2E3B36" stroke-width="1.2"/>
<line x1="1404" y1="970" x2="1862" y2="970" stroke="#2E3B36" stroke-width="0.75"/>
<line x1="1654" y1="970" x2="1654" y2="1022" stroke="#2E3B36" stroke-width="0.75"/>
<text x="1420.0" y="957.0" font-family="OpenGost Type B TT, OpenGost Type B, IBM Plex Mono, monospace" font-size="21" letter-spacing="8" text-anchor="start" fill="#8FB3A6">ПЭТРЭЛ</text>
<text x="1420.0" y="1002.0" font-family="OpenGost Type B TT, OpenGost Type B, IBM Plex Mono, monospace" font-size="13" letter-spacing="2" text-anchor="start" fill="#4F7066">ПУЛЬТ / CONSOLE</text>
<text x="1670.0" y="1002.0" font-family="OpenGost Type B TT, OpenGost Type B, IBM Plex Mono, monospace" font-size="13" letter-spacing="2" text-anchor="start" fill="#4F7066">ЛИСТ 1 / 1 · М 1:1</text>
<rect x="1832" y="940" width="14" height="14" fill="#E25A43"/>
<rect x="1812" y="940" width="14" height="14" fill="#5E9585"/>
</svg>
SVG
sed -i "s|@@COORD@@|$COORD|" "$WALL_DIR/petrel-day.svg" "$WALL_DIR/petrel-night.svg"
DAY="$WALL_DIR/petrel-day.svg"; NIGHT="$WALL_DIR/petrel-night.svg"
if command -v rsvg-convert >/dev/null; then
  RES="$(python3 -c "import glob,re
for f in glob.glob('/sys/class/drm/*/modes'):
    m=re.match(r'(\d+)x', open(f).readline())
    if m: print(m.group(1)); break
else: print(1920)")"
  rsvg-convert -w "$RES" "$DAY" -o "$WALL_DIR/petrel-day.png" && DAY="$WALL_DIR/petrel-day.png"
  rsvg-convert -w "$RES" "$NIGHT" -o "$WALL_DIR/petrel-night.png" && NIGHT="$WALL_DIR/petrel-night.png"
fi
gsettings set org.gnome.desktop.background picture-uri "file://$DAY"
gsettings set org.gnome.desktop.background picture-uri-dark "file://$NIGHT"
gsettings set org.gnome.desktop.background picture-options 'zoom'
ok "Instrument-panel wallpapers set (readouts on the left, dial in the right-hand mount)"

# ----------------------------------------------------------------------------- VS Code
step "10. VS Code themes"
if command -v code >/dev/null; then
  BUILD="$(mktemp -d)"
  mkdir -p "$BUILD/extension/themes"
  cat > "$BUILD/extension/package.json" <<'JSON'
{
  "name": "bureau-theme", "displayName": "Bureau", "publisher": "kell", "version": "2.1.0",
  "description": "Bureau Day and Bureau Night color themes (ПЭТРЭЛ palette)",
  "engines": { "vscode": "^1.70.0" }, "categories": ["Themes"],
  "contributes": { "themes": [
    { "label": "Bureau Day", "uiTheme": "vs", "path": "./themes/bureau-day.json" },
    { "label": "Bureau Night", "uiTheme": "vs-dark", "path": "./themes/bureau-night.json" }
  ],
  "iconThemes": [
    { "id": "petrel-files", "label": "Petrel Files", "path": "./fileicons/petrel-files.json" }
  ] }
}
JSON
  python3 - "$BUILD/extension/themes" <<'PY'
import json, sys, os
out = sys.argv[1]
def theme(name, kind, p):
    colors = {
        "editor.background": p["view"], "editor.foreground": p["fg"],
        "editorLineNumber.foreground": p["muted"], "editorLineNumber.activeForeground": p["fg"],
        "editor.selectionBackground": p["sel"], "editor.lineHighlightBackground": p["line"],
        "editorCursor.foreground": p["accent"], "editorIndentGuide.background1": p["border"],
        "editorWhitespace.foreground": p["border"],
        "sideBar.background": p["side"], "sideBar.foreground": p["fg"], "sideBarSectionHeader.background": p["side"],
        "activityBar.background": p["bar"], "activityBar.foreground": p["barfg"], "activityBar.inactiveForeground": p["barmuted"],
        "activityBarBadge.background": p["accent"], "activityBarBadge.foreground": p["onaccent"],
        "titleBar.activeBackground": p["bar"], "titleBar.activeForeground": p["barfg"], "titleBar.inactiveBackground": p["side"],
        "statusBar.background": p["bar"], "statusBar.foreground": p["barfg"], "statusBar.border": p["border"],
        "statusBar.debuggingBackground": p["accent"], "statusBar.debuggingForeground": p["onaccent"],
        "tab.activeBackground": p["view"], "tab.inactiveBackground": p["side"], "tab.activeBorderTop": p["accent"],
        "tab.border": p["border"], "editorGroupHeader.tabsBackground": p["side"],
        "panel.background": p["view"], "panel.border": p["border"], "terminal.background": p["view"],
        "focusBorder": p["accent"], "button.background": p["accent"], "button.foreground": p["onaccent"],
        "badge.background": p["accent"], "badge.foreground": p["onaccent"],
        "input.background": p["view"], "input.border": p["border"], "dropdown.background": p["view"],
        "list.activeSelectionBackground": p["sel"], "list.activeSelectionForeground": p["fg"],
        "list.hoverBackground": p["line"], "list.inactiveSelectionBackground": p["line"],
        "textLink.foreground": p["accent"], "progressBar.background": p["accent"],
        "widget.border": p["border"], "editorWidget.background": p["side"],
    }
    tok = [
        ("comment", p["muted"], "italic"), ("keyword, storage", p["accent"], ""),
        ("string", p["green"], ""), ("constant.numeric, constant.language", p["amber"], ""),
        ("entity.name.function, support.function", p["blue"], ""),
        ("entity.name.type, entity.name.class, support.type", p["teal"], ""),
        ("variable.parameter", p["fg"], "italic"), ("entity.name.tag", p["accent"], ""),
        ("entity.other.attribute-name", p["amber"], ""), ("punctuation", p["muted"], ""),
        ("meta.tag, punctuation.definition.tag", p["muted"], ""),
        ("support.type.property-name, meta.object-literal.key, support.type.property-name.json", p["teal"], ""),
        ("constant.other.color, keyword.other.unit, constant.numeric.css", p["amber"], ""),
        ("entity.other.attribute-name.class.css, entity.other.attribute-name.id.css, entity.other.attribute-name.pseudo-class.css", p["blue"], ""),
        ("storage.type, storage.type.function, storage.modifier", p["accent"], ""),
        ("keyword.operator", p["muted"], ""),
        ("string.template, string.quoted", p["green"], ""),
        ("punctuation.definition.template-expression, punctuation.section.embedded", p["accent"], ""),
        ("support.class, entity.name.type.class, entity.other.inherited-class", p["teal"], ""),
        ("markup.heading, markup.heading entity.name", p["accent"], "bold"),
        ("markup.bold", p["fg"], "bold"), ("markup.italic", p["fg"], "italic"),
        ("markup.inline.raw, markup.fenced_code", p["teal"], ""), ("markup.underline.link, string.other.link", p["blue"], ""),
    ]
    colors.update({f"terminal.ansi{n}": c for n, c in p["ansi"].items()})
    colors.update({"terminalCursor.foreground": p["accent"], "editorBracketMatch.border": p["accent"],
                   "editorBracketHighlight.foreground1": p["teal"], "editorBracketHighlight.foreground2": p["amber"],
                   "editorBracketHighlight.foreground3": p["blue"], "editorGutter.addedBackground": p["teal"],
                   "editorGutter.modifiedBackground": p["amber"], "editorGutter.deletedBackground": p["accent"]})
    return {"name": name, "type": kind, "colors": colors,
            "tokenColors": [{"scope": [s.strip() for s in sc.split(",")], "settings": {"foreground": c, **({"fontStyle": st} if st else {})}} for sc, c, st in tok]}
day = dict(view="#F4EFE2", fg="#1C2220", muted="#5E7A72", sel="#D6E3DC", line="#EEE8D9", accent="#C4352B", onaccent="#F4EFE2",
           border="#D6CCB3", side="#E9E2D0", bar="#2E5A51", barfg="#E9E2D0", barmuted="#A9C4B8",
           green="#2E7A6E", amber="#8A5F14", blue="#2F5673", teal="#2E5A51",
           ansi=dict(Black="#1C2220", Red="#C4352B", Green="#2E5A51", Yellow="#9A6A1E", Blue="#2F5673", Magenta="#7A3E5E",
                     Cyan="#2E7A6E", White="#D6CCB3", BrightBlack="#5E7A72", BrightRed="#E25A43", BrightGreen="#3E7468",
                     BrightYellow="#B9802A", BrightBlue="#4A7396", BrightMagenta="#9A5A7C", BrightCyan="#3F8C84", BrightWhite="#F4EFE2"))
night = dict(view="#141A18", fg="#DDE6DF", muted="#5E7A72", sel="#24403A", line="#1A2320", accent="#E25A43", onaccent="#141A18",
             border="#24302C", side="#111715", bar="#0F1413", barfg="#7FE6C4", barmuted="#4F7066",
             green="#7FE6C4", amber="#F0BE5E", blue="#9DBBD3", teal="#6FC8B8",
             ansi=dict(Black="#1D2622", Red="#E25A43", Green="#7FE6C4", Yellow="#D89B3A", Blue="#7EA3BF", Magenta="#C08AA6",
                       Cyan="#6FC8B8", White="#C9D3CC", BrightBlack="#4F7066", BrightRed="#F07A62", BrightGreen="#A6F2D8",
                       BrightYellow="#F0BE5E", BrightBlue="#9DBBD3", BrightMagenta="#D6A5BF", BrightCyan="#9CE0D2", BrightWhite="#F2F6F3"))
json.dump(theme("Bureau Day", "light", day), open(os.path.join(out, "bureau-day.json"), "w"), indent=1)
json.dump(theme("Bureau Night", "dark", night), open(os.path.join(out, "bureau-night.json"), "w"), indent=1)

# ---- Petrel Files: file and folder icons for the explorer
base = os.path.join(os.path.dirname(out), "fileicons")
os.makedirs(os.path.join(base, "icons"), exist_ok=True)
def page(band, mark=""):
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 16 16">'
            '<path d="M3 1.5H10L13 4.5V14.5H3Z" fill="#F4EFE2" stroke="#8F8673" stroke-width="1"/>'
            '<path d="M10 1.5V4.5H13" fill="none" stroke="#8F8673" stroke-width="1"/>'
            f'<rect x="3.5" y="11" width="9" height="3" fill="{band}"/>{mark}</svg>')
ICON = {
    "folder": '<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 16 16"><path d="M1 3H6L7 4.5H15V13.5H1Z" fill="#2E5A51"/><rect x="1" y="6" width="14" height="7.5" rx="0.6" fill="#E9E2D0" stroke="#B9AE93" stroke-width="0.6"/><rect x="14.4" y="7.5" width="1.2" height="3" fill="#C4352B"/></svg>',
    "folderOpen": '<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 16 16"><path d="M1 3H6L7 4.5H14V7H1Z" fill="#2E5A51"/><path d="M0.6 13.5L2.6 7H15.6L13.6 13.5Z" fill="#E9E2D0" stroke="#B9AE93" stroke-width="0.6"/><rect x="14" y="8" width="1.2" height="3" fill="#C4352B"/></svg>',
    "file": page("#8FAFA4"),
    "code": page("#D89B3A", '<path d="M6 5.5L4.6 7.2L6 8.9M10 5.5L11.4 7.2L10 8.9" fill="none" stroke="#1C2220" stroke-width="1"/>'),
    "web": page("#2E5A51", '<path d="M6 5.5L4.6 7.2L6 8.9M10 5.5L11.4 7.2L10 8.9" fill="none" stroke="#2E5A51" stroke-width="1"/><path d="M8.6 5.2L7.4 9.2" stroke="#C4352B" stroke-width="1"/>'),
    "style": page("#4A7396", '<rect x="5" y="5" width="6" height="4" fill="none" stroke="#4A7396" stroke-width="1"/>'),
    "data": page("#7FE6C4", '<path d="M6.5 5Q5.5 5 5.5 6V6.6Q5.5 7.2 4.8 7.2Q5.5 7.2 5.5 7.8V8.4Q5.5 9.4 6.5 9.4M9.5 5Q10.5 5 10.5 6V6.6Q10.5 7.2 11.2 7.2Q10.5 7.2 10.5 7.8V8.4Q10.5 9.4 9.5 9.4" fill="none" stroke="#2E5A51" stroke-width="0.9"/>'),
    "doc": page("#C4352B", '<path d="M5 5.5H11M5 7.2H11M5 8.9H9" stroke="#8FAFA4" stroke-width="0.9"/>'),
    "image": page("#2E5A51", '<path d="M4.8 9.4L6.8 6.6L8.2 8.2L9.2 7.2L11.2 9.4Z" fill="#2E5A51"/><circle cx="10" cy="5.4" r="0.9" fill="#C4352B"/>'),
    "shell": page("#1C2220", '<path d="M5 5.6L6.6 7.1L5 8.6M7.4 8.8H10" fill="none" stroke="#1C2220" stroke-width="1"/>'),
    "py": page("#9A6A1E", '<path d="M6 5.5L4.6 7.2L6 8.9M10 5.5L11.4 7.2L10 8.9" fill="none" stroke="#9A6A1E" stroke-width="1"/>'),
    "font": page("#5E7A72", '<path d="M8 4.8V9.6M5.6 4.8L8 7.2L10.4 4.8M5.6 9.6L8 7.2L10.4 9.6" fill="none" stroke="#1C2220" stroke-width="0.9"/>'),
    "archive": page("#9A6A1E", '<path d="M5 6.2L8 4.8L11 6.2V8.8L8 10.2L5 8.8ZM5 6.2L8 7.6L11 6.2M8 7.6V10.2" fill="none" stroke="#2E5A51" stroke-width="0.8"/>'),
}
for k, v in ICON.items():
    open(os.path.join(base, "icons", k + ".svg"), "w").write(v)
ext = {"js": "code", "mjs": "code", "cjs": "code", "ts": "code", "tsx": "code", "jsx": "code", "vue": "web", "svelte": "web",
       "html": "web", "htm": "web", "css": "style", "scss": "style", "sass": "style", "less": "style",
       "json": "data", "jsonc": "data", "yml": "data", "yaml": "data", "toml": "data", "xml": "data", "csv": "data",
       "md": "doc", "txt": "doc", "pdf": "doc", "png": "image", "jpg": "image", "jpeg": "image", "webp": "image",
       "gif": "image", "svg": "image", "avif": "image", "ico": "image", "sh": "shell", "bash": "shell",
       "py": "py", "ttf": "font", "otf": "font", "woff": "font", "woff2": "font", "zip": "archive", "gz": "archive", "xz": "archive"}
names = {"package.json": "data", "package-lock.json": "data", "tsconfig.json": "data", "README.md": "doc", ".gitignore": "file"}
langs = {"javascript": "code", "typescript": "code", "javascriptreact": "code", "typescriptreact": "code", "html": "web",
         "css": "style", "scss": "style", "json": "data", "jsonc": "data", "yaml": "data", "markdown": "doc",
         "python": "py", "shellscript": "shell"}
theme_json = {"iconDefinitions": {k: {"iconPath": f"./icons/{k}.svg"} for k in ICON},
              "folder": "folder", "folderExpanded": "folderOpen", "rootFolder": "folder", "rootFolderExpanded": "folderOpen",
              "file": "file", "fileExtensions": ext, "fileNames": names, "languageIds": langs}
json.dump(theme_json, open(os.path.join(base, "petrel-files.json"), "w"), indent=1)
PY
  cat > "$BUILD/extension.vsixmanifest" <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<PackageManifest Version="2.0.0" xmlns="http://schemas.microsoft.com/developer/vsx-schema/2011" xmlns:d="http://schemas.microsoft.com/developer/vsx-schema-design/2011">
  <Metadata>
    <Identity Language="en-US" Id="bureau-theme" Version="2.1.0" Publisher="kell"/>
    <DisplayName>Bureau</DisplayName>
    <Description xml:space="preserve">Bureau Day and Bureau Night color themes</Description>
    <Categories>Themes</Categories>
    <Properties><Property Id="Microsoft.VisualStudio.Code.Engine" Value="^1.70.0"/></Properties>
  </Metadata>
  <Installation><InstallationTarget Id="Microsoft.VisualStudio.Code"/></Installation>
  <Dependencies/>
  <Assets><Asset Type="Microsoft.VisualStudio.Code.Manifest" Path="extension/package.json" Addressable="true"/></Assets>
</PackageManifest>
XML
  cat > "$BUILD/[Content_Types].xml" <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension=".json" ContentType="application/json"/><Default Extension=".vsixmanifest" ContentType="text/xml"/></Types>
XML
  (cd "$BUILD" && python3 -c "
import zipfile, os
with zipfile.ZipFile('bureau-theme.vsix', 'w', zipfile.ZIP_DEFLATED) as z:
    for root, _, files in os.walk('.'):
        for f in files:
            p = os.path.join(root, f)[2:]
            if p != 'bureau-theme.vsix': z.write(p, p)
")
  if code --install-extension "$BUILD/bureau-theme.vsix" --force >/dev/null 2>&1; then
    ok "Installed 'Bureau Day', 'Bureau Night' and the 'Petrel Files' icons"
    SETTINGS="$CONF/Code/User/settings.json"
    if python3 - "$SETTINGS" <<'PY'
import json, os, sys
f = sys.argv[1]
data = {}
if os.path.exists(f):
    try:
        data = json.load(open(f))
    except Exception:
        sys.exit(1)
data.update({"window.autoDetectColorScheme": True,
             "workbench.preferredLightColorTheme": "Bureau Day",
             "workbench.preferredDarkColorTheme": "Bureau Night",
             "workbench.iconTheme": "petrel-files",
             "editor.cursorStyle": "block",
             "terminal.integrated.cursorStyle": "block",
             "terminal.integrated.fontFamily": "'IBM Plex Mono', monospace"})
if "IBM Plex" not in data.get("editor.fontFamily", ""):
    data["editor.fontFamily"] = "'IBM Plex Mono', monospace"
os.makedirs(os.path.dirname(f), exist_ok=True)
json.dump(data, open(f, "w"), indent=2)
PY
    then
      ok "VS Code follows light/dark, uses IBM Plex Mono, Petrel file icons and a block cursor"
    else
      warn "Your VS Code settings file has comments, so it was left alone. In VS Code settings, turn on"
      warn "'Auto Detect Color Scheme' and pick Bureau Day / Bureau Night as the light and dark themes,"
      warn "and choose 'Petrel Files' under File Icon Theme."
    fi
  else
    warn "VS Code didn't accept the theme package; skipped."
  fi
  rm -r -- "${BUILD:?}"
else
  ok "VS Code not installed - skipped"
fi

# ----------------------------------------------------------------------------- done
step "Done"
echo "    1. Log out and back in, so GNOME loads the top bar theme, clock, dial and panel."
echo "    2. Day/Night now follows the sun; you can still flip it any time in Quick Settings -> Dark Style."
echo "    3. Re-run bureau-login-boot.sh so the login and boot screens match the new palette."
echo "    Undo everything: bash $(basename "$0") --undo"
