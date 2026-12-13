#!/usr/bin/env bash
# =============================================================================
#  bureau-login-boot.sh  -  Bureau styling for the boot screen, login screen and lock screen
#
#  BOOT    Replaces Fedora's boot splash. By default it reuses the firmware's ROG logo;
#          this swaps it for a Bureau gauge whose needle sweeps as the system boots. The
#          disk-encryption passphrase prompt is restyled to match.
#          NOTE: the ROG logo that flashes for a second or two right at power-on is drawn
#          by ASUS's firmware, before Linux exists. It can't be changed safely, so this
#          leaves it alone. Everything after it is ours.
#  LOGIN   Night palette and the control-room drawing on the login screen, GOST
#          type, a 24-hour clock, and a small ПЭТРЭЛ plate at the bottom.
#  LOCK    Lock screen clock and text in GOST lettering (your wallpaper stays the background).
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
    -h|--help) sed -n '2,26p' "$0"; exit 0 ;;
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
stage { font-family: "OpenGost Type B TT", "OpenGost Type B", "IBM Plex Sans", sans-serif; }
#lockDialogGroup {
  background-color: #141A18;
  background-image: url("resource:///org/gnome/shell/theme/bureau-login.png");
  background-size: cover;
  background-position: center;
}
.login-dialog-banner, .login-dialog-message, .login-dialog-prompt-label { font-family: "OpenGost Type B TT", "OpenGost Type B", "IBM Plex Sans", sans-serif; }
.unlock-dialog-clock-time { font-family: "OpenGost Type B TT", "OpenGost Type B", "IBM Plex Sans", sans-serif; letter-spacing: 6px; }
.unlock-dialog-clock-date, .unlock-dialog-clock-hint { font-family: "OpenGost Type B TT", "OpenGost Type B", "IBM Plex Sans", sans-serif; letter-spacing: 3px; }
$END_MARK
CSS
    fi
  done
  local -a newfiles=("${files[@]}")
  if [[ "$action" == add ]]; then
    cp -- "$WORK/bureau-login.png" "$theme_dir/bureau-login.png"
    if ! printf '%s\n' "${files[@]}" | grep -qx "/org/gnome/shell/theme/bureau-login.png"; then
      newfiles+=("/org/gnome/shell/theme/bureau-login.png")
    fi
  else
    local -a keep=()
    for f in "${newfiles[@]}"; do [[ "$f" == */bureau-login.png ]] || keep+=("$f"); done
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
  if (( ${#need[@]} )); then sudo dnf install -y --skip-unavailable "${need[@]}" >/dev/null; fi
}

# GOST 2.304 drafting lettering (OpenGost, SIL Open Font License) for drawing labels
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
pick = [n for n in fonts if n.lower().endswith(".ttf")] or fonts      # TrueType preferred
pick = [n for n in pick if "ostroke" not in n.lower()] or pick        # plain variant, not outline-stroke
for n in pick:
    base = os.path.basename(n)                                         # never trust paths inside archives
    if base and not base.startswith("."):
        with z.open(n) as src, open(os.path.join(dest, base), "wb") as out:
            out.write(src.read())
PY
    fc-cache -f "$dest" >/dev/null 2>&1 || true
  fi
  rm -r -- "${tmp:?}"
  if grep -qi "opengost" <<<"$(fc-list : family)"; then
    ok "GOST 2.304 font installed (OpenGost)"
  else
    warn "Couldn't download the GOST font - drawing labels fall back to IBM Plex Mono. Re-run later to retry."
  fi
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
if ! grep -q "IBM Plex Mono" <<<"$(fc-list)"; then warn "IBM Plex isn't installed (run bureau-theme.sh first) - labels will use a fallback font."; fi
install_gost
GOST_FAMILY="$(fc-list : family | tr ',' '\n' | sed 's/:.*//; s/^ *//' | grep -i '^OpenGost Type B' | sort | head -n1 || true)"
if [[ -z "$GOST_FAMILY" ]]; then GOST_FAMILY="IBM Plex Sans"; fi
if [[ -d "$HOME/.local/share/fonts/opengost" ]] && (( DO_LOGIN )); then
  # The login screen runs as its own system user, so it needs a system-wide copy of the font
  sudo mkdir -p "$SYS_FONTS"
  sudo cp -- "$HOME"/.local/share/fonts/opengost/* "$SYS_FONTS/"
  sudo chmod 0644 "$SYS_FONTS"/*
  sudo restorecon -R "$SYS_FONTS" 2>/dev/null || true
  sudo fc-cache -f "$SYS_FONTS" >/dev/null 2>&1 || true
  ok "GOST font available to the login screen"
fi
ok "Ready"

render() { rsvg-convert "$@"; }   # render <svg> -w N -o out.png  (wrapper keeps calls readable)

# ----------------------------------------------------------------------------- boot screen
if (( DO_BOOT )); then
  step "2. Boot screen (replaces the ROG logo after power-on)"
  A="$WORK/ply"; mkdir -p "$A"

  # Gauge: ring, ticks every 6 degrees across 240 degrees, inner dashed ring
  python3 - "$A" <<'PY'
import math, sys, os
d = sys.argv[1]
S, C, R = 360, 180, 160
o = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{S}" height="{S}" viewBox="0 0 {S} {S}">',
     f'<circle cx="{C}" cy="{C}" r="{R}" fill="none" stroke="#8FB3A6" stroke-width="2"/>',
     f'<circle cx="{C}" cy="{C}" r="{R-32}" fill="none" stroke="#2E5A51" stroke-width="1.5" stroke-dasharray="2 6"/>',
     f'<circle cx="{C}" cy="{C}" r="{R-76}" fill="none" stroke="#24403A" stroke-width="1.5"/>']
for deg in range(-120, 121, 6):
    t = math.radians(deg - 90); big = deg % 30 == 0; r1 = R - (18 if big else 9)
    o.append(f'<line x1="{C+R*math.cos(t):.1f}" y1="{C+R*math.sin(t):.1f}" x2="{C+r1*math.cos(t):.1f}" y2="{C+r1*math.sin(t):.1f}" stroke="#8FB3A6" stroke-width="{2.2 if big else 1.3}"/>')
o.append('</svg>')
open(os.path.join(d, "dial.svg"), "w").write("\n".join(o))
open(os.path.join(d, "needle.svg"), "w").write(
    f'<svg xmlns="http://www.w3.org/2000/svg" width="{S}" height="{S}" viewBox="0 0 {S} {S}">'
    f'<line x1="{C}" y1="{C+18}" x2="{C}" y2="{C-R+26}" stroke="#E25A43" stroke-width="4" stroke-linecap="round"/></svg>')
open(os.path.join(d, "pivot.svg"), "w").write(
    '<svg xmlns="http://www.w3.org/2000/svg" width="28" height="28" viewBox="0 0 28 28">'
    '<circle cx="14" cy="14" r="12" fill="#E25A43"/><circle cx="14" cy="14" r="4.5" fill="#141A18"/></svg>')
def label(name, w, h, text, size, fill, spacing):
    open(os.path.join(d, name), "w").write(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">'
        f'<text x="{w/2}" y="{h*0.7}" text-anchor="middle" font-family="OpenGost Type B TT, OpenGost Type B, IBM Plex Mono, monospace" font-size="{size}" '
        f'letter-spacing="{spacing}" fill="{fill}">{text}</text></svg>')
label("label.svg", 360, 40, "ПЭТРЭЛ", 19, "#8FB3A6", 9)
label("prompt.svg", 520, 30, "ПАРОЛЬ ДИСКА · DISK PASSPHRASE", 13, "#8FB3A6", 2.5)
open(os.path.join(d, "box.svg"), "w").write(
    '<svg xmlns="http://www.w3.org/2000/svg" width="340" height="46" viewBox="0 0 340 46">'
    '<rect x="1" y="1" width="338" height="44" fill="#18201D" stroke="#2E5A51" stroke-width="1.5"/>'
    '<rect x="1" y="1" width="4" height="44" fill="#E25A43"/></svg>')
open(os.path.join(d, "bullet.svg"), "w").write(
    '<svg xmlns="http://www.w3.org/2000/svg" width="10" height="10" viewBox="0 0 10 10"><rect width="10" height="10" fill="#7FE6C4"/></svg>')
PY
  for n in dial needle pivot label prompt box bullet; do render "$A/$n.svg" -o "$A/$n.png"; done

  cat > "$A/bureau.script" <<'PLY'
# Bureau boot screen (bureau-login-boot.sh)
Window.SetBackgroundTopColor(0.078, 0.102, 0.094);
Window.SetBackgroundBottomColor(0.078, 0.102, 0.094);

cx = Window.GetX() + Window.GetWidth() / 2;
cy = Window.GetY() + Window.GetHeight() / 2 - 40;

dial_image = Image("dial.png");
dial = Sprite(dial_image);
dial.SetPosition(cx - dial_image.GetWidth() / 2, cy - dial_image.GetHeight() / 2, 1);

needle_image = Image("needle.png");
needle = Sprite();

pivot_image = Image("pivot.png");
pivot = Sprite(pivot_image);
pivot.SetPosition(cx - pivot_image.GetWidth() / 2, cy - pivot_image.GetHeight() / 2, 3);

label_image = Image("label.png");
label = Sprite(label_image);
label.SetPosition(cx - label_image.GetWidth() / 2, cy + dial_image.GetHeight() / 2 + 12, 1);

prompt_image = Image("prompt.png");
prompt = Sprite(prompt_image);
prompt.SetPosition(cx - prompt_image.GetWidth() / 2, cy + dial_image.GetHeight() / 2 + 60, 1);
prompt.SetOpacity(0);

box_image = Image("box.png");
box = Sprite(box_image);
box_x = cx - box_image.GetWidth() / 2;
box_y = cy + dial_image.GetHeight() / 2 + 96;
box.SetPosition(box_x, box_y, 1);
box.SetOpacity(0);

bullet_image = Image("bullet.png");
bullet_step = bullet_image.GetWidth() + 8;
max_bullets = Math.Int((box_image.GetWidth() - 40) / bullet_step);
i = 0;
while (i < max_bullets)
  {
    bullet[i] = Sprite(bullet_image);
    bullet[i].SetOpacity(0);
    i = i + 1;
  }

fun set_needle(fraction)
  {
    if (fraction < 0) { fraction = 0; }
    if (fraction > 1) { fraction = 1; }
    angle = (fraction * 240 - 120) * Math.Pi / 180;
    img = needle_image.Rotate(angle);
    needle.SetImage(img);
    needle.SetPosition(cx - img.GetWidth() / 2, cy - img.GetHeight() / 2, 2);
  }
set_needle(0);

fun progress_callback(duration, progress)
  {
    set_needle(progress);
  }
Plymouth.SetBootProgressFunction(progress_callback);

fun password_callback(prompt_text, bullet_count)
  {
    prompt.SetOpacity(1);
    box.SetOpacity(1);
    shown = bullet_count;
    if (shown > max_bullets) { shown = max_bullets; }
    i = 0;
    while (i < max_bullets)
      {
        if (i < shown)
          {
            bullet[i].SetPosition(box_x + 20 + i * bullet_step, box_y + (box_image.GetHeight() - bullet_image.GetHeight()) / 2, 2);
            bullet[i].SetOpacity(1);
          }
        else
          {
            bullet[i].SetOpacity(0);
          }
        i = i + 1;
      }
  }
Plymouth.SetDisplayPasswordFunction(password_callback);

fun normal_callback()
  {
    prompt.SetOpacity(0);
    box.SetOpacity(0);
    i = 0;
    while (i < max_bullets)
      {
        bullet[i].SetOpacity(0);
        i = i + 1;
      }
  }
Plymouth.SetDisplayNormalFunction(normal_callback);
PLY

  cat > "$A/bureau.plymouth" <<PLY
[Plymouth Theme]
Name=Bureau
Description=Bureau gauge boot screen
ModuleName=script

[script]
ImageDir=$PLY_DIR
ScriptFile=$PLY_DIR/bureau.script
PLY

  sudo mkdir -p "$PLY_DIR"
  sudo install -m 0644 "$A"/*.png "$A/bureau.script" "$A/bureau.plymouth" "$PLY_DIR/"
  sudo restorecon -R "$PLY_DIR" 2>/dev/null || true
  echo "    Rebuilding the boot image with the new splash (about a minute)..."
  sudo plymouth-set-default-theme -R bureau >/dev/null
  [[ "$(plymouth-set-default-theme)" == bureau ]] && ok "Boot screen installed - you'll see it on the next restart" || warn "Boot screen didn't switch; check: plymouth-set-default-theme"
fi

# ----------------------------------------------------------------------------- login screen
if (( DO_LOGIN )); then
  step "3. Login screen"
  # Background: the night drafting-sheet drawing, rendered at screen size
  cat > "$WORK/bureau-login.svg" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1920 1080" width="1920" height="1080">
<defs><pattern id="mi" width="24" height="24" patternUnits="userSpaceOnUse"><path d="M24 0H0V24" fill="none" stroke="#171E1B" stroke-width="1"/></pattern><pattern id="ma" width="120" height="120" patternUnits="userSpaceOnUse"><path d="M120 0H0V120" fill="none" stroke="#1C2521" stroke-width="1"/></pattern><clipPath id="sheet"><rect x="58" y="58" width="1804" height="964"/></clipPath></defs>
<rect width="1920" height="1080" fill="#141A18"/>
<rect x="48" y="48" width="1824" height="984" fill="url(#mi)"/><rect x="48" y="48" width="1824" height="984" fill="url(#ma)"/>
<rect x="96" y="100" width="140" height="10" fill="#E25A43"/>
<rect x="244" y="100" width="34" height="10" fill="#5E9585"/>
<text x="96.0" y="140.0" font-family="OpenGost Type B TT, OpenGost Type B, IBM Plex Mono, monospace" font-size="15" letter-spacing="5" text-anchor="start" fill="#8FB3A6">ПУЛЬТ 01 · КОНТРОЛЬ</text>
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
<circle cx="112" cy="968" r="14" fill="none" stroke="#2E3B36" stroke-width="1"/><line x1="92" y1="968" x2="132" y2="968" stroke="#2E3B36"/><line x1="112" y1="948" x2="112" y2="988" stroke="#2E3B36"/>
</svg>
SVG
  RES="$(python3 -c "import glob,re
for f in glob.glob('/sys/class/drm/*/modes'):
    m=re.match(r'(\d+)x', open(f).readline())
    if m: print(m.group(1)); break
else: print(1920)")"
  render "$WORK/bureau-login.svg" -w "$RES" -o "$WORK/bureau-login.png"

  # Small maker's plate shown at the bottom of the login screen
  sudo mkdir -p "$GDM_ASSETS"
  cat > "$WORK/plate.svg" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" width="220" height="48" viewBox="0 0 220 48">
  <rect x="1" y="1" width="218" height="46" fill="none" stroke="#2E5A51" stroke-width="1.2"/>
  <text x="18" y="32" font-family="OpenGost Type B TT, OpenGost Type B, IBM Plex Mono, monospace" font-size="20" letter-spacing="8" fill="#8FB3A6">ПЭТРЭЛ</text>
  <rect x="190" y="18" width="12" height="12" fill="#E25A43"/>
</svg>
SVG
  render "$WORK/plate.svg" -w 220 -o "$WORK/plate.png"
  sudo install -m 0644 "$WORK/plate.png" "$GDM_ASSETS/login-plate.png"
  sudo restorecon -R "$GDM_ASSETS" 2>/dev/null || true

  # Settings for the login screen (the supported way: GDM's own settings database)
  sudo mkdir -p /etc/dconf/db/gdm.d
  sudo tee "$GDM_DCONF" >/dev/null <<DCONF
# bureau-login-boot.sh
[org/gnome/desktop/interface]
color-scheme='prefer-dark'
accent-color='red'
clock-format='24h'
font-name='$GOST_FAMILY 11'

[org/gnome/login-screen]
logo='$GDM_ASSETS/login-plate.png'
DCONF
  if [[ ! -f /etc/dconf/profile/gdm ]]; then
    printf 'user-db:user\nsystem-db:gdm\nfile-db:/usr/share/gdm/greeter-dconf-defaults\n' | sudo tee /etc/dconf/profile/gdm >/dev/null
  fi
  sudo dconf update
  ok "Login settings: night palette, 24-hour clock, GOST lettering, ПЭТРЭЛ plate"

  if rebuild_shell_resource add; then ok "Login background and type installed (shows after restart)"; fi
fi

# ----------------------------------------------------------------------------- lock screen
step "4. Lock screen"
if [[ -d "$THEMES/Bureau-Day" || -d "$THEMES/Bureau-Night" ]]; then
  for t in Bureau-Day Bureau-Night; do
    d="$THEMES/$t/gnome-shell"; [[ -d "$d" ]] || continue
    cat > "$d/lockscreen.css" <<'CSS'
/* bureau-login-boot.sh */
.unlock-dialog-clock-time { font-family: "OpenGost Type B TT", "OpenGost Type B", "IBM Plex Sans", sans-serif; letter-spacing: 6px; }
.unlock-dialog-clock-date, .unlock-dialog-clock-hint { font-family: "OpenGost Type B TT", "OpenGost Type B", "IBM Plex Sans", sans-serif; letter-spacing: 3px; }
.unlock-dialog .login-dialog-prompt-entry { font-family: "OpenGost Type B TT", "OpenGost Type B", "IBM Plex Sans", sans-serif; }
CSS
    if ! grep -qF '@import url("lockscreen.css");' "$d/gnome-shell.css"; then
      # imports must come right after the theme's first @import line
      sed -i '0,/^@import/{/^@import/a @import url("lockscreen.css");
}' "$d/gnome-shell.css"
    fi
  done
  ok "Lock screen clock and text in GOST lettering (applies after you log out and back in)"
else
  warn "Bureau desktop theme not found - run bureau-theme.sh first, then this again for the lock screen."
fi

step "Done"
echo "    Restart to see the new boot and login screens."
echo "    After a GNOME update, run this again if the login screen has gone back to Fedora's."
echo "    Undo: bash $(basename "$0") --undo"
