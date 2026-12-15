#!/usr/bin/env bash
# =============================================================================
#  bureau-theme.sh  (v7.7, PETREL)  -  desktop theme for Fedora / GNOME
#
#  An old Soviet-style digital and analogue display, kept simple and easy on the eyes:
#  warm black, muted orange lettering, thin rules. Amber marks what's in focus, turquoise
#  is the accent, red is every warning and notice. Behind it all, when nothing else is
#  open, Caravaggio's "David with the Head of Goliath" (c. 1607, Vienna, public domain),
#  full width and a little darkened. Dark only. The lettering is the main character: GOST
#  2.304 type B, slanted 15 degrees the way a draughtsman letters a drawing, everywhere it
#  can go. Both cuts are built on your machine from OpenGost: "Petrel GOST" for the interface
#  and documents, and the fixed-width "Petrel GOST Mono" for the terminal and code.
#  Plain English throughout; menus read like an equipment console (labelled plates,
#  NAME . . . VALUE rows, [ BRACKETED ] actions). Icons are small lit display windows.
#
#  What it sets up:
#    - top bar instruments: CPU, memory, battery, network, silver in CAD per ounce, and
#      what's playing, each with a dropdown of detail (top processes, power mode, battery
#      health, totals, a 24-hour price trace...); a red CHECK cell when something needs
#      attention; the emblem at the far left (overview, display emulation, pre-flight check)
#    - the clock: seven-segment digits in the middle of the bar; its dropdown has a
#      24-hour sun dial with day and night, sunrise, sunset, the moon, uptime and a
#      stopwatch. GNOME's calendar is gone; notifications live in a small LOG cell on the
#      right that turns red when something is unread
#    - display emulation: fine scan lines, a soft phosphor bloom, gentler contrast and a
#      gentle vignette over the whole screen. Super+Shift+D (or the emblem's menu) turns it
#      off and on; it steps aside by itself for fullscreen windows and for video, photo and
#      3D editors, so their colours are exact
#    - app styling (Files, Settings, Terminal, Text Editor...), lock screen (the painting,
#      darkened, with a plain clock), very simple icons, terminal palette and status-line
#      prompt, sounds, and a matching VS Code theme in fixed-width GOST
#    - icons: every app, file type and folder as a small backlit display - dark glass, a lit
#      amber glyph with a soft bloom, a fine display mesh
#
#  Usage:  bash bureau-theme.sh                    install / update
#          bash bureau-theme.sh --no-instruments   keep GNOME's own top bar and clock
#          bash bureau-theme.sh --no-emulation     start with the display emulation off
#          bash bureau-theme.sh --no-lock-art      keep GNOME's blurred wallpaper on the lock screen
#          bash bureau-theme.sh --no-icons         keep the standard app icons
#          bash bureau-theme.sh --no-sounds        keep GNOME's sounds (also turns off the login tone)
#          bash bureau-theme.sh --no-startup-sound Petrel sounds, but no login tone
#          bash bureau-theme.sh --no-clock         keep GNOME's top bar clock format
#          bash bureau-theme.sh --undo             back to GNOME defaults
#  Log out and back in once after installing so GNOME loads the extensions.
# =============================================================================
set -Eeuo pipefail

MODE=install; WANT_ICONS=1; WANT_SOUNDS=1; WANT_STARTUP_SOUND=1
WANT_INSTRUMENTS=1; WANT_LOCK_ART=1; WANT_CRT=1
while (( $# )); do
  case "$1" in
    --undo) MODE=undo ;;
    --no-icons) WANT_ICONS=0 ;;
    --no-instruments) WANT_INSTRUMENTS=0 ;;
    --no-emulation) WANT_CRT=0 ;;
    --no-lock-art) WANT_LOCK_ART=0 ;;
    --no-sounds) WANT_SOUNDS=0; WANT_STARTUP_SOUND=0 ;;
    --no-startup-sound) WANT_STARTUP_SOUND=0 ;;
    -h|--help) sed -n '2,/^# ====/p' "$0"; exit 0 ;;
    *) echo "Unknown option: $1 (try --help)"; exit 1 ;;
  esac
  shift
done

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
LOCK_UUID="petrel-lock@kell.local"
EMBLEM_UUID="petrel-emblem@kell.local"
DISPLAY_UUID="petrel-display@kell.local"
INSTR_UUID="petrel-instruments@kell.local"
SHELL_THEME="Petrel"
ICON_DIR="$DATA/icons/Petrel"
CURSOR_DIR="$DATA/icons/Petrel-Cursors"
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
    "$HOME"/.themes/Bureau-*|"$HOME"/.themes/Petrel|"$HOME"/.local/share/gnome-shell/extensions/petrel-emblem@*|"$HOME"/.local/share/gnome-shell/extensions/petrel-display@*|"$HOME"/.local/share/gnome-shell/extensions/petrel-instruments@*|"$HOME"/.local/share/gnome-shell/extensions/bureau-clock@*|"$HOME"/.local/share/gnome-shell/extensions/petrel-dial@*|"$HOME"/.local/share/gnome-shell/extensions/petrel-lock@*|"$HOME"/.local/share/backgrounds/bureau|"$HOME"/.local/share/icons/Petrel|"$HOME"/.local/share/icons/Petrel-Cursors|"$HOME"/.local/share/sounds/Petrel|"$HOME"/.cache/petrel-panel) ;;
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

# The system lettering, made from OpenGost Type B on this machine: "Petrel GOST" (proportional) and
# "Petrel GOST Mono" (fixed-width, for the terminal, code and the boot screen), both slanted 15 degrees
build_petrel_gost() {
  local dir="$HOME/.local/share/fonts/opengost"
  local src
  src="$(find "$dir" -maxdepth 1 -iname '*TypeB*.ttf' ! -iname '*ostroke*' ! -iname 'Petrel*' 2>/dev/null | sort | head -n1 || true)"
  if [[ -z "$src" ]]; then warn "No OpenGost Type B file to build the system lettering from; it stays in IBM Plex."; return 1; fi
  if python3 - "$src" "$dir" >/dev/null <<'PY'
"""Builds the system lettering from OpenGost Type B:
  "Petrel GOST"       the GOST 2.304 type B letters slanted 15 degrees, as on Soviet drawings and equipment plates
  "Petrel GOST Mono"  the same, every letter in an equal-width cell (terminal, code, boot screen)
Usage: gostbuild.py <OpenGostTypeB.ttf> <out-dir>"""
import math, os, sys
from fontTools.ttLib import TTFont
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.boundsPen import BoundsPen
from fontTools.pens.recordingPen import DecomposingRecordingPen

SLANT = math.tan(math.radians(15))
src, out = sys.argv[1], sys.argv[2]


def rename(f, family, psname):
    for rec in list(f['name'].names):
        if rec.nameID in (1, 16, 4):
            rec.string = family
        elif rec.nameID == 2 or rec.nameID == 17:
            rec.string = 'Regular'
        elif rec.nameID == 6:
            rec.string = psname
        elif rec.nameID == 3:
            rec.string = f'{family}; made from OpenGost Type B by bureau-theme.sh'


def build(mono):
    f = TTFont(src)
    gs = f.getGlyphSet()
    hmtx, glyf = f['hmtx'], f['glyf']
    upm = f['head'].unitsPerEm
    cmap = f.getBestCmap()
    zero = cmap.get(ord('0'))
    cell = max(int(hmtx[zero][0]) if zero else 0, int(upm * 0.58))
    new = {}
    for name in f.getGlyphOrder():
        adv = hmtx[name][0]
        rec = DecomposingRecordingPen(gs)
        gs[name].draw(rec)
        # lean every glyph 15 degrees about the baseline
        bp = BoundsPen(None)
        rec.replay(TransformPen(bp, (1, 0, SLANT, 1, 0, 0)))
        pen = TTGlyphPen(None)
        if bp.bounds is None:
            new[name] = (pen.glyph(), cell if mono else adv)
            continue
        if mono:
            xmin, _, xmax, _ = bp.bounds
            ink = xmax - xmin
            sx = min(1.0, cell * 0.92 / ink) if ink > 0 else 1.0
            dx = (cell - ink * sx) / 2 - xmin * sx
            rec.replay(TransformPen(pen, (sx, 0, SLANT * sx, 1, dx, 0)))
            new[name] = (pen.glyph(), cell)
        else:
            # shift back a little so the lean sits over the same footprint
            rec.replay(TransformPen(pen, (1, 0, SLANT, 1, -SLANT * upm * 0.18, 0)))
            new[name] = (pen.glyph(), adv)
    for name, (g, w) in new.items():
        glyf[name] = g
        g.recalcBounds(glyf)
        hmtx[name] = (w, getattr(g, 'xMin', 0))
    f['post'].italicAngle = -15.0
    if mono:
        f['hhea'].advanceWidthMax = cell
        f['post'].isFixedPitch = 1
        f['OS/2'].xAvgCharWidth = cell
        try:
            f['OS/2'].panose.bProportion = 9
        except AttributeError:
            pass
        for t in ('kern', 'GPOS'):
            if t in f:
                del f[t]
    family = 'Petrel GOST Mono' if mono else 'Petrel GOST'
    rename(f, family, family.replace(' ', '') + '-Regular')
    path = os.path.join(out, family.replace(' ', '') + '-Regular.ttf')
    f.save(path)
    return path


for m in (False, True):
    print(build(m))
PY
  then
    fc-cache -f "$dir" >/dev/null 2>&1 || true
    ok "System lettering built: Petrel GOST and Petrel GOST Mono (GOST type B, slanted)"
  else
    warn "Couldn't build the slanted GOST (needs python3-fonttools); using OpenGost as it comes."
    return 1
  fi
}

# ============================================================================= undo
if [[ "$MODE" == undo ]]; then
  step "Removing the theme"
  for k in font-name document-font-name monospace-font-name accent-color color-scheme clock-show-seconds; do gsettings reset org.gnome.desktop.interface "$k"; done
  gsettings reset org.gnome.desktop.wm.preferences titlebar-font 2>/dev/null || true
  for k in picture-uri picture-uri-dark picture-options primary-color; do gsettings reset org.gnome.desktop.background "$k"; done
  gsettings reset org.gnome.shell.extensions.user-theme name 2>/dev/null || true
  ext_list remove "$CLOCK_UUID"
  ext_list remove "$DIAL_UUID"
  ext_list remove "$LOCK_UUID"
  ext_list remove "$EMBLEM_UUID"
  ext_list remove "$DISPLAY_UUID"
  ext_list remove "$INSTR_UUID"
  dconf reset -f /org/gnome/shell/extensions/petrel-instruments/ >/dev/null 2>&1 || true
  dconf reset -f /org/gnome/shell/extensions/petrel-console/ >/dev/null 2>&1 || true
  dconf reset -f /org/gnome/shell/extensions/petrel-display/ >/dev/null 2>&1 || true
  systemctl --user disable --now bureau-mode.service >/dev/null 2>&1 || true
  rm -f -- "$CONF/systemd/user/bureau-mode.service" "$HOME/.local/bin/bureau-mode"
  if [[ -f "$CONF/gtk-4.0/gtk.css" ]] && grep -qF "$MARK" "$CONF/gtk-4.0/gtk.css"; then rm -f -- "$CONF/gtk-4.0/gtk.css"; fi
  rm -f -- "$CONF/gtk-4.0/petrel-frame-day.svg" "$CONF/gtk-4.0/petrel-frame-night.svg" "$CONF/gtk-4.0/petrel-watermark.svg" "$CONF/gtk-4.0/petrel-bracket-left.svg" "$CONF/gtk-4.0/petrel-bracket-right.svg"
  remove_dir "$THEMES/Bureau-Day"
  remove_dir "$THEMES/Bureau-Night"
  remove_dir "$THEMES/$SHELL_THEME"
  remove_dir "$EXT_DIR/$EMBLEM_UUID"
  remove_dir "$EXT_DIR/$DISPLAY_UUID"
  remove_dir "$EXT_DIR/$INSTR_UUID"
  rm -f -- "$HOME/.local/bin/petrel-doctor"
  if [[ -d "$CURSOR_DIR" ]]; then remove_dir "$CURSOR_DIR"; fi
  gsettings reset org.gnome.desktop.interface cursor-theme
  # launchers of your own apps that were pointed at a PETREL icon: put the originals back
  for f in "$HOME"/.local/share/applications/*.desktop; do
    [[ -f "$f" ]] && grep -q '^X-Petrel-Icon=true' "$f" || continue
    orig="$HOME/.local/share/petrel/launcher-originals/$(basename "$f")"
    if [[ -f "$orig" ]]; then mv -f -- "$orig" "$f"; else rm -f -- "$f"; fi
  done
  update-desktop-database "$HOME/.local/share/applications" >/dev/null 2>&1 || true
  remove_dir "$EXT_DIR/$CLOCK_UUID"
  remove_dir "$EXT_DIR/$DIAL_UUID"
  remove_dir "$EXT_DIR/$LOCK_UUID"
  remove_dir "$WALL_DIR"
  remove_dir "$ICON_DIR"
  remove_dir "$SOUND_DIR"
  gsettings reset org.gnome.desktop.sound theme-name
  systemctl --user disable bureau-chime.service >/dev/null 2>&1 || true
  rm -f -- "$CONF/systemd/user/bureau-chime.service" "$HOME/.local/bin/petrel-chime"
  remove_dir "$HOME/.cache/petrel-panel"
  gsettings reset org.gnome.desktop.interface icon-theme
  uuid="$(gsettings get org.gnome.Ptyxis default-profile-uuid 2>/dev/null | tr -d "'" || true)"
  if [[ -n "$uuid" ]]; then
    gsettings reset "org.gnome.Ptyxis.Profile:/org/gnome/Ptyxis/Profiles/$uuid/" palette-id 2>/dev/null || true
    gsettings reset "org.gnome.Ptyxis.Profile:/org/gnome/Ptyxis/Profiles/$uuid/" opacity 2>/dev/null || true
  fi
  gsettings reset org.gnome.Ptyxis use-system-font 2>/dev/null || true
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
sudo dnf install -y --skip-unavailable ibm-plex-mono-fonts ibm-plex-sans-fonts python3-fonttools \
  gnome-shell-extension-user-theme gnome-extensions-app librsvg2-tools >/dev/null
fc-cache -f >/dev/null 2>&1 || true
install_gost
GOST_FAMILY="$(fc-list : family | tr ',' '\n' | sed 's/:.*//; s/^ *//' | grep -i '^OpenGost Type B' | sort | head -n1 || true)"
if [[ -z "$GOST_FAMILY" ]]; then GOST_FAMILY="IBM Plex Sans"; fi
MONO_FAMILY="IBM Plex Mono"
if [[ "$GOST_FAMILY" != "IBM Plex Sans" ]] && build_petrel_gost; then
  FAMILIES="$(fc-list : family)"
  if tr ',' '\n' <<<"$FAMILIES" | sed 's/:.*//; s/^ *//' | grep -qx "Petrel GOST"; then GOST_FAMILY="Petrel GOST"; fi
  if grep -q "Petrel GOST Mono" <<<"$FAMILIES"; then MONO_FAMILY="Petrel GOST Mono"; fi
fi
ok "Interface lettering: $GOST_FAMILY · fixed-width: $MONO_FAMILY"

step "2. Interface fonts, dark style and accent"
gsettings set org.gnome.desktop.interface font-name "$GOST_FAMILY 11"
gsettings set org.gnome.desktop.interface document-font-name "$GOST_FAMILY 11"
gsettings set org.gnome.desktop.wm.preferences titlebar-font "$GOST_FAMILY 11" 2>/dev/null || true
gsettings set org.gnome.desktop.interface monospace-font-name "$MONO_FAMILY 11"
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
gsettings set org.gnome.desktop.interface accent-color 'orange' 2>/dev/null || true
gsettings set org.gnome.desktop.interface clock-show-seconds false
# earlier versions' light/dark follower isn't needed: this theme is dark only
systemctl --user disable --now bureau-mode.service >/dev/null 2>&1 || true
rm -f -- "$CONF/systemd/user/bureau-mode.service" "$HOME/.local/bin/bureau-mode"
ok "Interface and documents: $GOST_FAMILY 11 · terminal and code: $MONO_FAMILY 11 · dark style"

# ----------------------------------------------------------------------------- app colors
step "3. App colors"
mkdir -p "$CONF/gtk-4.0"
backup_if_foreign "$CONF/gtk-4.0/gtk.css"
cat > "$CONF/gtk-4.0/gtk.css" <<'CSS'
/* bureau-theme.sh v7.1 (PETREL) - dark only. Delete this file (or run --undo) to remove it. */
/* An old display, softened: warm black, muted orange lettering in GOST, thin rules. Amber marks what's
   in focus, turquoise is the accent (selection, links, focus), red is every warning and destructive act. */
:root {
  --accent-bg-color: #C99A48; --accent-fg-color: #0D0B09; --accent-color: #55B3A8;
  --destructive-bg-color: #A83A28; --destructive-fg-color: #F2E6DA; --destructive-color: #E0705A;
  --success-bg-color: #3F8C84; --success-fg-color: #0D0B09; --success-color: #55B3A8;
  --warning-bg-color: #A83A28; --warning-fg-color: #F2E6DA; --warning-color: #E0705A;
  --error-bg-color: #A83A28; --error-fg-color: #F2E6DA; --error-color: #E0705A;
  --window-bg-color: #0D0B09; --window-fg-color: #D9934A;
  --view-bg-color: #0B0A08; --view-fg-color: #D9934A;
  --headerbar-bg-color: #0D0B09; --headerbar-fg-color: #D9934A; --headerbar-backdrop-color: #0D0B09;
  --headerbar-shade-color: #2E2215; --headerbar-darker-shade-color: #2E2215;
  --sidebar-bg-color: #0F0D0A; --sidebar-fg-color: #C98A45; --sidebar-backdrop-color: #0F0D0A;
  --sidebar-shade-color: transparent; --sidebar-border-color: #2E2215;
  --secondary-sidebar-bg-color: #0F0D0A; --secondary-sidebar-fg-color: #C98A45; --secondary-sidebar-backdrop-color: #0F0D0A;
  --secondary-sidebar-shade-color: transparent; --secondary-sidebar-border-color: #2E2215;
  --card-bg-color: #110E0B; --card-fg-color: #D9934A; --card-shade-color: #2E2215;
  --dialog-bg-color: #0F0D0A; --dialog-fg-color: #D9934A;
  --popover-bg-color: #100D0A; --popover-fg-color: #D9934A; --popover-shade-color: transparent;
  --thumbnail-bg-color: #110E0B; --thumbnail-fg-color: #D9934A;
  --shade-color: rgb(0 0 0 / 0.5); --scrollbar-outline-color: transparent;
  --border-color: #2E2215;
  --window-radius: 0;
  --petrel-or: #D9934A; --petrel-soft: #B07A40; --petrel-dim: #6E4A26; --petrel-rule: #3A2A18; --petrel-faint: #2E2215;
  --petrel-hi: #E6B65C; --petrel-tur: #55B3A8; --petrel-red: #D3523C; --petrel-redtext: #EE9A86;
}

