#!/usr/bin/env bash
# =============================================================================
#  bureau-login-boot.sh  (v7.4, PETREL)  -  boot screen, disk unlock, pre-login clock screen and login screen
#
#  BOOT    A plain text-mode start-up on an equipment console: in slanted fixed-width GOST on
#          warm black, the checks type out line by line (firmware, processor, memory, graphics,
#          storage, system, services, display - read from this laptop when you run the script)
#          and are marked OK as boot progress passes them. Then the last lines draw the
#          two-bird emblem in ASCII, and PETREL-4 READY with a blinking cursor.
#  OFF     At shutdown and restart: a short power-down checklist (session closed, services
#          stopped, storage synced, volume locked, power off), then the picture collapses to a
#          bright line and a dot that fades, like an old tube set switching off.
#  UNLOCK  The disk key is asked for in a framed STORAGE ACCESS panel under the log: volume,
#          state LOCKED, ENTER KEY TO DECRYPT and a field of asterisks with the cursor. When
#          the key is taken it reads UNLOCKED / KEY ACCEPTED for a moment, then the log carries on.
#          NOTE: the ROG logo that flashes for a second or two at power-on is drawn by
#          ASUS's firmware, before Linux exists. It can't be changed safely, so this
#          leaves it alone. Everything after it is ours.
#  LOGIN   The clock screen before the user list and the login screen itself, as an operator
#          terminal: a thin frame round the screen with bracketed corners, PETREL-4 OPERATOR
#          TERMINAL and the host along the top, a status line at the bottom, and the user list
#          and password field in framed panels. GOST lettering, no logo, no picture.
#          Run bureau-theme.sh (v7) first: this reuses its lettering.
#
#  Usage:  bash bureau-login-boot.sh              everything
#          bash bureau-login-boot.sh --no-boot    skip the boot screen
#          bash bureau-login-boot.sh --no-login   skip the login screen
#          bash bureau-login-boot.sh --undo       put all three back to Fedora's defaults
#
#  GNOME updates replace the login-screen styling file; the login screen then simply
#  goes back to Fedora's look. Re-run this script after a GNOME update to bring it back.
#
#  If the login screen ever fails to appear: press Ctrl+Alt+F3, sign in on the text
#  screen, and run:  bash bureau-login-boot.sh --undo   (then: sudo reboot)
# =============================================================================
set -Eeuo pipefail

MODE=install; DO_BOOT=1; DO_LOGIN=1
for a in "$@"; do
  case "$a" in
    --undo) MODE=undo ;; --no-boot) DO_BOOT=0 ;; --no-login) DO_LOGIN=0 ;;
    -h|--help) sed -n '2,/^# ====/p' "$0"; exit 0 ;;
    *) echo "Unknown option: $a (try --help)"; exit 1 ;;
  esac
done

c_step=$'\e[1;36m'; c_ok=$'\e[32m'; c_warn=$'\e[33m'; c_bad=$'\e[31m'; c_off=$'\e[0m'
step() { echo; echo "${c_step}==> $*${c_off}"; }
ok()   { echo "    ${c_ok}[ok]${c_off} $*"; }
warn() { echo "    ${c_warn}[!]${c_off}  $*"; }
bad()  { echo "    ${c_bad}[X]${c_off}  $*"; }
trap 'bad "Stopped at line $LINENO: $BASH_COMMAND"' ERR

[[ $EUID -ne 0 ]] || { bad "Run as your normal user, not with sudo. It asks for your password."; exit 1; }
[[ -n "${HOME:-}" && -d "$HOME" ]] || { bad "HOME is not set."; exit 1; }

PLY_DIR="/usr/share/plymouth/themes/bureau"
SHELL_RES="/usr/share/gnome-shell/gnome-shell-theme.gresource"
SHELL_RES_BACKUP="/usr/share/gnome-shell/gnome-shell-theme.gresource.pre-bureau"
GDM_DCONF="/etc/dconf/db/gdm.d/90-bureau"
GDM_ASSETS="/usr/local/share/bureau"
SYS_FONTS="/usr/local/share/fonts/opengost"
GDM_EXT="/usr/share/gnome-shell/extensions/petrel-lock@kell.local"
GDM_CONSOLE="/usr/share/gnome-shell/extensions/petrel-console@kell.local"
SYS_CURSORS="/usr/share/icons/Petrel-Cursors"
THEMES="$HOME/.themes"
START_MARK="/* BUREAU-LOGIN-START */"
END_MARK="/* BUREAU-LOGIN-END */"

WORK="$(mktemp -d)"
cleanup() { if [[ -n "${WORK:-}" && "$WORK" == /tmp/* && -d "$WORK" ]]; then rm -r -- "$WORK"; fi; }
trap cleanup EXIT

sudo -v

# ----------------------------------------------------------------------------- shared helpers
# Rebuild GNOME Shell's theme bundle with our login-screen block added (or, with
# "strip", removed). Every original file is kept; the result is checked before it's installed.
rebuild_shell_resource() {   # rebuild_shell_resource add|strip
  local action="$1" src="$SHELL_RES"
  if [[ ! -f "$src" ]]; then warn "GNOME Shell theme file not found ($src); login screen colors skipped."; return 0; fi
  command -v glib-compile-resources >/dev/null || sudo dnf install -y glib2-devel >/dev/null
  local ex="$WORK/res" ; mkdir -p "$ex"
  local -a files=()
  mapfile -t files < <(gresource list "$src")
  (( ${#files[@]} )) || { bad "Couldn't read $src - nothing changed."; return 1; }
  local f
  for f in "${files[@]}"; do
    mkdir -p "$ex$(dirname "$f")"
    gresource extract "$src" "$f" > "$ex$f"
  done
  local theme_dir="$ex/org/gnome/shell/theme"
  [[ -d "$theme_dir" ]] || { bad "Unexpected layout inside $src - nothing changed."; return 1; }

  # Keep a pristine copy the first time (and after any GNOME update replaced the file)
  if ! grep -qF "$START_MARK" "$theme_dir"/*.css 2>/dev/null; then
    sudo cp -- "$src" "$SHELL_RES_BACKUP"
  fi

  local css
  for css in "$theme_dir"/gnome-shell-dark.css "$theme_dir"/gnome-shell-light.css "$theme_dir"/gnome-shell.css; do
    [[ -f "$css" ]] || continue
    # remove any earlier Bureau block
    python3 - "$css" "$START_MARK" "$END_MARK" <<'PY'
import sys, re
p, a, b = sys.argv[1:4]
s = open(p, encoding="utf-8").read()
s = re.sub(re.escape("\n" + a) + r".*?" + re.escape(b) + r"\n?", "", s, flags=re.S)
open(p, "w", encoding="utf-8").write(s)
PY
    if [[ "$action" == add ]]; then
      cat >> "$css" <<CSS

$START_MARK
stage { font-family: "$GOST_FAMILY", "IBM Plex Sans", sans-serif; }
/* the login screens: an operator console on warm black (the frame and status lines come from the
   petrel-console extension; this styles GNOME's own parts to match) */
#lockDialogGroup { background-color: #0D0B09; background-image: none; }
.login-dialog { background-color: transparent; color: #D9934A; }
.login-dialog-user-list-view, .login-dialog-prompt-layout {
  background-color: #0F0C09; border: 1px solid #3A2A18; border-top: 3px solid #6E4A26; border-radius: 0; box-shadow: none;
}
.login-dialog-user-list-view { padding: 8px 4px; }
.login-dialog-prompt-layout { padding: 18px 22px 20px; }
.login-dialog-user-list-item {
  background-color: transparent; border: none; border-radius: 0; box-shadow: none; color: #B07A40; padding: 8px 16px;
}
.login-dialog-user-list-item:hover, .login-dialog-user-list-item:focus { background-color: rgba(217, 147, 74, 0.08); color: #E6B65C; }
.login-dialog-user-list:expanded .login-dialog-user-list-item:selected, .login-dialog-user-list-item:selected {
  background-color: rgba(230, 182, 92, 0.06); box-shadow: inset 3px 0 #E6B65C; color: #E6B65C;
}
.login-dialog .user-widget-label, .login-dialog-username, .user-widget-label { color: #E6B65C; text-transform: uppercase; letter-spacing: 1px; }
.login-dialog .user-icon, .unlock-dialog .user-icon { border-radius: 0; border: 1px solid #4A3320; }
.login-dialog-prompt-entry, .login-dialog StPasswordEntry {
  background-color: #0B0907; border: 1px solid #4A3320; border-radius: 0; box-shadow: none; padding: 6px 10px;
  color: #E6B65C; caret-color: #E6B65C; selection-background-color: #6E4A26; font-family: "$MONO_FAMILY", monospace;
}
.login-dialog-prompt-entry:focus, .login-dialog StPasswordEntry:focus { border-color: #55B3A8; }
.login-dialog-prompt-label { color: #8A6234; text-transform: uppercase; letter-spacing: 1px; font-size: 10pt; }
.login-dialog .button, .login-dialog .modal-dialog-button, .login-dialog-button {
  background-color: transparent; border: 1px solid #3A2A18; border-radius: 0; box-shadow: none; color: #B07A40; text-transform: uppercase; letter-spacing: 1px;
}
.login-dialog .button:hover, .login-dialog-button:hover, .login-dialog .button:focus, .login-dialog-button:focus { background-color: rgba(217, 147, 74, 0.10); color: #E6B65C; }
.login-dialog .button.default, .login-dialog .button:default, .login-dialog-button.default { color: #E6B65C; border-color: #6E4A26; }
.login-dialog-message, .login-dialog-message-warning { color: #EE9A86; text-transform: uppercase; }
.login-dialog-message-hint { color: #8A6234; text-transform: uppercase; }
.login-dialog-not-listed-label, .login-dialog-not-listed-button { color: #6E4A26; text-transform: uppercase; letter-spacing: 1px; }
.login-dialog-banner { color: #B07A40; }
#panel { background-color: #0D0B09; border-bottom: 1px solid #2A1E12; }
#panel .panel-button { color: #C98A45; }
#panel .clock { color: #E6B65C; font-family: "$MONO_FAMILY", monospace; font-weight: normal; }
.popup-menu-content, .quick-settings { background-color: #0F0C09; border: 1px solid #4A3320; border-radius: 0; }
.popup-menu-item { border-radius: 0; }
.quick-toggle { border-radius: 0; }
.quick-toggle:checked { background-color: rgba(230, 182, 92, 0.16); color: #E6B65C; }
/* the clock screen before the user list: just the time, the date and the hint */
.unlock-dialog-clock { background-color: transparent; border: none; padding: 0; }
.unlock-dialog-clock-time { font-family: "$MONO_FAMILY", monospace; font-weight: normal; color: #E6B65C; }
.unlock-dialog-clock-date { color: #55B3A8; text-transform: uppercase; letter-spacing: 1px; }
.unlock-dialog-clock-hint { color: #6E4A26; text-transform: uppercase; letter-spacing: 1px; }
$END_MARK
CSS
    fi
  done
  local -a newfiles=("${files[@]}")
  if [[ "$action" == add ]]; then
    cp -- "$WORK/bureau-login.png" "$theme_dir/bureau-login.png"
    cp -- "$WORK/petrel-emblem.svg" "$theme_dir/petrel-emblem.svg"
    for g in bureau-login.png petrel-emblem.svg; do
      if ! printf '%s\n' "${files[@]}" | grep -qx "/org/gnome/shell/theme/$g"; then
        newfiles+=("/org/gnome/shell/theme/$g")
      fi
    done
  else
    local -a keep=()
    for f in "${newfiles[@]}"; do [[ "$f" == */bureau-login.png || "$f" == */petrel-emblem.svg ]] || keep+=("$f"); done
    newfiles=("${keep[@]}")
  fi

  # Build the resource description and compile it
  {
    echo '<?xml version="1.0" encoding="UTF-8"?>'
    echo '<gresources><gresource prefix="/">'
    for f in "${newfiles[@]}"; do printf '  <file>%s</file>\n' "${f#/}"; done
    echo '</gresource></gresources>'
  } > "$WORK/res.xml"
  glib-compile-resources --sourcedir="$ex" --target="$WORK/new.gresource" "$WORK/res.xml"

  # Check: every original file (minus ours when stripping) is present in the new bundle
  local -a check=()
  mapfile -t check < <(gresource list "$WORK/new.gresource")
  for f in "${newfiles[@]}"; do
    printf '%s\n' "${check[@]}" | grep -qxF -- "$f" || { bad "Rebuilt bundle is missing $f - nothing changed."; return 1; }
  done
  sudo install -m 0644 "$WORK/new.gresource" "$src"
  sudo restorecon "$src" 2>/dev/null || true
  return 0
}

ensure_tools() {
  local -a need=()
  command -v rsvg-convert >/dev/null || need+=(librsvg2-tools)
  command -v gresource >/dev/null || need+=(glib2)
  command -v glib-compile-resources >/dev/null || need+=(glib2-devel)
  (( DO_BOOT )) && { rpm -q plymouth-plugin-script &>/dev/null || need+=(plymouth-plugin-script); }
  (( DO_BOOT )) && { command -v plymouth-set-default-theme >/dev/null || need+=(plymouth-scripts); }
  rpm -q ibm-plex-mono-fonts &>/dev/null || need+=(ibm-plex-mono-fonts)
  rpm -q ibm-plex-sans-fonts &>/dev/null || need+=(ibm-plex-sans-fonts)
  if (( ${#need[@]} )); then sudo dnf install -y --skip-unavailable "${need[@]}" >/dev/null; fi
}

# ============================================================================= undo
if [[ "$MODE" == undo ]]; then
  step "Restoring Fedora's boot, login and lock screens"
  if command -v plymouth-set-default-theme >/dev/null && [[ "$(plymouth-set-default-theme 2>/dev/null)" == bureau ]]; then
    echo "    Rebuilding the boot image with Fedora's splash (about a minute)..."
    sudo plymouth-set-default-theme -R bgrt >/dev/null 2>&1 || sudo plymouth-set-default-theme -R spinner >/dev/null
    ok "Boot screen back to Fedora's"
  fi
  if [[ -d "$PLY_DIR" ]]; then sudo rm -r -- "${PLY_DIR:?}"; fi
  if [[ -f "$SHELL_RES" ]] && gresource extract "$SHELL_RES" /org/gnome/shell/theme/gnome-shell-dark.css 2>/dev/null | grep -qF "$START_MARK"; then
    rebuild_shell_resource strip && ok "Login screen back to Fedora's"
  fi
  if [[ -f "$GDM_DCONF" ]]; then sudo rm -f -- "$GDM_DCONF"; sudo dconf update; fi
  if [[ -d "$GDM_ASSETS" ]]; then sudo rm -r -- "${GDM_ASSETS:?}"; fi
  if [[ -d "$GDM_EXT" ]]; then sudo rm -r -- "${GDM_EXT:?}"; fi
  if [[ -d "$GDM_CONSOLE" ]]; then sudo rm -r -- "${GDM_CONSOLE:?}"; fi
  if [[ -d "$SYS_CURSORS" ]]; then sudo rm -r -- "${SYS_CURSORS:?}"; fi
  if [[ -d "$SYS_FONTS" ]]; then sudo rm -r -- "${SYS_FONTS:?}"; sudo fc-cache -f >/dev/null 2>&1 || true; fi
  for t in Bureau-Day Bureau-Night; do
    f="$THEMES/$t/gnome-shell/gnome-shell.css"
    if [[ -f "$f" ]]; then sed -i '/@import url("lockscreen.css");/d' "$f"; fi
    rm -f -- "$THEMES/$t/gnome-shell/lockscreen.css"
  done
  ok "Done. Reboot to see the default boot and login screens."
  exit 0
fi

# ============================================================================= install
step "1. Tools"
ensure_tools
command -v rsvg-convert >/dev/null || { bad "rsvg-convert is needed to draw the images. Install librsvg2-tools and re-run."; exit 1; }
fc-cache -f >/dev/null 2>&1 || true
FAMILIES="$(fc-list : family | tr ',' '\n' | sed 's/:.*//; s/^ *//')"
if grep -qx "Petrel GOST" <<<"$FAMILIES"; then GOST_FAMILY="Petrel GOST"
else GOST_FAMILY="$(grep -i '^OpenGost Type B' <<<"$FAMILIES" | sort | head -n1 || true)"; fi
if [[ -z "$GOST_FAMILY" ]]; then GOST_FAMILY="IBM Plex Sans"; warn "GOST lettering not found (run bureau-theme.sh first); using IBM Plex Sans"; fi
MONO_FAMILY="Petrel GOST Mono"
if ! fc-list : family | grep -q "Petrel GOST Mono"; then MONO_FAMILY="IBM Plex Mono"; warn "Fixed-width GOST not found (run bureau-theme.sh first); using IBM Plex Mono"; fi
ok "Ready (lettering: $GOST_FAMILY, $MONO_FAMILY)"

render() { rsvg-convert "$@"; }   # render <svg> -w N -o out.png  (wrapper keeps calls readable)

if (( DO_BOOT )); then
  step "2. Boot screen (replaces Fedora's splash after power-on)"
  A="$WORK/ply"; mkdir -p "$A"
  # the emblem as ASCII art, typed out as the last lines
  cat > "$A/emblem.txt" <<'ART'
               /_-----_\    /_-----_\
             /____      \\//      ____\
             \\ ||#@\\        //@#|| //
              |  \--/\\\    ///\--/  |
              |¯-\\    ||   |    //-¯|
                   \\   |  |   //
   /\\              ||  |  |  ||              //\
 //| \¯-|            |  |  |  |            |-¯/ |\\
 | ||   |\          |   |  |   |          /|   || |
||  |\   \\\      ///   ||/|   \\\      ///    |  ||
 |   \\    \\----/     //||\\     \----¯/    //   ||
 |\   \\\            /// /\ \\\            ///   //
  \\     \\_________-___/  \___-_________//     //
  //    ///¯¯    ¯¯\\\ \\\/// ///¯¯    ¯¯\\\    \\
 |    ///            \\\ || ///             \\    |
||   //    //----\\    \\||//    //-----\    \\   ||
||  |    //       \\\    ||     //       \\    |  ||
 | ||   ||          |    ||    |          ||   || |
  \||/--+            |   ||   |            +--\ |/
   \/                |   ||   |                \/
                     |   ||   |
                    ||   ||   ||
                   //    ||    \\
                  //    |  |    \\
              |-¯/     //   \     \¯-|
              |      //      \\      |
             /____-//          \\-____\
             \\\_      ///\\\      _///
                ¯¯---¯¯      ¯¯---¯¯
ART
  # What this machine is, read now, for the start-up log (re-run after big hardware or Fedora changes)
  M_MODEL="$(tr -d '\n' 2>/dev/null < /sys/class/dmi/id/product_name | sed 's/_.*//' || true)"
  M_BIOS="$(tr -d '\n' 2>/dev/null < /sys/class/dmi/id/bios_version || true)"
  M_CPU="$(LC_ALL=C lscpu 2>/dev/null | sed -n 's/^Model name: *//p' | head -n1 | sed 's/([^)]*)//g; s/ CPU//; s/@.*//; s/  */ /g; s/ *$//' || true)"
  M_THREADS="$(nproc 2>/dev/null || echo '')"
  M_CORES="$(LC_ALL=C lscpu 2>/dev/null | sed -n 's/^Core(s) per socket: *//p' | head -n1 || true)"
  M_MEM="$(awk '/^MemTotal:/ {printf "%d", $2/1024}' /proc/meminfo 2>/dev/null || true)"
  M_GPU="$(LC_ALL=C lspci 2>/dev/null | grep -Ei 'vga|3d controller' | sed -E 's/.*\[([^]]+)\].*/\1/; s/.*: //' | sed -E 's/ (Mobile|Corporation|Integrated Graphics Controller)//g' | head -n2 | paste -sd'|' - || true)"
  ROOT_DISK="$(lsblk -no PKNAME "$(findmnt -no SOURCE / 2>/dev/null | sed 's/\[.*//')" 2>/dev/null | tail -n1 || true)"
  M_DISK="$(lsblk -dno SIZE,MODEL "/dev/${ROOT_DISK:-nvme0n1}" 2>/dev/null | head -n1 | sed 's/  */ /g' || true)"
  M_CRYPT=0
  if lsblk -no TYPE 2>/dev/null | grep -q crypt; then M_CRYPT=1; fi
  M_OS="$(. /etc/os-release 2>/dev/null; echo "${NAME:-Linux} ${VERSION_ID:-}")"
  M_RES="$(python3 -c "import glob,re
for f in sorted(glob.glob('/sys/class/drm/*/modes')):
    m=re.match(r'(\d+)x(\d+)', open(f).readline() or '')
    if m: print(m.group(1)+'x'+m.group(2)); break
else: print('')")"
  export M_MODEL M_BIOS M_CPU M_THREADS M_CORES M_MEM M_GPU M_DISK M_CRYPT M_OS M_RES

  MONO_FILE="$(fc-match -f '%{file}' "$MONO_FAMILY" 2>/dev/null || true)"
  python3 - "$A" "$MONO_FAMILY" "$MONO_FILE" <<'PY'
import html, os, sys
d, mono = sys.argv[1], sys.argv[2]
mono_file = sys.argv[3] if len(sys.argv) > 3 else ""
FONT = f"{mono}, Petrel GOST Mono, IBM Plex Mono, monospace"
INK, SOFT, DIM, RULE, PLATE = "#D9934A", "#B07A40", "#6E4A26", "#3A2A18", "#2A1E12"
HI, TUR, REDT, BG = "#E6B65C", "#55B3A8", "#EE9A86", "#0D0B09"
SIZE, LH = 17, 24                    # type size and line height (px)
BASE = 18                            # baseline inside a line
adv = 0.602                          # character width as a share of the size; measured below when possible
try:
    from fontTools.ttLib import TTFont
    f = TTFont(mono_file)
    adv = f["hmtx"][f.getBestCmap()[ord("0")]][0] / f["head"].unitsPerEm
except Exception:
    pass
CW = SIZE * adv
e = os.environ.get
def up(s): return (s or "").upper().strip()
def svg(name, w, h, body):
    open(os.path.join(d, name + ".svg"), "w").write(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w:.0f}" height="{h:.0f}" viewBox="0 0 {w:.0f} {h:.0f}">{body}</svg>')
def t(x, y, s, col, size=SIZE):
    return (f'<text x="{x:.2f}" y="{y}" font-family="{FONT}" font-size="{size}" fill="{col}" '
            f'xml:space="preserve">{html.escape(s)}</text>')
def r(x, y, w, h, fill):
    return f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" fill="{fill}"/>'

# what the machine is
gpus = [g.strip() for g in (e("M_GPU") or "").split("|") if g.strip()]
mem = e("M_MEM") or ""
cores, threads = e("M_CORES") or "", e("M_THREADS") or ""
crypt = e("M_CRYPT") == "1"
ENTRIES = [
    ("FIRMWARE", " · ".join(x for x in [up(e("M_MODEL")), ("BIOS " + up(e("M_BIOS"))) if e("M_BIOS") else ""] if x) or "PRESENT"),
    ("PROCESSOR", up(e("M_CPU")) + (f" · {cores} CORES / {threads} THREADS" if cores and threads else "")),
    ("MEMORY", f"{mem} MB" if mem else "PRESENT"),
    ("GRAPHICS", up(" · ".join(gpus)) or "PRESENT"),
    ("STORAGE", (up(e("M_DISK")) or "DISK") + (" · ENCRYPTED" if crypt else "")),
    ("SYSTEM", up(e("M_OS")) or "LINUX"),
    ("SERVICES", "SYSTEMD"),
    ("DISPLAY", up(e("M_RES")) or "PRESENT"),
]
COLS = 66                             # label 11 + value + dots, then the status
for i, (en, val) in enumerate(ENTRIES):
    val = val[:COLS - 16]
    body = f"{en:<11}{val} "
    body = body + "." * max(3, COLS - len(body))
    svg(f"entry{i}", (COLS + 1) * CW, LH, t(0, BASE, body[:11], INK) + t(11 * CW, BASE, body[11:], SOFT))
svg("ok", 4 * CW, LH, t(CW, BASE, "OK", TUR))
svg("header", (COLS + 4) * CW, LH * 2, t(0, BASE, "PETREL-4 GENERAL-PURPOSE COMPUTER", HI)
    + t((COLS + 3) * CW, BASE, "CONSOLE 01", DIM).replace("<text ", '<text text-anchor="end" ')
    + r(0, LH + 6, (COLS + 3) * CW, 1, DIM))
# the emblem, row by row
ART = open(os.path.join(d, "emblem.txt"), encoding="utf-8").read().rstrip("\n").split("\n")
AW = max(len(row) for row in ART) * CW
for i, row in enumerate(ART):
    parts = []
    for j, ch in enumerate(row):
        if ch != " ":
            col = HI if ch == "@" else "#C98A45"
            parts.append(t(j * CW, BASE, ch, col))
    svg(f"art{i:02d}", AW + 2 * CW, LH, "".join(parts))
svg("ready", 16 * CW, LH, t(0, BASE, "PETREL-4 READY", HI))
svg("cursor", CW, LH, r(0, 4, CW * 0.9, SIZE, HI))
svg("mask", 4, 4, r(0, 0, 4, 4, BG))

# the disk-unlock panel: a framed console box under the log
KW = 48                               # width in characters
KH = 7 * LH
kw = KW * CW
disk = (up(e("M_DISK")) or "SYSTEM DISK")[:KW - 22]
box = [r(0, 0, kw, KH, BG),
       f'<rect x="0.5" y="0.5" width="{kw - 1:.1f}" height="{KH - 1}" fill="none" stroke="{RULE}" stroke-width="1"/>',
       r(0, 0, kw, LH + 4, PLATE), r(0, 0, 3, LH + 4, HI),
       t(1.5 * CW, BASE + 1, "STORAGE ACCESS", HI),
       t(kw - 1.5 * CW, BASE + 1, "UNIT 01", DIM).replace("<text ", '<text text-anchor="end" '),
       t(2 * CW, LH * 1.5 + BASE, "VOLUME", INK), t(12 * CW, LH * 1.5 + BASE, f"{disk} · LUKS", SOFT),
       t(2 * CW, LH * 2.5 + BASE, "STATE", INK), t(12 * CW, LH * 2.5 + BASE, "LOCKED", REDT),
       t(2 * CW, LH * 4 + BASE, "ENTER KEY TO DECRYPT", INK),
       t(2 * CW, LH * 5 + BASE, "KEY", INK), t(9 * CW, LH * 5 + BASE, ">", HI)]
for (x, y, sx, sy) in ((0, 0, 1, 1), (kw, 0, -1, 1), (0, KH, 1, -1), (kw, KH, -1, -1)):
    box.append(f'<path d="M{x + sx * 12:.1f} {y + sy * 0.75:.1f} H{x + sx * 0.75:.1f} V{y + sy * 12:.1f}" fill="none" stroke="{HI}" stroke-width="1.5"/>')
svg("keybox", kw, KH, "".join(box))
svg("keystate", 14 * CW, LH, r(0, 0, 14 * CW, LH, BG) + t(0, BASE, "UNLOCKED", TUR))
svg("keymsg", 30 * CW, LH, r(0, 0, 30 * CW, LH, BG) + t(0, BASE, "KEY ACCEPTED", TUR))
svg("star", CW, LH, t(0, BASE, "*", HI))
# the power-down sequence (shutdown and restart): a short checklist, then the picture collapses
# to a line and a dot, like an old tube display being switched off
SD = [("SESSION", "CLOSED"), ("SERVICES", "STOPPED"), ("STORAGE", "SYNCED")] + ([("VOLUME", "LOCKED")] if crypt else [])
SDC = 44
for i, (en, st) in enumerate(SD):
    body = f"{en:<11}"
    body = body + "." * (SDC - len(body) - 1) + " "
    svg(f"sd{i}", (SDC + 1) * CW, LH, t(0, BASE, body[:11], INK) + t(11 * CW, BASE, body[11:], SOFT))
    svg(f"sds{i}", (len(st) + 2) * CW, LH, t(0, BASE, st, TUR))
for mode, en, st in (("off", "POWER", "OFF"), ("rb", "RESTART", "NOW")):
    body = f"{en:<11}" + "." * (SDC - 12) + " "
    svg(f"sdlast_{mode}", (SDC + 1) * CW, LH, t(0, BASE, body[:11], INK) + t(11 * CW, BASE, body[11:], SOFT))
    svg(f"sdlasts_{mode}", (len(st) + 2) * CW, LH, t(0, BASE, st, HI))
for mode, title in (("off", "PETREL-4 POWER-DOWN SEQUENCE"), ("rb", "PETREL-4 RESTART SEQUENCE")):
    svg(f"sdhead_{mode}", (SDC + 8) * CW, LH * 2, t(0, BASE, title, HI) + r(0, LH + 6, (SDC + 7) * CW, 1, DIM))
# the beam: a soft bright bar (scaled at run time) and the last dot
svg("beam", 64, 32, '<defs><linearGradient id="v" x1="0" y1="0" x2="0" y2="1">'
    '<stop offset="0" stop-color="#F4C878" stop-opacity="0"/><stop offset="0.5" stop-color="#FFF1D0" stop-opacity="1"/>'
    '<stop offset="1" stop-color="#F4C878" stop-opacity="0"/></linearGradient></defs><rect width="64" height="32" fill="url(#v)"/>')
svg("dot", 40, 40, '<defs><radialGradient id="g"><stop offset="0" stop-color="#FFF6E0"/><stop offset="0.25" stop-color="#F4C878" stop-opacity="0.9"/>'
    '<stop offset="1" stop-color="#E6A64C" stop-opacity="0"/></radialGradient></defs><circle cx="20" cy="20" r="20" fill="url(#g)"/>')
open(os.path.join(d, "layout.txt"), "w").write(f"{len(ENTRIES)} {len(ART)} {CW:.3f} {LH} {AW:.1f} {KW} {len(SD)}\n")
PY
  for f in "$A"/*.svg; do render "$f" -o "${f%.svg}.png"; done
  rm -f -- "${A:?}"/*.svg "$A/emblem.txt"
  read -r N_ENTRIES N_ART CHAR_W LINE_H ART_W KEY_COLS N_SD < "$A/layout.txt"
  rm -f -- "$A/layout.txt"

  cat > "$A/bureau.script" <<PLY
# PETREL boot screen (bureau-login-boot.sh v7.4): a plain text-mode start-up on a console. Checks type
# out line by line and are marked OK as boot progress passes them; the disk key is asked for in a
# framed panel; then the emblem draws itself in ASCII. At shutdown and restart it runs a short
# power-down checklist instead, and the picture collapses to a line and a dot like an old tube set.
Window.SetBackgroundTopColor(0.051, 0.043, 0.035);
Window.SetBackgroundBottomColor(0.051, 0.043, 0.035);
n_entries = $N_ENTRIES;
n_art = $N_ART;
char_w = $CHAR_W;
line_h = $LINE_H;
art_w = $ART_W;
key_cols = $KEY_COLS;
n_sd = $N_SD;
PLY
  cat >> "$A/bureau.script" <<'PLY'
W = Window.GetWidth();
H = Window.GetHeight();
X0 = Window.GetX();
Y0 = Window.GetY();
# the log in the left half, the emblem in the right
left = X0 + Math.Int(W * 0.06);
top = Y0 + Math.Int(H * 0.08);
art_x = X0 + Math.Int(W * 0.62) - Math.Int(art_w / 2);
art_y = Y0 + Math.Int((H - n_art * line_h) / 2);

speed = 3.2;            # characters typed per refresh (50 a second); the emblem types faster
mask_image = Image("mask.png");
ok_image = Image("ok.png");
cursor = Sprite(Image("cursor.png"));
cursor.SetZ(20);
cursor.SetOpacity(0);

fun make_line(name, x, y)
  {
    local.img = Image(name);
    local.l.w = local.img.GetWidth();
    local.l.h = local.img.GetHeight();
    local.l.sprite = Sprite(local.img);
    local.l.sprite.SetPosition(x, y, 1);
    local.l.sprite.SetOpacity(0);
    # a cover over the part not yet typed; it shrinks as typing moves right
    local.l.mask = Sprite(mask_image.Scale(local.l.w, local.l.h));
    local.l.mask.SetPosition(x, y, 10);
    local.l.mask.SetOpacity(0);
    local.l.x = x;
    local.l.y = y;
    return local.l;
  }

# every line in the order it types: header, checks, emblem rows, ready
n = 0;
lines[n] = make_line("header.png", left, top);
n = n + 1;
i = 0;
while (i < n_entries)
  {
    lines[n] = make_line("entry" + i + ".png", left, top + (2 + i) * line_h);
    n = n + 1;
    i = i + 1;
  }
first_art = n;
i = 0;
while (i < n_art)
  {
    if (i < 10) { name = "art0" + i + ".png"; } else { name = "art" + i + ".png"; }
    lines[n] = make_line(name, art_x, art_y + i * line_h);
    n = n + 1;
    i = i + 1;
  }
ready_index = n;
lines[n] = make_line("ready.png", left, top + (2 + n_entries + 1) * line_h);
n = n + 1;

# OK marks after each check, shown once boot progress passes it
ok_at[0] = 0.0; ok_at[1] = 0.02; ok_at[2] = 0.04; ok_at[3] = 0.08; ok_at[4] = 0.15; ok_at[5] = 0.35; ok_at[6] = 0.6; ok_at[7] = 0.9;
i = 0;
while (i < n_entries)
  {
    ok[i] = Sprite(ok_image);
    ok[i].SetPosition(left + lines[i + 1].w, top + (2 + i) * line_h, 2);
    ok[i].SetOpacity(0);
    i = i + 1;
  }

# the disk-unlock panel under the log
key_x = left;
key_y = top + (2 + n_entries + 3) * line_h;
keybox = Sprite(Image("keybox.png"));
keybox.SetPosition(key_x, key_y, 30);
keybox.SetOpacity(0);
keystate = Sprite(Image("keystate.png"));
keystate.SetPosition(key_x + 12 * char_w, key_y + Math.Int(line_h * 2.5), 31);
keystate.SetOpacity(0);
keymsg = Sprite(Image("keymsg.png"));
keymsg.SetPosition(key_x + 2 * char_w, key_y + 4 * line_h, 31);
keymsg.SetOpacity(0);
star_image = Image("star.png");
max_stars = key_cols - 14;
i = 0;
while (i < max_stars)
  {
    star[i] = Sprite(star_image);
    star[i].SetPosition(key_x + (11 + i) * char_w, key_y + 5 * line_h, 32);
    star[i].SetOpacity(0);
    i = i + 1;
  }
asking = 0;       # 1 while the disk key is being asked for: the log waits
bullets = 0;
accepted = -1;    # tick when the key was taken, to fade the panel a moment later

current = 0;      # the line being typed
typed = 0;        # pixels of it shown
progress = 0;
ticks = 0;

fun hide_keybox()
  {
    keybox.SetOpacity(0);
    keystate.SetOpacity(0);
    keymsg.SetOpacity(0);
    i = 0;
    while (i < max_stars) { star[i].SetOpacity(0); i = i + 1; }
  }

# ---------------------------------------------------------------- power-down (shutdown, restart)
mode = Plymouth.GetMode();
powering_down = 0;
if (mode == "shutdown" || mode == "reboot") { powering_down = 1; }
if (mode == "reboot") { sdm = "rb"; } else { sdm = "off"; }
if (powering_down == 1)
  {
    sd_top = Y0 + Math.Int(H * 0.38);
    sd_left = X0 + Math.Int(W * 0.5) - Math.Int(22 * char_w);
    sdn = 0;
    sdl[sdn] = make_line("sdhead_" + sdm + ".png", sd_left, sd_top);
    sdn = sdn + 1;
    i = 0;
    while (i <= n_sd)
      {
        if (i < n_sd) { nm = "sd" + i + ".png"; st = "sds" + i + ".png"; } else { nm = "sdlast_" + sdm + ".png"; st = "sdlasts_" + sdm + ".png"; }
        sdl[sdn] = make_line(nm, sd_left, sd_top + (2 + i) * line_h);
        sdst[sdn] = Sprite(Image(st));
        sdst[sdn].SetPosition(sd_left + sdl[sdn].w, sd_top + (2 + i) * line_h, 2);
        sdst[sdn].SetOpacity(0);
        sddone[sdn] = -1;
        sdn = sdn + 1;
        i = i + 1;
      }
    beam_image = Image("beam.png");
    beam = Sprite();
    beam.SetZ(50);
    dot = Sprite(Image("dot.png"));
    dot.SetZ(51);
    dot.SetOpacity(0);
    dot.SetPosition(X0 + Math.Int(W / 2) - 20, Y0 + Math.Int(H / 2) - 20, 51);
    sdc = 0;          # line being typed
    sdt = 0;          # pixels of it shown
    collapse = -1;    # tick the collapse began
  }

fun power_down_refresh()
  {
    # type the checklist quickly; each status lights a moment after its line
    if (sdc < sdn)
      {
        l = sdl[sdc];
        if (sdt == 0) { l.sprite.SetOpacity(1); l.mask.SetOpacity(1); }
        sdt = sdt + 5 * char_w;
        if (sdt >= l.w)
          {
            l.mask.SetOpacity(0);
            sddone[sdc] = ticks;
            sdc = sdc + 1;
            sdt = 0;
          }
        else
          {
            l.mask.SetImage(mask_image.Scale(l.w - sdt, l.h));
            l.mask.SetX(l.x + sdt);
            cursor.SetPosition(l.x + sdt, l.y, 20);
          }
      }
    i = 1;
    while (i < sdn)
      {
        if (sddone[i] >= 0 && ticks - sddone[i] > 8 && collapse < 0) { sdst[i].SetOpacity(1); }
        i = i + 1;
      }
    if (Math.Int(ticks / 25) % 2 == 0 && collapse < 0) { cursor.SetOpacity(1); } else { cursor.SetOpacity(0); }
    if (collapse < 0 && sdc >= sdn && ticks - sddone[sdn - 1] > 30) { collapse = ticks; }
    if (collapse >= 0) { collapse_step(ticks - collapse); }
  }

# the collapse: the text fades as a bright band squeezes to a line, the line to a dot, the dot fades
fun collapse_step(k)
  {
    cx = X0 + Math.Int(W / 2);
    cy = Y0 + Math.Int(H / 2);
    if (k <= 18)
      {
        f = k / 18;
        i = 0;
        while (i < sdn)
          {
            sdl[i].sprite.SetOpacity(1 - f);
            if (i > 0) { if (sddone[i] >= 0) { sdst[i].SetOpacity(1 - f); } }
            i = i + 1;
          }
        bh = Math.Int(H * 0.6 * (1 - f) + 4);
        beam.SetImage(beam_image.Scale(W, bh));
        beam.SetPosition(X0, cy - Math.Int(bh / 2), 50);
        beam.SetOpacity(0.35 + 0.65 * f);
      }
    else if (k <= 34)
      {
        f = (k - 18) / 16;
        bw = Math.Int(W * (1 - f) + 8);
        beam.SetImage(beam_image.Scale(bw, 4));
        beam.SetPosition(cx - Math.Int(bw / 2), cy - 2, 50);
        if (k > 28) { dot.SetOpacity((k - 28) / 6); }
      }
    else if (k <= 80)
      {
        beam.SetOpacity(0);
        dot.SetOpacity(1 - (k - 34) / 46);
      }
    else
      {
        dot.SetOpacity(0);
      }
  }

fun refresh_callback()
  {
    ticks = ticks + 1;
    if (powering_down == 1)
      {
        power_down_refresh();
      }
    else
      {
        boot_refresh();
      }
  }

fun boot_refresh()
  {
    if (current < n && asking == 0)
      {
        l = lines[current];
        # emblem rows type faster than the log
        if (current >= first_art && current < ready_index) { step = 12; } else { step = speed; }
        if (typed == 0)
          {
            l.sprite.SetOpacity(1);
            l.mask.SetOpacity(1);
          }
        typed = typed + step * char_w;
        if (typed >= l.w)
          {
            l.mask.SetOpacity(0);
            current = current + 1;
            typed = 0;
          }
        else
          {
            l.mask.SetImage(mask_image.Scale(l.w - typed, l.h));
            l.mask.SetX(l.x + typed);
            cursor.SetPosition(l.x + typed, l.y, 20);
          }
      }
    # OK marks
    i = 0;
    while (i < n_entries)
      {
        if (current > i + 1 && progress >= ok_at[i]) { ok[i].SetOpacity(1); }
        i = i + 1;
      }
    # the key panel fades a second after the key is taken
    if (accepted >= 0 && ticks - accepted > 50)
      {
        hide_keybox();
        accepted = -1;
      }
    # the cursor blinks in the key field, where typing is, or after READY
    if (asking == 1)
      {
        if (bullets < max_stars) { b = bullets; } else { b = max_stars; }
        cursor.SetPosition(key_x + (11 + b) * char_w, key_y + 5 * line_h, 33);
      }
    else if (current >= n)
      {
        r = lines[ready_index];
        cursor.SetPosition(r.x + r.w + 4, r.y, 20);
      }
    if (Math.Int(ticks / 25) % 2 == 0) { cursor.SetOpacity(1); } else { cursor.SetOpacity(0); }
  }
Plymouth.SetRefreshFunction(refresh_callback);

fun progress_callback(duration, p)
  {
    progress = p;
  }
Plymouth.SetBootProgressFunction(progress_callback);

fun password_callback(prompt_text, bullet_count)
  {
    asking = 1;
    accepted = -1;
    bullets = bullet_count;
    keybox.SetOpacity(1);
    keystate.SetOpacity(0);
    keymsg.SetOpacity(0);
    i = 0;
    while (i < max_stars)
      {
        if (i < bullet_count) { star[i].SetOpacity(1); } else { star[i].SetOpacity(0); }
        i = i + 1;
      }
  }
Plymouth.SetDisplayPasswordFunction(password_callback);

fun normal_callback()
  {
    if (asking == 1)
      {
        # the key was taken: show it, then let the log carry on
        keystate.SetOpacity(1);
        keymsg.SetOpacity(1);
        accepted = ticks;
      }
    else
      {
        hide_keybox();
      }
    asking = 0;
  }
Plymouth.SetDisplayNormalFunction(normal_callback);
PLY

  cat > "$A/bureau.plymouth" <<PLY
[Plymouth Theme]
Name=Bureau
Description=PETREL console boot screen
ModuleName=script

[script]
ImageDir=$PLY_DIR
ScriptFile=$PLY_DIR/bureau.script
PLY

  sudo mkdir -p "$PLY_DIR"
  sudo find "$PLY_DIR" -maxdepth 1 -name '*.png' -delete
  sudo install -m 0644 "$A"/*.png "$A/bureau.script" "$A/bureau.plymouth" "$PLY_DIR/"
  sudo restorecon -R "$PLY_DIR" 2>/dev/null || true
  echo "    Rebuilding the boot image with the new splash (about a minute)..."
  sudo plymouth-set-default-theme -R bureau >/dev/null
  [[ "$(plymouth-set-default-theme)" == bureau ]] && ok "Boot screen installed - you'll see it on the next restart" || warn "Boot screen didn't switch; check: plymouth-set-default-theme"
fi

if (( DO_LOGIN )); then
  step "3. Login screen"
  # GOST lettering (and the fixed-width GOST) for the login screen: it can't see fonts in your home folder
  if [[ -d "$HOME/.local/share/fonts/opengost" ]]; then
    sudo mkdir -p "$SYS_FONTS"
    sudo cp -- "$HOME"/.local/share/fonts/opengost/* "$SYS_FONTS/"
    sudo chmod 0644 "$SYS_FONTS"/*
    sudo restorecon -R "$SYS_FONTS" 2>/dev/null || true
    sudo fc-cache -f "$SYS_FONTS" >/dev/null 2>&1 || true
    ok "GOST lettering available to the login screen"
  else
    warn "Run bureau-theme.sh (v7) first for the GOST lettering on the login screen; using IBM Plex for now."
  fi
  # The login screens are plain text on warm black now: no picture
  RES="$(python3 -c "import glob,re
for f in glob.glob('/sys/class/drm/*/modes'):
    m=re.match(r'(\d+)x', open(f).readline())
    if m: print(m.group(1)); break
else: print(1920)")"
  printf '<svg xmlns="http://www.w3.org/2000/svg" width="1920" height="1080"><rect width="1920" height="1080" fill="#0D0B09"/></svg>' > "$WORK/bureau-login.svg"
  render "$WORK/bureau-login.svg" -w "$RES" -o "$WORK/bureau-login.png"
  cat > "$WORK/petrel-emblem.svg" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" width="64" height="71" viewBox="144.0 113.5 711.8 791.0"><path fill="#C98A45" fill-rule="evenodd" d="M320.50 852.00 L319.75 852.75 L320.50 853.75Z M654.00 786.50 L655.00 787.75 L655.00 786.50Z M346.00 786.50 L344.75 786.50 L344.75 788.25Z M660.75 861.00 L645.00 861.50 L632.50 860.50 L614.75 857.50 L602.75 854.25 L590.50 849.75 L576.00 842.50 L565.25 835.50 L554.25 826.50 L545.75 818.00 L536.25 806.50 L527.50 793.25 L519.50 778.00 L513.75 764.50 L508.00 747.50 L504.00 732.50 L500.00 711.50 L496.25 731.00 L492.00 747.00 L487.75 760.00 L480.75 777.00 L473.00 792.00 L465.50 803.75 L456.25 815.50 L445.50 826.50 L434.50 835.50 L422.00 843.50 L409.25 849.75 L396.25 854.50 L385.00 857.50 L367.25 860.50 L354.75 861.50 L339.25 861.00 L345.50 866.25 L352.75 871.25 L360.00 875.50 L369.00 879.75 L379.25 883.50 L386.50 885.50 L397.00 887.50 L407.50 888.50 L416.25 888.50 L430.00 887.00 L443.75 883.75 L457.75 878.50 L468.25 873.00 L479.00 865.75 L486.25 859.75 L496.00 849.50 L498.25 847.75 L501.50 847.75 L502.50 848.25 L513.50 859.75 L520.75 865.75 L530.25 872.25 L542.00 878.50 L549.25 881.50 L559.50 884.75 L569.75 887.00 L579.75 888.25 L592.25 888.50 L602.75 887.50 L613.25 885.50 L624.25 882.25 L634.75 878.00 L642.00 874.25 L650.75 868.75Z M803.00 648.50 L803.75 649.25 L805.00 648.50Z M194.75 648.50 L195.50 649.25 L196.75 648.50Z M737.50 623.00 L737.50 624.25 L738.50 624.25Z M655.50 475.50 L644.00 475.75 L629.75 477.25 L614.75 480.50 L600.25 485.25 L589.75 489.75 L575.25 497.75 L563.75 505.75 L552.50 515.25 L541.75 526.50 L531.75 539.50 L525.75 549.00 L519.00 562.25 L512.75 579.00 L509.50 591.50 L507.25 605.00 L506.25 618.00 L506.50 645.50 L508.00 672.75 L510.50 696.50 L514.50 720.25 L518.50 737.25 L525.25 758.50 L532.00 774.50 L540.25 789.50 L550.75 804.25 L555.50 809.75 L562.25 816.50 L573.00 825.25 L585.75 833.25 L600.00 839.75 L611.50 843.50 L630.75 847.50 L647.75 849.00 L665.00 848.00 L658.75 838.50 L654.50 830.00 L652.00 823.75 L648.25 810.00 L647.00 800.50 L646.75 794.00 L637.75 792.25 L629.75 790.00 L622.50 787.25 L614.25 783.25 L602.75 775.75 L592.75 766.75 L584.25 756.75 L576.75 745.00 L572.00 735.50 L569.00 728.25 L565.75 718.75 L563.00 708.50 L559.75 691.00 L557.75 667.75 L557.75 647.25 L559.50 625.50 L562.00 611.00 L566.75 594.75 L570.75 585.00 L574.25 578.00 L580.75 567.50 L589.75 556.50 L600.75 546.50 L607.25 542.00 L613.00 538.75 L623.25 534.25 L631.75 531.75 L644.75 529.75 L661.00 529.75 L669.25 530.75 L677.25 532.50 L689.50 536.75 L702.00 543.25 L713.50 551.75 L725.00 563.50 L732.75 574.50 L737.25 583.00 L740.25 590.00 L744.00 602.75 L745.75 616.00 L760.50 617.50 L768.25 619.25 L776.00 621.75 L789.00 627.75 L799.25 634.50 L799.75 628.75 L799.75 615.75 L798.25 601.00 L795.00 585.25 L790.00 569.75 L782.50 553.25 L776.75 543.50 L767.25 530.25 L757.50 519.25 L749.50 511.75 L737.00 502.00 L724.75 494.25 L710.00 487.00 L696.25 482.00 L684.00 478.75 L672.75 476.75Z M590.75 475.50 L559.50 475.50 L549.25 476.75 L540.50 479.50 L534.75 482.25 L529.25 485.75 L524.50 489.50 L518.75 495.50 L514.75 501.00 L510.75 508.50 L508.25 515.75 L506.75 523.00 L506.25 528.25 L506.25 559.75 L512.75 546.00 L522.00 531.00 L531.75 518.50 L544.50 505.25 L556.00 495.50 L566.25 488.25 L577.75 481.50Z M409.00 475.50 L422.00 481.50 L433.50 488.25 L446.00 497.25 L455.25 505.25 L468.00 518.50 L477.75 531.00 L486.75 545.50 L493.75 560.25 L493.75 528.50 L492.75 520.50 L491.25 514.50 L488.00 506.25 L484.00 499.50 L479.75 494.00 L473.50 488.00 L466.75 483.25 L459.25 479.50 L452.50 477.25 L448.00 476.25 L440.25 475.50Z M344.25 475.50 L329.25 476.50 L315.75 478.75 L297.50 484.00 L285.25 489.00 L272.00 496.00 L261.00 503.25 L250.00 512.00 L238.50 523.25 L230.75 532.50 L221.75 545.50 L214.25 559.25 L209.25 571.25 L205.00 584.75 L202.00 599.00 L200.25 615.50 L200.25 629.25 L200.75 634.25 L211.25 627.50 L223.75 621.75 L229.75 619.75 L239.25 617.50 L254.25 616.00 L256.00 602.25 L259.75 589.50 L262.75 582.50 L267.00 574.50 L274.75 563.50 L286.25 551.75 L297.75 543.25 L310.25 536.75 L322.50 532.50 L330.50 530.75 L338.75 529.75 L355.00 529.75 L368.00 531.75 L376.50 534.25 L390.00 540.50 L399.00 546.50 L410.00 556.50 L419.00 567.50 L425.50 578.00 L432.25 592.50 L436.25 604.50 L438.00 611.50 L440.25 624.00 L442.00 642.25 L442.25 667.25 L440.50 688.75 L437.00 708.00 L431.75 725.75 L425.25 740.75 L421.00 748.50 L416.75 755.00 L407.25 766.50 L397.00 775.75 L385.50 783.25 L377.25 787.25 L370.00 790.00 L362.00 792.25 L353.25 793.75 L352.75 802.75 L351.75 809.50 L348.00 823.25 L345.50 829.50 L341.00 838.50 L334.75 848.00 L352.00 849.00 L369.00 847.50 L379.00 845.75 L388.25 843.50 L403.50 838.25 L416.25 832.00 L426.75 825.25 L437.50 816.50 L444.25 809.75 L449.00 804.25 L455.75 795.25 L460.75 787.50 L469.75 770.25 L475.75 755.25 L481.50 736.75 L486.00 717.25 L489.50 696.00 L492.00 672.25 L493.50 645.50 L493.75 618.25 L492.75 605.50 L490.00 589.75 L485.00 572.75 L480.00 560.50 L474.00 549.00 L466.25 537.00 L458.00 526.50 L447.25 515.25 L437.00 506.50 L424.50 497.75 L414.50 492.00 L399.50 485.25 L386.75 481.00 L374.25 478.00 L359.25 476.00Z M500.00 436.75 L497.25 442.00 L493.50 447.75 L488.75 453.50 L484.00 458.25 L475.25 465.00 L467.25 469.25 L475.00 473.25 L483.00 479.25 L492.25 489.00 L496.25 494.75 L499.75 501.50 L503.50 494.75 L506.75 490.00 L510.00 486.00 L516.50 479.50 L524.75 473.25 L532.50 469.25 L524.50 465.00 L515.50 458.00 L511.00 453.50 L506.25 447.75 L502.25 441.50Z M510.75 389.50 L506.25 397.00 L506.25 410.25 L507.50 419.50 L510.00 428.00 L512.75 434.00 L517.25 441.00 L523.75 448.25 L529.00 452.50 L534.00 455.75 L542.00 459.50 L548.50 461.50 L558.00 463.00 L590.75 463.00 L577.00 456.50 L568.00 451.25 L555.50 442.50 L546.25 434.75 L534.25 422.75 L526.50 413.50 L518.25 401.75 L511.25 389.25Z M489.00 389.50 L488.50 389.25 L481.50 401.75 L473.25 413.50 L465.50 422.75 L453.50 434.75 L445.25 441.75 L431.75 451.25 L422.75 456.50 L409.00 463.00 L441.75 463.00 L451.25 461.50 L457.75 459.50 L463.00 457.25 L470.75 452.50 L476.00 448.25 L482.50 441.00 L486.75 434.50 L490.00 427.50 L492.50 419.00 L493.75 409.75 L493.75 397.50Z M739.00 314.25 L737.50 314.25 L737.50 315.75Z M262.25 315.25 L262.25 314.00 L261.00 314.25Z M812.25 308.75 L812.50 320.00 L811.50 334.75 L809.00 350.00 L806.00 361.75 L802.25 372.75 L798.00 382.75 L791.25 395.75 L783.25 408.25 L777.00 416.50 L770.25 424.25 L758.50 435.75 L745.00 446.50 L732.50 454.50 L721.50 460.25 L709.25 465.50 L697.75 469.25 L709.50 473.00 L722.25 478.50 L733.50 484.50 L745.50 492.25 L757.50 501.75 L766.75 510.50 L776.25 521.00 L783.50 530.50 L791.75 543.50 L798.50 556.75 L802.75 567.00 L806.25 577.50 L809.25 589.50 L811.50 603.50 L812.50 618.50 L812.25 629.75 L816.25 625.00 L821.75 617.25 L826.50 609.25 L831.00 599.75 L835.00 588.50 L837.00 580.75 L838.25 574.25 L839.50 563.50 L839.50 550.75 L837.75 537.25 L834.75 525.00 L830.00 512.25 L823.75 500.25 L816.00 489.00 L807.25 479.00 L800.50 473.00 L798.75 470.75 L798.75 467.75 L799.25 466.75 L804.00 462.50 L813.50 452.50 L819.25 445.00 L826.00 434.25 L831.25 423.25 L835.25 411.75 L837.75 401.25 L839.25 390.75 L839.50 374.75 L839.00 369.50 L837.25 358.75 L834.00 346.75 L829.75 335.75 L824.00 324.75 L818.75 316.75Z M187.75 308.25 L181.75 315.75 L175.75 324.75 L168.75 338.75 L166.00 346.25 L163.50 355.00 L161.75 363.75 L160.50 374.50 L160.50 388.00 L162.50 403.00 L166.00 416.25 L170.25 427.25 L175.75 437.75 L183.25 448.75 L189.75 456.50 L200.50 466.75 L201.25 468.25 L201.25 470.25 L200.50 471.75 L192.75 478.75 L183.75 489.00 L177.25 498.25 L172.50 506.50 L169.25 513.50 L165.25 524.50 L162.25 536.75 L160.75 547.25 L160.75 567.00 L162.25 577.50 L165.00 589.00 L169.00 600.25 L174.50 611.50 L182.00 623.00 L187.75 630.00 L187.50 619.50 L188.50 603.00 L190.75 589.00 L193.75 577.00 L198.00 564.50 L201.75 555.75 L208.75 542.25 L216.25 530.50 L228.50 515.25 L239.75 504.00 L254.25 492.25 L266.25 484.50 L276.50 479.00 L290.25 473.00 L302.00 469.25 L290.50 465.50 L278.25 460.25 L266.00 453.75 L254.75 446.50 L245.00 439.00 L238.50 433.25 L227.00 421.50 L216.50 408.25 L208.50 395.75 L202.00 383.25 L198.25 374.50 L194.00 362.25 L191.00 350.50 L188.50 335.25 L187.50 319.00Z M804.75 289.75 L804.00 289.00 L803.25 289.75Z M196.50 289.75 L195.75 289.00 L195.00 289.75Z M655.00 230.25 L654.00 231.50 L655.00 231.50Z M344.75 229.75 L344.75 231.50 L346.00 231.50Z M617.75 174.00 L617.25 173.75 L610.75 175.75 L611.00 182.50 L610.25 185.00 L608.00 189.00 L604.50 192.50 L601.50 194.25 L596.75 195.50 L590.25 195.00 L585.25 192.50 L581.25 188.25 L575.50 191.50 L577.75 195.75 L581.00 199.50 L584.25 202.00 L587.50 203.75 L591.25 205.00 L595.50 205.75 L599.50 205.50 L605.50 203.75 L611.50 200.00 L614.00 197.50 L617.50 192.00 L619.50 184.75 L619.50 180.50Z M382.00 174.25 L380.50 180.25 L380.50 185.00 L381.50 189.75 L382.75 193.00 L385.75 197.50 L388.25 200.00 L394.25 203.75 L397.00 204.75 L402.25 205.75 L406.25 205.50 L412.25 203.75 L415.50 202.00 L418.75 199.50 L422.00 195.75 L424.25 191.75 L418.50 188.25 L414.50 192.50 L409.50 195.00 L403.00 195.50 L398.25 194.25 L395.25 192.50 L390.75 187.50 L389.00 182.75 L389.00 175.75 L382.50 173.75Z M646.50 169.50 L634.25 170.50 L630.25 171.25 L631.50 174.75 L632.25 180.25 L632.00 187.75 L630.25 194.75 L627.50 200.50 L624.00 205.50 L619.25 210.25 L613.25 214.25 L606.50 217.00 L599.75 218.25 L593.25 218.25 L585.75 216.75 L578.50 213.50 L574.75 211.00 L568.25 204.50 L565.00 199.00 L560.25 203.00 L553.75 209.75 L544.75 222.00 L539.25 232.25 L536.75 238.25 L534.25 245.75 L531.50 257.50 L530.00 270.25 L530.00 328.25 L529.50 335.75 L528.25 344.25 L526.25 353.00 L524.00 360.50 L518.50 375.00 L522.50 383.50 L529.50 395.50 L533.75 401.75 L542.25 412.50 L547.50 418.25 L556.50 426.75 L567.25 435.25 L574.25 440.00 L584.00 445.75 L591.00 449.25 L602.50 454.00 L613.25 457.50 L628.75 461.00 L637.75 462.25 L647.00 463.00 L658.75 463.00 L672.25 461.75 L684.75 459.50 L701.25 454.75 L713.75 449.75 L726.75 443.00 L740.00 434.25 L750.25 426.00 L760.25 416.25 L768.75 406.25 L777.50 393.75 L785.50 379.25 L791.00 366.00 L795.25 352.25 L798.00 339.00 L799.75 322.75 L799.75 309.50 L799.25 304.00 L789.25 310.50 L781.25 314.50 L775.00 317.00 L767.00 319.50 L760.00 321.00 L751.25 322.25 L745.75 322.50 L743.75 336.75 L740.50 347.75 L734.25 361.25 L726.50 373.00 L723.00 377.25 L714.00 386.25 L706.75 392.00 L698.00 397.50 L684.25 403.75 L671.50 407.25 L661.25 408.75 L648.25 409.00 L635.75 407.50 L626.25 405.25 L613.25 400.25 L605.25 396.00 L599.50 392.25 L590.50 385.00 L582.00 376.25 L574.25 365.75 L567.75 353.50 L564.25 344.25 L561.75 334.25 L560.25 321.25 L560.50 307.25 L561.75 298.00 L563.00 292.50 L566.00 283.00 L568.00 278.25 L574.75 265.75 L582.25 255.75 L594.00 244.25 L605.75 236.00 L619.75 229.25 L632.25 225.50 L641.00 224.00 L646.75 223.75 L647.00 217.50 L648.25 208.00 L652.00 194.25 L654.50 188.00 L658.75 179.50 L665.00 170.00 L659.25 169.50Z M340.50 169.50 L334.75 170.00 L341.00 179.50 L345.50 188.50 L348.00 194.75 L351.75 208.50 L353.00 217.75 L353.25 223.75 L363.75 224.75 L369.75 226.00 L378.00 228.50 L384.25 231.00 L392.25 235.00 L401.25 240.75 L409.75 247.75 L415.25 253.25 L420.75 259.75 L427.00 269.00 L434.00 283.50 L437.75 296.00 L439.50 307.75 L439.75 320.75 L438.25 333.75 L436.75 340.25 L434.00 348.75 L428.00 361.50 L423.00 369.50 L415.75 378.50 L407.00 387.00 L395.75 395.25 L383.75 401.50 L373.50 405.25 L364.00 407.50 L351.50 409.00 L338.50 408.75 L331.00 407.75 L322.75 406.00 L311.00 402.00 L297.50 395.00 L285.50 386.00 L275.25 375.50 L271.00 370.00 L266.50 363.00 L260.00 349.50 L256.25 337.25 L254.75 328.50 L254.25 322.50 L248.50 322.25 L239.75 321.00 L232.75 319.50 L224.75 317.00 L218.50 314.50 L210.50 310.50 L200.75 304.25 L200.25 309.25 L200.25 323.00 L202.00 339.50 L204.75 352.75 L209.00 366.50 L214.75 380.25 L221.50 392.50 L228.00 402.25 L237.25 413.75 L246.75 423.50 L257.75 432.75 L270.50 441.50 L281.75 447.75 L295.00 453.50 L310.00 458.25 L325.75 461.50 L341.00 463.00 L352.75 463.00 L371.00 461.00 L381.75 458.75 L393.75 455.25 L404.25 451.25 L415.75 445.75 L430.75 436.50 L440.00 429.50 L448.50 422.00 L461.25 408.00 L467.75 399.25 L473.50 390.25 L479.50 379.00 L481.25 374.25 L477.25 364.50 L473.75 353.50 L471.75 344.75 L470.50 336.25 L470.00 328.75 L470.00 270.50 L468.50 258.00 L465.75 246.25 L461.75 235.00 L457.50 226.25 L451.50 216.75 L444.00 207.50 L434.75 199.00 L431.50 204.50 L426.50 209.75 L421.75 213.25 L415.50 216.25 L406.50 218.25 L400.00 218.25 L395.25 217.50 L390.25 216.00 L384.75 213.25 L380.50 210.25 L374.00 203.25 L370.25 196.50 L368.50 191.00 L367.75 185.50 L368.00 177.00 L369.50 171.25 L357.50 169.75Z M320.50 164.25 L319.75 165.00 L320.50 166.00Z M354.75 145.50 L346.50 151.00 L339.00 157.00 L355.75 157.00 L365.50 157.75 L375.75 159.25 L394.25 163.75 L411.00 170.00 L426.75 178.00 L437.00 184.50 L442.00 188.25 L453.75 199.25 L459.50 206.00 L465.00 213.75 L469.75 222.00 L474.00 231.00 L477.50 240.50 L480.00 249.75 L482.00 261.50 L482.75 272.50 L482.75 330.25 L483.50 337.00 L486.25 350.25 L489.25 359.75 L494.25 372.25 L499.75 382.75 L504.25 375.00 L509.50 362.75 L513.75 349.75 L516.25 338.25 L517.25 330.00 L517.50 266.75 L518.25 259.25 L520.00 249.25 L522.50 240.00 L526.75 228.75 L531.50 219.25 L536.75 210.75 L546.00 199.25 L557.75 188.25 L562.75 184.50 L573.00 178.00 L588.75 170.00 L605.50 163.75 L624.00 159.25 L634.25 157.75 L644.00 157.00 L660.75 157.00 L653.25 151.00 L646.25 146.25 L639.75 142.50 L630.25 138.00 L619.75 134.25 L612.25 132.25 L602.50 130.50 L594.00 129.75 L581.75 129.75 L569.75 131.00 L556.75 134.00 L544.25 138.50 L532.75 144.25 L521.75 151.50 L509.75 161.75 L502.50 169.75 L500.00 170.50 L497.25 169.75 L490.00 161.75 L481.25 154.00 L474.50 149.00 L467.00 144.25 L457.75 139.50 L450.50 136.50 L440.25 133.25 L430.00 131.00 L418.00 129.75 L405.75 129.75 L393.75 131.00 L384.50 133.00 L374.00 136.25 L365.00 140.00Z"/></svg>
SVG
  # v5 gave the pre-login curtain the painting through a copy of the lock-screen extension; v6 on don't
  if [[ -d "$GDM_EXT" ]]; then sudo rm -r -- "${GDM_EXT:?}"; fi

  # The console frame round the login screen: a small extension that only runs on the login screen
  sudo mkdir -p "$GDM_CONSOLE"
  sudo tee "$GDM_CONSOLE/metadata.json" >/dev/null <<'JSON'
{
  "uuid": "petrel-console@kell.local",
  "name": "PETREL login console",
  "description": "Frames the login screen like an equipment console: a rule with bracketed corners, the unit and host along the top, a status line at the bottom. Draws only.",
  "shell-version": ["45", "46", "47", "48", "49", "50", "51", "52"],
  "session-modes": ["gdm"]
}
JSON
  sudo tee "$GDM_CONSOLE/extension.js" >/dev/null <<'JS'
// PETREL login console (bureau-login-boot.sh v7): frames the login screen like an equipment console:
// a thin rule around the screen with bracketed corners, the unit name at the top left, the host
// at the top right and a status line along the bottom. It only draws; it never takes a click.
import Clutter from 'gi://Clutter';
import GLib from 'gi://GLib';
import St from 'gi://St';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

function osName() {
    try {
        const [ok, bytes] = GLib.file_get_contents('/etc/os-release');
        if (ok) {
            const text = new TextDecoder().decode(bytes);
            const name = (text.match(/^NAME="?([^"\n]*)"?/m) || [])[1] || 'LINUX';
            const ver = (text.match(/^VERSION_ID="?([^"\n]*)"?/m) || [])[1] || '';
            return `${name} ${ver}`.trim().toUpperCase();
        }
    } catch (e) { /* fall through */ }
    return 'LINUX';
}

function label(text, cls) {
    return new St.Label({text, style_class: `petrel-console-text ${cls}`});
}

export default class PetrelConsole extends Extension {
    enable() {
        this._root = new St.Widget({reactive: false, can_focus: false, layout_manager: new Clutter.BinLayout(), style_class: 'petrel-console'});
        const frame = new St.Widget({reactive: false, x_expand: true, y_expand: true, style_class: 'petrel-console-frame'});
        this._root.add_child(frame);
        const corners = [
            ['tl', Clutter.ActorAlign.START, Clutter.ActorAlign.START],
            ['tr', Clutter.ActorAlign.END, Clutter.ActorAlign.START],
            ['bl', Clutter.ActorAlign.START, Clutter.ActorAlign.END],
            ['br', Clutter.ActorAlign.END, Clutter.ActorAlign.END],
        ];
        for (const [k, xa, ya] of corners)
            this._root.add_child(new St.Widget({reactive: false, x_expand: true, y_expand: true, x_align: xa, y_align: ya, style_class: `petrel-console-corner petrel-console-${k}`}));

        const host = GLib.get_host_name().toUpperCase();
        const topL = new St.BoxLayout({x_expand: true, y_expand: true, x_align: Clutter.ActorAlign.START, y_align: Clutter.ActorAlign.START, style_class: 'petrel-console-row petrel-console-top'});
        topL.add_child(label('PETREL-4', 'petrel-console-hi'));
        topL.add_child(label('OPERATOR TERMINAL', 'petrel-console-soft'));
        const topR = new St.BoxLayout({x_expand: true, y_expand: true, x_align: Clutter.ActorAlign.END, y_align: Clutter.ActorAlign.START, style_class: 'petrel-console-row petrel-console-top'});
        topR.add_child(label('CONSOLE 01', 'petrel-console-dim'));
        topR.add_child(label('HOST', 'petrel-console-dim'));
        topR.add_child(label(host, 'petrel-console-soft'));
        topR.add_child(label('SYSTEM', 'petrel-console-dim'));
        topR.add_child(label(osName(), 'petrel-console-soft'));
        const botL = new St.BoxLayout({x_expand: true, y_expand: true, x_align: Clutter.ActorAlign.START, y_align: Clutter.ActorAlign.END, style_class: 'petrel-console-row petrel-console-bottom'});
        botL.add_child(label('■', 'petrel-console-go'));
        botL.add_child(label('STATUS', 'petrel-console-dim'));
        botL.add_child(label('SYSTEM READY · AWAITING OPERATOR', 'petrel-console-soft'));
        // (nothing at the bottom right: GNOME puts its session button there)
        for (const w of [topL, topR, botL])
            this._root.add_child(w);

        // under the login dialog when that group can be found, otherwise over everything (it never takes input)
        const group = Main.screenShield?._lockDialogGroup ?? null;
        if (group) {
            group.insert_child_at_index(this._root, 0);
        } else {
            Main.layoutManager.uiGroup.add_child(this._root);
        }
        this._place();
        this._monitorsId = Main.layoutManager.connect('monitors-changed', () => this._place());
    }

    _place() {
        const m = Main.layoutManager.primaryMonitor;
        if (!m || !this._root)
            return;
        const parent = this._root.get_parent();
        let [px, py] = [0, 0];
        if (parent)
            [px, py] = parent.get_transformed_position();
        this._root.set_position(m.x - (px || 0), m.y - (py || 0));
        this._root.set_size(m.width, m.height);
    }

    disable() {
        if (this._monitorsId) {
            Main.layoutManager.disconnect(this._monitorsId);
            this._monitorsId = 0;
        }
        this._root?.destroy();
        this._root = null;
    }
}
JS
  sed "s/@MONO@/$MONO_FAMILY/" <<'CSS' | sudo tee "$GDM_CONSOLE/stylesheet.css" >/dev/null
/* PETREL login console frame (bureau-login-boot.sh v7) */
.petrel-console-frame { margin: 44px 28px 28px 28px; border: 1px solid #3A2A18; }
.petrel-console-corner { width: 16px; height: 16px; border-color: #C98A45; }
.petrel-console-tl { margin: 43px 0 0 27px; border-left-width: 2px; border-top-width: 2px; border-style: solid; border-right-width: 0; border-bottom-width: 0; }
.petrel-console-tr { margin: 43px 27px 0 0; border-right-width: 2px; border-top-width: 2px; border-style: solid; border-left-width: 0; border-bottom-width: 0; }
.petrel-console-bl { margin: 0 0 27px 27px; border-left-width: 2px; border-bottom-width: 2px; border-style: solid; border-right-width: 0; border-top-width: 0; }
.petrel-console-br { margin: 0 27px 27px 0; border-right-width: 2px; border-bottom-width: 2px; border-style: solid; border-left-width: 0; border-top-width: 0; }
.petrel-console-row { spacing: 12px; }
.petrel-console-top { margin: 56px 46px 0 46px; }
.petrel-console-bottom { margin: 0 46px 40px 46px; }
.petrel-console-text { font-family: "@MONO@", "Petrel GOST Mono", monospace; font-size: 11pt; letter-spacing: 1px; }
.petrel-console-hi { color: #E6B65C; }
.petrel-console-soft { color: #B07A40; }
.petrel-console-dim { color: #6E4A26; }
.petrel-console-go { color: #55B3A8; }
CSS
  sudo chmod -R a+rX "$GDM_CONSOLE"
  sudo restorecon -R "$GDM_CONSOLE" 2>/dev/null || true
  sudo rm -f -- "$GDM_ASSETS/petrel-lock.png" "$GDM_ASSETS/login-plate.png"

  # The PETREL cursors on the login screen too (made by bureau-theme.sh)
  CURSOR_LINE=""
  if [[ -d "$HOME/.local/share/icons/Petrel-Cursors/cursors" ]]; then
    if [[ -d "$SYS_CURSORS" ]]; then sudo rm -r -- "${SYS_CURSORS:?}"; fi
    sudo cp -r "$HOME/.local/share/icons/Petrel-Cursors" "$SYS_CURSORS"
    sudo chmod -R a+rX "$SYS_CURSORS"
    sudo restorecon -R "$SYS_CURSORS" 2>/dev/null || true
    CURSOR_LINE="cursor-theme='Petrel-Cursors'"
  fi

  # Settings for the login screen (the supported way: GDM's own settings database)
  sudo mkdir -p /etc/dconf/db/gdm.d
  sudo tee "$GDM_DCONF" >/dev/null <<DCONF
# bureau-login-boot.sh
[org/gnome/desktop/interface]
color-scheme='prefer-dark'
accent-color='orange'
clock-format='24h'
font-name='$GOST_FAMILY 11'
monospace-font-name='$MONO_FAMILY 11'
$CURSOR_LINE

[org/gnome/login-screen]
logo=''

[org/gnome/shell]
enabled-extensions=['petrel-console@kell.local']
DCONF
  if [[ ! -f /etc/dconf/profile/gdm ]]; then
    printf 'user-db:user\nsystem-db:gdm\nfile-db:/usr/share/gdm/greeter-dconf-defaults\n' | sudo tee /etc/dconf/profile/gdm >/dev/null
  fi
  sudo dconf update
  ok "Login settings: dark, 24-hour clock, GOST lettering, no logo, the console frame"

  if rebuild_shell_resource add; then ok "Login background and type installed (shows after restart)"; fi
fi

step "Done"
echo "    Restart to see the new boot and login screens."
echo "    After a GNOME update, run this again if the login screen has gone back to Fedora's."
echo "    Undo: bash $(basename "$0") --undo"