/* ---------- the window: a thin rule round the edge ---------- */
window.csd, window.csd.solid-csd, dialog.csd, .dialog-sheet.csd { border-radius: 0; }
window.csd:not(.maximized):not(.fullscreen):not(.tiled):not(.tiled-left):not(.tiled-right) {
  box-shadow: 0 0 0 1px var(--petrel-rule), 0 8px 24px rgb(0 0 0 / 0.65);
}
window.csd:backdrop:not(.maximized):not(.fullscreen) { box-shadow: 0 0 0 1px var(--petrel-faint), 0 4px 12px rgb(0 0 0 / 0.5); }
selection, text selection, label selection { background-color: rgb(85 179 168 / 0.45); color: #F2E6DA; }
link, .link, label link { color: var(--petrel-tur); }
*:focus-visible { outline-color: rgb(85 179 168 / 0.8); outline-width: 1px; }

/* ---------- header: one rule beneath, small amber brackets in the corners ---------- */
headerbar, .titlebar:not(headerbar) {
  background-color: #0D0B09;
  background-image: url("petrel-bracket-left.svg"), url("petrel-bracket-right.svg");
  background-repeat: no-repeat; background-position: left top, right top; background-size: 18px 18px;
  box-shadow: inset 0 -1px var(--petrel-rule);
  min-height: 42px;
}
headerbar:backdrop { background-image: none; }
windowtitle .title, headerbar .title { text-transform: uppercase; letter-spacing: 2px; color: var(--petrel-hi); font-weight: normal; }
windowtitle .subtitle { color: var(--petrel-dim); }
headerbar:backdrop windowtitle .title { color: var(--petrel-dim); }

/* ---------- buttons: quiet boxed keys ---------- */
button, menubutton > button, splitbutton > button, splitbutton > menubutton > button, dropdown > button, combobox > box > button {
  background-color: transparent; background-image: none; color: var(--petrel-or);
  border: 1px solid var(--petrel-rule); border-radius: 0; box-shadow: none; text-shadow: none;
}
button:hover { background-color: rgb(217 147 74 / 0.08); border-color: var(--petrel-dim); }
button:active, button:checked { background-color: rgb(217 147 74 / 0.16); color: var(--petrel-hi); border-color: var(--petrel-dim); }
button:disabled { color: var(--petrel-dim); border-color: var(--petrel-faint); }
button.flat:not(:hover):not(:checked):not(:active) { border-color: transparent; }
windowcontrols button { border: 1px solid var(--petrel-rule); border-radius: 0; min-width: 24px; min-height: 24px; padding: 0; }
windowcontrols button > image { background: none; box-shadow: none; color: var(--petrel-soft); }
windowcontrols button:hover { background-color: rgb(217 147 74 / 0.12); }
windowcontrols button.close:hover { border-color: var(--petrel-red); }
windowcontrols button.close:hover > image { color: var(--petrel-redtext); }
button.suggested-action, button.default { background-color: rgb(230 182 92 / 0.16); color: var(--petrel-hi); border-color: rgb(230 182 92 / 0.55); }
button.suggested-action:hover { background-color: rgb(230 182 92 / 0.26); }
/* destructive: red, with a narrow hazard stripe down the left edge */
button.destructive-action {
  color: var(--petrel-redtext); border-color: rgb(211 82 60 / 0.7);
  background-image: linear-gradient(to right, transparent 6px, rgb(211 82 60 / 0.16) 6px),
                    repeating-linear-gradient(45deg, #B89420 0px, #B89420 3px, #141210 3px, #141210 6px);
  padding-left: 14px;
}
button.circular, button.pill { border-radius: 0; }

/* ---------- entries ---------- */
entry, spinbutton, searchbar > revealer > box > entry, .search-entry, passwordentry {
  background-color: #0B0907; color: var(--petrel-hi); font-family: "Petrel GOST Mono", "IBM Plex Mono", monospace; border: 1px solid var(--petrel-rule); border-radius: 0;
  box-shadow: none; caret-color: var(--petrel-hi);
}
entry:focus-within, spinbutton:focus-within { border-color: rgb(85 179 168 / 0.75); outline: none; }
entry.error, entry.warning { border-color: var(--petrel-red); color: var(--petrel-redtext); }

/* ---------- switches, checks, radios: square lamps ---------- */
switch { border-radius: 0; border: 1px solid var(--petrel-rule); background-color: #0B0A08; }
switch:checked { border-color: rgb(230 182 92 / 0.6); background-color: rgb(230 182 92 / 0.1); }
switch > slider { border-radius: 0; background-color: var(--petrel-dim); box-shadow: none; }
switch:checked > slider { background-color: var(--petrel-hi); }
check, radio { border: 1px solid var(--petrel-dim); background-color: #0B0A08; box-shadow: none; }
check { border-radius: 0; } radio { border-radius: 0; }
check:checked, radio:checked { background-color: var(--petrel-hi); border-color: var(--petrel-hi); color: #0D0B09; }

/* ---------- lists: rows separated by thin rules ---------- */
list.boxed-list, .boxed-list, .boxed-list-separate { background-color: transparent; box-shadow: none; border: 1px solid var(--petrel-rule); border-radius: 0; }
.boxed-list > row, list.boxed-list > row { background-color: #0F0D0A; border-bottom: 1px solid var(--petrel-faint); }
.boxed-list-separate > row { background-color: #0F0D0A; border: 1px solid var(--petrel-rule); border-radius: 0; margin-bottom: 6px; }
.boxed-list > row:hover { background-color: rgb(217 147 74 / 0.06); }
row .subtitle { color: var(--petrel-soft); }
/* group titles are label plates, like the top bar menus */
preferencesgroup > box > box.header { background-color: #2A1E12; box-shadow: inset 3px 0 var(--petrel-hi); padding: 4px 10px; margin-bottom: 6px; }
preferencesgroup .header .title, preferencesgroup > box > box.header label.heading {
  color: var(--petrel-hi); text-transform: uppercase; letter-spacing: 1.5px; font-weight: normal;
  text-shadow: 0 0 5px rgb(230 182 92 / 0.45);
}
preferencesgroup > box > box.header .description { color: var(--petrel-soft); }
.heading, .title-1, .title-2, .title-3, .title-4 { color: var(--petrel-hi); font-weight: normal; text-shadow: 0 0 6px rgb(230 182 92 / 0.4); }
/* readings glow a little, like a lit display */
windowtitle .title, headerbar .title, .navigation-sidebar > row:selected label, button.suggested-action label,
switch:checked > slider, check:checked, radio:checked { text-shadow: 0 0 5px rgb(230 182 92 / 0.45); }
.numeric, .monospace, spinbutton > text, .dim-label.numeric { font-family: "Petrel GOST Mono", "IBM Plex Mono", monospace; }
.title-1, .title-2 { text-transform: uppercase; letter-spacing: 2px; }

/* sidebars (Files places, Settings pages): the open page marked with an amber bar */
.navigation-sidebar > row, .navigation-sidebar row { border-radius: 0; margin: 1px 6px; min-height: 32px; background-color: transparent; }
.navigation-sidebar > row:hover { background-color: rgb(217 147 74 / 0.07); }
.navigation-sidebar > row:selected, .navigation-sidebar row:selected {
  background-color: rgb(230 182 92 / 0.08); color: var(--petrel-hi); box-shadow: inset 3px 0 var(--petrel-hi);
}
.navigation-sidebar label { text-transform: uppercase; letter-spacing: 1px; }
/* status pages (empty folders, no results): a dim console message */
statuspage .title { text-transform: uppercase; letter-spacing: 2px; color: var(--petrel-soft); }
statuspage .description { color: var(--petrel-dim); text-transform: uppercase; letter-spacing: 1px; }
statuspage > scrolledwindow > viewport > box > clamp > box > image { color: var(--petrel-dim); -gtk-icon-shadow: 0 0 8px rgb(230 166 76 / 0.25); }

/* selected files and list rows: turquoise */
gridview > child:selected, listview > row:selected, columnview > listview > row:selected, flowbox > flowboxchild:selected {
  background-color: rgb(85 179 168 / 0.14); color: var(--petrel-tur); box-shadow: inset 0 0 0 1px rgb(85 179 168 / 0.6);
}
gridview > child { border-radius: 0; }
columnview > listview > row { border-bottom: 1px solid var(--petrel-faint); }
columnview > header > button { border: none; border-bottom: 1px solid var(--petrel-rule); text-transform: uppercase; color: var(--petrel-soft); }

/* ---------- tabs ---------- */
tabbar tab { border: 1px solid transparent; border-radius: 0; margin: 3px 2px; }
tabbar tab:selected { border-color: var(--petrel-rule); color: var(--petrel-hi); background-color: rgb(230 182 92 / 0.06); box-shadow: inset 0 -2px rgb(230 182 92 / 0.7); }
tabbar tab:hover { background-color: rgb(217 147 74 / 0.06); }

/* ---------- menus and popovers ---------- */
popover > contents, popover.menu > contents, .osd {
  background-color: #100D0A; border: 1px solid var(--petrel-rule); border-radius: 0; box-shadow: 0 6px 18px rgb(0 0 0 / 0.6);
}
popover > arrow { background-color: #100D0A; border: 1px solid var(--petrel-rule); }
popover.menu modelbutton:hover, popover.menu modelbutton:selected { background-color: rgb(217 147 74 / 0.1); color: var(--petrel-hi); }
separator { background-color: var(--petrel-faint); }

/* ---------- bars: segmented ---------- */
progressbar > trough, levelbar > trough, scale > trough { background-color: #0B0A08; border: 1px solid var(--petrel-rule); border-radius: 0; min-height: 6px; }
progressbar > trough > progress {
  background-color: transparent; border-radius: 0;
  background-image: repeating-linear-gradient(to right, #C98A45 0px, #C98A45 7px, transparent 7px, transparent 10px);
}
levelbar > trough > block.filled, levelbar > trough > block.high, levelbar > trough > block.full { background-color: var(--petrel-soft); border-radius: 0; }
levelbar > trough > block.low { background-color: var(--petrel-red); }
scale > trough > highlight { background-color: var(--petrel-soft); border-radius: 0; }
scale > trough > slider { background-color: var(--petrel-hi); border-radius: 0; box-shadow: none; }

/* ---------- console lettering: labels on keys and headings in capitals ---------- */
button label, menubutton label, tabbar tab label, columnview > header > button label, preferencesgroup .header .title { text-transform: uppercase; letter-spacing: 0.5px; }

/* ---------- warnings and notices: red ---------- */
toast { background-color: #100D0A; color: var(--petrel-redtext); border: 1px solid rgb(211 82 60 / 0.7); border-radius: 0; }
banner > revealer > widget { background-color: #5A2418; color: #F2D6CC; }
.error, label.error, .warning, label.warning { color: #E0705A; }
infobar.warning > revealer > box, infobar.error > revealer > box { background-color: #5A2418; color: #F2D6CC; }

/* ---------- scrollbars ---------- */
scrollbar > range > trough > slider { background-color: var(--petrel-rule); border-radius: 0; min-width: 5px; min-height: 5px; }
scrollbar > range > trough > slider:hover { background-color: var(--petrel-dim); }

/* ---------- text ---------- */
textview, textview > text { background-color: #0B0A08; color: var(--petrel-or); }

/* ---------- v7.1: more console ---------- */
/* windows: a double rule round the edge, like a bezel-less panel */
window.csd:not(.maximized):not(.fullscreen):not(.tiled):not(.tiled-left):not(.tiled-right) {
  box-shadow: 0 0 0 1px var(--petrel-rule), 0 0 0 3px #0A0807, 0 0 0 4px var(--petrel-faint), 0 8px 24px rgb(0 0 0 / 0.65);
}
/* popover menus: a plate-like rule at the top and readings in capitals */
popover.menu > contents { border-top: 3px solid var(--petrel-dim); }
popover.menu modelbutton label { text-transform: uppercase; letter-spacing: 1px; }
popover.menu modelbutton accelerator { color: var(--petrel-dim); font-family: "Petrel GOST Mono", "IBM Plex Mono", monospace; }
/* tooltips: a small console note */
tooltip, tooltip.background { background-color: #0F0C09; border: 1px solid var(--petrel-dim); border-radius: 0; color: var(--petrel-hi); }
tooltip label { text-transform: uppercase; letter-spacing: 1px; font-family: "Petrel GOST Mono", "IBM Plex Mono", monospace; }
/* boxed list rows: titles in capitals */
.boxed-list > row .title, list.boxed-list > row .title, row.property .subtitle { text-transform: uppercase; letter-spacing: 1px; }
row.property .title { color: var(--petrel-soft); }
row.property .subtitle { color: var(--petrel-hi); font-family: "Petrel GOST Mono", "IBM Plex Mono", monospace; text-transform: none; }
/* the path bar in Files reads like an address on a console */
.path-bar button label, .linked.path-bar button label { font-family: "Petrel GOST Mono", "IBM Plex Mono", monospace; text-transform: uppercase; letter-spacing: 1px; }

/* ---------- v7.4: Soviet instrument blue-green as a second accent ---------- */
/* the colour of the painted panels in Soviet cockpits; used for "on", progress and the current place */
switch:checked { border-color: rgb(85 179 168 / 0.7); background-color: rgb(85 179 168 / 0.12); }
switch:checked > slider { background-color: #6CC4B8; }
check:checked, radio:checked { background-color: #55B3A8; border-color: #55B3A8; color: #0D0B09; text-shadow: none; }
progressbar > trough > progress { background-color: #55B3A8; background-image: none; }
scale > trough > highlight { background-color: #3E8E87; }
scale > trough > slider { background-color: #6CC4B8; }
levelbar > trough > block.filled, levelbar > trough > block.high, levelbar > trough > block.full { background-color: #3E8E87; }
.navigation-sidebar > row:selected, .navigation-sidebar > row:selected:hover { box-shadow: inset 3px 0 #55B3A8; }
tabbar tab:selected, notebook > header > tabs > tab:checked { box-shadow: inset 0 -2px #55B3A8; }
headerbar { box-shadow: inset 0 -1px #1F3532; }
spinner { color: #55B3A8; }
CSS
rm -f -- "$CONF/gtk-4.0/petrel-frame-day.svg" "$CONF/gtk-4.0/petrel-frame-night.svg" "$CONF/gtk-4.0/petrel-watermark.svg"
cat > "$CONF/gtk-4.0/petrel-bracket-left.svg" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 18 18"><path d="M4 15V4H15" fill="none" stroke="#B07A40" stroke-width="2"/></svg>
SVG
cat > "$CONF/gtk-4.0/petrel-bracket-right.svg" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 18 18"><path d="M3 4H14V15" fill="none" stroke="#B07A40" stroke-width="2"/></svg>
SVG
ok "App styling written to ~/.config/gtk-4.0/gtk.css (apps pick it up when reopened)"

# ----------------------------------------------------------------------------- top bar
step "4. Top bar and menus"
mkdir -p "$THEMES/$SHELL_THEME/gnome-shell"
lock_import=""
if [[ -f "$THEMES/$SHELL_THEME/gnome-shell/lockscreen.css" ]]; then lock_import='@import url("lockscreen.css");'; fi
{
  echo "/* bureau-theme.sh v7.5 (PETREL) */"
  echo '@import url("resource:///org/gnome/shell/theme/gnome-shell-dark.css");'
  [[ -n "$lock_import" ]] && echo "$lock_import"
  echo "stage { font-family: \"$GOST_FAMILY\", sans-serif; }"
  cat <<'CSS'
/* the top bar: a console strip - every readout in its own small lit window */
#panel { background-color: #0A0807; border-bottom: 1px solid #3A2A18; box-shadow: 0 2px 0 #1E160E; height: 34px; }
#panel:overview { background-color: #0D0B09; }
#panel .panel-button {
  color: #D9934A; border: none; border-radius: 2px; margin: 3px 1px; padding: 0 8px;
  -natural-hpadding: 8px; -minimum-hpadding: 6px; background-color: transparent; box-shadow: none;
}
#panel .panel-button:hover, #panel .panel-button:active, #panel .panel-button:checked, #panel .panel-button:focus {
  background-color: rgba(217, 147, 74, 0.10); box-shadow: none; color: #E6B65C;
}
#panel .panel-button .system-status-icon, #panel .panel-button StIcon { color: #C98A45; icon-shadow: 0 0 5px rgba(230, 166, 76, 0.45); }
#panel .petrel-readout, #panel .petrel-lamp, #panel .petrel-mark, #panel .petrel-log { border-radius: 0; margin: 4px 2px; padding: 0 1px; }
#panel .petrel-readout-box, #panel .petrel-lamp-box, #panel .petrel-mark-box {
  background-color: #0F0C09; border: 1px solid #3A2A18; border-radius: 0; padding: 0 8px;
  box-shadow: inset 0 0 6px rgba(230, 166, 76, 0.10);
}
#panel .petrel-readout, #panel .petrel-lamp, #panel .petrel-mark { -natural-hpadding: 1px; -minimum-hpadding: 1px; }
#panel .petrel-readout:hover, #panel .petrel-readout:checked, #panel .petrel-lamp:hover, #panel .petrel-mark:hover, #panel .petrel-mark:checked { background-color: transparent; }
#panel .petrel-mark-box { padding: 0 9px 0 7px; }
#panel .petrel-mark-icon { icon-shadow: 0 0 6px rgba(230, 166, 76, 0.6); }
#panel .petrel-mark-label { color: #E6B65C; font-size: 11px; letter-spacing: 2px; padding-left: 7px; text-shadow: 0 0 6px rgba(230, 182, 92, 0.55); }
#panel .petrel-mark:hover .petrel-mark-box, #panel .petrel-mark:checked .petrel-mark-box { border-color: #6E4A26; background-color: #15100B; }
#panel .petrel-readout:hover .petrel-readout-box, #panel .petrel-readout:checked .petrel-readout-box { border-color: #6E4A26; background-color: #15100B; }
.petrel-tag { font-size: 10.5px; color: #8A6234; letter-spacing: 1px; text-shadow: 0 0 4px rgba(176, 122, 64, 0.35); }
.petrel-value { font-family: "Petrel GOST Mono", "IBM Plex Mono", monospace; font-size: 14px; color: #E6B65C; padding-left: 7px;
  text-shadow: 0 0 6px rgba(230, 182, 92, 0.55); }
#panel .petrel-warn .petrel-readout-box { background-color: #1E0E0A; border-color: #6E2A1E; }
#panel .petrel-warn .petrel-value { color: #EE9A86; text-shadow: 0 0 6px rgba(238, 154, 134, 0.55); }
#panel .petrel-warn .petrel-tag { color: #B86A58; }
#panel .petrel-lamp .petrel-lamp-box { background-color: #2A0F0A; border-color: #8E3020; box-shadow: inset 0 0 8px rgba(211, 82, 60, 0.35); }
#panel .petrel-lamp .petrel-value, #panel .petrel-lamp .petrel-tag { color: #EE9A86; }
#panel .petrel-lamp.petrel-alarm .petrel-lamp-box { background-color: #8E3020; }
#panel .petrel-lamp.petrel-alarm .petrel-value, #panel .petrel-lamp.petrel-alarm .petrel-tag { color: #F7E2DA; }
#panel .petrel-clock { padding: 0 12px; margin: 3px 0; border: 1px solid #3A2A18; border-radius: 0; background-color: #0F0C09;
  box-shadow: inset 0 0 8px rgba(230, 166, 76, 0.12); }
.petrel-clock-date { padding-left: 10px; }
#panel .petrel-log { border: 1px solid #3A2A18; background-color: #0F0C09; padding: 0 8px; }
#panel .petrel-log-unread { background-color: #2A0F0A; border-color: #8E3020; }
#panel .petrel-log-unread .petrel-tag { color: #EE9A86; }
#panel .petrel-log .messages-indicator { color: #EE9A86; }

/* dropdowns: dark console screens with thin rules and lit readings */
.popup-menu-content, .quick-settings, .calendar, .datemenu-popover {
  background-color: #0F0C09; border: 1px solid #4A3320; border-radius: 0; box-shadow: 0 6px 18px rgba(0, 0, 0, 0.6); color: #D9934A;
}
.popup-menu-content { padding: 6px 0; }
.popup-menu-item { color: #D9934A; border-radius: 0; }
.popup-sub-menu { background-color: #0B0907; border-top: 1px solid #2A1E12; border-bottom: 1px solid #2A1E12; }
.popup-menu-item:hover, .popup-menu-item:focus, .popup-menu-item:selected { background-color: rgba(217, 147, 74, 0.10); color: #E6B65C; }
.popup-separator-menu-item .popup-separator-menu-item-separator { background-color: transparent; height: 1px; border-top: 1px dashed #3A2A18; }
/* console readouts: a label plate on each section, NAME . . . VALUE rows, keys in brackets */
.petrel-head { padding: 0; margin: 6px 10px 4px; background-color: #2A1E12; border-left: 3px solid #E6B65C; border-radius: 0; }
.petrel-head-label { color: #E6B65C; font-size: 11px; padding: 3px 8px; letter-spacing: 1.5px; text-shadow: 0 0 5px rgba(230, 182, 92, 0.5); }
.petrel-row { padding-top: 1px; padding-bottom: 1px; min-width: 300px; }
.petrel-row-key { color: #B07A40; font-size: 11.5px; }
.petrel-row-dots { color: #4A3320; font-family: "Petrel GOST Mono", monospace; font-size: 11px; padding: 0 4px; }
.petrel-row-value { font-family: "Petrel GOST Mono", "IBM Plex Mono", monospace; color: #E6B65C; font-size: 12px; text-shadow: 0 0 5px rgba(230, 182, 92, 0.45); }
.petrel-row-value.petrel-warn, .petrel-row-key.petrel-warn { color: #EE9A86; }
.petrel-row-value.petrel-go { color: #55B3A8; }
.petrel-row-value.petrel-hi { color: #E6B65C; }
.petrel-stopwatch { font-size: 14px; }
.petrel-key { border: none; border-radius: 0; padding: 2px 4px; margin-left: 6px; color: #D9934A; font-family: "Petrel GOST Mono", monospace; font-size: 11px; }
.petrel-key:hover { background-color: rgba(217, 147, 74, 0.12); color: #E6B65C; }
.petrel-hint { font-size: 9px; color: #6E4A26; }
.petrel-action { font-family: "Petrel GOST Mono", monospace; font-size: 11px; color: #C98A45; letter-spacing: 1px; }
.petrel-action:hover, .petrel-action:focus { color: #E6B65C; text-shadow: 0 0 5px rgba(230, 182, 92, 0.5); }
.petrel-dial-item { padding: 8px 0; }

/* quick settings (top right): square console keys, titles in capitals */
.quick-toggle, .quick-toggle-menu-button, .quick-menu-toggle .quick-toggle {
  background-color: #0F0C09; color: #D9934A; border: 1px solid #3A2A18; border-radius: 0; box-shadow: none;
}
.quick-toggle .quick-toggle-title, .quick-toggle-menu .header .title { text-transform: uppercase; letter-spacing: 1px; }
.quick-toggle .quick-toggle-subtitle { color: #8A6234; text-transform: uppercase; font-size: 9pt; }
.quick-toggle:hover { background-color: rgba(217, 147, 74, 0.10); }
.quick-toggle:checked, .quick-toggle-menu-button:checked, .quick-menu-toggle .quick-toggle:checked {
  background-color: #2A1E12; color: #E6B65C; border-color: #6E4A26; box-shadow: inset 3px 0 #E6B65C;
}
.quick-toggle:checked .quick-toggle-title { text-shadow: 0 0 5px rgba(230, 182, 92, 0.5); }
.quick-toggle-menu { background-color: #0B0907; border: 1px solid #2E2215; border-radius: 0; }
.quick-settings-system-item .icon-button, .icon-button, .button { border: 1px solid #3A2A18; border-radius: 0; background-color: transparent; color: #D9934A; }
.icon-button:hover, .button:hover { background-color: rgba(217, 147, 74, 0.10); color: #E6B65C; }
.slider { -barlevel-active-background-color: #C98A45; -barlevel-background-color: #2A1E12; -barlevel-height: 4px; -slider-handle-radius: 0; -slider-handle-border-width: 0; color: #E6B65C; }
.quick-slider .slider-bin { border-radius: 0; }

/* notifications are console messages: a red rule down the left, the source in capitals */
.message, .notification-banner, .message-notification-group .message {
  background-color: #0F0C09; border: 1px solid #4A2018; border-left: 3px solid #D3523C; border-radius: 0; box-shadow: none; color: #E8B0A0;
}
.message .message-title, .message-header .message-source-title { color: #EE9A86; text-transform: uppercase; letter-spacing: 1px; text-shadow: 0 0 5px rgba(238, 154, 134, 0.4); }
.message .message-body { color: #D9A898; font-family: "Petrel GOST Mono", "IBM Plex Mono", monospace; }
.message-header .event-time { color: #8A6234; font-family: "Petrel GOST Mono", monospace; }
.message-close-button, .message-expand-button { color: #EE9A86; border: 1px solid rgba(211, 82, 60, 0.5); border-radius: 0; }
.message-list-placeholder { color: #6E4A26; text-transform: uppercase; letter-spacing: 1px; }
.message-list-clear-button { border-radius: 0; text-transform: uppercase; letter-spacing: 1px; }

/* dialogs: framed panels with a plate on top */
.modal-dialog { background-color: #0F0C09; border: 1px solid #3A2A18; border-top: 3px solid #6E4A26; border-radius: 0; color: #D9934A; }
.modal-dialog .modal-dialog-title, .end-session-dialog .modal-dialog-title { text-transform: uppercase; letter-spacing: 1.5px; color: #E6B65C; }
.modal-dialog-button-box .button { border: 1px solid #3A2A18; border-radius: 0; text-transform: uppercase; letter-spacing: 1px; }
.modal-dialog-button-box .button:default, .modal-dialog .button:default { background-color: #2A1E12; color: #E6B65C; border-color: #6E4A26; }
.modal-dialog-button-box .button.destructive-action { background-color: #8E3020; color: #F7E2DA; border-color: #8E3020; }

/* on-screen indicators (volume, brightness): a small framed gauge */
.osd-window { background-color: #0F0C09; border: 1px solid #3A2A18; border-radius: 0; color: #D9934A; }
.osd-window .level { -barlevel-active-background-color: #E6B65C; -barlevel-background-color: #2A1E12; height: 6px; border-radius: 0; }
.osd-window StIcon { icon-shadow: 0 0 6px rgba(230, 166, 76, 0.5); }

/* overview: square frames, labels in capitals */
#overviewGroup { background-color: #0A0807; }
#dash .dash-background { background-color: #0F0C09; border: 1px solid #3A2A18; border-radius: 0; }
.dash-separator { background-color: #3A2A18; }
.search-entry { background-color: #0B0907; color: #E6B65C; border: 1px solid #3A2A18; border-radius: 0; caret-color: #E6B65C;
  font-family: "Petrel GOST Mono", "IBM Plex Mono", monospace; }
.search-entry:focus { border-color: rgba(85, 179, 168, 0.75); }
.app-grid-running-dot, .app-well-app-running-dot { width: 12px; height: 2px; border-radius: 0; background-color: #E6B65C; }
.overview-tile, .app-well-app .overview-icon, .grid-search-result .overview-icon, .app-folder { border-radius: 0; }
.overview-tile .overview-label, .app-well-app .overview-label, .grid-search-result .overview-label { text-transform: uppercase; letter-spacing: 1px; font-size: 9.5pt; color: #B07A40; }
.overview-tile:hover, .app-well-app:hover .overview-icon, .grid-search-result:hover .overview-icon { background-color: rgba(217, 147, 74, 0.08); box-shadow: inset 0 0 0 1px #3A2A18; }
.overview-tile:focus, .app-well-app:focus .overview-icon { background-color: rgba(85, 179, 168, 0.10); box-shadow: inset 0 0 0 1px rgba(85, 179, 168, 0.6); }
.app-folder-dialog { background-color: #0F0C09; border: 1px solid #3A2A18; border-radius: 0; }
.search-section-content, .list-search-result { border-radius: 0; }
.search-provider-icon .list-search-provider-content .list-search-provider-details { text-transform: uppercase; }
.workspace-thumbnail-indicator { border: 1px solid #E6B65C; border-radius: 0; }
.workspace-thumbnail, .workspace-animation { border-radius: 0; }
.window-caption { background-color: #0F0C09; color: #D9934A; border: 1px solid #3A2A18; border-radius: 0; text-transform: uppercase; letter-spacing: 1px; }
.window-close { border-radius: 0; background-color: #2A1E12; color: #E6B65C; }

/* window switcher (Alt+Tab) */
.switcher-list { background-color: #0F0C09; border: 1px solid #3A2A18; border-radius: 0; }
.switcher-list .item-box { border-radius: 0; }
.switcher-list .item-box:selected { background-color: #2A1E12; box-shadow: inset 0 0 0 1px #6E4A26; }
.switcher-list .item-box .label { text-transform: uppercase; letter-spacing: 1px; }

/* lock screen: the painting, darkened; the clock as plain lettering */
.unlock-dialog-clock { background-color: rgba(13, 11, 9, 0.82); border: 1px solid #3A2A18; border-top: 3px solid #6E4A26; border-radius: 0; padding: 16px 34px 14px; }
.unlock-dialog-clock-time { font-family: "Petrel GOST Mono", "IBM Plex Mono", monospace; font-weight: normal; color: #E6B65C; text-shadow: 0 0 10px rgba(230, 182, 92, 0.5); }
.unlock-dialog-clock-date { color: #55B3A8; text-transform: uppercase; }
.unlock-dialog-clock-hint { color: #B07A40; text-transform: uppercase; letter-spacing: 1px; }
.unlock-dialog .login-dialog-prompt-layout { background-color: rgba(15, 12, 9, 0.9); border: 1px solid #3A2A18; border-top: 3px solid #6E4A26; padding: 18px 22px 20px; }
.unlock-dialog .user-widget-label { color: #E6B65C; text-transform: uppercase; letter-spacing: 1px; }
.unlock-dialog .login-dialog-prompt-label { color: #8A6234; text-transform: uppercase; letter-spacing: 1px; }
.unlock-dialog .login-dialog-prompt-entry, .unlock-dialog StPasswordEntry {
  background-color: #0B0907; border: 1px solid #4A3320; border-radius: 0; color: #E6B65C; caret-color: #E6B65C;
  font-family: "Petrel GOST Mono", "IBM Plex Mono", monospace; padding: 6px 10px;
}
.unlock-dialog .notification, .unlock-dialog-notifications-container .notification {
  background-color: #100D0A; border: 1px solid rgba(211, 82, 60, 0.7); border-radius: 2px; color: #E8B0A0;
}

/* the console frame round the lock screen (drawn by the lock-screen extension) */
.petrel-console-frame { margin: 44px 20px 20px 20px; border: 1px solid #4A3320; }
.petrel-console-corner { width: 16px; height: 16px; border-color: #C98A45; border-style: solid; }
.petrel-console-tl { margin: 43px 0 0 19px; border-width: 2px 0 0 2px; }
.petrel-console-tr { margin: 43px 19px 0 0; border-width: 2px 2px 0 0; }
.petrel-console-bl { margin: 0 0 19px 19px; border-width: 0 0 2px 2px; }
.petrel-console-br { margin: 0 19px 19px 0; border-width: 0 2px 2px 0; }
.petrel-console-row { spacing: 12px; background-color: rgba(10, 8, 7, 0.82); padding: 3px 9px; }
.petrel-console-top { margin: 56px 38px 0 38px; }
.petrel-console-bottom { margin: 0 38px 32px 38px; }
.petrel-console-text { font-family: "Petrel GOST Mono", "IBM Plex Mono", monospace; font-size: 11pt; letter-spacing: 1px; }
.petrel-console-hi { color: #E6B65C; text-shadow: 0 0 6px rgba(230, 182, 92, 0.5); }
.petrel-console-soft { color: #B07A40; }
.petrel-console-dim { color: #6E4A26; }
.petrel-console-alarm { color: #EE9A86; text-shadow: 0 0 6px rgba(238, 154, 134, 0.6); }

/* v7.4: Soviet instrument blue-green as a second accent - "on", open and current */
#panel .petrel-readout:checked .petrel-readout-box, #panel .petrel-mark:checked .petrel-mark-box { border-color: #3E8E87; box-shadow: inset 0 0 6px rgba(85, 179, 168, 0.22); }
#panel .petrel-clock:checked { border-color: #3E8E87; }
.petrel-clock-date { color: #55B3A8; text-shadow: 0 0 5px rgba(85, 179, 168, 0.45); }
.quick-toggle:checked, .quick-toggle-menu-button:checked, .quick-menu-toggle .quick-toggle:checked {
  background-color: #12201E; color: #8FD6CC; border-color: #2E6E6A; box-shadow: inset 3px 0 #55B3A8;
}
.quick-toggle:checked .quick-toggle-title { text-shadow: 0 0 5px rgba(85, 179, 168, 0.5); }
.toggle-switch:checked { background-color: #2E6E6A; }
.slider { -barlevel-active-background-color: #55B3A8; }
.osd-window .level { -barlevel-active-background-color: #55B3A8; }
.petrel-row-dots { color: #24403C; }

/* v7.5: the dash. No grey rounded boxes behind the icons - the icons are their own lit windows.
   Hover and the open app grid get a thin square frame instead. */
#dash .dash-item-container > StButton, #dash .dash-item-container .overview-tile, #dash .show-apps,
#dash .overview-tile .overview-icon, #dash .show-apps .overview-icon, #dash .app-well-app .overview-icon,
.dash-item-container .overview-tile, .dash-item-container .show-apps, .show-apps .overview-icon {
  background-color: transparent; background-gradient-direction: none; border-radius: 0; box-shadow: none; border: none;
}
#dash .dash-item-container > StButton:hover .overview-icon, #dash .overview-tile:hover .overview-icon, #dash .show-apps:hover .overview-icon,
#dash .dash-item-container > StButton:focus .overview-icon, #dash .overview-tile:focus .overview-icon, #dash .show-apps:focus .overview-icon {
  background-color: rgba(217, 147, 74, 0.06); box-shadow: inset 0 0 0 1px #4A3320;
}
#dash .show-apps:checked .overview-icon, .show-apps:checked .overview-icon { background-color: rgba(85, 179, 168, 0.08); box-shadow: inset 0 0 0 1px #3E8E87; }
/* the app grid key: GNOME's white dots are hidden and our lamp bank drawn in their place */
#dash .show-apps .overview-icon, .show-apps .overview-icon {
  background-image: url("petrel-show-apps.svg"); background-size: contain; background-repeat: no-repeat; background-position: center;
}
#dash .show-apps StIcon, .show-apps .overview-icon StIcon, .show-apps-icon { color: transparent; icon-shadow: none; }
CSS
} > "$THEMES/$SHELL_THEME/gnome-shell/gnome-shell.css"
cat > "$THEMES/$SHELL_THEME/gnome-shell/petrel-show-apps.svg" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128"><defs><pattern id="mesh" width="4" height="4" patternUnits="userSpaceOnUse"><path d="M0 0.5H4M0.5 0V4" stroke="#000" stroke-width="1" stroke-opacity="0.45"/></pattern><radialGradient id="lamp" cx="0.5" cy="0.5" r="0.6"><stop offset="0" stop-color="#E6A64C" stop-opacity="0.16"/><stop offset="0.7" stop-color="#E6A64C" stop-opacity="0.04"/><stop offset="1" stop-color="#E6A64C" stop-opacity="0"/></radialGradient><filter id="bloom" x="-40%" y="-40%" width="180%" height="180%"><feGaussianBlur in="SourceGraphic" stdDeviation="5" result="w"/><feColorMatrix in="w" type="matrix" values="1 0 0 0 0  0 0.75 0 0 0  0 0 0.45 0 0  0 0 0 0.55 0" result="wide"/><feGaussianBlur in="SourceGraphic" stdDeviation="1.4" result="t"/><feColorMatrix in="t" type="matrix" values="1 0 0 0 0.05  0 1 0 0 0.03  0 0 1 0 0  0 0 0 0.9 0" result="tight"/><feMerge><feMergeNode in="wide"/><feMergeNode in="tight"/><feMergeNode in="SourceGraphic"/></feMerge></filter><filter id="grain" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency="0.9" numOctaves="2" seed="7" result="n"/><feColorMatrix in="n" type="matrix" values="0 0 0 0 0.9  0 0 0 0 0.6  0 0 0 0 0.3  0 0 0 0.09 0"/></filter></defs><rect x="10" y="10" width="108" height="108" fill="#0B0907"/><rect x="10" y="10" width="108" height="108" fill="url(#lamp)"/><rect x="10" y="10" width="108" height="108" filter="url(#grain)"/><rect x="10.75" y="10.75" width="106.5" height="106.5" fill="none" stroke="#4A3320" stroke-width="1.5"/><g filter="url(#bloom)"><rect x="34" y="34" width="16" height="16" fill="#E6B65C"/><rect x="56" y="34" width="16" height="16" fill="#E6B65C"/><rect x="78" y="34" width="16" height="16" fill="#E6B65C"/><rect x="34" y="56" width="16" height="16" fill="#E6B65C"/><rect x="56" y="56" width="16" height="16" fill="#F6CE7E"/><rect x="78" y="56" width="16" height="16" fill="#E6B65C"/><rect x="34" y="78" width="16" height="16" fill="#E6B65C"/><rect x="56" y="78" width="16" height="16" fill="#E6B65C"/><rect x="78" y="78" width="16" height="16" fill="#E6B65C"/></g><rect x="10" y="10" width="108" height="108" fill="url(#mesh)"/></svg>
SVG
rm -f -- "$THEMES/$SHELL_THEME/gnome-shell/emblem-amber.svg"
ext_list add "$USER_THEME_UUID"
gsettings set org.gnome.shell disable-user-extensions false
gsettings set org.gnome.shell.extensions.user-theme name "$SHELL_THEME" 2>/dev/null || warn "Top bar theme takes effect after you log out and back in"
ok "Top bar, dropdowns, notifications and lock clock: warm black, thin rules, GOST lettering"

# ----------------------------------------------------------------------------- top bar clock
# earlier versions' clock, console, emblem and display are all replaced by the instruments
for u in "$CLOCK_UUID" "$DIAL_UUID" "$EMBLEM_UUID" "$DISPLAY_UUID"; do
  ext_list remove "$u"
  remove_dir "$EXT_DIR/$u"
done
gsettings reset org.gnome.desktop.interface clock-show-seconds
if (( WANT_INSTRUMENTS )); then
  step "5. Top bar instruments, clock and display emulation"
  D="$EXT_DIR/$INSTR_UUID"
  mkdir -p "$D/schemas"
  cat > "$D/metadata.json" <<'JSON'
{
  "uuid": "petrel-instruments@kell.local",
  "name": "PETREL instruments",
  "description": "Live readouts with dropdowns across the top bar (CPU, memory, battery, network, silver, what's playing), a seven-segment clock with a sun dial and stopwatch, a red CHECK cell for warnings, and an optional old-display emulation (Super+Shift+D).",
  "shell-version": ["45", "46", "47", "48", "49", "50", "51", "52"],
  "settings-schema": "org.gnome.shell.extensions.petrel-instruments"
}
JSON
  cat > "$D/schemas/org.gnome.shell.extensions.petrel-instruments.gschema.xml" <<'XML'
<?xml version="1.0" encoding="UTF-8"?>
<schemalist>
  <schema id="org.gnome.shell.extensions.petrel-instruments" path="/org/gnome/shell/extensions/petrel-instruments/">
    <key name="crt-enabled" type="b">
      <default>true</default>
      <summary>Old-display emulation</summary>
    </key>
    <key name="toggle-crt" type="as">
      <default><![CDATA[['<Super><Shift>d']]]></default>
      <summary>Turn the display emulation off and on</summary>
    </key>
  </schema>
</schemalist>
XML
  glib-compile-schemas "$D/schemas" 2>/dev/null || warn "Couldn't compile the instruments' settings; the Super+Shift+D shortcut needs glib-compile-schemas"
  cat > "$D/dial.js" <<'JS'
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

// Black instrument face with bone markings and amber hands, mounted in the petrol console
export const PALETTES = {
    night: {
        face: hex('#060909', 0.98), bezel: hex('#2C4648'), rim: hex('#0A1C1E'), ringLine: hex('#132426'),
        nightArc: hex('#1D4C4E'), twilight: hex('#7A5A22'), day: hex('#F2A93B'),
        tick: hex('#E6E0D0'), tickMinor: hex('#55635F'), numeral: hex('#ECE6D6'), numeralMinor: hex('#8C9692'),
        hand: hex('#ECE6D6'), hour: hex('#F2A93B'), seconds: hex('#F2A93B'),
        window: hex('#020404'), readout: hex('#F2A93B'), label: hex('#6F7F7C'), labelStrong: hex('#B9C4BE'),
        caption: hex('#8FA3A0'), captionStrong: hex('#ECE6D6'),
    },
    day: {
        face: hex('#0A0D0D', 0.98), bezel: hex('#46625F'), rim: hex('#123C3E'), ringLine: hex('#16292B'),
        nightArc: hex('#24605F'), twilight: hex('#8A6A2C'), day: hex('#F2A93B'),
        tick: hex('#ECE6D6'), tickMinor: hex('#5E6B68'), numeral: hex('#F3EFE5'), numeralMinor: hex('#93A09C'),
        hand: hex('#F3EFE5'), hour: hex('#F2A93B'), seconds: hex('#F2A93B'),
        window: hex('#020404'), readout: hex('#F7C26A'), label: hex('#7F8D89'), labelStrong: hex('#DCE4DE'),
        caption: hex('#BFD3CF'), captionStrong: hex('#F3EFE5'),
    },
};

export const WEEKDAYS = ['SUN', 'MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT'];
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
    textCentered(cr, 'LOCAL TIME', cx, cy - R * 1.04 - R * 0.07, R * 0.06, P.captionStrong, font, R * 0.03);
    let sunText = 'POLAR NIGHT';
    if (sun && sun.rise !== null)
        sunText = `SUNRISE ${fmtH(sun.rise)}  ·  SUNSET ${fmtH(sun.set)}`;
    else if (sun && sun.polarDay)
        sunText = 'POLAR DAY';
    textCentered(cr, sunText, cx, cy + R * 1.04 + R * 0.13, R * 0.058, P.caption, font, R * 0.022);
}
JS
  cat > "$D/data.js" <<'JS'
// PETREL instruments (v7) - maths, parsers and warning rules (no GNOME imports, testable on its own).
// Part of bureau-theme.sh. Every lamp, needle and counter shows a real reading.
import {hex, src, pad, MONTHS} from './dial.js';

// ---------------------------------------------------------------- layout (reference 1920x1080 pixels)
const GRAMS_PER_OZT = 31.1034768;
const PI = Math.PI, DEG = PI / 180;

// ---------------------------------------------------------------- pure maths / parsing
export function fmtDuration(hours) {
    if (!Number.isFinite(hours) || hours <= 0)
        return '--';
    const m = Math.round(hours * 60);
    if (m >= 24 * 60)
        return `${Math.floor(m / 1440)}D ${pad(Math.floor((m % 1440) / 60))}H`;
    return `${Math.floor(m / 60)}H ${pad(m % 60)}M`;
}

export function fmtRate(bps) {
    if (!Number.isFinite(bps))
        return '--';
    if (bps >= 1e6)
        return `${(bps / 1e6).toFixed(bps >= 1e7 ? 0 : 1)} MB/S`;
    if (bps >= 1e3)
        return `${(bps / 1e3).toFixed(bps >= 1e4 ? 0 : 1)} KB/S`;
    return `${Math.round(bps)} B/S`;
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
    const names = ['NEW MOON', 'WAXING CRESCENT', 'FIRST QUARTER',
        'WAXING GIBBOUS', 'FULL MOON', 'WANING GIBBOUS',
        'LAST QUARTER', 'WANING CRESCENT'];
    const idx = Math.floor((age / SYNODIC) * 8 + 0.5) % 8;
    const daysToFull = ((SYNODIC / 2 - age) % SYNODIC + SYNODIC) % SYNODIC;
    const nextFull = new Date(date.valueOf() + daysToFull * 86400000);
    return {age, k, lit, waxing: age < SYNODIC / 2, name: names[idx], nameEn: names[idx], nextFull};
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
    {re: /^(dnf5?|rpm|dnf5daemon-serv|packagekitd)$/, minCpu: 0.5, label: 'PACKAGES', pkg: true},
    {re: /^(akmods|akmodsbuild|kmodtool)$/, minCpu: 0, label: 'DRIVER BUILD', pkg: true},
    {re: /^(dracut|plymouth-set-de)/, minCpu: 0, label: 'BOOT IMAGE', pkg: true},
    {re: /^(fwupd|fwupdmgr)$/, minCpu: 0.5, label: 'FIRMWARE', pkg: true},
    {re: /^(ffmpeg|ffprobe)$/, minCpu: 0, label: 'VIDEO ENCODE'},
    {re: /^(magick|convert|exiftool)$/, minCpu: 0, label: 'IMAGES'},
    {re: /^(rsync|tar|zip|unzip|7z|xz|gzip|zstd)$/, minCpu: 0, label: 'COPY / ARCHIVE'},
    {re: /^(node|npm|npx|esbuild|vite)$/, minCpu: 5, label: 'WEB BUILD'},
    {re: /^(git|git-remote-http)$/, minCpu: 0, label: 'GIT'},
    {re: /^(python3?|python3\.\d+)$/, minCpu: 5, label: 'PYTHON'},
    {re: /^(flatpak|flatpak-system)/, minCpu: 0.5, label: 'FLATPAK', pkg: true},
    {re: /^(btrfs|btrfs-transacti)/, minCpu: 5, label: 'DISK MAINTENANCE'},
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

// ---------------------------------------------------------------- annunciators
// level: 'go' green (normal state), 'adv' white (advisory), 'caution' amber, 'alarm' red.
// Amber and red light the master CHECK lamp ("look at the panel"), as in Soviet cockpits.
const CELLS = [
    {id: 'ac', en: 'EXT POWER', test: 'go'},
    {id: 'fuel', en: 'LOW BATTERY', test: 'caution'},
    {id: 'heat', en: 'OVERHEAT', test: 'alarm'},
    {id: 'boost', en: 'PERFORMANCE', test: 'adv'},
    {id: 'dgpu', en: 'NVIDIA ACTIVE', test: 'caution'},
    {id: 'mic', en: 'MIC LIVE', test: 'adv'},
    {id: 'link', en: 'NO NETWORK', test: 'caution'},
    {id: 'mem', en: 'MEMORY LOW', test: 'caution'},
    {id: 'disk', en: 'DISK FULL', test: 'alarm'},
    {id: 'reboot', en: 'REBOOT DUE', test: 'adv'},
    {id: 'pkg', en: 'UPDATING', test: 'adv'},
    {id: 'caps', en: 'CAPS LOCK', test: 'adv'},
];

// Returns [{id, en, level, why}] with level null when the lamp is dark
export function annunciators(d) {
    const b = d.battery, ac = b ? b.ac : d.ac;
    const c = d.cpu || {}, m = d.memory, k = d.disk;
    const onBattery = b && b.state === 'discharging';
    const rule = {
        ac: () => ac ? ['go', 'on mains power'] : null,
        fuel: () => {
            if (!onBattery || !Number.isFinite(b.percent))
                return null;
            if (b.percent <= 10)
                return ['alarm', `battery ${Math.round(b.percent)}%, plug in`];
            return b.percent <= 20 ? ['caution', `battery ${Math.round(b.percent)}%`] : null;
        },
        heat: () => {
            if (!Number.isFinite(c.temp))
                return null;
            if (c.temp >= 95)
                return ['alarm', `CPU ${Math.round(c.temp)} °C, at its limit`];
            return c.temp >= 85 ? ['caution', `CPU ${Math.round(c.temp)} °C, running hot`] : null;
        },
        boost: () => d.profile === 'performance' ? ['adv', 'performance profile'] : null,
        dgpu: () => d.dgpu === 'active'
            ? onBattery ? ['caution', 'NVIDIA GPU awake on battery'] : ['adv', 'NVIDIA GPU awake']
            : null,
        mic: () => d.mic ? ['adv', 'microphone in use'] : null,
        link: () => d.link === false ? ['caution', 'no network connection'] : null,
        mem: () => {
            if (!m || !m.total)
                return null;
            const free = m.available / m.total;
            if (free < 0.05)
                return ['alarm', `${Math.round(free * 100)}% free, nearly exhausted`];
            return free < 0.10 ? ['caution', `${Math.round(free * 100)}% free`] : null;
        },
        disk: () => {
            if (!k || !k.size)
                return null;
            const free = k.free / k.size;
            if (free < 0.05)
                return ['alarm', `${Math.round(k.free / 1e9)} GB free, nearly full`];
            return free < 0.10 ? ['caution', `${Math.round(k.free / 1e9)} GB free`] : null;
        },
        reboot: () => d.rebootDue ? ['adv', `kernel ${d.rebootDue} installed, restart to use it`] : null,
        pkg: () => detectOperations(d.procs || []).some(l => PKG_LABELS.includes(l)) ? ['adv', 'software being installed'] : null,
        caps: () => d.caps ? ['adv', 'Caps Lock on'] : null,
    };
    return CELLS.map(cell => {
        let r = null;
        try {
            r = rule[cell.id]();
        } catch (e) {
            r = null;
        }
        if (d.lampTest)
            r = [cell.test, 'lamp test'];
        return {...cell, level: r ? r[0] : null, why: r ? r[1] : ''};
    });
}

export function masterLevel(cells) {
    if (cells.some(c => c.level === 'alarm'))
        return 'alarm';
    return cells.some(c => c.level === 'caution') ? 'caution' : null;
}
JS
  cat > "$D/draw.js" <<'JS'
// PETREL instruments (v7): cairo drawing for the top bar clock and its dropdown (no GNOME imports).
// Soft palette: warm black, a muted orange, amber for what's lit, turquoise accent, red for warnings.
export const P = {
    bg: [0.051, 0.043, 0.035, 1],          // #0D0B09
    ink: [0.851, 0.576, 0.290, 1],         // #D9934A
    dim: [0.431, 0.290, 0.149, 1],         // #6E4A26
    lit: [0.902, 0.714, 0.361, 1],         // #E6B65C
    ghost: [0.902, 0.714, 0.361, 0.07],    // unlit segments
    tur: [0.333, 0.702, 0.659, 1],         // #55B3A8
    red: [0.827, 0.322, 0.235, 1],         // #D3523C
};
const PI = Math.PI;
const src = (cr, c) => cr.setSourceRGBA(c[0], c[1], c[2], c[3]);
export const pad = n => String(n).padStart(2, '0');

// ---------------------------------------------------------------- seven-segment digits
// segments a b c d e f g, lit per digit
const SEG = {
    0: 'abcdef', 1: 'bc', 2: 'abdeg', 3: 'abcdg', 4: 'bcfg', 5: 'acdfg', 6: 'acdefg', 7: 'abc', 8: 'abcdefg', 9: 'abcdfg', '-': 'g', ' ': '',
};
function segment(cr, x, y, w, h, t, s, slant, glow = null) {
    // each segment is a long hexagon; the whole digit leans a little, like an old VFD
    const H = (x0, x1, yc) => [[x0 + t / 2, yc], [x0 + t, yc - t / 2], [x1 - t, yc - t / 2], [x1 - t / 2, yc], [x1 - t, yc + t / 2], [x0 + t, yc + t / 2]];
    const V = (xc, y0, y1) => [[xc, y0 + t / 2], [xc + t / 2, y0 + t], [xc + t / 2, y1 - t], [xc, y1 - t / 2], [xc - t / 2, y1 - t], [xc - t / 2, y0 + t]];
    const g = t * 0.45;   // small gap between segments
    const mid = y + h / 2;
    const shapes = {
        a: H(g, w - g, y + t / 2), g: H(g, w - g, mid), d: H(g, w - g, y + h - t / 2),
        f: V(t / 2, y + g, mid - g), b: V(w - t / 2, y + g, mid - g),
        e: V(t / 2, mid + g, y + h - g), c: V(w - t / 2, mid + g, y + h - g),
    };
    cr.newPath();
    shapes[s].forEach(([px, py], i) => {
        const X = x + px + (y + h - py) * slant;
        if (i)
            cr.lineTo(X, py);
        else
            cr.moveTo(X, py);
    });
    cr.closePath();
    if (glow) {
        // a soft halo round lit segments, like a backlit display
        cr.setLineJoin(1);
        for (const [lw, a] of [[t * 1.9, 0.07], [t * 1.1, 0.12]]) {
            cr.setSourceRGBA(glow[0], glow[1], glow[2], a);
            cr.setLineWidth(lw);
            cr.strokePreserve();
        }
        src(cr, glow);
    }
    cr.fill();
}

// Draws text made of digits, ':' and spaces; returns the width used.
export function drawSegments(cr, x, y, h, text, lit = P.lit, ghost = P.ghost) {
    const w = h * 0.5, t = h * 0.1, slant = 0.08, gap = h * 0.18;
    let cx = x;
    for (const ch of String(text)) {
        if (ch === ':') {
            for (const fy of [0.32, 0.72]) {
                cr.newPath();
                cr.rectangle(cx + (h - h * fy) * slant + t * 0.2, y + h * fy - t / 2, t, t);
                cr.setSourceRGBA(lit[0], lit[1], lit[2], 0.12);
                cr.setLineWidth(t * 1.1);
                cr.strokePreserve();
                src(cr, lit);
                cr.fill();
            }
            cx += t * 1.4 + gap * 0.6;
            continue;
        }
        const on = SEG[ch] ?? '';
        for (const s of 'abcdefg') {
            const isLit = on.includes(s);
            src(cr, isLit ? lit : ghost);
            segment(cr, cx, y, w, h, t, s, slant, isLit ? lit : null);
        }
        cx += w + gap;
    }
    return cx - x - gap;
}
export function segmentsWidth(h, text) {
    const w = h * 0.5, t = h * 0.1, gap = h * 0.18;
    let n = 0;
    for (const ch of String(text))
        n += ch === ':' ? t * 1.4 + gap * 0.6 : w + gap;
    return n - gap;
}

// ---------------------------------------------------------------- 24-hour sun dial
// Noon at the top, midnight at the bottom. Night is shaded, daylight is an amber arc, the hand is now.
const angle = hours => PI / 2 + (hours / 24) * 2 * PI;   // 0 h at the bottom, clockwise
export function drawSunDial(cr, size, opts) {
    const {now, sun, moon, font, mono} = opts;
    const c = size / 2, R = size / 2 - 6;
    const hNow = now.getHours() + now.getMinutes() / 60 + now.getSeconds() / 3600;
    // face
    cr.newPath();
    cr.arc(c, c, R, 0, 2 * PI);
    src(cr, P.bg);
    cr.fillPreserve();
    cr.setLineWidth(1.5);
    src(cr, P.dim);
    cr.stroke();
    // night and daylight
    const rise = sun?.rise, set = sun?.set;
    const ring = R - 16;
    cr.setLineWidth(9);
    if (Number.isFinite(rise) && Number.isFinite(set) && rise !== null && set !== null) {
        cr.newPath();
        cr.arc(c, c, ring, angle(set), angle(rise) + 2 * PI);
        src(cr, [P.dim[0], P.dim[1], P.dim[2], 0.55]);
        cr.stroke();
        cr.newPath();
        cr.arc(c, c, ring, angle(rise), angle(set));
        src(cr, [P.lit[0], P.lit[1], P.lit[2], 0.75]);
        cr.stroke();
    } else {
        cr.newPath();
        cr.arc(c, c, ring, 0, 2 * PI);
        src(cr, sun?.polarDay ? [P.lit[0], P.lit[1], P.lit[2], 0.75] : [P.dim[0], P.dim[1], P.dim[2], 0.55]);
        cr.stroke();
    }
    // hour ticks and numbers
    cr.selectFontFace(mono, 0, 0);
    cr.setFontSize(10);
    for (let h = 0; h < 24; h++) {
        const a = angle(h), long = h % 3 === 0;
        const r1 = R - 3, r2 = R - (long ? 9 : 6);
        cr.newPath();
        cr.moveTo(c + Math.cos(a) * r1, c + Math.sin(a) * r1);
        cr.lineTo(c + Math.cos(a) * r2, c + Math.sin(a) * r2);
        cr.setLineWidth(long ? 1.6 : 1);
        src(cr, long ? P.ink : P.dim);
        cr.stroke();
        if (long) {
            const label = pad(h), ext = cr.textExtents(label), rr = R - 33;
            cr.moveTo(c + Math.cos(a) * rr - ext.width / 2 - ext.xBearing, c + Math.sin(a) * rr + 4);
            src(cr, P.ink);
            cr.showText(label);
        }
    }
    // the hand
    const a = angle(hNow);
    cr.newPath();
    cr.moveTo(c + Math.cos(a) * 14, c + Math.sin(a) * 14);
    cr.lineTo(c + Math.cos(a) * (R - 6), c + Math.sin(a) * (R - 6));
    cr.setLineWidth(2);
    src(cr, P.lit);
    cr.stroke();
    cr.newPath();
    cr.arc(c + Math.cos(a) * (ring), c + Math.sin(a) * ring, 5, 0, 2 * PI);
    src(cr, P.bg);
    cr.fillPreserve();
    cr.setLineWidth(2);
    src(cr, P.lit);
    cr.stroke();
    // the moon in the middle: its lit part, the right way round (as seen from the north)
    if (moon) {
        const mr = 12, k = moon.k;   // k: 1 at new moon, -1 at full
        cr.newPath();
        cr.arc(c, c, mr, 0, 2 * PI);
        src(cr, [P.dim[0], P.dim[1], P.dim[2], 0.5]);
        cr.fill();
        cr.newPath();
        if (moon.waxing) {
            cr.arc(c, c, mr, -PI / 2, PI / 2);
            for (let i = 0; i <= 24; i++) {
                const th = PI / 2 - (i / 24) * PI;
                cr.lineTo(c + mr * k * Math.cos(th), c + mr * Math.sin(th));
            }
        } else {
            cr.arc(c, c, mr, PI / 2, 3 * PI / 2);
            for (let i = 0; i <= 24; i++) {
                const th = -PI / 2 + (i / 24) * PI;
                cr.lineTo(c - mr * k * Math.cos(th), c + mr * Math.sin(th));
            }
        }
        cr.closePath();
        src(cr, P.ink);
        cr.fill();
    }
}

// ---------------------------------------------------------------- price trace for the silver dropdown
export function drawSpark(cr, w, h, points, opts = {}) {
    cr.newPath();
    cr.rectangle(0.5, 0.5, w - 1, h - 1);
    cr.setLineWidth(1);
    src(cr, P.dim);
    cr.stroke();
    cr.save();
    cr.setDash([2, 4], 0);
    for (let i = 1; i < 4; i++) {
        cr.newPath();
        cr.moveTo(0, (h * i) / 4);
        cr.lineTo(w, (h * i) / 4);
        cr.stroke();
    }
    cr.restore();
    if (!points || points.length < 2)
        return;
    const t0 = points[0].t, t1 = points[points.length - 1].t;
    const vs = points.map(p => p.v), lo = Math.min(...vs), hi = Math.max(...vs);
    const span = hi - lo || 1;
    const X = t => 4 + ((t - t0) / (t1 - t0 || 1)) * (w - 8);
    const Y = v => h - 6 - ((v - lo) / span) * (h - 12);
    cr.newPath();
    points.forEach((p, i) => (i ? cr.lineTo(X(p.t), Y(p.v)) : cr.moveTo(X(p.t), Y(p.v))));
    cr.setLineWidth(1.6);
    src(cr, opts.up === false ? P.red : P.tur);
    cr.stroke();
    const last = points[points.length - 1];
    cr.newPath();
    cr.arc(X(last.t), Y(last.v), 2.5, 0, 2 * PI);
    src(cr, P.lit);
    cr.fill();
}
JS
  cat > "$D/crt.js" <<'JS'
// PETREL display emulation (v7.1): a subtle old-display look over the whole screen.
// Fine scan lines, a soft lift on bright pixels like phosphor, a faint warm phosphor cast,
// slightly gentler contrast and a gentle vignette. Every step works on one pixel at a time
// (no blur, no curve), so pointer positions stay exact and it costs little.
// Toggle: Super+Shift+D or the emblem's menu.
//
// GNOME 45-50 draw it with Shell.GLSLEffect; GNOME 51 removed that, so there it is a
// Clutter.ShaderEffect with a Cogl snippet. Nothing here runs when the module loads: if neither
// way works, createCrtEffect() returns null and the rest of the top bar carries on without it.
import Clutter from 'gi://Clutter';
import Cogl from 'gi://Cogl';
import GObject from 'gi://GObject';
import Shell from 'gi://Shell';

const DECLARATIONS = '';
const CODE = `
vec3 c = cogl_color_out.rgb;
// gentler contrast: lift the blacks a touch, bring the whites down a touch
c = c * 0.93 + vec3(0.014, 0.011, 0.008);
// phosphor: bright pixels bloom very slightly, with a faint warm cast
c += pow(max(c - vec3(0.60), vec3(0.0)), vec3(2.0)) * vec3(0.52, 0.46, 0.36);
// fine scan lines: one row in three a little darker
float row = mod(floor(gl_FragCoord.y), 3.0);
c *= (row < 0.5) ? 0.88 : 1.0;
// gentle vignette towards the corners
vec2 p = cogl_tex_coord_in[0].xy - vec2(0.5);
c *= 1.0 - dot(p, p) * 0.30;
cogl_color_out.rgb = clamp(c, 0.0, 1.0);
`;

function fragmentHook() {
    return Cogl?.SnippetHook?.FRAGMENT ?? Shell?.SnippetHook?.FRAGMENT;
}

let GlslClass = null;
let ShaderClass = null;

function viaGlslEffect() {
    if (!Shell.GLSLEffect)
        return null;
    GlslClass ??= GObject.registerClass(
        class PetrelCrtEffect extends Shell.GLSLEffect {
            vfunc_build_pipeline() {
                this.add_glsl_snippet(fragmentHook(), DECLARATIONS, CODE, false);
            }
        });
    return new GlslClass();
}

function viaShaderEffect() {
    if (!Clutter.ShaderEffect || !Cogl?.Snippet)
        return null;
    try {
        ShaderClass ??= GObject.registerClass(
            class PetrelCrtShader extends Clutter.ShaderEffect {
                vfunc_get_static_snippet() {
                    return Cogl.Snippet.new(fragmentHook(), DECLARATIONS, CODE);
                }
            });
        return new ShaderClass();
    } catch (e) {
        console.warn(`Petrel: shader effect subclass: ${e}`);
    }
    // last try: the ready-made constructor that takes a snippet
    const snippet = Cogl.Snippet.new(fragmentHook(), DECLARATIONS, CODE);
    return Clutter.ShaderEffect.new_with_snippet(snippet);
}

export function createCrtEffect() {
    for (const make of [viaGlslEffect, viaShaderEffect]) {
        try {
            const effect = make();
            if (effect)
                return effect;
        } catch (e) {
            console.warn(`Petrel: display emulation: ${e}`);
        }
    }
    return null;
}
JS
  cat > "$D/extension.js" <<'JS'
// PETREL instruments (v7.3): console readouts across the left of the top bar (CPU, memory, battery,
// network, silver in CAD per ounce, what's playing), each with a dropdown laid out like an equipment
// readout; a red CHECK lamp when something needs attention; a seven-segment clock in the middle with a
// 24-hour sun dial, moon, uptime and a stopwatch in its dropdown; notifications in a small LOG cell on
// the right; and the optional old-display emulation (Super+Shift+D). Part of bureau-theme.sh (v7).
import GLib from 'gi://GLib';
import Gio from 'gi://Gio';
import St from 'gi://St';
import Clutter from 'gi://Clutter';
import Meta from 'gi://Meta';
import Shell from 'gi://Shell';
import Soup from 'gi://Soup?version=3.0';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import * as PanelMenu from 'resource:///org/gnome/shell/ui/panelMenu.js';
import * as PopupMenu from 'resource:///org/gnome/shell/ui/popupMenu.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';
import {sunTimes} from './dial.js';
import {parseTop, parseMeminfo, parseNetDev, cmpVersion, annunciators, masterLevel, fmtDuration, moonInfo, detectOperations} from './data.js';
import {drawSegments, segmentsWidth, drawSunDial, drawSpark, pad} from './draw.js';
import {createCrtEffect} from './crt.js';

const DEFAULTS = {
    latitude: 49.28, longitude: -123.12,   // for sunrise and sunset
    silver: true,                          // fetch the silver spot price (xaus.com, every 15 minutes)
    weather: true,                         // fetch the weather for the place above (open-meteo.com, no key, every 20 minutes)
    place: 'VANCOUVER',                    // the name shown on the weather readout
    units: 'metric',                       // 'metric' (°C, km/h, mm) or 'imperial' (°F, mph, in)
    currency: 'CAD',
    cautionSound: true,                    // warning chime when a red alarm comes on
    preflight: true,                       // a pre-flight summary once per login
    // the display emulation switches itself off while one of these is the focused window,
    // and for any fullscreen window (games, video), so colours and speed are untouched there
    crtOffFor: ['resolve', 'davinci', 'kdenlive', 'shotcut', 'blender', 'obs', 'pitivi', 'flowblade',
        'lightworks', 'olive', 'natron', 'cinelerra', 'handbrake', 'darktable', 'rawtherapee', 'gimp', 'krita', 'inkscape'],
    crtFullscreenOff: true,
    font: 'Petrel GOST',
    mono: 'Petrel GOST Mono',
};
const SILVER_URL = 'https://xaus.com/api/v1/spot?currency=';
const WEATHER_URL = 'https://api.open-meteo.com/v1/forecast';
// WMO weather codes as short console words
const WX_WORD = {0: 'CLEAR', 1: 'FAIR', 2: 'PART CLOUD', 3: 'OVERCAST', 45: 'FOG', 48: 'RIME FOG', 51: 'DRIZZLE', 53: 'DRIZZLE',
    55: 'DRIZZLE', 56: 'FRZ DRIZZLE', 57: 'FRZ DRIZZLE', 61: 'RAIN', 63: 'RAIN', 65: 'HEAVY RAIN', 66: 'FRZ RAIN', 67: 'FRZ RAIN',
    71: 'SNOW', 73: 'SNOW', 75: 'HEAVY SNOW', 77: 'SNOW GRAINS', 80: 'SHOWERS', 81: 'SHOWERS', 82: 'HEAVY SHOWERS',
    85: 'SNOW SHOWERS', 86: 'SNOW SHOWERS', 95: 'STORM', 96: 'STORM, HAIL', 99: 'STORM, HAIL'};
const COMPASS = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
const OZT = 31.1034768;
const decoder = new TextDecoder();
const EN_WD = ['SUN', 'MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT'];
const EN_MO = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];
const EN_MONTH = ['JANUARY', 'FEBRUARY', 'MARCH', 'APRIL', 'MAY', 'JUNE', 'JULY', 'AUGUST', 'SEPTEMBER', 'OCTOBER', 'NOVEMBER', 'DECEMBER'];
const EN_DAY = ['SUNDAY', 'MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY', 'FRIDAY', 'SATURDAY'];
const CLOCK_H = 18;   // segment height in the top bar, pixels

// Remembered for the whole login session (it survives lock/unlock, which re-enables extensions)
let sessionStarted = false;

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
const n0 = v => (Number.isFinite(v) ? String(Math.round(v)) : '--');
function rate(bps) {
    if (!Number.isFinite(bps))
        return '--';
    if (bps < 1e3)
        return `${Math.round(bps)}B`;
    if (bps < 1e6)
        return `${(bps / 1e3).toFixed(bps < 1e4 ? 1 : 0)}K`;
    return `${(bps / 1e6).toFixed(bps < 1e7 ? 1 : 0)}M`;
}
const gb = bytes => (Number.isFinite(bytes) ? `${(bytes / 1e9).toFixed(1)} GB` : '--');
function launch(ids, fallback) {
    for (const id of ids) {
        const app = Shell.AppSystem.get_default().lookup_app(id);
        if (app) {
            app.activate();
            return;
        }
    }
    if (fallback) {
        try {
            GLib.spawn_command_line_async(fallback);
        } catch (e) { /* not installed */ }
    }
}

export default class PetrelInstruments extends Extension {
    enable() {
        this._cfg = {...DEFAULTS, ...this._readConfig()};
        this._sources = [];
        this._data = {now: new Date()};
        this._prevCpu = null;
        this._prevNet = null;
        this._alarmsOn = new Set();
        this._rows = {};
        this._rowParts = {};
        this._stopwatch = {start: 0, elapsed: 0, running: false};
        try {
            this._settings = this.getSettings();
        } catch (e) {
            this._settings = null;
        }

        // GNOME's workspace dots: the emblem's menu opens the overview instead (Super does too)
        this._activities = Main.panel.statusArea?.activities?.container ?? null;
        this._activities?.hide();
        // each part is built on its own, so one that fails can't leave the bar empty
        for (const [name, step] of [['emblem', () => this._buildMark()], ['readouts', () => this._buildReadouts()],
            ['check lamp', () => this._buildLamp()], ['clock', () => this._buildClock()],
            ['date menu', () => this._takeOverDateMenu()], ['display emulation', () => this._setupCrt()]]) {
            try {
                step();
            } catch (e) {
                console.error(`Petrel: ${name} failed: ${e}\n${e.stack ?? ''}`);
            }
        }

        try {
            // GNOME 47+ reaches the backend through the stage; older versions through Clutter
            const backend = global.backend ?? global.stage?.context?.get_backend?.() ?? global.stage?.get_context?.()?.get_backend?.() ??
                Clutter.get_default_backend?.();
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
        this._every(2, () => this._pollFast());
        this._every(3, () => this._pollMedia());
        this._every(60, () => {
            this._pollDisk();
            this._findGpu();
        });
        this._every(10, () => this._pollProcs());
        this._every(600, () => this._pollKernel());
        if (this._cfg.silver) {
            this._session = new Soup.Session({timeout: 20, user_agent: 'petrel-instruments/1.0 (GNOME desktop readout)'});
            this._pollSilver();
            this._every(15 * 60, () => this._pollSilver());
        }
        if (this._cfg.weather) {
            this._session ??= new Soup.Session({timeout: 20, user_agent: 'petrel-instruments/1.0 (GNOME desktop readout)'});
            this._pollWeather();
            this._every(20 * 60, () => this._pollWeather());
        }
        // the clock ticks on the second
        this._clockTick();
        if (this._cfg.preflight && !sessionStarted)
            this._once(12000, () => this._preflight());
        sessionStarted = true;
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
        if (this._sunKey !== key) {
            this._sun = sunTimes(now, this._cfg.latitude, this._cfg.longitude);
            this._sunKey = key;
        }
        return this._sun;
    }

    // ------------------------------------------------------------ dropdown building blocks
    _head(menu, en) {
        // a label plate across the top of a section
        const item = new PopupMenu.PopupBaseMenuItem({reactive: false, can_focus: false, style_class: 'petrel-head'});
        item.add_child(new St.Label({text: en, x_expand: true, style_class: 'petrel-head-label'}));
        menu.addMenuItem(item);
    }

    _row(menu, key, en) {
        // NAME . . . . . . . . VALUE
        const item = new PopupMenu.PopupBaseMenuItem({reactive: false, can_focus: false, style_class: 'petrel-row'});
        const k = new St.Label({text: en, style_class: 'petrel-row-key', y_align: Clutter.ActorAlign.CENTER});
        // the leader is a plain label that is cut off with the usual ellipsis when space runs out;
        // (v7.1 forced its natural width below its minimum, which GNOME 51's layout aborts on)
        const dots = new St.Label({text: ' ' + '. '.repeat(24), x_expand: true, style_class: 'petrel-row-dots', y_align: Clutter.ActorAlign.CENTER});
        const v = new St.Label({text: '--', style_class: 'petrel-row-value', y_align: Clutter.ActorAlign.CENTER});
        item.add_child(k);
        item.add_child(dots);
        item.add_child(v);
        menu.addMenuItem(item);
        this._rows[key] = v;
        this._rowParts[key] = {item, en: k};
        return v;
    }

    _action(menu, en, fn) {
        const item = new PopupMenu.PopupMenuItem(`[ ${en.toUpperCase()} ]`);
        item.add_style_class_name('petrel-action');
        item.connect('activate', fn);
        menu.addMenuItem(item);
        return item;
    }

    _set(key, text, cls = null) {
        const l = this._rows[key];
        if (!l)
            return;
        l.text = text;
        for (const c of ['petrel-warn', 'petrel-go', 'petrel-hi'])
            l.remove_style_class_name(c);
        if (cls)
            l.add_style_class_name(cls);
    }

    // ------------------------------------------------------------ the emblem (top bar, far left)
    _buildMark() {
        const file = GLib.build_filenamev([this.path, 'mark.svg']);
        this._mark = new PanelMenu.Button(0.0, 'PETREL', false);
        this._mark.add_style_class_name('petrel-mark');
        const markBox = new St.BoxLayout({y_align: Clutter.ActorAlign.CENTER, style_class: 'petrel-mark-box'});
        if (exists(file))
            markBox.add_child(new St.Icon({gicon: Gio.icon_new_for_string(file), icon_size: 16, y_align: Clutter.ActorAlign.CENTER, style_class: 'petrel-mark-icon'}));
        markBox.add_child(new St.Label({text: 'PETREL', y_align: Clutter.ActorAlign.CENTER, style_class: 'petrel-mark-label'}));
        this._mark.add_child(markBox);
        const m = this._mark.menu;
        this._head(m, 'PETREL-4');
        this._action(m, 'Overview', () => Main.overview.toggle());
        this._crtSwitch = new PopupMenu.PopupSwitchMenuItem('DISPLAY EMULATION', true);
        this._crtSwitch.connect('toggled', (item, state) => this._setCrt(state));
        m.addMenuItem(this._crtSwitch);
        this._crtHint = new PopupMenu.PopupMenuItem('SUPER + SHIFT + D', {reactive: false});
        this._crtHint.add_style_class_name('petrel-hint');
        m.addMenuItem(this._crtHint);
        m.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());
        this._action(m, 'Pre-flight check', () => this._preflight());
        Main.panel.addToStatusArea('petrel-mark', this._mark, 0, 'left');
    }

    // ------------------------------------------------------------ readouts (top bar, left)
    _readout(key, en, index, side = 'left') {
        const btn = new PanelMenu.Button(0.0, `Petrel ${en}`, false);
        btn.add_style_class_name('petrel-readout');
        const box = new St.BoxLayout({y_align: Clutter.ActorAlign.CENTER, style_class: 'petrel-readout-box'});
        box.add_child(new St.Label({text: en, y_align: Clutter.ActorAlign.CENTER, style_class: 'petrel-tag'}));
        const value = new St.Label({text: '--', y_align: Clutter.ActorAlign.CENTER, style_class: 'petrel-value'});
        box.add_child(value);
        btn.add_child(box);
        Main.panel.addToStatusArea(`petrel-${key}`, btn, index, side);
        return {btn, value, menu: btn.menu};
    }

    _buildReadouts() {
        const R = this._readouts = {};
        // CPU
        R.cpu = this._readout('cpu', 'CPU', 1);
        let m = R.cpu.menu;
        this._head(m, 'PROCESSOR');
        this._row(m, 'cpuLoad', 'LOAD');
        this._row(m, 'cpuTemp', 'TEMPERATURE');
        this._row(m, 'cpuFan', 'FAN');
        this._row(m, 'gpu', 'NVIDIA GPU');
        this._row(m, 'busy', 'BUSY WITH');
        m.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());
        this._head(m, 'TOP PROCESSES');
        for (let i = 0; i < 5; i++)
            this._row(m, `cpuTop${i}`, '', '');
        m.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());
        this._head(m, 'POWER MODE');
        this._profileItems = {};
        for (const [id, en] of [['performance', 'Performance'], ['balanced', 'Balanced'], ['power-saver', 'Power saver']]) {
            this._profileItems[id] = this._action(m, en, () => this._setProfile(id));
        }
        m.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());
        this._action(m, 'System Monitor', () => launch(['org.gnome.SystemMonitor.desktop', 'gnome-system-monitor.desktop'], 'gnome-system-monitor'));

        // memory and storage
        R.mem = this._readout('mem', 'MEM', 2);
        m = R.mem.menu;
        this._head(m, 'MEMORY');
        this._row(m, 'memUsed', 'IN USE');
        this._row(m, 'memFree', 'AVAILABLE');
        this._row(m, 'swap', 'SWAP');
        m.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());
        this._head(m, 'TOP PROCESSES');
        for (let i = 0; i < 5; i++)
            this._row(m, `memTop${i}`, '', '');
        m.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());
        this._head(m, 'STORAGE');
        this._row(m, 'diskFree', 'FREE');
        this._row(m, 'diskUsed', 'USED');
        m.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());
        this._action(m, 'Disk Usage', () => launch(['org.gnome.baobab.desktop'], 'baobab'));

        // battery
        R.bat = this._readout('bat', 'BAT', 3);
        m = R.bat.menu;
        this._head(m, 'BATTERY');
        this._row(m, 'batPct', 'CHARGE');
        this._row(m, 'batState', 'STATE');
        this._row(m, 'batLeft', 'TIME LEFT');
        this._row(m, 'batWatts', 'DRAW');
        this._row(m, 'batHealth', 'HEALTH');
        m.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());
        this._action(m, 'Power settings', () => launch([], 'gnome-control-center power'));

        // network
        R.net = this._readout('net', 'NET', 4);
        m = R.net.menu;
        this._head(m, 'NETWORK');
        this._row(m, 'netLink', 'LINK');
        this._row(m, 'netDown', 'DOWN');
        this._row(m, 'netUp', 'UP');
        this._row(m, 'netRx', 'RECEIVED');
        this._row(m, 'netTx', 'SENT');
        m.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());
        this._action(m, 'Network settings', () => launch([], 'gnome-control-center wifi'));

        // silver
        if (this._cfg.silver) {
            R.ag = this._readout('ag', 'AG', 5);
            m = R.ag.menu;
            this._head(m, `SILVER · ${String(this._cfg.currency).toUpperCase()}`);
            this._row(m, 'agOz', 'PER TROY OUNCE');
            this._row(m, 'agG', 'PER GRAM');
            this._row(m, 'agUsd', 'IN USD');
            this._row(m, 'agDay', '24 H CHANGE');
            this._row(m, 'agRange', '24 H LOW – HIGH');
            const chart = new PopupMenu.PopupBaseMenuItem({reactive: false, can_focus: false});
            this._spark = new St.DrawingArea({width: 300, height: 74, x_expand: true});
            this._spark.connect('repaint', a => this._paintSpark(a));
            chart.add_child(this._spark);
            m.addMenuItem(chart);
            this._row(m, 'agTime', 'UPDATED');
            m.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());
            this._action(m, 'Refresh now', () => this._pollSilver());
        }

        // what's playing (only while something plays)
        // weather (shown once the first reading is in)
        if (this._cfg.weather) {
            // on the right, by the LOG cell, so the left side keeps room for the instruments
            R.wx = this._readout('wx', 'WX', 0, 'right');
            R.wx.btn.visible = false;
            m = R.wx.menu;
            this._head(m, `WEATHER · ${String(this._cfg.place).toUpperCase()}`);
            this._row(m, 'wxNow', 'NOW');
            this._row(m, 'wxFeels', 'FEELS LIKE');
            this._row(m, 'wxWind', 'WIND');
            this._row(m, 'wxHum', 'HUMIDITY');
            this._row(m, 'wxPres', 'PRESSURE');
            this._row(m, 'wxRain', 'RAIN, NEXT 6 H');
            this._head(m, 'OUTLOOK');
            this._row(m, 'wxToday', 'TODAY');
            this._row(m, 'wxTomorrow', 'TOMORROW');
            this._row(m, 'wxTime', 'UPDATED');
            m.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());
            this._action(m, 'Refresh now', () => this._pollWeather());
            this._action(m, 'Weather', () => launch(['org.gnome.Weather.desktop'], 'gnome-weather'));
        }

        R.air = this._readout('air', 'AIR', 0, 'right');
        R.air.btn.visible = false;
        m = R.air.menu;
        this._head(m, 'NOW PLAYING');
        this._row(m, 'airTitle', 'TITLE');
        this._row(m, 'airArtist', 'ARTIST');
        this._row(m, 'airPlayer', 'PLAYER');
        m.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());
        this._action(m, 'Play / pause', () => this._mpris('PlayPause'));
        this._action(m, 'Next', () => this._mpris('Next'));
        this._action(m, 'Previous', () => this._mpris('Previous'));
    }

    // ------------------------------------------------------------ CHECK lamp (red, only when needed)
    _buildLamp() {
        this._lamp = new PanelMenu.Button(0.0, 'Petrel warning lamp', false);
        this._lamp.add_style_class_name('petrel-lamp');
        const box = new St.BoxLayout({y_align: Clutter.ActorAlign.CENTER, style_class: 'petrel-lamp-box'});
        const tag = new St.Label({text: 'CHECK', y_align: Clutter.ActorAlign.CENTER, style_class: 'petrel-tag'});
        this._lampCount = new St.Label({text: '1', y_align: Clutter.ActorAlign.CENTER, style_class: 'petrel-value'});
        box.add_child(tag);
        box.add_child(this._lampCount);
        this._lamp.add_child(box);
        this._lamp.visible = false;
        Main.panel.addToStatusArea('petrel-caution', this._lamp, 7, 'left');
        this._lampKey = '';
    }

    _updateCaution() {
        const d = this._data;
        if (!d)
            return;
        const cells = annunciators(d);
        const lit = cells.filter(c => c.level === 'caution' || c.level === 'alarm');
        const level = masterLevel(cells);
        const alarms = new Set(cells.filter(c => c.level === 'alarm').map(c => c.id));
        const fresh = [...alarms].some(id => !this._alarmsOn.has(id));
        this._alarmsOn = alarms;
        if (fresh && this._cfg.cautionSound) {
            try {
                global.display.get_sound_player().play_from_theme('dialog-warning', 'Petrel: warning', null);
            } catch (e) { /* no sound player */ }
        }
        this._lit = new Set(lit.map(c => c.id));
        if (!this._lamp)
            return;
        const key = `${level}|${lit.map(c => `${c.id}:${c.level}:${c.why}`).join(';')}`;
        if (key === this._lampKey)
            return;
        this._lampKey = key;
        this._lamp.visible = Boolean(level);
        this._lamp.remove_style_class_name('petrel-alarm');
        if (level === 'alarm')
            this._lamp.add_style_class_name('petrel-alarm');
        this._lampCount.text = String(lit.length);
        this._lamp.menu.removeAll();
        this._head(this._lamp.menu, 'NEEDS ATTENTION');
        for (const c of lit) {
            const i = c.why.indexOf(' · ');
            const why = i < 0 ? c.why : c.why.slice(i + 3);
            const v = this._row(this._lamp.menu, `lamp-${c.id}`, `${c.level === 'alarm' ? '■' : '□'} ${c.en}`);
            v.text = why.toUpperCase();
            v.add_style_class_name('petrel-warn');
            this._rowParts[`lamp-${c.id}`].en.add_style_class_name('petrel-warn');
        }
    }

    // ------------------------------------------------------------ the clock (top bar, middle)
    _buildClock() {
        this._clock = new PanelMenu.Button(0.5, 'Petrel clock', false);
        this._clock.add_style_class_name('petrel-clock');
        const box = new St.BoxLayout({y_align: Clutter.ActorAlign.CENTER});
        const w = Math.ceil(segmentsWidth(CLOCK_H, '88:88:88')) + 6;
        this._digits = new St.DrawingArea({width: w, height: CLOCK_H + 4, y_align: Clutter.ActorAlign.CENTER});
        this._digits.connect('repaint', a => this._paintDigits(a));
        const date = new St.Label({text: '', y_align: Clutter.ActorAlign.CENTER, style_class: 'petrel-tag petrel-clock-date'});
        this._dateEn = date;
        box.add_child(this._digits);
        box.add_child(date);
        this._clock.add_child(box);

        const m = this._clock.menu;
        const dialItem = new PopupMenu.PopupBaseMenuItem({reactive: false, can_focus: false, style_class: 'petrel-dial-item'});
        this._dial = new St.DrawingArea({width: 248, height: 248, x_expand: true, x_align: Clutter.ActorAlign.CENTER});
        this._dial.connect('repaint', a => this._paintDial(a));
        dialItem.add_child(this._dial);
        m.addMenuItem(dialItem);
        this._row(m, 'dateEn', 'DATE');
        this._row(m, 'rise', 'SUNRISE');
        this._row(m, 'set', 'SUNSET');
        this._row(m, 'daylight', 'DAYLIGHT');
        this._row(m, 'moon', 'MOON');
        this._row(m, 'moonFull', 'NEXT FULL MOON');
        this._row(m, 'uptime', 'RUNNING FOR');
        m.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());
        // stopwatch
        const sw = new PopupMenu.PopupBaseMenuItem({reactive: false, can_focus: false, style_class: 'petrel-row'});
        const swTag = new St.Label({text: 'STOPWATCH', style_class: 'petrel-row-key', y_align: Clutter.ActorAlign.CENTER});
        this._swLabel = new St.Label({text: '00:00.0', x_expand: true, style_class: 'petrel-row-value petrel-stopwatch', y_align: Clutter.ActorAlign.CENTER});
        this._swStart = new St.Button({label: '[START]', style_class: 'petrel-key', can_focus: true});
        this._swReset = new St.Button({label: '[RESET]', style_class: 'petrel-key', can_focus: true});
        this._swStart.connect('clicked', () => this._swToggle());
        this._swReset.connect('clicked', () => this._swClear());
        sw.add_child(swTag);
        sw.add_child(this._swLabel);
        sw.add_child(this._swStart);
        sw.add_child(this._swReset);
        m.addMenuItem(sw);
        this._clockMenuId = m.connect('open-state-changed', (menu, open) => {
            if (open) {
                this._updateClockMenu();
                this._dial.queue_repaint();
            }
        });
        Main.panel.addToStatusArea('petrel-clock', this._clock, 0, 'center');
    }

    _clockTick() {
        // repaint on each new second, re-aligning to the second boundary every time
        const now = new Date();
        this._digits?.queue_repaint();
        const t = this._data.now = now;
        this._dateEn.text = `${EN_WD[t.getDay()]} ${t.getDate()} ${EN_MO[t.getMonth()]}`;
        if (this._clock?.menu.isOpen) {
            this._updateClockMenu();
            if (now.getSeconds() % 10 === 0)
                this._dial.queue_repaint();
        }
        const ms = 1000 - now.getMilliseconds() + 5;
        this._tickId = GLib.timeout_add(GLib.PRIORITY_DEFAULT, ms, () => {
            this._tickId = 0;
            this._clockTick();
            return GLib.SOURCE_REMOVE;
        });
    }

    _paintDigits(area) {
        const cr = area.get_context();
        try {
            const now = new Date();
            drawSegments(cr, 2, 2, CLOCK_H, `${pad(now.getHours())}:${pad(now.getMinutes())}:${pad(now.getSeconds())}`);
        } catch (e) {
            console.warn(`Petrel clock: ${e}`);
        } finally {
            cr.$dispose();
        }
    }

    _paintDial(area) {
        const cr = area.get_context();
        try {
            const [w] = area.get_surface_size();
            const now = new Date();
            cr.translate((w - 248) / 2, 0);
            drawSunDial(cr, 248, {now, sun: this._sunToday(now), moon: moonInfo(now), font: this._cfg.font, mono: this._cfg.mono});
        } catch (e) {
            console.warn(`Petrel dial: ${e}`);
        } finally {
            cr.$dispose();
        }
    }

    _updateClockMenu() {
        const now = new Date(), sun = this._sunToday(now), moon = moonInfo(now);
        const hm = h => (Number.isFinite(h) ? `${pad(Math.floor(h))}:${pad(Math.floor((h % 1) * 60))}` : '--:--');
        this._set('dateEn', `${EN_DAY[now.getDay()]} ${now.getDate()} ${EN_MONTH[now.getMonth()]} ${now.getFullYear()}`);
        if (sun.rise === null || sun.rise === undefined) {
            this._set('rise', sun.polarDay ? 'POLAR DAY' : 'POLAR NIGHT');
            this._set('set', '--');
            this._set('daylight', sun.polarDay ? '24:00' : '00:00');
        } else {
            this._set('rise', hm(sun.rise));
            this._set('set', hm(sun.set));
            this._set('daylight', hm(sun.set - sun.rise));
        }
        this._set('moon', `${moon.nameEn} ${Math.round(moon.lit * 100)}%`);
        this._set('moonFull', `${moon.nextFull.getDate()} ${EN_MO[moon.nextFull.getMonth()]}`);
        this._set('uptime', fmtDuration(this._data.uptime / 3600));
    }

    _swToggle() {
        const s = this._stopwatch;
        if (s.running) {
            s.elapsed += Date.now() - s.start;
            s.running = false;
            this._swStart.label = '[START]';
            if (this._swId) {
                GLib.source_remove(this._swId);
                this._swId = 0;
            }
        } else {
            s.start = Date.now();
            s.running = true;
            this._swStart.label = '[STOP]';
            this._swId = GLib.timeout_add(GLib.PRIORITY_DEFAULT, 100, () => {
                this._swShow();
                return GLib.SOURCE_CONTINUE;
            });
        }
        this._swShow();
    }

    _swClear() {
        const s = this._stopwatch;
        s.elapsed = 0;
        s.start = Date.now();
        this._swShow();
    }

    _swShow() {
        const s = this._stopwatch;
        const ms = s.elapsed + (s.running ? Date.now() - s.start : 0);
        const t = ms / 1000;
        const h = Math.floor(t / 3600), m = Math.floor((t % 3600) / 60), sec = t % 60;
        const body = `${pad(m)}:${sec < 10 ? '0' : ''}${sec.toFixed(1)}`;
        this._swLabel.text = h ? `${h}:${body}` : body;
    }

    // ------------------------------------------------------------ notifications: GNOME's date menu becomes a small LOG cell
    _takeOverDateMenu() {
        const dm = Main.panel.statusArea?.dateMenu;
        if (!dm || !dm.container || !dm._clockDisplay)
            return;
        try {
            this._dm = dm;
            this._dmParent = dm.container.get_parent();
            this._dmIndex = this._dmParent.get_children().indexOf(dm.container);
            this._dmParent.remove_child(dm.container);
            // after our own cells on the right (now playing, weather), before the system menu
            const rb = Main.panel._rightBox;
            const ours = ['air', 'wx'].map(k => this._readouts?.[k]?.btn?.container).filter(c => c && c.get_parent() === rb);
            const at = ours.length ? Math.max(...ours.map(c => rb.get_children().indexOf(c))) + 1 : 0;
            rb.insert_child_at_index(dm.container, at);
            dm.add_style_class_name('petrel-log');
            dm._clockDisplay.hide();
            const parent = dm._clockDisplay.get_parent();
            this._logTag = new St.Label({text: 'LOG', y_align: Clutter.ActorAlign.CENTER, style_class: 'petrel-tag'});
            parent.insert_child_at_index(this._logTag, 0);
            // the calendar side of its menu isn't needed: notifications and media controls stay
            this._calCol = dm._calendar?.get_parent() ?? null;
            this._calCol?.hide();
            const ind = dm._indicator;
            if (ind) {
                this._indicator = ind;
                this._indId = ind.connect('notify::visible', () => this._logStyle());
                this._logStyle();
            }
        } catch (e) {
            console.warn(`Petrel: date menu: ${e}`);
        }
    }

    _logStyle() {
        if (!this._dm)
            return;
        if (this._indicator?.visible)
            this._dm.add_style_class_name('petrel-log-unread');
        else
            this._dm.remove_style_class_name('petrel-log-unread');
    }

    _restoreDateMenu() {
        const dm = this._dm;
        if (!dm)
            return;
        try {
            if (this._indId)
                this._indicator.disconnect(this._indId);
            this._logTag?.destroy();
            dm._clockDisplay.show();
            this._calCol?.show();
            dm.remove_style_class_name('petrel-log');
            dm.remove_style_class_name('petrel-log-unread');
            dm.container.get_parent()?.remove_child(dm.container);
            const parent = this._dmParent ?? Main.panel._centerBox;
            parent.insert_child_at_index(dm.container, Math.max(0, this._dmIndex));
        } catch (e) {
            console.warn(`Petrel: date menu restore: ${e}`);
        }
        this._dm = null;
        this._indicator = null;
        this._indId = 0;
        this._logTag = null;
        this._calCol = null;
    }

    // ------------------------------------------------------------ display emulation
    _setupCrt() {
        // GNOME 51 has no Shell.GLSLEffect; the newer shader path there starts switched off at every
        // login and is only remembered for the session, so if it ever misbehaves a log-out clears it
        this._crtSessionOnly = !Shell.GLSLEffect;
        this._crtOn = this._crtSessionOnly ? false : (this._settings ? this._settings.get_boolean('crt-enabled') : true);
        if (this._settings) {
            this._crtId = this._settings.connect('changed::crt-enabled', () => {
                if (this._crtSessionOnly)
                    return;
                this._crtOn = this._settings.get_boolean('crt-enabled');
                this._applyCrt();
            });
            try {
                Main.wm.addKeybinding('toggle-crt', this._settings, Meta.KeyBindingFlags.NONE,
                    Shell.ActionMode.ALL, () => this._setCrt(!this._crtOn));
                this._crtKey = true;
            } catch (e) {
                console.warn(`Petrel: shortcut: ${e}`);
            }
        }
        this._focusId = global.display.connect('notify::focus-window', () => this._applyCrt());
        this._fullId = global.display.connect('in-fullscreen-changed', () => this._applyCrt());
        this._applyCrt();
    }

    _setCrt(on) {
        if (this._settings && !this._crtSessionOnly)
            this._settings.set_boolean('crt-enabled', on);   // the changed signal does the rest
        else {
            this._crtOn = on;
            this._applyCrt();
        }
    }

    _crtHeldOff() {
        const w = global.display.focus_window;
        if (!w)
            return false;
        if (this._cfg.crtFullscreenOff && w.is_fullscreen())
            return true;
        const names = [w.get_wm_class(), w.get_wm_class_instance(), w.get_gtk_application_id?.(), w.get_sandboxed_app_id?.()]
            .filter(Boolean).map(s => s.toLowerCase());
        return this._cfg.crtOffFor.some(n => names.some(s => s.includes(String(n).toLowerCase())));
    }

    _applyCrt() {
        const held = this._crtHeldOff();
        const want = this._crtOn && !held;
        this._crtSwitch?.setToggleState(this._crtOn);
        if (this._crtHint)
            this._crtHint.label.text = held && this._crtOn ? 'Super + Shift + D · paused for this window' : 'Super + Shift + D';
        // the effect is made once, the first time it's wanted, and then only switched on and off:
        // making and dropping shader effects as focus moves between windows is what to avoid
        if (want && !this._crt && !this._crtFailed) {
            try {
                this._crt = createCrtEffect();
                if (this._crt)
                    Main.uiGroup.add_effect_with_name('petrel-crt', this._crt);
                else
                    this._crtFailed = true;
            } catch (e) {
                console.warn(`Petrel: display emulation unavailable: ${e}`);
                this._crt = null;
                this._crtFailed = true;
            }
        }
        if (this._crt && this._crt.enabled !== want)
            this._crt.enabled = want;
    }

    _teardownCrt() {
        for (const id of [this._focusId, this._fullId])
            if (id)
                global.display.disconnect(id);
        this._focusId = this._fullId = 0;
        if (this._crtKey) {
            Main.wm.removeKeybinding('toggle-crt');
            this._crtKey = false;
        }
        if (this._crtId) {
            this._settings.disconnect(this._crtId);
            this._crtId = 0;
        }
        if (this._crt) {
            Main.uiGroup.remove_effect(this._crt);
            this._crt = null;
        }
    }

    // ------------------------------------------------------------ actions
    _setProfile(id) {
        const call = (bus, path, iface) => new Promise((resolve, reject) => {
            Gio.DBus.system.call(bus, path, 'org.freedesktop.DBus.Properties', 'Set',
                new GLib.Variant('(ssv)', [iface, 'ActiveProfile', new GLib.Variant('s', id)]),
                null, Gio.DBusCallFlags.NONE, 2000, null, (c, r) => {
                    try {
                        c.call_finish(r);
                        resolve();
                    } catch (e) {
                        reject(e);
                    }
                });
        });
        call('org.freedesktop.UPower.PowerProfiles', '/org/freedesktop/UPower/PowerProfiles', 'org.freedesktop.UPower.PowerProfiles')
            .catch(() => call('net.hadess.PowerProfiles', '/net/hadess/PowerProfiles', 'net.hadess.PowerProfiles'))
            .catch(e => console.warn(`Petrel: power mode: ${e}`))
            .finally(() => this._once(800, () => this._pollFast()));
    }

    _mpris(method) {
        const a = this._data.media?.active;
        if (!a)
            return;
        Gio.DBus.session.call(a.bus, '/org/mpris/MediaPlayer2', 'org.mpris.MediaPlayer2.Player', method,
            null, null, Gio.DBusCallFlags.NONE, 1000, null, (c, r) => {
                try {
                    c.call_finish(r);
                } catch (e) { /* player went away */ }
                this._once(400, () => this._pollMedia());
            });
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
                ? `Battery ${Math.round(b.percent)}%, ${fmtDuration(b.hoursLeft)} left`
                : `Battery ${Math.round(b.percent)}%, on mains`);
        }
        if (d.disk?.size)
            lines.push(`Disk: ${Math.round(d.disk.free / 1e9)} GB free`);
        if (Number.isFinite(d.cpu?.temp))
            lines.push(`CPU ${Math.round(d.cpu.temp)} °C`);
        lines.push(d.link === false ? 'No network' : 'Network up');
        for (const c of issues)
            lines.push(c.en);
        const verdict = issues.length ? `${issues.length} to check` : 'ready';
        try {
            Main.notify(`PRE-FLIGHT CHECK: ${verdict.toUpperCase()}`, lines.join('\n'));
        } catch (e) {
            console.warn(`Petrel: pre-flight notice: ${e}`);
        }
    }

    // ------------------------------------------------------------ showing the readings
    _updateReadouts() {
        const d = this._data, R = this._readouts;
        if (!d || !R)
            return;
        const lit = this._lit ?? new Set();
        const warnIf = (r, on) => {
            if (on)
                r.btn.add_style_class_name('petrel-warn');
            else
                r.btn.remove_style_class_name('petrel-warn');
        };
        // CPU
        const c = d.cpu || {};
        R.cpu.value.text = `${n0(c.load)}% ${n0(c.temp)}°`;
        warnIf(R.cpu, lit.has('heat'));
        this._set('cpuLoad', `${n0(c.load)} %`);
        this._set('cpuTemp', `${n0(c.temp)} °C`, lit.has('heat') ? 'petrel-warn' : null);
        this._set('cpuFan', Number.isFinite(c.fan) ? `${Math.round(c.fan)} RPM` : '--');
        this._set('gpu', d.dgpu === 'active' ? 'ACTIVE' : d.dgpu ? 'ASLEEP' : 'OFF', d.dgpu === 'active' ? 'petrel-hi' : null);
        const ops = detectOperations(d.procs || []);
        this._set('busy', ops.length ? ops.map(o => o.split(' · ').pop()).join(', ') : 'IDLE');
        const byCpu = [...(d.procs || [])].sort((a, b) => b.cpu - a.cpu);
        const byMem = [...(d.procsAll || d.procs || [])].sort((a, b) => b.mem - a.mem);
        for (let i = 0; i < 5; i++) {
            this._setProc(`cpuTop${i}`, byCpu[i], p => `${p.cpu.toFixed(0)} %`);
            this._setProc(`memTop${i}`, byMem[i], p => `${p.mem.toFixed(1)} %`);
        }
        const prof = d.profile === 'performance' ? 'performance' : d.profile === 'balanced' ? 'balanced' : d.profile ? 'power-saver' : null;
        for (const [id, item] of Object.entries(this._profileItems || {}))
            item.setOrnament(id === prof ? PopupMenu.Ornament.CHECK ?? PopupMenu.Ornament.DOT : PopupMenu.Ornament.NONE);

        // memory and disk
        const m = d.memory;
        if (m && m.total) {
            const used = m.total - m.available;
            R.mem.value.text = `${n0(used / m.total * 100)}%`;
            this._set('memUsed', `${gb(used)} / ${gb(m.total)}`, lit.has('mem') ? 'petrel-warn' : null);
            this._set('memFree', gb(m.available));
            this._set('swap', m.swapTotal ? `${gb(m.swapTotal - m.swapFree)} / ${gb(m.swapTotal)}` : 'NONE');
        }
        warnIf(R.mem, lit.has('mem') || lit.has('disk'));
        if (d.disk?.size) {
            this._set('diskFree', gb(d.disk.free), lit.has('disk') ? 'petrel-warn' : null);
            this._set('diskUsed', `${n0((d.disk.size - d.disk.free) / d.disk.size * 100)} % of ${gb(d.disk.size)}`);
        }

        // battery
        const b = d.battery;
        if (b) {
            const mark = b.state === 'charging' ? '+' : b.ac ? '=' : '';
            R.bat.value.text = `${n0(b.percent)}%${mark}`;
            this._set('batPct', `${n0(b.percent)} %`, lit.has('fuel') ? 'petrel-warn' : null);
            this._set('batState', b.state === 'charging' ? 'CHARGING' : b.state === 'discharging' ? 'ON BATTERY' : 'FULL, ON MAINS',
                b.ac ? 'petrel-go' : null);
            this._set('batLeft', Number.isFinite(b.hoursLeft) && b.hoursLeft > 0 ? `${fmtDuration(b.hoursLeft)}${b.state === 'charging' ? ' TO FULL' : ''}` : '--');
            this._set('batWatts', Number.isFinite(b.watts) && b.watts > 0 ? `${b.watts.toFixed(1)} W` : '--');
            this._set('batHealth', Number.isFinite(b.health) ? `${Math.round(b.health)} % OF NEW` : '--');
        } else {
            R.bat.value.text = 'AC';
        }
        R.bat.btn.visible = Boolean(b);
        warnIf(R.bat, lit.has('fuel'));

        // network
        const net = d.net;
        R.net.value.text = d.link === false ? 'OFF' : `↓${rate(net?.rx)} ↑${rate(net?.tx)}`;
        warnIf(R.net, lit.has('link'));
        this._set('netLink', d.link === false ? 'NONE' : 'UP', d.link === false ? 'petrel-warn' : 'petrel-go');
        this._set('netDown', `${rate(net?.rx)}/S`);
        this._set('netUp', `${rate(net?.tx)}/S`);
        this._set('netRx', gb(d.netTotal?.rx));
        this._set('netTx', gb(d.netTotal?.tx));

        // silver
        if (R.ag) {
            const g = d.silver;
            if (g && Number.isFinite(g.usd)) {
                const fx = g.fx ?? 1, cur = g.fx ? String(this._cfg.currency).toUpperCase() : 'USD';
                const oz = g.usd * fx;
                const now = Date.now();
                const day = (g.history || []).filter(h => h.t >= now - 24 * 3600e3);
                const ch = day.length > 1 ? (g.usd - day[0].usd) / day[0].usd * 100 : NaN;
                const arrow = Number.isFinite(ch) ? (ch >= 0 ? '▲' : '▼') : '';
                R.ag.value.text = `${cur === 'CAD' ? 'C$' : '$'}${oz.toFixed(2)}${arrow}`;
                this._set('agOz', `${oz.toFixed(2)} ${cur}`);
                this._set('agG', `${(oz / OZT).toFixed(3)} ${cur}`);
                this._set('agUsd', `${g.usd.toFixed(2)} USD/OZ`);
                this._set('agDay', Number.isFinite(ch) ? `${ch >= 0 ? '+' : ''}${ch.toFixed(2)} %` : '--', Number.isFinite(ch) && ch >= 0 ? 'petrel-go' : null);
                if (day.length > 1) {
                    const vs = day.map(h => h.usd * fx);
                    this._set('agRange', `${Math.min(...vs).toFixed(2)} – ${Math.max(...vs).toFixed(2)}`);
                }
                const t = g.time instanceof Date ? g.time : new Date(g.time);
                this._set('agTime', `${pad(t.getHours())}:${pad(t.getMinutes())}${g.stale ? ' · OLD' : ''}`, g.stale ? 'petrel-warn' : null);
                this._spark?.queue_repaint();
            } else {
                R.ag.value.text = '--';
            }
        }

        // weather
        if (R.wx) {
            const w = d.weather;
            R.wx.btn.visible = Boolean(w);
            if (w) {
                const imp = this._cfg.units === 'imperial';
                const deg = v => Number.isFinite(v) ? `${Math.round(v)}°` : '--';
                const word = WX_WORD[w.code] ?? '--';
                R.wx.value.text = `${deg(w.temp)} ${word}`;
                this._set('wxNow', `${deg(w.temp)}${imp ? 'F' : 'C'} · ${word}`);
                this._set('wxFeels', `${deg(w.feels)}${imp ? 'F' : 'C'}`);
                this._set('wxWind', Number.isFinite(w.wind)
                    ? `${Math.round(w.wind)} ${imp ? 'MPH' : 'KM/H'} ${COMPASS[Math.round(((w.windDir ?? 0) % 360) / 45) % 8]}` : '--',
                w.wind >= (imp ? 30 : 50) ? 'petrel-warn' : null);
                this._set('wxHum', Number.isFinite(w.hum) ? `${Math.round(w.hum)} %` : '--');
                this._set('wxPres', Number.isFinite(w.pres) ? (imp ? `${(w.pres * 0.02953).toFixed(2)} INHG` : `${Math.round(w.pres)} HPA`) : '--');
                this._set('wxRain', Number.isFinite(w.rainChance) ? `${Math.round(w.rainChance)} % CHANCE` : '--', w.rainChance >= 60 ? 'petrel-hi' : null);
                const day = x => x ? `${deg(x.lo)} – ${deg(x.hi)} · ${WX_WORD[x.code] ?? '--'}${x.rain > 0 ? ` · ${x.rain.toFixed(imp ? 2 : 1)} ${imp ? 'IN' : 'MM'}` : ''}` : '--';
                this._set('wxToday', day(w.today));
                this._set('wxTomorrow', day(w.tomorrow));
                const t = w.time;
                this._set('wxTime', `${pad(t.getHours())}:${pad(t.getMinutes())}${w.stale ? ' · OLD' : ''}`, w.stale ? 'petrel-warn' : null);
            }
        }

        // on air
        const a = d.media?.active;
        R.air.btn.visible = Boolean(a && a.status === 'Playing' && (a.title || a.artist));
        if (a) {
            const t = a.title || a.artist;
            R.air.value.text = t.length > 22 ? `${t.slice(0, 21)}…` : t;
            this._set('airTitle', a.title || '--');
            this._set('airArtist', a.artist || '--');
            this._set('airPlayer', a.name || '--');
        }
    }

    _setProc(key, p, fmt) {
        const l = this._rows[key], parts = this._rowParts[key];
        if (!l || !parts)
            return;
        parts.item.visible = Boolean(p);
        if (!p)
            return;
        parts.en.text = p.name.length > 28 ? `${p.name.slice(0, 27)}…` : p.name;
        l.text = fmt(p);
    }

    _paintSpark(area) {
        const cr = area.get_context();
        try {
            const [w, h] = area.get_surface_size();
            const g = this._data?.silver;
            const fx = g?.fx ?? 1;
            const now = Date.now();
            const pts = (g?.history || []).filter(x => x.t >= now - 24 * 3600e3).map(x => ({t: x.t, v: x.usd * fx}));
            const up = pts.length > 1 ? pts[pts.length - 1].v >= pts[0].v : true;
            drawSpark(cr, w, h, pts, {up});
        } catch (e) {
            console.warn(`Petrel spark: ${e}`);
        } finally {
            cr.$dispose();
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
        }
    }

    _readSystem() {
        const model = (readText('/sys/class/dmi/id/product_name') || '').split('_')[0].trim();
        const kernel = readText('/proc/sys/kernel/osrelease');
        this._data.sys = {model: model || null, kernel, host: GLib.get_host_name()};
    }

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

    _pollKernel() {
        const running = readText('/proc/sys/kernel/osrelease');
        const installed = listDir('/lib/modules').filter(v => exists(`/lib/modules/${v}/vmlinuz`));
        installed.sort(cmpVersion);
        const newest = installed[installed.length - 1];
        this._data.rebootDue = running && newest && cmpVersion(newest, running) > 0 ? newest : null;
    }

    _pollFast() {
        const d = this._data;
        if (!d)
            return;
        // battery and mains
        let bat = null, acOnline = null;
        for (const name of listDir('/sys/class/power_supply')) {
            const p = `/sys/class/power_supply/${name}`;
            const type = readText(`${p}/type`);
            if (type === 'Battery' && !bat) {
                const pct = readNum(`${p}/capacity`);
                const status = (readText(`${p}/status`) || '').toLowerCase();
                let now = readNum(`${p}/energy_now`), full = readNum(`${p}/energy_full`), rate_ = readNum(`${p}/power_now`);
                let design = readNum(`${p}/energy_full_design`);
                let watts = rate_ / 1e6;
                if (!Number.isFinite(now)) {
                    now = readNum(`${p}/charge_now`);
                    full = readNum(`${p}/charge_full`);
                    design = readNum(`${p}/charge_full_design`);
                    rate_ = readNum(`${p}/current_now`);
                    watts = rate_ * readNum(`${p}/voltage_now`) / 1e12;
                }
                let hoursLeft = NaN;
                if (rate_ > 0)
                    hoursLeft = status === 'charging' ? (full - now) / rate_ : now / rate_;
                bat = {percent: pct, state: status === 'charging' ? 'charging' : status === 'discharging' ? 'discharging' : 'full',
                    hoursLeft, watts, health: design > 0 ? full / design * 100 : NaN};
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

        // CPU temperature: Intel "coretemp" package sensor, else the x86 package zone, else the hottest zone
        let temp = NaN, fan = NaN;
        for (const h of listDir('/sys/class/hwmon')) {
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

        const dev = readText('/proc/net/dev');
        if (dev) {
            const n = parseNetDev(dev), t = GLib.get_monotonic_time() / 1e6;
            if (this._prevNet && t > this._prevNet.t) {
                const dt = t - this._prevNet.t;
                d.net = {rx: Math.max(0, (n.rx - this._prevNet.rx) / dt), tx: Math.max(0, (n.tx - this._prevNet.tx) / dt)};
            }
            d.netTotal = {rx: n.rx, tx: n.tx};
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
        this._updateReadouts();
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
                        const all = parseTop(out || '');
                        this._data.procsAll = all;
                        this._data.procs = all.filter(x => x.cpu > 0);
                        this._updateCaution();
                        this._updateReadouts();
                    }
                } catch (e) {
                    console.warn(`Petrel: top: ${e}`);
                }
            });
        } catch (e) {
            this._topRunning = false;
        }
    }

    // Now playing: any media player on the session bus (MPRIS)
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
            this._data.media = {players, active};
            this._updateReadouts();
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

    _pollWeather() {
        if (!this._session)
            return;
        const imp = this._cfg.units === 'imperial';
        const q = [`latitude=${this._cfg.latitude}`, `longitude=${this._cfg.longitude}`,
            'current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,wind_speed_10m,wind_direction_10m,surface_pressure',
            'hourly=precipitation_probability', 'daily=temperature_2m_max,temperature_2m_min,weather_code,precipitation_sum',
            'forecast_days=2', 'timezone=auto',
            imp ? 'temperature_unit=fahrenheit&wind_speed_unit=mph&precipitation_unit=inch' : 'wind_speed_unit=kmh'].join('&');
        const msg = Soup.Message.new('GET', `${WEATHER_URL}?${q}`);
        if (!msg)
            return;
        this._session.send_and_read_async(msg, GLib.PRIORITY_DEFAULT, null, (session, res) => {
            try {
                const bytes = session.send_and_read_finish(res);
                if (msg.get_status() !== 200)
                    throw new Error(`HTTP ${msg.get_status()}`);
                const j = JSON.parse(decoder.decode(bytes.get_data()));
                const c = j.current || {}, dly = j.daily || {}, hr = j.hourly || {};
                // the highest rain chance over the next six hours
                const now = Date.now();
                let rainChance = NaN;
                (hr.time || []).forEach((t, i) => {
                    const ms = Date.parse(t);
                    if (ms >= now - 3600e3 && ms <= now + 6 * 3600e3)
                        rainChance = Math.max(Number.isFinite(rainChance) ? rainChance : 0, hr.precipitation_probability?.[i] ?? 0);
                });
                const day = i => dly.time?.[i] ? {lo: dly.temperature_2m_min?.[i], hi: dly.temperature_2m_max?.[i],
                    code: dly.weather_code?.[i], rain: dly.precipitation_sum?.[i] ?? 0} : null;
                this._data.weather = {temp: c.temperature_2m, feels: c.apparent_temperature, hum: c.relative_humidity_2m,
                    code: c.weather_code, wind: c.wind_speed_10m, windDir: c.wind_direction_10m, pres: c.surface_pressure,
                    rainChance, today: day(0), tomorrow: day(1), time: new Date(), stale: false};
            } catch (e) {
                if (this._data?.weather)
                    this._data.weather.stale = true;
                console.warn(`Petrel: weather: ${e}`);
            }
            this._updateReadouts();
        });
    }

    _pollSilver() {
        if (!this._session)
            return;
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
            this._updateReadouts();
        });
    }

    disable() {
        for (const id of this._sources || [])
            GLib.source_remove(id);
        this._sources = [];
        for (const id of [this._tickId, this._swId])
            if (id)
                GLib.source_remove(id);
        this._tickId = this._swId = 0;
        this._teardownCrt();
        this._restoreDateMenu();
        if (this._capsId) {
            this._keymap.disconnect(this._capsId);
            this._capsId = 0;
        }
        this._keymap = null;
        if (this._clockMenuId && this._clock)
            this._clock.menu.disconnect(this._clockMenuId);
        this._clockMenuId = 0;
        for (const r of Object.values(this._readouts || {}))
            r.btn.destroy();
        this._readouts = null;
        for (const a of [this._lamp, this._mark, this._clock])
            a?.destroy();
        this._lamp = this._mark = this._clock = null;
        this._rows = {};
        this._rowParts = {};
        this._activities?.show();
        this._activities = null;
        this._crtSwitch = this._crtHint = null;
        this._digits = this._dial = this._spark = null;
        this._profileItems = null;
        this._settings = null;
        this._session?.abort();
        this._session = null;
        this._data = null;
        this._mediaBusy = false;
    }
}
JS
  cat > "$D/mark.svg" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" width="64" height="71" viewBox="144.0 113.5 711.8 791.0"><path fill="#C98A45" fill-rule="evenodd" d="M320.50 852.00 L319.75 852.75 L320.50 853.75Z M654.00 786.50 L655.00 787.75 L655.00 786.50Z M346.00 786.50 L344.75 786.50 L344.75 788.25Z M660.75 861.00 L645.00 861.50 L632.50 860.50 L614.75 857.50 L602.75 854.25 L590.50 849.75 L576.00 842.50 L565.25 835.50 L554.25 826.50 L545.75 818.00 L536.25 806.50 L527.50 793.25 L519.50 778.00 L513.75 764.50 L508.00 747.50 L504.00 732.50 L500.00 711.50 L496.25 731.00 L492.00 747.00 L487.75 760.00 L480.75 777.00 L473.00 792.00 L465.50 803.75 L456.25 815.50 L445.50 826.50 L434.50 835.50 L422.00 843.50 L409.25 849.75 L396.25 854.50 L385.00 857.50 L367.25 860.50 L354.75 861.50 L339.25 861.00 L345.50 866.25 L352.75 871.25 L360.00 875.50 L369.00 879.75 L379.25 883.50 L386.50 885.50 L397.00 887.50 L407.50 888.50 L416.25 888.50 L430.00 887.00 L443.75 883.75 L457.75 878.50 L468.25 873.00 L479.00 865.75 L486.25 859.75 L496.00 849.50 L498.25 847.75 L501.50 847.75 L502.50 848.25 L513.50 859.75 L520.75 865.75 L530.25 872.25 L542.00 878.50 L549.25 881.50 L559.50 884.75 L569.75 887.00 L579.75 888.25 L592.25 888.50 L602.75 887.50 L613.25 885.50 L624.25 882.25 L634.75 878.00 L642.00 874.25 L650.75 868.75Z M803.00 648.50 L803.75 649.25 L805.00 648.50Z M194.75 648.50 L195.50 649.25 L196.75 648.50Z M737.50 623.00 L737.50 624.25 L738.50 624.25Z M655.50 475.50 L644.00 475.75 L629.75 477.25 L614.75 480.50 L600.25 485.25 L589.75 489.75 L575.25 497.75 L563.75 505.75 L552.50 515.25 L541.75 526.50 L531.75 539.50 L525.75 549.00 L519.00 562.25 L512.75 579.00 L509.50 591.50 L507.25 605.00 L506.25 618.00 L506.50 645.50 L508.00 672.75 L510.50 696.50 L514.50 720.25 L518.50 737.25 L525.25 758.50 L532.00 774.50 L540.25 789.50 L550.75 804.25 L555.50 809.75 L562.25 816.50 L573.00 825.25 L585.75 833.25 L600.00 839.75 L611.50 843.50 L630.75 847.50 L647.75 849.00 L665.00 848.00 L658.75 838.50 L654.50 830.00 L652.00 823.75 L648.25 810.00 L647.00 800.50 L646.75 794.00 L637.75 792.25 L629.75 790.00 L622.50 787.25 L614.25 783.25 L602.75 775.75 L592.75 766.75 L584.25 756.75 L576.75 745.00 L572.00 735.50 L569.00 728.25 L565.75 718.75 L563.00 708.50 L559.75 691.00 L557.75 667.75 L557.75 647.25 L559.50 625.50 L562.00 611.00 L566.75 594.75 L570.75 585.00 L574.25 578.00 L580.75 567.50 L589.75 556.50 L600.75 546.50 L607.25 542.00 L613.00 538.75 L623.25 534.25 L631.75 531.75 L644.75 529.75 L661.00 529.75 L669.25 530.75 L677.25 532.50 L689.50 536.75 L702.00 543.25 L713.50 551.75 L725.00 563.50 L732.75 574.50 L737.25 583.00 L740.25 590.00 L744.00 602.75 L745.75 616.00 L760.50 617.50 L768.25 619.25 L776.00 621.75 L789.00 627.75 L799.25 634.50 L799.75 628.75 L799.75 615.75 L798.25 601.00 L795.00 585.25 L790.00 569.75 L782.50 553.25 L776.75 543.50 L767.25 530.25 L757.50 519.25 L749.50 511.75 L737.00 502.00 L724.75 494.25 L710.00 487.00 L696.25 482.00 L684.00 478.75 L672.75 476.75Z M590.75 475.50 L559.50 475.50 L549.25 476.75 L540.50 479.50 L534.75 482.25 L529.25 485.75 L524.50 489.50 L518.75 495.50 L514.75 501.00 L510.75 508.50 L508.25 515.75 L506.75 523.00 L506.25 528.25 L506.25 559.75 L512.75 546.00 L522.00 531.00 L531.75 518.50 L544.50 505.25 L556.00 495.50 L566.25 488.25 L577.75 481.50Z M409.00 475.50 L422.00 481.50 L433.50 488.25 L446.00 497.25 L455.25 505.25 L468.00 518.50 L477.75 531.00 L486.75 545.50 L493.75 560.25 L493.75 528.50 L492.75 520.50 L491.25 514.50 L488.00 506.25 L484.00 499.50 L479.75 494.00 L473.50 488.00 L466.75 483.25 L459.25 479.50 L452.50 477.25 L448.00 476.25 L440.25 475.50Z M344.25 475.50 L329.25 476.50 L315.75 478.75 L297.50 484.00 L285.25 489.00 L272.00 496.00 L261.00 503.25 L250.00 512.00 L238.50 523.25 L230.75 532.50 L221.75 545.50 L214.25 559.25 L209.25 571.25 L205.00 584.75 L202.00 599.00 L200.25 615.50 L200.25 629.25 L200.75 634.25 L211.25 627.50 L223.75 621.75 L229.75 619.75 L239.25 617.50 L254.25 616.00 L256.00 602.25 L259.75 589.50 L262.75 582.50 L267.00 574.50 L274.75 563.50 L286.25 551.75 L297.75 543.25 L310.25 536.75 L322.50 532.50 L330.50 530.75 L338.75 529.75 L355.00 529.75 L368.00 531.75 L376.50 534.25 L390.00 540.50 L399.00 546.50 L410.00 556.50 L419.00 567.50 L425.50 578.00 L432.25 592.50 L436.25 604.50 L438.00 611.50 L440.25 624.00 L442.00 642.25 L442.25 667.25 L440.50 688.75 L437.00 708.00 L431.75 725.75 L425.25 740.75 L421.00 748.50 L416.75 755.00 L407.25 766.50 L397.00 775.75 L385.50 783.25 L377.25 787.25 L370.00 790.00 L362.00 792.25 L353.25 793.75 L352.75 802.75 L351.75 809.50 L348.00 823.25 L345.50 829.50 L341.00 838.50 L334.75 848.00 L352.00 849.00 L369.00 847.50 L379.00 845.75 L388.25 843.50 L403.50 838.25 L416.25 832.00 L426.75 825.25 L437.50 816.50 L444.25 809.75 L449.00 804.25 L455.75 795.25 L460.75 787.50 L469.75 770.25 L475.75 755.25 L481.50 736.75 L486.00 717.25 L489.50 696.00 L492.00 672.25 L493.50 645.50 L493.75 618.25 L492.75 605.50 L490.00 589.75 L485.00 572.75 L480.00 560.50 L474.00 549.00 L466.25 537.00 L458.00 526.50 L447.25 515.25 L437.00 506.50 L424.50 497.75 L414.50 492.00 L399.50 485.25 L386.75 481.00 L374.25 478.00 L359.25 476.00Z M500.00 436.75 L497.25 442.00 L493.50 447.75 L488.75 453.50 L484.00 458.25 L475.25 465.00 L467.25 469.25 L475.00 473.25 L483.00 479.25 L492.25 489.00 L496.25 494.75 L499.75 501.50 L503.50 494.75 L506.75 490.00 L510.00 486.00 L516.50 479.50 L524.75 473.25 L532.50 469.25 L524.50 465.00 L515.50 458.00 L511.00 453.50 L506.25 447.75 L502.25 441.50Z M510.75 389.50 L506.25 397.00 L506.25 410.25 L507.50 419.50 L510.00 428.00 L512.75 434.00 L517.25 441.00 L523.75 448.25 L529.00 452.50 L534.00 455.75 L542.00 459.50 L548.50 461.50 L558.00 463.00 L590.75 463.00 L577.00 456.50 L568.00 451.25 L555.50 442.50 L546.25 434.75 L534.25 422.75 L526.50 413.50 L518.25 401.75 L511.25 389.25Z M489.00 389.50 L488.50 389.25 L481.50 401.75 L473.25 413.50 L465.50 422.75 L453.50 434.75 L445.25 441.75 L431.75 451.25 L422.75 456.50 L409.00 463.00 L441.75 463.00 L451.25 461.50 L457.75 459.50 L463.00 457.25 L470.75 452.50 L476.00 448.25 L482.50 441.00 L486.75 434.50 L490.00 427.50 L492.50 419.00 L493.75 409.75 L493.75 397.50Z M739.00 314.25 L737.50 314.25 L737.50 315.75Z M262.25 315.25 L262.25 314.00 L261.00 314.25Z M812.25 308.75 L812.50 320.00 L811.50 334.75 L809.00 350.00 L806.00 361.75 L802.25 372.75 L798.00 382.75 L791.25 395.75 L783.25 408.25 L777.00 416.50 L770.25 424.25 L758.50 435.75 L745.00 446.50 L732.50 454.50 L721.50 460.25 L709.25 465.50 L697.75 469.25 L709.50 473.00 L722.25 478.50 L733.50 484.50 L745.50 492.25 L757.50 501.75 L766.75 510.50 L776.25 521.00 L783.50 530.50 L791.75 543.50 L798.50 556.75 L802.75 567.00 L806.25 577.50 L809.25 589.50 L811.50 603.50 L812.50 618.50 L812.25 629.75 L816.25 625.00 L821.75 617.25 L826.50 609.25 L831.00 599.75 L835.00 588.50 L837.00 580.75 L838.25 574.25 L839.50 563.50 L839.50 550.75 L837.75 537.25 L834.75 525.00 L830.00 512.25 L823.75 500.25 L816.00 489.00 L807.25 479.00 L800.50 473.00 L798.75 470.75 L798.75 467.75 L799.25 466.75 L804.00 462.50 L813.50 452.50 L819.25 445.00 L826.00 434.25 L831.25 423.25 L835.25 411.75 L837.75 401.25 L839.25 390.75 L839.50 374.75 L839.00 369.50 L837.25 358.75 L834.00 346.75 L829.75 335.75 L824.00 324.75 L818.75 316.75Z M187.75 308.25 L181.75 315.75 L175.75 324.75 L168.75 338.75 L166.00 346.25 L163.50 355.00 L161.75 363.75 L160.50 374.50 L160.50 388.00 L162.50 403.00 L166.00 416.25 L170.25 427.25 L175.75 437.75 L183.25 448.75 L189.75 456.50 L200.50 466.75 L201.25 468.25 L201.25 470.25 L200.50 471.75 L192.75 478.75 L183.75 489.00 L177.25 498.25 L172.50 506.50 L169.25 513.50 L165.25 524.50 L162.25 536.75 L160.75 547.25 L160.75 567.00 L162.25 577.50 L165.00 589.00 L169.00 600.25 L174.50 611.50 L182.00 623.00 L187.75 630.00 L187.50 619.50 L188.50 603.00 L190.75 589.00 L193.75 577.00 L198.00 564.50 L201.75 555.75 L208.75 542.25 L216.25 530.50 L228.50 515.25 L239.75 504.00 L254.25 492.25 L266.25 484.50 L276.50 479.00 L290.25 473.00 L302.00 469.25 L290.50 465.50 L278.25 460.25 L266.00 453.75 L254.75 446.50 L245.00 439.00 L238.50 433.25 L227.00 421.50 L216.50 408.25 L208.50 395.75 L202.00 383.25 L198.25 374.50 L194.00 362.25 L191.00 350.50 L188.50 335.25 L187.50 319.00Z M804.75 289.75 L804.00 289.00 L803.25 289.75Z M196.50 289.75 L195.75 289.00 L195.00 289.75Z M655.00 230.25 L654.00 231.50 L655.00 231.50Z M344.75 229.75 L344.75 231.50 L346.00 231.50Z M617.75 174.00 L617.25 173.75 L610.75 175.75 L611.00 182.50 L610.25 185.00 L608.00 189.00 L604.50 192.50 L601.50 194.25 L596.75 195.50 L590.25 195.00 L585.25 192.50 L581.25 188.25 L575.50 191.50 L577.75 195.75 L581.00 199.50 L584.25 202.00 L587.50 203.75 L591.25 205.00 L595.50 205.75 L599.50 205.50 L605.50 203.75 L611.50 200.00 L614.00 197.50 L617.50 192.00 L619.50 184.75 L619.50 180.50Z M382.00 174.25 L380.50 180.25 L380.50 185.00 L381.50 189.75 L382.75 193.00 L385.75 197.50 L388.25 200.00 L394.25 203.75 L397.00 204.75 L402.25 205.75 L406.25 205.50 L412.25 203.75 L415.50 202.00 L418.75 199.50 L422.00 195.75 L424.25 191.75 L418.50 188.25 L414.50 192.50 L409.50 195.00 L403.00 195.50 L398.25 194.25 L395.25 192.50 L390.75 187.50 L389.00 182.75 L389.00 175.75 L382.50 173.75Z M646.50 169.50 L634.25 170.50 L630.25 171.25 L631.50 174.75 L632.25 180.25 L632.00 187.75 L630.25 194.75 L627.50 200.50 L624.00 205.50 L619.25 210.25 L613.25 214.25 L606.50 217.00 L599.75 218.25 L593.25 218.25 L585.75 216.75 L578.50 213.50 L574.75 211.00 L568.25 204.50 L565.00 199.00 L560.25 203.00 L553.75 209.75 L544.75 222.00 L539.25 232.25 L536.75 238.25 L534.25 245.75 L531.50 257.50 L530.00 270.25 L530.00 328.25 L529.50 335.75 L528.25 344.25 L526.25 353.00 L524.00 360.50 L518.50 375.00 L522.50 383.50 L529.50 395.50 L533.75 401.75 L542.25 412.50 L547.50 418.25 L556.50 426.75 L567.25 435.25 L574.25 440.00 L584.00 445.75 L591.00 449.25 L602.50 454.00 L613.25 457.50 L628.75 461.00 L637.75 462.25 L647.00 463.00 L658.75 463.00 L672.25 461.75 L684.75 459.50 L701.25 454.75 L713.75 449.75 L726.75 443.00 L740.00 434.25 L750.25 426.00 L760.25 416.25 L768.75 406.25 L777.50 393.75 L785.50 379.25 L791.00 366.00 L795.25 352.25 L798.00 339.00 L799.75 322.75 L799.75 309.50 L799.25 304.00 L789.25 310.50 L781.25 314.50 L775.00 317.00 L767.00 319.50 L760.00 321.00 L751.25 322.25 L745.75 322.50 L743.75 336.75 L740.50 347.75 L734.25 361.25 L726.50 373.00 L723.00 377.25 L714.00 386.25 L706.75 392.00 L698.00 397.50 L684.25 403.75 L671.50 407.25 L661.25 408.75 L648.25 409.00 L635.75 407.50 L626.25 405.25 L613.25 400.25 L605.25 396.00 L599.50 392.25 L590.50 385.00 L582.00 376.25 L574.25 365.75 L567.75 353.50 L564.25 344.25 L561.75 334.25 L560.25 321.25 L560.50 307.25 L561.75 298.00 L563.00 292.50 L566.00 283.00 L568.00 278.25 L574.75 265.75 L582.25 255.75 L594.00 244.25 L605.75 236.00 L619.75 229.25 L632.25 225.50 L641.00 224.00 L646.75 223.75 L647.00 217.50 L648.25 208.00 L652.00 194.25 L654.50 188.00 L658.75 179.50 L665.00 170.00 L659.25 169.50Z M340.50 169.50 L334.75 170.00 L341.00 179.50 L345.50 188.50 L348.00 194.75 L351.75 208.50 L353.00 217.75 L353.25 223.75 L363.75 224.75 L369.75 226.00 L378.00 228.50 L384.25 231.00 L392.25 235.00 L401.25 240.75 L409.75 247.75 L415.25 253.25 L420.75 259.75 L427.00 269.00 L434.00 283.50 L437.75 296.00 L439.50 307.75 L439.75 320.75 L438.25 333.75 L436.75 340.25 L434.00 348.75 L428.00 361.50 L423.00 369.50 L415.75 378.50 L407.00 387.00 L395.75 395.25 L383.75 401.50 L373.50 405.25 L364.00 407.50 L351.50 409.00 L338.50 408.75 L331.00 407.75 L322.75 406.00 L311.00 402.00 L297.50 395.00 L285.50 386.00 L275.25 375.50 L271.00 370.00 L266.50 363.00 L260.00 349.50 L256.25 337.25 L254.75 328.50 L254.25 322.50 L248.50 322.25 L239.75 321.00 L232.75 319.50 L224.75 317.00 L218.50 314.50 L210.50 310.50 L200.75 304.25 L200.25 309.25 L200.25 323.00 L202.00 339.50 L204.75 352.75 L209.00 366.50 L214.75 380.25 L221.50 392.50 L228.00 402.25 L237.25 413.75 L246.75 423.50 L257.75 432.75 L270.50 441.50 L281.75 447.75 L295.00 453.50 L310.00 458.25 L325.75 461.50 L341.00 463.00 L352.75 463.00 L371.00 461.00 L381.75 458.75 L393.75 455.25 L404.25 451.25 L415.75 445.75 L430.75 436.50 L440.00 429.50 L448.50 422.00 L461.25 408.00 L467.75 399.25 L473.50 390.25 L479.50 379.00 L481.25 374.25 L477.25 364.50 L473.75 353.50 L471.75 344.75 L470.50 336.25 L470.00 328.75 L470.00 270.50 L468.50 258.00 L465.75 246.25 L461.75 235.00 L457.50 226.25 L451.50 216.75 L444.00 207.50 L434.75 199.00 L431.50 204.50 L426.50 209.75 L421.75 213.25 L415.50 216.25 L406.50 218.25 L400.00 218.25 L395.25 217.50 L390.25 216.00 L384.75 213.25 L380.50 210.25 L374.00 203.25 L370.25 196.50 L368.50 191.00 L367.75 185.50 L368.00 177.00 L369.50 171.25 L357.50 169.75Z M320.50 164.25 L319.75 165.00 L320.50 166.00Z M354.75 145.50 L346.50 151.00 L339.00 157.00 L355.75 157.00 L365.50 157.75 L375.75 159.25 L394.25 163.75 L411.00 170.00 L426.75 178.00 L437.00 184.50 L442.00 188.25 L453.75 199.25 L459.50 206.00 L465.00 213.75 L469.75 222.00 L474.00 231.00 L477.50 240.50 L480.00 249.75 L482.00 261.50 L482.75 272.50 L482.75 330.25 L483.50 337.00 L486.25 350.25 L489.25 359.75 L494.25 372.25 L499.75 382.75 L504.25 375.00 L509.50 362.75 L513.75 349.75 L516.25 338.25 L517.25 330.00 L517.50 266.75 L518.25 259.25 L520.00 249.25 L522.50 240.00 L526.75 228.75 L531.50 219.25 L536.75 210.75 L546.00 199.25 L557.75 188.25 L562.75 184.50 L573.00 178.00 L588.75 170.00 L605.50 163.75 L624.00 159.25 L634.25 157.75 L644.00 157.00 L660.75 157.00 L653.25 151.00 L646.25 146.25 L639.75 142.50 L630.25 138.00 L619.75 134.25 L612.25 132.25 L602.50 130.50 L594.00 129.75 L581.75 129.75 L569.75 131.00 L556.75 134.00 L544.25 138.50 L532.75 144.25 L521.75 151.50 L509.75 161.75 L502.50 169.75 L500.00 170.50 L497.25 169.75 L490.00 161.75 L481.25 154.00 L474.50 149.00 L467.00 144.25 L457.75 139.50 L450.50 136.50 L440.25 133.25 L430.00 131.00 L418.00 129.75 L405.75 129.75 L393.75 131.00 L384.50 133.00 L374.00 136.25 L365.00 140.00Z"/></svg>
SVG
  # your settings: location for sunrise and sunset, currency, which windows pause the emulation
  python3 - "$D/config.json" "$MONO_FAMILY" "$GOST_FAMILY" <<'PY'
import json, os, sys
f, mono, gost = sys.argv[1], sys.argv[2], sys.argv[3]
cfg = {}
if os.path.exists(f):
    try:
        cfg = json.load(open(f))
    except Exception:
        cfg = {}
cfg.setdefault("latitude", 49.28)
cfg.setdefault("longitude", -123.12)
cfg.setdefault("currency", "CAD")
cfg["mono"] = mono
cfg["font"] = gost
json.dump(cfg, open(f, "w"), indent=2)
PY
  if (( WANT_CRT )); then
    gsettings --schemadir "$D/schemas" set org.gnome.shell.extensions.petrel-instruments crt-enabled true 2>/dev/null || true
  else
    gsettings --schemadir "$D/schemas" set org.gnome.shell.extensions.petrel-instruments crt-enabled false 2>/dev/null || true
  fi
  ext_list add "$INSTR_UUID"
  ok "Instruments in the top bar, segment clock with sun dial, CHECK cell and LOG cell"
  ok "Display emulation $( (( WANT_CRT )) && echo on || echo off) - Super+Shift+D turns it off and on"
  echo "    Sunrise and sunset are for Vancouver; change latitude/longitude in"
  echo "    ${D/#$HOME/\~}/config.json if you're elsewhere. Windows that pause the emulation"
  echo "    are listed there too (crtOffFor); fullscreen windows always pause it."
else
  ext_list remove "$INSTR_UUID"
fi

# ----------------------------------------------------------------------------- lock screen picture
if (( WANT_LOCK_ART )); then
  mkdir -p "$EXT_DIR/$LOCK_UUID"
  cat > "$EXT_DIR/$LOCK_UUID/metadata.json" <<'JSON'
{
  "uuid": "petrel-lock@kell.local",
  "name": "PETREL lock screen",
  "description": "Shows the painting, darkened, behind the lock-screen clock instead of the blurred wallpaper.",
  "shell-version": ["45", "46", "47", "48", "49", "50", "51", "52"],
  "session-modes": ["user", "unlock-dialog"]
}
JSON
  cat > "$EXT_DIR/$LOCK_UUID/extension.js" <<'JS'
// PETREL lock screen (v7.1): shows the painting, darkened, behind the lock-screen clock in place of
// GNOME's blurred wallpaper, inside a console frame (a thin rule with bracketed corners, the unit
// and host along the top, a red LOCKED status at the bottom). Part of bureau-theme.sh.
// It only adds a picture and lettering under the clock and prompt; unlocking works exactly as before.
import Clutter from 'gi://Clutter';
import GLib from 'gi://GLib';
import St from 'gi://St';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

function label(text, cls) {
    return new St.Label({text, style_class: `petrel-console-text ${cls}`});
}

// the console frame: rule, corners, top and bottom lines
function consoleFrame(parent) {
    const A = Clutter.ActorAlign;
    parent.add_child(new St.Widget({x_expand: true, y_expand: true, style_class: 'petrel-console-frame'}));
    for (const [k, xa, ya] of [['tl', A.START, A.START], ['tr', A.END, A.START], ['bl', A.START, A.END], ['br', A.END, A.END]])
        parent.add_child(new St.Widget({x_expand: true, y_expand: true, x_align: xa, y_align: ya, style_class: `petrel-console-corner petrel-console-${k}`}));
    const row = (xa, ya, cls, parts) => {
        const box = new St.BoxLayout({x_expand: true, y_expand: true, x_align: xa, y_align: ya, style_class: `petrel-console-row ${cls}`});
        for (const [t, c] of parts)
            box.add_child(label(t, c));
        parent.add_child(box);
    };
    row(A.START, A.START, 'petrel-console-top', [['PETREL-4', 'petrel-console-hi'], ['OPERATOR TERMINAL', 'petrel-console-soft']]);
    row(A.END, A.START, 'petrel-console-top', [['CONSOLE 01', 'petrel-console-dim'], ['HOST', 'petrel-console-dim'],
        [GLib.get_host_name().toUpperCase(), 'petrel-console-soft']]);
    row(A.START, A.END, 'petrel-console-bottom', [['■', 'petrel-console-alarm'], ['STATUS', 'petrel-console-dim'],
        ['TERMINAL LOCKED · ENTER KEY TO RESUME', 'petrel-console-soft']]);
}

export default class PetrelLock extends Extension {
    enable() {
        // your own copy first; the login screen (which has no home folder) uses the system copy
        this._file = GLib.build_filenamev([GLib.get_user_data_dir(), 'backgrounds', 'bureau', 'petrel-lock.png']);
        if (!GLib.file_test(this._file, GLib.FileTest.EXISTS))
            this._file = '/usr/local/share/bureau/petrel-lock.png';
        const shield = Main.screenShield;
        if (!shield)
            return;
        this._shield = shield;
        this._ids = ['locked-changed', 'active-changed'].map(sig => {
            try {
                return shield.connect(sig, () => this._queue());
            } catch (e) {
                return 0;
            }
        }).filter(Boolean);
        this._queue();
    }

    _queue() {
        if (this._idle)
            GLib.source_remove(this._idle);
        // let GNOME build (or rebuild) the unlock dialog first
        this._idle = GLib.timeout_add(GLib.PRIORITY_DEFAULT, 50, () => {
            this._idle = 0;
            try {
                this._attach();
            } catch (e) {
                console.warn(`Petrel lock: ${e}`);
            }
            return GLib.SOURCE_REMOVE;
        });
    }

    _attach() {
        const group = this._shield?._dialog?._backgroundGroup;
        const m = Main.layoutManager.primaryMonitor;
        if (!group || !m || !GLib.file_test(this._file, GLib.FileTest.EXISTS)) {
            this._detach();
            return;
        }
        if (this._overlay && this._overlay.get_parent() === group) {
            group.set_child_above_sibling(this._overlay, null);
            return;
        }
        this._detach();
        // Same coordinates as GNOME's own lock backgrounds; added last, so it sits above them and below the clock
        this._overlay = new St.Widget({
            reactive: false, x: m.x, y: m.y, width: m.width, height: m.height,
            layout_manager: new Clutter.BinLayout(),
            style: `background-image: url("file://${this._file}"); background-size: cover; background-position: center;`,
        });
        try {
            consoleFrame(this._overlay);
        } catch (e) {
            console.warn(`Petrel lock: frame: ${e}`);
        }
        this._overlay.connect('destroy', () => {
            this._overlay = null;
        });
        group.add_child(this._overlay);
        group.set_child_above_sibling(this._overlay, null);
    }

    _detach() {
        this._overlay?.destroy();
        this._overlay = null;
    }

    disable() {
        if (this._idle) {
            GLib.source_remove(this._idle);
            this._idle = 0;
        }
        for (const id of this._ids || [])
            this._shield?.disconnect(id);
        this._ids = [];
        this._detach();
        this._shield = null;
    }
}
JS
  ext_list add "$LOCK_UUID"
  ok "Lock screen: the painting, darkened, in a console frame, with a plain clock"
else
  ext_list remove "$LOCK_UUID"
fi

# ----------------------------------------------------------------------------- icons
if (( WANT_ICONS )); then
  step "7. App icons"
  if [[ -d "$ICON_DIR" ]]; then remove_dir "$ICON_DIR"; fi
  python3 - "$ICON_DIR" "$GOST_FAMILY" <<'PY'
"""PETREL v7 icon theme: every icon is a small lit display window - dark glass, a faint lamp glow
behind it, the glyph lit in amber with a soft bloom, and a fine display mesh over the top.
Apps get one simple line glyph, file types a sheet with their short code, folders an outline.
Usage: python3 icons.py <output-dir> [lettering family]"""
import os
import sys

FONT = sys.argv[2] if len(sys.argv) > 2 else "Petrel GOST"

OR, AMB, TUR, RED = "#C98A45", "#E6B65C", "#55B3A8", "#D3523C"
# glyphs on a 48-unit grid, stroked; the part after ' F:' is filled
G = {
 'Firefox': 'M24 8a16 16 0 1 0 0.01 0 M8 24h32 M24 8c-8 8-8 24 0 32 M24 8c8 8 8 24 0 32',
 'Files': 'M8 14h12l4 4h16v20H8z',
 'Terminal': 'M10 16l8 8-8 8 M22 34h14',
 'Settings': 'M10 14h28 M10 24h28 M10 34h28 F:M16 11h6v6h-6z M28 21h6v6h-6z M18 31h6v6h-6z',
 'Text Editor': 'M12 8h18l8 8v24H12z M18 22h14 M18 28h14 M18 34h8',
 'VS Code': 'M18 14l-10 10 10 10 M30 14l10 10-10 10 M27 10l-6 28',
 'VLC': 'M24 8l12 30H12z M16 26h16',
 'Steam': 'M14 30a5 5 0 1 0 0.01 0 M32 12a7 7 0 1 0 0.01 0 M18 32l10-12',
 'Fonts': 'M12 38l12-28 12 28 M17 27h14',
 'NVIDIA Settings': 'M8 16h32v18H8z M14 34v6 M22 34v6 M30 34v6 M18 21h12v8H18z',
 'ROG Control Center': 'M24 8l16 28H8z M24 20v8 F:M22.5 31h3v3h-3z',
 'Software': 'M10 16h28l-3 22H13z M18 16v-4a6 6 0 0 1 12 0v4',
 'System Monitor': 'M6 26h8l4-12 6 22 6-16 3 6h9',
 'Calculator': 'M12 8h24v32H12z M16 12h16v8H16z M17 26h2 M23 26h2 M29 26h2 M17 33h2 M23 33h2 M29 33h2',
 'Calendar': 'M8 12h32v28H8z M8 20h32 M16 8v8 M32 8v8 F:M27 27h6v6h-6z',
 'Clocks': 'M24 8a16 16 0 1 0 0.01 0 M24 14v10l7 5',
 'Weather': 'M18 10a8 8 0 1 0 0.01 0 M18 4v-2 M8 18H6 M12 30h24a6 6 0 0 0-2-11 8 8 0 0 0-15 2 5 5 0 0 0-7 9',
 'Maps': 'M8 12l10-4 12 4 10-4v28l-10 4-12-4-10 4z M18 8v28 M30 12v28',
 'Contacts': 'M24 10a7 7 0 1 0 0.01 0 M10 40c2-10 8-14 14-14s12 4 14 14',
 'Camera': 'M8 16h8l3-5h10l3 5h8v22H8z M24 20a7 7 0 1 0 0.01 0',
 'Image Viewer': 'M8 10h32v28H8z M8 32l10-10 8 8 5-5 9 9 M32 16a3 3 0 1 0 0.01 0',
 'Document Viewer': 'M12 8h24v32H12z M17 15h14 M17 21h14 M17 27h10 F:M28 32h6v6h-6z',
 'Disks': 'M8 18h32v14H8z M30 25h4 M12 25h10',
 'Disk Usage': 'M24 8a16 16 0 1 0 16 16H24z M28 4a16 16 0 0 1 16 16H28z',
 'Characters': 'M10 10h28v28H10z M16 32l8-18 8 18 M19 26h10',
 'Logs': 'M10 10h28 M10 18h28 M10 26h20 M10 34h24 M10 42h12',
 'Help': 'M24 8a16 16 0 1 0 0.01 0 M18 19a6 6 0 1 1 8 6c-2 1-2 3-2 5 F:M22.5 33h3v3h-3z',
 'Extensions': 'M12 14h8a4 4 0 0 1 8 0h8v8a4 4 0 0 1 0 8v8H12z',
 'Tweaks': 'M14 10v28 M24 10v28 M34 10v28 F:M11 15h6v5h-6z M21 28h6v5h-6z M31 20h6v5h-6z',
 'Boxes': 'M8 16l16-8 16 8v18l-16 8-16-8z M8 16l16 8 16-8 M24 24v18',
 'Connections': 'M8 10h22v16H8z M18 26v4 M12 30h12 M30 18h10v18H22v-4',
 'Screenshot': 'M8 16v-8h8 M32 8h8v8 M40 32v8h-8 M16 40H8v-8 M24 18a6 6 0 1 0 0.01 0',
 'Music': 'M18 34V12l20-4v22 M18 34a5 5 0 1 1-0.01 0 M38 30a5 5 0 1 1-0.01 0',
 'Videos': 'M8 10h32v28H8z M20 17v14l11-7z',
 'Writer': 'M12 8h18l8 8v24H12z M17 22h16 M17 28h16 M17 34h12',
 'Calc': 'M8 10h32v28H8z M8 19h32 M8 28h32 M19 10v28 M30 10v28',
 'Impress': 'M8 10h32v22H8z M24 32v8 M16 40h16 M15 26l7-8 5 5 6-8',
 'GIMP': 'M14 38l18-18 4 4-18 18H14z M30 14l4-4 4 4-4 4',
 'Inkscape': 'M8 36c8-2 12-12 16-20 4 8 8 18 16 20 M24 10v6 M20 16h8',
 'Blender': 'M28 16a10 10 0 1 0 0.01 0 M28 22a4 4 0 1 0 0.01 0 M18 24L8 16 M20 32H6',
 'ArtCraft Launcher': 'M7 7h14v14H7z M27 7h14v14H27z M7 27h14v14H7z M34 42V28 M28 33l6-6 6 6',
 'PhotoCraft': 'M13 8h28v22H13z M8 14v26h28 M16 26l7-8 6 6 4-4 8 6',
 'VectorCraft': 'M10 36C10 18 38 30 38 12 M6 32h8v8H6z M34 8h8v8h-8z M10 36H22 M38 12H26',
 'FilmCraft': 'M8 10h32v28H8z M14 10v28 M34 10v28 M8 17h6 M8 24h6 M8 31h6 M34 17h6 M34 24h6 M34 31h6 M21 18v12l9-6z',
 'LightCraft': 'M24 6a18 18 0 1 0 0.01 0 M18 14h12l6 10-6 10H18l-6-10z',
 'PdfCraft': 'M12 6h18l8 8v28H12z M30 6v8h8 M17 22h14 M17 28h14 M17 34h9',
 'EffectCraft': 'M30 6l3 9 9 3-9 3-3 9-3-9-9-3 9-3z M6 30h12 M10 36h12 M6 42h8',
 'DesignCraft': 'M8 6h32v36H8z M12 10h24v8H12z M12 22h11v16H12z M27 22h9 M27 27h9 M27 32h9 M27 37h6',
 'FigCraft': 'M6 8h24v18H6z M18 22h24v18H18z M28 28l10 5-4 1-1 4z',
 'WordCraft': 'M10 6h28v36H10z M15 13l3 12 3-9 3 9 3-12 M15 32h18 M15 37h12',
 'SoundCraft': 'M4 24h4 M10 18v12 M15 12v24 M20 20v8 M25 7v34 M30 15v18 M35 20v8 M40 22v4 M40 24h4',
 'DeckCraft': 'M6 8h36v24H6z M24 32v6 M16 42l8-4 8 4 M11 27l8-8 6 6 5-5 7 7',
 'CADCraft': 'M10 10h20l8 8v16H10z M10 41h28 M10 38v6 M38 38v6 M24 22a4 4 0 1 0 0.01 0 M30 10v8h8',
 'SolidCraft': 'M24 6l16 9v18l-16 9-16-9V15z M8 15l16 9 16-9 M24 24v18 M18 15a6 3 0 1 0 12 0a6 3 0 1 0-12 0 M18 15v5 M30 15v5',
 'GridCraft': 'M6 8h36v32H6z M6 16h36 M6 24h36 M6 32h36 M16 8v32 M29 8v32',
 'Web': 'M24 6a18 18 0 1 0 0.01 0 M30 18l-4 8-8 4 4-8z M24 6v4 M24 38v4 M6 24h4 M38 24h4',
 'Thunderbird': 'M6 12h36v24H6z M6 12l18 14 18-14',
 'Krita': 'M34 6l8 8-18 18-8-8z M16 24l-6 6c-4 4 0 10-4 12 6 0 12-2 14-6l4-4',
 'darktable': 'M8 10h32v28H8z M24 14a10 10 0 1 0 0.01 0 M24 19a5 5 0 1 0 0.01 0',
 'Video Editor': 'M6 10h36v12H6z M6 28h20v8H6z M28 28h14v8H28z M18 6v36',
 'OBS Studio': 'M24 6a18 18 0 1 0 0.01 0 M24 16a8 8 0 1 0 0.01 0 M24 6v10 M32 30l8 5 M16 30l-8 5',
 'Audacity': 'M8 30v-6a16 16 0 0 1 32 0v6 M6 30h8v12H6z M34 30h8v12h-8z',
 'FreeCAD': 'M8 8h20 M8 8v32 M8 22h14 M36 30a6 6 0 1 0 0.01 0 M36 20v4 M36 36v4 M26 30h4 M42 30h4',
 'Plasticity': 'M8 34c6-18 26-18 32 0 M8 34c10 6 22 6 32 0 M16 26c3 6 13 6 16 0 M24 20v20',
 'Slicer': 'M18 6h12v10H18z M21 16l3 6 3-6 M8 34h32 M12 34l4-8h16l4 8 M8 40h32',
 'Handbrake': 'M10 8h28l-14 18z M24 26v14 M16 40h16',
 'Signal': 'M8 10h32v22H20l-8 8v-8H8z M15 21h18',
 'Discord': 'M8 18h32v16H8z M14 26h8 M18 22v8 M29 23h3v3h-3z M34 27h3v3h-3z',
 'Spotify': 'M24 6a18 18 0 1 0 0.01 0 M13 18c8-3 16-2 23 2 M14 24c7-2 13-1 19 2 M15 30c5-1 10-1 15 2',
 'Telegram': 'M6 22l36-14-8 32-10-10-8 8V26z M24 30L42 8',
 'Passwords': 'M14 24a8 8 0 1 0 0.01 0 M22 24h20 M36 24v6 M42 24v4',
 'VPN': 'M24 6l16 6v12c0 10-8 16-16 18-8-2-16-8-16-18V12z M19 24h10v8H19z M21 24v-3a3 3 0 0 1 6 0v3',
 'Proton Mail': 'M6 12h36v24H6z M6 12l18 14 18-14 M6 36l14-12 M42 36L28 24',
 'Flatseal': 'M8 8h32v32H8z M16 22h16v12H16z M19 22v-4a5 5 0 0 1 10 0v4',
 'Gear Lever': 'M24 14a10 10 0 1 0 0.01 0 M24 6v6 M24 36v6 M6 24h6 M36 24h6 M11 11l4 4 M33 33l4 4 M11 37l4-4 M33 15l4-4',
 'Warehouse': 'M6 16l18-10 18 10v20l-18 10-18-10z M6 16l18 10 18-10 M24 26v20',
 'Document Scanner': 'M6 26h36v12H6z M10 26l4-14h20l4 14 M12 32h24',
 'Firewall': 'M6 10h36v28H6z M6 19h36 M6 28h36 M18 10v9 M30 10v9 M12 19v9 M24 19v9 M36 19v9 M18 28v10 M30 28v10',
 'Obsidian': 'M24 4l12 10-4 26-8 4-8-4-4-26z M24 4v40 M12 14l12 6 12-6',
 'Downloads': 'M24 6v24 M14 20l10 10 10-10 M8 34v8h32v-8',
 'Draw': 'M8 30a10 10 0 1 0 0.01 0 M22 8h18v18H22z',
 'LibreOffice': 'M10 6h20l8 8v28H10z M30 6v8h8 M16 24h16 M16 30h16 M16 36h10',
 'Tour': 'M8 40l10-28 6 12 6-8 10 24z M24 24l-2 4',
 'Problem Reporting': 'M24 6l20 34H4z M24 18v12 M24 34v2',
 'Pinta': 'M30 6l12 12-16 16-12-12z M14 22L6 42l20-8',
 'Upscayl': 'M8 30h12v12H8z M8 30V8h26 M34 8v8 M18 22l16-14',
 # a three-tube broadcast camera: body, viewfinder, lens hood, the three pickup tubes inside
 'Tubecam': 'M6 17h26v18H6z M10 17v-5h12v5 M32 21l9-5v20l-9-5 M6 39h26 F:M10 24h4v4h-4z M17 24h4v4h-4z M24 24h4v4h-4z',
 # a relief panel: a framed plate with a raised form drawn as contour lines
 'Relief Studio': 'M8 8h32v32H8z M12 34c3-9 7-15 12-15s9 6 12 15 M17 34c2-6 4-9 7-9s5 3 7 9 M22 34c1-3 1-4 2-4s1 1 2 4',
}


DEFS = ('<defs>'
        # a fine filament mesh, as on an old vacuum-fluorescent display
        '<pattern id="mesh" width="4" height="4" patternUnits="userSpaceOnUse"><path d="M0 0.5H4M0.5 0V4" stroke="#000" stroke-width="1" stroke-opacity="0.45"/></pattern>'
        # a faint glow pooled behind the glyph, as if lit from inside
        '<radialGradient id="lamp" cx="0.5" cy="0.5" r="0.6"><stop offset="0" stop-color="#E6A64C" stop-opacity="0.16"/><stop offset="0.7" stop-color="#E6A64C" stop-opacity="0.04"/><stop offset="1" stop-color="#E6A64C" stop-opacity="0"/></radialGradient>'
        # phosphor bloom: a wide soft halo and a tight one, under the lit strokes
        '<filter id="bloom" x="-40%" y="-40%" width="180%" height="180%">'
        '<feGaussianBlur in="SourceGraphic" stdDeviation="5" result="w"/><feColorMatrix in="w" type="matrix" values="1 0 0 0 0  0 0.75 0 0 0  0 0 0.45 0 0  0 0 0 0.55 0" result="wide"/>'
        '<feGaussianBlur in="SourceGraphic" stdDeviation="1.4" result="t"/><feColorMatrix in="t" type="matrix" values="1 0 0 0 0.05  0 1 0 0 0.03  0 0 1 0 0  0 0 0 0.9 0" result="tight"/>'
        '<feMerge><feMergeNode in="wide"/><feMergeNode in="tight"/><feMergeNode in="SourceGraphic"/></feMerge></filter>'
        # a little grain so it isn't too clean
        '<filter id="grain" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency="0.9" numOctaves="2" seed="7" result="n"/>'
        '<feColorMatrix in="n" type="matrix" values="0 0 0 0 0.9  0 0 0 0 0.6  0 0 0 0 0.3  0 0 0 0.09 0"/></filter>'
        '</defs>')

def svg128(body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">{DEFS}{body}</svg>'

def glyph(x, y, size, d, col=OR, w=3):
    parts = d.split(' F:')
    s = (f'<g transform="translate({x} {y}) scale({size / 48:.4f})"><path d="{parts[0]}" fill="none" stroke="{col}" '
         f'stroke-width="{w}" stroke-linejoin="miter" stroke-linecap="square"/>')
    if len(parts) > 1:
        s += f'<path d="{parts[1]}" fill="{col}"/>'
    return s + '</g>'

def window(x, y, w, h):
    # a small dark display window: glass, the glow behind it, mesh and grain over it, a thin dim rim
    return (f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#0B0907"/>'
            f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="url(#lamp)"/>'
            f'<rect x="{x}" y="{y}" width="{w}" height="{h}" filter="url(#grain)"/>'
            f'<rect x="{x + 0.75}" y="{y + 0.75}" width="{w - 1.5}" height="{h - 1.5}" fill="none" stroke="#4A3320" stroke-width="1.5"/>')

def lit(inner):
    # the lit part, glowing, then the mesh laid over it
    return f'<g filter="url(#bloom)">{inner}</g>'

def tile(d):
    return svg128(window(10, 10, 108, 108) + lit(glyph(28, 28, 72, d, AMB, 3.4))
                  + '<rect x="10" y="10" width="108" height="108" fill="url(#mesh)"/>')

def sheet(code, col=OR):
    size = 30 if len(code) <= 3 else 23
    shape = 'M28 10H82L104 32V118H28Z'
    return svg128(f'<clipPath id="pg"><path d="{shape}"/></clipPath><g clip-path="url(#pg)">{window(28, 10, 76, 108)}</g>'
                  + lit(f'<path d="{shape}M82 10V32H104" fill="none" stroke="{col}" stroke-width="2.4" stroke-linejoin="miter"/>'
                        f'<text x="66" y="84" text-anchor="middle" font-family="{FONT}, IBM Plex Sans, sans-serif" font-style="normal" font-size="{size}" fill="{AMB}">{code}</text>')
                  + f'<path d="{shape}" fill="url(#mesh)"/>')

FOLDER = 'M8 14h12l4 4h16v20H8z'
def folder(d=''):
    shape = 'M24 36h24l8 8h48v40h-80z'
    return svg128(f'<path d="{shape}" fill="#0B0907"/><path d="{shape}" fill="url(#lamp)"/>'
                  + lit(glyph(8, 8, 112, FOLDER, OR, 2.4) + (glyph(8, 8, 112, d, AMB, 2.4) if d else ''))
                  + f'<path d="{shape}" fill="url(#mesh)"/>')

def object_icon(body, d, extra=''):
    """A lit outline object (trash, drives): its body filled as dark glass, the outline lit, mesh over it."""
    g = f'<g transform="translate(8 8) scale({112 / 48:.4f})">'
    return svg128(f'{g}<path d="{body}" fill="#0B0907"/><path d="{body}" fill="url(#lamp)"/></g>'
                  + lit(glyph(8, 8, 112, d, OR, 2.4) + (glyph(8, 8, 112, extra, AMB, 2.4) if extra else ''))
                  + f'{g}<path d="{body}" fill="url(#mesh)"/></g>')

# app glyph -> the icon names it is written under (several names cover renamed and Flatpak apps)
NAMES = {
    'Firefox': ['firefox', 'org.mozilla.firefox'],
    'Files': ['org.gnome.Nautilus', 'system-file-manager'],
    'Terminal': ['org.gnome.Ptyxis', 'org.gnome.Terminal', 'utilities-terminal', 'org.gnome.Console'],
    'Settings': ['org.gnome.Settings', 'preferences-system', 'gnome-control-center'],
    'Text Editor': ['org.gnome.TextEditor', 'accessories-text-editor', 'org.gnome.gedit'],
    'VS Code': ['vscode', 'com.visualstudio.code', 'code', 'visual-studio-code'],
    'VLC': ['vlc', 'org.videolan.VLC'],
    'Steam': ['steam', 'com.valvesoftware.Steam'],
    'Fonts': ['org.gnome.font-viewer', 'gnome-font-viewer'],
    'NVIDIA Settings': ['nvidia-settings'],
    'ROG Control Center': ['rog-control-center', 'asusctl'],
    'Software': ['org.gnome.Software', 'system-software-install'],
    'System Monitor': ['org.gnome.SystemMonitor', 'utilities-system-monitor', 'gnome-system-monitor'],
    'Calculator': ['org.gnome.Calculator', 'accessories-calculator'],
    'Calendar': ['org.gnome.Calendar', 'x-office-calendar'],
    'Clocks': ['org.gnome.clocks'],
    'Weather': ['org.gnome.Weather'],
    'Maps': ['org.gnome.Maps'],
    'Contacts': ['org.gnome.Contacts', 'x-office-address-book'],
    'Camera': ['org.gnome.Snapshot', 'org.gnome.Cheese'],
    'Image Viewer': ['org.gnome.Loupe', 'eog', 'org.gnome.eog'],
    'Document Viewer': ['org.gnome.Papers', 'org.gnome.Evince'],
    'Disks': ['org.gnome.DiskUtility', 'gnome-disks'],
    'Disk Usage': ['org.gnome.baobab', 'baobab'],
    'Characters': ['org.gnome.Characters'],
    'Logs': ['org.gnome.Logs'],
    'Help': ['org.gnome.Yelp', 'help-browser'],
    'Extensions': ['org.gnome.Extensions', 'com.mattjakeman.ExtensionManager'],
    'Tweaks': ['org.gnome.tweaks'],
    'Boxes': ['org.gnome.Boxes'],
    'Connections': ['org.gnome.Connections'],
    'Screenshot': ['org.gnome.Screenshot'],
    'Music': ['org.gnome.Music', 'rhythmbox', 'org.gnome.Rhythmbox3'],
    'Videos': ['org.gnome.Showtime', 'org.gnome.Totem'],
    'Writer': ['libreoffice-writer', 'org.libreoffice.LibreOffice.writer'],
    'Calc': ['libreoffice-calc', 'org.libreoffice.LibreOffice.calc'],
    'Impress': ['libreoffice-impress', 'org.libreoffice.LibreOffice.impress'],
    'GIMP': ['gimp', 'org.gimp.GIMP'],
    'Inkscape': ['org.inkscape.Inkscape', 'inkscape'],
    'Blender': ['blender', 'org.blender.Blender'],
    'ArtCraft Launcher': ['ai.storyteller.artcraft-launcher', 'artcraft-launcher', 'petrel-artcraft-launcher'],
    'PhotoCraft': ['ai.storyteller.photocraft', 'photocraft', 'petrel-photocraft'],
    'VectorCraft': ['ai.storyteller.vectorcraft', 'vectorcraft', 'petrel-vectorcraft'],
    'FilmCraft': ['ai.storyteller.filmcraft', 'filmcraft', 'petrel-filmcraft'],
    'LightCraft': ['ai.storyteller.lightcraft', 'lightcraft', 'petrel-lightcraft'],
    'PdfCraft': ['ai.storyteller.pdfcraft', 'pdfcraft', 'petrel-pdfcraft'],
    'EffectCraft': ['ai.storyteller.effectcraft', 'effectcraft', 'petrel-effectcraft'],
    'DesignCraft': ['ai.storyteller.designcraft', 'designcraft', 'petrel-designcraft'],
    'FigCraft': ['ai.storyteller.figcraft', 'figcraft', 'petrel-figcraft'],
    'WordCraft': ['ai.storyteller.wordcraft', 'wordcraft', 'petrel-wordcraft'],
    'SoundCraft': ['ai.storyteller.soundcraft', 'soundcraft', 'petrel-soundcraft'],
    'DeckCraft': ['ai.storyteller.deckcraft', 'deckcraft', 'petrel-deckcraft'],
    'CADCraft': ['ai.storyteller.cadcraft', 'cadcraft', 'petrel-cadcraft'],
    'SolidCraft': ['ai.storyteller.solidcraft', 'solidcraft', 'petrel-solidcraft'],
    'GridCraft': ['ai.storyteller.gridcraft', 'gridcraft', 'petrel-gridcraft'],
    'Web': ['org.gnome.Epiphany', 'epiphany', 'web-browser'],
    'Thunderbird': ['org.mozilla.Thunderbird', 'thunderbird', 'net.thunderbird.Thunderbird'],
    'Krita': ['org.kde.krita', 'krita'],
    'darktable': ['darktable', 'org.darktable.Darktable', 'rawtherapee', 'com.rawtherapee.RawTherapee'],
    'Video Editor': ['org.kde.kdenlive', 'kdenlive', 'org.shotcut.Shotcut', 'shotcut', 'org.pitivi.Pitivi', 'io.github.jliljebl.Flowblade'],
    'OBS Studio': ['com.obsproject.Studio', 'obs'],
    'Audacity': ['org.audacityteam.Audacity', 'audacity', 'org.tenacityaudio.Tenacity'],
    'FreeCAD': ['org.freecad.FreeCAD', 'freecad', 'org.freecadweb.FreeCAD'],
    'Plasticity': ['plasticity', 'xyz.plasticity.Plasticity'],
    'Slicer': ['PrusaSlicer', 'com.prusa3d.PrusaSlicer', 'prusa-slicer', 'OrcaSlicer', 'io.github.softfever.OrcaSlicer', 'BambuStudio', 'com.bambulab.BambuStudio', 'cura', 'com.ultimaker.cura'],
    'Handbrake': ['fr.handbrake.ghb', 'ghb', 'handbrake'],
    'Signal': ['org.signal.Signal', 'signal-desktop', 'signal'],
    'Discord': ['com.discordapp.Discord', 'discord', 'dev.vencord.Vesktop'],
    'Spotify': ['com.spotify.Client', 'spotify-client', 'spotify'],
    'Telegram': ['org.telegram.desktop', 'telegram', 'telegram-desktop'],
    'Passwords': ['org.keepassxc.KeePassXC', 'keepassxc', 'com.bitwarden.desktop', 'bitwarden', 'org.gnome.World.Secrets', 'org.gnome.seahorse.Application', 'seahorse'],
    'VPN': ['com.protonvpn.www', 'proton-vpn-logo', 'protonvpn-app', 'protonvpn', 'mullvad-vpn', 'net.mullvad.MullvadVPN'],
    'Proton Mail': ['proton-mail', 'me.proton.Mail', 'ch.protonmail.protonmail-bridge'],
    'Flatseal': ['com.github.tchx84.Flatseal'],
    'Gear Lever': ['it.mijorus.gearlever', 'gearlever'],
    'Warehouse': ['io.github.flattool.Warehouse'],
    'Document Scanner': ['org.gnome.SimpleScan', 'simple-scan', 'org.gnome.Snapshot.Scanner'],
    'Firewall': ['firewall-config', 'org.fedoraproject.FirewallConfig'],
    'Obsidian': ['md.obsidian.Obsidian', 'obsidian'],
    'Downloads': ['org.qbittorrent.qBittorrent', 'qbittorrent', 'com.transmissionbt.Transmission', 'transmission-gtk', 'transmission', 'de.haeckerfelix.Fragments'],
    'Draw': ['libreoffice-draw', 'org.libreoffice.LibreOffice.draw'],
    'LibreOffice': ['libreoffice-startcenter', 'org.libreoffice.LibreOffice', 'libreoffice-main'],
    'Tour': ['org.gnome.Tour'],
    'Problem Reporting': ['org.freedesktop.GnomeAbrt', 'abrt', 'gnome-abrt'],
    'Pinta': ['com.github.PintaProject.Pinta', 'pinta'],
    'Upscayl': ['org.upscayl.Upscayl', 'upscayl'],
    'Tubecam': ['tubecam', 'Tubecam', 'petrel-tubecam'],
    'Relief Studio': ['relief-studio', 'reliefstudio', 'relief_studio', 'ReliefStudio', 'petrel-relief-studio'],
}
# Installed apps are matched by their .desktop file name; the icon is also written under
# whatever icon name that app actually asks for (RPM and Flatpak names differ).
DISCOVER = {
    'Firefox': r'firefox', 'Files': r'org\.gnome\.Nautilus', 'Terminal': r'Ptyxis|org\.gnome\.(Terminal|Console)',
    'Settings': r'org\.gnome\.Settings', 'Text Editor': r'org\.gnome\.TextEditor', 'VS Code': r'^(code|com\.visualstudio\.code)',
    'VLC': r'vlc|VLC', 'Steam': r'[Ss]team', 'Fonts': r'font-viewer', 'NVIDIA Settings': r'nvidia-settings',
    'ROG Control Center': r'rog-control-center|rog_control_center', 'Software': r'org\.gnome\.Software',
    'System Monitor': r'SystemMonitor', 'Calculator': r'Calculator', 'Calendar': r'org\.gnome\.Calendar', 'Clocks': r'clocks',
    'Weather': r'Weather', 'Maps': r'org\.gnome\.Maps', 'Contacts': r'Contacts', 'Camera': r'Snapshot|Cheese',
    'Image Viewer': r'Loupe|eog', 'Document Viewer': r'Papers|Evince', 'Disks': r'DiskUtility', 'Disk Usage': r'baobab',
    'Characters': r'Characters', 'Logs': r'org\.gnome\.Logs', 'Help': r'Yelp', 'Extensions': r'Extensions|ExtensionManager',
    'Tweaks': r'tweaks', 'Boxes': r'Boxes', 'Connections': r'Connections', 'Screenshot': r'org\.gnome\.Screenshot',
    'Music': r'org\.gnome\.Music|[Rr]hythmbox', 'Videos': r'Showtime|Totem', 'Writer': r'libreoffice.*writer',
    'Calc': r'libreoffice.*calc', 'Impress': r'libreoffice.*impress', 'GIMP': r'gimp|GIMP', 'Inkscape': r'[Ii]nkscape',
    'Blender': r'[Bb]lender',
    'Tubecam': r'(?i)tube.?cam', 'Relief Studio': r'(?i)relief.?studio',
    'ArtCraft Launcher': r'(?i)ai\.storyteller\.artcraft-launcher|^artcraft-launcher|ArtCraft.?Launcher',
    'PhotoCraft': r'(?i)ai\.storyteller\.photocraft|^photocraft|PhotoCraft',
    'VectorCraft': r'(?i)ai\.storyteller\.vectorcraft|^vectorcraft|VectorCraft',
    'FilmCraft': r'(?i)ai\.storyteller\.filmcraft|^filmcraft|FilmCraft',
    'LightCraft': r'(?i)ai\.storyteller\.lightcraft|^lightcraft|LightCraft',
    'PdfCraft': r'(?i)ai\.storyteller\.pdfcraft|^pdfcraft|PdfCraft',
    'EffectCraft': r'(?i)ai\.storyteller\.effectcraft|^effectcraft|EffectCraft',
    'DesignCraft': r'(?i)ai\.storyteller\.designcraft|^designcraft|DesignCraft',
    'FigCraft': r'(?i)ai\.storyteller\.figcraft|^figcraft|FigCraft',
    'WordCraft': r'(?i)ai\.storyteller\.wordcraft|^wordcraft|WordCraft',
    'SoundCraft': r'(?i)ai\.storyteller\.soundcraft|^soundcraft|SoundCraft',
    'DeckCraft': r'(?i)ai\.storyteller\.deckcraft|^deckcraft|DeckCraft',
    'CADCraft': r'(?i)ai\.storyteller\.cadcraft|^cadcraft|CADCraft',
    'SolidCraft': r'(?i)ai\.storyteller\.solidcraft|^solidcraft|SolidCraft',
    'GridCraft': r'(?i)ai\.storyteller\.gridcraft|^gridcraft|GridCraft',
    'Web': r'Epiphany',
    'Thunderbird': r'[Tt]hunderbird',
    'Krita': r'krita',
    'darktable': r'(?i)darktable|rawtherapee',
    'Video Editor': r'(?i)kdenlive|shotcut|pitivi|flowblade',
    'OBS Studio': r'(?i)obsproject|^obs$',
    'Audacity': r'(?i)audacity|tenacity',
    'FreeCAD': r'(?i)freecad',
    'Plasticity': r'(?i)plasticity',
    'Slicer': r'(?i)prusa|orca|bambu|cura',
    'Handbrake': r'(?i)handbrake|ghb',
    'Signal': r'(?i)signal',
    'Discord': r'(?i)discord|vesktop',
    'Spotify': r'(?i)spotify',
    'Telegram': r'(?i)telegram',
    'Passwords': r'(?i)keepassxc|bitwarden|Secrets|seahorse',
    'VPN': r'(?i)protonvpn|proton-vpn|mullvad',
    'Proton Mail': r'(?i)proton-?mail',
    'Flatseal': r'Flatseal',
    'Gear Lever': r'gearlever',
    'Warehouse': r'Warehouse',
    'Document Scanner': r'SimpleScan|simple-scan',
    'Firewall': r'firewall-config',
    'Obsidian': r'(?i)obsidian',
    'Downloads': r'(?i)qbittorrent|transmission|Fragments',
    'Draw': r'libreoffice.*draw',
    'LibreOffice': r'libreoffice.*(startcenter|LibreOffice\.desktop)',
    'Tour': r'org\.gnome\.Tour',
    'Problem Reporting': r'(?i)abrt',
    'Pinta': r'(?i)pinta',
    'Upscayl': r'(?i)upscayl',
}
# your own apps: also matched by their Name=, and if they point at a picture file instead of an
# icon name, a copy of their launcher is made in ~/.local/share/applications that asks for ours
OWN_APPS = {'Tubecam': 'petrel-tubecam', 'Relief Studio': 'petrel-relief-studio', 'ArtCraft Launcher': 'petrel-artcraft-launcher', 'PhotoCraft': 'petrel-photocraft', 'VectorCraft': 'petrel-vectorcraft', 'FilmCraft': 'petrel-filmcraft', 'LightCraft': 'petrel-lightcraft', 'PdfCraft': 'petrel-pdfcraft', 'EffectCraft': 'petrel-effectcraft', 'DesignCraft': 'petrel-designcraft', 'FigCraft': 'petrel-figcraft', 'WordCraft': 'petrel-wordcraft', 'SoundCraft': 'petrel-soundcraft', 'DeckCraft': 'petrel-deckcraft', 'CADCraft': 'petrel-cadcraft', 'SolidCraft': 'petrel-solidcraft', 'GridCraft': 'petrel-gridcraft'}

PLACES = {
    'folder': folder(), 'folder-documents': folder('M22 26h14 M22 31h14 M22 36h9'),
    'folder-download': folder('M28 23v12 M23 30l5 5 5-5'), 'folder-pictures': folder('M20 36l6-6 4 4 3-3 5 5'),
    'folder-music': folder('M25 36v-11l9-2v10'), 'folder-videos': folder('M24 25v11l9-5.5z'),
    'user-desktop': folder('M20 25h16v9H20z M28 34v2'), 'user-home': folder('M20 30l8-7 8 7v6H20z'),
    'folder-templates': folder('M21 36l14-11 M21 25v11h10'), 'folder-publicshare': folder('M22 30h12 M28 24v12'),
    'folder-remote': folder('M20 34h16 M24 34v-8h8v8'),
    'user-trash': object_icon('M14 14l2 24h16l2-24z', 'M12 14h24 M20 14v-4h8v4 M14 14l2 24h16l2-24 M21 20v12 M27 20v12'),
    'user-trash-full': object_icon('M14 14l2 24h16l2-24z', 'M12 14h24 M20 14v-4h8v4 M14 14l2 24h16l2-24', 'M19 22h10 M19 27h10 M19 32h10'),
}
DEVICES = {
    'drive-harddisk': object_icon('M8 18h32v14H8z', 'M8 18h32v14H8z M12 25h10', 'M30 25h4'),
    'drive-removable-media': object_icon('M16 18h16v22H16z', 'M16 18h16v22H16z M19 10h10v8H19z M22 13v2 M26 13v2'),
}
for k in ('drive-harddisk-solidstate', 'drive-harddisk-usb'):
    DEVICES[k] = DEVICES['drive-harddisk']
DEVICES['drive-removable-media-usb'] = DEVICES['drive-removable-media']

# file type icon name -> its short code
CODES = {
    'text-x-generic': 'TXT', 'text-plain': 'TXT', 'text-markdown': 'MD', 'text-x-markdown': 'MD',
    'application-pdf': 'PDF', 'x-office-document': 'DOC', 'x-office-spreadsheet': 'XLS', 'x-office-presentation': 'PPT',
    'application-vnd.openxmlformats-officedocument.wordprocessingml.document': 'DOCX',
    'application-vnd.openxmlformats-officedocument.spreadsheetml.sheet': 'XLSX',
    'application-vnd.openxmlformats-officedocument.presentationml.presentation': 'PPTX',
    'application-vnd.oasis.opendocument.text': 'ODT', 'application-vnd.oasis.opendocument.spreadsheet': 'ODS',
    'image-x-generic': 'IMG', 'image-png': 'PNG', 'image-jpeg': 'JPG', 'image-svg+xml': 'SVG', 'image-gif': 'GIF', 'image-webp': 'WEBP',
    'audio-x-generic': 'SND', 'audio-mpeg': 'MP3', 'audio-flac': 'FLAC', 'audio-x-wav': 'WAV', 'audio-ogg': 'OGG',
    'video-x-generic': 'VID', 'video-mp4': 'MP4', 'video-x-matroska': 'MKV', 'video-webm': 'WEBM', 'video-quicktime': 'MOV',
    'package-x-generic': 'PKG', 'application-zip': 'ZIP', 'application-x-tar': 'TAR', 'application-x-compressed-tar': 'TGZ',
    'application-x-xz-compressed-tar': 'TXZ', 'application-x-7z-compressed': '7Z', 'application-x-rpm': 'RPM',
    'application-x-cd-image': 'ISO', 'application-x-executable': 'BIN', 'application-x-sharedlib': 'LIB',
    'text-x-script': 'SCR', 'application-x-shellscript': 'SH', 'text-x-python': 'PY', 'text-x-python3': 'PY',
    'application-javascript': 'JS', 'text-javascript': 'JS', 'text-html': 'HTML', 'text-css': 'CSS', 'application-json': 'JSON',
    'application-xml': 'XML', 'text-x-csrc': 'C', 'text-x-c++src': 'CPP', 'text-x-rust': 'RS', 'text-x-go': 'GO',
    'model-stl': 'STL', 'model-x.stl-binary': 'STL', 'model-x.stl-ascii': 'STL', 'model-obj': 'OBJ', 'model-gltf-binary': 'GLB',
    'font-x-generic': 'FNT', 'font-ttf': 'TTF', 'font-otf': 'OTF', 'application-x-font-ttf': 'TTF',
    'text-calendar': 'ICS', 'text-csv': 'CSV', 'application-x-desktop': 'APP',
}

INDEX = """[Icon Theme]
Name=Petrel
Comment=PETREL lit display icons (bureau-theme.sh v7)
Inherits=Adwaita,hicolor
Directories=scalable/apps,scalable/places,scalable/devices,scalable/mimetypes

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
"""

def discover(home):
    import glob, re
    dirs = ['/usr/share/applications', '/usr/local/share/applications', os.path.join(home, '.local/share/applications'),
            '/var/lib/flatpak/exports/share/applications', os.path.join(home, '.local/share/flatpak/exports/share/applications')]
    found, overrides = {}, []
    for d in dirs:
        for f in glob.glob(os.path.join(d, '*.desktop')):
            base = os.path.basename(f)[:-8]
            try:
                text = open(f, encoding='utf-8', errors='ignore').read()
            except OSError:
                continue
            icon = next((l.strip()[5:] for l in text.splitlines() if l.startswith('Icon=')), '')
            name = next((l.strip()[5:] for l in text.splitlines() if l.startswith('Name=')), '')
            for key, pat in DISCOVER.items():
                hit = re.search(pat, base) or (key in OWN_APPS and re.search(pat, name))
                if not hit:
                    continue
                if icon and '/' not in icon:
                    found.setdefault(key, set()).add(icon)
                elif key in OWN_APPS and 'X-Petrel-Icon=' not in text:
                    overrides.append((f, key))
    return found, overrides

def override_launcher(home, path, key):
    """Point one of your own launchers at our icon. The original is kept for --undo."""
    import shutil
    user_apps = os.path.join(home, '.local/share/applications')
    keep = os.path.join(home, '.local/share/petrel/launcher-originals')
    os.makedirs(user_apps, exist_ok=True)
    dest = os.path.join(user_apps, os.path.basename(path))
    if os.path.abspath(path) == os.path.abspath(dest):
        os.makedirs(keep, exist_ok=True)
        shutil.copy2(path, os.path.join(keep, os.path.basename(path)))
    lines, done = [], False
    for line in open(path, encoding='utf-8', errors='ignore').read().splitlines():
        if line.startswith('Icon=') and not done:
            line, done = 'Icon=' + OWN_APPS[key], True
        lines.append(line)
    if not done:
        i = next((n + 1 for n, l in enumerate(lines) if l.strip() == '[Desktop Entry]'), len(lines))
        lines.insert(i, 'Icon=' + OWN_APPS[key])
    i = next((n + 1 for n, l in enumerate(lines) if l.strip() == '[Desktop Entry]'), len(lines))
    lines.insert(i, 'X-Petrel-Icon=true')
    with open(dest, 'w', encoding='utf-8') as f:
        f.write('\n'.join(lines) + '\n')
    return dest

if __name__ == '__main__':
    out = sys.argv[1]
    apps = os.path.join(out, 'scalable', 'apps')
    os.makedirs(apps, exist_ok=True)
    home = os.path.expanduser('~')
    extra, overrides = discover(home)
    for key, names in NAMES.items():
        art = tile(G[key])
        for n in sorted(set(names) | extra.get(key, set())):
            with open(os.path.join(apps, n + '.svg'), 'w') as f:
                f.write(art)
    for sub, table in (('places', PLACES), ('devices', DEVICES), ('mimetypes', {k: sheet(v) for k, v in CODES.items()})):
        d = os.path.join(out, 'scalable', sub)
        os.makedirs(d, exist_ok=True)
        for n, svgtext in table.items():
            with open(os.path.join(d, n + '.svg'), 'w') as f:
                f.write(svgtext)
    with open(os.path.join(out, 'index.theme'), 'w') as f:
        f.write(INDEX)
    for path, key in overrides:
        try:
            dest = override_launcher(home, path, key)
            print(f'    {key} launcher now asks for the PETREL icon ({dest})')
        except OSError as e:
            print(f'    could not point the {key} launcher at its icon: {e}')
PY
  command -v gtk-update-icon-cache >/dev/null && gtk-update-icon-cache -f -t -q "$ICON_DIR" 2>/dev/null || true
  gsettings set org.gnome.desktop.interface icon-theme 'Petrel'
  update-desktop-database "$HOME/.local/share/applications" >/dev/null 2>&1 || true
  ok "Petrel lit display icons on: 87 apps (ArtCraft suite, Web, Tubecam and Relief Studio included), file types by their code, folders (anything else keeps its normal icon)"

  # cursors: dark glass with a lit amber edge, a gun-sight crosshair, a ring of lamps when busy
  if command -v rsvg-convert >/dev/null; then
    if [[ -d "$CURSOR_DIR" ]]; then remove_dir "$CURSOR_DIR"; fi
    if python3 - "$CURSOR_DIR" "$GOST_FAMILY" >/dev/null <<'PY'
"""PETREL cursors (bureau-theme.sh v7.4): an Xcursor theme in the console style - dark glass shapes
with a lit amber edge and a faint glow, the crosshair as a gun-sight reticle, "not allowed" in red,
the busy cursors as a ring of lamps that steps round, and a touch of turquoise on the helpers.
Drawn as SVG, rasterised with rsvg-convert, and written as Xcursor files with no other tools.
Usage: python3 cursors.py <theme-dir> [lettering family]"""
import os, struct, subprocess, sys, tempfile, zlib

OUT = sys.argv[1]
FONT = sys.argv[2] if len(sys.argv) > 2 else 'Petrel GOST'
SIZES = (24, 32, 48, 64)
AMB, HI, DARK, TUR, RED = '#E0A050', '#F0C070', '#0D0B09', '#55B3A8', '#D3523C'

DEFS = ('<defs><filter id="g" x="-30%" y="-30%" width="160%" height="160%">'
        '<feGaussianBlur in="SourceAlpha" stdDeviation="0.9" result="b"/>'
        '<feFlood flood-color="#E6A64C" flood-opacity="0.55"/><feComposite in2="b" operator="in" result="glow"/>'
        '<feMerge><feMergeNode in="glow"/><feMergeNode in="SourceGraphic"/></feMerge></filter></defs>')

def shape(d, fill=DARK, stroke=AMB, w=1.5, extra=''):
    return f'<path d="{d}" fill="{fill}" fill-opacity="0.92" stroke="{stroke}" stroke-width="{w}" stroke-linejoin="miter"/>{extra}'

def line(d, col=AMB, w=1.5):
    # a lit line with a dark outline under it, so it reads on light and dark backgrounds alike
    return (f'<path d="{d}" fill="none" stroke="{DARK}" stroke-width="{w + 2}" stroke-linecap="square" stroke-opacity="0.85"/>'
            f'<path d="{d}" fill="none" stroke="{col}" stroke-width="{w}" stroke-linecap="square"/>')

ARROW = 'M3 2 L3 24 L8.5 18.8 L12.2 27.5 L16 25.9 L12.4 17.3 L20 17.3 Z'
HAND = ('M11 3 H15 V12 H17.5 V11 H20.5 V12.5 H23.5 V13.5 H26.5 V22 L24.5 28.5 H12.5 L6 20.5 L8.2 18.3 L11 20.5 Z')
GRAB = 'M8 12 H11 V8 H14 V7 H17 V8 H20 V9 H23 V12 H25 V22 L23 28 H11 L7 21 Z M11 12 V17 M14 8 V16 M17 8 V16 M20 9 V16'
FIST = 'M8 14 H11 V12 H14 V11.5 H17 V12 H20 V12.5 H23 V14 H25 V22 L23 28 H11 L7 21 Z M11 14 V17 M14 12 V16 M17 12 V16 M20 12.5 V16'

def arrow(badge=''):
    return shape(ARROW) + badge

def badge_box(inner, col=TUR):
    return (f'<rect x="17.5" y="19.5" width="11" height="11" fill="{DARK}" stroke="{col}" stroke-width="1.3"/>' + inner)

def dbl(x1, y1, x2, y2):
    """A double-headed arrow from (x1,y1) to (x2,y2), as one filled shape."""
    import math
    dx, dy = x2 - x1, y2 - y1
    L = math.hypot(dx, dy); ux, uy = dx / L, dy / L; px, py = -uy, ux
    h, s, t = 5.0, 4.6, 1.3     # head length, head half-width, shaft half-width
    pts = [(x1, y1), (x1 + ux * h + px * s, y1 + uy * h + py * s), (x1 + ux * h + px * t, y1 + uy * h + py * t),
           (x2 - ux * h + px * t, y2 - uy * h + py * t), (x2 - ux * h + px * s, y2 - uy * h + py * s), (x2, y2),
           (x2 - ux * h - px * s, y2 - uy * h - py * s), (x2 - ux * h - px * t, y2 - uy * h - py * t),
           (x1 + ux * h - px * t, y1 + uy * h - py * t), (x1 + ux * h - px * s, y1 + uy * h - py * s)]
    return 'M' + ' L'.join(f'{x:.2f} {y:.2f}' for x, y in pts) + ' Z'

def ring(step, cx=16, cy=16, r=8.5, n=8, small=False):
    """A ring of n lamps; the lit one and a fading tail step round with each frame."""
    import math
    o = []
    for i in range(n):
        a = 2 * math.pi * i / n - math.pi / 2
        x, y = cx + r * math.cos(a), cy + r * math.sin(a)
        age = (step - i) % n
        col, op = (HI, 1.0) if age == 0 else (AMB, 0.65) if age == 1 else (AMB, 0.35) if age == 2 else ('#6E4A26', 0.9)
        s = 2.2 if small else 3.2
        o.append(f'<rect x="{x - s / 2:.2f}" y="{y - s / 2:.2f}" width="{s}" height="{s}" fill="{col}" fill-opacity="{op}" stroke="{DARK}" stroke-width="0.8"/>')
    return ''.join(o)

def text(x, y, s, col=TUR, size=9):
    return (f'<text x="{x}" y="{y}" font-family="{FONT}, sans-serif" font-size="{size}" fill="{col}" '
            f'stroke="{DARK}" stroke-width="0.6" paint-order="stroke" text-anchor="middle">{s}</text>')

RETICLE = (line('M16 3 V11 M16 21 V29 M3 16 H11 M21 16 H29', AMB, 1.3)
           + '<rect x="14.9" y="14.9" width="2.2" height="2.2" fill="#F0C070" stroke="#0D0B09" stroke-width="0.6"/>'
           + line('M6 9 V6 H9 M23 6 H26 V9 M26 23 V26 H23 M9 26 H6 V23', TUR, 1.1))

# name -> (svg body or list of frame bodies, hotspot x, y in the 32-unit grid)
C = {
    'default': (arrow(), 3, 2),
    'pointer': (shape(HAND), 13, 3),
    'text': (line('M12 5 H20 M12 27 H20 M16 5 V27', AMB, 1.6), 16, 16),
    'vertical-text': (line('M5 12 V20 M27 12 V20 M5 16 H27', AMB, 1.6), 16, 16),
    'crosshair': (RETICLE, 16, 16),
    'cell': (shape('M13 5 H19 V13 H27 V19 H19 V27 H13 V19 H5 V13 H13 Z'), 16, 16),
    'move': (shape('M16 2 L21 7.5 H17.5 V14.5 H24.5 V11 L30 16 L24.5 21 V17.5 H17.5 V24.5 H21 L16 30 L11 24.5 H14.5 V17.5 H7.5 V21 L2 16 L7.5 11 V14.5 H14.5 V7.5 H11 Z'), 16, 16),
    'not-allowed': (f'<circle cx="16" cy="16" r="9.5" fill="{DARK}" fill-opacity="0.85" stroke="{RED}" stroke-width="2.4"/>'
                    f'<path d="M9.3 22.7 L22.7 9.3" stroke="{RED}" stroke-width="2.4"/>', 16, 16),
    'help': (arrow(badge_box(text(23, 28.2, '?', TUR, 10.5))), 3, 2),
    'context-menu': (arrow(badge_box(f'<path d="M20 22.5 H26 M20 25 H26 M20 27.5 H26" stroke="{TUR}" stroke-width="1.1"/>')), 3, 2),
    'copy': (arrow(badge_box(f'<path d="M23 21.5 V28.5 M19.5 25 H26.5" stroke="{TUR}" stroke-width="1.6"/>')), 3, 2),
    'alias': (arrow(badge_box(f'<path d="M20.5 28 C20.5 24 22 22.5 26 22.5 M23.5 20.5 L26.2 22.5 L23.5 24.5" fill="none" stroke="{TUR}" stroke-width="1.3"/>')), 3, 2),
    'no-drop': (arrow(badge_box(f'<circle cx="23" cy="25" r="3.6" fill="none" stroke="{RED}" stroke-width="1.3"/><path d="M20.5 27.5 L25.5 22.5" stroke="{RED}" stroke-width="1.3"/>', RED)), 3, 2),
    'grab': (shape(GRAB), 16, 12),
    'grabbing': (shape(FIST), 16, 14),
    'zoom-in': (f'<circle cx="13" cy="13" r="8" fill="{DARK}" fill-opacity="0.85" stroke="{AMB}" stroke-width="1.6"/>'
                + line('M19 19 L27 27', AMB, 2.4) + f'<path d="M9 13 H17 M13 9 V17" stroke="{TUR}" stroke-width="1.6"/>', 13, 13),
    'zoom-out': (f'<circle cx="13" cy="13" r="8" fill="{DARK}" fill-opacity="0.85" stroke="{AMB}" stroke-width="1.6"/>'
                 + line('M19 19 L27 27', AMB, 2.4) + f'<path d="M9 13 H17" stroke="{TUR}" stroke-width="1.6"/>', 13, 13),
    'ns-resize': (shape(dbl(16, 3, 16, 29)), 16, 16),
    'ew-resize': (shape(dbl(3, 16, 29, 16)), 16, 16),
    'nesw-resize': (shape(dbl(26, 6, 6, 26)), 16, 16),
    'nwse-resize': (shape(dbl(6, 6, 26, 26)), 16, 16),
    'col-resize': (shape(dbl(3, 16, 29, 16)) + line('M16 6 V26', TUR, 1.4), 16, 16),
    'row-resize': (shape(dbl(16, 3, 16, 29)) + line('M6 16 H26', TUR, 1.4), 16, 16),
    'n-resize': (shape(dbl(16, 3, 16, 25)) + line('M8 3 H24', TUR, 1.4), 16, 3),
    's-resize': (shape(dbl(16, 7, 16, 29)) + line('M8 29 H24', TUR, 1.4), 16, 29),
    'w-resize': (shape(dbl(3, 16, 25, 16)) + line('M3 8 V24', TUR, 1.4), 3, 16),
    'e-resize': (shape(dbl(7, 16, 29, 16)) + line('M29 8 V24', TUR, 1.4), 29, 16),
    'nw-resize': (shape(dbl(4, 4, 23, 23)) + line('M4 12 V4 H12', TUR, 1.4), 4, 4),
    'ne-resize': (shape(dbl(28, 4, 9, 23)) + line('M20 4 H28 V12', TUR, 1.4), 28, 4),
    'sw-resize': (shape(dbl(4, 28, 23, 9)) + line('M4 20 V28 H12', TUR, 1.4), 4, 28),
    'se-resize': (shape(dbl(28, 28, 9, 9)) + line('M20 28 H28 V20', TUR, 1.4), 28, 28),
    'wait': ([ring(i) for i in range(8)], 16, 16),
    'progress': ([arrow(ring(i, 24, 24, 5.2, small=True)) for i in range(8)], 3, 2),
}
C['all-scroll'] = C['move']
C['dnd-move'] = C['default']
C['dnd-copy'] = C['copy']
C['dnd-link'] = C['alias']
C['dnd-none'] = C['no-drop']
C['dnd-ask'] = C['context-menu']

# other names programs ask for, pointing at one of ours
LINKS = {
    'default': ['left_ptr', 'arrow', 'top_left_arrow', 'left-arrow', 'x-cursor', 'X_cursor'],
    'pointer': ['hand', 'hand1', 'hand2', 'pointing_hand', 'e29285e634086352946a0e7090d73106', '9d800788f1b08800ae810202380a0822'],
    'text': ['xterm', 'ibeam'],
    'wait': ['watch'],
    'progress': ['left_ptr_watch', 'half-busy', '3ecb610c1bf2410f44200f48c40d3599', '08e8e1c95fe2fc01f976f1e063a24ccd', '00000000000000020006000e7e9ffc3f'],
    'crosshair': ['cross', 'tcross', 'cross_reverse', 'diamond_cross', 'target'],
    'cell': ['plus'],
    'move': ['fleur', 'size_all', '4498f0e0c1937ffe01fd06f973665830', '9081237383d90e509aa00f00170e968f'],
    'not-allowed': ['crossed_circle', 'circle', 'forbidden', '03b6e0fcb3499374a867c041f52298f0'],
    'help': ['question_arrow', 'whats_this', 'left_ptr_help', 'd9ce0ab605698f320427677b458ad60b', '5c6cd98b3f3ebcb1f9c7f1c204630408'],
    'copy': ['1081e37283d90000800003c07f3ef6bf', '6407b0e94181790501fd1e167b474872', 'b66166c04f8c3109214a4fbd64a50fc8'],
    'alias': ['link', 'dnd-link', '3085a0e285430894940527032f8b26df', '640fb0e74195791501fd1ed57b41487f', 'a2a266d0498c3104214a47bd64ab0fc8'],
    'grab': ['openhand', 'hand1', '5aca4d189052212118709018842178c0', '9141b49c8149039304290b508d208c40'],
    'grabbing': ['closedhand', 'dnd-move', '208530c400c041818281048008011002', 'fcf21c00b30f7e3f83fe0dfd12e71cff'],
    'ns-resize': ['size_ver', 'sb_v_double_arrow', 'v_double_arrow', 'n-s-resize', 'double_arrow', '00008160000006810000408080010102'],
    'ew-resize': ['size_hor', 'sb_h_double_arrow', 'h_double_arrow', 'e-w-resize', '028006030e0e7ebffc7f7070c0600140'],
    'nesw-resize': ['size_bdiag', 'fd_double_arrow', 'fcf1c3c7cd4491d801f1e1c78f100000'],
    'nwse-resize': ['size_fdiag', 'bd_double_arrow', 'c7088f0f3e6c8088236ef8e1e3e70000'],
    'col-resize': ['split_h', 'sb_h_double_arrow', '14fef782d02440884392942c11205230'],
    'row-resize': ['split_v', '2870a09082c103050810ffdffffe0204'],
    'n-resize': ['top_side'], 's-resize': ['bottom_side'], 'w-resize': ['left_side'], 'e-resize': ['right_side'],
    'nw-resize': ['top_left_corner', 'ul_angle'], 'ne-resize': ['top_right_corner', 'ur_angle'],
    'sw-resize': ['bottom_left_corner', 'll_angle'], 'se-resize': ['bottom_right_corner', 'lr_angle'],
    'context-menu': ['dnd-ask'], 'no-drop': ['dnd-no-drop', 'dnd-none'], 'zoom-in': ['zoom_in'], 'zoom-out': ['zoom_out'],
    'vertical-text': ['vertical_text'],
}

def png_rgba(path):
    """Reads an 8-bit RGBA PNG (what rsvg-convert writes) into rows of bytes, no libraries needed."""
    data = open(path, 'rb').read()
    pos, w, h, idat = 8, 0, 0, b''
    while pos < len(data):
        n, typ = struct.unpack('>I4s', data[pos:pos + 8])
        body = data[pos + 8:pos + 8 + n]
        if typ == b'IHDR':
            w, h, depth, ctype = struct.unpack('>IIBB', body[:10])
            assert depth == 8 and ctype == 6, 'expected 8-bit RGBA'
        elif typ == b'IDAT':
            idat += body
        pos += 12 + n
    raw, stride, rows, prev = zlib.decompress(idat), w * 4, [], bytearray(w * 4)
    for y in range(h):
        f = raw[y * (stride + 1)]
        line = bytearray(raw[y * (stride + 1) + 1:(y + 1) * (stride + 1)])
        for i in range(stride):
            a = line[i - 4] if i >= 4 else 0
            b = prev[i]
            c = prev[i - 4] if i >= 4 else 0
            if f == 1: line[i] = (line[i] + a) & 255
            elif f == 2: line[i] = (line[i] + b) & 255
            elif f == 3: line[i] = (line[i] + (a + b) // 2) & 255
            elif f == 4:
                p = a + b - c; pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                line[i] = (line[i] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
        rows.append(bytes(line))
        prev = line
    return w, h, rows

def raster(body, size, tmp):
    svg = os.path.join(tmp, 'c.svg'); png = os.path.join(tmp, 'c.png')
    open(svg, 'w').write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 32 32">'
                         f'{DEFS}<g filter="url(#g)">{body}</g></svg>')
    subprocess.run(['rsvg-convert', '-w', str(size), '-h', str(size), svg, '-o', png], check=True)
    w, h, rows = png_rgba(png)
    px = bytearray()
    for row in rows:
        for i in range(0, len(row), 4):
            r, g, b, a = row[i:i + 4]
            # Xcursor wants premultiplied ARGB, little-endian
            px += struct.pack('<I', (a << 24) | ((r * a // 255) << 16) | ((g * a // 255) << 8) | (b * a // 255))
    return w, h, bytes(px)

def xcursor(frames_by_size, hx, hy, delay=80):
    chunks = []
    for size, frames in frames_by_size:
        for w, h, px in frames:
            hdr = struct.pack('<9I', 36, 0xfffd0002, size, 1, w, h, min(w - 1, round(hx * size / 32)), min(h - 1, round(hy * size / 32)), delay)
            chunks.append((size, hdr + px))
    out = bytearray(struct.pack('<4sIII', b'Xcur', 16, 0x10000, len(chunks)))
    pos = 16 + 12 * len(chunks)
    for size, c in chunks:
        out += struct.pack('<III', 0xfffd0002, size, pos)
        pos += len(c)
    for _, c in chunks:
        out += c
    return bytes(out)

if __name__ == '__main__':
    cdir = os.path.join(OUT, 'cursors')
    os.makedirs(cdir, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        for name, (body, hx, hy) in C.items():
            frames = body if isinstance(body, list) else [body]
            data = xcursor([(s, [raster(f, s, tmp) for f in frames]) for s in SIZES], hx, hy)
            open(os.path.join(cdir, name), 'wb').write(data)
    for target, names in LINKS.items():
        for n in names:
            p = os.path.join(cdir, n)
            if not os.path.lexists(p):
                os.symlink(target, p)
    with open(os.path.join(OUT, 'index.theme'), 'w') as f:
        f.write('[Icon Theme]\nName=Petrel Cursors\nComment=PETREL console cursors (bureau-theme.sh v7.4)\nInherits=Adwaita\n')
    print(len(C))
PY
    then
      gsettings set org.gnome.desktop.interface cursor-theme 'Petrel-Cursors'
      ok "Petrel cursors on (new windows pick them up; everything does after logging back in)"
    else
      warn "Couldn't draw the cursors; keeping the standard ones."
    fi
  else
    warn "rsvg-convert is missing, so the cursors stay standard (install librsvg2-tools and re-run)"
  fi
else
  gsettings reset org.gnome.desktop.interface icon-theme
  gsettings reset org.gnome.desktop.interface cursor-theme
  if [[ -d "$CURSOR_DIR" ]]; then remove_dir "$CURSOR_DIR"; fi
fi

# ----------------------------------------------------------------------------- terminal
step "8. Terminal colors and prompt"
mkdir -p "$DATA/org.gnome.Ptyxis/palettes"
cat > "$DATA/org.gnome.Ptyxis/palettes/bureau.palette" <<'PAL'
[Palette]
Name=Bureau

[Light]
Background=#0D0B09
Foreground=#D9934A
Color0=#0D0B09
Color1=#C24A36
Color2=#4FA89E
Color3=#D9A845
Color4=#5B76C9
Color5=#B0688A
Color6=#55B3A8
Color7=#CDBFA8
Color8=#6E4A26
Color9=#E0705A
Color10=#7CC4BA
Color11=#E6B65C
Color12=#8098E0
Color13=#D08AAA
Color14=#86CFC6
Color15=#E6DCC8

[Dark]
Background=#0D0B09
Foreground=#D9934A
Color0=#0D0B09
Color1=#C24A36
Color2=#4FA89E
Color3=#D9A845
Color4=#5B76C9
Color5=#B0688A
Color6=#55B3A8
Color7=#CDBFA8
Color8=#6E4A26
Color9=#E0705A
Color10=#7CC4BA
Color11=#E6B65C
Color12=#8098E0
Color13=#D08AAA
Color14=#86CFC6
Color15=#E6DCC8
PAL
uuid="$(gsettings get org.gnome.Ptyxis default-profile-uuid 2>/dev/null | tr -d "'" || true)"
if [[ -n "$uuid" ]] && gsettings set "org.gnome.Ptyxis.Profile:/org/gnome/Ptyxis/Profiles/$uuid/" palette-id 'bureau' 2>/dev/null; then
  gsettings set "org.gnome.Ptyxis.Profile:/org/gnome/Ptyxis/Profiles/$uuid/" opacity 1.0 2>/dev/null || true
  gsettings set org.gnome.Ptyxis use-system-font true 2>/dev/null || true
  ok "Terminal: warm black, soft orange text, $MONO_FAMILY (open a new window to see it)"
else
  warn "Couldn't set the terminal palette automatically: in Terminal, open Preferences and pick 'Bureau'."
fi

mkdir -p "$HOME/.bashrc.d"
cat > "$HOME/.bashrc.d/petrel-prompt.sh" <<'SH'
# bureau-theme.sh v7 - PETREL terminal prompt. Delete this file to get the default prompt back.
#
#   [12:11:46]─[~/projects/site] (main) ✕ 1 ▶
#
# Time, folder, Git branch (when inside a repository) and the last command's error code
# (only when it failed). Colours come from the terminal palette.
[[ $- == *i* ]] || return 0

__petrel_prompt() {
  local status=$?
  local reset='\[\e[0m\]' dim='\[\e[90m\]' time='\[\e[1;33m\]' path='\[\e[36m\]' branch='\[\e[33m\]' red='\[\e[1;31m\]' fg='\[\e[39m\]'
  __petrel_branch=""
  if command -v git >/dev/null 2>&1; then
    __petrel_branch="$(git symbolic-ref --short HEAD 2>/dev/null || git rev-parse --short HEAD 2>/dev/null)"
  fi
  # The branch name is referenced, not pasted in, so odd branch names can't run commands.
  local line="${dim}[${time}\t${dim}]─[${path}\w${dim}]${reset}"
  if [[ -n "$__petrel_branch" ]]; then line+=" ${branch}(\${__petrel_branch})${reset}"; fi
  if (( status != 0 )); then line+=" ${red}✕ ${status}${reset}"; fi
  PS1="\[\e]0;\w\a\]${line} ${fg}▶${reset} "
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
ok "Prompt: [time]─[folder] (branch) ✕ error ▶ ; block cursor (open a new terminal to see it)"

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
rm -f -- "$WALL_DIR"/goya-*.jpg "$WALL_DIR"/petrel-day.* "$WALL_DIR"/petrel-night.* "$WALL_DIR"/petrel-login.*
rm -f -- "$WALL_DIR/painting.jpg" "$WALL_DIR/petrel-desktop.svg" "$WALL_DIR/petrel-lock.svg"
# Caravaggio, "David with the Head of Goliath" (c. 1607, Kunsthistorisches Museum, Vienna; public domain)
base64 -d > "$WALL_DIR/painting-wide.jpg" <<'B64'
/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAQDAwQDAwQEBAQFBQQFBwsHBwYGBw4KCggLEA4RERAO
EA8SFBoWEhMYEw8QFh8XGBsbHR0dERYgIh8cIhocHRz/2wBDAQUFBQcGBw0HBw0cEhASHBwcHBwc
HBwcHBwcHBwcHBwcHBwcHBwcHBwcHBwcHBwcHBwcHBwcHBwcHBwcHBwcHBz/wAARCAXVB4ADASIA
AhEBAxEB/8QAHwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUFBAQA
AAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkKFhcYGRolJicoKSo0NTY3
ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWm
p6ipqrKztLW2t7i5usLDxMXGx8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEA
AwEBAQEBAQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAECAxEEBSEx
BhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRomJygpKjU2Nzg5OkNERUZHSElK
U1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOEhYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3
uLm6wsPExcbHyMnK0tPU1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oADAMBAAIRAxEAPwD5EtLh
ra4EqJG3BAEihhyMZx685HvVZjgkKOh9aeWIIIFCRDOTgkckdBWBVxrgvhcnZ25p2Ts2g4Oe/NKU
A7UzPNOyC5IigDJG4/WlHLBlLBs8KBmmF8AZ6HinrLg+nuOtLlHzA0TSMQ5OfQdBSlRGABtI/Ok8
xRuzzk4xn9aaxPrRYLiE4yVXkU7LKM9PX1qJn/dkd+uah3nB96oksCRiPamtMxyOtRA8YpMgj296
AHGT0pd7cZpmCAGKnH0pVBOCTigGhQ2OO/tT9xAANQs2DkUgJOM8e9AyzHIBgkHcDnOfb0+tIrNz
ljTGbEQIJDOe/PApgYYbcCzHoQcY+tAFpGJ7g0huGjPIB9jVdejEjNTxxxOw6ghWZifYHFILjvNB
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
B64
# Fill the screen's width; crop top and bottom, a little more from the bottom so David's head stays in
read -r SW SH < <(python3 -c "import glob,re
for f in sorted(glob.glob('/sys/class/drm/*/modes')):
    m=re.match(r'(\d+)x(\d+)', open(f).readline() or '')
    if m: print(m.group(1), m.group(2)); break
else: print(1920, 1080)")
python3 - "$WALL_DIR/petrel-desktop.svg" "$SW" "$SH" <<'PY'
import sys
out, W, H = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
pw, ph = 1920, 1493
k = max(W / pw, H / ph)
w, h = pw * k, ph * k
x, y = (W - w) / 2, -(h - H) * 0.41
open(out, "w").write(f'''<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="{W}" height="{H}" viewBox="0 0 {W} {H}">
<image xlink:href="painting-wide.jpg" x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}"/>
<radialGradient id="vig" cx="{W/2:.0f}" cy="{H*0.48:.0f}" r="{W*0.65:.0f}" gradientUnits="userSpaceOnUse"><stop offset="0.45" stop-color="#000" stop-opacity="0.05"/><stop offset="1" stop-color="#000" stop-opacity="0.55"/></radialGradient>
<rect width="{W}" height="{H}" fill="url(#vig)"/><rect width="{W}" height="{H}" fill="#0D0B09" opacity="0.14"/></svg>''')
open(out.replace("desktop", "lock"), "w").write(open(out).read().replace('opacity="0.14"', 'opacity="0.5"'))
PY
PIC="$WALL_DIR/painting-wide.jpg"
if command -v rsvg-convert >/dev/null && ( cd "$WALL_DIR" && rsvg-convert petrel-desktop.svg -o petrel-desktop.png && rsvg-convert petrel-lock.svg -o petrel-lock.png ); then
  PIC="$WALL_DIR/petrel-desktop.png"
else
  warn "rsvg-convert is missing, so the wallpaper is the plain painting (install librsvg2-tools and re-run)"
  cp -f -- "$PIC" "$WALL_DIR/petrel-lock.png" 2>/dev/null || true
fi
gsettings set org.gnome.desktop.background picture-uri "file://$PIC"
gsettings set org.gnome.desktop.background picture-uri-dark "file://$PIC"
gsettings set org.gnome.desktop.background picture-options 'zoom'
gsettings set org.gnome.desktop.background primary-color '#000000'
ok "Wallpaper: Caravaggio's \"David with the Head of Goliath\", full width, a little darkened (${SW}×${SH})"

# ----------------------------------------------------------------------------- VS Code
step "10. VS Code themes"
if command -v code >/dev/null; then
  BUILD="$(mktemp -d)"
  mkdir -p "$BUILD/extension/themes"
  cat > "$BUILD/extension/package.json" <<'JSON'
{
  "name": "bureau-theme", "displayName": "Bureau", "publisher": "kell", "version": "6.0.0",
  "description": "Bureau color theme (PETREL v7: warm black, soft orange, amber, turquoise, red)",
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
day = dict(view="#0D0B09", fg="#D9934A", muted="#6E4A26", sel="#1F3A37", line="#14100C", accent="#C99A48", onaccent="#0D0B09",
           border="#2E2215", side="#0F0D0A", bar="#0D0B09", barfg="#C98A45", barmuted="#6E4A26",
           green="#55B3A8", amber="#E6B65C", blue="#8098E0", teal="#55B3A8",
           ansi=dict(Black="#0D0B09", Red="#C24A36", Green="#4FA89E", Yellow="#D9A845", Blue="#5B76C9", Magenta="#B0688A",
                     Cyan="#55B3A8", White="#CDBFA8", BrightBlack="#6E4A26", BrightRed="#E0705A", BrightGreen="#7CC4BA",
                     BrightYellow="#E6B65C", BrightBlue="#8098E0", BrightMagenta="#D08AAA", BrightCyan="#86CFC6", BrightWhite="#E6DCC8"))
night = day
json.dump(theme("Bureau Day", "light", day), open(os.path.join(out, "bureau-day.json"), "w"), indent=1)
json.dump(theme("Bureau Night", "dark", night), open(os.path.join(out, "bureau-night.json"), "w"), indent=1)

# ---- Petrel Files: file and folder icons for the explorer
base = os.path.join(os.path.dirname(out), "fileicons")
os.makedirs(os.path.join(base, "icons"), exist_ok=True)
def page(code_col, mark=""):
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 16 16">'
            '<path d="M3 1.5H10L13 4.5V14.5H3Z" fill="#000" stroke="#C98A45" stroke-width="1"/>'
            f'<path d="M10 1.5V4.5H13" fill="none" stroke="#C98A45" stroke-width="1"/>{mark}</svg>')
def mk(d, c="#E6B65C"):
    return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="1"/>'
ICON = {
    "folder": '<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 16 16"><path d="M1.5 3.5H6L7.2 5H14.5V13.5H1.5Z" fill="none" stroke="#C98A45" stroke-width="1"/></svg>',
    "folderOpen": '<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 16 16"><path d="M1.5 3.5H6L7.2 5H13V7M1.5 13.5L3 7H15L13.5 13.5Z" fill="none" stroke="#E6B65C" stroke-width="1"/></svg>',
    "file": page(""),
    "code": page("", mk("M6 6L4.8 7.8L6 9.6M10 6L11.2 7.8L10 9.6")),
    "web": page("", mk("M6 6L4.8 7.8L6 9.6M10 6L11.2 7.8L10 9.6") + mk("M8.6 5.6L7.4 10", "#55B3A8")),
    "style": page("", mk("M5.2 6.2H10.8V9.4H5.2Z", "#55B3A8")),
    "data": page("", mk("M6.5 5.6Q5.6 5.6 5.6 6.5V7Q5.6 7.6 5 7.6Q5.6 7.6 5.6 8.2V8.8Q5.6 9.8 6.5 9.8M9.5 5.6Q10.4 5.6 10.4 6.5V7Q10.4 7.6 11 7.6Q10.4 7.6 10.4 8.2V8.8Q10.4 9.8 9.5 9.8")),
    "doc": page("", mk("M5 6H11M5 7.8H11M5 9.6H9", "#C98A45")),
    "image": page("", mk("M4.8 10.2L6.8 7.6L8.2 9L9.2 8L11.2 10.2", "#E6B65C")),
    "shell": page("", mk("M5 6.4L6.6 7.8L5 9.2M7.4 9.6H10.4")),
    "py": page("", mk("M6 6L4.8 7.8L6 9.6M10 6L11.2 7.8L10 9.6", "#55B3A8")),
    "font": page("", mk("M5.6 10L8 5.4L10.4 10M6.6 8.4H9.4")),
    "archive": page("", mk("M5 6.6L8 5.2L11 6.6V9.2L8 10.6L5 9.2ZM5 6.6L8 8L11 6.6M8 8V10.6")),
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
    <Identity Language="en-US" Id="bureau-theme" Version="6.0.0" Publisher="kell"/>
    <DisplayName>Bureau</DisplayName>
    <Description xml:space="preserve">Bureau color theme (PETREL display)</Description>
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
    ok "Installed the Bureau theme and the 'Petrel Files' icons"
    SETTINGS="$CONF/Code/User/settings.json"
    if python3 - "$SETTINGS" "$MONO_FAMILY" <<'PY'
import json, os, sys
f, mono = sys.argv[1], sys.argv[2]
data = {}
if os.path.exists(f):
    try:
        data = json.load(open(f))
    except Exception:
        sys.exit(1)
data.update({"window.autoDetectColorScheme": True,
             "workbench.preferredLightColorTheme": "Bureau Night",
             "workbench.preferredDarkColorTheme": "Bureau Night",
             "workbench.iconTheme": "petrel-files",
             "editor.cursorStyle": "block",
             "terminal.integrated.cursorStyle": "block",
             "terminal.integrated.fontFamily": f"'{mono}', 'IBM Plex Mono', monospace",
             "editor.fontFamily": f"'{mono}', 'IBM Plex Mono', monospace"})
os.makedirs(os.path.dirname(f), exist_ok=True)
json.dump(data, open(f, "w"), indent=2)
PY
    then
      ok "VS Code: warm black and soft orange theme, $MONO_FAMILY, Petrel file icons and a block cursor"
    else
      warn "Your VS Code settings file has comments, so it was left alone. In VS Code settings, turn on"
      warn "'Auto Detect Color Scheme' and pick Bureau Night as both the light and dark theme,"
      warn "and choose 'Petrel Files' under File Icon Theme."
    fi
  else
    warn "VS Code didn't accept the theme package; skipped."
  fi
  rm -r -- "${BUILD:?}"
else
  ok "VS Code not installed - skipped"
fi

# ----------------------------------------------------------------------------- check-up
step "11. Check-up"
mkdir -p "$HOME/.local/bin"
cat > "$HOME/.local/bin/petrel-doctor" <<'SH'
#!/usr/bin/env bash
# PETREL check-up (bureau-theme.sh v7.1): what GNOME makes of the theme's parts.
# Run it any time something is missing and send the output along.
echo "GNOME Shell: $(gnome-shell --version 2>/dev/null || echo '?') · session: ${XDG_SESSION_TYPE:-?}"
echo "User extensions switched off: $(gsettings get org.gnome.shell disable-user-extensions 2>/dev/null)"
echo "Enabled list: $(gsettings get org.gnome.shell enabled-extensions 2>/dev/null)"
for u in petrel-instruments@kell.local petrel-lock@kell.local user-theme@gnome-shell-extensions.gcampax.github.com; do
  st="$(gnome-extensions info "$u" 2>/dev/null | sed -n 's/^ *State: *//p' | head -n1)"
  printf '  %-58s %s\n' "$u" "${st:-not loaded yet - log out and back in}"
done
echo "Recent GNOME Shell messages about it:"
{ journalctl --user -b --no-pager -o cat 2>/dev/null; journalctl -b --no-pager -o cat _COMM=gnome-shell 2>/dev/null; } \
  | grep -iE "petrel|kell\.local" | awk '!seen[$0]++' | tail -n 25
echo "Last GNOME Shell crash, if any:"
if command -v coredumpctl >/dev/null; then
  crash="$(coredumpctl --no-pager -1 info /usr/bin/gnome-shell 2>/dev/null | grep -E "Timestamp|Signal|^ +#[0-9]+ .*(st_|clutter_|cogl_|meta_|gjs|cairo|libst|libmutter)" | head -n 25)"
  if [[ -n "$crash" ]]; then echo "$crash"; else echo "  none recorded"; fi
fi
SH
chmod +x "$HOME/.local/bin/petrel-doctor"
if command -v gnome-extensions >/dev/null; then
  STATE="$(gnome-extensions info "$INSTR_UUID" 2>/dev/null | sed -n 's/^ *State: *//p' | head -n1 || true)"
  case "$STATE" in
    ACTIVE|ENABLED) ok "Top bar instruments are running (log out and back in to load this version's code)" ;;
    ERROR|OUT_OF_DATE) warn "GNOME reports the top bar instruments as $STATE. Log out and back in; if the bar is still bare, run petrel-doctor and send the output." ;;
    "") ok "Top bar instruments installed; GNOME loads them when you log out and back in" ;;
    *) ok "Top bar instruments installed ($STATE); log out and back in to load them" ;;
  esac
fi
ok "petrel-doctor installed: run it if anything is missing after logging back in"

# ----------------------------------------------------------------------------- done
step "Done"
echo "    1. Log out and back in, so GNOME loads the top bar instruments, clock and lock screen."
echo "    2. Run bureau-login-boot.sh (v7) for the console boot, disk-unlock and login screens."
echo "    3. Run bureau-firefox.sh (v7), with Firefox closed, for Firefox and its start page."
echo "    Display emulation off and on: Super+Shift+D, or the emblem at the top left."
echo "    Undo everything: bash $(basename "$0") --undo"
