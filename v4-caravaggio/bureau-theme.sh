#!/usr/bin/env bash
# =============================================================================
#  bureau-theme.sh  (v4, ПЭТРЭЛ)  -  desktop theme for Fedora / GNOME
#
#  Chiaroscuro: Caravaggio's "David with the Head of Goliath" (c. 1607, Vienna,
#  public domain) in warm black, linen type, and analogue-display amber for anything
#  live. The two-bird emblem keeps watch throughout. Dark only.
#  Titles are English with Cyrillic beneath.
#
#  What it sets up:
#    - wallpaper: the painting at full height, its own darkness widened across the
#      screen, and the emblem drawn in amber in that dark, eyes lit
#    - the emblem at the left of the top bar (click: overview); smoked-glass top bar
#      with amber type, the clock as  11:48 · ВС 13.XII
#    - lock screen: the painting sunk into shadow, the emblem above the clock
#    - lettering: Cormorant Garamond (a Garamond-heritage display serif) for titles
#      and documents, Montserrat (streamline-era signage) for the interface,
#      IBM Plex Mono for the terminal and code; all have Cyrillic
#    - app colors (Files, Settings, Text Editor...), menus and quick settings;
#      Settings pages framed in gilt hairlines, the emblem as their index mark and
#      a faint watermark
#    - enamel-badge app icons in umber, linen and amber with a baroque cusped frame,
#      case-file folders and file-type icons
#    - translucent terminal (the painting glows through) with an amber prompt
#    - an amber focus line under the active window's title bar, styled overview,
#      dock and notifications
#    - an original synthesized sound theme and a short login tone
#    - VS Code theme with matching file icons
#
#  Usage:  bash bureau-theme.sh                    install / update
#          bash bureau-theme.sh --no-topbar-mark   no emblem in the top bar
#          bash bureau-theme.sh --no-lock-art      keep GNOME's blurred wallpaper on the lock screen
#          bash bureau-theme.sh --opaque-terminal  solid terminal background
#          bash bureau-theme.sh --no-icons         keep the standard app icons
#          bash bureau-theme.sh --no-sounds        keep GNOME's sounds (also turns off the login tone)
#          bash bureau-theme.sh --no-startup-sound Petrel sounds, but no login tone
#          bash bureau-theme.sh --no-clock         keep GNOME's top bar clock format
#          bash bureau-theme.sh --undo             back to GNOME defaults
#  Log out and back in once after installing so GNOME loads the extensions.
# =============================================================================
set -Eeuo pipefail

MODE=install; WANT_CLOCK=1; WANT_ICONS=1; WANT_SOUNDS=1; WANT_STARTUP_SOUND=1
TOPBAR_MARK=1; WANT_LOCK_ART=1; TERM_OPACITY=0.86
while (( $# )); do
  case "$1" in
    --undo) MODE=undo ;;
    --no-clock) WANT_CLOCK=0 ;;
    --no-icons) WANT_ICONS=0 ;;
    --no-topbar-mark) TOPBAR_MARK=0 ;;
    --no-lock-art) WANT_LOCK_ART=0 ;;
    --opaque-terminal) TERM_OPACITY=1.0 ;;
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
SHELL_THEME="Petrel"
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
    "$HOME"/.themes/Bureau-*|"$HOME"/.themes/Petrel|"$HOME"/.local/share/gnome-shell/extensions/petrel-emblem@*|"$HOME"/.local/share/gnome-shell/extensions/bureau-clock@*|"$HOME"/.local/share/gnome-shell/extensions/petrel-dial@*|"$HOME"/.local/share/gnome-shell/extensions/petrel-lock@*|"$HOME"/.local/share/backgrounds/bureau|"$HOME"/.local/share/icons/Petrel|"$HOME"/.local/share/sounds/Petrel|"$HOME"/.cache/petrel-panel) ;;
    *) warn "Not removing unexpected path: $d"; return 0 ;;
  esac
  if [[ -d "$d" ]]; then rm -r -- "$d"; fi
}

# ============================================================================= undo
if [[ "$MODE" == undo ]]; then
  step "Removing the theme"
  for k in font-name document-font-name monospace-font-name accent-color color-scheme; do gsettings reset org.gnome.desktop.interface "$k"; done
  gsettings reset org.gnome.desktop.wm.preferences titlebar-font 2>/dev/null || true
  for k in picture-uri picture-uri-dark picture-options primary-color; do gsettings reset org.gnome.desktop.background "$k"; done
  gsettings reset org.gnome.shell.extensions.user-theme name 2>/dev/null || true
  ext_list remove "$CLOCK_UUID"
  ext_list remove "$DIAL_UUID"
  ext_list remove "$LOCK_UUID"
  ext_list remove "$EMBLEM_UUID"
  dconf reset -f /org/gnome/shell/extensions/petrel-console/ >/dev/null 2>&1 || true
  systemctl --user disable --now bureau-mode.service >/dev/null 2>&1 || true
  rm -f -- "$CONF/systemd/user/bureau-mode.service" "$HOME/.local/bin/bureau-mode"
  if [[ -f "$CONF/gtk-4.0/gtk.css" ]] && grep -qF "$MARK" "$CONF/gtk-4.0/gtk.css"; then rm -f -- "$CONF/gtk-4.0/gtk.css"; fi
  rm -f -- "$CONF/gtk-4.0/petrel-frame-day.svg" "$CONF/gtk-4.0/petrel-frame-night.svg" "$CONF/gtk-4.0/petrel-watermark.svg"
  remove_dir "$THEMES/Bureau-Day"
  remove_dir "$THEMES/Bureau-Night"
  remove_dir "$THEMES/$SHELL_THEME"
  remove_dir "$EXT_DIR/$EMBLEM_UUID"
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
sudo dnf install -y --skip-unavailable catharsis-cormorant-garamond-fonts julietaula-montserrat-fonts \
  ibm-plex-mono-fonts gnome-shell-extension-user-theme gnome-extensions-app librsvg2-tools >/dev/null
fc-cache -f >/dev/null 2>&1 || true
families="$(fc-list : family)"
SANS="Montserrat"; SERIF="Cormorant Garamond"
grep -q "Montserrat" <<<"$families" || { SANS="IBM Plex Sans"; warn "Montserrat isn't installed; using $SANS"; }
grep -q "Cormorant Garamond" <<<"$families" || { SERIF="DejaVu Serif"; warn "Cormorant Garamond isn't installed; using $SERIF"; }
HAVE_PLEX_MONO=0
if grep -q "IBM Plex Mono" <<<"$families"; then HAVE_PLEX_MONO=1; fi
ok "Titles: $SERIF · interface: $SANS"

step "2. Interface fonts, dark style and accent"
gsettings set org.gnome.desktop.interface font-name "$SANS 10"
gsettings set org.gnome.desktop.interface document-font-name "$SERIF 13"
gsettings set org.gnome.desktop.wm.preferences titlebar-font "$SANS SemiBold 10" 2>/dev/null || true
if (( HAVE_PLEX_MONO )); then gsettings set org.gnome.desktop.interface monospace-font-name 'IBM Plex Mono 11'; fi
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
gsettings set org.gnome.desktop.interface accent-color 'yellow' 2>/dev/null || true
# the previous versions' light/dark follower isn't needed: this theme is dark only
systemctl --user disable --now bureau-mode.service >/dev/null 2>&1 || true
rm -f -- "$CONF/systemd/user/bureau-mode.service" "$HOME/.local/bin/bureau-mode"
ok "Interface: $SANS 10 · documents: $SERIF 13 · terminal and code: IBM Plex Mono 11 · dark style"

# ----------------------------------------------------------------------------- app colors
step "3. App colors"
mkdir -p "$CONF/gtk-4.0"
backup_if_foreign "$CONF/gtk-4.0/gtk.css"
cat > "$CONF/gtk-4.0/gtk.css" <<'CSS'
/* bureau-theme.sh v4 (ПЭТРЭЛ) - dark only */
/* Chiaroscuro: warm black, linen type, analogue-display amber for anything live, oxblood for danger */
:root {
  --accent-bg-color: #FFB000; --accent-fg-color: #120C03; --accent-color: #FFB84D;
  --destructive-bg-color: #9E2B1E; --destructive-fg-color: #F1E7D2; --destructive-color: #E0664D;
  --success-bg-color: #6E7F3E; --success-fg-color: #F1E7D2; --success-color: #B5C27A;
  --warning-bg-color: #FFB000; --warning-fg-color: #120C03; --warning-color: #FFC34D;
  --error-bg-color: #9E2B1E; --error-fg-color: #F1E7D2; --error-color: #E0664D;
  --window-bg-color: #14110C; --window-fg-color: #E9E0CC;
  --view-bg-color: #17130E; --view-fg-color: #E9E0CC;
  --headerbar-bg-color: #0E0C08; --headerbar-fg-color: #E9E0CC; --headerbar-backdrop-color: #14110C;
  --headerbar-shade-color: rgb(0 0 0 / 0.45); --headerbar-darker-shade-color: rgb(0 0 0 / 0.6);
  --sidebar-bg-color: #100D09; --sidebar-fg-color: #E9E0CC; --sidebar-backdrop-color: #14110C;
  --sidebar-shade-color: rgb(0 0 0 / 0.3); --sidebar-border-color: rgb(255 176 0 / 0.14);
  --secondary-sidebar-bg-color: #120F0A; --secondary-sidebar-fg-color: #E9E0CC; --secondary-sidebar-backdrop-color: #14110C;
  --card-bg-color: #1E1912; --card-fg-color: #E9E0CC; --card-shade-color: rgb(0 0 0 / 0.4);
  --dialog-bg-color: #1A150F; --dialog-fg-color: #E9E0CC;
  --popover-bg-color: #1E1912; --popover-fg-color: #E9E0CC; --popover-shade-color: rgb(0 0 0 / 0.45);
  --thumbnail-bg-color: #1E1912; --thumbnail-fg-color: #E9E0CC;
  --shade-color: rgb(0 0 0 / 0.35); --scrollbar-outline-color: rgb(0 0 0 / 0.5);
  --petrel-signal: #FFB000; --petrel-rule: rgb(255 176 0 / 0.30); --petrel-rule-faint: rgb(233 224 204 / 0.08);
}

/* Shared marks (Files, Terminal, Settings...) */
/* amber index bar on the selected sidebar row */
.navigation-sidebar > row:selected, .navigation-sidebar row:selected { box-shadow: inset 3px 0 0 var(--petrel-signal); }
/* streamline: rounded tabs with an amber line across the open one, pill-shaped entries */
tabbar tab { border-radius: 8px; }
tabbar tab:selected { box-shadow: inset 0 2px 0 var(--petrel-signal); }
entry, spinbutton { border-radius: 10px; }
.card { border-radius: 8px; }
/* focus lamp: the window you're working in gets a lit amber line under its title bar */
window:not(:backdrop) headerbar { box-shadow: inset 0 -2px 0 var(--petrel-signal); }
/* titles in the baroque serif */
.title-1, .title-2, .title-3, .title-4, windowtitle .title { font-family: "Cormorant Garamond", serif; }
.title-1, .title-2 { font-weight: 600; }

/* Settings and every preferences page: gilt hairlines and the emblem */
/* framed lists: a gilt rule, a gap, and a faint outer rule, like a gilded frame */
list.boxed-list, .boxed-list {
  border-radius: 10px;
  box-shadow: 0 0 0 1px var(--petrel-rule), 0 0 0 4px var(--window-bg-color), 0 0 0 5px var(--petrel-rule-faint);
}
/* group titles carry the emblem as their index mark */
preferencesgroup .header .title, preferencesgroup > box > box.header label.heading {
  background-image: -gtk-icontheme("petrel-emblem-symbolic");
  background-repeat: no-repeat; background-size: 12px 12px; background-position: left center;
  padding-left: 19px; letter-spacing: 1px; color: #FFB84D;
}
/* and keeps watch, faintly, from behind each page */
preferencespage {
  background-image: url("petrel-watermark.svg");
  background-repeat: no-repeat; background-position: right -50px bottom -40px; background-size: 420px 467px;
}
CSS
rm -f -- "$CONF/gtk-4.0/petrel-frame-day.svg" "$CONF/gtk-4.0/petrel-frame-night.svg"
cat > "$CONF/gtk-4.0/petrel-watermark.svg" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" width="420" height="467" viewBox="144.0 113.5 711.8 791.0"><path d="M377.75 125.25 L370.25 127.75 L361.75 131.25 L354.25 135.00 L345.50 140.25 L337.25 146.25 L330.25 152.25 L321.50 161.25 L319.00 164.25 L318.75 165.50 L325.75 173.50 L331.00 181.00 L333.50 185.25 L338.25 195.50 L340.75 203.00 L342.75 211.75 L343.75 219.75 L343.75 224.00 L344.00 224.25 L343.75 231.75 L344.00 232.25 L356.50 233.00 L368.50 235.25 L378.75 238.75 L388.25 243.50 L395.25 248.00 L399.50 251.25 L408.50 259.75 L415.00 267.75 L420.50 276.50 L423.75 283.25 L427.50 294.00 L429.50 303.50 L430.25 309.50 L430.25 314.00 L430.50 314.25 L430.25 322.75 L428.75 333.25 L427.00 340.00 L423.00 350.75 L419.25 358.00 L415.00 364.50 L408.75 372.25 L402.75 378.25 L397.00 383.00 L391.25 387.00 L380.00 393.00 L369.50 396.75 L360.50 398.75 L354.25 399.50 L350.75 399.50 L350.50 399.75 L339.50 399.50 L333.25 398.75 L326.00 397.25 L314.25 393.25 L308.00 390.25 L302.00 386.75 L296.00 382.50 L291.75 379.00 L287.00 374.50 L280.50 367.00 L276.25 361.00 L273.25 356.00 L269.75 348.75 L267.00 341.25 L265.25 334.75 L264.00 328.00 L263.25 320.75 L263.25 313.75 L263.00 313.25 L262.25 313.00 L262.00 313.25 L253.00 313.25 L243.25 312.25 L235.00 310.50 L226.50 307.75 L215.75 302.75 L210.75 299.75 L203.75 294.75 L196.50 288.25 L195.75 288.00 L195.00 288.25 L189.50 293.00 L180.75 302.00 L173.75 310.75 L167.25 320.75 L163.00 328.75 L159.25 337.25 L155.50 348.25 L153.00 359.00 L151.50 369.50 L151.25 377.00 L151.00 377.25 L151.00 385.25 L151.25 385.50 L151.25 390.00 L152.00 397.25 L153.75 407.25 L155.50 414.25 L159.25 425.25 L164.25 436.25 L167.25 441.75 L172.00 449.25 L180.75 460.50 L189.25 469.25 L181.75 476.75 L177.50 481.75 L173.50 487.00 L169.00 493.75 L165.25 500.25 L161.00 509.00 L158.00 516.50 L155.00 526.00 L153.00 534.75 L151.75 543.00 L151.50 548.00 L151.25 548.25 L151.25 553.00 L151.00 553.25 L151.00 561.25 L151.25 561.50 L151.50 569.00 L153.00 579.50 L155.25 589.25 L157.00 595.00 L161.50 606.50 L165.75 615.00 L169.75 621.75 L174.00 628.00 L179.75 635.25 L184.25 640.25 L194.75 650.00 L196.00 650.25 L196.75 650.00 L199.50 647.25 L205.25 642.50 L211.00 638.50 L216.50 635.25 L226.25 630.75 L233.75 628.25 L242.75 626.25 L251.00 625.25 L262.25 625.25 L263.00 625.00 L263.25 624.50 L263.50 614.50 L265.50 602.50 L269.50 590.25 L274.50 580.25 L277.50 575.50 L282.00 569.50 L290.25 560.75 L299.25 553.50 L308.75 547.75 L319.75 543.00 L330.00 540.25 L341.25 538.75 L352.25 538.75 L359.50 539.50 L368.75 541.50 L377.75 544.75 L388.00 550.25 L397.00 557.00 L403.50 563.25 L409.00 569.75 L413.75 576.50 L418.25 584.25 L422.00 592.25 L426.25 604.00 L428.25 611.25 L430.50 622.50 L432.25 637.25 L432.50 644.00 L432.75 644.25 L432.75 650.50 L433.00 650.75 L433.00 664.25 L432.75 664.50 L432.50 674.50 L431.25 686.75 L428.00 705.00 L425.00 716.25 L422.75 723.00 L418.75 732.75 L415.50 739.25 L412.00 745.25 L406.75 752.75 L403.25 757.00 L397.75 762.75 L392.00 767.75 L384.50 773.00 L379.75 775.75 L373.50 778.75 L364.50 782.00 L358.75 783.50 L352.50 784.75 L344.00 785.75 L343.75 786.25 L343.75 788.75 L344.00 789.00 L343.75 798.25 L342.75 806.25 L340.75 815.00 L338.25 822.50 L336.25 827.25 L331.00 837.00 L325.75 844.50 L318.75 852.50 L319.00 853.75 L323.75 859.25 L334.50 869.50 L342.25 875.50 L354.25 883.00 L365.75 888.50 L377.00 892.50 L387.75 895.25 L396.75 896.75 L404.75 897.25 L405.00 897.50 L418.75 897.50 L419.00 897.25 L425.00 897.00 L439.50 894.50 L454.25 890.00 L467.25 884.25 L474.75 880.00 L481.25 875.75 L492.50 866.75 L499.75 859.50 L507.25 866.75 L513.50 872.00 L518.50 875.75 L527.50 881.50 L540.50 888.00 L545.50 890.00 L558.25 894.00 L566.25 895.75 L574.75 897.00 L580.75 897.25 L581.00 897.50 L594.75 897.50 L608.00 896.00 L622.00 892.75 L629.50 890.25 L638.00 886.75 L647.75 881.75 L657.50 875.50 L663.75 870.75 L669.50 865.75 L678.25 856.75 L680.75 853.75 L681.00 852.50 L675.00 845.75 L668.75 837.00 L666.25 832.75 L661.50 822.50 L659.00 815.00 L656.75 804.50 L656.00 798.00 L656.00 794.00 L655.75 793.75 L655.75 789.00 L656.00 788.75 L655.75 785.75 L644.50 784.25 L637.00 782.50 L630.75 780.50 L623.50 777.50 L617.75 774.50 L607.75 767.75 L599.25 760.00 L595.00 755.25 L590.25 749.00 L584.25 739.25 L581.00 732.75 L578.25 726.25 L573.25 711.00 L570.25 697.75 L568.00 682.50 L567.50 674.50 L567.25 674.25 L567.25 670.50 L567.00 670.25 L567.00 664.00 L566.75 663.75 L567.00 644.75 L567.25 644.50 L567.50 637.25 L569.00 624.25 L571.00 613.50 L572.50 607.50 L575.50 598.00 L577.75 592.25 L581.50 584.25 L584.75 578.50 L588.00 573.50 L592.75 567.25 L596.50 563.00 L602.75 557.00 L607.75 553.00 L613.75 549.00 L622.00 544.75 L625.75 543.25 L632.00 541.25 L640.25 539.50 L647.50 538.75 L658.50 538.75 L669.75 540.25 L676.00 541.75 L682.00 543.75 L688.50 546.50 L695.50 550.25 L702.25 554.75 L707.25 558.75 L714.50 565.75 L718.75 570.75 L722.25 575.50 L726.25 582.00 L730.25 590.25 L733.00 598.00 L734.50 603.50 L736.00 612.25 L736.75 625.00 L737.50 625.25 L748.75 625.25 L757.00 626.25 L766.00 628.25 L773.50 630.75 L783.25 635.25 L788.75 638.50 L795.50 643.25 L803.00 650.00 L803.75 650.25 L805.00 650.00 L811.75 644.00 L818.50 637.00 L827.00 626.25 L834.00 615.00 L838.25 606.50 L842.50 595.75 L844.50 589.25 L846.75 579.50 L848.25 569.00 L848.50 561.50 L848.75 561.25 L848.75 553.00 L848.50 552.75 L848.50 548.25 L848.25 548.00 L848.00 543.00 L845.75 530.00 L843.75 522.50 L840.75 513.75 L837.75 506.75 L834.25 499.75 L828.00 489.50 L819.75 478.75 L810.50 469.25 L817.00 462.75 L821.75 457.25 L826.00 451.75 L831.00 444.25 L835.50 436.25 L838.50 430.00 L841.00 424.00 L844.25 414.25 L846.50 405.00 L848.00 395.25 L848.50 390.25 L848.50 385.75 L848.75 385.50 L848.75 377.00 L848.50 376.75 L848.25 369.50 L847.00 360.25 L845.00 351.00 L843.25 345.00 L841.00 338.50 L837.00 329.25 L832.50 320.75 L827.75 313.25 L823.75 307.75 L817.00 299.75 L810.25 293.00 L806.00 289.25 L804.00 288.00 L803.25 288.25 L796.00 294.75 L789.00 299.75 L784.00 302.75 L773.25 307.75 L764.75 310.50 L756.50 312.25 L746.75 313.25 L737.50 313.25 L736.75 313.50 L736.00 326.25 L733.75 337.75 L730.00 348.75 L725.50 357.75 L718.50 368.00 L711.00 376.25 L701.75 384.00 L692.25 390.00 L685.50 393.25 L674.75 397.00 L666.50 398.75 L656.75 399.75 L645.50 399.50 L636.50 398.25 L628.50 396.25 L619.75 393.00 L608.50 387.00 L602.75 383.00 L596.75 378.00 L591.00 372.25 L587.00 367.50 L583.00 362.00 L579.25 355.75 L575.25 347.25 L572.75 340.00 L571.25 334.25 L570.00 327.25 L569.50 322.75 L569.25 314.25 L569.50 314.00 L569.75 307.00 L571.25 298.00 L572.75 292.25 L576.00 283.25 L579.25 276.50 L581.75 272.25 L587.00 264.75 L591.50 259.50 L596.50 254.50 L601.50 250.25 L609.00 245.00 L613.25 242.50 L621.00 238.75 L626.25 236.75 L632.25 235.00 L639.50 233.50 L646.00 232.75 L655.75 232.25 L656.00 231.75 L656.00 229.25 L655.75 229.00 L656.00 220.00 L657.00 211.75 L659.00 203.00 L661.50 195.50 L663.25 191.25 L668.75 181.00 L674.00 173.50 L681.00 165.50 L680.75 164.25 L676.00 158.75 L669.25 152.00 L661.25 145.25 L653.50 139.75 L645.50 135.00 L634.00 129.50 L622.00 125.25 L613.25 123.00 L603.25 121.25 L595.25 120.75 L595.00 120.50 L580.75 120.50 L580.50 120.75 L574.50 121.00 L561.25 123.25 L548.25 127.00 L536.00 132.00 L523.75 138.75 L516.75 143.50 L507.25 151.25 L500.00 158.50 L488.75 148.00 L481.25 142.25 L474.00 137.50 L467.75 134.00 L457.50 129.25 L452.25 127.25 L442.50 124.25 L433.50 122.25 L425.25 121.00 L419.25 120.75 L419.00 120.50 L404.75 120.50 L404.50 120.75 L396.50 121.25 L390.25 122.25Z M330.00 857.00 L330.75 856.75 L337.75 857.50 L348.75 857.75 L349.00 858.00 L359.25 857.75 L375.75 855.75 L383.50 854.25 L392.25 852.00 L400.75 849.25 L408.50 846.25 L420.25 840.50 L432.75 832.50 L443.75 823.50 L453.25 813.75 L462.50 802.00 L467.75 794.00 L472.50 785.75 L480.25 769.50 L486.50 752.75 L490.50 739.25 L492.75 730.25 L497.00 708.50 L499.75 688.00 L500.25 688.25 L501.00 696.50 L503.25 711.50 L507.25 731.25 L512.00 748.75 L515.50 759.25 L519.50 769.50 L527.00 785.25 L532.00 794.00 L536.75 801.25 L540.75 806.75 L546.50 813.75 L556.00 823.50 L567.00 832.50 L579.50 840.50 L591.25 846.25 L599.00 849.25 L607.50 852.00 L616.25 854.25 L624.00 855.75 L640.50 857.75 L650.75 858.00 L651.00 857.75 L662.00 857.50 L669.00 856.75 L669.75 857.00 L662.50 864.00 L656.00 869.25 L646.75 875.50 L635.50 881.50 L625.00 885.75 L614.75 888.75 L604.25 890.75 L597.50 891.50 L594.00 891.50 L593.75 891.75 L582.00 891.75 L568.25 890.25 L554.50 887.00 L543.50 883.00 L529.75 876.00 L520.00 869.50 L511.75 862.75 L502.75 853.75 L500.75 851.25 L500.00 851.00 L499.00 851.25 L497.00 853.75 L488.00 862.75 L479.75 869.50 L470.00 876.00 L458.50 882.00 L451.25 885.00 L437.75 889.00 L426.50 891.00 L418.00 891.50 L417.75 891.75 L406.00 891.75 L405.75 891.50 L402.25 891.50 L395.50 890.75 L383.00 888.25 L372.00 884.75 L364.25 881.50 L358.25 878.50 L351.00 874.25 L340.25 866.50 L334.75 861.75Z M655.50 472.00 L655.75 472.25 L661.75 472.25 L662.00 472.50 L665.25 472.50 L672.75 473.25 L685.50 475.50 L695.25 478.00 L703.75 480.75 L715.25 485.50 L729.50 493.00 L740.50 500.25 L751.25 508.75 L757.75 514.75 L764.25 521.50 L770.25 528.50 L775.00 534.75 L783.25 547.50 L789.25 559.00 L794.75 572.50 L799.25 588.00 L801.50 599.75 L803.00 614.50 L803.00 630.00 L802.75 630.25 L802.25 639.25 L801.75 640.75 L796.00 636.25 L789.00 631.75 L780.75 627.50 L775.25 625.25 L766.75 622.50 L759.00 620.75 L749.50 619.50 L742.50 619.25 L741.50 609.25 L740.50 603.50 L739.00 597.50 L736.75 590.75 L733.75 583.75 L730.75 578.00 L726.00 570.50 L723.00 566.50 L718.50 561.25 L714.00 556.75 L707.50 551.25 L700.25 546.25 L695.50 543.50 L688.75 540.25 L683.00 538.00 L675.75 535.75 L667.75 534.00 L662.25 533.25 L646.25 533.00 L639.75 533.75 L633.25 535.00 L624.00 537.75 L619.00 539.75 L612.00 543.25 L602.50 549.50 L598.25 553.00 L592.75 558.25 L587.50 564.25 L583.75 569.25 L577.25 579.75 L571.50 592.00 L566.75 606.25 L565.25 612.25 L563.25 623.00 L561.25 643.00 L561.00 666.50 L561.25 666.75 L561.25 671.75 L561.50 672.00 L561.50 675.50 L562.50 685.75 L563.75 694.75 L565.50 704.00 L569.00 717.50 L571.50 725.00 L575.25 734.25 L579.75 743.25 L583.00 748.75 L589.75 758.25 L595.75 765.00 L602.00 770.75 L608.25 775.50 L616.00 780.25 L621.00 782.75 L629.75 786.25 L636.25 788.25 L650.00 791.00 L650.25 799.25 L651.00 805.75 L653.25 816.25 L655.25 822.50 L657.75 828.75 L661.75 836.75 L665.75 843.25 L671.25 850.50 L670.50 851.00 L661.50 851.50 L661.25 851.75 L646.25 852.25 L646.00 852.00 L641.25 852.00 L629.25 850.75 L617.00 848.50 L610.00 846.75 L602.00 844.25 L595.50 841.75 L581.75 835.00 L571.25 828.25 L560.50 819.50 L552.50 811.50 L547.75 806.00 L541.00 797.00 L537.25 791.25 L533.00 784.00 L528.50 775.25 L521.75 759.25 L518.00 748.25 L515.00 738.00 L511.00 721.00 L507.00 697.25 L504.50 673.50 L503.75 658.75 L503.50 658.50 L503.50 653.50 L503.25 653.25 L503.25 646.50 L503.00 646.25 L502.75 617.25 L503.00 617.00 L503.00 612.25 L503.25 612.00 L503.75 604.25 L505.25 594.50 L506.75 587.50 L509.25 578.25 L511.50 571.50 L516.75 558.75 L522.75 547.25 L531.25 534.25 L540.50 522.75 L550.75 512.25 L562.00 502.75 L573.50 494.75 L583.50 489.00 L592.25 484.75 L599.50 481.75 L613.25 477.25 L628.25 474.00 L640.50 472.50 L652.75 472.25 L653.00 472.00 L655.25 472.25Z M610.00 472.25 L600.50 475.25 L592.75 478.25 L586.50 481.00 L576.75 486.00 L568.00 491.25 L560.75 496.25 L552.75 502.50 L546.25 508.25 L539.00 515.50 L532.00 523.50 L525.00 532.75 L520.25 540.00 L515.75 547.75 L511.00 557.25 L506.25 568.75 L503.25 578.50 L503.00 578.75 L502.75 578.50 L502.75 527.50 L504.00 518.25 L505.25 513.25 L506.75 509.00 L510.25 501.75 L515.75 493.75 L522.75 486.50 L531.25 480.25 L538.00 476.75 L544.00 474.50 L551.75 472.75 L559.50 472.00 L609.75 472.00Z M389.75 472.25 L390.00 472.00 L440.25 472.00 L448.00 472.75 L455.75 474.50 L461.75 476.75 L470.50 481.50 L477.00 486.50 L484.00 493.75 L489.50 501.75 L491.25 505.00 L493.75 511.00 L496.00 519.25 L497.00 527.25 L497.00 578.50 L496.75 578.75 L496.50 578.50 L494.50 571.50 L489.00 557.75 L483.75 547.25 L479.50 540.00 L474.75 532.75 L467.75 523.50 L460.75 515.50 L453.50 508.25 L447.00 502.50 L439.00 496.25 L431.75 491.25 L423.00 486.00 L413.25 481.00 L407.00 478.25 L399.25 475.25Z M344.25 472.00 L344.50 472.25 L346.75 472.00 L347.00 472.25 L359.25 472.50 L371.50 474.00 L386.50 477.25 L400.25 481.75 L410.75 486.25 L419.50 490.75 L426.25 494.75 L438.75 503.50 L449.00 512.25 L459.25 522.75 L469.25 535.25 L477.00 547.25 L483.25 559.25 L488.25 571.50 L490.75 579.00 L493.25 588.50 L494.75 595.75 L496.00 604.25 L496.75 612.00 L496.75 616.75 L497.00 617.00 L496.75 646.75 L496.50 647.00 L496.50 653.25 L496.25 653.50 L495.50 670.25 L492.75 697.25 L489.25 718.50 L484.75 738.00 L479.00 756.50 L473.00 771.50 L468.25 781.25 L463.75 789.25 L456.25 800.50 L447.25 811.50 L439.25 819.50 L433.75 824.25 L426.75 829.50 L418.00 835.00 L404.25 841.75 L397.75 844.25 L389.75 846.75 L380.50 849.00 L370.50 850.75 L358.50 852.00 L353.75 852.00 L353.50 852.25 L338.50 851.75 L338.25 851.50 L329.25 851.00 L328.50 850.50 L334.00 843.25 L338.00 836.75 L342.00 828.75 L344.50 822.50 L346.50 816.25 L348.25 808.75 L349.50 799.25 L349.75 791.00 L363.50 788.25 L370.00 786.25 L378.75 782.75 L383.75 780.25 L391.50 775.50 L397.75 770.75 L404.25 764.75 L410.00 758.25 L413.75 753.25 L418.00 746.75 L422.50 738.50 L428.25 725.00 L430.75 717.50 L434.25 704.00 L437.00 688.00 L438.25 675.50 L438.50 666.75 L438.75 666.50 L438.50 643.00 L436.75 624.75 L434.50 612.25 L432.75 605.25 L428.75 593.25 L422.50 579.75 L416.00 569.25 L412.25 564.25 L407.00 558.25 L401.50 553.00 L397.25 549.50 L388.25 543.50 L380.75 539.75 L375.75 537.75 L366.50 535.00 L360.00 533.75 L353.50 533.00 L337.50 533.25 L332.00 534.00 L324.00 535.75 L312.75 539.50 L304.25 543.50 L299.50 546.25 L292.25 551.25 L285.75 556.75 L281.50 561.00 L276.75 566.50 L273.75 570.50 L269.00 578.00 L266.00 583.75 L263.00 590.75 L261.00 596.75 L259.25 603.50 L258.25 609.25 L257.25 619.25 L250.25 619.50 L240.75 620.75 L231.25 623.00 L224.50 625.25 L219.00 627.50 L210.75 631.75 L203.75 636.25 L198.00 640.75 L197.50 639.25 L197.00 630.25 L196.75 630.00 L196.75 614.75 L197.00 614.50 L197.00 610.50 L198.00 601.50 L200.75 587.00 L202.75 579.50 L205.75 570.50 L210.75 558.50 L214.00 552.00 L218.75 543.75 L227.75 530.75 L235.50 521.50 L246.00 511.00 L253.00 505.00 L259.25 500.25 L270.25 493.00 L284.50 485.50 L296.75 480.50 L304.50 478.00 L314.25 475.50 L329.25 473.00 L337.75 472.50 L338.00 472.25 L344.00 472.25Z M499.75 427.75 L500.25 428.00 L502.25 433.75 L506.25 441.50 L512.00 449.50 L517.25 455.00 L523.00 459.75 L528.75 463.50 L535.75 467.00 L541.75 469.25 L535.50 471.50 L529.00 474.75 L524.25 477.75 L518.25 482.50 L513.00 487.75 L509.00 492.75 L506.50 496.50 L502.75 503.50 L500.00 510.50 L499.50 510.25 L497.00 503.50 L493.25 496.50 L488.25 489.50 L481.25 482.25 L477.25 479.00 L470.75 474.75 L464.25 471.50 L458.00 469.25 L465.75 466.25 L471.00 463.50 L475.75 460.50 L482.25 455.25 L487.75 449.50 L493.50 441.50 L496.50 436.00Z M511.25 381.75 L515.25 389.75 L520.00 398.00 L525.25 406.00 L529.50 411.75 L535.25 418.75 L541.25 425.25 L552.00 435.25 L557.25 439.50 L566.25 446.00 L578.75 453.50 L591.75 459.75 L602.25 463.75 L609.50 466.00 L609.25 466.25 L556.50 466.25 L552.25 465.75 L543.50 463.75 L536.00 460.75 L531.00 458.00 L524.00 453.00 L516.25 445.25 L510.75 437.50 L506.50 428.75 L505.00 424.25 L503.50 417.75 L502.75 411.00 L502.75 396.00 L508.25 387.25Z M491.50 387.25 L497.00 396.00 L497.00 411.00 L496.25 417.75 L494.75 424.25 L493.25 428.75 L489.75 436.25 L486.25 441.75 L483.50 445.25 L475.75 453.00 L468.75 458.00 L463.25 461.00 L456.25 463.75 L447.50 465.75 L443.25 466.25 L390.50 466.25 L390.25 466.00 L397.50 463.75 L408.00 459.75 L421.00 453.50 L434.25 445.50 L447.75 435.25 L459.00 424.75 L464.50 418.75 L470.25 411.75 L474.50 406.00 L479.75 398.00 L484.50 389.75 L488.50 381.75Z M808.25 299.50 L815.00 306.50 L821.75 315.00 L829.00 326.50 L834.50 338.00 L838.50 349.50 L841.00 360.00 L842.50 370.75 L842.75 380.50 L843.00 380.75 L842.50 392.00 L840.50 405.00 L837.25 417.00 L833.00 428.00 L827.00 439.50 L819.50 450.50 L813.00 458.25 L802.00 469.00 L802.25 470.00 L810.25 477.25 L819.00 487.25 L825.50 496.50 L830.00 504.25 L834.75 514.50 L838.75 526.25 L841.00 536.00 L842.75 549.50 L842.75 556.50 L843.00 556.75 L842.75 564.75 L841.50 575.50 L838.75 588.00 L835.25 598.50 L829.50 611.00 L824.75 619.00 L817.25 629.25 L808.25 639.00 L808.00 638.25 L808.50 635.25 L808.75 625.50 L809.00 625.25 L808.50 609.25 L806.50 594.00 L804.00 582.75 L800.25 570.50 L795.00 557.50 L788.75 545.25 L785.00 539.00 L779.25 530.50 L773.25 522.75 L763.25 511.75 L752.50 502.00 L743.75 495.25 L738.25 491.50 L724.50 483.50 L713.75 478.50 L698.50 473.00 L683.75 469.25 L684.75 468.75 L689.00 468.00 L696.50 466.00 L708.50 462.00 L720.75 456.75 L728.50 452.75 L735.75 448.50 L748.00 440.00 L759.25 430.50 L769.75 419.75 L779.00 408.25 L786.50 397.00 L794.50 382.00 L798.75 372.00 L803.50 357.50 L806.75 343.00 L808.50 329.25 L809.00 313.25 L808.75 313.00 L808.50 303.25 L808.00 300.25Z M191.50 299.50 L191.75 300.25 L191.25 303.25 L191.00 313.00 L190.75 313.25 L191.00 314.00 L190.75 317.75 L191.00 318.00 L191.25 329.00 L193.25 344.25 L196.00 356.50 L200.00 369.25 L205.25 382.00 L211.50 394.00 L215.75 401.00 L220.75 408.25 L230.00 419.75 L240.25 430.25 L251.75 440.00 L264.00 448.50 L271.25 452.75 L279.00 456.75 L291.25 462.00 L303.25 466.00 L310.75 468.00 L315.00 468.75 L316.00 469.25 L301.25 473.00 L287.25 478.00 L275.25 483.50 L261.50 491.50 L251.00 499.00 L241.50 507.00 L231.50 517.00 L226.50 522.75 L220.50 530.50 L213.50 541.00 L209.75 547.50 L205.00 557.00 L199.50 570.50 L195.75 582.75 L193.25 594.00 L191.25 609.25 L190.75 623.75 L191.00 624.00 L191.25 635.25 L191.75 638.25 L191.50 639.00 L183.75 630.75 L176.50 621.25 L171.50 613.25 L167.25 605.00 L163.75 596.50 L161.00 588.00 L158.75 578.25 L157.00 564.50 L157.00 549.75 L158.75 536.00 L161.75 523.75 L166.50 511.00 L173.00 498.50 L180.75 487.25 L189.75 477.00 L197.75 469.50 L197.50 468.50 L194.00 465.50 L186.75 458.25 L183.25 454.25 L177.50 446.75 L170.75 436.00 L165.25 424.50 L161.25 413.00 L158.50 401.00 L157.00 388.75 L157.00 373.75 L158.25 363.00 L161.25 349.50 L164.75 339.25 L170.75 326.50 L177.50 315.75 L184.75 306.50Z M619.75 170.25 L621.00 172.75 L622.75 179.25 L622.75 186.00 L622.25 188.75 L620.75 193.25 L618.50 197.25 L617.00 199.25 L613.25 203.00 L609.75 205.50 L605.00 207.75 L601.00 208.75 L594.00 209.00 L589.75 208.25 L586.75 207.25 L580.75 203.75 L576.75 200.00 L573.50 195.50 L571.25 190.25 L575.75 187.25 L582.50 183.50 L583.00 183.75 L584.75 187.25 L587.00 189.50 L590.25 191.25 L593.00 192.00 L596.75 192.00 L601.25 190.50 L602.75 189.50 L605.00 187.25 L607.25 182.75 L607.50 177.00 L606.25 173.50 L607.75 172.75 L618.75 169.75Z M380.00 170.25 L381.00 169.75 L389.50 172.00 L393.50 173.50 L392.25 177.00 L392.50 182.75 L394.75 187.25 L397.00 189.50 L398.50 190.50 L403.00 192.00 L406.75 192.00 L409.50 191.25 L412.75 189.50 L415.00 187.25 L416.75 183.75 L417.25 183.50 L424.00 187.25 L428.50 190.25 L426.25 195.50 L423.00 200.00 L419.00 203.75 L416.00 205.75 L413.00 207.25 L410.00 208.25 L405.75 209.00 L398.75 208.75 L394.75 207.75 L390.00 205.50 L386.50 203.00 L382.75 199.25 L379.75 194.75 L378.00 190.50 L377.00 185.75 L377.00 179.50 L377.75 175.75Z M646.50 166.00 L659.25 166.00 L659.50 166.25 L669.25 166.75 L671.50 167.25 L665.75 174.75 L661.75 181.25 L657.75 189.25 L655.25 195.50 L653.25 201.75 L651.50 209.25 L650.25 218.75 L650.00 226.50 L648.25 227.00 L642.50 227.25 L633.75 228.75 L626.25 230.75 L616.25 234.50 L607.50 239.00 L602.00 242.50 L595.75 247.25 L591.75 250.75 L585.25 257.50 L577.75 267.50 L574.50 273.00 L571.25 279.50 L569.25 284.25 L566.25 293.75 L565.00 299.25 L564.00 306.00 L563.75 312.00 L563.50 312.25 L563.50 320.00 L565.00 333.00 L567.50 343.00 L571.00 352.25 L577.25 364.00 L583.75 373.00 L592.25 382.00 L601.25 389.25 L611.50 395.50 L621.75 400.00 L627.75 402.00 L634.75 403.75 L640.25 404.75 L648.00 405.25 L648.25 405.50 L661.25 405.25 L667.25 404.50 L674.50 403.00 L683.50 400.25 L690.25 397.50 L696.25 394.50 L700.50 392.00 L708.00 386.75 L712.25 383.25 L720.00 375.50 L725.75 368.25 L731.25 359.50 L734.75 352.50 L737.00 347.00 L739.50 339.00 L741.00 332.25 L742.50 319.00 L751.25 318.75 L758.50 317.75 L765.50 316.25 L774.25 313.50 L780.50 311.00 L789.25 306.50 L796.25 302.00 L801.50 297.75 L802.00 298.00 L802.75 308.00 L803.00 308.25 L803.00 324.00 L802.75 324.25 L802.50 330.75 L801.25 340.25 L798.50 353.50 L794.25 367.25 L788.75 380.50 L782.75 391.75 L774.75 404.00 L765.75 415.25 L754.75 426.50 L743.75 435.75 L731.00 444.50 L718.25 451.50 L705.50 457.00 L691.25 461.50 L675.50 464.75 L660.25 466.25 L645.50 466.25 L645.25 466.00 L636.25 465.50 L627.25 464.25 L611.75 460.75 L601.75 457.50 L590.25 452.75 L582.25 448.75 L572.50 443.00 L565.50 438.25 L554.75 429.75 L549.25 424.75 L539.25 414.25 L530.75 403.50 L524.00 393.25 L519.50 385.25 L514.75 375.00 L514.75 374.00 L516.25 371.00 L520.50 359.75 L522.75 352.25 L524.75 343.50 L526.00 335.00 L526.25 327.75 L526.50 327.50 L526.50 269.50 L528.00 256.75 L530.00 247.75 L533.25 237.50 L535.75 231.50 L541.75 220.25 L547.50 212.00 L552.75 205.75 L558.50 200.00 L566.00 193.75 L566.50 194.00 L569.50 200.25 L572.75 204.50 L577.50 208.75 L580.25 210.50 L585.00 212.75 L589.00 214.00 L593.25 214.75 L599.75 214.75 L605.00 213.75 L611.50 211.25 L616.25 208.25 L621.00 203.75 L624.50 198.75 L626.25 195.25 L627.50 191.75 L628.50 187.00 L628.75 181.00 L627.75 174.50 L625.50 168.75 L626.25 168.25 L632.25 167.25 L642.25 166.25 L646.25 166.25Z M340.50 166.00 L357.50 166.25 L367.50 167.25 L374.00 168.50 L374.25 169.00 L373.25 170.75 L371.75 175.50 L371.00 181.00 L371.25 187.00 L373.00 194.00 L375.25 198.75 L378.75 203.75 L383.50 208.25 L389.25 211.75 L394.75 213.75 L400.00 214.75 L408.25 214.50 L416.00 212.25 L422.25 208.75 L427.25 204.25 L430.75 199.50 L433.25 194.00 L433.75 193.75 L441.25 200.00 L447.00 205.75 L454.50 215.00 L460.50 224.50 L465.00 233.75 L469.00 245.00 L471.75 256.75 L473.25 269.25 L473.25 327.50 L473.50 327.75 L473.75 335.00 L475.00 343.50 L477.50 354.00 L481.50 366.00 L485.25 374.50 L482.75 380.25 L476.50 392.00 L470.75 401.00 L464.25 409.75 L458.50 416.50 L450.25 425.00 L441.75 432.50 L432.50 439.50 L425.25 444.25 L417.50 448.75 L405.00 454.75 L394.50 458.75 L383.25 462.00 L372.50 464.25 L363.50 465.50 L354.50 466.00 L354.25 466.25 L339.50 466.25 L324.25 464.75 L308.50 461.50 L294.25 457.00 L281.00 451.25 L268.75 444.50 L256.00 435.75 L245.00 426.50 L234.25 415.50 L225.00 404.00 L217.00 391.75 L211.25 381.00 L205.50 367.25 L201.25 353.50 L198.50 340.25 L197.25 330.75 L197.00 324.00 L196.75 323.75 L196.75 308.50 L197.00 308.25 L197.50 299.25 L198.00 297.75 L203.50 302.00 L210.50 306.50 L219.25 311.00 L225.50 313.50 L234.25 316.25 L241.25 317.75 L248.50 318.75 L257.25 319.00 L257.50 319.25 L258.00 327.25 L259.50 336.00 L261.00 341.75 L265.00 352.50 L269.50 361.25 L274.00 368.25 L278.25 373.75 L287.25 383.00 L291.75 386.75 L299.25 392.00 L303.50 394.50 L311.75 398.50 L316.25 400.25 L325.25 403.00 L332.50 404.50 L338.50 405.25 L351.50 405.50 L362.50 404.25 L372.00 402.00 L383.00 398.00 L394.00 392.25 L403.75 385.25 L412.75 376.75 L420.00 367.75 L425.00 359.75 L430.50 348.00 L433.25 339.50 L434.75 333.00 L436.25 320.00 L436.00 308.50 L434.25 296.75 L430.50 284.25 L428.50 279.50 L424.00 270.75 L417.75 261.50 L412.25 255.00 L408.00 250.75 L399.50 243.75 L390.50 238.00 L383.50 234.50 L377.25 232.00 L366.00 228.75 L359.25 227.50 L351.50 227.00 L349.75 226.50 L349.50 218.50 L348.25 209.25 L346.50 201.75 L344.50 195.50 L342.00 189.25 L338.00 181.25 L333.50 174.00 L328.25 167.25 L330.50 166.75 L340.25 166.25Z M354.25 141.75 L364.25 136.50 L373.25 132.75 L383.00 129.75 L392.25 127.75 L405.75 126.25 L418.00 126.25 L431.50 127.75 L441.75 130.00 L451.25 133.00 L458.50 136.00 L468.75 141.25 L476.25 146.00 L483.00 151.00 L491.75 158.75 L499.00 166.75 L500.00 167.00 L500.75 166.75 L506.50 160.25 L511.75 155.25 L520.00 148.50 L531.00 141.25 L543.50 135.00 L555.25 130.75 L568.25 127.75 L581.75 126.25 L594.00 126.25 L594.25 126.50 L602.50 127.00 L613.75 129.00 L626.50 132.75 L635.00 136.25 L644.25 141.00 L653.25 146.75 L662.50 154.00 L669.50 160.75 L667.75 161.00 L660.25 160.25 L645.50 160.25 L645.25 160.50 L641.50 160.50 L631.75 161.50 L622.75 163.00 L613.00 165.25 L607.00 167.00 L594.25 171.50 L586.25 175.00 L577.00 179.75 L569.00 184.50 L561.75 189.50 L554.00 196.00 L549.00 201.00 L541.00 210.75 L535.50 219.25 L530.00 230.00 L525.75 241.25 L523.25 250.50 L521.75 258.75 L520.75 268.00 L520.75 274.00 L520.50 274.25 L520.50 331.25 L519.25 341.00 L515.75 355.25 L510.75 369.00 L504.50 382.00 L501.25 387.50 L499.75 389.25 L493.50 378.75 L488.50 367.75 L484.00 355.25 L481.50 346.00 L480.00 337.75 L479.25 331.00 L479.25 273.25 L479.00 273.00 L479.00 267.75 L478.75 267.50 L478.50 262.25 L476.50 250.50 L474.00 241.25 L469.75 230.00 L465.00 220.50 L460.00 212.50 L454.50 205.25 L450.75 201.00 L443.25 193.75 L437.00 188.75 L428.75 183.25 L420.00 178.25 L410.25 173.50 L400.25 169.50 L390.25 166.25 L378.25 163.25 L369.75 161.75 L354.25 160.25 L339.50 160.25 L332.00 161.00 L330.25 160.75 L335.00 156.00 L342.75 149.50Z" fill="#FFB000" fill-opacity="0.07" fill-rule="evenodd"/></svg>
SVG
ok "Colors written to ~/.config/gtk-4.0/gtk.css (apps pick them up when reopened)"

# ----------------------------------------------------------------------------- top bar
step "4. Top bar and menus"
mkdir -p "$THEMES/$SHELL_THEME/gnome-shell"
lock_import=""
if [[ -f "$THEMES/$SHELL_THEME/gnome-shell/lockscreen.css" ]]; then lock_import='@import url("lockscreen.css");'; fi
{
  echo "/* bureau-theme.sh v4 - deliberately small, so GNOME updates can't break much */"
  echo '@import url("resource:///org/gnome/shell/theme/gnome-shell-dark.css");'
  [[ -n "$lock_import" ]] && echo "$lock_import"
  echo "stage { font-family: \"$SANS\", sans-serif; }"
  echo ".message-title, .quick-toggle .quick-toggle-title { font-family: \"$SANS\", sans-serif; }"
  echo ".unlock-dialog-clock-time, .unlock-dialog-clock-date { font-family: \"$SERIF\", serif; }"
  cat <<'CSS'
/* smoked glass and amber type */
#panel { background-color: rgba(10, 9, 7, 0.82); }
#panel:overview { background-color: transparent; }
#panel .panel-button { color: #FFB84D; }
#panel .clock { letter-spacing: 2px; }
.quick-toggle:checked, .quick-toggle-menu-button:checked { background-color: #FFB000; color: #120C03; }
.quick-toggle:checked:hover, .quick-toggle-menu-button:checked:hover { background-color: #FFC233; }
.slider { -barlevel-active-background-color: #FFB000; }
.popup-menu-content, .quick-settings { background-color: #1A150F; border: 1px solid rgba(255, 176, 0, 0.22); }
/* streamline: pill-shaped dock, tiles, search and running marks */
.message { border-radius: 10px; box-shadow: inset 3px 0 0 #FFB000; }
#dash .dash-background { border-radius: 18px; background-color: rgba(255, 176, 0, 0.06); }
.overview-tile, .app-well-app .overview-icon, .grid-search-result .overview-icon { border-radius: 14px; }
.app-grid-running-dot, .app-well-app-running-dot { width: 14px; height: 3px; border-radius: 2px; background-color: #FFB000; }
.search-entry { border-radius: 18px; }
#overviewGroup { background-color: #050403; }
/* lock screen: the emblem keeps watch above the clock */
.unlock-dialog-clock {
  background-image: url("emblem-amber.svg"); background-repeat: no-repeat;
  background-size: 150px 165px; background-position: center top;
  padding-top: 200px; min-width: 560px;
}
.unlock-dialog-clock-time { font-weight: 500; color: #EDE3CC; }
.unlock-dialog-clock-date { font-style: italic; color: #FFB84D; }
.unlock-dialog-clock-hint { color: #A89A80; }
CSS
} > "$THEMES/$SHELL_THEME/gnome-shell/gnome-shell.css"
cat > "$THEMES/$SHELL_THEME/gnome-shell/emblem-amber.svg" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" width="712" height="791" viewBox="144.0 113.5 711.8 791.0"><defs><radialGradient id="e" r="1"><stop offset="0" stop-color="#FFD27A" stop-opacity="0.95"/><stop offset="0.4" stop-color="#FFB000" stop-opacity="0.45"/><stop offset="1" stop-color="#FFB000" stop-opacity="0"/></radialGradient><filter id="b" x="-10%" y="-10%" width="120%" height="120%"><feGaussianBlur stdDeviation="5"/></filter></defs><path d="M377.75 125.25 L370.25 127.75 L361.75 131.25 L354.25 135.00 L345.50 140.25 L337.25 146.25 L330.25 152.25 L321.50 161.25 L319.00 164.25 L318.75 165.50 L325.75 173.50 L331.00 181.00 L333.50 185.25 L338.25 195.50 L340.75 203.00 L342.75 211.75 L343.75 219.75 L343.75 224.00 L344.00 224.25 L343.75 231.75 L344.00 232.25 L356.50 233.00 L368.50 235.25 L378.75 238.75 L388.25 243.50 L395.25 248.00 L399.50 251.25 L408.50 259.75 L415.00 267.75 L420.50 276.50 L423.75 283.25 L427.50 294.00 L429.50 303.50 L430.25 309.50 L430.25 314.00 L430.50 314.25 L430.25 322.75 L428.75 333.25 L427.00 340.00 L423.00 350.75 L419.25 358.00 L415.00 364.50 L408.75 372.25 L402.75 378.25 L397.00 383.00 L391.25 387.00 L380.00 393.00 L369.50 396.75 L360.50 398.75 L354.25 399.50 L350.75 399.50 L350.50 399.75 L339.50 399.50 L333.25 398.75 L326.00 397.25 L314.25 393.25 L308.00 390.25 L302.00 386.75 L296.00 382.50 L291.75 379.00 L287.00 374.50 L280.50 367.00 L276.25 361.00 L273.25 356.00 L269.75 348.75 L267.00 341.25 L265.25 334.75 L264.00 328.00 L263.25 320.75 L263.25 313.75 L263.00 313.25 L262.25 313.00 L262.00 313.25 L253.00 313.25 L243.25 312.25 L235.00 310.50 L226.50 307.75 L215.75 302.75 L210.75 299.75 L203.75 294.75 L196.50 288.25 L195.75 288.00 L195.00 288.25 L189.50 293.00 L180.75 302.00 L173.75 310.75 L167.25 320.75 L163.00 328.75 L159.25 337.25 L155.50 348.25 L153.00 359.00 L151.50 369.50 L151.25 377.00 L151.00 377.25 L151.00 385.25 L151.25 385.50 L151.25 390.00 L152.00 397.25 L153.75 407.25 L155.50 414.25 L159.25 425.25 L164.25 436.25 L167.25 441.75 L172.00 449.25 L180.75 460.50 L189.25 469.25 L181.75 476.75 L177.50 481.75 L173.50 487.00 L169.00 493.75 L165.25 500.25 L161.00 509.00 L158.00 516.50 L155.00 526.00 L153.00 534.75 L151.75 543.00 L151.50 548.00 L151.25 548.25 L151.25 553.00 L151.00 553.25 L151.00 561.25 L151.25 561.50 L151.50 569.00 L153.00 579.50 L155.25 589.25 L157.00 595.00 L161.50 606.50 L165.75 615.00 L169.75 621.75 L174.00 628.00 L179.75 635.25 L184.25 640.25 L194.75 650.00 L196.00 650.25 L196.75 650.00 L199.50 647.25 L205.25 642.50 L211.00 638.50 L216.50 635.25 L226.25 630.75 L233.75 628.25 L242.75 626.25 L251.00 625.25 L262.25 625.25 L263.00 625.00 L263.25 624.50 L263.50 614.50 L265.50 602.50 L269.50 590.25 L274.50 580.25 L277.50 575.50 L282.00 569.50 L290.25 560.75 L299.25 553.50 L308.75 547.75 L319.75 543.00 L330.00 540.25 L341.25 538.75 L352.25 538.75 L359.50 539.50 L368.75 541.50 L377.75 544.75 L388.00 550.25 L397.00 557.00 L403.50 563.25 L409.00 569.75 L413.75 576.50 L418.25 584.25 L422.00 592.25 L426.25 604.00 L428.25 611.25 L430.50 622.50 L432.25 637.25 L432.50 644.00 L432.75 644.25 L432.75 650.50 L433.00 650.75 L433.00 664.25 L432.75 664.50 L432.50 674.50 L431.25 686.75 L428.00 705.00 L425.00 716.25 L422.75 723.00 L418.75 732.75 L415.50 739.25 L412.00 745.25 L406.75 752.75 L403.25 757.00 L397.75 762.75 L392.00 767.75 L384.50 773.00 L379.75 775.75 L373.50 778.75 L364.50 782.00 L358.75 783.50 L352.50 784.75 L344.00 785.75 L343.75 786.25 L343.75 788.75 L344.00 789.00 L343.75 798.25 L342.75 806.25 L340.75 815.00 L338.25 822.50 L336.25 827.25 L331.00 837.00 L325.75 844.50 L318.75 852.50 L319.00 853.75 L323.75 859.25 L334.50 869.50 L342.25 875.50 L354.25 883.00 L365.75 888.50 L377.00 892.50 L387.75 895.25 L396.75 896.75 L404.75 897.25 L405.00 897.50 L418.75 897.50 L419.00 897.25 L425.00 897.00 L439.50 894.50 L454.25 890.00 L467.25 884.25 L474.75 880.00 L481.25 875.75 L492.50 866.75 L499.75 859.50 L507.25 866.75 L513.50 872.00 L518.50 875.75 L527.50 881.50 L540.50 888.00 L545.50 890.00 L558.25 894.00 L566.25 895.75 L574.75 897.00 L580.75 897.25 L581.00 897.50 L594.75 897.50 L608.00 896.00 L622.00 892.75 L629.50 890.25 L638.00 886.75 L647.75 881.75 L657.50 875.50 L663.75 870.75 L669.50 865.75 L678.25 856.75 L680.75 853.75 L681.00 852.50 L675.00 845.75 L668.75 837.00 L666.25 832.75 L661.50 822.50 L659.00 815.00 L656.75 804.50 L656.00 798.00 L656.00 794.00 L655.75 793.75 L655.75 789.00 L656.00 788.75 L655.75 785.75 L644.50 784.25 L637.00 782.50 L630.75 780.50 L623.50 777.50 L617.75 774.50 L607.75 767.75 L599.25 760.00 L595.00 755.25 L590.25 749.00 L584.25 739.25 L581.00 732.75 L578.25 726.25 L573.25 711.00 L570.25 697.75 L568.00 682.50 L567.50 674.50 L567.25 674.25 L567.25 670.50 L567.00 670.25 L567.00 664.00 L566.75 663.75 L567.00 644.75 L567.25 644.50 L567.50 637.25 L569.00 624.25 L571.00 613.50 L572.50 607.50 L575.50 598.00 L577.75 592.25 L581.50 584.25 L584.75 578.50 L588.00 573.50 L592.75 567.25 L596.50 563.00 L602.75 557.00 L607.75 553.00 L613.75 549.00 L622.00 544.75 L625.75 543.25 L632.00 541.25 L640.25 539.50 L647.50 538.75 L658.50 538.75 L669.75 540.25 L676.00 541.75 L682.00 543.75 L688.50 546.50 L695.50 550.25 L702.25 554.75 L707.25 558.75 L714.50 565.75 L718.75 570.75 L722.25 575.50 L726.25 582.00 L730.25 590.25 L733.00 598.00 L734.50 603.50 L736.00 612.25 L736.75 625.00 L737.50 625.25 L748.75 625.25 L757.00 626.25 L766.00 628.25 L773.50 630.75 L783.25 635.25 L788.75 638.50 L795.50 643.25 L803.00 650.00 L803.75 650.25 L805.00 650.00 L811.75 644.00 L818.50 637.00 L827.00 626.25 L834.00 615.00 L838.25 606.50 L842.50 595.75 L844.50 589.25 L846.75 579.50 L848.25 569.00 L848.50 561.50 L848.75 561.25 L848.75 553.00 L848.50 552.75 L848.50 548.25 L848.25 548.00 L848.00 543.00 L845.75 530.00 L843.75 522.50 L840.75 513.75 L837.75 506.75 L834.25 499.75 L828.00 489.50 L819.75 478.75 L810.50 469.25 L817.00 462.75 L821.75 457.25 L826.00 451.75 L831.00 444.25 L835.50 436.25 L838.50 430.00 L841.00 424.00 L844.25 414.25 L846.50 405.00 L848.00 395.25 L848.50 390.25 L848.50 385.75 L848.75 385.50 L848.75 377.00 L848.50 376.75 L848.25 369.50 L847.00 360.25 L845.00 351.00 L843.25 345.00 L841.00 338.50 L837.00 329.25 L832.50 320.75 L827.75 313.25 L823.75 307.75 L817.00 299.75 L810.25 293.00 L806.00 289.25 L804.00 288.00 L803.25 288.25 L796.00 294.75 L789.00 299.75 L784.00 302.75 L773.25 307.75 L764.75 310.50 L756.50 312.25 L746.75 313.25 L737.50 313.25 L736.75 313.50 L736.00 326.25 L733.75 337.75 L730.00 348.75 L725.50 357.75 L718.50 368.00 L711.00 376.25 L701.75 384.00 L692.25 390.00 L685.50 393.25 L674.75 397.00 L666.50 398.75 L656.75 399.75 L645.50 399.50 L636.50 398.25 L628.50 396.25 L619.75 393.00 L608.50 387.00 L602.75 383.00 L596.75 378.00 L591.00 372.25 L587.00 367.50 L583.00 362.00 L579.25 355.75 L575.25 347.25 L572.75 340.00 L571.25 334.25 L570.00 327.25 L569.50 322.75 L569.25 314.25 L569.50 314.00 L569.75 307.00 L571.25 298.00 L572.75 292.25 L576.00 283.25 L579.25 276.50 L581.75 272.25 L587.00 264.75 L591.50 259.50 L596.50 254.50 L601.50 250.25 L609.00 245.00 L613.25 242.50 L621.00 238.75 L626.25 236.75 L632.25 235.00 L639.50 233.50 L646.00 232.75 L655.75 232.25 L656.00 231.75 L656.00 229.25 L655.75 229.00 L656.00 220.00 L657.00 211.75 L659.00 203.00 L661.50 195.50 L663.25 191.25 L668.75 181.00 L674.00 173.50 L681.00 165.50 L680.75 164.25 L676.00 158.75 L669.25 152.00 L661.25 145.25 L653.50 139.75 L645.50 135.00 L634.00 129.50 L622.00 125.25 L613.25 123.00 L603.25 121.25 L595.25 120.75 L595.00 120.50 L580.75 120.50 L580.50 120.75 L574.50 121.00 L561.25 123.25 L548.25 127.00 L536.00 132.00 L523.75 138.75 L516.75 143.50 L507.25 151.25 L500.00 158.50 L488.75 148.00 L481.25 142.25 L474.00 137.50 L467.75 134.00 L457.50 129.25 L452.25 127.25 L442.50 124.25 L433.50 122.25 L425.25 121.00 L419.25 120.75 L419.00 120.50 L404.75 120.50 L404.50 120.75 L396.50 121.25 L390.25 122.25Z M330.00 857.00 L330.75 856.75 L337.75 857.50 L348.75 857.75 L349.00 858.00 L359.25 857.75 L375.75 855.75 L383.50 854.25 L392.25 852.00 L400.75 849.25 L408.50 846.25 L420.25 840.50 L432.75 832.50 L443.75 823.50 L453.25 813.75 L462.50 802.00 L467.75 794.00 L472.50 785.75 L480.25 769.50 L486.50 752.75 L490.50 739.25 L492.75 730.25 L497.00 708.50 L499.75 688.00 L500.25 688.25 L501.00 696.50 L503.25 711.50 L507.25 731.25 L512.00 748.75 L515.50 759.25 L519.50 769.50 L527.00 785.25 L532.00 794.00 L536.75 801.25 L540.75 806.75 L546.50 813.75 L556.00 823.50 L567.00 832.50 L579.50 840.50 L591.25 846.25 L599.00 849.25 L607.50 852.00 L616.25 854.25 L624.00 855.75 L640.50 857.75 L650.75 858.00 L651.00 857.75 L662.00 857.50 L669.00 856.75 L669.75 857.00 L662.50 864.00 L656.00 869.25 L646.75 875.50 L635.50 881.50 L625.00 885.75 L614.75 888.75 L604.25 890.75 L597.50 891.50 L594.00 891.50 L593.75 891.75 L582.00 891.75 L568.25 890.25 L554.50 887.00 L543.50 883.00 L529.75 876.00 L520.00 869.50 L511.75 862.75 L502.75 853.75 L500.75 851.25 L500.00 851.00 L499.00 851.25 L497.00 853.75 L488.00 862.75 L479.75 869.50 L470.00 876.00 L458.50 882.00 L451.25 885.00 L437.75 889.00 L426.50 891.00 L418.00 891.50 L417.75 891.75 L406.00 891.75 L405.75 891.50 L402.25 891.50 L395.50 890.75 L383.00 888.25 L372.00 884.75 L364.25 881.50 L358.25 878.50 L351.00 874.25 L340.25 866.50 L334.75 861.75Z M655.50 472.00 L655.75 472.25 L661.75 472.25 L662.00 472.50 L665.25 472.50 L672.75 473.25 L685.50 475.50 L695.25 478.00 L703.75 480.75 L715.25 485.50 L729.50 493.00 L740.50 500.25 L751.25 508.75 L757.75 514.75 L764.25 521.50 L770.25 528.50 L775.00 534.75 L783.25 547.50 L789.25 559.00 L794.75 572.50 L799.25 588.00 L801.50 599.75 L803.00 614.50 L803.00 630.00 L802.75 630.25 L802.25 639.25 L801.75 640.75 L796.00 636.25 L789.00 631.75 L780.75 627.50 L775.25 625.25 L766.75 622.50 L759.00 620.75 L749.50 619.50 L742.50 619.25 L741.50 609.25 L740.50 603.50 L739.00 597.50 L736.75 590.75 L733.75 583.75 L730.75 578.00 L726.00 570.50 L723.00 566.50 L718.50 561.25 L714.00 556.75 L707.50 551.25 L700.25 546.25 L695.50 543.50 L688.75 540.25 L683.00 538.00 L675.75 535.75 L667.75 534.00 L662.25 533.25 L646.25 533.00 L639.75 533.75 L633.25 535.00 L624.00 537.75 L619.00 539.75 L612.00 543.25 L602.50 549.50 L598.25 553.00 L592.75 558.25 L587.50 564.25 L583.75 569.25 L577.25 579.75 L571.50 592.00 L566.75 606.25 L565.25 612.25 L563.25 623.00 L561.25 643.00 L561.00 666.50 L561.25 666.75 L561.25 671.75 L561.50 672.00 L561.50 675.50 L562.50 685.75 L563.75 694.75 L565.50 704.00 L569.00 717.50 L571.50 725.00 L575.25 734.25 L579.75 743.25 L583.00 748.75 L589.75 758.25 L595.75 765.00 L602.00 770.75 L608.25 775.50 L616.00 780.25 L621.00 782.75 L629.75 786.25 L636.25 788.25 L650.00 791.00 L650.25 799.25 L651.00 805.75 L653.25 816.25 L655.25 822.50 L657.75 828.75 L661.75 836.75 L665.75 843.25 L671.25 850.50 L670.50 851.00 L661.50 851.50 L661.25 851.75 L646.25 852.25 L646.00 852.00 L641.25 852.00 L629.25 850.75 L617.00 848.50 L610.00 846.75 L602.00 844.25 L595.50 841.75 L581.75 835.00 L571.25 828.25 L560.50 819.50 L552.50 811.50 L547.75 806.00 L541.00 797.00 L537.25 791.25 L533.00 784.00 L528.50 775.25 L521.75 759.25 L518.00 748.25 L515.00 738.00 L511.00 721.00 L507.00 697.25 L504.50 673.50 L503.75 658.75 L503.50 658.50 L503.50 653.50 L503.25 653.25 L503.25 646.50 L503.00 646.25 L502.75 617.25 L503.00 617.00 L503.00 612.25 L503.25 612.00 L503.75 604.25 L505.25 594.50 L506.75 587.50 L509.25 578.25 L511.50 571.50 L516.75 558.75 L522.75 547.25 L531.25 534.25 L540.50 522.75 L550.75 512.25 L562.00 502.75 L573.50 494.75 L583.50 489.00 L592.25 484.75 L599.50 481.75 L613.25 477.25 L628.25 474.00 L640.50 472.50 L652.75 472.25 L653.00 472.00 L655.25 472.25Z M610.00 472.25 L600.50 475.25 L592.75 478.25 L586.50 481.00 L576.75 486.00 L568.00 491.25 L560.75 496.25 L552.75 502.50 L546.25 508.25 L539.00 515.50 L532.00 523.50 L525.00 532.75 L520.25 540.00 L515.75 547.75 L511.00 557.25 L506.25 568.75 L503.25 578.50 L503.00 578.75 L502.75 578.50 L502.75 527.50 L504.00 518.25 L505.25 513.25 L506.75 509.00 L510.25 501.75 L515.75 493.75 L522.75 486.50 L531.25 480.25 L538.00 476.75 L544.00 474.50 L551.75 472.75 L559.50 472.00 L609.75 472.00Z M389.75 472.25 L390.00 472.00 L440.25 472.00 L448.00 472.75 L455.75 474.50 L461.75 476.75 L470.50 481.50 L477.00 486.50 L484.00 493.75 L489.50 501.75 L491.25 505.00 L493.75 511.00 L496.00 519.25 L497.00 527.25 L497.00 578.50 L496.75 578.75 L496.50 578.50 L494.50 571.50 L489.00 557.75 L483.75 547.25 L479.50 540.00 L474.75 532.75 L467.75 523.50 L460.75 515.50 L453.50 508.25 L447.00 502.50 L439.00 496.25 L431.75 491.25 L423.00 486.00 L413.25 481.00 L407.00 478.25 L399.25 475.25Z M344.25 472.00 L344.50 472.25 L346.75 472.00 L347.00 472.25 L359.25 472.50 L371.50 474.00 L386.50 477.25 L400.25 481.75 L410.75 486.25 L419.50 490.75 L426.25 494.75 L438.75 503.50 L449.00 512.25 L459.25 522.75 L469.25 535.25 L477.00 547.25 L483.25 559.25 L488.25 571.50 L490.75 579.00 L493.25 588.50 L494.75 595.75 L496.00 604.25 L496.75 612.00 L496.75 616.75 L497.00 617.00 L496.75 646.75 L496.50 647.00 L496.50 653.25 L496.25 653.50 L495.50 670.25 L492.75 697.25 L489.25 718.50 L484.75 738.00 L479.00 756.50 L473.00 771.50 L468.25 781.25 L463.75 789.25 L456.25 800.50 L447.25 811.50 L439.25 819.50 L433.75 824.25 L426.75 829.50 L418.00 835.00 L404.25 841.75 L397.75 844.25 L389.75 846.75 L380.50 849.00 L370.50 850.75 L358.50 852.00 L353.75 852.00 L353.50 852.25 L338.50 851.75 L338.25 851.50 L329.25 851.00 L328.50 850.50 L334.00 843.25 L338.00 836.75 L342.00 828.75 L344.50 822.50 L346.50 816.25 L348.25 808.75 L349.50 799.25 L349.75 791.00 L363.50 788.25 L370.00 786.25 L378.75 782.75 L383.75 780.25 L391.50 775.50 L397.75 770.75 L404.25 764.75 L410.00 758.25 L413.75 753.25 L418.00 746.75 L422.50 738.50 L428.25 725.00 L430.75 717.50 L434.25 704.00 L437.00 688.00 L438.25 675.50 L438.50 666.75 L438.75 666.50 L438.50 643.00 L436.75 624.75 L434.50 612.25 L432.75 605.25 L428.75 593.25 L422.50 579.75 L416.00 569.25 L412.25 564.25 L407.00 558.25 L401.50 553.00 L397.25 549.50 L388.25 543.50 L380.75 539.75 L375.75 537.75 L366.50 535.00 L360.00 533.75 L353.50 533.00 L337.50 533.25 L332.00 534.00 L324.00 535.75 L312.75 539.50 L304.25 543.50 L299.50 546.25 L292.25 551.25 L285.75 556.75 L281.50 561.00 L276.75 566.50 L273.75 570.50 L269.00 578.00 L266.00 583.75 L263.00 590.75 L261.00 596.75 L259.25 603.50 L258.25 609.25 L257.25 619.25 L250.25 619.50 L240.75 620.75 L231.25 623.00 L224.50 625.25 L219.00 627.50 L210.75 631.75 L203.75 636.25 L198.00 640.75 L197.50 639.25 L197.00 630.25 L196.75 630.00 L196.75 614.75 L197.00 614.50 L197.00 610.50 L198.00 601.50 L200.75 587.00 L202.75 579.50 L205.75 570.50 L210.75 558.50 L214.00 552.00 L218.75 543.75 L227.75 530.75 L235.50 521.50 L246.00 511.00 L253.00 505.00 L259.25 500.25 L270.25 493.00 L284.50 485.50 L296.75 480.50 L304.50 478.00 L314.25 475.50 L329.25 473.00 L337.75 472.50 L338.00 472.25 L344.00 472.25Z M499.75 427.75 L500.25 428.00 L502.25 433.75 L506.25 441.50 L512.00 449.50 L517.25 455.00 L523.00 459.75 L528.75 463.50 L535.75 467.00 L541.75 469.25 L535.50 471.50 L529.00 474.75 L524.25 477.75 L518.25 482.50 L513.00 487.75 L509.00 492.75 L506.50 496.50 L502.75 503.50 L500.00 510.50 L499.50 510.25 L497.00 503.50 L493.25 496.50 L488.25 489.50 L481.25 482.25 L477.25 479.00 L470.75 474.75 L464.25 471.50 L458.00 469.25 L465.75 466.25 L471.00 463.50 L475.75 460.50 L482.25 455.25 L487.75 449.50 L493.50 441.50 L496.50 436.00Z M511.25 381.75 L515.25 389.75 L520.00 398.00 L525.25 406.00 L529.50 411.75 L535.25 418.75 L541.25 425.25 L552.00 435.25 L557.25 439.50 L566.25 446.00 L578.75 453.50 L591.75 459.75 L602.25 463.75 L609.50 466.00 L609.25 466.25 L556.50 466.25 L552.25 465.75 L543.50 463.75 L536.00 460.75 L531.00 458.00 L524.00 453.00 L516.25 445.25 L510.75 437.50 L506.50 428.75 L505.00 424.25 L503.50 417.75 L502.75 411.00 L502.75 396.00 L508.25 387.25Z M491.50 387.25 L497.00 396.00 L497.00 411.00 L496.25 417.75 L494.75 424.25 L493.25 428.75 L489.75 436.25 L486.25 441.75 L483.50 445.25 L475.75 453.00 L468.75 458.00 L463.25 461.00 L456.25 463.75 L447.50 465.75 L443.25 466.25 L390.50 466.25 L390.25 466.00 L397.50 463.75 L408.00 459.75 L421.00 453.50 L434.25 445.50 L447.75 435.25 L459.00 424.75 L464.50 418.75 L470.25 411.75 L474.50 406.00 L479.75 398.00 L484.50 389.75 L488.50 381.75Z M808.25 299.50 L815.00 306.50 L821.75 315.00 L829.00 326.50 L834.50 338.00 L838.50 349.50 L841.00 360.00 L842.50 370.75 L842.75 380.50 L843.00 380.75 L842.50 392.00 L840.50 405.00 L837.25 417.00 L833.00 428.00 L827.00 439.50 L819.50 450.50 L813.00 458.25 L802.00 469.00 L802.25 470.00 L810.25 477.25 L819.00 487.25 L825.50 496.50 L830.00 504.25 L834.75 514.50 L838.75 526.25 L841.00 536.00 L842.75 549.50 L842.75 556.50 L843.00 556.75 L842.75 564.75 L841.50 575.50 L838.75 588.00 L835.25 598.50 L829.50 611.00 L824.75 619.00 L817.25 629.25 L808.25 639.00 L808.00 638.25 L808.50 635.25 L808.75 625.50 L809.00 625.25 L808.50 609.25 L806.50 594.00 L804.00 582.75 L800.25 570.50 L795.00 557.50 L788.75 545.25 L785.00 539.00 L779.25 530.50 L773.25 522.75 L763.25 511.75 L752.50 502.00 L743.75 495.25 L738.25 491.50 L724.50 483.50 L713.75 478.50 L698.50 473.00 L683.75 469.25 L684.75 468.75 L689.00 468.00 L696.50 466.00 L708.50 462.00 L720.75 456.75 L728.50 452.75 L735.75 448.50 L748.00 440.00 L759.25 430.50 L769.75 419.75 L779.00 408.25 L786.50 397.00 L794.50 382.00 L798.75 372.00 L803.50 357.50 L806.75 343.00 L808.50 329.25 L809.00 313.25 L808.75 313.00 L808.50 303.25 L808.00 300.25Z M191.50 299.50 L191.75 300.25 L191.25 303.25 L191.00 313.00 L190.75 313.25 L191.00 314.00 L190.75 317.75 L191.00 318.00 L191.25 329.00 L193.25 344.25 L196.00 356.50 L200.00 369.25 L205.25 382.00 L211.50 394.00 L215.75 401.00 L220.75 408.25 L230.00 419.75 L240.25 430.25 L251.75 440.00 L264.00 448.50 L271.25 452.75 L279.00 456.75 L291.25 462.00 L303.25 466.00 L310.75 468.00 L315.00 468.75 L316.00 469.25 L301.25 473.00 L287.25 478.00 L275.25 483.50 L261.50 491.50 L251.00 499.00 L241.50 507.00 L231.50 517.00 L226.50 522.75 L220.50 530.50 L213.50 541.00 L209.75 547.50 L205.00 557.00 L199.50 570.50 L195.75 582.75 L193.25 594.00 L191.25 609.25 L190.75 623.75 L191.00 624.00 L191.25 635.25 L191.75 638.25 L191.50 639.00 L183.75 630.75 L176.50 621.25 L171.50 613.25 L167.25 605.00 L163.75 596.50 L161.00 588.00 L158.75 578.25 L157.00 564.50 L157.00 549.75 L158.75 536.00 L161.75 523.75 L166.50 511.00 L173.00 498.50 L180.75 487.25 L189.75 477.00 L197.75 469.50 L197.50 468.50 L194.00 465.50 L186.75 458.25 L183.25 454.25 L177.50 446.75 L170.75 436.00 L165.25 424.50 L161.25 413.00 L158.50 401.00 L157.00 388.75 L157.00 373.75 L158.25 363.00 L161.25 349.50 L164.75 339.25 L170.75 326.50 L177.50 315.75 L184.75 306.50Z M619.75 170.25 L621.00 172.75 L622.75 179.25 L622.75 186.00 L622.25 188.75 L620.75 193.25 L618.50 197.25 L617.00 199.25 L613.25 203.00 L609.75 205.50 L605.00 207.75 L601.00 208.75 L594.00 209.00 L589.75 208.25 L586.75 207.25 L580.75 203.75 L576.75 200.00 L573.50 195.50 L571.25 190.25 L575.75 187.25 L582.50 183.50 L583.00 183.75 L584.75 187.25 L587.00 189.50 L590.25 191.25 L593.00 192.00 L596.75 192.00 L601.25 190.50 L602.75 189.50 L605.00 187.25 L607.25 182.75 L607.50 177.00 L606.25 173.50 L607.75 172.75 L618.75 169.75Z M380.00 170.25 L381.00 169.75 L389.50 172.00 L393.50 173.50 L392.25 177.00 L392.50 182.75 L394.75 187.25 L397.00 189.50 L398.50 190.50 L403.00 192.00 L406.75 192.00 L409.50 191.25 L412.75 189.50 L415.00 187.25 L416.75 183.75 L417.25 183.50 L424.00 187.25 L428.50 190.25 L426.25 195.50 L423.00 200.00 L419.00 203.75 L416.00 205.75 L413.00 207.25 L410.00 208.25 L405.75 209.00 L398.75 208.75 L394.75 207.75 L390.00 205.50 L386.50 203.00 L382.75 199.25 L379.75 194.75 L378.00 190.50 L377.00 185.75 L377.00 179.50 L377.75 175.75Z M646.50 166.00 L659.25 166.00 L659.50 166.25 L669.25 166.75 L671.50 167.25 L665.75 174.75 L661.75 181.25 L657.75 189.25 L655.25 195.50 L653.25 201.75 L651.50 209.25 L650.25 218.75 L650.00 226.50 L648.25 227.00 L642.50 227.25 L633.75 228.75 L626.25 230.75 L616.25 234.50 L607.50 239.00 L602.00 242.50 L595.75 247.25 L591.75 250.75 L585.25 257.50 L577.75 267.50 L574.50 273.00 L571.25 279.50 L569.25 284.25 L566.25 293.75 L565.00 299.25 L564.00 306.00 L563.75 312.00 L563.50 312.25 L563.50 320.00 L565.00 333.00 L567.50 343.00 L571.00 352.25 L577.25 364.00 L583.75 373.00 L592.25 382.00 L601.25 389.25 L611.50 395.50 L621.75 400.00 L627.75 402.00 L634.75 403.75 L640.25 404.75 L648.00 405.25 L648.25 405.50 L661.25 405.25 L667.25 404.50 L674.50 403.00 L683.50 400.25 L690.25 397.50 L696.25 394.50 L700.50 392.00 L708.00 386.75 L712.25 383.25 L720.00 375.50 L725.75 368.25 L731.25 359.50 L734.75 352.50 L737.00 347.00 L739.50 339.00 L741.00 332.25 L742.50 319.00 L751.25 318.75 L758.50 317.75 L765.50 316.25 L774.25 313.50 L780.50 311.00 L789.25 306.50 L796.25 302.00 L801.50 297.75 L802.00 298.00 L802.75 308.00 L803.00 308.25 L803.00 324.00 L802.75 324.25 L802.50 330.75 L801.25 340.25 L798.50 353.50 L794.25 367.25 L788.75 380.50 L782.75 391.75 L774.75 404.00 L765.75 415.25 L754.75 426.50 L743.75 435.75 L731.00 444.50 L718.25 451.50 L705.50 457.00 L691.25 461.50 L675.50 464.75 L660.25 466.25 L645.50 466.25 L645.25 466.00 L636.25 465.50 L627.25 464.25 L611.75 460.75 L601.75 457.50 L590.25 452.75 L582.25 448.75 L572.50 443.00 L565.50 438.25 L554.75 429.75 L549.25 424.75 L539.25 414.25 L530.75 403.50 L524.00 393.25 L519.50 385.25 L514.75 375.00 L514.75 374.00 L516.25 371.00 L520.50 359.75 L522.75 352.25 L524.75 343.50 L526.00 335.00 L526.25 327.75 L526.50 327.50 L526.50 269.50 L528.00 256.75 L530.00 247.75 L533.25 237.50 L535.75 231.50 L541.75 220.25 L547.50 212.00 L552.75 205.75 L558.50 200.00 L566.00 193.75 L566.50 194.00 L569.50 200.25 L572.75 204.50 L577.50 208.75 L580.25 210.50 L585.00 212.75 L589.00 214.00 L593.25 214.75 L599.75 214.75 L605.00 213.75 L611.50 211.25 L616.25 208.25 L621.00 203.75 L624.50 198.75 L626.25 195.25 L627.50 191.75 L628.50 187.00 L628.75 181.00 L627.75 174.50 L625.50 168.75 L626.25 168.25 L632.25 167.25 L642.25 166.25 L646.25 166.25Z M340.50 166.00 L357.50 166.25 L367.50 167.25 L374.00 168.50 L374.25 169.00 L373.25 170.75 L371.75 175.50 L371.00 181.00 L371.25 187.00 L373.00 194.00 L375.25 198.75 L378.75 203.75 L383.50 208.25 L389.25 211.75 L394.75 213.75 L400.00 214.75 L408.25 214.50 L416.00 212.25 L422.25 208.75 L427.25 204.25 L430.75 199.50 L433.25 194.00 L433.75 193.75 L441.25 200.00 L447.00 205.75 L454.50 215.00 L460.50 224.50 L465.00 233.75 L469.00 245.00 L471.75 256.75 L473.25 269.25 L473.25 327.50 L473.50 327.75 L473.75 335.00 L475.00 343.50 L477.50 354.00 L481.50 366.00 L485.25 374.50 L482.75 380.25 L476.50 392.00 L470.75 401.00 L464.25 409.75 L458.50 416.50 L450.25 425.00 L441.75 432.50 L432.50 439.50 L425.25 444.25 L417.50 448.75 L405.00 454.75 L394.50 458.75 L383.25 462.00 L372.50 464.25 L363.50 465.50 L354.50 466.00 L354.25 466.25 L339.50 466.25 L324.25 464.75 L308.50 461.50 L294.25 457.00 L281.00 451.25 L268.75 444.50 L256.00 435.75 L245.00 426.50 L234.25 415.50 L225.00 404.00 L217.00 391.75 L211.25 381.00 L205.50 367.25 L201.25 353.50 L198.50 340.25 L197.25 330.75 L197.00 324.00 L196.75 323.75 L196.75 308.50 L197.00 308.25 L197.50 299.25 L198.00 297.75 L203.50 302.00 L210.50 306.50 L219.25 311.00 L225.50 313.50 L234.25 316.25 L241.25 317.75 L248.50 318.75 L257.25 319.00 L257.50 319.25 L258.00 327.25 L259.50 336.00 L261.00 341.75 L265.00 352.50 L269.50 361.25 L274.00 368.25 L278.25 373.75 L287.25 383.00 L291.75 386.75 L299.25 392.00 L303.50 394.50 L311.75 398.50 L316.25 400.25 L325.25 403.00 L332.50 404.50 L338.50 405.25 L351.50 405.50 L362.50 404.25 L372.00 402.00 L383.00 398.00 L394.00 392.25 L403.75 385.25 L412.75 376.75 L420.00 367.75 L425.00 359.75 L430.50 348.00 L433.25 339.50 L434.75 333.00 L436.25 320.00 L436.00 308.50 L434.25 296.75 L430.50 284.25 L428.50 279.50 L424.00 270.75 L417.75 261.50 L412.25 255.00 L408.00 250.75 L399.50 243.75 L390.50 238.00 L383.50 234.50 L377.25 232.00 L366.00 228.75 L359.25 227.50 L351.50 227.00 L349.75 226.50 L349.50 218.50 L348.25 209.25 L346.50 201.75 L344.50 195.50 L342.00 189.25 L338.00 181.25 L333.50 174.00 L328.25 167.25 L330.50 166.75 L340.25 166.25Z M354.25 141.75 L364.25 136.50 L373.25 132.75 L383.00 129.75 L392.25 127.75 L405.75 126.25 L418.00 126.25 L431.50 127.75 L441.75 130.00 L451.25 133.00 L458.50 136.00 L468.75 141.25 L476.25 146.00 L483.00 151.00 L491.75 158.75 L499.00 166.75 L500.00 167.00 L500.75 166.75 L506.50 160.25 L511.75 155.25 L520.00 148.50 L531.00 141.25 L543.50 135.00 L555.25 130.75 L568.25 127.75 L581.75 126.25 L594.00 126.25 L594.25 126.50 L602.50 127.00 L613.75 129.00 L626.50 132.75 L635.00 136.25 L644.25 141.00 L653.25 146.75 L662.50 154.00 L669.50 160.75 L667.75 161.00 L660.25 160.25 L645.50 160.25 L645.25 160.50 L641.50 160.50 L631.75 161.50 L622.75 163.00 L613.00 165.25 L607.00 167.00 L594.25 171.50 L586.25 175.00 L577.00 179.75 L569.00 184.50 L561.75 189.50 L554.00 196.00 L549.00 201.00 L541.00 210.75 L535.50 219.25 L530.00 230.00 L525.75 241.25 L523.25 250.50 L521.75 258.75 L520.75 268.00 L520.75 274.00 L520.50 274.25 L520.50 331.25 L519.25 341.00 L515.75 355.25 L510.75 369.00 L504.50 382.00 L501.25 387.50 L499.75 389.25 L493.50 378.75 L488.50 367.75 L484.00 355.25 L481.50 346.00 L480.00 337.75 L479.25 331.00 L479.25 273.25 L479.00 273.00 L479.00 267.75 L478.75 267.50 L478.50 262.25 L476.50 250.50 L474.00 241.25 L469.75 230.00 L465.00 220.50 L460.00 212.50 L454.50 205.25 L450.75 201.00 L443.25 193.75 L437.00 188.75 L428.75 183.25 L420.00 178.25 L410.25 173.50 L400.25 169.50 L390.25 166.25 L378.25 163.25 L369.75 161.75 L354.25 160.25 L339.50 160.25 L332.00 161.00 L330.25 160.75 L335.00 156.00 L342.75 149.50Z" fill="#FFB000" fill-rule="evenodd" filter="url(#b)" opacity="0.5"/><path d="M377.75 125.25 L370.25 127.75 L361.75 131.25 L354.25 135.00 L345.50 140.25 L337.25 146.25 L330.25 152.25 L321.50 161.25 L319.00 164.25 L318.75 165.50 L325.75 173.50 L331.00 181.00 L333.50 185.25 L338.25 195.50 L340.75 203.00 L342.75 211.75 L343.75 219.75 L343.75 224.00 L344.00 224.25 L343.75 231.75 L344.00 232.25 L356.50 233.00 L368.50 235.25 L378.75 238.75 L388.25 243.50 L395.25 248.00 L399.50 251.25 L408.50 259.75 L415.00 267.75 L420.50 276.50 L423.75 283.25 L427.50 294.00 L429.50 303.50 L430.25 309.50 L430.25 314.00 L430.50 314.25 L430.25 322.75 L428.75 333.25 L427.00 340.00 L423.00 350.75 L419.25 358.00 L415.00 364.50 L408.75 372.25 L402.75 378.25 L397.00 383.00 L391.25 387.00 L380.00 393.00 L369.50 396.75 L360.50 398.75 L354.25 399.50 L350.75 399.50 L350.50 399.75 L339.50 399.50 L333.25 398.75 L326.00 397.25 L314.25 393.25 L308.00 390.25 L302.00 386.75 L296.00 382.50 L291.75 379.00 L287.00 374.50 L280.50 367.00 L276.25 361.00 L273.25 356.00 L269.75 348.75 L267.00 341.25 L265.25 334.75 L264.00 328.00 L263.25 320.75 L263.25 313.75 L263.00 313.25 L262.25 313.00 L262.00 313.25 L253.00 313.25 L243.25 312.25 L235.00 310.50 L226.50 307.75 L215.75 302.75 L210.75 299.75 L203.75 294.75 L196.50 288.25 L195.75 288.00 L195.00 288.25 L189.50 293.00 L180.75 302.00 L173.75 310.75 L167.25 320.75 L163.00 328.75 L159.25 337.25 L155.50 348.25 L153.00 359.00 L151.50 369.50 L151.25 377.00 L151.00 377.25 L151.00 385.25 L151.25 385.50 L151.25 390.00 L152.00 397.25 L153.75 407.25 L155.50 414.25 L159.25 425.25 L164.25 436.25 L167.25 441.75 L172.00 449.25 L180.75 460.50 L189.25 469.25 L181.75 476.75 L177.50 481.75 L173.50 487.00 L169.00 493.75 L165.25 500.25 L161.00 509.00 L158.00 516.50 L155.00 526.00 L153.00 534.75 L151.75 543.00 L151.50 548.00 L151.25 548.25 L151.25 553.00 L151.00 553.25 L151.00 561.25 L151.25 561.50 L151.50 569.00 L153.00 579.50 L155.25 589.25 L157.00 595.00 L161.50 606.50 L165.75 615.00 L169.75 621.75 L174.00 628.00 L179.75 635.25 L184.25 640.25 L194.75 650.00 L196.00 650.25 L196.75 650.00 L199.50 647.25 L205.25 642.50 L211.00 638.50 L216.50 635.25 L226.25 630.75 L233.75 628.25 L242.75 626.25 L251.00 625.25 L262.25 625.25 L263.00 625.00 L263.25 624.50 L263.50 614.50 L265.50 602.50 L269.50 590.25 L274.50 580.25 L277.50 575.50 L282.00 569.50 L290.25 560.75 L299.25 553.50 L308.75 547.75 L319.75 543.00 L330.00 540.25 L341.25 538.75 L352.25 538.75 L359.50 539.50 L368.75 541.50 L377.75 544.75 L388.00 550.25 L397.00 557.00 L403.50 563.25 L409.00 569.75 L413.75 576.50 L418.25 584.25 L422.00 592.25 L426.25 604.00 L428.25 611.25 L430.50 622.50 L432.25 637.25 L432.50 644.00 L432.75 644.25 L432.75 650.50 L433.00 650.75 L433.00 664.25 L432.75 664.50 L432.50 674.50 L431.25 686.75 L428.00 705.00 L425.00 716.25 L422.75 723.00 L418.75 732.75 L415.50 739.25 L412.00 745.25 L406.75 752.75 L403.25 757.00 L397.75 762.75 L392.00 767.75 L384.50 773.00 L379.75 775.75 L373.50 778.75 L364.50 782.00 L358.75 783.50 L352.50 784.75 L344.00 785.75 L343.75 786.25 L343.75 788.75 L344.00 789.00 L343.75 798.25 L342.75 806.25 L340.75 815.00 L338.25 822.50 L336.25 827.25 L331.00 837.00 L325.75 844.50 L318.75 852.50 L319.00 853.75 L323.75 859.25 L334.50 869.50 L342.25 875.50 L354.25 883.00 L365.75 888.50 L377.00 892.50 L387.75 895.25 L396.75 896.75 L404.75 897.25 L405.00 897.50 L418.75 897.50 L419.00 897.25 L425.00 897.00 L439.50 894.50 L454.25 890.00 L467.25 884.25 L474.75 880.00 L481.25 875.75 L492.50 866.75 L499.75 859.50 L507.25 866.75 L513.50 872.00 L518.50 875.75 L527.50 881.50 L540.50 888.00 L545.50 890.00 L558.25 894.00 L566.25 895.75 L574.75 897.00 L580.75 897.25 L581.00 897.50 L594.75 897.50 L608.00 896.00 L622.00 892.75 L629.50 890.25 L638.00 886.75 L647.75 881.75 L657.50 875.50 L663.75 870.75 L669.50 865.75 L678.25 856.75 L680.75 853.75 L681.00 852.50 L675.00 845.75 L668.75 837.00 L666.25 832.75 L661.50 822.50 L659.00 815.00 L656.75 804.50 L656.00 798.00 L656.00 794.00 L655.75 793.75 L655.75 789.00 L656.00 788.75 L655.75 785.75 L644.50 784.25 L637.00 782.50 L630.75 780.50 L623.50 777.50 L617.75 774.50 L607.75 767.75 L599.25 760.00 L595.00 755.25 L590.25 749.00 L584.25 739.25 L581.00 732.75 L578.25 726.25 L573.25 711.00 L570.25 697.75 L568.00 682.50 L567.50 674.50 L567.25 674.25 L567.25 670.50 L567.00 670.25 L567.00 664.00 L566.75 663.75 L567.00 644.75 L567.25 644.50 L567.50 637.25 L569.00 624.25 L571.00 613.50 L572.50 607.50 L575.50 598.00 L577.75 592.25 L581.50 584.25 L584.75 578.50 L588.00 573.50 L592.75 567.25 L596.50 563.00 L602.75 557.00 L607.75 553.00 L613.75 549.00 L622.00 544.75 L625.75 543.25 L632.00 541.25 L640.25 539.50 L647.50 538.75 L658.50 538.75 L669.75 540.25 L676.00 541.75 L682.00 543.75 L688.50 546.50 L695.50 550.25 L702.25 554.75 L707.25 558.75 L714.50 565.75 L718.75 570.75 L722.25 575.50 L726.25 582.00 L730.25 590.25 L733.00 598.00 L734.50 603.50 L736.00 612.25 L736.75 625.00 L737.50 625.25 L748.75 625.25 L757.00 626.25 L766.00 628.25 L773.50 630.75 L783.25 635.25 L788.75 638.50 L795.50 643.25 L803.00 650.00 L803.75 650.25 L805.00 650.00 L811.75 644.00 L818.50 637.00 L827.00 626.25 L834.00 615.00 L838.25 606.50 L842.50 595.75 L844.50 589.25 L846.75 579.50 L848.25 569.00 L848.50 561.50 L848.75 561.25 L848.75 553.00 L848.50 552.75 L848.50 548.25 L848.25 548.00 L848.00 543.00 L845.75 530.00 L843.75 522.50 L840.75 513.75 L837.75 506.75 L834.25 499.75 L828.00 489.50 L819.75 478.75 L810.50 469.25 L817.00 462.75 L821.75 457.25 L826.00 451.75 L831.00 444.25 L835.50 436.25 L838.50 430.00 L841.00 424.00 L844.25 414.25 L846.50 405.00 L848.00 395.25 L848.50 390.25 L848.50 385.75 L848.75 385.50 L848.75 377.00 L848.50 376.75 L848.25 369.50 L847.00 360.25 L845.00 351.00 L843.25 345.00 L841.00 338.50 L837.00 329.25 L832.50 320.75 L827.75 313.25 L823.75 307.75 L817.00 299.75 L810.25 293.00 L806.00 289.25 L804.00 288.00 L803.25 288.25 L796.00 294.75 L789.00 299.75 L784.00 302.75 L773.25 307.75 L764.75 310.50 L756.50 312.25 L746.75 313.25 L737.50 313.25 L736.75 313.50 L736.00 326.25 L733.75 337.75 L730.00 348.75 L725.50 357.75 L718.50 368.00 L711.00 376.25 L701.75 384.00 L692.25 390.00 L685.50 393.25 L674.75 397.00 L666.50 398.75 L656.75 399.75 L645.50 399.50 L636.50 398.25 L628.50 396.25 L619.75 393.00 L608.50 387.00 L602.75 383.00 L596.75 378.00 L591.00 372.25 L587.00 367.50 L583.00 362.00 L579.25 355.75 L575.25 347.25 L572.75 340.00 L571.25 334.25 L570.00 327.25 L569.50 322.75 L569.25 314.25 L569.50 314.00 L569.75 307.00 L571.25 298.00 L572.75 292.25 L576.00 283.25 L579.25 276.50 L581.75 272.25 L587.00 264.75 L591.50 259.50 L596.50 254.50 L601.50 250.25 L609.00 245.00 L613.25 242.50 L621.00 238.75 L626.25 236.75 L632.25 235.00 L639.50 233.50 L646.00 232.75 L655.75 232.25 L656.00 231.75 L656.00 229.25 L655.75 229.00 L656.00 220.00 L657.00 211.75 L659.00 203.00 L661.50 195.50 L663.25 191.25 L668.75 181.00 L674.00 173.50 L681.00 165.50 L680.75 164.25 L676.00 158.75 L669.25 152.00 L661.25 145.25 L653.50 139.75 L645.50 135.00 L634.00 129.50 L622.00 125.25 L613.25 123.00 L603.25 121.25 L595.25 120.75 L595.00 120.50 L580.75 120.50 L580.50 120.75 L574.50 121.00 L561.25 123.25 L548.25 127.00 L536.00 132.00 L523.75 138.75 L516.75 143.50 L507.25 151.25 L500.00 158.50 L488.75 148.00 L481.25 142.25 L474.00 137.50 L467.75 134.00 L457.50 129.25 L452.25 127.25 L442.50 124.25 L433.50 122.25 L425.25 121.00 L419.25 120.75 L419.00 120.50 L404.75 120.50 L404.50 120.75 L396.50 121.25 L390.25 122.25Z M330.00 857.00 L330.75 856.75 L337.75 857.50 L348.75 857.75 L349.00 858.00 L359.25 857.75 L375.75 855.75 L383.50 854.25 L392.25 852.00 L400.75 849.25 L408.50 846.25 L420.25 840.50 L432.75 832.50 L443.75 823.50 L453.25 813.75 L462.50 802.00 L467.75 794.00 L472.50 785.75 L480.25 769.50 L486.50 752.75 L490.50 739.25 L492.75 730.25 L497.00 708.50 L499.75 688.00 L500.25 688.25 L501.00 696.50 L503.25 711.50 L507.25 731.25 L512.00 748.75 L515.50 759.25 L519.50 769.50 L527.00 785.25 L532.00 794.00 L536.75 801.25 L540.75 806.75 L546.50 813.75 L556.00 823.50 L567.00 832.50 L579.50 840.50 L591.25 846.25 L599.00 849.25 L607.50 852.00 L616.25 854.25 L624.00 855.75 L640.50 857.75 L650.75 858.00 L651.00 857.75 L662.00 857.50 L669.00 856.75 L669.75 857.00 L662.50 864.00 L656.00 869.25 L646.75 875.50 L635.50 881.50 L625.00 885.75 L614.75 888.75 L604.25 890.75 L597.50 891.50 L594.00 891.50 L593.75 891.75 L582.00 891.75 L568.25 890.25 L554.50 887.00 L543.50 883.00 L529.75 876.00 L520.00 869.50 L511.75 862.75 L502.75 853.75 L500.75 851.25 L500.00 851.00 L499.00 851.25 L497.00 853.75 L488.00 862.75 L479.75 869.50 L470.00 876.00 L458.50 882.00 L451.25 885.00 L437.75 889.00 L426.50 891.00 L418.00 891.50 L417.75 891.75 L406.00 891.75 L405.75 891.50 L402.25 891.50 L395.50 890.75 L383.00 888.25 L372.00 884.75 L364.25 881.50 L358.25 878.50 L351.00 874.25 L340.25 866.50 L334.75 861.75Z M655.50 472.00 L655.75 472.25 L661.75 472.25 L662.00 472.50 L665.25 472.50 L672.75 473.25 L685.50 475.50 L695.25 478.00 L703.75 480.75 L715.25 485.50 L729.50 493.00 L740.50 500.25 L751.25 508.75 L757.75 514.75 L764.25 521.50 L770.25 528.50 L775.00 534.75 L783.25 547.50 L789.25 559.00 L794.75 572.50 L799.25 588.00 L801.50 599.75 L803.00 614.50 L803.00 630.00 L802.75 630.25 L802.25 639.25 L801.75 640.75 L796.00 636.25 L789.00 631.75 L780.75 627.50 L775.25 625.25 L766.75 622.50 L759.00 620.75 L749.50 619.50 L742.50 619.25 L741.50 609.25 L740.50 603.50 L739.00 597.50 L736.75 590.75 L733.75 583.75 L730.75 578.00 L726.00 570.50 L723.00 566.50 L718.50 561.25 L714.00 556.75 L707.50 551.25 L700.25 546.25 L695.50 543.50 L688.75 540.25 L683.00 538.00 L675.75 535.75 L667.75 534.00 L662.25 533.25 L646.25 533.00 L639.75 533.75 L633.25 535.00 L624.00 537.75 L619.00 539.75 L612.00 543.25 L602.50 549.50 L598.25 553.00 L592.75 558.25 L587.50 564.25 L583.75 569.25 L577.25 579.75 L571.50 592.00 L566.75 606.25 L565.25 612.25 L563.25 623.00 L561.25 643.00 L561.00 666.50 L561.25 666.75 L561.25 671.75 L561.50 672.00 L561.50 675.50 L562.50 685.75 L563.75 694.75 L565.50 704.00 L569.00 717.50 L571.50 725.00 L575.25 734.25 L579.75 743.25 L583.00 748.75 L589.75 758.25 L595.75 765.00 L602.00 770.75 L608.25 775.50 L616.00 780.25 L621.00 782.75 L629.75 786.25 L636.25 788.25 L650.00 791.00 L650.25 799.25 L651.00 805.75 L653.25 816.25 L655.25 822.50 L657.75 828.75 L661.75 836.75 L665.75 843.25 L671.25 850.50 L670.50 851.00 L661.50 851.50 L661.25 851.75 L646.25 852.25 L646.00 852.00 L641.25 852.00 L629.25 850.75 L617.00 848.50 L610.00 846.75 L602.00 844.25 L595.50 841.75 L581.75 835.00 L571.25 828.25 L560.50 819.50 L552.50 811.50 L547.75 806.00 L541.00 797.00 L537.25 791.25 L533.00 784.00 L528.50 775.25 L521.75 759.25 L518.00 748.25 L515.00 738.00 L511.00 721.00 L507.00 697.25 L504.50 673.50 L503.75 658.75 L503.50 658.50 L503.50 653.50 L503.25 653.25 L503.25 646.50 L503.00 646.25 L502.75 617.25 L503.00 617.00 L503.00 612.25 L503.25 612.00 L503.75 604.25 L505.25 594.50 L506.75 587.50 L509.25 578.25 L511.50 571.50 L516.75 558.75 L522.75 547.25 L531.25 534.25 L540.50 522.75 L550.75 512.25 L562.00 502.75 L573.50 494.75 L583.50 489.00 L592.25 484.75 L599.50 481.75 L613.25 477.25 L628.25 474.00 L640.50 472.50 L652.75 472.25 L653.00 472.00 L655.25 472.25Z M610.00 472.25 L600.50 475.25 L592.75 478.25 L586.50 481.00 L576.75 486.00 L568.00 491.25 L560.75 496.25 L552.75 502.50 L546.25 508.25 L539.00 515.50 L532.00 523.50 L525.00 532.75 L520.25 540.00 L515.75 547.75 L511.00 557.25 L506.25 568.75 L503.25 578.50 L503.00 578.75 L502.75 578.50 L502.75 527.50 L504.00 518.25 L505.25 513.25 L506.75 509.00 L510.25 501.75 L515.75 493.75 L522.75 486.50 L531.25 480.25 L538.00 476.75 L544.00 474.50 L551.75 472.75 L559.50 472.00 L609.75 472.00Z M389.75 472.25 L390.00 472.00 L440.25 472.00 L448.00 472.75 L455.75 474.50 L461.75 476.75 L470.50 481.50 L477.00 486.50 L484.00 493.75 L489.50 501.75 L491.25 505.00 L493.75 511.00 L496.00 519.25 L497.00 527.25 L497.00 578.50 L496.75 578.75 L496.50 578.50 L494.50 571.50 L489.00 557.75 L483.75 547.25 L479.50 540.00 L474.75 532.75 L467.75 523.50 L460.75 515.50 L453.50 508.25 L447.00 502.50 L439.00 496.25 L431.75 491.25 L423.00 486.00 L413.25 481.00 L407.00 478.25 L399.25 475.25Z M344.25 472.00 L344.50 472.25 L346.75 472.00 L347.00 472.25 L359.25 472.50 L371.50 474.00 L386.50 477.25 L400.25 481.75 L410.75 486.25 L419.50 490.75 L426.25 494.75 L438.75 503.50 L449.00 512.25 L459.25 522.75 L469.25 535.25 L477.00 547.25 L483.25 559.25 L488.25 571.50 L490.75 579.00 L493.25 588.50 L494.75 595.75 L496.00 604.25 L496.75 612.00 L496.75 616.75 L497.00 617.00 L496.75 646.75 L496.50 647.00 L496.50 653.25 L496.25 653.50 L495.50 670.25 L492.75 697.25 L489.25 718.50 L484.75 738.00 L479.00 756.50 L473.00 771.50 L468.25 781.25 L463.75 789.25 L456.25 800.50 L447.25 811.50 L439.25 819.50 L433.75 824.25 L426.75 829.50 L418.00 835.00 L404.25 841.75 L397.75 844.25 L389.75 846.75 L380.50 849.00 L370.50 850.75 L358.50 852.00 L353.75 852.00 L353.50 852.25 L338.50 851.75 L338.25 851.50 L329.25 851.00 L328.50 850.50 L334.00 843.25 L338.00 836.75 L342.00 828.75 L344.50 822.50 L346.50 816.25 L348.25 808.75 L349.50 799.25 L349.75 791.00 L363.50 788.25 L370.00 786.25 L378.75 782.75 L383.75 780.25 L391.50 775.50 L397.75 770.75 L404.25 764.75 L410.00 758.25 L413.75 753.25 L418.00 746.75 L422.50 738.50 L428.25 725.00 L430.75 717.50 L434.25 704.00 L437.00 688.00 L438.25 675.50 L438.50 666.75 L438.75 666.50 L438.50 643.00 L436.75 624.75 L434.50 612.25 L432.75 605.25 L428.75 593.25 L422.50 579.75 L416.00 569.25 L412.25 564.25 L407.00 558.25 L401.50 553.00 L397.25 549.50 L388.25 543.50 L380.75 539.75 L375.75 537.75 L366.50 535.00 L360.00 533.75 L353.50 533.00 L337.50 533.25 L332.00 534.00 L324.00 535.75 L312.75 539.50 L304.25 543.50 L299.50 546.25 L292.25 551.25 L285.75 556.75 L281.50 561.00 L276.75 566.50 L273.75 570.50 L269.00 578.00 L266.00 583.75 L263.00 590.75 L261.00 596.75 L259.25 603.50 L258.25 609.25 L257.25 619.25 L250.25 619.50 L240.75 620.75 L231.25 623.00 L224.50 625.25 L219.00 627.50 L210.75 631.75 L203.75 636.25 L198.00 640.75 L197.50 639.25 L197.00 630.25 L196.75 630.00 L196.75 614.75 L197.00 614.50 L197.00 610.50 L198.00 601.50 L200.75 587.00 L202.75 579.50 L205.75 570.50 L210.75 558.50 L214.00 552.00 L218.75 543.75 L227.75 530.75 L235.50 521.50 L246.00 511.00 L253.00 505.00 L259.25 500.25 L270.25 493.00 L284.50 485.50 L296.75 480.50 L304.50 478.00 L314.25 475.50 L329.25 473.00 L337.75 472.50 L338.00 472.25 L344.00 472.25Z M499.75 427.75 L500.25 428.00 L502.25 433.75 L506.25 441.50 L512.00 449.50 L517.25 455.00 L523.00 459.75 L528.75 463.50 L535.75 467.00 L541.75 469.25 L535.50 471.50 L529.00 474.75 L524.25 477.75 L518.25 482.50 L513.00 487.75 L509.00 492.75 L506.50 496.50 L502.75 503.50 L500.00 510.50 L499.50 510.25 L497.00 503.50 L493.25 496.50 L488.25 489.50 L481.25 482.25 L477.25 479.00 L470.75 474.75 L464.25 471.50 L458.00 469.25 L465.75 466.25 L471.00 463.50 L475.75 460.50 L482.25 455.25 L487.75 449.50 L493.50 441.50 L496.50 436.00Z M511.25 381.75 L515.25 389.75 L520.00 398.00 L525.25 406.00 L529.50 411.75 L535.25 418.75 L541.25 425.25 L552.00 435.25 L557.25 439.50 L566.25 446.00 L578.75 453.50 L591.75 459.75 L602.25 463.75 L609.50 466.00 L609.25 466.25 L556.50 466.25 L552.25 465.75 L543.50 463.75 L536.00 460.75 L531.00 458.00 L524.00 453.00 L516.25 445.25 L510.75 437.50 L506.50 428.75 L505.00 424.25 L503.50 417.75 L502.75 411.00 L502.75 396.00 L508.25 387.25Z M491.50 387.25 L497.00 396.00 L497.00 411.00 L496.25 417.75 L494.75 424.25 L493.25 428.75 L489.75 436.25 L486.25 441.75 L483.50 445.25 L475.75 453.00 L468.75 458.00 L463.25 461.00 L456.25 463.75 L447.50 465.75 L443.25 466.25 L390.50 466.25 L390.25 466.00 L397.50 463.75 L408.00 459.75 L421.00 453.50 L434.25 445.50 L447.75 435.25 L459.00 424.75 L464.50 418.75 L470.25 411.75 L474.50 406.00 L479.75 398.00 L484.50 389.75 L488.50 381.75Z M808.25 299.50 L815.00 306.50 L821.75 315.00 L829.00 326.50 L834.50 338.00 L838.50 349.50 L841.00 360.00 L842.50 370.75 L842.75 380.50 L843.00 380.75 L842.50 392.00 L840.50 405.00 L837.25 417.00 L833.00 428.00 L827.00 439.50 L819.50 450.50 L813.00 458.25 L802.00 469.00 L802.25 470.00 L810.25 477.25 L819.00 487.25 L825.50 496.50 L830.00 504.25 L834.75 514.50 L838.75 526.25 L841.00 536.00 L842.75 549.50 L842.75 556.50 L843.00 556.75 L842.75 564.75 L841.50 575.50 L838.75 588.00 L835.25 598.50 L829.50 611.00 L824.75 619.00 L817.25 629.25 L808.25 639.00 L808.00 638.25 L808.50 635.25 L808.75 625.50 L809.00 625.25 L808.50 609.25 L806.50 594.00 L804.00 582.75 L800.25 570.50 L795.00 557.50 L788.75 545.25 L785.00 539.00 L779.25 530.50 L773.25 522.75 L763.25 511.75 L752.50 502.00 L743.75 495.25 L738.25 491.50 L724.50 483.50 L713.75 478.50 L698.50 473.00 L683.75 469.25 L684.75 468.75 L689.00 468.00 L696.50 466.00 L708.50 462.00 L720.75 456.75 L728.50 452.75 L735.75 448.50 L748.00 440.00 L759.25 430.50 L769.75 419.75 L779.00 408.25 L786.50 397.00 L794.50 382.00 L798.75 372.00 L803.50 357.50 L806.75 343.00 L808.50 329.25 L809.00 313.25 L808.75 313.00 L808.50 303.25 L808.00 300.25Z M191.50 299.50 L191.75 300.25 L191.25 303.25 L191.00 313.00 L190.75 313.25 L191.00 314.00 L190.75 317.75 L191.00 318.00 L191.25 329.00 L193.25 344.25 L196.00 356.50 L200.00 369.25 L205.25 382.00 L211.50 394.00 L215.75 401.00 L220.75 408.25 L230.00 419.75 L240.25 430.25 L251.75 440.00 L264.00 448.50 L271.25 452.75 L279.00 456.75 L291.25 462.00 L303.25 466.00 L310.75 468.00 L315.00 468.75 L316.00 469.25 L301.25 473.00 L287.25 478.00 L275.25 483.50 L261.50 491.50 L251.00 499.00 L241.50 507.00 L231.50 517.00 L226.50 522.75 L220.50 530.50 L213.50 541.00 L209.75 547.50 L205.00 557.00 L199.50 570.50 L195.75 582.75 L193.25 594.00 L191.25 609.25 L190.75 623.75 L191.00 624.00 L191.25 635.25 L191.75 638.25 L191.50 639.00 L183.75 630.75 L176.50 621.25 L171.50 613.25 L167.25 605.00 L163.75 596.50 L161.00 588.00 L158.75 578.25 L157.00 564.50 L157.00 549.75 L158.75 536.00 L161.75 523.75 L166.50 511.00 L173.00 498.50 L180.75 487.25 L189.75 477.00 L197.75 469.50 L197.50 468.50 L194.00 465.50 L186.75 458.25 L183.25 454.25 L177.50 446.75 L170.75 436.00 L165.25 424.50 L161.25 413.00 L158.50 401.00 L157.00 388.75 L157.00 373.75 L158.25 363.00 L161.25 349.50 L164.75 339.25 L170.75 326.50 L177.50 315.75 L184.75 306.50Z M619.75 170.25 L621.00 172.75 L622.75 179.25 L622.75 186.00 L622.25 188.75 L620.75 193.25 L618.50 197.25 L617.00 199.25 L613.25 203.00 L609.75 205.50 L605.00 207.75 L601.00 208.75 L594.00 209.00 L589.75 208.25 L586.75 207.25 L580.75 203.75 L576.75 200.00 L573.50 195.50 L571.25 190.25 L575.75 187.25 L582.50 183.50 L583.00 183.75 L584.75 187.25 L587.00 189.50 L590.25 191.25 L593.00 192.00 L596.75 192.00 L601.25 190.50 L602.75 189.50 L605.00 187.25 L607.25 182.75 L607.50 177.00 L606.25 173.50 L607.75 172.75 L618.75 169.75Z M380.00 170.25 L381.00 169.75 L389.50 172.00 L393.50 173.50 L392.25 177.00 L392.50 182.75 L394.75 187.25 L397.00 189.50 L398.50 190.50 L403.00 192.00 L406.75 192.00 L409.50 191.25 L412.75 189.50 L415.00 187.25 L416.75 183.75 L417.25 183.50 L424.00 187.25 L428.50 190.25 L426.25 195.50 L423.00 200.00 L419.00 203.75 L416.00 205.75 L413.00 207.25 L410.00 208.25 L405.75 209.00 L398.75 208.75 L394.75 207.75 L390.00 205.50 L386.50 203.00 L382.75 199.25 L379.75 194.75 L378.00 190.50 L377.00 185.75 L377.00 179.50 L377.75 175.75Z M646.50 166.00 L659.25 166.00 L659.50 166.25 L669.25 166.75 L671.50 167.25 L665.75 174.75 L661.75 181.25 L657.75 189.25 L655.25 195.50 L653.25 201.75 L651.50 209.25 L650.25 218.75 L650.00 226.50 L648.25 227.00 L642.50 227.25 L633.75 228.75 L626.25 230.75 L616.25 234.50 L607.50 239.00 L602.00 242.50 L595.75 247.25 L591.75 250.75 L585.25 257.50 L577.75 267.50 L574.50 273.00 L571.25 279.50 L569.25 284.25 L566.25 293.75 L565.00 299.25 L564.00 306.00 L563.75 312.00 L563.50 312.25 L563.50 320.00 L565.00 333.00 L567.50 343.00 L571.00 352.25 L577.25 364.00 L583.75 373.00 L592.25 382.00 L601.25 389.25 L611.50 395.50 L621.75 400.00 L627.75 402.00 L634.75 403.75 L640.25 404.75 L648.00 405.25 L648.25 405.50 L661.25 405.25 L667.25 404.50 L674.50 403.00 L683.50 400.25 L690.25 397.50 L696.25 394.50 L700.50 392.00 L708.00 386.75 L712.25 383.25 L720.00 375.50 L725.75 368.25 L731.25 359.50 L734.75 352.50 L737.00 347.00 L739.50 339.00 L741.00 332.25 L742.50 319.00 L751.25 318.75 L758.50 317.75 L765.50 316.25 L774.25 313.50 L780.50 311.00 L789.25 306.50 L796.25 302.00 L801.50 297.75 L802.00 298.00 L802.75 308.00 L803.00 308.25 L803.00 324.00 L802.75 324.25 L802.50 330.75 L801.25 340.25 L798.50 353.50 L794.25 367.25 L788.75 380.50 L782.75 391.75 L774.75 404.00 L765.75 415.25 L754.75 426.50 L743.75 435.75 L731.00 444.50 L718.25 451.50 L705.50 457.00 L691.25 461.50 L675.50 464.75 L660.25 466.25 L645.50 466.25 L645.25 466.00 L636.25 465.50 L627.25 464.25 L611.75 460.75 L601.75 457.50 L590.25 452.75 L582.25 448.75 L572.50 443.00 L565.50 438.25 L554.75 429.75 L549.25 424.75 L539.25 414.25 L530.75 403.50 L524.00 393.25 L519.50 385.25 L514.75 375.00 L514.75 374.00 L516.25 371.00 L520.50 359.75 L522.75 352.25 L524.75 343.50 L526.00 335.00 L526.25 327.75 L526.50 327.50 L526.50 269.50 L528.00 256.75 L530.00 247.75 L533.25 237.50 L535.75 231.50 L541.75 220.25 L547.50 212.00 L552.75 205.75 L558.50 200.00 L566.00 193.75 L566.50 194.00 L569.50 200.25 L572.75 204.50 L577.50 208.75 L580.25 210.50 L585.00 212.75 L589.00 214.00 L593.25 214.75 L599.75 214.75 L605.00 213.75 L611.50 211.25 L616.25 208.25 L621.00 203.75 L624.50 198.75 L626.25 195.25 L627.50 191.75 L628.50 187.00 L628.75 181.00 L627.75 174.50 L625.50 168.75 L626.25 168.25 L632.25 167.25 L642.25 166.25 L646.25 166.25Z M340.50 166.00 L357.50 166.25 L367.50 167.25 L374.00 168.50 L374.25 169.00 L373.25 170.75 L371.75 175.50 L371.00 181.00 L371.25 187.00 L373.00 194.00 L375.25 198.75 L378.75 203.75 L383.50 208.25 L389.25 211.75 L394.75 213.75 L400.00 214.75 L408.25 214.50 L416.00 212.25 L422.25 208.75 L427.25 204.25 L430.75 199.50 L433.25 194.00 L433.75 193.75 L441.25 200.00 L447.00 205.75 L454.50 215.00 L460.50 224.50 L465.00 233.75 L469.00 245.00 L471.75 256.75 L473.25 269.25 L473.25 327.50 L473.50 327.75 L473.75 335.00 L475.00 343.50 L477.50 354.00 L481.50 366.00 L485.25 374.50 L482.75 380.25 L476.50 392.00 L470.75 401.00 L464.25 409.75 L458.50 416.50 L450.25 425.00 L441.75 432.50 L432.50 439.50 L425.25 444.25 L417.50 448.75 L405.00 454.75 L394.50 458.75 L383.25 462.00 L372.50 464.25 L363.50 465.50 L354.50 466.00 L354.25 466.25 L339.50 466.25 L324.25 464.75 L308.50 461.50 L294.25 457.00 L281.00 451.25 L268.75 444.50 L256.00 435.75 L245.00 426.50 L234.25 415.50 L225.00 404.00 L217.00 391.75 L211.25 381.00 L205.50 367.25 L201.25 353.50 L198.50 340.25 L197.25 330.75 L197.00 324.00 L196.75 323.75 L196.75 308.50 L197.00 308.25 L197.50 299.25 L198.00 297.75 L203.50 302.00 L210.50 306.50 L219.25 311.00 L225.50 313.50 L234.25 316.25 L241.25 317.75 L248.50 318.75 L257.25 319.00 L257.50 319.25 L258.00 327.25 L259.50 336.00 L261.00 341.75 L265.00 352.50 L269.50 361.25 L274.00 368.25 L278.25 373.75 L287.25 383.00 L291.75 386.75 L299.25 392.00 L303.50 394.50 L311.75 398.50 L316.25 400.25 L325.25 403.00 L332.50 404.50 L338.50 405.25 L351.50 405.50 L362.50 404.25 L372.00 402.00 L383.00 398.00 L394.00 392.25 L403.75 385.25 L412.75 376.75 L420.00 367.75 L425.00 359.75 L430.50 348.00 L433.25 339.50 L434.75 333.00 L436.25 320.00 L436.00 308.50 L434.25 296.75 L430.50 284.25 L428.50 279.50 L424.00 270.75 L417.75 261.50 L412.25 255.00 L408.00 250.75 L399.50 243.75 L390.50 238.00 L383.50 234.50 L377.25 232.00 L366.00 228.75 L359.25 227.50 L351.50 227.00 L349.75 226.50 L349.50 218.50 L348.25 209.25 L346.50 201.75 L344.50 195.50 L342.00 189.25 L338.00 181.25 L333.50 174.00 L328.25 167.25 L330.50 166.75 L340.25 166.25Z M354.25 141.75 L364.25 136.50 L373.25 132.75 L383.00 129.75 L392.25 127.75 L405.75 126.25 L418.00 126.25 L431.50 127.75 L441.75 130.00 L451.25 133.00 L458.50 136.00 L468.75 141.25 L476.25 146.00 L483.00 151.00 L491.75 158.75 L499.00 166.75 L500.00 167.00 L500.75 166.75 L506.50 160.25 L511.75 155.25 L520.00 148.50 L531.00 141.25 L543.50 135.00 L555.25 130.75 L568.25 127.75 L581.75 126.25 L594.00 126.25 L594.25 126.50 L602.50 127.00 L613.75 129.00 L626.50 132.75 L635.00 136.25 L644.25 141.00 L653.25 146.75 L662.50 154.00 L669.50 160.75 L667.75 161.00 L660.25 160.25 L645.50 160.25 L645.25 160.50 L641.50 160.50 L631.75 161.50 L622.75 163.00 L613.00 165.25 L607.00 167.00 L594.25 171.50 L586.25 175.00 L577.00 179.75 L569.00 184.50 L561.75 189.50 L554.00 196.00 L549.00 201.00 L541.00 210.75 L535.50 219.25 L530.00 230.00 L525.75 241.25 L523.25 250.50 L521.75 258.75 L520.75 268.00 L520.75 274.00 L520.50 274.25 L520.50 331.25 L519.25 341.00 L515.75 355.25 L510.75 369.00 L504.50 382.00 L501.25 387.50 L499.75 389.25 L493.50 378.75 L488.50 367.75 L484.00 355.25 L481.50 346.00 L480.00 337.75 L479.25 331.00 L479.25 273.25 L479.00 273.00 L479.00 267.75 L478.75 267.50 L478.50 262.25 L476.50 250.50 L474.00 241.25 L469.75 230.00 L465.00 220.50 L460.00 212.50 L454.50 205.25 L450.75 201.00 L443.25 193.75 L437.00 188.75 L428.75 183.25 L420.00 178.25 L410.25 173.50 L400.25 169.50 L390.25 166.25 L378.25 163.25 L369.75 161.75 L354.25 160.25 L339.50 160.25 L332.00 161.00 L330.25 160.75 L335.00 156.00 L342.75 149.50Z" fill="#FFB000" fill-rule="evenodd"/><circle cx="404.2" cy="179.1" r="26" fill="url(#e)"/><circle cx="595.2" cy="179.1" r="26" fill="url(#e)"/></svg>
SVG
ext_list add "$USER_THEME_UUID"
gsettings set org.gnome.shell disable-user-extensions false
gsettings set org.gnome.shell.extensions.user-theme name "$SHELL_THEME" 2>/dev/null || warn "Top bar theme takes effect after you log out and back in"
ok "Smoked-glass top bar with amber type"

# ----------------------------------------------------------------------------- top bar clock
if (( WANT_CLOCK )); then
  step "5. Top bar clock (11:48 · ВС 13.XII)"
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
# the v3 console isn't part of this theme
ext_list remove "$DIAL_UUID"
remove_dir "$EXT_DIR/$DIAL_UUID"
if (( TOPBAR_MARK )); then
  step "6. The emblem in the top bar"
  mkdir -p "$EXT_DIR/$EMBLEM_UUID"
  cat > "$EXT_DIR/$EMBLEM_UUID/metadata.json" <<'JSON'
{
  "uuid": "petrel-emblem@kell.local",
  "name": "ПЭТРЭЛ emblem",
  "description": "The two-bird emblem at the left of the top bar; click it for the overview.",
  "shell-version": ["45", "46", "47", "48", "49", "50", "51", "52"]
}
JSON
  cat > "$EXT_DIR/$EMBLEM_UUID/extension.js" <<'JS'
// ПЭТРЭЛ emblem: the two-bird emblem at the left of the top bar; click it for the overview.
// Part of bureau-theme.sh (v4).
import GLib from 'gi://GLib';
import Gio from 'gi://Gio';
import St from 'gi://St';
import Clutter from 'gi://Clutter';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import * as PanelMenu from 'resource:///org/gnome/shell/ui/panelMenu.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

export default class PetrelEmblem extends Extension {
    enable() {
        const file = GLib.build_filenamev([this.path, 'emblem.svg']);
        if (!GLib.file_test(file, GLib.FileTest.EXISTS))
            return;
        this._button = new PanelMenu.Button(0.0, 'ПЭТРЭЛ', true);
        this._button.add_child(new St.Icon({gicon: Gio.icon_new_for_string(file), icon_size: 18, style: 'padding: 0 2px;'}));
        this._button.connect('button-press-event', () => {
            Main.overview.toggle();
            return Clutter.EVENT_STOP;
        });
        Main.panel.addToStatusArea('petrel-emblem', this._button, 0, 'left');
    }

    disable() {
        this._button?.destroy();
        this._button = null;
    }
}
JS
  cat > "$EXT_DIR/$EMBLEM_UUID/emblem.svg" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" width="712" height="791" viewBox="144.0 113.5 711.8 791.0"><path d="M320.50 852.00 L319.75 852.75 L320.50 853.75Z M654.00 786.50 L655.00 787.75 L655.00 786.50Z M346.00 786.50 L344.75 786.50 L344.75 788.25Z M660.75 861.00 L645.00 861.50 L632.50 860.50 L614.75 857.50 L602.75 854.25 L590.50 849.75 L576.00 842.50 L565.25 835.50 L554.25 826.50 L545.75 818.00 L536.25 806.50 L527.50 793.25 L519.50 778.00 L513.75 764.50 L508.00 747.50 L504.00 732.50 L500.00 711.50 L496.25 731.00 L492.00 747.00 L487.75 760.00 L480.75 777.00 L473.00 792.00 L465.50 803.75 L456.25 815.50 L445.50 826.50 L434.50 835.50 L422.00 843.50 L409.25 849.75 L396.25 854.50 L385.00 857.50 L367.25 860.50 L354.75 861.50 L339.25 861.00 L345.50 866.25 L352.75 871.25 L360.00 875.50 L369.00 879.75 L379.25 883.50 L386.50 885.50 L397.00 887.50 L407.50 888.50 L416.25 888.50 L430.00 887.00 L443.75 883.75 L457.75 878.50 L468.25 873.00 L479.00 865.75 L486.25 859.75 L496.00 849.50 L498.25 847.75 L501.50 847.75 L502.50 848.25 L513.50 859.75 L520.75 865.75 L530.25 872.25 L542.00 878.50 L549.25 881.50 L559.50 884.75 L569.75 887.00 L579.75 888.25 L592.25 888.50 L602.75 887.50 L613.25 885.50 L624.25 882.25 L634.75 878.00 L642.00 874.25 L650.75 868.75Z M803.00 648.50 L803.75 649.25 L805.00 648.50Z M194.75 648.50 L195.50 649.25 L196.75 648.50Z M737.50 623.00 L737.50 624.25 L738.50 624.25Z M655.50 475.50 L644.00 475.75 L629.75 477.25 L614.75 480.50 L600.25 485.25 L589.75 489.75 L575.25 497.75 L563.75 505.75 L552.50 515.25 L541.75 526.50 L531.75 539.50 L525.75 549.00 L519.00 562.25 L512.75 579.00 L509.50 591.50 L507.25 605.00 L506.25 618.00 L506.50 645.50 L508.00 672.75 L510.50 696.50 L514.50 720.25 L518.50 737.25 L525.25 758.50 L532.00 774.50 L540.25 789.50 L550.75 804.25 L555.50 809.75 L562.25 816.50 L573.00 825.25 L585.75 833.25 L600.00 839.75 L611.50 843.50 L630.75 847.50 L647.75 849.00 L665.00 848.00 L658.75 838.50 L654.50 830.00 L652.00 823.75 L648.25 810.00 L647.00 800.50 L646.75 794.00 L637.75 792.25 L629.75 790.00 L622.50 787.25 L614.25 783.25 L602.75 775.75 L592.75 766.75 L584.25 756.75 L576.75 745.00 L572.00 735.50 L569.00 728.25 L565.75 718.75 L563.00 708.50 L559.75 691.00 L557.75 667.75 L557.75 647.25 L559.50 625.50 L562.00 611.00 L566.75 594.75 L570.75 585.00 L574.25 578.00 L580.75 567.50 L589.75 556.50 L600.75 546.50 L607.25 542.00 L613.00 538.75 L623.25 534.25 L631.75 531.75 L644.75 529.75 L661.00 529.75 L669.25 530.75 L677.25 532.50 L689.50 536.75 L702.00 543.25 L713.50 551.75 L725.00 563.50 L732.75 574.50 L737.25 583.00 L740.25 590.00 L744.00 602.75 L745.75 616.00 L760.50 617.50 L768.25 619.25 L776.00 621.75 L789.00 627.75 L799.25 634.50 L799.75 628.75 L799.75 615.75 L798.25 601.00 L795.00 585.25 L790.00 569.75 L782.50 553.25 L776.75 543.50 L767.25 530.25 L757.50 519.25 L749.50 511.75 L737.00 502.00 L724.75 494.25 L710.00 487.00 L696.25 482.00 L684.00 478.75 L672.75 476.75Z M590.75 475.50 L559.50 475.50 L549.25 476.75 L540.50 479.50 L534.75 482.25 L529.25 485.75 L524.50 489.50 L518.75 495.50 L514.75 501.00 L510.75 508.50 L508.25 515.75 L506.75 523.00 L506.25 528.25 L506.25 559.75 L512.75 546.00 L522.00 531.00 L531.75 518.50 L544.50 505.25 L556.00 495.50 L566.25 488.25 L577.75 481.50Z M409.00 475.50 L422.00 481.50 L433.50 488.25 L446.00 497.25 L455.25 505.25 L468.00 518.50 L477.75 531.00 L486.75 545.50 L493.75 560.25 L493.75 528.50 L492.75 520.50 L491.25 514.50 L488.00 506.25 L484.00 499.50 L479.75 494.00 L473.50 488.00 L466.75 483.25 L459.25 479.50 L452.50 477.25 L448.00 476.25 L440.25 475.50Z M344.25 475.50 L329.25 476.50 L315.75 478.75 L297.50 484.00 L285.25 489.00 L272.00 496.00 L261.00 503.25 L250.00 512.00 L238.50 523.25 L230.75 532.50 L221.75 545.50 L214.25 559.25 L209.25 571.25 L205.00 584.75 L202.00 599.00 L200.25 615.50 L200.25 629.25 L200.75 634.25 L211.25 627.50 L223.75 621.75 L229.75 619.75 L239.25 617.50 L254.25 616.00 L256.00 602.25 L259.75 589.50 L262.75 582.50 L267.00 574.50 L274.75 563.50 L286.25 551.75 L297.75 543.25 L310.25 536.75 L322.50 532.50 L330.50 530.75 L338.75 529.75 L355.00 529.75 L368.00 531.75 L376.50 534.25 L390.00 540.50 L399.00 546.50 L410.00 556.50 L419.00 567.50 L425.50 578.00 L432.25 592.50 L436.25 604.50 L438.00 611.50 L440.25 624.00 L442.00 642.25 L442.25 667.25 L440.50 688.75 L437.00 708.00 L431.75 725.75 L425.25 740.75 L421.00 748.50 L416.75 755.00 L407.25 766.50 L397.00 775.75 L385.50 783.25 L377.25 787.25 L370.00 790.00 L362.00 792.25 L353.25 793.75 L352.75 802.75 L351.75 809.50 L348.00 823.25 L345.50 829.50 L341.00 838.50 L334.75 848.00 L352.00 849.00 L369.00 847.50 L379.00 845.75 L388.25 843.50 L403.50 838.25 L416.25 832.00 L426.75 825.25 L437.50 816.50 L444.25 809.75 L449.00 804.25 L455.75 795.25 L460.75 787.50 L469.75 770.25 L475.75 755.25 L481.50 736.75 L486.00 717.25 L489.50 696.00 L492.00 672.25 L493.50 645.50 L493.75 618.25 L492.75 605.50 L490.00 589.75 L485.00 572.75 L480.00 560.50 L474.00 549.00 L466.25 537.00 L458.00 526.50 L447.25 515.25 L437.00 506.50 L424.50 497.75 L414.50 492.00 L399.50 485.25 L386.75 481.00 L374.25 478.00 L359.25 476.00Z M500.00 436.75 L497.25 442.00 L493.50 447.75 L488.75 453.50 L484.00 458.25 L475.25 465.00 L467.25 469.25 L475.00 473.25 L483.00 479.25 L492.25 489.00 L496.25 494.75 L499.75 501.50 L503.50 494.75 L506.75 490.00 L510.00 486.00 L516.50 479.50 L524.75 473.25 L532.50 469.25 L524.50 465.00 L515.50 458.00 L511.00 453.50 L506.25 447.75 L502.25 441.50Z M510.75 389.50 L506.25 397.00 L506.25 410.25 L507.50 419.50 L510.00 428.00 L512.75 434.00 L517.25 441.00 L523.75 448.25 L529.00 452.50 L534.00 455.75 L542.00 459.50 L548.50 461.50 L558.00 463.00 L590.75 463.00 L577.00 456.50 L568.00 451.25 L555.50 442.50 L546.25 434.75 L534.25 422.75 L526.50 413.50 L518.25 401.75 L511.25 389.25Z M489.00 389.50 L488.50 389.25 L481.50 401.75 L473.25 413.50 L465.50 422.75 L453.50 434.75 L445.25 441.75 L431.75 451.25 L422.75 456.50 L409.00 463.00 L441.75 463.00 L451.25 461.50 L457.75 459.50 L463.00 457.25 L470.75 452.50 L476.00 448.25 L482.50 441.00 L486.75 434.50 L490.00 427.50 L492.50 419.00 L493.75 409.75 L493.75 397.50Z M739.00 314.25 L737.50 314.25 L737.50 315.75Z M262.25 315.25 L262.25 314.00 L261.00 314.25Z M812.25 308.75 L812.50 320.00 L811.50 334.75 L809.00 350.00 L806.00 361.75 L802.25 372.75 L798.00 382.75 L791.25 395.75 L783.25 408.25 L777.00 416.50 L770.25 424.25 L758.50 435.75 L745.00 446.50 L732.50 454.50 L721.50 460.25 L709.25 465.50 L697.75 469.25 L709.50 473.00 L722.25 478.50 L733.50 484.50 L745.50 492.25 L757.50 501.75 L766.75 510.50 L776.25 521.00 L783.50 530.50 L791.75 543.50 L798.50 556.75 L802.75 567.00 L806.25 577.50 L809.25 589.50 L811.50 603.50 L812.50 618.50 L812.25 629.75 L816.25 625.00 L821.75 617.25 L826.50 609.25 L831.00 599.75 L835.00 588.50 L837.00 580.75 L838.25 574.25 L839.50 563.50 L839.50 550.75 L837.75 537.25 L834.75 525.00 L830.00 512.25 L823.75 500.25 L816.00 489.00 L807.25 479.00 L800.50 473.00 L798.75 470.75 L798.75 467.75 L799.25 466.75 L804.00 462.50 L813.50 452.50 L819.25 445.00 L826.00 434.25 L831.25 423.25 L835.25 411.75 L837.75 401.25 L839.25 390.75 L839.50 374.75 L839.00 369.50 L837.25 358.75 L834.00 346.75 L829.75 335.75 L824.00 324.75 L818.75 316.75Z M187.75 308.25 L181.75 315.75 L175.75 324.75 L168.75 338.75 L166.00 346.25 L163.50 355.00 L161.75 363.75 L160.50 374.50 L160.50 388.00 L162.50 403.00 L166.00 416.25 L170.25 427.25 L175.75 437.75 L183.25 448.75 L189.75 456.50 L200.50 466.75 L201.25 468.25 L201.25 470.25 L200.50 471.75 L192.75 478.75 L183.75 489.00 L177.25 498.25 L172.50 506.50 L169.25 513.50 L165.25 524.50 L162.25 536.75 L160.75 547.25 L160.75 567.00 L162.25 577.50 L165.00 589.00 L169.00 600.25 L174.50 611.50 L182.00 623.00 L187.75 630.00 L187.50 619.50 L188.50 603.00 L190.75 589.00 L193.75 577.00 L198.00 564.50 L201.75 555.75 L208.75 542.25 L216.25 530.50 L228.50 515.25 L239.75 504.00 L254.25 492.25 L266.25 484.50 L276.50 479.00 L290.25 473.00 L302.00 469.25 L290.50 465.50 L278.25 460.25 L266.00 453.75 L254.75 446.50 L245.00 439.00 L238.50 433.25 L227.00 421.50 L216.50 408.25 L208.50 395.75 L202.00 383.25 L198.25 374.50 L194.00 362.25 L191.00 350.50 L188.50 335.25 L187.50 319.00Z M804.75 289.75 L804.00 289.00 L803.25 289.75Z M196.50 289.75 L195.75 289.00 L195.00 289.75Z M655.00 230.25 L654.00 231.50 L655.00 231.50Z M344.75 229.75 L344.75 231.50 L346.00 231.50Z M617.75 174.00 L617.25 173.75 L610.75 175.75 L611.00 182.50 L610.25 185.00 L608.00 189.00 L604.50 192.50 L601.50 194.25 L596.75 195.50 L590.25 195.00 L585.25 192.50 L581.25 188.25 L575.50 191.50 L577.75 195.75 L581.00 199.50 L584.25 202.00 L587.50 203.75 L591.25 205.00 L595.50 205.75 L599.50 205.50 L605.50 203.75 L611.50 200.00 L614.00 197.50 L617.50 192.00 L619.50 184.75 L619.50 180.50Z M382.00 174.25 L380.50 180.25 L380.50 185.00 L381.50 189.75 L382.75 193.00 L385.75 197.50 L388.25 200.00 L394.25 203.75 L397.00 204.75 L402.25 205.75 L406.25 205.50 L412.25 203.75 L415.50 202.00 L418.75 199.50 L422.00 195.75 L424.25 191.75 L418.50 188.25 L414.50 192.50 L409.50 195.00 L403.00 195.50 L398.25 194.25 L395.25 192.50 L390.75 187.50 L389.00 182.75 L389.00 175.75 L382.50 173.75Z M646.50 169.50 L634.25 170.50 L630.25 171.25 L631.50 174.75 L632.25 180.25 L632.00 187.75 L630.25 194.75 L627.50 200.50 L624.00 205.50 L619.25 210.25 L613.25 214.25 L606.50 217.00 L599.75 218.25 L593.25 218.25 L585.75 216.75 L578.50 213.50 L574.75 211.00 L568.25 204.50 L565.00 199.00 L560.25 203.00 L553.75 209.75 L544.75 222.00 L539.25 232.25 L536.75 238.25 L534.25 245.75 L531.50 257.50 L530.00 270.25 L530.00 328.25 L529.50 335.75 L528.25 344.25 L526.25 353.00 L524.00 360.50 L518.50 375.00 L522.50 383.50 L529.50 395.50 L533.75 401.75 L542.25 412.50 L547.50 418.25 L556.50 426.75 L567.25 435.25 L574.25 440.00 L584.00 445.75 L591.00 449.25 L602.50 454.00 L613.25 457.50 L628.75 461.00 L637.75 462.25 L647.00 463.00 L658.75 463.00 L672.25 461.75 L684.75 459.50 L701.25 454.75 L713.75 449.75 L726.75 443.00 L740.00 434.25 L750.25 426.00 L760.25 416.25 L768.75 406.25 L777.50 393.75 L785.50 379.25 L791.00 366.00 L795.25 352.25 L798.00 339.00 L799.75 322.75 L799.75 309.50 L799.25 304.00 L789.25 310.50 L781.25 314.50 L775.00 317.00 L767.00 319.50 L760.00 321.00 L751.25 322.25 L745.75 322.50 L743.75 336.75 L740.50 347.75 L734.25 361.25 L726.50 373.00 L723.00 377.25 L714.00 386.25 L706.75 392.00 L698.00 397.50 L684.25 403.75 L671.50 407.25 L661.25 408.75 L648.25 409.00 L635.75 407.50 L626.25 405.25 L613.25 400.25 L605.25 396.00 L599.50 392.25 L590.50 385.00 L582.00 376.25 L574.25 365.75 L567.75 353.50 L564.25 344.25 L561.75 334.25 L560.25 321.25 L560.50 307.25 L561.75 298.00 L563.00 292.50 L566.00 283.00 L568.00 278.25 L574.75 265.75 L582.25 255.75 L594.00 244.25 L605.75 236.00 L619.75 229.25 L632.25 225.50 L641.00 224.00 L646.75 223.75 L647.00 217.50 L648.25 208.00 L652.00 194.25 L654.50 188.00 L658.75 179.50 L665.00 170.00 L659.25 169.50Z M340.50 169.50 L334.75 170.00 L341.00 179.50 L345.50 188.50 L348.00 194.75 L351.75 208.50 L353.00 217.75 L353.25 223.75 L363.75 224.75 L369.75 226.00 L378.00 228.50 L384.25 231.00 L392.25 235.00 L401.25 240.75 L409.75 247.75 L415.25 253.25 L420.75 259.75 L427.00 269.00 L434.00 283.50 L437.75 296.00 L439.50 307.75 L439.75 320.75 L438.25 333.75 L436.75 340.25 L434.00 348.75 L428.00 361.50 L423.00 369.50 L415.75 378.50 L407.00 387.00 L395.75 395.25 L383.75 401.50 L373.50 405.25 L364.00 407.50 L351.50 409.00 L338.50 408.75 L331.00 407.75 L322.75 406.00 L311.00 402.00 L297.50 395.00 L285.50 386.00 L275.25 375.50 L271.00 370.00 L266.50 363.00 L260.00 349.50 L256.25 337.25 L254.75 328.50 L254.25 322.50 L248.50 322.25 L239.75 321.00 L232.75 319.50 L224.75 317.00 L218.50 314.50 L210.50 310.50 L200.75 304.25 L200.25 309.25 L200.25 323.00 L202.00 339.50 L204.75 352.75 L209.00 366.50 L214.75 380.25 L221.50 392.50 L228.00 402.25 L237.25 413.75 L246.75 423.50 L257.75 432.75 L270.50 441.50 L281.75 447.75 L295.00 453.50 L310.00 458.25 L325.75 461.50 L341.00 463.00 L352.75 463.00 L371.00 461.00 L381.75 458.75 L393.75 455.25 L404.25 451.25 L415.75 445.75 L430.75 436.50 L440.00 429.50 L448.50 422.00 L461.25 408.00 L467.75 399.25 L473.50 390.25 L479.50 379.00 L481.25 374.25 L477.25 364.50 L473.75 353.50 L471.75 344.75 L470.50 336.25 L470.00 328.75 L470.00 270.50 L468.50 258.00 L465.75 246.25 L461.75 235.00 L457.50 226.25 L451.50 216.75 L444.00 207.50 L434.75 199.00 L431.50 204.50 L426.50 209.75 L421.75 213.25 L415.50 216.25 L406.50 218.25 L400.00 218.25 L395.25 217.50 L390.25 216.00 L384.75 213.25 L380.50 210.25 L374.00 203.25 L370.25 196.50 L368.50 191.00 L367.75 185.50 L368.00 177.00 L369.50 171.25 L357.50 169.75Z M320.50 164.25 L319.75 165.00 L320.50 166.00Z M354.75 145.50 L346.50 151.00 L339.00 157.00 L355.75 157.00 L365.50 157.75 L375.75 159.25 L394.25 163.75 L411.00 170.00 L426.75 178.00 L437.00 184.50 L442.00 188.25 L453.75 199.25 L459.50 206.00 L465.00 213.75 L469.75 222.00 L474.00 231.00 L477.50 240.50 L480.00 249.75 L482.00 261.50 L482.75 272.50 L482.75 330.25 L483.50 337.00 L486.25 350.25 L489.25 359.75 L494.25 372.25 L499.75 382.75 L504.25 375.00 L509.50 362.75 L513.75 349.75 L516.25 338.25 L517.25 330.00 L517.50 266.75 L518.25 259.25 L520.00 249.25 L522.50 240.00 L526.75 228.75 L531.50 219.25 L536.75 210.75 L546.00 199.25 L557.75 188.25 L562.75 184.50 L573.00 178.00 L588.75 170.00 L605.50 163.75 L624.00 159.25 L634.25 157.75 L644.00 157.00 L660.75 157.00 L653.25 151.00 L646.25 146.25 L639.75 142.50 L630.25 138.00 L619.75 134.25 L612.25 132.25 L602.50 130.50 L594.00 129.75 L581.75 129.75 L569.75 131.00 L556.75 134.00 L544.25 138.50 L532.75 144.25 L521.75 151.50 L509.75 161.75 L502.50 169.75 L500.00 170.50 L497.25 169.75 L490.00 161.75 L481.25 154.00 L474.50 149.00 L467.00 144.25 L457.75 139.50 L450.50 136.50 L440.25 133.25 L430.00 131.00 L418.00 129.75 L405.75 129.75 L393.75 131.00 L384.50 133.00 L374.00 136.25 L365.00 140.00Z" fill="#FFB84D" fill-rule="evenodd"/></svg>
SVG
  ext_list add "$EMBLEM_UUID"
  ok "Emblem in the top bar (click it for the overview)"
else
  ext_list remove "$EMBLEM_UUID"
fi

# ----------------------------------------------------------------------------- lock screen picture
if (( WANT_LOCK_ART )); then
  mkdir -p "$EXT_DIR/$LOCK_UUID"
  cat > "$EXT_DIR/$LOCK_UUID/metadata.json" <<'JSON'
{
  "uuid": "petrel-lock@kell.local",
  "name": "ПЭТРЭЛ lock screen",
  "description": "Shows the painting in shadow behind the lock-screen clock instead of the blurred wallpaper.",
  "shell-version": ["45", "46", "47", "48", "49", "50", "51", "52"],
  "session-modes": ["user", "unlock-dialog"]
}
JSON
  cat > "$EXT_DIR/$LOCK_UUID/extension.js" <<'JS'
// ПЭТРЭЛ lock screen: shows the painting sunk into shadow behind the lock-screen clock, in place of
// GNOME's blurred wallpaper. Also used on the login screen's clock curtain. Part of bureau-theme.sh.
// It only adds a picture under the clock and prompt; unlocking works exactly as before.
import GLib from 'gi://GLib';
import St from 'gi://St';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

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
            style: `background-image: url("file://${this._file}"); background-size: cover; background-position: center;`,
        });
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
  ok "Lock screen: the painting in shadow, the emblem above the clock"
else
  ext_list remove "$LOCK_UUID"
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

TEAL = dict(plate="#221B12", rim="#5A4526", edge="#0A0805", line="#E9E0CC", soft="#A8987A", red="#FFB000")
PAPER = dict(plate="#E9E0CC", rim="#B8A684", edge="#8C7D62", line="#221B12", soft="#8C7D62", red="#9E2B1E")
INK = dict(plate="#0B0907", rim="#3A2E1C", edge="#000000", line="#FFB000", soft="#8C6A2A", red="#FFB000")


def plate(m, body):
    # enamel plate in a baroque cartouche: a frame with cusped (inward-curving) corners, like the
    # emblem's crescents, and a small four-point star where the emblem's curves meet
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">'
            f'<rect x="8" y="10" width="112" height="112" rx="22" fill="{m["edge"]}"/>'
            f'<rect x="8" y="6" width="112" height="112" rx="22" fill="{m["plate"]}"/>'
            f'<path d="M29 15H99A11 11 0 0 0 110 26V98A11 11 0 0 0 99 109H29A11 11 0 0 0 18 98V26A11 11 0 0 0 29 15Z" '
            f'fill="none" stroke="{m["rim"]}" stroke-width="1.8"/>'
            f'<path d="M64 10Q64 15 69 15Q64 15 64 20Q64 15 59 15Q64 15 64 10Z" fill="{m["red"]}"/>'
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
TEALC, PAPERC, PAPER2, EDGE, INKC, REDC, MINT = "#3A2E18", "#E9E0CC", "#F4ECDA", "#8C7D62", "#14110C", "#FFB000", "#FFB000"


def svg128(body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">{body}</svg>'


def stroke(d, col=TEALC, w=4):
    return f'<path d="{d}" fill="none" stroke="{col}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'


def fill(d, col):
    return f'<path d="{d}" fill="{col}"/>'


# Soviet case-file folder: turquoise back with tab, paper front, label window, red ties
def folder(glyph=""):
    return svg128(
        fill("M12 26h38l8 9h58v73H12z", "#0F3132")
        + fill("M12 24h38l8 9h58v73H12z", TEALC)
        + f'<rect x="12" y="44" width="104" height="66" rx="3" fill="#B8AF98"/>'
        + f'<rect x="12" y="42" width="104" height="66" rx="3" fill="{PAPERC}"/>'
        + f'<rect x="38" y="56" width="52" height="34" fill="{PAPER2}" stroke="{EDGE}" stroke-width="2"/>'
        + f'<rect x="116" y="58" width="7" height="18" rx="1.5" fill="{REDC}"/>'
        + glyph)


GLYPH = {
    "generic": stroke("M46 67H82M46 75H82M46 83H70", TEALC, 3),
    "documents": stroke("M50 62H70L78 70V86H50Z", TEALC, 3) + stroke("M56 73H72M56 79H68", "#8DA8A4", 2.5),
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
        + stroke("M52 54L54 100M64 54V100M76 54L74 100", "#8DB3AE", 3)),
    "user-trash-full": svg128(
        fill("M44 22L70 16L76 40H48Z", PAPER2) + stroke("M50 26L66 22", REDC, 3)
        + fill("M34 40H94L88 112H40Z", TEALC) + f'<rect x="26" y="34" width="76" height="12" rx="2" fill="{PAPERC}" stroke="{EDGE}" stroke-width="2"/>'
        + stroke("M52 56L54 100M64 56V100M76 56L74 100", "#8DB3AE", 3)),
}

DEVICES = {
    "drive-harddisk": svg128(
        f'<rect x="14" y="42" width="100" height="48" rx="4" fill="#B8AF98"/><rect x="14" y="38" width="100" height="48" rx="4" fill="{PAPERC}"/>'
        + f'<rect x="14" y="38" width="100" height="12" rx="4" fill="{TEALC}"/>'
        + stroke("M28 66H76M28 74H62", "#8DA8A4", 3) + f'<circle cx="98" cy="70" r="5" fill="{REDC}"/>'),
    "drive-removable-media": svg128(
        f'<rect x="40" y="18" width="48" height="24" fill="{PAPERC}" stroke="{EDGE}" stroke-width="2"/>'
        + f'<rect x="52" y="24" width="8" height="8" fill="{TEALC}"/><rect x="68" y="24" width="8" height="8" fill="{TEALC}"/>'
        + f'<rect x="32" y="40" width="64" height="72" rx="8" fill="{TEALC}"/>'
        + f'<rect x="44" y="58" width="40" height="26" fill="{PAPER2}"/>' + stroke("M50 66H78M50 74H70", "#8DA8A4", 3)
        + f'<circle cx="64" cy="98" r="4" fill="{REDC}"/>'),
}
DEVICES["drive-removable-media-usb"] = DEVICES["drive-removable-media"]
DEVICES["drive-harddisk-solidstate"] = DEVICES["drive-harddisk"]
DEVICES["drive-harddisk-usb"] = DEVICES["drive-harddisk"]


# File types: drafting sheet with folded corner and a coloured band
def page(band, glyph, band_glyph=""):
    return svg128(
        fill("M30 14H80L100 34V116H30Z", "#B8AF98").replace('<path', '<path transform="translate(0 2)"')
        + fill("M30 12H80L100 32V114H30Z", "#F4EFE2")
        + fill("M80 12V32H100Z", "#DCD3BC")
        + f'<path d="M30 12H80L100 32V114H30Z" fill="none" stroke="{EDGE}" stroke-width="2"/>'
        + f'<rect x="30" y="94" width="70" height="20" fill="{band}"/>' + band_glyph + glyph)


MIMES = {
    "text-x-generic": page(TEALC, stroke("M42 42H70M42 52H86M42 62H86M42 72H78", "#8DA8A4", 3.5)),
    "text-x-script": page(INKC, stroke("M52 42L42 56L52 70M78 42L88 56L78 70", TEALC, 4.5) + stroke("M60 74L70 38", REDC, 3.5)),
    "text-html": page(TEALC, stroke("M50 44L38 58L50 72M80 44L92 58L80 72", TEALC, 4.5) + stroke("M60 76L70 40", REDC, 3.5)),
    "image-x-generic": page(TEALC, stroke("M40 80L56 56L68 70L76 62L90 80Z", TEALC, 4) + f'<circle cx="80" cy="46" r="6" fill="{REDC}"/>'),
    "audio-x-generic": page(TEALC, stroke("M58 78V48L82 42V72", TEALC, 4.5) + f'<circle cx="52" cy="78" r="7" fill="{TEALC}"/><circle cx="76" cy="72" r="7" fill="{TEALC}"/>'),
    "video-x-generic": page(INKC, fill("M54 44L82 61L54 78Z", TEALC) + f'<rect x="36" y="98" width="6" height="6" fill="{REDC}"/><rect x="88" y="98" width="6" height="6" fill="{REDC}"/>'),
    "package-x-generic": page(TEALC, stroke("M42 52L64 42L86 52V74L64 84L42 74ZM42 52L64 62L86 52M64 62V84", TEALC, 3.5) + stroke("M53 47L75 57", REDC, 3)),
    "x-office-document": page(REDC, stroke("M42 42H86M42 52H86M42 62H86M42 72H70", "#8DA8A4", 3.5) + f'<rect x="72" y="66" width="16" height="12" fill="none" stroke="{REDC}" stroke-width="3"/>'),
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

# PETREL symbols: the insignia (triangle and crescent) and the triangle index mark, recoloured by GTK
EMBLEM_SYMBOLIC = '<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="144.0 113.5 711.8 791.0"><path d="M320.50 852.00 L319.75 852.75 L320.50 853.75Z M654.00 786.50 L655.00 787.75 L655.00 786.50Z M346.00 786.50 L344.75 786.50 L344.75 788.25Z M660.75 861.00 L645.00 861.50 L632.50 860.50 L614.75 857.50 L602.75 854.25 L590.50 849.75 L576.00 842.50 L565.25 835.50 L554.25 826.50 L545.75 818.00 L536.25 806.50 L527.50 793.25 L519.50 778.00 L513.75 764.50 L508.00 747.50 L504.00 732.50 L500.00 711.50 L496.25 731.00 L492.00 747.00 L487.75 760.00 L480.75 777.00 L473.00 792.00 L465.50 803.75 L456.25 815.50 L445.50 826.50 L434.50 835.50 L422.00 843.50 L409.25 849.75 L396.25 854.50 L385.00 857.50 L367.25 860.50 L354.75 861.50 L339.25 861.00 L345.50 866.25 L352.75 871.25 L360.00 875.50 L369.00 879.75 L379.25 883.50 L386.50 885.50 L397.00 887.50 L407.50 888.50 L416.25 888.50 L430.00 887.00 L443.75 883.75 L457.75 878.50 L468.25 873.00 L479.00 865.75 L486.25 859.75 L496.00 849.50 L498.25 847.75 L501.50 847.75 L502.50 848.25 L513.50 859.75 L520.75 865.75 L530.25 872.25 L542.00 878.50 L549.25 881.50 L559.50 884.75 L569.75 887.00 L579.75 888.25 L592.25 888.50 L602.75 887.50 L613.25 885.50 L624.25 882.25 L634.75 878.00 L642.00 874.25 L650.75 868.75Z M803.00 648.50 L803.75 649.25 L805.00 648.50Z M194.75 648.50 L195.50 649.25 L196.75 648.50Z M737.50 623.00 L737.50 624.25 L738.50 624.25Z M655.50 475.50 L644.00 475.75 L629.75 477.25 L614.75 480.50 L600.25 485.25 L589.75 489.75 L575.25 497.75 L563.75 505.75 L552.50 515.25 L541.75 526.50 L531.75 539.50 L525.75 549.00 L519.00 562.25 L512.75 579.00 L509.50 591.50 L507.25 605.00 L506.25 618.00 L506.50 645.50 L508.00 672.75 L510.50 696.50 L514.50 720.25 L518.50 737.25 L525.25 758.50 L532.00 774.50 L540.25 789.50 L550.75 804.25 L555.50 809.75 L562.25 816.50 L573.00 825.25 L585.75 833.25 L600.00 839.75 L611.50 843.50 L630.75 847.50 L647.75 849.00 L665.00 848.00 L658.75 838.50 L654.50 830.00 L652.00 823.75 L648.25 810.00 L647.00 800.50 L646.75 794.00 L637.75 792.25 L629.75 790.00 L622.50 787.25 L614.25 783.25 L602.75 775.75 L592.75 766.75 L584.25 756.75 L576.75 745.00 L572.00 735.50 L569.00 728.25 L565.75 718.75 L563.00 708.50 L559.75 691.00 L557.75 667.75 L557.75 647.25 L559.50 625.50 L562.00 611.00 L566.75 594.75 L570.75 585.00 L574.25 578.00 L580.75 567.50 L589.75 556.50 L600.75 546.50 L607.25 542.00 L613.00 538.75 L623.25 534.25 L631.75 531.75 L644.75 529.75 L661.00 529.75 L669.25 530.75 L677.25 532.50 L689.50 536.75 L702.00 543.25 L713.50 551.75 L725.00 563.50 L732.75 574.50 L737.25 583.00 L740.25 590.00 L744.00 602.75 L745.75 616.00 L760.50 617.50 L768.25 619.25 L776.00 621.75 L789.00 627.75 L799.25 634.50 L799.75 628.75 L799.75 615.75 L798.25 601.00 L795.00 585.25 L790.00 569.75 L782.50 553.25 L776.75 543.50 L767.25 530.25 L757.50 519.25 L749.50 511.75 L737.00 502.00 L724.75 494.25 L710.00 487.00 L696.25 482.00 L684.00 478.75 L672.75 476.75Z M590.75 475.50 L559.50 475.50 L549.25 476.75 L540.50 479.50 L534.75 482.25 L529.25 485.75 L524.50 489.50 L518.75 495.50 L514.75 501.00 L510.75 508.50 L508.25 515.75 L506.75 523.00 L506.25 528.25 L506.25 559.75 L512.75 546.00 L522.00 531.00 L531.75 518.50 L544.50 505.25 L556.00 495.50 L566.25 488.25 L577.75 481.50Z M409.00 475.50 L422.00 481.50 L433.50 488.25 L446.00 497.25 L455.25 505.25 L468.00 518.50 L477.75 531.00 L486.75 545.50 L493.75 560.25 L493.75 528.50 L492.75 520.50 L491.25 514.50 L488.00 506.25 L484.00 499.50 L479.75 494.00 L473.50 488.00 L466.75 483.25 L459.25 479.50 L452.50 477.25 L448.00 476.25 L440.25 475.50Z M344.25 475.50 L329.25 476.50 L315.75 478.75 L297.50 484.00 L285.25 489.00 L272.00 496.00 L261.00 503.25 L250.00 512.00 L238.50 523.25 L230.75 532.50 L221.75 545.50 L214.25 559.25 L209.25 571.25 L205.00 584.75 L202.00 599.00 L200.25 615.50 L200.25 629.25 L200.75 634.25 L211.25 627.50 L223.75 621.75 L229.75 619.75 L239.25 617.50 L254.25 616.00 L256.00 602.25 L259.75 589.50 L262.75 582.50 L267.00 574.50 L274.75 563.50 L286.25 551.75 L297.75 543.25 L310.25 536.75 L322.50 532.50 L330.50 530.75 L338.75 529.75 L355.00 529.75 L368.00 531.75 L376.50 534.25 L390.00 540.50 L399.00 546.50 L410.00 556.50 L419.00 567.50 L425.50 578.00 L432.25 592.50 L436.25 604.50 L438.00 611.50 L440.25 624.00 L442.00 642.25 L442.25 667.25 L440.50 688.75 L437.00 708.00 L431.75 725.75 L425.25 740.75 L421.00 748.50 L416.75 755.00 L407.25 766.50 L397.00 775.75 L385.50 783.25 L377.25 787.25 L370.00 790.00 L362.00 792.25 L353.25 793.75 L352.75 802.75 L351.75 809.50 L348.00 823.25 L345.50 829.50 L341.00 838.50 L334.75 848.00 L352.00 849.00 L369.00 847.50 L379.00 845.75 L388.25 843.50 L403.50 838.25 L416.25 832.00 L426.75 825.25 L437.50 816.50 L444.25 809.75 L449.00 804.25 L455.75 795.25 L460.75 787.50 L469.75 770.25 L475.75 755.25 L481.50 736.75 L486.00 717.25 L489.50 696.00 L492.00 672.25 L493.50 645.50 L493.75 618.25 L492.75 605.50 L490.00 589.75 L485.00 572.75 L480.00 560.50 L474.00 549.00 L466.25 537.00 L458.00 526.50 L447.25 515.25 L437.00 506.50 L424.50 497.75 L414.50 492.00 L399.50 485.25 L386.75 481.00 L374.25 478.00 L359.25 476.00Z M500.00 436.75 L497.25 442.00 L493.50 447.75 L488.75 453.50 L484.00 458.25 L475.25 465.00 L467.25 469.25 L475.00 473.25 L483.00 479.25 L492.25 489.00 L496.25 494.75 L499.75 501.50 L503.50 494.75 L506.75 490.00 L510.00 486.00 L516.50 479.50 L524.75 473.25 L532.50 469.25 L524.50 465.00 L515.50 458.00 L511.00 453.50 L506.25 447.75 L502.25 441.50Z M510.75 389.50 L506.25 397.00 L506.25 410.25 L507.50 419.50 L510.00 428.00 L512.75 434.00 L517.25 441.00 L523.75 448.25 L529.00 452.50 L534.00 455.75 L542.00 459.50 L548.50 461.50 L558.00 463.00 L590.75 463.00 L577.00 456.50 L568.00 451.25 L555.50 442.50 L546.25 434.75 L534.25 422.75 L526.50 413.50 L518.25 401.75 L511.25 389.25Z M489.00 389.50 L488.50 389.25 L481.50 401.75 L473.25 413.50 L465.50 422.75 L453.50 434.75 L445.25 441.75 L431.75 451.25 L422.75 456.50 L409.00 463.00 L441.75 463.00 L451.25 461.50 L457.75 459.50 L463.00 457.25 L470.75 452.50 L476.00 448.25 L482.50 441.00 L486.75 434.50 L490.00 427.50 L492.50 419.00 L493.75 409.75 L493.75 397.50Z M739.00 314.25 L737.50 314.25 L737.50 315.75Z M262.25 315.25 L262.25 314.00 L261.00 314.25Z M812.25 308.75 L812.50 320.00 L811.50 334.75 L809.00 350.00 L806.00 361.75 L802.25 372.75 L798.00 382.75 L791.25 395.75 L783.25 408.25 L777.00 416.50 L770.25 424.25 L758.50 435.75 L745.00 446.50 L732.50 454.50 L721.50 460.25 L709.25 465.50 L697.75 469.25 L709.50 473.00 L722.25 478.50 L733.50 484.50 L745.50 492.25 L757.50 501.75 L766.75 510.50 L776.25 521.00 L783.50 530.50 L791.75 543.50 L798.50 556.75 L802.75 567.00 L806.25 577.50 L809.25 589.50 L811.50 603.50 L812.50 618.50 L812.25 629.75 L816.25 625.00 L821.75 617.25 L826.50 609.25 L831.00 599.75 L835.00 588.50 L837.00 580.75 L838.25 574.25 L839.50 563.50 L839.50 550.75 L837.75 537.25 L834.75 525.00 L830.00 512.25 L823.75 500.25 L816.00 489.00 L807.25 479.00 L800.50 473.00 L798.75 470.75 L798.75 467.75 L799.25 466.75 L804.00 462.50 L813.50 452.50 L819.25 445.00 L826.00 434.25 L831.25 423.25 L835.25 411.75 L837.75 401.25 L839.25 390.75 L839.50 374.75 L839.00 369.50 L837.25 358.75 L834.00 346.75 L829.75 335.75 L824.00 324.75 L818.75 316.75Z M187.75 308.25 L181.75 315.75 L175.75 324.75 L168.75 338.75 L166.00 346.25 L163.50 355.00 L161.75 363.75 L160.50 374.50 L160.50 388.00 L162.50 403.00 L166.00 416.25 L170.25 427.25 L175.75 437.75 L183.25 448.75 L189.75 456.50 L200.50 466.75 L201.25 468.25 L201.25 470.25 L200.50 471.75 L192.75 478.75 L183.75 489.00 L177.25 498.25 L172.50 506.50 L169.25 513.50 L165.25 524.50 L162.25 536.75 L160.75 547.25 L160.75 567.00 L162.25 577.50 L165.00 589.00 L169.00 600.25 L174.50 611.50 L182.00 623.00 L187.75 630.00 L187.50 619.50 L188.50 603.00 L190.75 589.00 L193.75 577.00 L198.00 564.50 L201.75 555.75 L208.75 542.25 L216.25 530.50 L228.50 515.25 L239.75 504.00 L254.25 492.25 L266.25 484.50 L276.50 479.00 L290.25 473.00 L302.00 469.25 L290.50 465.50 L278.25 460.25 L266.00 453.75 L254.75 446.50 L245.00 439.00 L238.50 433.25 L227.00 421.50 L216.50 408.25 L208.50 395.75 L202.00 383.25 L198.25 374.50 L194.00 362.25 L191.00 350.50 L188.50 335.25 L187.50 319.00Z M804.75 289.75 L804.00 289.00 L803.25 289.75Z M196.50 289.75 L195.75 289.00 L195.00 289.75Z M655.00 230.25 L654.00 231.50 L655.00 231.50Z M344.75 229.75 L344.75 231.50 L346.00 231.50Z M617.75 174.00 L617.25 173.75 L610.75 175.75 L611.00 182.50 L610.25 185.00 L608.00 189.00 L604.50 192.50 L601.50 194.25 L596.75 195.50 L590.25 195.00 L585.25 192.50 L581.25 188.25 L575.50 191.50 L577.75 195.75 L581.00 199.50 L584.25 202.00 L587.50 203.75 L591.25 205.00 L595.50 205.75 L599.50 205.50 L605.50 203.75 L611.50 200.00 L614.00 197.50 L617.50 192.00 L619.50 184.75 L619.50 180.50Z M382.00 174.25 L380.50 180.25 L380.50 185.00 L381.50 189.75 L382.75 193.00 L385.75 197.50 L388.25 200.00 L394.25 203.75 L397.00 204.75 L402.25 205.75 L406.25 205.50 L412.25 203.75 L415.50 202.00 L418.75 199.50 L422.00 195.75 L424.25 191.75 L418.50 188.25 L414.50 192.50 L409.50 195.00 L403.00 195.50 L398.25 194.25 L395.25 192.50 L390.75 187.50 L389.00 182.75 L389.00 175.75 L382.50 173.75Z M646.50 169.50 L634.25 170.50 L630.25 171.25 L631.50 174.75 L632.25 180.25 L632.00 187.75 L630.25 194.75 L627.50 200.50 L624.00 205.50 L619.25 210.25 L613.25 214.25 L606.50 217.00 L599.75 218.25 L593.25 218.25 L585.75 216.75 L578.50 213.50 L574.75 211.00 L568.25 204.50 L565.00 199.00 L560.25 203.00 L553.75 209.75 L544.75 222.00 L539.25 232.25 L536.75 238.25 L534.25 245.75 L531.50 257.50 L530.00 270.25 L530.00 328.25 L529.50 335.75 L528.25 344.25 L526.25 353.00 L524.00 360.50 L518.50 375.00 L522.50 383.50 L529.50 395.50 L533.75 401.75 L542.25 412.50 L547.50 418.25 L556.50 426.75 L567.25 435.25 L574.25 440.00 L584.00 445.75 L591.00 449.25 L602.50 454.00 L613.25 457.50 L628.75 461.00 L637.75 462.25 L647.00 463.00 L658.75 463.00 L672.25 461.75 L684.75 459.50 L701.25 454.75 L713.75 449.75 L726.75 443.00 L740.00 434.25 L750.25 426.00 L760.25 416.25 L768.75 406.25 L777.50 393.75 L785.50 379.25 L791.00 366.00 L795.25 352.25 L798.00 339.00 L799.75 322.75 L799.75 309.50 L799.25 304.00 L789.25 310.50 L781.25 314.50 L775.00 317.00 L767.00 319.50 L760.00 321.00 L751.25 322.25 L745.75 322.50 L743.75 336.75 L740.50 347.75 L734.25 361.25 L726.50 373.00 L723.00 377.25 L714.00 386.25 L706.75 392.00 L698.00 397.50 L684.25 403.75 L671.50 407.25 L661.25 408.75 L648.25 409.00 L635.75 407.50 L626.25 405.25 L613.25 400.25 L605.25 396.00 L599.50 392.25 L590.50 385.00 L582.00 376.25 L574.25 365.75 L567.75 353.50 L564.25 344.25 L561.75 334.25 L560.25 321.25 L560.50 307.25 L561.75 298.00 L563.00 292.50 L566.00 283.00 L568.00 278.25 L574.75 265.75 L582.25 255.75 L594.00 244.25 L605.75 236.00 L619.75 229.25 L632.25 225.50 L641.00 224.00 L646.75 223.75 L647.00 217.50 L648.25 208.00 L652.00 194.25 L654.50 188.00 L658.75 179.50 L665.00 170.00 L659.25 169.50Z M340.50 169.50 L334.75 170.00 L341.00 179.50 L345.50 188.50 L348.00 194.75 L351.75 208.50 L353.00 217.75 L353.25 223.75 L363.75 224.75 L369.75 226.00 L378.00 228.50 L384.25 231.00 L392.25 235.00 L401.25 240.75 L409.75 247.75 L415.25 253.25 L420.75 259.75 L427.00 269.00 L434.00 283.50 L437.75 296.00 L439.50 307.75 L439.75 320.75 L438.25 333.75 L436.75 340.25 L434.00 348.75 L428.00 361.50 L423.00 369.50 L415.75 378.50 L407.00 387.00 L395.75 395.25 L383.75 401.50 L373.50 405.25 L364.00 407.50 L351.50 409.00 L338.50 408.75 L331.00 407.75 L322.75 406.00 L311.00 402.00 L297.50 395.00 L285.50 386.00 L275.25 375.50 L271.00 370.00 L266.50 363.00 L260.00 349.50 L256.25 337.25 L254.75 328.50 L254.25 322.50 L248.50 322.25 L239.75 321.00 L232.75 319.50 L224.75 317.00 L218.50 314.50 L210.50 310.50 L200.75 304.25 L200.25 309.25 L200.25 323.00 L202.00 339.50 L204.75 352.75 L209.00 366.50 L214.75 380.25 L221.50 392.50 L228.00 402.25 L237.25 413.75 L246.75 423.50 L257.75 432.75 L270.50 441.50 L281.75 447.75 L295.00 453.50 L310.00 458.25 L325.75 461.50 L341.00 463.00 L352.75 463.00 L371.00 461.00 L381.75 458.75 L393.75 455.25 L404.25 451.25 L415.75 445.75 L430.75 436.50 L440.00 429.50 L448.50 422.00 L461.25 408.00 L467.75 399.25 L473.50 390.25 L479.50 379.00 L481.25 374.25 L477.25 364.50 L473.75 353.50 L471.75 344.75 L470.50 336.25 L470.00 328.75 L470.00 270.50 L468.50 258.00 L465.75 246.25 L461.75 235.00 L457.50 226.25 L451.50 216.75 L444.00 207.50 L434.75 199.00 L431.50 204.50 L426.50 209.75 L421.75 213.25 L415.50 216.25 L406.50 218.25 L400.00 218.25 L395.25 217.50 L390.25 216.00 L384.75 213.25 L380.50 210.25 L374.00 203.25 L370.25 196.50 L368.50 191.00 L367.75 185.50 L368.00 177.00 L369.50 171.25 L357.50 169.75Z M320.50 164.25 L319.75 165.00 L320.50 166.00Z M354.75 145.50 L346.50 151.00 L339.00 157.00 L355.75 157.00 L365.50 157.75 L375.75 159.25 L394.25 163.75 L411.00 170.00 L426.75 178.00 L437.00 184.50 L442.00 188.25 L453.75 199.25 L459.50 206.00 L465.00 213.75 L469.75 222.00 L474.00 231.00 L477.50 240.50 L480.00 249.75 L482.00 261.50 L482.75 272.50 L482.75 330.25 L483.50 337.00 L486.25 350.25 L489.25 359.75 L494.25 372.25 L499.75 382.75 L504.25 375.00 L509.50 362.75 L513.75 349.75 L516.25 338.25 L517.25 330.00 L517.50 266.75 L518.25 259.25 L520.00 249.25 L522.50 240.00 L526.75 228.75 L531.50 219.25 L536.75 210.75 L546.00 199.25 L557.75 188.25 L562.75 184.50 L573.00 178.00 L588.75 170.00 L605.50 163.75 L624.00 159.25 L634.25 157.75 L644.00 157.00 L660.75 157.00 L653.25 151.00 L646.25 146.25 L639.75 142.50 L630.25 138.00 L619.75 134.25 L612.25 132.25 L602.50 130.50 L594.00 129.75 L581.75 129.75 L569.75 131.00 L556.75 134.00 L544.25 138.50 L532.75 144.25 L521.75 151.50 L509.75 161.75 L502.50 169.75 L500.00 170.50 L497.25 169.75 L490.00 161.75 L481.25 154.00 L474.50 149.00 L467.00 144.25 L457.75 139.50 L450.50 136.50 L440.25 133.25 L430.00 131.00 L418.00 129.75 L405.75 129.75 L393.75 131.00 L384.50 133.00 L374.00 136.25 L365.00 140.00Z" fill="#2e3436" fill-rule="evenodd"/></svg>'

INDEX = """[Icon Theme]
Name=Petrel
Comment=ПЭТРЭЛ enamel-badge icons (bureau-theme.sh)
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
    for n, svgtext in (("petrel-emblem-symbolic", EMBLEM_SYMBOLIC),):
        with open(os.path.join(sym, n + ".svg"), "w") as f:
            f.write(svgtext)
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
Background=#14110C
Foreground=#E9E0CC
Color0=#1E1912
Color1=#C8432E
Color2=#A7B36A
Color3=#FFB000
Color4=#8FA7B3
Color5=#B98A9A
Color6=#8FB3A1
Color7=#CFC4AE
Color8=#6B604E
Color9=#E0664D
Color10=#C3CE8A
Color11=#FFC34D
Color12=#AEC3CC
Color13=#D3A9B6
Color14=#AECCBD
Color15=#F4ECDA

[Dark]
Background=#14110C
Foreground=#E9E0CC
Color0=#1E1912
Color1=#C8432E
Color2=#A7B36A
Color3=#FFB000
Color4=#8FA7B3
Color5=#B98A9A
Color6=#8FB3A1
Color7=#CFC4AE
Color8=#6B604E
Color9=#E0664D
Color10=#C3CE8A
Color11=#FFC34D
Color12=#AEC3CC
Color13=#D3A9B6
Color14=#AECCBD
Color15=#F4ECDA
PAL
uuid="$(gsettings get org.gnome.Ptyxis default-profile-uuid 2>/dev/null | tr -d "'" || true)"
if [[ -n "$uuid" ]] && gsettings set "org.gnome.Ptyxis.Profile:/org/gnome/Ptyxis/Profiles/$uuid/" palette-id 'bureau' 2>/dev/null; then
  gsettings set "org.gnome.Ptyxis.Profile:/org/gnome/Ptyxis/Profiles/$uuid/" opacity "$TERM_OPACITY" 2>/dev/null || true
  ok "Terminal palette set, ${TERM_OPACITY/1.0/solid}${TERM_OPACITY/0.86/ translucent so the painting glows through} (open a new window to see it)"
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
  local reset='\[\e[0m\]' muted='\[\e[90m\]' path='\[\e[1;33m\]' branch='\[\e[36m\]' red='\[\e[31m\]'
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
rm -f -- "$WALL_DIR"/goya-*.jpg "$WALL_DIR"/petrel-day.* "$WALL_DIR"/petrel-night.* "$WALL_DIR"/petrel-login.*
# Caravaggio, "David with the Head of Goliath" (c. 1607, Kunsthistorisches Museum, Vienna; public domain)
base64 -d > "$WALL_DIR/painting.jpg" <<'B64'
/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAUEBAQEAwUEBAQGBQUGCA0ICAcHCBALDAkNExAUExIQ
EhIUFx0ZFBYcFhISGiMaHB4fISEhFBkkJyQgJh0gISD/2wBDAQUGBggHCA8ICA8gFRIVICAgICAg
ICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICD/wgARCAQ4BW0DASIA
AhEBAxEB/8QAGwAAAgMBAQEAAAAAAAAAAAAAAQIAAwQFBgf/xAAZAQEBAQEBAQAAAAAAAAAAAAAA
AQIDBAX/2gAMAwEAAhADEAAAAfmak4qspDIoQoQiQJUqSjBgUaJBhAMJCFSM1bAKwYCBKwIIJASS
QkhBIowWDspBAQgqOBAiKM6uiCAJUqQQkZWDFAyyKYSVxoLDCCQkIJIAwQZSBhCCGAMBIQMpAzVs
AFiuOSuOoCSAiAYFGigLKBwsGAikrBgsHixHVSGQKwEDBAQkBDAEJDAQGAWxSFYENBTIQSBKkZWB
AzQkdaDCBhWGisoVxYI0hY0pY6kdYSGIJIRTBQQokJCCKYQGQWSBBBCCAwgMhFsRIGCxWBJICGEk
hCCCQEhgQQQiEDAIMACQgwUkgDRBGgpjCggkkCCoVMUAwkhQQkQRlECjlYEgkkiSSKwBSAxQTAGE
BkIligjRFkJJCKGCyEAjAWGAhIQ5SsuBIwJIwsIISFVpCMCLGBCTCBhUVgCGAMgJCCSEMYgsECNI
UFaJECQUWEWmQQyPEUwWuAo4AhxBYQTCRgqkCoLFSGAhgWQgAJQK6gJCmMEBkCjKEwLAYSSEBACQ
SCBkIsMJJCQEMIBDCGFJJCQwBIICCSAZHQkEGRlCQVUwoCCRXUrsULc9DSvl3YwxbLmSQkkUyRIV
I0kIwYQyEV1WSKhKkZSFUiBIIDIAOqSFVeCDLCghigNAFgCGAMICZADCowkCSUAYQyQJIohFkDoF
1aGilIGAsDKCIjAQIYBgAWU1EcAS2sMDKYAhKkZSAgkiuBCIAkkjKCFSGKGCBKwZWAAYCFVkhATE
khUGFKyxFhBFMVSrDAsiwkWGEZXFhBJIFSAgwWQKyCBghJAGLBmF8tYtpia8xXZnqaWpbRrCpYtV
WRissgxrZHikMBDJAvWwYrBQghgFYEgIFMCkggjKhBigEDEEBkCSEkYAhBIQRlKyQBBgCIENIUMK
MJhQ0lWNLFBhChHKlCCSsyWkFUhEVlYJAywSrEikZIlpephpIkMYCsCQALAAJgDCSEChoRWgoaAK
EYCEkiiFgRoggJJIKYAwMQEAhKoGCMYQCQZZAkEEihkAQYQAiyRYpgDAQhxC5gR2WtrBLUtiWWLJ
ZEaEBMqR5LWrprKSFIRB4IMQwJIEgAkCtBEkEUyQgkIZBlYJJCqwkEhGggxgkkhoCAYQDRYNBJWE
BJJRIEEq4YTCyLUVqwgyiIoXSxGKnNAgoghDIQCAgMthCoWqYgJFDFWEiOIAKyDOrEVlCphDGAZA
AggDCyQAaCmRYQUkIWQhDASCMIxUBkGUkAgDBBwAErAsCQEEEIAYAgEkBBApkgDpXNrsl01XHSWS
XI+bVjmqyw6cmMIgji2LJq0UGUV3V7xTLqgAxDBFYoUsKkghFhigmCyEBkQqQpMJAYgJgpMFMKqR
EYgDLINA4AwiEMAyKFeJWWFGERCSRQtOGEBLFFDS0QtCPDZJJAUi1hCkBCkSICANFYEgGkAsKlga
KqOqQhwIYQyEDANqsCMgoZQEEBUkZSAEisARiASAJhCJBCrEIJIwEjQkMFjKCQkIhCCAEBBQJUkE
BIIptp0S2A242tLpcxhLBYplIjy1y6uxnevO6hqouao6WRGFgMNSETWcWJrCESxpCFgYkKkIhJAp
MiSGALAEZQNIESBBAGkUBgJZIkBhCsGKtBBUIkoyBWiFGgMpWJRKOjqQEEwskAGlCFRxIASDLCEQ
BBCwQpGBBGkCMqoCi2sssKxUYEiFgKwg5EGIJFZCKQK0BGEAVKkEJJINAAkEEICrAUq4GVyKykhh
IQRHQhhCIAqQESEVgSRQrAGWaJrLfDDPWZRI9isJmyvQLaLrL81DpOOqYb82sVwTeHrZLCgsFsgI
t+Uld9es1h0shDwGViQkUOARgQEAYEeAkBJDBEkNAMsSSUoKjSQEcAjEBIiBhQDEUmCwgMEFECtY
tiIxhBDChoBWWoQRq2gsYKpkSSMoDKkBBZFg4EgrYiorEkgoqQjMsDWwI6EsCkLKwBIAEEhUhEFc
MLJAMGAGAQSAEDKSCSEkgwihUkkBIrAhJAlgFV0JBAoQESC2165qyUnG3AsuUYkWQCu10o0t1ePf
n7Oz2uHbzPP95gzr59k9ti9Pn8jZdp68seXv81cD3175pKnsei1KDxpc8sruYxBICjEOBbEARCAg
MBGIgWQkAhAYEggMAIHUSFIRCQkkEIRCESCJBYZbJIiOYNFIYJBkICIqrYqQwAsRqUMBSYoYhCgU
JJAGAJIQwiMYIYFK2KgMhFYiBwqvChatxY0BIAQkWGBEIDAESEEgSsGUwUMBoCQGDCAgkAykMEHB
A1ZUKNBIQQQBMvWt62lNlb5ukF86oF9FyGEq3Rm0Y6dH0nJ9D4vZ0dL18tZ8fRy0vJ6vnumfJ2bc
3r8u2ZNGN46ehi1nDR0cPbir1trLtSZUWLrOsZjKWjXMMBBICSBggZIQEDMjEggYIGQEBgtghJAQ
yBIgpkCRAwGBJAGAhhoQEJggwEaQEEgAQQSUWAhgRRIAwWBIJAVgqYLCywMiQgqgksaQqIVGgJKo
RpGA6WIAwJJCBgCOBIYQEAjgEjCxoLCCEgVgBldQoSAggggwkDFgUMJIAiQWQjbchlsWxc7Vpqim
5Vm1S43FFtDWXbcfpeXbf6d+n4fVlzbc8vP5/oSeXPocupzcnUqXylXU5vflRj15enJarG3jDn6G
HtyVba7BIozSWFkeIVgrKwCASQqrAI4kIRAyQhDEBADGEMIQQQwBkASCQGEkkCA2wQkIKKRBhBBZ
SrBIkVha0UpGECsKmRkCkEkJIBDKQGQgZSsrZaLJCAhC6WCkhVKEBEGgYFlbI6wkDIEqCEMANARp
AUGoQCyI5FdYCstQiBEgSu+XHV6rzGdKRN4KshDCQGABUMAIwgwgLHY43099Pf8AL7uTxu7TNcmj
VzfR5AVfrx3/AFTxH1PwewLfTy3Sbc81Xju5rWajH5vty9pPnvX1nq8XbzBKmHbksiWDBuw9OaFT
05qt1NFkaDZW8QyADAEMFhgA6kZXIDCAgjKxIIQiBggZIGQEEJGADJAgAJEJJFkMhWBSQwivCtiV
iMpDDYpDkDrKIJYVZRhDAklSQygyAIhEsqqEWFcISMCsZWFaQUmDIYghgHSwUEBUqR1JHjwgkApF
sECQq48MhVsQBEqSAnqvPdnnvBy7at5kK2FWhIGBCAKyikMSCKwYG+mDnv0XZ527x+/zdi9DpOZz
PdeQ6efJrPR1n030DznovD6Vy245Zn53ltzr+d0W9+fGyTF246qR3k42ulJdDpdjS06ajPzOzxO3
JlI6c3QgBEHet4MWDCQMgDCABoAqbSYZFMJJASQBkhJCAyEIJJFDFYIgIDAlSCSKyyBYSIVISrgg
gBGshgI0EFYAGGorQRgVkkkhVlgMJCpEdKhBADEkDKHWwWFSMhglWoGBIwYBBArkqckZYoQIQSCh
wRgSEEgKkkAALV25LcmaZDrIkgA6hikZSpAYI0gohLA5zq1bqM79f1fIe38Xu5OjsUY69HyXsq7y
8P0e33NZ13pOdox68y8qrXg1rqeX6vn948rg6qe3xY/U+d+o8t4fE/S/H8O/CanP6eGs4Fs6nE6H
O1gLYnTEDokMcDAxJCQEEgIwgGKsIGWngMEqwIQQSEBhCIQgBKsSSAIhJCKYQEEghFIKsIZAyuAy
AkBJDUhgIwBIAyQhIgAgkkqGSJIFMkAGrIQ1BYUj1uEoyiEEhAChHspuSEuVLcpXCg0kChgpClih
iQQMgDFBYqkMKi71GNUIZqAGWSAgkgCSBWUjSEEggYkup0zSKVD6Lzp59PpGrxdnk930joU6+Ux2
PXNajUblM+ihrHyuvzmuFz+rze/PiL67r65+T9rZdw6ZPOer8nb4+gP9D57Plsi3B0ubYoK9MOEY
YhsgwIIYCSEIhBIGCBKuSMAMrEEIphFDIEiBkIDISFQwEkYAMIAQSSKDIkMhCrQRCoggSpQwSoyw
gKjEEEkgqwoGQkBiSEAJVa3rouIkggSGEYxQbESByVLd0M6xX9OzGuOnTw6znNles1pYKUdLp8+v
mpo3azx59D4PLt5rs2fTc35fyPe+PrJb9Hrxv5lN2L1eRDFuWuq6Mrc4rBBGoCVJAQqYNFIJAWVW
oLCAGMV6c+iUVWVqSGNfp+X7zy+r0F9Nvl7pW9MtgrW2yiVTVePVnaw59mLc0a/Pdq57N9W/OcHj
vaeJ1PDbKb/f4cR6CGOgpvma7E1EYNDwmBGUMkIGBAYBSBhIQyKzIyGSAkhDJAVlqMjBggSCSEEk
gYCAiAkgJIpgiEGLDJEgiSEWyAkIZIJAggaRQySICKkMAxAIIMIJUDCiIRQ4C6WQIZYVsIs9Bzue
69eTuTQu63nue8Oe6npzqWJrJ3ZfW46drQdfz/oeW668brj1HlPY+Tjyv0b551u/Lb5f1XlrPV0e
U6aY8X0rzFnl0a70+W+X8/FRg28hkYkEIrKEqxISKYQVxKeAxGSDX5Qt6VvKzwnufZ4On8336bK2
zRRZVNqsirU9TSZrsmlHL6GbeeP6zDez6BPny6x9C8xq8/nfGS4evyWc/fyLnLFbvwiRYZhYGQQR
IGGEhIsDiEQkIIQRysGAgQIMAAgRWgASpRoCEQEkhJAEwEkiyBkgaAIgQQAqyySAMKAhgQMCSBJB
AQMsJJCLCpGBFhgotqUSQgYBZCWqa0utzWHYyY5jWvZzN2ddLnW58behad4ClN4t6vHtx07Htvnn
Z83p7Pne5x516y+W7txw0uw9+XqfN9HnZ1R7bw/0Fnd897XGxvma6D6vHWkGpAWRIQQyAEJDAFlh
YkgE0ViK4FhIsIEjqp6vL9rz6fSF15vm+6p8Wuwoa5tVlU09RrWpLbNSurPZZa+jMY+DTxPT59/L
us6c2dTnU8/0+R24QMvXlIrytaryRSAMpCVYkViEAgBAwYkKjQQkkWSFIrCADKEIIYAssGUQIgVh
IhIJJAB1ISpIYCCQDiEEkrQRGkBCpoyBYUeQwCiRIaLKKMIaABEitUZUBCFWRSysMsg0Uo7JDVAM
a3tzGxvZgiayzTZWRxnXaMd+de0Xxmrl2p287fvIzX5601xWaPUeW1Wa87pjpzix7efK6trMhkFH
iJLQViwlYtFVwgjoS2tUCRAssJCoylVv+t+H+p+H16a2r83bj6s6271DVTTprnSoWombndCnpnyV
ntK958fT1/M9DLnXr59LK+NlH4Vxnit6fLFZit2KmCQ0BQRoAMCMGJBAQkraEKupJIAiBgYgIUFW
SAqGCEkikQBgg0IQlYMCBYYpMASASGIDJKIYCEUSpISCAOKZIZHFkhkqxgQEEIgBBQJiCBlUMCOl
pW5iKrKMyuR0rl0qkmjBdGj1fX7Xi9vi+T7rzK+NfrZ/X5eW7jfO/cqcfTTQG6cdmQCWrVVqRCqT
VNaW9OJVyEaGzaHsYSNEEZzNV0LTjr2KF540CzNXtrrMNIrObq0QuaqvX2/Lp6Tv0a/me8UaKLMG
LdztN+ji9JL0ImojMuHF1MG5RzbuF0m7kZU65fDobfG8rnyo5hPo80JNyryKZCKTEgIGEAZANAQi
QYSAhAQCQyEhJIVJBAFQMJCBooDBBJFgILFMSSOIYFZTCSFBIFJUkIg0VgKwJJB5JFbwgMg6yBEh
JILCoSGK1dLDGgsMIDFFkIpgApIrAhBKKCCdXm+q5dvdbcr/AC/o8zyfoPM+jjiz3V+nz55o6G86
eD7HDw7eTnRw+jzvqq0Y3h0iVTmro6ctwztY9lDJcssittNstD6UlRWBUHSySslimSsK5TGpZbEq
NFd3czrn/S6Op8/2PdTZjUptpszc3qUW+e17uT1x6CzznUxei+e7NXJuzN+T8x7DzHq8+AWN15K5
olt4tlfbipD75o0eFhhIQFhCQEIZSQEMhBGAIxEV1BCAsoGMgylSQEgMBCVWGEkgsMITEgMASxVH
CgyIGVgSEWGKAwAysAyBEg0VoMKpJIpgljQCCICAhY6sCGEVwiNDSIyLbKiXKCgjAEjLAFRonTmt
/vtq/N+lq478DNq4l2H1eYNXfvM7HL251qz1Z5clFy9eJuL56UZdfG3ySRuvIAuiMWAr3LROjdnX
Kftas3gW9yiMJTBqdQ8jfFid3sc+niLvVeM1Onv84lnqetg9p5vRma+/z9iTOeo1N2syi6iqSrWt
TeGPM8z0vle06vQ8NdvHvs/jxjp1fPyvrzrumHfM88HtxVbBrNceAaQgKI6whgAWkJICAgJkDACy
IYgYEUi0yFCCCQwEIUGFIQQSQgIIQRlgGkkEGUIApEBCChgJIISQLDAWCQAZQsliAFZTASSGySBZ
IIIgsaSKZAjFTKIwqkOoshHsQkC2AkIgstJ9Lq9L4PbOdp8ty7cnlJm9vkuCTWNASS2aMLS6qVAb
qqLNGfHOmFFo1iojpS87V7n2Pm7/ADrv+2u4dfPaeynLfMO5GqBrDOarZWmLl92mzxftuZytz3IV
uPXmfL/qnifRy8XYt3s83svU+L9r4PZe72c9LVfnhLqL7RnvzxW9L220zLc5fM9DznflnSxfRwBE
DU+SzPXrp686jHsSWKKHAYAMJAujSlZZFYsYpW+vUqNkRQ6hhUMEGAJCAErBwINICQNAhFGCBBAZ
AQgDKQpMCEqqsAQSQMBSRgskAykosJWRXQyQgWDhQMUZSViEiEAgWQhkigMqEgq0EKxoqSuwMRXR
SyqWK22E+l7O94vXkz7uJw7Y/Idny3o5ZmDejgsV0BZppWsyVZRmO+dujVy0DSazEt+hcunG+i7N
Xh9au7SUl65YgC11WJLZEIa7arKMmjnRX5zp8TrPR+r+de3zbuD1kT5RX3eP6+Pc978+955e/RZG
57FGmmSiyt2jm04ly2862rOUnE6c155b0+cC1SpmJVg34N5eqyvURyNYAssTKt1Q1VsrO9jFbKEc
1waUvVgAQNCqlpAZWlC2ha5cCgXiymPEWOtBgo0EQwghEDBBhIAiLJIkhBJGUBgCEEZYEQDAkkKo
ykEkhBIsIYSORGgQspJIBWIISsrMjEQykhgJIhhCwmAgA7TTDfVV9P4/VXVfi8/bH57o+V64xci6
j1cDW1estaLJo3V4UOZ515VdPNqyXmtZUJ9/jR9+bvne1bwjLVqo9DVqgAVhFhnqA9UpVeVq5VYc
eg9M0+68d7yMmLu8ePN+Y9Z5/rF9x4j12Neitps5aNbqmIiib6HK6vDri5sGXvy0ZA/XkHgAkCOs
RaKDV15wrq1ih3sStLLjDVetVOr2PDMbEYxTRqr1Mzsm8k1lLjS8tiwyiO0Uy9BISISpCCsKMLVf
TqAxrJBEBgCQSQqSSBKgsiMSEQIy2gRhYYQSDEQkgQyAkjCghYwIDCEEkKNEBFEiQAZUhMCGCR0U
Qix4CCQpIt63fV8nr/F6nMo4daubbzbOZ5PteY9PKutk7ciyOO9eeK0k6cxZWa34GMtVm36Lz1k9
uH+f67ZVRLqTJWmpMgXVKnhpJKUdFrSUD0DLovP0JqYn1dCyj1tOzKnk9nmXPB836nz/AEtPc43e
mutu5VnK9pEezBzunxc77vl/U+K1PKQH3eS2yaee8yWZbl0pXebqkqsUj6FrHF4XTplTL1OXV1Wz
CjZ78tKZZYwuqzomyxchurSZtuk4i7sm81wy5UmAYQLVMtspEXtmhtOIS7kyktiwMQ2CRrEDBVZS
hBBDICGEYQMKKVYAgg0UkIgYpGVgQGJCAMsimCDQQYrBihRhBKYYKxIoYCEwUOKBVkIBWMFLPe+d
+t+bvtdF8foswHBYvB2+e655GG2j1cEjV2MVcOP0Hs+W/n3oPoPQ5b8R1PSjlvkTqV41htemVzVU
aTmsQ06KZabcaV17efri6uGyUkTdNGlIxpqlZbN2gzbbbblmRrBzNnM1nmcTt8ndxdzkbpvv1rdx
3XvxNrOrj7Mc13PCe58L15+Stz9D1+a2zobvN6fPZ/RZtZ88vpdtni9XtOjlzet2PEdeGDd0cC+X
1TT158ZL8xTSX3m1n05qVb9E1xenm2UlPZojnb9O7N4vnfpXgjLi3v0xyxpz7zJAhIAwIAVKmAix
okMAxUhkQKkLCVGhIrxoghlVbqUAZdSQhRDASQMkAwJGWBClJCyoZCAkUkikyIwIYSBlAwglgZbF
dWIpQWxGqGQr05/XY17H0mbV872NneiWvm6eTqZPO9Hg+nlmUp25BYwz13y/RPZZOp4fQtqyQhRL
Vnspuq6LF56Su2sRQtaDnXNbkdTOvKup8335/RbfE+w46uYWY0gvOs53eWS+q3S5GSyIaBcl2cxc
7p5dOZbYjW7XytPPfSOS2DW6rr813+R0z4j2WLv6xbl187n0y0XpqDTQJej6LB0unn5nLX2Hbjz/
AAXrsG88/wAvfXpnx3Uby9ml4q6OHuZ1i6WTrS5OR7PzadOjsYZRsz9Av8P7ry8vnW15tyrmb8es
419Fl1njixNSGQEYohkUgxAVcBBJJCSQgMCQZdGW3PK5SWWIRRmy7G+VLU3gSQBlgssrlEksgkAR
B4IGQJDIpYNADAkgGEBIINBJXghGUoKrqaMBpoJKPrfz76z5e+i2qeXuMr4tSnkbOT0nP5ujF6OF
C3V7zUxaB6DjdTHT6n1vD9/x9uyMFzNgozLflRJtxnTN1Z6KJdiZM1dCrl5a69HFw9cdjkc/qbxR
6/zxxr3Grl9Xz9LnFms1V2IR6pqXTO6Gp6yrPopXPTci5K9NDVDLVLusw2TWqzBsLcOyqyixE0fP
BZK7q0r6eP2++dXI6/H6cOrqsTWeb4PqeY0qR+RqL2q+nrODo4/UY15X03nfUHI7XN2Hp+B6XlYu
THlq3Orfy+7nV/hOp5qpVb6XU4l1FKVZfS6ZfOcL0vH3nnmyvpgMGRZCQSEYEEECZAEQkkGUxbc+
mmWSGxfRcb6F5vTr5fYxeD3+T5foB7fI3P8Af8Xj1+e368fu8K1WarMstoSKTYoYIIxpWhgGCUyQ
MBsIhIrBQCCEEJhFYrAqsr1CQSNOnL7T1uPT83221rnhsZybmXj7OH1xnytT35PAbI6vLpMoxuz1
vir5fqNvh+35+3oaec2LobDmjbTiy1rzY8XTO3Jmp689VeVd5apjrK6smeXbVQms+q9z8f8Apnk7
+luy6PP1rFi6zWlyVUXVApFiVXV51lTRVbno1Z5c9G3O1WWtVddQh6Bl1L60G82nO0ttdPsNZ1dJ
uJ28mLt5u0qeK6Hzreabb+W1i36fWbxza9Y56w+owaZeHvu5+pso06Ds8PV5VC1PUa3Yn8zAK+/0
zeTnqMu6eVzJJxduDVGOm3WcOT19ieEPtvG9M1gjWYVISpAykJVgAgKkBIhrpYzea9K00e48P6Tz
er1uGmzw+3h9fHv78ezxO/5zj28vyt3tfd4vn1PtPJb50xD24PFaCCSAqrABGgJJCQqRpJKAwFkl
gZWGKMpEKVq0oAwPtPGfQePb1LUt4fUKUq1lczcnec/C0c/0cYrDeTIQ316s60cvq8vO1dDrGnRi
fO+rZx2ze0OMY6+fAtmmgPrKy6S52sSkQ5N4lKpvm4gq70fmrsa+z6+T1vl+25LF1K4WsFd6WZJb
WV120SrTZmUUWJNpXYstd1TWvnOayZVo6YttyX1ZXV6ZNvpF53XzJkp7Vmvz3N8bSbKaLauvp7dl
u3RixOU+pZvRxPR+N1PSec9d53WT1+B3peLz9Ep+lt8LC1U+h09Jw+586y7Xu+TYubj382jbsvjr
cngUWdTPmh0fOW22crP18PTGWGaghiSFR1DBAJJICFR4kl0bMX1Hh6Kz1sXzvo4PQ8BdTs+B6fmP
V5vX8jiX2aPeeQ9Dy6ec4PQw+jjzh0MHfykg6yYZEVpSwyITAQwBBJDARgKGgC0FYMCxbIpSyulI
NH6b8y+l+f0dqi7meTuo5ebrjRwa8vfiyLN5ckgc6M2a0y8+lVRHTBaEYxpYCoGS2xrDbnQV6s2x
MuPeOllx19MW1gbxDXogB5KzWen572+58V6nxerpOhxqWK9yqMtlKW01VTbVLVi2YtM5SqauWqY3
YahUyWZdSupk3hrafRWH2eKjr59fAPeSeMfyVR68+mj0F3dzcvUGxnLkvzyxZat/z33XzrT61531
nlGeJ3uP1Tg93znvzxfnem91j9rb4iTn9rz/ALvS/jzjS6vVcrEl/HzrT1egxmKt+UbaaKdTqqK0
w5+3yNZrgbUiyEMKRZAwRZCwsnXzr0/r2y/M+lRxef53rj02Pz1ffh0Mtd+8LaZL093n259L7cfc
msvlvQcHrxkh7+eQGCtiVJAGCQ0BAZKMkIDIBkDAQOrAZTCo6UhK03rPI2Z39W4XDz+X02ZVTvwJ
DWEw5oaOrXVDNiNLVkCRwQwCVhVVqbW5lFx3M/IbU1Z1OsQEWBgCyp0Dppszs2p28a7/AK6vofN9
mLP3MlmhqLLLzFAGSq6b6kppszrVk006Zs23LWcSuasVFivDfm6RZX3tY1ejow65a8dnYsu8fTz1
59mvi6g9Uvr0yXLomb0szGdbBNU2V3ryfFej4Gn13zPoeFM4s3a87qb+64l8j1acc3j8nq3dMdXX
Zwcby9LnadZ0c5u2YPWWeVxZxN+HTLv9x0+PT5yn0THnXzer6NwevPyV6Hvy5x24N4MYALBEaMoh
BBJKPVeU6mOn1fmDj/P9/n+b0Mnu8VJd9Yx2EF1zDHWSuhNna5L43Rzb8vbkQp3yKKSyRSwViy0V
2IShlaJB5FseIZWkA0gCVcBJER1EhFKYLDbSZdlvO143pcaOfSuOkqmnJrPQTAtz0E56anSrwmzX
VWLLUWWSAgIiOBAyMKGIgcCh2LLVsx0b6B476V5PR09FV3m7Pi257KNGbUzawYFbrWdTVVVFtRTT
bVouW+istN6LXn0Z5c2e63rjR6mnLrk15vudXjKb7UK+ao+k4P2O4TndHn5hvrvo4XzS6FCytXbg
XyS13dJ9HwWHEs8z63zy+v8AN+o+fxmyb/Jbtndr4Ws3HF6BUzdPfDdWeZxa6pwtrfrfkvoHHUo1
r5+uGrXWuRdL51w/KfSKumfknE+18jvy+Vn6lss+SP8AYq86+Op9cz6z8pP0fm7z4mey3HgbPp2/
l18s3Tr5duPwvU8Ptx5NlT9+L4NWW5uNTD6st+d3UplKwa+nIvUxFVqYqUaJZKsIsMkIQQkQMUjF
YMJA2VWQShFENBHBEatGJQIdVFiQMBICgxUgDQEJFhAwYIrI4CYCEBathopCICEg02pdy7ei975T
13z/AF6dNF2UUmsOitrnSVVDWlKyla6FYqps6Z6tpqqtsqrQfGRqJ6lb+nGrbq4dzp8tovtGbJzK
rqb1W8ej9bVzuavLnazZeiy05gZbVpK38Tp+ari7Of0OmfZa+VsxfQ8bopJq+ce/+dtN5PqYumfW
eT9d5OVezyehW73/AIr1+HO8z3PHKmOjT0z9W72Hd4fTbEGKmfXnWgiS3G1CsvbqKt5jKm0HOG4n
Om2gpDtNIZ5/U73j017ef4/Q43o4I9KdeMoevUuUkpBGpHFkVF6xWYlVhUKhbGEJYFeUCSwyQMLF
RIIwgSriOCkDKoaECxgVugSrIIQSFQwEgIJIVMJRZCLIBlgUsIkkJFZSOIF63IqMWSMunbi7HDv7
Tv8AI7PzvXZfVq1gLdXZiWykuREsmeYVuryi21ENVZ7qrMtemmqKrEsT0zW9Obdqzxl5nmG9t+Do
7lnl8Z7XXF/seN63lV5mvzWs6NOTedLK2LNpvyBpdHN3WL5jrcCsPV43X3n1Gvm78a9DfTrw894j
0/l9XgPj2dufqvPdPLz3yPVeT7NnW91x8vLXn/P9Th9cp0MPTPrW3j9Lw+nRKmlspiZ0kWS6qAlm
m3I5pei6xxE1mY04rXVTzWbU9VVwM00fPHm+jj105tlmTP0sfXkFoGstTborHYQPVqMZLo0tmPqY
QELZK2SwEywvWJXaEWMASFCLK6KsoWVxXElIgSyAD1uilSqSuyqiwZCBFgMRZIpIZAQQEMSFQAsV
sFV4CSQJCCQhwQsVyAeyi2a1+n8z7Ly+n1PQw7fF6NOvFt6c3W1ZOfk24Vmds1YuFdi7RtPJmp6C
/naOW7kUoKLKzP6U6uvGnq0eU1izChbfmZ/cpo8P6bwW8dDvUba9B1BnxcHn2m50OhmuymJsMt+e
vJbpswrWfmXZdYo6/D7K+g6XJuzfo9F+Lm8LxtfO6XzmjLo68+nu4/b564FluavsXDHQ5XwPB63N
65r3YdTXvvQ/N/R+T0esfmXYuxc8xpjS+Ol6W59Ye2i1dDZDc68g4Wpj85hzerjqy5aumNiZ67Nd
lBjTblWU0LR0wqOus2dTkHN2UM0ufoc6zUuSklyhSpxLEWxLHWEhjShgBwFssKEtVXhRYBWkIGBA
0ATBVYKsksldigtVkUSEhgqkAkIHV1ggRpFGgJFkWFwiRwohCNJAhSEC1a7/AEXN57T2vifb+b0+
k1Ytfl66dnO29Oe0JJKeZ0+Zbly3ZV4XH9N57tMDNo3nRsz6OW9QRcVPQYe524lMvjd891OQTejk
D3Os2dzR5bOfG3Y/Xdcz0eDt89t5vp+VK+py+vuaa6K8VMxqtz1CvR6RSzTmtz6zV2uH6RetKBm/
VfPei8nyvjMBo6uNoos6Y09nhbcXp8L0XKmk9R4PpEz6qLMern7a16udby6em6XjtPLr6/R5Dqc9
ei18vqc9awq3NLpM7sUZS3xunxvp450os9flat66tSslisoXr2S1VX0QlVybyjOYQWhUZrZcp0JS
i6pEVhrMDqIbDCS5JpIZYDJYQxgKVp4kLIphoIPFI0WVEdAGEimsLLBoCFSqGEixoGSAEAQwCQws
kDIAiRSsVHEBDPVTXJ9p0qfJ6F8H6/ye81et8l3s9PabeV1PN00aM5vPpnGVfn7shzcuvNdYMm6q
3lzp56x2WIh6C9rpzOOnyvTkFspatzW+qSeplEzX4H1vndSztjZNbTbyjk8Z66t7GO+EQrNVZLMW
olKLY1D13KZ7aLF9B5/tS7rc9s19X8R6/wAFyvmsO/j9803026ydFLZvT18850/E9Jcedm/l7zkt
szXOu/BJrpNgbGun2fL2Y172eR38e3ptXF7nLd10oxqzzOHh+ni3Ken1eZTZNZQpaVSypWrMLNFJ
zUSPqBbrc7zno+ixrip7mvj08Lf7DHNcXN3zNecHqjrPj8vsMe8eRX0XN7cufaib56VoeUPVLGAJ
ItZpRXVKmW5e3PcWAQJghogqxLKxioIpAYLASRIrAhViKYGSEkBIwIwaVZJUDohCkEMWaN3uue+V
6WvB5fQ2Rytnj/XeF68j0+Tt09r3vHeq8/Xo1xc5tbNLNlSiXLl1Z7cVdlU2c9yzVGzRv68U5qcf
pgmzjTWgbPUaxj9MtszXQc1zxtFHUbG7Jsiry3a85pRamitgCY1ZmsyVmyX4dZS1AgpevWUzX5qt
934b2eNdjLY+Nem+c/RPmMZeF2OP2ytyWXNiFZdz0bs2rTzrjemAVuyPcYcnZrufPnr4tTKSC7by
nzr1vqvmHe8/f6HzByfP28/xunyvd5Kyh6c3dJKCrUoKQLEaxiFml12+jxrJ1PbbvH6PNdfoaed5
I31LzeV6bmNecp3UXaJXXvL53y6zRTdn7csvM7WTpz5LMvbgUsVQSEKGKt1MiI6agursho0Cpgpj
BSxCJagoMCwJIIhWMSSAkikGJBCEEKSrRBBUUwEPVjB6vtbvP3FOTm8+m5efu1B27efzvI8p2uH6
OVmjJZZ6D1/gvV89ekrpPHYNSVssyGGzWouWu6qaHVus6c6+Qvn+mWbFcuTudjs6xmvr3SacFmdD
ztGZWvjS2pbgMHG1V6LqCSkUuV51yVXTF1kMsJTalzTnvot6Hocp569DBbl2vmvuPnyzmb8XXKut
lyA8lbrcnuZvIouz6i3LLL7qFjTlxtZYcc1L6UkprdaFlZs6Wvivz3rz1krdZrNiq0M0k1KwbGLv
LRdO/nVXt/NfQvL36NpTlY1VNlmcZZu3FMk3iw6OL0kXmbOmHyjLqaaZn3hq4NZow9bD05USDeYr
MlQIqCEAYgtWyWSBCVsEtCkBYiOq1RlQlSNAUMkIQQAxYCEVoFMhJAEkjKGu91jXO9TRV5fRfydt
i8u/oIS3Fzjb5p+L1520kdeTNXZNaPTea7fPfpdXI3cOu+trOeqxcmdVSy7WcnZXL0514l8zuW4t
/qdTh+j0PrmBaBXCxXRdDNXcbXgkDl68NY3cLRUax0OOWnJdk3kRRYwASRjZjibl9FitmNdLrcr0
OHB8V0uNtpyac2pLKn1lyslu6fK1xlqYVWbWsWpsqCtV3mGAtKmVUKKXSyxzBmyBhSAF0MW0OFly
2xZpr6eOnN9JxvQc+nS9jxux5Ou/Pfg1gZKMuOt1Srna5beb0mXg7eP6eE24F6Z11WJkcuijeWVo
jVXscVyO3FK7qaBgsYBqFkeCyiGAIrBxWACsIA6qgIZhWwRgVjLEMkCISK5VASgaKCErN9fsee9q
jV5+6WWWZuavo0y8kdSnU5nM7XI3jk4tWDvxtW3ec3R6Htc9+P6/qN3Lr5/f2tnLfCt7i3PFm3Fr
L6PO2nc5OXnLi73V6nTGS15cJYqjWV1EKsFdOWkEMqouapz76SzPp56qAtHHbSuXDox6wwrtRoAj
qFay9bj9YurnOl+veSq87i5Vk64vy68qK1VljvVYr21HNiOlRBmsbOyazDJYQGJdQZUBlR1YYESk
mQFsA6PJYr1D3ZtcvbrU8evT61XV8/fuX5dfO7uL2OSzlPRfPTnU9Smzlc7t8/TyvL9Pj7Z89n7e
Ltnn32WXFFO+iKYZrFjo+dYcPS53bjEY7wFaKkliIRBzRpAGUYqQxSQghZSV1kBIKSAgIYEKjKYE
oRWDCyQOmn1mdXdBup5fTVua3nqh2MqnQ8UNr8ZvHW5vFHXODjdHF6OKbGc7HpfPdvh16L5tPOnL
z+JXZ5mb0e55zqek5GNW8yz1ccft6F1iNK7ELixUNa20W1JejrV+PVlgU3YVOa7DSW0XLXlurKVa
i1KLM9mOmxN4VlMjSFWzacKV9PldMbDdUu7q+c70vCp7fEuda1W1nrtrsZ67BrUaU53yCVybyUaI
CYoZYkZHEJUcR1IgzWVqxmDEuqeaWqxLk9DF0M60ev53Y8frnWzdfht9ePezZz+lyDQmbNnerHRQ
u3JStueo0bmNoemMou21g5na5Ws85qrO/GxqnlTmdDD051xD05MshHrg9TlVuquZWFlVo0qJalkZ
WDFYoBASCAmCuIhUwRg6qCCGWCg7I6Xpn7fl9SPxPQYtwtTnoGkWbLsmVOL4i2evja+W2s+f0PCu
b7cfQOj6Hz/ouPTscW7jZvP2c7t7nosHIszqjsem2s5LHVlaNOKwPXdTJoz1VXqoliX1I1bVFiyt
Vw3U2Pxuz563eaJKgNNU5nWkw7eXYgrOsWEQd67JW5/Q5Rdvy6rMiTHXQryhPWcjneixrgWacWs2
CQsOZDSMkqylV1GhCAFRwIFWQLpYKyqtj1OWqy5r0kBsQjoalsgVNfU5/puPX0N02eD2Xa6bZLur
gv3zo5Onjc+l3P5XM6vVjztkdQ4HmpRTV0ytuSdMdUunLpVxOhye/HIbK+3GW0WrMmzLZjLp14wF
aMcQliwsKOR40SSCqYI8NKXBSjKQoRxCRoyKtlSloCKSBwRvV8j2/Ht0L4fL28R73wHuOvPVmObn
pKs+fT0Xke9x7MOP03Y1PLal8/W/k+j81vGXTXv3npex+ebee/ZU8zj4u3C/vF4nqVzsaBWxYotp
8e/OlN2e5bs+jJZdltrVqXoQ1qq3VLUU30bTn8Hp82tNZlW4d/MszvQ614deTWcrtEYRoW1LFq52
3PZucZSjNJvMKsguqY7LcRc63V5ls0V1yiAwoMIQUgDAggQIrkQMiD2VWSmRYvpkVWhsKxQlTLq9
d4/1vDr6nfh6Hg9V8rrTXVm85ubvHjn+riua6rtzSu2vUTVkROs3Oux029Xkdjl0tTk1S6sVFXbj
dVW28O9RXdjBzc1bTrykhK44EYwNiWhkkQgKYWRVZKaJCpSAGQJFhFdQCMhWyoL1OrWU9SX0HpOZ
2vH6razmzcXM6fI68/W4eNtzcDU9Hcr1vXm9jzFGpK+j0PMrl5N9Xo419BfX5tFtXN57Tsd/o4uT
RtDOc2XamdHpq22WBqvzphuy65bcWzBqW1Msq025rFQBWDRMvUyOeZyNRdaNOHoE5HT4m8Fa1U0w
IDXYjKxUPBGMpbqWc40WRWGowEGIdAQASQAhUMCgkhCGFIIsBAwKkiIkBVnrsLSUxtI9VyXVaYo4
whls9x4j2nDt6Tdit8XpupTjJk8s2T2+c136t5wL3sudcQa8XTmXz32W7Lu/w78pfRcDG+Hn0U+r
zNbWUfRk153rCX8+nOzdfn9OeENX15SAIzVQsUEtsVgyGFkUayuwNOikWCWVRiVxoCyEQmCq5oK7
RXLAqer8/wCy5dd2ihPP36+O+rLhPqPTGbx3W5Pbkvp/MduvUcffxeXTzXUw+i7ctCo3PfOq0zee
hbm95y3yfRbL5MDbkSjLu58TTlv1Ls17Sl8tqa6dBrz23FsU5t3OSyWKZc1uepXYpYy6apzbeRHm
liaurpc3oxi4Xb85vGmusqAYK6WJYyOpWysxKufWazF1CDARlGasJequKI5UxAIyhEhIYokYSGEk
KRSqwFBnrJsOVs7ZY9iWmZ1UWTWHAMt3t/E+74d+8tk8XpxeQ9jxeuPJTo4vV51v51Ws9bnUrRRz
rNe/J6PGu90L9Pg9mTzXufJL4mnZj+h4WVRrNtuJpenbz9OemzFYZeWrJ284RgIwNF67IuJeSLaF
plhVbVeSZtFNVhlsrBhIr0zUtFsrFOaSXBDDKhXueo4fa8/fVKn5dNGviaTZk6GaXwKV3evzYuhz
H1n23Fs5PHrp9XkuzeNTzuj0xRr09uU9/p8njvt6PJeruWGazWbUZZefo0YrNGjPZLRaKjXp52iz
GmnmL3OV0sly1bSXl5NeHU0ARR0eL2JB5nv+VXnVLNXo9Lnb0xeX7vntZ0RIrhYSyqyRrKnVxKzl
1MnXBUwMkSQFYIUDSDEQEViAqEQDGKErAgghgBJFhiBKsWX5Nmei1X1RLaLLDXbUgK2Wbfe+W9l4
/Z00vq8vXJl61Opw+f3sm55TL2+b6OXNq2V9eWaaeqZPcadfj9FqUNz3bwux563zPG73C93kDC3p
zrN7zVL3WZtZema59VtXbzyMtQOYrsrFbrM2nMIJlUNByCLTdVYkIM4eugyW0IIQkSwqyFWCzRn6
kve7HK1+b0No1U41TmuSzU/n+Pqb/Pey5fTnx6Ovh6c9GQekl3edTHnXudHktONavd+S93F8o0SY
ef6FR+Xy/SWVa8NB06r1jJeKbbqb81hqbCdnz3c4cvemTQiNXccfHsyahtR15vd872yeI9t8+sRs
r6vd6PK7eZ5ji9Hm6haplYAVZdTbEaMGt6zkLJ0xHQkhATCghUjIR1ACZFdFdFBiyCDMIggcQMqg
SENhlrBWw68ls1sz9A8e/Nbdk3yFbzWa7UsPS+m8x6Dw+7sNzNPLW1czwMt9DfO5XX5nTPMq119+
N/o+J2+Wuk2Mcemqyiss5HT5PScDidvi+vyjVTq3FdjjSi1pqmnTTcctXp7+d62Wx4YW1OZV25NE
MZM2MrU4AiVutigrZVW9OksraFkhCCrCBGgC2dzi+i577NtV/Dvz7tqJpu5FkuXzfr03nxPduo6Y
6nmvQedh7ub6TWfNHtvL57dk9VrPsupXfx2bJnTXpx6SvkdxJcVuKofo5c8vXzV9aznJclmTF0ed
W/n31y1dPz3oLBrwbI5eXZjp2UVxelyNdbvn3uPB2LZTbqdzucTp4vjMtlO5HkIwca2uLcUMj57s
dvPIm8EghKshAhCsLIpAJCCQhgICCQxZDEUmAQqouruBUyEkIxVl6uzhd7zevuclr+Pbz2T0fE9H
mz6KNfTj6DucPqeD36b6HzdMoGd3ZWyKnH087vxbTR6LWbVu53Heqx+jneKAJp876/ye8cLk9jle
vzPdTrtjVWY05BlWi+jWebRop9HlWMuo5BhXSyL4GlsUNkSwtkkFkMiBwYFZdiDAQwBhBJAhlLvQ
8Duc+nS2c+zl0785K41sy5KbOnn5GTWel6ri+jzrmeQTndeTumjeautUM6f6F5f6Rz1fZzEZ6Gep
zSoqAVSVc91OdV256q6NXP6Vz6fn+e9MmDl9nlaLo5vWl8f6vxXqdTbpx2ZZseqmrqdWOzhPdi06
vgfZ+KQwrb3b6+Tm8pq33loIrujI7IZbHrCW8/ZzqohO8gOpJGRSGAQypHiVszFceCBiLGgpEIIR
YYAMqyyshUgBhA7LKL6Cevs8l6nye7bVdm578nso3erx9Lqczd5PVtfE+d7K8gmtPPXm7zKZt78N
3YyX+bvVh1013cnJ4Wp6g+It6cvd8/FXx60cfVi9fmO/ndGwJemOkKyyVlLnBUR6PNBAhIKs6PJa
BZBsV81lIVSVBHWwB0jGl1WyGQkkQgOokhFZS3s8TpY33r8Gnl012ZtWbVR0M01y8XRw7x7XwXX4
CU3237zl1aOQVvtzaz9T61Q4bzu+glouKX26k4+jqSXk5OxmTgZ+xTNcZvSVVgydSmzVj8zK19bk
8uqe/wCf6Op3Xx25WhwluDTjrJwPQeQ073kvTeXstWRerxNnOFLSwkNKSrIzqFtEEHldLm7zIRrJ
BClDBmgQgQZkYisASQWEBkAQYESAkgAVWEQIBGeu+VVDKhAuX0UNL18OW3HS7fzOjjXY2Y7vL6bS
tU0KGXUyV32bwvUa/nt1QcejX3tWGmzH0xTwut5/0+fTmpXrxD1vvN2zJo59daxuXWpLF1mtbM2+
eCFu3GswWMVeBdW8aCDEsVs0wRVBgCIhRoc5gdlkgIQEhhDIFGUa6hjubfPjnv1tni1l9RV5oWdy
nm2HWGfVnWboVJLZyulpMmXVXrP1thOVG1+lKunkcCPa5fl/nN5+p+a8L3Nzvcbz2au+3JRfVem+
bdaPVc/kcKX2WLzu2mvOiXHbqWOvZzbM3t08hE6OfkZtOx5uxLNNfd5fn9HCbr8rvyRbmszJeliR
01klYjMrjQGKcWrPvKwjUkkQFbFIIRTCNXYCFYSLAiQkIJJAwEWEiiwFZYKsaC2KpbEMrIZYpELG
qulbo8/Vy69vRiv83p1VsubmaHcTdRsxdVhr49Kt+E2bORmw9cW51q78c+TRV24s7NnWFdVXTD35
NeOmp0fj2ldq3NGPRl68MxV+vNGeWI8kpcPDsr5MQygSEBJWSqRhF58K7kZCkIICVUQEkKhkIery
bY0CyY1SzSgykptqezauG2W+uqsbs8f1UfRd00cdjxftfNR5ng9K/rOHQk3nozt1ebtw9XptHHp5
zjr0fVx63nfrPnNY7i+P+jZvlOR7+o8B0Pbc6zg9nq8uMPP9DxFweu8n6Mxec9LxbOBzelz9X2Hk
faeX+f7dvE1v25cR1np5RQJWkiItlOs2MgsltCXJptqsEk1IRAX1ukBUgJIwggKEIgQQQqSSAJgD
ASSKrSBIVKlHUjF5awVskZUN1N0091DY32dXK6Hn9GoUDGrrM+wt207OPVq1XNz8XTzPTxtamnpi
zJbT05qb66WnQkVNS+8Jtx6Y3PS/D021HNrGZJO3mpsRtw12ohJkrENDtU+azq4saUBILAyVx1XL
VbVuKZCMhCGAsMIGBCCESIduB5rchqzbmpcyuLrGrLyirQTR9Z5/f472nPiy3eP8twek9D55vXzX
P6WHv+btyO0m7z9By+lw64PYw9z6Pk+oZXsxPkfpe34fV91o5fQktai81eK9p8vl9rVg6mp897PI
6WnY4HV4acygaF9b5r0Xmvm+/D0+Zv8AVw5uXpczritbBrIsW1Vp01SZzdXqWLLzn178m+dJB3mS
RGdGGRoASBAIEIIQQSFVhiCGLDCgIIASKLVVDAErBykiFDUKwe/NqlK6cmNad/L1Y3rfE83u38jb
y6dW/EvDrtzV0WY8lmD1ec1VHtxdRTZvozqm0YnW9arFsuz25uuzNo5dVyaMe+ckHTnW9VljgCrY
pkZi2alskrMlgAUqEEgjpWGRctF1W4skA4iWIwEkJCANJFUkDK6GmoWSyyi2JfRql2W5cedD2Xi/
rcdg1Ny0vy2/j9uef0XZ6Hi9Wfl9nicunR06+fG6+m7h05nN7vN9PLj+l8N9A9/l9LfkbM1cPs5T
yvo+eF7F+DpXN3xz6/8AHJr1nc853NTztl2ezVw+356MPQ53Z59en5/vec8npx68Gz18LuP2eYUi
xOmUur1QtGqnNCy2zFao3noYt05dOJV1eZ6fOCp1m0pEaCAiQkkICCGBZAUBDiwMpKxDICMoHUFV
hBCCK8UJWAhiDTm0531+J63zPHrXZRO3HU9RzvRpx6ufXa2c8ullVGHeTZOlvHEp7XL6c0G3rSeb
m6msq66bFZjRcnGrHzHOpS9W8Ohq1mX1sgeMRy0R1eUx0iEQKiDCQet0sQmLhrdNyCQJMGBZKwwV
IYEgiwwdHVFdVW+pQWPQ0a1oY7n0zxfu+HXX852eM1me64fq/F6lvGPxenl9Dl+h9XA4tuHGuoy0
Yt/kO/4j28LvpPgPofp8/VsBxdGPoc5MuHpZVHf8z6aXD8g+qfKa9T1/N9mjz+lyrNfB6/DXJ6Dz
Po+Pa3zvV4uNrsy6e3J8OrNLWhPTA00350aLUkzX0vuNRqrlXocrbmzB18Zxjfn9PmYAWPFhGDEB
UIKkMACCSAqQYhEhJAFZCERSJCMsGUQIgCIqPqy6Zr02G+/w+3y9d+f3eKx6b83RrwX469FqNPDt
zV2L0xdoU8elUW/UxV97OvFy9PP24Y7bqrmuuPuaRcnPedGq3hayusSRtSWCZM6WDshhpDLZXYgG
UDqgqwiBEIoZVwK03mthBmrtSPSSQQgkViGQBgFYCKWFBCyFhdFHoZfdYd/huHTFjHW6Z9Zvp0/F
+k/A7nC1NHUzW3NvP3CXOu/l9uY8v7Dy/bHuekO56PNjbo1xn5XQ40uumtqr9F57vy+a+b+58Lq9
LveU9KXc6ypLvP8AV4ts73O0+ftmwbMnTJupusSi6kqlg1GsIzYjqmZmG5YpOdUNJZ1crpx3Rxu7
zPRxzAjtyEMIwKQEAjAIkAGAJIsZYNFKAgrBIEEAZGIJAh1FghIyobqma6/b84PL7OnwvW8C8ueS
3fg19T899HZkv4eha7KzRKxKsi6zLM+bUvppTpzvqSyybEvzqUasc1TTbR14pAdYdw0FXBGjwVsA
WBWKZDI0EMg6stCEIqllwVMu5JCG1WFS1EAsUWFVZkYkKkhUIkICBnV0X6P87+i898PzzUU3qfMf
QPN20a67/k+6jl9Gnti4X15IrV6beL2+B1xt4vay29r1/wAd+me/wdwpbjXO4nd4S0o1Nunvcuyz
yXne9xmuZ6PkbLN1L0QnL3Za6VEr8/evNdn682ehtS2pxLI5iEWS1o9VyyOlR0tzaZYtWMGza+b1
MXTHNDL6OEZQhZLABgKZAOsIJAERZJEkkWSQgMARCQgjqB6oQEwEgQsrrrounPvd6Dy/T5awZ+3x
unItW2s7tXK08u29c9mN3qb8WiarZrAmjDvGPPpo9Hna6q2a12Z7cdDRbkua89tfXkWYMkqRyhix
gRipGKlTCURHEqQyiyvCh1sWES81WXpCVsRbarFKugUdEBEWFXIYEgdQQxUJBYUKT1flOpLztNXR
xtPoXkvYfN9hvos8foxNTq64ursoxZRfn3OhwOnxPRy3JK2vNd7DR7vJ9c2+C9Kxt4fV4+dU0X1N
dvl9Xztxg5fX5rdIvzG2h8hkty3y2rBjdNb17ypk1l4slvqWo1WZWlBR7GCPEZXldWObC6lNJTcw
0b8PfgoY6wrowyyAMAwEICpJIpEiSQkkgsMUQgkMIpiBhCAxUJVHtrddDLXz7Wu1U1vwuJMoenpx
utzvLr1c67n06mrj7uXWyzNTnWnAU6c8cDduTaKJnVzUMWZrM+sqI+sCEoGjQDCMylWYCGKNTgBC
A0oksI0ZVVolaWVnODJ0kIgzixFKgKyChgoaEIdQhlQAxYCCOsQujGvtcH13m9G/pZtPyvcWR83F
rzX7xdRdRjRpdN5TFc/fFIOia5efvcTtz6Hey1+nzel5Gt45tuXrq/lvS+LTVktltXO6PPq3naOc
XXV289xGVaq2msqxNAxAAiwqZRImaTHJfcOW6pJYyzDSGuzpmc7o4N81KnpyUkEIhBIGAgIhAQSS
LCIQiBEhAQGAiwOikMsDAWGEtquVgszdDZ789bM96ZtdbHfJBYly75rC7bgv59NNIbOqA9W8gpNZ
sUWQki1EkuWcFDIoYrBsqsgsjjAFSa2R4rAaNKHBGAZUjqiLZWc5LKukkDEtR0WBlSEihgQyI8gH
rZAMCKwCmGEIKP77wvvPH6dttNvzfabaXyodV6Z0U2JmpHs1ObZXf2zTqS7luyqy7nrh+g4e36fh
6PS5O/pz4PsPHdyWryHX4Vt9/D7NleazIc1auiAtXy6hFmoWGla105Yrrk3iJBRZGGNu3GqNcp57
eoGyJVn1mUa9OmCzesuLm9jj9eVYI7cWBkCMgVYEkBDICSLAYAyEkhICSAkkgkZQmAaKwIVGtqul
rBWrihzq+2h8dc1+bTrnVLaEgZNZtvzWZvRpZeXTOhnTER4NZVYV1W1ayGFgSAyIwAwksZCNbVYp
ghLa70kJli2QAIlFlb0A0kVLgvMz6M/QCpuWtpcMcCCxUUxhWCkZCroQhDqQMqsCEDQmr3Pi/b+D
2aLKrPB6oyiw025dZ2Komrb6Lzk6M+jpiwpOernzNNaPO97N0xsz8PofR8XfzzMmTi9Dkacz0fkP
QWHka+Tqauhk18e0pfPmxl1allhr5dBienpiVFN5ljdDOudt3ZeerBnCukOsrV0bsuZstwzXRr5l
dmuittxuZ08O+eOMO/AyQiyEgKkSJFMIIVDoRlJFDAhBSAwEkWSERoRHRgqYS6ts6QWV2WQyV5BN
VMh1nfh15cdGEmucspsix6bJTbmslQGWRoiFCLI6mwsFkdQyiNBbIwISphMC1WCwg0AgAxTIyhWi
RXrOfRoz9YISyGV1aBR4pRhCKGgq2KAEKTIhgARIEiL1PZ+S9Z872X302eP0hLQhx7qartptsW6m
2ubq5tnXHSXMeerlpStYzQxYez532ebv7fGew7csOGV2ee6POu3m7He8dNHo83pWo27wdVS41oxV
VbjCbNTNv6V/n60JVz83RlxaO/OaOz2uHXj9F8fDdHKTF6uJrZu2A9jZoiSJVrz1hz6s/fgqMu8S
GAhhAQoMhAYCEBgIJAEQDQQJVgSQkkBDAGEcPVndtLC5LV2ltOijO0LDWHWSUFLLBI0NBZmqttSs
hFjRSKGFkYMgkMR0cIK2MwMrEMoeNAaOBLVBGMLGKmAigpY4kmudmvz9csayyLKyWythwwIwBFgD
FYkkIykikEgisCDv+j856L53t3Mh8ffRFbOmptRMhA7YvlDZvNuubrnCujLuWtge53ig50meteuO
P6DFzPT5u5zfReX1nCz0by/U5HouXVcminl0XTXlq3K+vWcevr28ulV2Pnc99DDlXtyfPp79uL0Z
4/i79fB5tO3P0Jy9LOvN1bKfTxrKuiWdK/nvn6Uolu51i7zz01p254BB24mSBkKLJCAhZJAMCLDA
owIDCSEDKwRASMg0DAIJbToz50CrazLqXmrKrqZYWS5aBhGijWocmauSkSCwygVZIVNkaQgkRiGi
MjqTCCytx2DylgwoZQw1DxWzoujCIyalqERzKra+uFjwrJiwNEMEGAixliEgkkKiSEBKAFVYAnoO
zyOp8729C7Fq83a+yh8atrixSltXXNIanpm+Zmi4JDLi62Przz35BuNXbTTZNQ1itMentyw06aOn
Pb0wnm72ZxUtN9u9ZpyZeXTVkro6YsoqXpg7dHc49I+Hz/Perntq9PHL0+rr8/WzmV8uU19Dvazw
ulrwceg5t9PXFEvbczS5LMrXTWefzu7yuvKoq3XnIsGKQYQEKwaAkEgIQAkiliVloAEikwAhAwJr
yac2drGGsSQllYEtigFjpB6mC2skyKGBEZFdHVRDcySWMrwi2JDFZKWRwlSM6WFhV5SVYKuoocKp
iw8glWWixUtpMqSbqyTWFEkrrIskiSSBEgWkRlkUSQdpJUElgMkvf2SeP17b5OHS22TluSQWiSq8
0nXNMk3iPIhSSyjDJvJMmhkiphk6cksk3z355OfSaZKtzSZ0KpJpVk1mdSTOtmaTN5qSdue/tSeb
rg5EnXA60mNdfLJw6Z8snbKNJY6yS1UybzDJZM0icxpO/ACSiZLBJBTJBkkoEmpJJEaSyGSaWSMl
ZKZZKiSIZJK4kpRIjLISSBEgWkCZJWWSDJKDSQ0kmlMmsRZIYyEaRYskFpCGRGeQsMkM8kpSS2Vy
QRIQyLcskBpD/8QAMhAAAQQBAwMEAgIDAAICAwEAAQACAxEEEBIhIDFBBRMiMDJAFCMzQlAVJDRD
BjVgRP/aAAgBAQABBQLx1Wr6bVq1Z+/j9bz99a+K/fvosqui+u9L1v8AZtX9F/dz+gfuH1efs8IL
x1+P+CP0b/a8fuUq/e8/Ye/69cf8Tx9Xj9Xx/wAMaHk/f3/51fqUVyuVf6Hn/q1pSP2+Oi/prp7H
6PH6Vf8AGpWUNqczhX+l4/6F/qeB36+fsP6Q6PP1Huq/Zoqna38ftH/bOvn9aua18I/d5/SrpPf9
XhfBFhC7pu0AuFOrpPOl/onSv0q/4B18a39QV9PjrH1Dv+95/SpCNEMrmleldBCpbVtCPX5/7FfX
X0n6h9ldHn9Ol46fH69KtQrR6z+54+o63+wPqv6D1n/hef3qVdAFrt0V0d1tVfV4/V8aeejj/lX9
/j7PH/A8/ZSrStQLNcvOvjUaCkaR0P71a+ejt18Kvpvp8aV9fjThcdFI/VfV4+vx9I079N/sBtAq
kOEXaxq078j9NooquKrTz9Xn6vC8Lx0D8uga99L+o9J6PHUPtP1319ujwvC8aj6PA/dZoG8k10jt
5I5rQDhrNxcNpR6yq6B9Xj6vHWFWvj7b0HV40GnnW/0608aVrSpDTxr4Q+49ugV+wENB2PT5KBR0
8NO0uKtHrP0D76/ZvqH7p18dPn6/CHf7Shyf2wChoe2lUqR5VHQBAWixEbU7U99PKAtEUgj/AMO+
R9p/cvpP0V0eNAj+gO/QUO508frNCqupqd3B48UgLIjW3an9i9HU60StiHCc7cP376qVLsq+s6jo
H/ICPX4+gd9fH7TW2bXcnugOfNcDsgE0ce2abGEI9yOL8XwlSQuuiCU1toxvRtcq9T0ef1r+jx+9
58dFa3/waXnXx/wRwL0HOvZHQBN7tCZGSI8MFMgYwFgqSGOjjgyZuPtj20mcKuJjuWxFug6PB02q
q/Ur666fP6/jTwhodKVfZSH3+fuPfz+ydWtR4VahDu1Rs3JjCA1Gk6NEOQaAPUAP4zgaY7kGwWJz
aVJ7daQ2q04ryC0ogN+nwq+8f8M6eOk/u+fupUvP2n6a+OoW7hrbTuOhqtYbNz4vnNXF1I94W8Jz
6OY8PToSU6JzU3cAwkp40cE4VoHUrtEp3R4+m/8AkeNL+8/r+Orz+1el/SByD8Sw6eAhyvB7q0OQ
Ao47MTXsZjxBjPDwiLTsez/HlX8cBNha108DSwM2pw2l/bRwRCpVqdb/AO1f6HjQdI+kdPnTxr56
q+u+s/VuNbkxpe97akc0tF8bdxLAEaTTSaVhwOeoMcNRaAS1HvtXtoxpzFScVNynnlyK8nsQjxrf
Cvq8+f8An19HCP2ePHQPv8K0O/TfV5+mkevx1DUC1VLDZYxIPddNGyzEm/FP2hHlNCij3HAx/agq
kVSoNTpAE6cAOz0fUIym5DXp/IkPxkKJR0ukfxPfo8faP+ke/wCiPp8odP8AqvKq1XH6ONAcib1B
4iR/RYEVj/H07C+GDPW9ojCf3OgWBFuewU01Q5RciCU9lKRzQHiNymaL9x8Zizk+WweglXw7Xv8A
8Ousf8e3dPOnmuu0dPPQO/1+dPGg5OKPYiyn7nfotFRlRC/S3H2MEuc8xwucZ+HkIBMZa9NZ8uEU
XUt6fktY2f1aIJ3qLynZshRlJXdUQmy0t16AKkQq4Ou7/lDv93nUfqWR9njr8jTx56qVanqgZukk
lbTnFzvvCHdFYov0/N/+KOCJjsycR/8AGMdFjKQHPpsPtw+HJ5T3G8wzSOZ6XPc3pz4XTD23WCuQ
seH3I5sd0bm8KkKR0cPj/t1D7fP/APBn6j2HV2XlFHv9wTSGte/d+i0Wh3rjz6bTsba2WEemvUcE
IiJ3wPYwPPthY2PvlibtaUU/s8BRtFzbXwzzfGe97QdwXph+WRiiRj2Fj1YovCDgn8sR/SP/AA6/
Rr6z9HhHqK8eTr40vTx9pTAn8fpM7ef9b5wp/bnawSLcTHFGHKIAslxo5E3BjBYwBNTuQnJzU5+1
xk+OTyHofEMG+SHHZFE7gZjPmeEbK2lU5bv60f0joP8Aunr7fV36fH6PgckDaHGz9njob3crO0cn
zh5ZCEm5e62OHEH/AK5CpBBHsUU5SNTrYpC16c0r2ZXLEwpGOZw1wsZopsjufcW4aObTT/8Azfjv
odQvIHQenzoPsjjUhs/aejwE78dbUGbTX5RlfA3bEiNBoUU5PUrbAistxmJkTQtoVJ9LPunm5Gst
H4lruZD8L0P6Q7/9IfT2R6K1Oh1CrVsT3L2nIsIXOvdeOuHAlkbLgvjRaQmtc9GCVqK8Idz3Y2y8
7Wk2j9A08dY7g8LwiFjN3ZP8cf8AlI/x0OlolEpycnNVUQ6k1yaFs4IWfW1x/uZwpGHeGlSHnwj9
57/9HwftP1cdHdMhATWgr2rTmckLbwRoVDiPlX/i3bZYnRPw8J+U/wD8fDEJ4WBYWPHLnyRNDc3g
ScrHxYsfGl2ls4BkXlDlCmMcTf1+OvyAjr49Kj35r8f+9vZFHS1aOhTinGk6bnCuc9ix0dTELMBL
S3+0BbCVKNjdBqP+Ff7vj7TqNRodDpTkQVHTWtBKGNOGgkB16HhAoiji45mfHGGjssrG91vo+0Ys
rVlci3NdBk/yMXNKd3xM9vt5Uo2HlOHJ0iYpXWe/2hHrB418eiQ8FN0KPSUU4qVy7r0yQwtdLGXB
vuOli2rJoMeE1Aqd3J6R+iNPHSO68ePrP/BHRS89A180g23MiYccgOY21iO/uLtrZZCnW5ppEKl/
ph+0zHglDZH93/EMk9jKeQWZQR7+mTEPzQj3Fh8TH5MrcJkTPUdtpjbc87G6ePsd36POloOVhfkf
TofaxHjkFWieg6EpycCv45cfZ2iOKYLKm9RY/G9Rnt2R8Mmewe1aTfn5/wCX/t+uPqH0HUag8NNG
SZxx+wZ2jPz3WH/FcFPIcVfDVGWe2yWYKCZsoyuJJOBiZPuQZCf3xXbMnKdwe/8Av6PE1rcyZsbJ
HGR1WhTQ439x7otVaHQ6nQLAj93MYPi/sDqVatEolErZuWwNR70txY7LmjcyLMigU+X7i3FxA+KP
xYTqe+gH/F8f8cn49Q76hWVe4tcQhytxTrKd2VorsxtpppYk22bI+SnZ/XjymKWWXc1/dnEz32nd
/Pp5DcLPl3yeGjk6ePvPR41KC9FgJlHaTs13y6DrXNgKScKMkrZakjKzX06uNqoDQcrJkodAQ/43
j9cI6+frPX56qG4XG4SNKrlx1AtSd2lWiaMM7MnHka3+FJ+TX0Hcpv8AkLrR7cLFnrDebkKN2Ba8
69/sKPQe/Qxtn06D2YAniweHNOp1KJUpLhNj5ltzsiMO9SnKORO8PeXJzmFo1c/22OdvPQP+P/r+
wdQfrv6K6POjfk3uKpb3Bb7VhcJnALXFWgUCg9zHuypJG3Zrjsmod39uygfwSgpOHxf5HipBpWg6
KVKujsr5v6fS8X3JYxTQpDxImOV3qVSKKFW6UbTsczMxIZAQ6IvltNNnTsJpN7v+CNPP0ePp8fb5
1A/U89N8nlXaLVtcg0pkW5QenfGTEmLcrFbE3lFhI2lBOZtcFI5MC2gGQ890xvDimqU/Jh5kCDmK
mFbVyq02NXttXtBe0VscjenCLUWraVWnjohjMkmFAIogF5d3f2vlrukpye0rholmLSci2udzKGua
34u76TyfvAc9F/WP3B3+k/YejsFavRjfckxMWGIdhMFPyHBoTqpxXZTO3L3G082mmk51oA0zv2bu
TnbV3O20OEwsad0JW2K/Zte1Mqmat9APYrjK+KpUnRratq28VWtBUq4oLavSsSkwUginJ3Zya9Md
fRSIT+E88SvCc9byrtbdJZNgPJ/S8/UP0B/xq/TPdYIvMiGk7lMeSnWVsCa3c6fC/rMcjU4U5NF6
VUrkSGouD0OEXEqiV7blseuysoOehJKvdfXugq41Ua2tX9gQdMjI5CUL3GFWxcLaiFtRCpYeK6aS
KMMYNSndnhGwY5E14I41IT2cZIKcOToNHODQ4l7v3vP/AFqVLz0f69HhAWV308r0mE+434lzlN2l
PyXnbxhs+d/B4DlMNG6f/YVI6zpatbk2Qg++5NmYriQawogLYFsWxFqpfMLe6qC2grYV7blteFZW
96hillUXpxvGx2xM1KKK22nRWnsLCyalHMCg9Xo8rIUtWgNHP2IkvP8A/QFeV5CC8GtMDCOQ/wBo
RtaBse6lkSJx0aF3TBsYTZs7HLy0IBbflK6urxqe4JW96Ezl7wXuRlcOXtOrbSLReylSATY7TWRh
v/qOMWDG4iJjA1luroOh76PYp4i1NmpNykzItCYJ8oU8qehpJJSPJ+rn9bx9t8f9HxS86+L5HbFx
nZM8ELYoX8xmXa2TIT326+fI4TO4PFp70UAgFXD3hgJ3FcaUqC8VabDK9DCyEPT8klvpeSh6NkFf
+GnTvScoJ+FkRotIVEKOLKco/Tc1yZ6TJWR6d7cJe8Le5Dk+lQguAVWmikOSV5R7HQaO7SLLaGvE
m1NnIX8oo5BTpC7TgCWbW9OFQVKlR1qx/wBzz4+o9F/UFfSUAmRmR+DitxogRtkeGMmy3+4+Ulbi
V57C6W5e7wXolAWrpGSk6U0ST0dlHDJK6H0aZ4j9Fx2pmFGxewvZXtBbAtq2rYixTYUMiODHjyY8
cRj2jScW3Mh9uZM7+lmldoBUhwCh30PQSpnLIkBR1sLc1GUpz3O+u0OVSIVKiqP6Y/ePB/bHSBoU
OljHSP8AT8BuO0MT3U3MlTu/kcLu5Wh0WnSJxKpVrBiyzuxfRQosRkbQwINRCPCPRyjoVJyIsh+L
NHKJGp/b1GO1SasA8sCAQCKKHdFOXkK05ynkT3WdaRCd+VItVINVKumtK6r4sLhUFSo/d4+rz+p5
XgI9/wBPx0t6L07mGF80mF6Y2AbVI+lJIVkut5PIaj00i+l7hKtziQGBWbu1VuwfSDIYcWOJoaEQ
Ft6ShqUaBcnu4kI3+nzlrrBR5GXFujeynALCPyj7eEUdSnrdzfDnqaVSyWvOlaFO5d4Xk6VrQR41
tWrVhca1pSrTnThUFtKo9I76D7D/AMQacaUuFx0kiuFSpVp5VWIMeSaXAwGY0fFucAJH8ZElNe4n
ppBqAT5Fa5cY2CNjn7ncaMaXO9O9MDEyMABqDW7nUvJV9Hm9CinuUj0/vjP2y+NxCNPGbFtlpYvD
oj8O+hRRQRUp4Dvk54UkikkXc0q6HdgjpelLgCq1q1tRjWwqtDoBpzpavppcaWjSpUq0o/V4/dHP
3+PovQoKGF00mBgNgZ4KkeppFPLepQ0Cvanv3HutqhZtE0iHdAWfTPTNiazam2ieO2loni1dahWi
USnOClIUhQFqvlDzA5qf8Vl/2Atow8HGdbGrsr0kTDpMeHSU50yfIjyq0J6JDwiUBZ20qQQG4uRX
gLwq0oI6dtBpSpUtqpEFcrcr6qRH3V+yfs8aV9gCihfNJ6f6cyBlVpK4bZXLJf8ANxtedKQbacQw
OcXldjG3c6RyPKpdz6T6YmtaFWt8X0+NN2jinlSFEIDgC3wNqGVvDwpxw4JoIWG8Fo1Kl4UemSaa
9/JdfRa76kpxV8NBca2oC0RWhGxgFkt508akKltrWyrW5bgtwVjQ6kKlSpUuVZRRQVf86/rpVpRV
aRRPlf6f6e3HjA5tOcpCpnKd9uJ1Gl7Wl242dAN7twYwnlNBJ9P9JESaKGm5WieC5Wr56LW5Fyc5
FyedK4xYN0jBSd2kU4trxzGo20o5OAq4pS9oz8v9c99NJNodBVq0SieY43yyS47MNnctbta7uxvE
hsj8Su7kEe9aFcKk5pCrjr3G9xRety3reFYquKXbTaq/43gfUNLVrx1+Uxhe/wBL9PELB2TnUnOT
3LJkTuT0d1IUERygqtCNyixJ5pPT/So8ZChpwi7jci5bldoXpXQSiVaKKIQjKjgtRMDRSKkClTxy
0cw8jamyFpa+wpeWsv3R+HqRrVoW3h3CLkXK1aJQaSfTcH+JFlSunmhh9x8/Zo3OkqNoCcimiye5
FaN5W1bVVaNZvEjNri377K3FB5W8rn9DzofpH61KlWldF9PpOBw1vCJoPdw96yJKUr7KPRdN5cYs
HIlUXolpnouOEz0zHAGFA1fx4wvbaF2VkHea3HSkdG0hSHQUQjpSLUIkyJNjoAVo48SKVO7+YEOx
CaS070ex4kHMXqpQQQdQtzhstOY0KrXtlbDbcWQr070yn+ovaVt9xxjaxuTJvkx4tsbzvk/EFd0w
fFguR7fltTeHBtrZxsQiNxRrLx/j2RYHAij+gPr22qAXxVfv0qVdXbQ6C+n07F/kZETA1l8bk51p
xUhoZDin/kj0YuJ/IWN6fHGmY4CEVCltVFUjoe9K0CuUQU40g9B4W5WrVrwiFt522msQYg3W09ye
bT1IFSiTTryrTh8mn+v1UcKGJzzHhFDHYAYQjC1e0E3GjKbBGFDE2m/0YuS83i43tMzX+zFjYxml
y3tCPxB5R5VIcMx227/f2wpI9jo/kwttbExlpjPk+IGOSPa/sqUkZYdfH6oHSUOf0fH6NdB0PRG0
vd6fithhGp7OKmfxM/k99RWnpGN/QyNrVXO3jboaRVleO6IXC8rhPCktq96kzKG5sm7opbdKQAVd
G5Ep6Ke1Ummk1yDkCrR0afhnM9xrIyX4sQYwMUg5do0c7qTBvcyJu/PnpYeMZC7a0TbsrJmeMLGb
aPyLyo22qtz+GwDbHSDNydB7mPi/5A34kU6HuBzX9eYypvb+Jb8XEU5mh7/V58/QFVuNBvlWr0HD
jx10SqH7XjXz46PScffLGNrR2KKe6k96mfw/lyOoTGue7DYI8XjW0SnInTujQXZXzaLqXuLfYJCn
h3KRz4nYuZ8muDh5CpdugK+PCKKKKcEQqQQct3F6g/GblMhAfEAGl9JxtHQdyVjR/wAfHH9UHtnM
yg0RtzXOc1sbcWCWR88vdSSbUxhcSKELLdP+RZthrjHbuUTfnJGIc7FZanbtkjHDBzfxzR/e4gIu
NvPFO3M9OyJFJ6dkRpzS0/Ue/wBPj/6kF50jxZZEcOROYWdLRad3/e86lDlenwe1jtVp54e5PcpH
KQpyPQAsKO54XURwjVh3BKJTii6l57IlblatE00uTpVvUuRsTpRO90AasaYvY0rwqRGvZWrV6FFF
EIjUFNPG5B+hThaqlu4LkToUVhY/vSge4/MlKwsf2YHyJrGheoZf8malI8NbW5zY9ocsaL4O+XqO
SNsQHxwf82z+31GH+7DNKdw91v4j87bEyWbe8leYMGbIRlhxE7LncvdkcsiPbj/V4+pnbQC9MPED
17LRGWblPHSji3yN9PBEuGGpzS0tuqVWtir9W+orz0emwe9lsFaE8OcpCnnmTtI5E2UedALTe7Zn
Y6x8xkjGTWmvW9OfyX0i/kuK3NK3FbhfucF9J04Rl+JyAnTWHTFPeXLDjFyvawRTbTFIJGt5XbQ6
WOooo6FeSim6ApqPZEIryqTuFBA7Jm9trVkPEUWLD7krk4bV6nnWhw1zvaDnlyxYCtvz/JzItmHi
R+96lm/5IRcULw2V5+HqIBx4JeJHky38YGbW+oZm8juLkkZiwYceTly5DovT82ZD0WdRwY+Oskum
e7HkRaR9Pj6o0eCvMbPclY32yTbDwsv8vTIQ+dwAD27nZTKcyTa3l5AiaHPBV3pf7J6as+k43tQh
FEpxTypHBSPUjrJPQ1N4dkHiKV0Zxc8Oa2W1vW9c1ZVgAv8AkZCnORlpb7Xuc+4i9E8+W0vd2p8m
4h5C9Pytr43WrXgrhEa2joUUdSiODqBoSiVfQVRkfBF/EhDBDHIXZMsbKAbsb6nn7UBZNAPJecXG
3EANG01Cy5J6bieiM3ZeTXvYA3lv+UuAjmk3wMNJtrGiBObmlxKZE6aSOGH02ImX1HOgZj4kUmYI
hNlPeXhzjYaHzUnPsuDSesd/qj7O7+eCmO5gn96D/WRT1Xo7f65An8DJNvjjc9OjezS/3D3XjTBg
9/JjFNBVolFyceJSpXInQatCjHyldb/DTtdFlPao8sOH8hte6HIyi/c5MvLn2C9OetyJVqzqSt3F
oFNeWPwp2yxN56618I6HUhBVqSnFblatWt1nCxfYZEKWXOXvhipNZtXqPqLI2m5H3tR/sdj4vuOZ
j7WPaFtWPF8/U3bMX0Bv9GQ6pPS//kTjZlyPHtF5XAGLCXrMytrNyDd7sXGZg42dlumm9Oxv42PI
6lI/cTynEKSRygwcvKTPRJUPSca8jAw44XNLTr4QR7/SwruiEQoopHmCGaJrXzUBJKp8Z7I/SHBs
byCslwax1uWJjCHHymtDZG193j7j+XR6NHwOy3clHu88zPFPJVno4sJtNYdLTSg9CUoTL3+PcTpE
ZE6S1elKltVK05yJVq0LK9IyPbyGdhfTSrpJ176FBBFE8Oci5bkFaJJWBhiMNHuLKyflBGQWgRj1
H1ERhzjIfixvyldFjrGgDA+gHhVUWOPh6s/j0Zgb6bl/5fTnVkeofHKkedmzjHgdLJkzsgY59oWV
6XhCNnqmaXv9Kx/cyHPCnKc4J0ygwcjMUOJj4gyfUHh7vUZnt/nSX/JEsZG1z4y3q86edBp5QPAK
3rGx3ZMrMZsUJjWy5ImRg+oOjdD/ACDi5P8ANjezJlD1AzflP4jynWpOW/sjSke56PShWIETw4om
w5wCkepZNxJ1OgCYLU/xZSpy51tWty3rcrNVzSDVXC3IvNlyLuVu0qjGfbkxZfdiGhXhea1KKKJV
9RKcU4olDS7ODhi2t3LLy9ghjLnfCJmVnm5HF7mMpF/vGGHaMeLns1/K2bnSCyz4N9Td8/SRs9Kz
otsmGQMr1L/Ne41b5S3CxpZC4nv6fiOnkz8xjIzuyJ8eNsED3AKSTmRYrceA5PqD5WkuVWTwjEHL
8HfkApI9h6D9PkGtImF8mHitgiJ5cQC+792cqSSQPldukBpXx6cP755fhJbnOHMsJaP2h2f36PTh
/wCknu4Mny3Kaak+YuRN9IHLQh8GveXHQE9PnwAg2kKRAXjQvaEZEUdKQVc1S9Hm+IPKPbyAvOp0
KctytXp5TkU7vp3WJh8xxrLyw1sUTpXhrWMzs7c90iiballL34eHtHt2+JlJ5XdzQAAN0kh+Ga7d
PiNLMHMHyxP/AJnq52yMtrPTYfcdnzGbIeFjYr55JCzDx8if3X+nQJxpTS82XOxsUYMeVlHKmL2J
0jEHlyc1+1s5jEp3NY9OFsFPbIzaft7aelYNNPxEkoan5bF/LT8uQp8xOg0x5faTpw5lrEj3yZgG
3p8fWO/0np9LdeE7gSOpOk5dkUpJNx1C8hNCFNT37voOg7DsBoSxidkgJ0zit9m1wj3QGscZe6LA
AY2D2VC7cBr40KKOhT9LVq0TxfDncbuC7XFxtqjaAsjLoRRmVwa1rPUPUC9WSqCLt5w8L2Y2t2hj
aXDWvXKKi75DqEzi+YfGLM/yYDQ71X1g/wDt2ZHysGJgG9zIPceNmJDm5JcYIzLJGBGyWUokl2Ns
xW5ExmL3WmQSZEn8KKGMva0yzUnW9C2r8XRu3N3COY7XB7dp+twrTAg97JiprJpFkyuCLjfuuuyU
NKXdXoTShbsjyDfRatHTz1+Pt86em5W1vvBwyJ+XPJJPVSavBd9FKlS4C92MJ2UnTPd1eShq0WcD
F4bF8TCmtLHjqKOhRRRCOlq0TwUTStWsTF2hgpT5KihfI5obGzP9Q3DYSNgClkMp9NwACeXtamhP
K8lFMoLMdUbBvy3fFZ3C9JZu9R9VfeZ6NB7mb6pZcIH7gY8dmVkkN/J2HB7ccslB8hc6FgjDnblI
4lYWDJlue/HxIZHuldNJsLGEoY5r+MU7EKMMkRn5DHJw3t8/TevpPBDgGZMrC3IdzdJreSFdLcu+
riGqEW8upshsbdbsBeLQcL6vP0eBqdPOjXFjm51h0pdpXRzoKvWtRpau17i90IykouJ0vr7aNHOm
FBvkhj2tA0kCabAOnnQ6FFFFHs5HS0Tw5OXjDx+GqbIJMMC3MgjzM98pigRICllc84GDtYajaAhw
OwcUOxC8+M14WF88+Xv6gP6/RgA7K+c/oceyHI5dJLTnHiZ5klw8fc5z2sE0wIiYuVI9YHpb8lZW
ZHDGd0hnlDG4uJNly4/pkcQ9ltOhCMCOOsj03cpYZIXMcQchny0H1YcvtzCamTyRFSuBWyk3vVp7
dqCCpOcGoW4s4RdakeuVeh7jWtL0Gl/UENSvHTuKDl3W1bVSpUqpWt63BbwvdC9xe4V7jlvcrP01
0HRvakwW7BgAY0UArpHlrdeLR1KKKOhR1KPYlYmP7hAU0u5Y+PzNLFitnyZMl8MLXPyZhUkpevTc
L3EyMRs/JwpNHyen8m9XkNZklemf/sZT/ZmCxht2elzfljR+xgZMuxrDvdmzBrcSL3pDK2KN07io
mbjynBwXpvpfurNzgU48vk2xsa/JmxMVmNCWhUiAVsRC9uxNiNkE/pbml8cjIS0g0aDSvaevYlXt
vCo9IYU1rriqSI4Sf7UQeSSUxTq015W8qkBo53B6CdLV/SPoHfU9+sGk2VBzSm0tzV7sadOAjM4r
eVZV639w6W/j4xWXLjt2tCGn+gTUO50KPclHQ6WnI6FFOKghMjmNDWSSm4ICVkZceIwmXId+IfK1
kUkpecWA5E+NjCOKd1udwhaqmucVa8eVkuqOflemf/sXv/8AZy/xa0x+n7DLkzcR5z7MDaiyZPcm
x2e36fI613MY2tkl2t9Nw/5Cy8pz0889k+T3H+hwB0g40IR0pNCLbBYE/HaQ709hLfTIU3BhavYF
GBqdjBHCjcn+nQlO9JtD0ZM9HY1R+nwtX8dqlx/bcKAc5lT7U7uzvOea4pDTcnPAJda41PSUNPA7
fredAtx/Q8dXlf7aj8VhMUPYLwbruPLUO5RKJTiiidCiUXJzlaKJ4JUUbpZIow0PeSYMWhmZ7Y2B
rnuO1jHSNDMjILzHE5y9Hw/bhe/243FXy3kuKeu6KB5vjJfxMfl6Uf8A3A68vI5OT8Y8Rhdl5dhZ
Tt0uVL7WK0W6rwpP8jPzLwFiQ/ypI58XIOUxrJX8LIlsBekxCPB86EIjQd64VFbFsC2Be2vbW1e2
jGgxbV7fO1UnxtfHO0wukkCkKPdnd53P0dwuVZXJdz01yAqGvZd1X3Dpvo8II/t/7a+GC3YjEwU3
SuaTvyCCKJRKJVolEpzlaLluVolFybG6d8cbIx8nqKBsTc3O3JsVk/FrpLT32Iod5xMb3JW1Gx7t
xkkt3+rPxeU9yA4tDs4rIJ3PXpXE8ZvJcSc7KXpwHu50nw75PqDvnFy5tmDI4mi4MUZy5Z5mxR+m
wfxcHJk+ckpcbsx8ux/8KtXo5FDQ6DopUqRRq92hep/U2NX8/MLvf96PJgLS+7W5X8VfJ7aDko9k
BoejnQdQ7ePp81qFXHR5/XGg7aj8/GO25Mbs3sOw71ynjlAolEouW5FyvQp3bUlMjdK6KNsLI4zI
5rI4Y83PdIY4051NllCLKaPm5kQaPToAxj32pX7Q3lM5cOzyvN00u5apnfF7uZDx6X/kgNz453es
ZY+WJGGQeovuJv8AkynbsiDvAf6cof2F3ENY+H6fD/Nz86SlkTWifi3tjDdPGfj0ORQ72rt2l9Bc
AnOei+iXLeEZG1m5Zcd+5NftUmW8J73SE8Fr2J1Ensr5u9Qgizjsm/j5KOoXdAfaNa0IrTx0nTwr
/T86d9PKCZ+RWG23QDhNTe3gp+pKJT5F7grfxatWiqRRTWOkfFCImtYZpP64GZua6ZzI6R5T3b3H
FiwIJJTM7Gg2iKPfI6g1/Amfvc3gRdi6k93A5c96vlp4nkpEqX8fTSoj8sG3eqTfJBzRjZ7uI07l
0RWO5ZIJY0WZn/D/APHYv6/Uci1lM9qI/h4xeJIHXHaBV8InW/hatAoalyL1LlG3TIzr3FJOAJHt
W4tW5zkAE5wT3BypWu6MRvah3byiy0RSrlp3NcED8b5tHo7IdvvHUeNQivH7VcrzH384LVEgm9x2
R7P0tEqWXaHTOv3DbJSQHK+LR0KoufDj+23aXuAjx4srLfOWM4fJTd0mS/CxI8SL1PLORkYsSvYM
FlMWTLtA5kam8JxT3csO0PNLd8t/ErrJKf3wuGQml6e//wB6cDdIAGZrkfjjppUbuXcp7dsjjuXp
FR+jvh35HqRvJeKaoe+HP8WvtBytWrVq9Quyvjctylftjly/hJkFzjLtTp3FCd4Tp5HAO3IhBXtR
k5cRqCt4JdSIQNHcNpdellrnIaeV50IQ+mvpPQda+i1f6PnpYh3wxTI0EEPxXiQIolPPGQ7mNvuP
k+EsbqdvCDuEVaPJx8X2w9+42zHiycp85HxUsgjYTLly4GAIh6tl02Ju+SMKGL3JvwErwxksm8xh
MGj3cF1lz9odJuNpzqTiiUTzjGomf48Q1mOIJlcNmW8l+S7bipqaULfFOLB/HBy2jACyjvyZvwHZ
vCikpRZPPu2t69wLcKQ71w7uK0vgrdxlylkUspvdxe5Wq0arQk2oyWnHpBIW61dtrlXyvCpeO+g6
PP1eeoodXgofT56iFX1eF5amflifizsEEO16SJyKd2yGokguTO7Cm9giiVh4nEzwt0eJFPkuncAp
JmwFjZciXDxBEp5PaiypTLLiwmmNoYkQjbu4y5F5iFK+HOT3Ldw91uW7l5sk6wfgO2KR7zgKnNRZ
BvJzOIAmofljvU7ac8bVDNSgySYj+U3+NvYdgaUctGLJTckoT2Q9WU26aU5u5lEK0CvJIDfUpfkX
biXWvGl82dRytqOldVdBXj7r5+jz1+T2KGnHTX1ePqbG55xvTTtyhtnZ+WJ+LEEE3nQ95OzkUSnt
BUsVLby1iCbo4rDxvcfLPTS5mLDNO/IkRfsayF00mJiCIACFnqM2zGjYZJI46bEyz4mk2sebcOXN
4bdolO5No1ueVwnIo9goAAzdSxzcjncZTh7bjufmHhDv5aUHe4yRm5cgwTU5wFyj+tjuQha7IP5E
ppkhUb1GUwq17rQi4EtRTisrNFzzOe5VWnboKHdm0I6HTtpViqVKNlufGWO2rbr26Nq9squntoUb
0B+q9fCtX9I18/oY2I6Z8GLHEpHUMk3ksWK9MKbo00giU7kP7uRTkRa9pqLEBpvWNiundNKGLcyF
mRkPyZo2OkLnhqYx0smJjhiawRte5xOY/wB7JxoNoa3iFuxj3UzJlt1pnfs0lFOIpxVruTxoU7sm
Fb1iczSmmZzqiaP7sp39t2mrywpj6XdTQh6LXtPu/EO3At2oOW9BytBybJRiyGpuVG0fzBYyC5B6
aCgU6VrRk5icU51u0Gh6GLwXc8nSuVtLiMfgwL2SmxOanx7l7JsRJ2MV/FNOhcEWEailu4POnCKt
WrQ5DlatA/XdfSPoP3dziYG9MjZE2SQBD5LJA/khYzlEU3S0H83o/sU5O0IRCI52lY+MZXTSBrOG
tyMh2Q+OIEOk3KOMvONj0GRhgfJay3lmPBDy1tCJvyPCyZtrSSV5hancqkaTynlOcgdSih3isqWK
SNYdmed39ee63t/yS8zeGrw00vG6kHL4vbJjBe29qJ3LtruW5b1uUciFKLuzbSc4NU0/vyF9ve/c
5AIi1eh6AnG9Bo2Mle0Vjen7R7KONa9kNTm0Q0XsBQAp4bRapIwnRgqSGlS7K9CrV9AKPZHTwF51
83rfR56Qj+nHC+V2J6a1gJawPltOQbtjyecpQuWPJYZ3tWgVa3JxtEIp2hV6RQF4kkETB8lkTe+f
YEQnk9xQwvmMMG1MiawPdpkOMsscfBUQoOeKmfbk0WgaYEU5Sd3HU6FG00fL04x42NlOEzMKENyJ
aEWa+5wduoXjzGbR7hya5e4F3To2uTsRiOKAnY7wqI15QeUyVQzEGCRrk4Ust59iRXx4HeuLVq0d
e+h4HdRxl7m4JUeI4nHwGxoR8bAFtCfEVJEF7dEtp4O1btHi0eEVJGCnNIR6rR7oEVqO3SEP1K6h
36cbDknOPisibI9oRJKsb4/7JZXIkueozSgemHS1aDuLRKKcnaFbeGQBoJ2NcQC+WTKltmKwvMjo
MZ0zmRhogi2iR1Lm5X7Y428tFAC3ONCZ/wAXFUo0VaJRdy4ouJOh0cio+Vl/1emOtvpnpj//AGcl
3GSbyP8A61Wg40h4fIOfO+kXrcg/S9Hi06NUu2rJXNWNnbVHltc3NkBZKeT2QVrxqVWlopkdRemY
9vZACBEABGtootRC7qRoT+HPVonglFyJ0KeNwIOnPRzoUNK0b2XY6+P9NK/R5r6WMc84vpoCawMa
/IAXuFe4UC6RzIxFDkv/AKxo0qB3yhdbbpWVatbuLRRR05JjgETXfE5GQ1iJfkvM7ImcvONhFxEY
YmAFxeGtJtFTcpraCYOCp3ruWizVIuQcnPCLgnnnS9TpjN3O9Sdebm/1+nemV7+bwpjcjv8AFSGo
UZqR4+JTyKB0GjnAIyErcbL9DoUCrTJ3NByi6MvtO7adlfA0IVcqlSjZ7kkjRv8ATonCMArbS/28
PCciSnKYcyfjuXYnhE82i5WvMjbb2V2F21Hc9+gDXzo7uUBZ7qtfB/UrTHwpJjBiRwAuCkm3Ev8A
luUePJKYYWQsyshZL/61aBUL6OK/gOVooHS0UUUGOc6ONsDNxap8nYNrnJ0u8x4rnrHw2xofEfk6
MbU51q04ld3Uq58PfxIbLW8fiF3cexTiOs916cz/ANh39vqHqrrXo7T7vqklNceSbZ4QW1DsPyJ/
9d3cjQK06Ti7Nolblyq56/HQFe1E2uUO220QsKLayCPfLjtpjQACeSaTyU5/L3/IvKLzWQ74vltu
/wCTXJ7lu5JROnhPbyNeKV60qQHTS8ohN4eEbvTwvH6QDnnD9MTdjA96fKSvbkKZii2xxRIzAKXJ
sTTp73O6GLGdSEnDXLuq6QwktibCwye6+WW1JKAf7J1j4dJkYA23o0Jx4JXcvQ4A/EIuTyVVu8+X
O4HCeeC7hxVq+lyYCXQVFj4POf6q/wDt9JH9fq01uJ5/+vx0Du4/1lXoAVSKJROoXk9HjqHfcj37
ILwxto0XVsx8ONMQ27S7kusmVF1reiU53ORIiUPytOQR0vQJ4sdiiNK6R9F8KtLPR4/RpRwvnfi4
MeM1z1vXtWgGtN2inFPkpSScfkXd9WqLs0lBBUqVaNZaibzNJ7r5p2NU2WXGDCc9Rwhq2gAc6Uij
wVSpVweB2a48PNKkQBp58vNuejoOl35QBPk+Hpn/AM/1RjnTY+3HwMybfL5/1OvlDvIeD0EolX0l
HtoO/jTjrA0Y2yRtbAz3JpOZcVm1jF2D3J7lfIPHJTtykPE5W47uQ7cWuDmuaj0n8ZByOyPf6B0+
STfNeOj/AF18ePsx8Z+Q+CCLFjMhcmxr4g/FOJRlpe8nyJz7UvYfk4aAJqDbUATU1rkOFuVuK2yl
Bk17HUZfjLKyON7nZkmNgMjXt0gF3XYeewabe/8ALyV5BXdEolF1kdndzo/gKRE830uXmDhlrEl9
vKM+M8ZudvTjZCHA0HK8ofkTaOm5OKLl36T3f0+Na0rTwrTVCNrHv+GIz22wR/KNN/MmxIfn3dsc
vZRjpGlIziSMke25rnuon5OagiqOnjvpK2l2dpSLVXJVq1fX2QPN6cdHj6aF9UURlfHthY1jpFTW
gMcUIgtnBjCMDV/GYn4oUuM8CTjRjuW7VHDiOTMLBKbg4LU3HxmpsbEIotojhTjG1O9Qxmp/qrGo
+ozyOa2Zymy2xJmNNlGLGbG0Cgr47aNUzlGF3dXB7IoFXy4pvdx4J0HKebXZSO1HQ7smf43dk2b+
Riy8FDRw6R3vQhWAnOvqCPd3b6OxHcnmrXCKCar+ETHTSe3TYmbXRmkBbuycA4tZt0rk0QFMOHL2
w5SMBHtbh7Cqls+ThRvofyj0jo7Ia39Fj6r4+hjC90GOQwBrFHC4prWt1orYV7ac1oT3sBkcwrM2
qkAom8xD5R0Gghb2hfyQE7McE/OkUmS5xuSR0eBI4huPjh802S/GwWsQCGnnx5Q7v7x1tHJ7p3dP
NNPAcaFpvBeUdPCcU7v1PXlqeV3GJP7M+TDadbXXz4IR6R2tE0j9J7aHTjW9PPm9PIUYXyldBEIo
2/lE0oJikC28ed1BzjRlFueETxIo6LJQoG72ubyIdycylIOShoe3h3fx4vTzwiFz0VpX0efKvWuu
+gcrExQxnykUUIa0BVpSoIJxDRmeoAOZKnSrIdbu6DaTe8ITQSBGvaa1sszGqSZRQz5Jj9OhYBG1
rZc1oUONNkvhxmQtritDarQ6BHlw/Ecakp5s2pUwI9iqRCceE7uejxzpJ3by4J/KaEVjZO+PJh4r
hpRR76AFba0JR+sa0q08dB76M/JYcFNcVjsTArULSpirATjzuIW9bgVuCJJBUZAfLyMM2y7dynKX
QFWu4UncfQ1FDXz0X9PlH6cTHUbHyENZGB8l20q3Hv3IO0ep5uxvdNvSQWuyBsdzDwoFe1k0u5TG
lh4JnXvRxNfkbWuyp5XYnpT1TWBoTl2XCGpC80ivGnh5C7mvjIbLezuNCi5HkqRytX0+HflHo9A0
irLTFP8AyWzxbHoFd9A4Bb7W5F/Bcr6zrXR48BDvqe2rBzDHvkiprdtuZ+ATRZUz6JpOITpAqtph
sEUjdXTjwhe3F4ETbc/83lTG+gFeXrwj0+fHV46x1HnQdWPEZZYYtxA2MimdNLEPjpfId8mmzlzC
CBxdNJVK+Y2PkPtNbHK0tc1Rnhix1M/cnPY1ODnvGVI5HIjhWNgT5kmPiQ47atUArTk5AKqR7Ijo
8K9HlAfLIO1l27ciVyU8pxQCcnnpCHcmgo9Hq1vRemS7XNliyIpIC0kUdyvW1f0nq7oIdiNKVaeN
OxYsFu4RtprQgAGjhR93SKVylmAdLmAE5rUz1EAfzwT/ACYnBszaleNjprYHfDHv24DTLtTOKOvb
V6rQod9ey8DsNTrSCoaeD1+b0voC7nDgoRtqN/yhxXbcpn4k8Epx4a5M/DNecrJMACfC4mD0p1Of
DjiMmR+UBvF7WupY72FQhha7Dc4vxcbHa94ld70kiw/TxGd+0e65bnLlBO7O7N0d+CPZeE400Eol
E0nOUP8AlzDQHe+BpIeVfxcpK0GoQUhpnlnZzuHu408f6g7SzL4f7ZR2okLcr+od++g0rQKtLVgr
hHTwuy8RnjCP9bU1f67vkHFOlU+XtbNM573C1tVHTe9qGQV7q9z4h39OPxjPf7cTZB7b32nOTnK0
DyCuKkHHjo8rwOw+jz9FcDhHr8YkW6THaF4BsZjTBlY0glxinHh702X5GWocGMyJzC50UMWM3Mzy
5NDpHUMeGXlzEA0j2XgxZGVjn+dkbZpHuGPizZbsXBjxmOcqQbSGjUboj4rzJ+N8Ly7takK8WiVw
oW/DKdcivgco8CQq+SU4hORHIGtLspfxYOezXuR5OnkdkVytxXn9C9AvPT/tenfRnfD/ABjHIRPP
ZOkFZGZTpZtxLluW5Xx5OjU5RtLm/g2eRe7tjMhKNrlUb2uXKspxBaFWnGnZVWjeqkAj9w6KTW7j
jxe21o+F2i6llxCZmDley7dvEzwxu4uLQ65Cf4+JbMYGPHjyMmXJMXp8jyWRY7J5t7r45WNGXubj
bU50bU6Uvfi+nCw9jBb3jbaAVLzXLBYrivh5apfyXhOVo90O7707QzOuW1aYpD8HkoHjcj3J0tBe
dJKtgpPcn9I0K7/UejzoO+o7+fK82rXikENGd8Mf1sNG6B4T3UMvIdTpLVq0GucixwR4V82uCgEI
9yafaaZKDySU1Vo1CkWpzKThxfSEV208dR+qugI99PGI23xCgKOkvCL7WRF7qwpZi7KyoYF/5Zyj
yTKLsFzGNdmx3jZUadkU2V5KcCTtpsMZeceFkLMjKpQ4rsl8ODjxxiONbQ0WEHheCUCqtkYR/H/a
/mzlZH56BO6B3I528zH+t7tB3anp5566Xkp3+RvDXu56vH2edRoV46Gco8Fw4088q0NG9/TzaCvh
zucjJ2tleZHLbaY2Nq95tSOcU4gpwpDu21FA9yZjho9ttZUAanIaGygm9rVpw4e349B1rrC8+P0e
6xo6jIpsL7bfEnY7t3NTTDDge8uc3vi8Di8rhWS7H/yRu3Mk4au6gZ/HZ/Ilmlg9NLz/ABmFezz+
K7gu5FoFVuCYeGot+JB3v/zxjmbuF4HIf38aM5Th8uxyHDY/8vDE1SlO/K+CUNR0FH85HIrx0hf6
0vH3nt0BMdRk7q1yttMGg0Z39O7ouATu2Q4l2gtNfjxOd6m+nZMrkZCTY0xo/dfHHtAY4LZtbl8t
k6ANy2uCaVaviXsvLh0gdYCA6hSvlUqVdAVaxM3SQspOTTtN8OTmc7f7Mx+/MkG1zSoHpvbMJ2Nb
zBEFCnhFqbOYlBjyZTsXHjgbt+LRQ0A5lFFvLQmnl4ot/If5O7SOJ/jJGflMLTTapNPEhG+/i3s/
sykOU8LKPwPcpiA4l7E89I0GjkTyTr46vCrjrrp8I9QV9DuABxqwWsEFrQOHNT+8sG4OgcC5rwqk
W1FovaqsuDdob8cFlJrBQ7O2mPIYHqUIac6Autr0OUHFP/E9/PS3QBeNRoeqjY73zatWrXCvoxGJ
v4rumSLuiBdf3Odcs6CieoXgx5j1jQOkXt7I2TBkXv7kXucoIPcmEUmMcbJYRYVADjVzQRRYWo/l
VscFe4jh7QCMsVFCq+O35di0fCX/ACpik7RlR8px/uyzcitR6T00eejzoNHFHTx9I7eOjn6j0XoO
5aNvG3QMRVUhpC35YzNrdpAI4I4c3kxKSNqc2k4I6dtMbFdK7GxvbKKdbROS1s3JGtLYbDTe2lSd
/iPW1BDsvPQejitxCHCHDuu9B3gFIaEhG90cqNFbbRtkl72UWlp+UL9sczt8mHI14zphHD8npmI8
kxBjfSotz9oImw+Ych0b2nex7tqa9pVK+HNDhy09w00ntTTy6w6F3GV8oMZ9sBTh8z3AUxHuEpva
T8Wu5hTTuky3f3WgmIWVlGowhrfU78T9fj6K6+yOnjo/0H41oFXLuSNMRnMIaVuBHkhOHDrT4wpI
wEQ0pzOfaWwBY+GZFBC2Np7Wdzvwcfjkn5TDnQKkAVR1f2XnUIjRh+g9NXpfy6jrC23xBBm5tFjv
yQFpw2ObM3aJAHerQ7chj6T+V5L6j5KhhGHjSSHIyYI4o4/gVkcvw4RDjeFLA2VMfJivYY5xJDJG
6KQOFBUiLAO0o8od5Pxjdz3bjnaWuTuASv8AaX/J5B4f+AUZAhx+TkO/utB3LDaaDWcfl13q78Tr
/r9N68X+k08M5XldlxpSaFiKMreKaed3JKd2IBTmKRlIgraSo4Wgx1TXfG+AbRcNp/GbkSo91sVd
B7eD30OviqTe/jXyOyPSRoWrx48K9TpjizGDTZS1NeyQGEhEvat7SJBSMzmHHniy4ZfTHMecYtTo
i1FYrG4mPPkSTOBpMySAcsr06EySjgXyE0KaESM/txJYsiOZk+MVFkm+CinNTTWju8nZhp7fxeNm
cx9Pd2QCdzK4IIjhrvk139GL/glP9u5WoOQ0LMfc+l86BV0SfjqP2u6AXA6G9w2xsa9DFlKfG6Mg
2iaQCb+WL2CDle0WrXcE0nnh+l8xNLkBtW4BbrQ7OcSt3xe7iY2vI7jQIKkdHdA0tFAIfYeruvGo
5WO3hvZzQU6N7XMypY0zKhkRxopRNgyhTRSMcCWujy+PjLG484sbZMzOkLstp5cxzdIGGWbHjDQg
LX4pqtPY2QFnsmLI2qSKKZm6SAsla4AJzU08vBp34/7sPGVxLE7+0nhiZ+Lh8yPkF3UnxmJqGF9Y
T3XIOdMbu7hkvylPfUaeNZT/AF9fC4VLhUFSr9CqBPVjSUC2nQysMM7d7HM2og23uPyxvio0HIJr
kUXDa4lSupOcrtRs3OawNbuVra6uQXUG0P48vCejwW6DStT3f36+Nlc/UdT3+hvJgFaN5FIttGEI
W1b3FEtcHQQEjDY9zIHQvedpilMcxZi5qd6c5qMDxGQWv9MgNsbxQRdTdwsNC7K7BALZI6QJC91r
k6EtMWTRoPEkZpp4cE/hze+UP6YX/wBnG1i/GMJx+SvnJdtn3208env/AMgXnF/Kd39BXk8a91Va
eNJz02rVq9L+rnotX0BHv0+Wu2mJ4exo2n8k9jS10LwQm/lFwPCFIFEq7TzQc+04qMbjFGAHHann
iCG05toqg5Tx1FO0BOUg+TFStA9Hl/5KtB20Hfx1dtBqfsj/AMkfDQ4prk1zaJAVo97G10jQvfaD
iQgQZkjGCf2CqatqDntMOQ8mRu/JwYKYyJxHs8GOk1gOhPJdz7jqPKcr497aXBkrYciTHeyWOSOW
PjduEvDmlSjdjROqVhtnaNx+I/H/AG/1Z3zv8je0hH/j3cyaYqzpC2Erz0DXjSb8+jzrX0d/tGh0
PQx7mLEmjkDm0Y4w8Ts2xdnMFKPsxy3Lcg4K1uUj05yALjBGEDScdxfdNkaI3zJ2QKZMwm/jkEFS
d5OSw8hHqPcoaeEO6v8ATHTH+bPxZwNyaU9xRL0XlOkcnEk+n4rScmduNHLlulf5IpWWppjLN0bD
6VB/IyeImOyZk3JmC973UOAvKoo2E6wnG0U1xYfjK1jn4zopxJHNHSk5Yzgjlv45ELtzSnngD4f7
V8P9vUW/GI8Tu/8AV/8AsK8YlbMuTeR1DpkPy+/z9PY6VrWlII6xSGORswkaxwAzMjdH5Cj7dkNN
yL0+ROcV3UTeY9D2A4kc9jZZZStz1HLIx0c9tkktPfacbTe7eQel3DeoaV8QOPpKrg/Ww/KE8NXC
aAnMathXtosCf3D24ODk5L8iTapGbXyt/rjAlxaohelR+3iSOOgCa1BHvtK2r217akaU6Ira5OBT
XOafyDnPgUGXHK2VvL3FpgmDxlfHMxnfGR3ze7+odh3J/qH5Z3MOK62zu/oH5oph2wSu3OHR46T+
J79VfrjvpwggaR50GjJCx38htGQyv8t5TOFwUEUUSjyqTYimMoCgCQg1z3BoCexq9qMqeBu13wd7
xRei60EO7OqTsetvUOordx1eOgKJyukJQg8Jp3aO5ThQb8sj1SbfkMbvk/8A9GZxkOG7DieY5Mhl
Pj5diDZA7uqVG9ptsJXtNC2Np1NRkCMzUcrGcTlYW7ZE5Ox2LZtTgCMiKaIxepqRzJmQyugyc/8A
zYj7a7/M/k9mhOfx5yPnFA6sjKsYzNXSfDyq18aDV/4f8IfiqR6Y/wAyeY02qBpXwSrRRCY201tB
WEB7j/xb/tM9t+4pJjsebd31CCCvQ9zo9eegaBD9PxoDRQTXUWycAtIG0J00TUc6II+oNIdlNcvc
WV8zhN/t/GfLaJI8Yh8MjSHE78SC/cxf/i+W1uYwyFsQCoBu5SZEbFP6pGxS+sEr+Y8Ry+obkM2R
HLD1jZkmO/8A8nHZ9SgTvUY0PVBT8vElXuFh95swleXjEl2PdK3eZW7/AH4y33mlOnG4y2nT0izd
PMJgji/A2NKK2ohELjr7mXrHT4Q6PHXz9IXnyei0zv8A7RlNQPPFOV6AEprRTQiUSKYGtbvaBNMb
dJw91k9imBOajo08BDXyeEedBpSpeANR36ueg9x0jXx0NNg7mrc5Wb0a1Dl4koxFrJsuPa/HnUo9
iYiKZTOY1mKLysf4wOUGPa3NYpPU8eNS+tRtU/rMzlJmZEiO8qGEYsMsxe9RROkL9qETmsh9Nyst
Tej5sDCx7XBNgDgMRybiMLjj44XtYqDcYL/1727i6KRqcHLeQi9NePdym7o8aTnIhpVoRrS7dN8N
Tuek6Do8jU9I5P2+FevfoaqTEx3DV4KpXaamrhWSQDufKQ10zluvRyKqyG0nOXD0WpvcIKtCpDWr
e5081yPqPZX0/wCqKH0A0WkSMLF7adHSa1fkQKlJ+YNJuUfb2wXK/eWvLVy53p4vLhB2hjGudLtj
mknndK9rA9xcRCnvYxYOP7z86R8kkGC6VkXp2+XMeyKPBgOTkswv/ITtdP6fmYOR7zB6e2LKysH+
53p7KHpG4t9IiY1vpcT3y4kMGPFjRvkyv/U9cmBwvVJR8B8pfWY6yZY2mOH/ACzDh/8AVkbg+OZu
0+f9joO3jXx5PDOryBx1noPf9dp5tNKYePIcrK8gJoTWrypJdoMxOnOzsLK5VkIu4vhqC8hN1JTj
btB3OnlBeR3189B1Ovj62uLTYdqTTW8BvLgieKtbaVolBelwl8sTaaG0iNzcjbt/jzyyPjhxBNkG
RzMV73vqGOOHc0N4ftxYMgkuF42H6bF7Hp/reAHj0jIEcjZXFr2xyIRgIChJve+Bnz9TeQ3GHP8A
+QQkqV3vemwzNfgMd/Z6xzPIf64v8sizGKFymbuH+3krwNCFSvW7XjpH7B6gjrfFaMFkoFRuQVq1
3TQmIdvDviJ3c+XGm+5au15DEQEAE5vA4IXlvZvZWpDx58oI6AFHuNL+jz40PUfqaaTXWE/l1Jvx
boPirs1x5xsd08uJitxYo/w7KeVrWzyxMU/qT9o3yvjxGY7MNpJp0sjGBoa3nJPuzMHu5cDPfz6a
VJDuZkY3sT4mSJGhxoOV8BM4WfLv9TiK9Sb7mHHKfbhd/XB+fqhuRzuMfnKf3y0w0rtsoIceml5O
gHDo6Xno8D6Dr4+rz46vCK4rTxF/kfw5qaeQVuK3JhTSozxaL7LnGnLdSLla3Ug/n3lvt+7kyUrt
eUE06Wnn5aFDUdz3GnlD6D3R+86NNJtF13Lu5/8AqHYfFd01lp/djC9/p2I3Hic7lhpuRlNgjy/U
HyudK4qOF8hggZix/LKyJKZGxlADh7/bZMTHiwN2x+kDdn7wUH8ZETZQ+J+LNjzNlYhy6/j4mk3e
qRSfFx3wSMLZYR8GupZ/JesMXmOKy+4TDanCKCrlNXjzt47K0OU5lqiOnz9X+v0juF/qR8h21Pe9
OemH/JkNp6tNetyDk08scEHCtxQetymdySrXFUtqrpHZBDuiV5XjuRr/ALfYO5Oh7dHn7Iih3BR/
xDsI3OTIAERQebd6Tj238AApZ2Y8WbmPme1r5nw+nqOFkQyZNxw4do4dOF42+9N6h8pJ3Bo9LZsH
kOT/AJCeEPbDuhla6wmWRL8W3eXATTCdmU2pYb2rMPzcvT2/2uWV+Q7RlS8g6VoAqRQT2od28Hun
MTmrz4Gv+x0v7/HYeb0PQe/R50h/PIZ/Xr5C7pvYPQea3J0m0F241ac3Qfja4R6BqFaJ1chp50rQ
dfhePqrXgdB46GmnOFoApxG1p5bJS/kOCdI5yaN78WP2o4xvORM2JmdnOnkigfkOhgZE0BTP2MiZ
7ksfCg5Y1O/xQD+uXa15JfNhitPI7PUrOY3LcoAs52zHBrIjJUR4zQofwHAyj/ce2CKaSsl39m4u
Mad+J7jUDhPCC8FtEFRGw5vLmWCKI+3z0Hp8HS7V9B7dtT0R/nt3tkZsk7a2haFoFDhSOK5TIySW
gB8fD46OO1hmzRjl/sjYI7eY9qpVoBwRWp6BoNedB0edAivCKHUPo7ajUFblfI0Dla9Oj35jbIcW
Qx52aZnMaZpYYwxq/Fs8nuSYzKYTQxf8IU5qEUyLLnWKN+TjD5rzVAhPCLaIPGKvUz/S02+I3HE7
jM5bFwOwyf8AIeVjioCeJj/YmIp2oXjlP/EIdqtVyDTrtOCkbyghofoC89HkdHjr/wBeuL843ndl
MsHS0NG8ruq4f32pq/1XtWvatzopFy0FUSqATjejU7lVoV5VKvo8a8aD6xp489f+vXaBXpMdNi+M
fqGZ7hkfZ9Ng0asqTbHE3cWimuTPg4d8w8zyjbKbdhgh2Po38pOG3aciiecX/F6pJ/6/4yYzuGGj
k/g004nic/IdwdsZenG3IIlO0Kbq7QadyoynJwUjKP6PnU/ox/m3apm7oXBHuENAU08nhEArsWit
CKTX0oy1SH4vAK2iiAE43o0Wa0PVXHj7PC8oq+qtP9PPWdB1xN3PwYv6M7K2iaQqNu50DNkK7CY7
pIW0vCcHRnHl9yXLLnZn8cOWUysnGxWmJjCxyCl4Zu5u0VXMHEXqjv6ZODjH5AqV9hE8S94Rckh4
cUeSND0N1Og7oqk00f8AQpzbaRR/bPfTz0js3u2VY7wsrG2k6hNUfGh0anLuStzmE5Nh0gKtFWqU
ba0KKd2C80qr6T1UOvtqFfxV2vPX58+er0+H3JcmduPFLJaPyOEzdN4an/ifyjHxXi1EB7pdeeSs
sVNg/JgbxsAAbZyXfEuQcrQTfjD6m+45vwgdSBsOOjjQk/KBlNeeXIod0daXheCqXkaHuozY8qVv
z+zz93nSkdToEFJSZKWmN4kZPFscvAQQQOloHgk6E/JyI5W5coIBBHsdHfTWg6/PRel9ATkK/TwI
/wCNi5Mxe57rK9Pj+FJoUv4hvIHHfWD8GG8hZzf6vTJg+FkvHycgTeV2KP47lHZdK6m55JRFpnxd
E+4irTzx+Txww93I9wVeh6jrS8dtGI9z2kvo8/QV5/QJ46gn91BIY3ODJY5GbHaBAoG1el1oGlbS
VSczl2re4rS+HlFHuAq+0rldzp4rSuofYfob+fqD/ajkkJTeV3WMzZj+QpUwc1wjpEP6Y/8AJamG
5mFkHHmx8hpA/ELI7FHTCaDLM/jM5AClaoOytSHiMfLcrR6PGnYaO4QV62ivIRTuzxx0eV4/eb3k
/LZYa6lC4h2QA5ObWoKa7gO4QC2qrNIhOcj20FoK9HFHQdukfQejzS8V1+fHheOs/TJL/IwCmDiN
m6ZopqCl7x6lHvF/8eM83wVkN2y+n5e0wzL3DTzbHFOKtRf14crucjlgCe34xIo8J7ju7BHsei9L
RPIOhPQUO5CZq7R4px1Pcdv329ybax9Fw2uvhslh4IXZXoFaBTe98dwHfLu2XheVSaeL0cUUShqN
R9vn6iuK+k9fhYr+Xinxt+ODGTNq/wDKOti8oq9mLASY7XjJb8ImEsw8lF/xa6439/G1TfGB55cL
FclMRNpzl+Tr1PTSOpPRegXgayLxJ20rQfoePvCB+IR5jHYdvJGoXKtB9JruC5F9rdSc+9Bpelol
FDoHSPo8KkNfB6/Hj/VHr8dXlA0Xn3DC34wNp5VoqRRfgdPJWR8cKNlQeNvEjbbgnbPJCYpMeXfH
i/55fi4dmAF+WeC7klO71x2d4kPLfx6R0HQ9TRzt6CaR5ITux6PHR4/aHYcJqB57KLl90SiNQdAU
000mxzSvpvS/r8/QNe/Sejhf/X4/10o9R7a+OjxGo2bWRhHsK0f+Uf4nQnTMJ2eEAhHayIvakaRP
jxDY9rqdns2zNNjEi3PzqDJ3bWNO6Ijgdn8OLvifk5BeTrXH0d9ACUI6R6JHoaFO7rx+z56x28N7
9iT8m8TzCpbVHStRoLRPyPR3VI/ZfTel/UeOodl/r56/P0eG/kPxajq/uzQ6d1lj/wBhDu1dlNGJ
GYknsvIBV/HJ/two3cwbY4M51uy/8eM7dBavmQKR3ETeNL1AVKkT1gIR2g0NW5WvBNJ7joAqNEJ3
5f8AC8/6nsjyv9v95e6aTsvnUIJrC5hDk7RwopndHUaH6j0V9R5R6R3XjqHBR+qDmdv4tXkLw/uz
udWC5Mr/AOTSA5Q0yoViZAkY8kLDk3teDBkiemZMm6TK/wAWI/8AsPdxoySU0/IjjQq9BygOE49H
jRrSU1taFy76F6NlNis+ygxHhOFp/DtD1+f1PPQe2njyU43Goj/bIK6mO4fvrxqETzpX1DoGo+op
/boH5aeNe67dB189OMLyY/xb3Op7DvrF/kyuZ9OEFaPya5px5g4SRQy+zNmsD2QM91mZUb8g/wBM
L6kLrUjk91qLlyKvUN0c6gdCdByNpKaylwt3BdoXUrcU2NNjCG0JzxRkW7SUfP8AdPV5OnheL4TT
8pe3QFyqXg/JuvfUdHjoropDXsvHjQdNp3boCPc9/FLyjp517/Rhj/2m8Nb0Ht2V8aRfnk85OgQQ
cg5TN3iGf2nPNtxZBLBFKYnZbjI6QH2gac19tmciVCPgrXlNavBKJ6GsJTIEQA0lFyC7IRyPTccV
7adtCMvJkJV6UvEgv9zv0Wjr5cNB2Q/Hzo47o+2nfovhA8FWuPp8a+ekfTSrQ93dPbXz01p4+nBH
9wum9yjqeC3S1EfnkO/9oOVq1a3Lctyyo7UE/wAcWfbLL8ZJOzuWHh0Z+MpBAFu2huhK8tCCc6k5
6J0ATMclCMBp4TnIm9I45ZDDhcu9tpe4J8yLidKW1VpaKcP3fPQ3sO7q08rn2zqDQ76VzXOl6+E3
8vp8fQOqtT0O18aeP08AfIIK9K0d37aFRcOn4yAtytblYV8WjyJoywsl5JGThb+LT/zYnrHFzInQ
N0c+k55OlJkLnJkLWIuABlUkvO8kxxySugwA1Uxoc9OdxNISdQFatUSg1P0d3/XP0t7DQrz4d+CK
vUldwO/hHt30/wBUDRPf7q+29TqNACT4151tX9mFwmG03o8ORQ0sgyi5iOCrW5Xz48E/JxtSM9t/
pcwbJlR+3LupSfnGU42scVCexQC7J0i7qkyFzkzHa1F7Wh8yc8lOcVW44+FuTY/aD5An5TEJA5Hs
8fJVpuQY5ybEtidVO50cPj4/fH4dFfH/AEXjQI9wiu56Oejz9fjr89Hg9B7dHnS9LV8fdh/iwq+j
we2m6la2/MhOFotpF1EPQcESiedyeA5oJjle5mVjHvIgaQ5NBoPKrnhqc4uQamQlxZjNavcaE+bh
0hK3LlbC44+KGA/AT5TadKSdxWMxxc8BP/I9rQY5yZjhqJARkRfzdkhEc7UeP2u508aD/H0X8QLY
h21KHddv1h131HoP0eP0YAQG8IOVq+L0cijpatbld6PYjYcHc7k7uvEzLWLLtdONsju1LFZch70n
PpclMZyyIBe6GJ8rii+1aLlzcTHPdFEyMSZDY2y5L5DyUGFQQPc4bWCeQWXLkqLHJTWtYHutHQal
UpGW39//AOrpumrxoPyNfb56x2+o9+oK9COFSrpH6PnHsAchvfUIrwiiVaBQKvR7URSDkedPCe0s
c5/uMXcsb7cZRKpNjtN2tT3rfaJRKtUoMbemBjW5E6e9xIa4pkRJiw9qc9rFLlBbi5Q4+8jHjjDi
2nORdxVratqqlSrSuZW7X9VfbSr6r/r+kIcff5V63p46hrS7dN8ruiFS2mttKiqKpUtpuitpW0oN
cTtIWwraVSpVrS2ra5bVsK2lbSoxTb5YVuag5By3BbhZcrCJCNIkBWt63Bbxe8JxZRQJVqjp8XAt
LXUVEz+1zr1a0LdSJcVTlTl8kY3JsRUUbGHe0J8jypGuKaykyO0HxRMkyXkO91yEbiYII1cUYdPy
6QI0rBQc1eLROnnSVm5m1wWxy2OW1y2lbHLY9bHBbXLY9bXLa5UVtKoraVS2uvaV7bwtpVIAqkKv
hUvOg7fWPqpV1n6B1HqrW6X/xAArEQACAgEDBQADAQACAgMAAAAAAQIREAMgMRIhMEBBE1BRYDJh
BHEiQnD/2gAIAQMBAT8B/wD1d/5JYXY6r/ytf5OhLMtt4r/FrDe2iv8AHVtoUSiTFsf+JRexIjEU
BxRLT+kUSRX+OeIkF2zLgp4aGsXi/wDCo7Cj9OChEVezsUMeGq/fpD8KNNdkSgmyfbEFSFmTaFqp
8knmX79eOHAl/TUj3Ixy3Q5MchLqO67PM/378TNJ3EpElYo7JK0OJprvZON9yzqJu/8AEIshNwY9
WLXbbRJH4hRSH/xPpZL9gjpKytOTOh3Q9Bo0tK+TU00uBf8Ajqu7Gqwh+JZ043G9iwyxj/446fv7
DpEcZ04qUsNU7GabqVGqLUbXST0ajfoRVRFtZR1rgbpdyifH7CxYbxF0Ql8J8EZWj6ajs0eTUd9v
Ppq3lbpTdjuWJvv+ysZRwWflTXcj3GMg6Y/PpR7Xh4Q8LT/g4uPI+cSlX7O8Q0lHknFUOOFSL7jd
kV9LzRWazRRWIQ6nl7eqj8tku7G6G7/aaSuSGTwo2yUENULDZfissUWzTj0rL2zWLJSv9olZCKgh
uiTwhvCRN/NlHTI6JHRI7iOhjj08lkIfcsWZdu4pn5ESlY3Q3f7XTh092XSHJ5Tx1UOTwlYtH+ih
FFl7F2xqLsIjxvk8tsr9rCFYm9l0dWYQ6hJR4L3sQyiPG1EpUXeZbq8NFFfo6IQrDY3eW6whsjHq
EqVLxLDRHb1Dd7XvrxWP9DCNZk83sjBsSrjzLY+MJWPsWN5e+it1ll/odOP3LHnobFpxKXorY/8A
ixKxRY4H4j8SXdn0fhZX6eKtizJ71tofYTvF+OiEenZqTOMvwsryPPRIr1dNfcseY/3YtlnWdTk6
OyfjW6cq7C798cj7CQvDQ/H8xoQvu8Shcx6cRqmdNnb0ErEqy9nwjLZZY5F4ujqNOV9vPKVD7sb+
Y48tlDXj0LWP/sMWn+SRqafT6OlzsbykS/mLOo6jq2Nl4i6d+RsQ3Q3ZwJf3D8N72vDpafU7Ysaj
pH5G0afBPuNV6GjyMsb2ceByR1bFFsXGH4m6HKzgrYsPctlbHvjG3RFdPYnq0PVOcRlRHuzV7v0I
y6WPUTG/DZ1HWy9iErZVeNl0N3l7mPwVhROlD0/54NN1Kxsl3KzYnRJ+knjsWjqOo6iy/DpryMbv
Ldb3zsbFh4bILY0mPSPwn4UfiPxMWlIWgdJPEuSxDl+kiqXjsb2c+N87HiPisbEybL/TIjz5GzkQ
znwLncsMj4rLJSOr+DLzWH+hRp8jHtvZKRzixvYvEssWVucjqG8WN4XYYmX+i6aNIe1lZlL5lsvx
LahiYxCYmJl7Jy+F7EPNFFfoErIxSJkGPwSl8KKHuW5Zeys2dQpilmUxvfQo2fjFpnSfjQ9NDh7k
YNiSWJCL3yl/Cjgb8bwsve8pkZj4Jb4o6Ui9rGNeylZGFc7Jc4TxRWZS+IUSxvK8z8iky9yjbEvp
eEUN0WNjxJevGNiSWyTrKR0lZbsob89Dwx+FeFIij4IUSiyTOMP2IxvNFDskxFCkjrOpnUzk7Ib8
j2L1VhKsRLLEOJK2UNFYkvUirEtjZYyhYovFl+isv0kQX3DI4ooZ9KJZn6kVReLw++GhbOBvzPY8
Ms59KKyxHVE/JE6kWX3xJ4RL04R+4jl/wo44GIvL872PbfowzwSlnuJi/p1jllu/SSEsP+ov7mzj
CRRZfqv0Pm3TwyTsqzpWYxsapDwsSXpQWaJMiMjm6L/T32rFZ0ucSVlF0OUniCtiHwS5xYmPwvwx
xeV2G+wlR3KLHvX6CI8PGku2aGhoojGij4aiEUUP0ULPXQ19Qxdxs6kX4V+gi+50Di1hEOMUUNFE
ULOoIoofoxz/AOxxTKaJC7o6RLbW1D/QacupUVaonChEeMLEpCOChnwmR4zL0Y7HIj/WSleF5X5H
51sTo09TqXcnwRRHCZKRyRQx6nSfmHJE3ZDL9FbGSfwrtivBe17nufqJ0dbZEWxLLo1K+HU8RzL0
rOs62Wz7Z/0UfdlnJZbzTFFnSdJRRR0K6HGiiitj9aPIsrFjkN4rsURwyXpLbZYsIbP/AEdHw/Gh
93veFyai+j7rZWX6qEJl4SxJl0cnSU8Lksb9ReCyMOoS/hFEty2R7yJ8CHzsopDVequR9mJlkWWW
SY5Hcstl4TJP2LI45dIho/0l/Ef9Hwl/x3vOkv8A5GpwRJZeatDjXqR5NWP3CYixyFGyUaEsVmx+
yuBmjDtZx3F3dj5JPsast7zpk2Ie5EkP048jVrKeKFh6aHArFD9lDIq2LsqJiGh/w1V22s+bIKkM
Q/BNep1dLNSP1YQtnU1wOWEhj9mIzRVyxLnP0krWViXOznD8UvUatkJfCSrCeaJDFhsfsoRorteP
o8fcSVPCwtkcPNl75Lv6fV3srv2JYTFIUixvY/M/LpqyPGPuVyUakfuxZYvDWyfpLCY/+OxMvZfn
fl0RcY+5QsTj0vD2R7vKHsSOM1ZRP0ln40Q5JKnWfnpy58ujxl4YszXUtl4hwNiw8UVReKZ2R1Fk
uPSQ8MRqd36z8ujxliwniyzUX1Ceat5XYbORQ/o2kXZHT/p2Q5bZL0fiH3ET9h+XS4y81i8Mkqzp
/wBHjkUP6WlwNij1FKA9QXdDwo/07IY16L+YRL9LDjwNF4as/wCsJUsJF0NlkYXyOXT2R3ZHT/pK
fxCg2UkMrFEl99CXzLeFtXo1miittFYQtj3yFyMRZRQlQ5PC7Ifciu45DZZY8PgorFFHSUVhL0Pn
o//EACwRAAICAQMEAQMEAwEBAAAAAAABAhEQAyAxEiFAQTATUFEEIjJgQmFxUnD/2gAIAQIBAT8B
/wDq1C/qTeH3Kr+p3ixf1KxvDI7a/prwltsv+nXubLI7V/SXtZKVD1BTI6nobEy/6csM1HhEOS1h
Mi8UIr+ivF4vE3Q++LOpliEITv7+2J/Cyb5IyaRHvjVdvZGCY9GuCKzH7/LuJfFL+VDf4IS7DkPu
8RjYlEURvpOz75h9/XxI1VTOpkXQ5/jZDkUjVl2o05eijpIr78+/xMolDqPpSvdE+rRKbkR5xRH7
g3R1CeXqRXY6lVi1kzV1a7I05t8j/Ud+wneGxL4mLGpOpVuQ1iPOOr0L7f1DE7zqSajhd1RA1I9U
TT4HppPqI6tusL5pu5blSG7Ppvkiu5ZHn7hQ8JYkrJxIDhUj0QVGs/2mmq7/AD6kqj8MYKhUsQX3
KhKizko+lT7DFiStY9bLL+HXn/jhbEdf5RHpfBWIq/udYlrOXBCTsUsPuV2EqGVmy82WWWWXjUn0
qy774iPKIxsUKF2ORKvumo6jiAhvsRmxOx4SK+KihzSNWfWxYRydOYPHJGNfdG6JzcmRjZGOGViy
K29UfyfUh+T6kH7Oz4GfUihSUuCic/SG90HfYemfTIxoSsSr7rqanV2QlbFFZeKFHDdEv1C9D1Zv
anQ7ljRdMZPnfCOVRfwX9sujU1L7LGmtlHSLGpqKBKTnz8ESS7i7CdmpztZGJVZjuvFb7LL+yamp
fGIqxKspYYlROaihtydv4FiWIs1NqgcbF8F/GvsOpqXhEFvnqKJJ9Tt/Ciy8RJ5RD+WGxFCWVvuh
PbRR0lHf7Bqz9LMULL1FEetJnU3723tsvaiWUQ/kPsOSFM+qfWfoTx/reyIn81+TJ0rG7wiK2c98
vaiKUiUXF4r40ycuorMI4WFsTysI6l8iz1x8bWl6wiKEsy/CKrLxRTOli0zpUVY7kjj4nhbEjgRw
LuNjHj3lIs/6WiL+P3jWnSpCZGdQsjqSE7RdHfwG6Q3bvMVs9kopjjWKEhRFErHTYka8K7ov41lR
OChHJdZ9nsSGIbOO5QivydSFK/j1qZQ/4diA9T6cTTn1eDq/xwiiKzZHFHSdAo7EViS6lRx8SEhi
Qkc7kex845wkPvj/AIUdsJ/Dqz6F2HjTjZ9NJmr3ZDsJ34Gt/ER0kY7OfgUWdOHiU1En3d76KwsV
ZWz/AJsjzj2M4OR/gSxRexPfJ0rJPqdkNKxaSOMOJLg0uy8CUbVC06Evho6WdCK2Mk6Q5dT+NFCR
eEPbEQuR84XY5xwcnBLU/B9RkdZe/g1FcSMe5HsXmhqyK8Jos7lM6TpOkor4daXoXxrYlY/xuXGU
RXc5OMciRqy9bIzaFr/k+uj67Prn1kPWiP8AUHV+CDGR4yl9k1HbF8SWyi63vjKFwLDIrEnb+NIq
iC+zsl2QxfChLFiOB7kPjKPWGPuxD4+LpOkjHsdP5EUXi8L7CzVfbckVsSzwRXtjy9rysPMRjWHt
XcUTpKWKEsNXhor7F1J9kawtsWNjxFZ4KG6GLe9rENCGNDiOJWzTh7K2PbZf2ByolNyIGorFuvEY
4v8ABxm8Ie5noQtl5o6RwscB4hpiW+xzSPqn1bFM+oxajFPFeVLUUR3LnEBkkIrbGP5xycfLL8Yi
Lenlonp/giu5HfKVI+o2d3tQhPyW6Jal8CWOSPGJLdGPtllfP7PREWXtorLiit0pUib9bUrKEhYi
/HlPpG28WURjmTG8WWJHIvB9CF8L+Fsm/RdvFliIoq8LyJSrDZZaFRFDHIl3Ok6UdKKoXyrY8KOF
4LP9jleJFZjMjJDZeY+JKVDeyKsURcDZLC7lJDbfZHT4Tw17F4UjUlfZDES5Lyj0WRzHw2SlY1WK
KEqwmMfhLYsUUVWyvmm6Q3hHItOR9KZ0sURrseyEcx58PUl6xqfnK/J1UU3yR5GNFY5K8JbaK8DU
4HhJvghCs0iiX4OgUcpeE3RJ3hcUzpp0d1hRruK5ciGy8UL5VvS8XV4xFWRjSLoUmLEp0JpsWHiL
8LUzZCJJC5Jdsv8A38D+wV3xedXjEHTLKFGKxN0hshyR4xQ0Lwp4aE8MS7jbbOxfbt8L+FeOxbNW
XrKkKRY5JE9TqxHkhxiy/iXwMZeOiyMv8ZCH+1EYvlnQx/j4FvXlM6hNPM+dkWJk2PCIDLwvBlj/
AKV+BSaLTIj7OzrG+2262LesPcvDmqdnDshKxk+c0RiSdHIxEX3ID5yheBLFYSJP0iMawyT9fGxb
Fj3uXiTh0vsRuyTJFFEInBJiZHT6j6PYUGmQVE8rwZYeEQXsvuei9t7aw+MrCwt0fF6UiQ82OWVZ
p37OlYlleFR0HQjpR6o/2i/Z62KFlJCh+SkUikdkOSOpHUXixakmrIytFl7V4rJDy8xiJYvuJksr
wmttFEsrsccn1P8AJn15PgiqiIe5D4NF+iP7XsvK8VjGihkniEewleLy8JeI1ubsoUCeoocDb9mp
OzTXvPO5E+0WaK7kiL7YYi8Rfiy4F3Q0UTRQkRRWKRWWRWH41E+ywl0q2an6l/4mn/7ZfZyOWabv
U/5uWzWf7DR5JEMMWbpkZX4kuDSl6yyhRHKiMrHKnRaLzQsPxaKJ92RXs/U6nfpQlb6TU7LpQu8K
ILufp4VyPatmtxRpokRwxDESRFid+HLgXaWWjgsePqOxSLyvJk6QlZJ9KJO3Zo/kk7ZGTQn7NCTc
u+5DzN3IiMW9Gm/EcOpGnL08MezpT5OnDYheTMXY/UyqI2Q7RzH+LNN1IY8rZwsL4oPxLNSHsi7W
HErFiEPCF5LGz9VK2ljiIhEV+0RF2it8sLNFb48eHR6FiholEoS2Ly9Z0ibt4f8AEQi/2oujS1P8
d6H8N4SxDxGe80P7D+o9D5xzEWHwhsunZpz6leKFmXZZbFscqLbKKOpI6jT8J7GLPvYvnXy/qX3H
iOZcLFGlLoexoSJciQ8JYckjqsrHWi3I6CiD7+PHj7H+o/kPEcuPZFFFGlL/ABY1hnCsRwPuKNDa
RLVvgUWzponrLiJblyRhi8Ij4bFsf2HW5ysUOXAjpKEhO0LGp+BFWdkPU/B0uXJGFEpqA3LUZHQo
dJ0J4ep+DuxdhPwVhi+y6nI1lYrEWNCE6P8AeG7ZQ5HTfIolE9SuBafV3kdokta+yIab5ZLUUTqc
iPYvFkJevAXl3my/hkUNFCQiiihFYiPgSGiqy+5GCxKPU+5GKXBqPsRghRRR0lFCLLzZexv7D//E
AEEQAAECBAMGBQIFAwQABAcAAAEAEQIQITEDEiAiMEBBUWETMlBxgWCRBEJiobEjM1IUcMHRcpKi
4SRDU4KQsvH/2gAIAQEABj8CP/4F2+g7fXB9YcfUbb8+s2mR/tNzCe46ys8qfR9vpmpAVC6y7q6v
/tTT/bGn+0jfU7dfoYnRX00eiH0MSOpv9qj6rbQ6oP8AYFvSq/7P21PqaffcX/2V7b2q2RVWdMqK
onZV0t6CPVK/RIT9VWJUVgvyhECqBTKgVUG/2idBAK6YK5VI6SuvmdpvprJ00S6/UQ9BfWTqc6mQ
7KlpOU4i/deYLl90IQgGvWdf5V/9lTCbqytoGvKIS5VvdPWVHHwtiIhecN7LkT1KzHaiWUXTFN/s
vykIAso5ITqdDgAp2GZUhE7anbU/0M3D39DtwkcbWUcRCMIstkiXeYZANr8v7yeCJ101n6mOt+CG
EKdV/osMAQw9DwTyxD1iUR5kpl5gom0Q9kPZWkwk7SdgnhVIk0V1TW/0pT0o/wCRqU588VSeCEm/
UoWurp3YBFgcsrJpM6ablUDqyqZumPqlbej0OooIajxYW1y/dGLhIj0KwxLJCGULwgtzCKqJAkSv
KiywgkLDEQAOIWDrLFjQ/wD2iyahXRVRaqqENJP1S+l9+yYX4bFg+VkPJZs4HZHPsxg3VOYREUGU
/wArZhWYoQ6bVWW1FkiGWMfY6CIhdFGEhp3kfq4cB34I9dDE0K8TDirZVui9Qh0XkVv+Va2t06sq
UQhHNQhrSJ0kfXr8IE08kR+UKo1UHtvdmFZyFVWR+qDxVOEhOlokMMc1CN3VeVW0mR4ev0bQKpCu
hprrzEMrqqaCEk9k8WGRryjioIUPd+DOhuCp9HWTxXldXVEdFmCfMssS6Qcymyv3RYLDgi8pKtMZ
WdqnqmRYI6HVb8UOygxd8S9k1k3P3TyJn3+n7GWbmqAxLOcGID2VYU06ytshNCJRdRZHDZooTUSN
EI4aEVUMZuyYyhwoqEBqogaqWHFxYvWiG+i6uibFUiTO6KeY9Bf10BR4kRtZPzTuxWWKJMCUQGVn
9lzV0xXsoWiqUxqUaIuVDiAnKaRIIyOF10DDCFGPZWr1mw4yCEobyqoEYsK/+KfKYPZZcbaHVNZM
gPoivFQ4Q8o6Im0nf2XX5VDQoGgTvJkUz1ULF/dQl+yirRELJEahVkG6zZR4pvZGJGI8DTewQs4d
zvazoUc3NGEYUJ+EcobQ/wBC134G8vPNDXqJWHxuMubzj90/NOnsveVJugQsqOg8V4nLetO6bVl+
oXTE0K9l0Kd27ouX0ASoUIhyTfnVSBEDzThAasvREmRZNz4tlCG3jArPBC491ligylf3GX9xDxKo
CEaHKc/RB4rLzFQmN5XVVZeVOjFlOh4ImW3oM3RhnRBEcUIzYaH3WULbgBTwQZT2TCoQBpoK7fUj
i6qqGYD1PJZoztcgsnLutiqZtDSZAaW0ZufNeVeYheeFf9K0rSuqK2+EICA39DSTlW0ZeOH0Gdd0
IOqGWHa6r/2T6sOL9LI6LJpunKoFtRfZF4MwXMKkY+VSKEqn7KsC2sNWiC86pGCuqsnh3niEb+6v
q7/VWH7zOkDqh4ZqOSYwrtJ9Nbra+2jyqsqEq5lXDC/tlXZUxFSMmVQqwqxG4HRAAb9ranKc/Tp1
tq8Y2sE6ojVHQYyLUCs06bu5V3W1AE4V1d9FpXK6heULpOrq8vIttUDcNX6k6z+VSTxDYUOUMBJ9
LBCEa33lCrqqrCy8zKkUP3Viqw1VAn0bcQQghGeLoAs0cA9mVIQN4TAr7mlVX6oPeQgFuahhhsu6
umCvTXbe91TDP2X9or+2vKFWKELzwqwK2sIqqov6ef4VSB7rbxIf/KiRtRDmmsqxGUUbb9xKkrzq
mh3NvTX9OfWIYA5QH5jcoBXRyqut5iVFXTsQZl/UiyLaEWJ7rZw4R8K2mqsrKuGE+XNAhkhDaDOL
vv21Fgq7y30/lgDkrNF5zzTyyg773kJf04X7p8baKaGEAb0uFs1gKzCebiG4K8qwyvK3qPZe/oIw
4A5KzEPEv4X7p0+5pJhdd9FkI8bZHRCGGFpU3+Q2KpKJHiqJptwdlZXXJW9burq+rrK8r6RBALry
15lEKyvumhm/M6AAKlDExA8SpKsr7tl8ShMyyO+pwrj6BtxTyEEHNCleaDJlmXZX1vEu080SYTYI
YuMNpWl0kx34UJk67yCG4KPAvN9Nd/ad/WDwAhhF0HDxdUKT7I66/Zdp9kz0E2C8bFHtuao7sBDU
24O9YJpMm0vv7/RdpBZYAsxG3ovuMyc6GE2AdCPHYx9Oibhcx3FdZ3ghhDxFZDWNtop+XJZjLMmT
7um5urqkraLfQYhAcoRRDbOo68umy8pWWCBZ8QiPF/jW+6bVTcUVdDb1gKo/i8fzflCPTmsxpDDM
Q85NoDaKyeTHgLzt9ADGxRe28CdUDqkBh91/UjPwqwP8of0oPsqYcI+F5AvLKy6KvoY03VStkSsr
IRR+c/8ApC/08NBzZeDhBoF4IsLpobLxYrLMdBKGtkU/OVLqv0VbSC2zDvtryhNBAqDV2V91TW+q
+++EDKgW0VaVpWVlmMOyFFiReY1WUeaO6eLzJh5ok5Xg4aZZjrdAz9kAeabrNog67cU+puBbjBAO
ahA+dV1XXCTzru6aiq8HbdFMrJ9LIQoYT7MO1H/0v0wo4+Jzs6iJsES2yvDg88ScrtJ+UzEnnlKe
dk3Tmj30PDxNNQO5v6J4pFtV1fWAOayj8oVlUDcCV9LFUoql1liQ4op0Ex00RxovNF5Qv1GrrJXw
xdZYQzcl/p8P5UWLicgjiRc0wKyDQAu0srpu6iCNOYZf8Ls69uaayKtMZRVbUOX3VYU0XDH31OIa
Srqb0WCHm1dJeV+WuDtVdQusqTpKtVQyodBVFdUTEFCOCJAc+adU4l9XdAxWWf8A+XBSELJDc0C2
hXmifsjiR/uskHkhVFRWQkYlAHpmCHsE6FFDH3+6hxPhR2FKPIMhCEY4uSijiaX/AAs8Wxhj80Vk
RgZY4/8AJedgmrVQZvNw0Y6idpCOMO/JWAlVME+V1RMsoVB6JCOQqdZEM66RGBzTgq7yMj1nZXVZ
XleZlniRI+yGID7hAg6acWMMIfhsOjecpl40fJZBReyOBhfJXcp+csx5r2TJ+Z5q1HWWHkok7q9b
o/pLyPeWY3P7Lw8Pyp1lgDkoYv4qsXKBbAaAWATw4EbdWT4sQhH3KcebqSqBeV1Ubk7s6IYepUMK
ATSMfSRRTK7BXXaduPzxDai1F9zCFQ80BEWKoVeYeKwVTZf+zpiqld06oFdFMJVTCeQnhq7kQQhy
VlFcaJPFWLmm/IEBCjHFdHDwztdVmKzRJzVZ4hSXdD3QajBYkX+MCN2WJD1hZA80P/CooeyoupK8
SPyiy8LDsndDDww5QjiGbGi/ZZH8xv0XhwQs3S5RptcnV1eVFUO6pwZn3XdYcR8wLHRiHvIy2Qqj
0MQ8hU6DKqd9zeQYrqrsnRaJbSvJtNpFW5S7oGQihuEE6vxeWFeNiAZkcbEvyXhQc0APMuSOHCQY
/wCFmiK6I9F2CZk/2lma1UR1ovxOJ8KJ1CyjATv+VRB06f7rwoKMu6Zf6jGoTZEAqKOINHF1Xv1l
3RdUDBbEH3K/+Ijy+yriRo0IPVduBZGdISUQ65ScxLFEXVFUXuhSsn9CxI/jQ+vtKkjEQnuvad07
q6ZebcmTaKXXhE0ism4sQjmvFxhVZ4qQQpofhPeIpzUlHCwo9rmei7K4ddkyEmC6KyyrGI/MSoiF
CB7J+3/KpzVeaYCi8HC5c0SZf6vHGzcI9/KOi8SK0Kbku03hihgH6yyZsDGi/wAi6Zg6ZXRhiCY+
VOLcB2m3LmhAEAFDC62v2WWDqETDWEmo6rzKiw4e/or9TrvobRkG9eVZgyYS7IOqKCLpVQxDpxYx
cWyDhoQskKzxrOUYcM7Vn6JgU72WSEKydOqLsFlVrKEKF65nKJFnWETQZlDHd4VeyACAh8x5pyZD
ovBwz/Tgp7ruVDCLsjyllFSs34z8McQ/lBojBBhw4UHQBVK5zY3VQskS7cCIRzQAvLmhFCKryxBZ
8SL4TzOIeVpFCFP6Dh+2t+ut9y0nCrqvprO6OHFxWfETmkIWWArPEn5BZMM06qiKGHhw0WY1Muyo
uwTzJK/DQkflCiZYI/WFhj/GFmWY3KOPEKQ2Ra0gw+UMCCKrbRTCyOK1pMEIINqMo/iMeKHN3WaJ
mFlsR1/Utq/YpsOAlbUQCyxVh6pwmT/mEu3AeNGKzvVXV2VS+lpHEPJHiTuIBJ5NuW3FJ3+JeVXT
krZlUy6I6GAQhhVVmh4nPiDa5JzZNCVnityCPQXXh4flldeHAF4kQ2zZMuvbS5VOS+VAALIlYUP6
kReqhghqSocIdLp0wTQ+ZZAfdABMAzK6yw+Y/ss7AxkXWaKKi2aBZMMOg9SOaaEKtU+gwmy7Jt9W
wqmVJXlXW3MpmVfQcj1Ej1V+GutiFVi3YZZiqSbhxi4l+QTxLLCs0ac0C8PCsnNynYtzXhwQ0Qxc
QWlZU5TYT91hQ9YwgEAOizH8odYlfzH+VmI8u0gOQkwun/MV1WciTBZjdVJWXkumELxLwsMMP3iT
8llhNVWqsrGWZqIRSbnKu8jKJNls4kK82ZVHwm0Vm6cq6Kvvq8EDCapmY8J5uBBn7cOMbEHsE8Sy
QJ4rrPGjDD5V42JX/lZjRHDw3YoRGpKy89wU3RYP/iQUP2WPHFyAqjEeZUeIeZZRP15qgRjitLOR
QJkwusxTK9V4+PsYArXmhgfhwwW3VMLrZHuVtbUSsNDwbJTRiWcWinXde6YmWxCq7hzabD1S6vwL
IIcRnxPIP3TlZIU/NXeJXotryw1JX+I7LsvFiFFm+25iVVB2QHVBRkAbUSPRQCzwufdVllCPREQ2
CJ627J+SYLaov9X+KDYQsDzWXDDQDkFmjuU5UMPOIoYcI1tEHWbCPwjBiQGllZWVlSEryFeXV2VA
hVk5xKLLDBm7qsxJnlX0mqpFK6utkTvxIQ4dl2QHILLCnb5WSD+4s+IVlCZ250lDAIVDABZZQmm+
kyChAlhQcioYeUUSYk0CARJKNaclFELlNIOqBf6n8S4wYbd1khOWAWAEiTRPy5KPGI8tBuahWdHY
C/thf2x9lZWVlWCFeVvZUi/ZVj/ZVJKcQA+9V5A3ss8Iobpo4X9kdAEn0N6Tfhn3LtoPCNy5q1Fk
gus0S8PA+6eJMnhLxJrqy8WIVK7q9U6rraXxKCHmSyYGlSoWsHKoVRMDUqqhhCiUMs+LTBh/dQ/h
4AWhREMsg+ZQdYq6L67ababK0jAiIvum0EyaV1f6HEghw2UfKEMPJNCs8a8PDoFmiWyHRJ/dUoFm
NkMMfKYckTyTJt1EebSwYf1ApgbBRRtQBFEqGBD3TchEiE/RZBSEeYrwsKgXjx/3I7Ik2XZOgFD7
TbhMuDD4hWyYfZNiQsei2ajQZv8AEyeCPqDnSEJHevrywpgqIxRUbmskFhyWaK6oFR6rNi07Jggj
jRCpnnXtpOgqKvJZlhNyTQ9UYjzKCojKMdwnTINSKKqggi8o2ovZN+UI9lErqFBtwNzU5ewVSfkq
9O6uvMIvZeFBSEX7pnoLqiaEsnJJXNbUCpoOm/0AJmY4VgE33WUL25rw8KkITlMLdei8HChMS8X8
Q0WN/EnN0IWusgtMKuggaHQCjUSJuAFdQwvysoqp+SJ6yiHUIoJli4pF+aYGsShHOKs3Q3HdFUTa
KIxn900P3T5v3TOQVeJ//EUXv1M6qqoFbQ02VJ5eAr6sN7dU1ZYV35leHDUJybXKyw0gk+YAD90M
KBvheLFXujCDshZiJeLFcpym56idcRUXurXBWUDohCOjIqI/pmF7ppBrxB0Ijy7JuiE21suy/bR7
yPUBCHMyonK6SugCvZUlZW0P1Rab/cTdOm029YbgqlmUUDuqIaWF1mNYl4cCeIt/yv09FX905+3V
CG//AAn+68OA0TqyDiiEPZF7BEzvMCTaDJ1BExZ6qF+VE3NMj9tDrPzEsOA8uaJdRn9ShneqEhqP
XR2Tq9Sj7r/vXZOVSTae/wBFDQ030OnCrr8SNeHAvExDU/dV+y6noneHExf/ANVckoACqMIsAiXR
iVl4kSzPVZOUnk3LQ51+y+UGFB0Ub1XsU3fRlR6GWVRgm1ZCd076Lz7zC7SuoR87qn0dQLxMVNvb
KkqptHiRjYH7rJAvGxTXl3WeMqlYlSOsSYB0wT/mTfmik3JP0TSfQ02bXA90aKs/dQjQ4Tc1S6qm
e6fRebPIOrpsqcphdUKeX/ay4ZdbW7ruQraX31dZ0V9EqKKwdMEZNvLStJlRPE4gXhYVAjjYvwFn
jtyCe0KywqnyUwHynTotYUTm8nKJM2Crpd9Y9pNZzIiTdNTp4fMrSbruKlUqqTDp+XRVYKkVP5Tx
Hd9lRPoZANO02lQam3NPTs0aYItdXRkOB6QdV4eGwhRxY/KEYiWh5BZ8U06dU0IYBdkwCdk6I5lP
J+iAV55jN5e6bWwW1CYfcKFFjzWWUXvuNoJ4aS2lTcXTEpnTpymtDyRrbRRFU1dtOVlnjVvsqCqL
wp0aStK06cOfQWhDrPiXQ5CdVHMb2ks0VIf5WQURjj2YAssPkFgvExWJ6dE/lhTs0KAAVRVMJMLC
TJyndRVVJ1m0202R/GYweuWFQYpA2oarCIs4V0VFF0VdzWVQFzC2YlSqqNLPIPcp7owvWKiJsjIp
xuxCAqgrZhWaMOVYBWE/+JDmuiqNFk6rwp9A6QjmmavVNzTk3l+mFdlFFvaTrReJjDZ/LDzKzR+b
kByWfEsskA2RyVPOnKEcdllZlnkXUSJkFlCI3D7n8JgcztlYET/lUIahWVlie6j9tV1ff7MSaJA0
+6hI77/MbrOyqmAbT1m/Gt1L8c0IWbFTWZZYFeWWGUWgbxhVZ8Wp5BZ8SsZ/9K2vMnJaFZMNORUp
4xRCjIBOnkIUBJ0TfgYYf8ihAPyQiFfh4ObOg/Qq6JRG/or7i6ABtXfCAIQQigUJZddAVJXTp024
pwbdEJHi3IYK2h1/iETzVNVd0wRjiH/uvGxPNyHREk7RWfG+yyQBk4/dZog5VkwTyeT6C3A4b/lq
veJQQiwWZPDVzeR9GZRYp9pAL9tIYydXTSvN9V+DBK5cS0IdeJjJgE5TBEM3utqKysqK8q6W3Lc+
icoxxeQWWY16BZ4jmj/hWW0rLtuSdxXdMoo65jRQ/dQh+SMRQHK8jrbcNwbaG5KCH7yEu83l2Tbu
k34DqmPFCGAJ4g8SZbIcp8WP4C2IVdU0tppuc3IJn2Qq0hCaBZsWnZWVtDcSSsoQ9ioYgKWQNleR
9FKA7oQiw0ck6dW0X3F/T6W6rZvzK2arbPwFRgn5o0KsdT67SsVSAqkC8gX9SNgssI9kTEQAP3WW
AFPleLrrfcdZW4Cqgidu/ReJjPDEbgWX9Og5dtyOKKpPOV+6zoRFWoqyo/2laWYpyF5U6cKzGd9f
vqbfW4ZhZDDhDlf1P/KFlhD9gtpW00VExnWEFB8P915SPleR/lUwoU3JOV3VWCZg6otmL7LNiRZB
3Rhw4Se7LNinLD0TAMNeXVZEm2muht0Jj/OG/wD3un3o3FFTQyadfLddkIR8pukwrOqFk5snRsnl
XkiZOFdMnTTaY0v6GwTDZHVNBUraLeyaEabI0R2gihN7TuuqpCVSEKhb2W1EmhTxU91yMXVZYAVm
j2j33gk8m4YGLymhTsiNDcaBocoAWT80U+gE3CqmsusrqidGjp1GWkTqfc09AZZ8RAQBhqqqqqMG
F908UhOsmVU5KaGWxC6zYxzntZPDh5R7JoKlZsQnKtngKybTfeDT4ONcWKJtENy29brwGZpFPLNz
KaQqrqsX3VwrprpuqumCjk2hk2h+POvxI1WyGlkJHDhO0U/PW2ZldZiqLKF4uK4g/lZYeXIIRxN2
Cy4UN/uVnx4m7BNCKBDdtuPdBV0PuX1OOSaPzhPptw3LUZwhkBCVVMGkKSfpPrJ/4VH+xW1SRUfd
RBHmjwDccOi6QhE8gjFEbWT6SjGUY4ptCEQaumM+6cgphaXlWSAUC/8AqYh+y8SMZIDV00EHybq7
aRvWTDRQqnAPPNDRNzVuAHBxRFdUQrd59FZ3V7pjFReYJqJ7o0DrLRP07oSJRJT9dFd0033VOCom
5oBRQ9UYTz1BeFD5QqBMBVZsanZMGddkV1VkHotmq8wCz4u2eioBBh9l4X4eBh2Xi421H0lRldV0
sh7bv2TaCmeRO5O5eErLiBUkPQ2k6ZGtUVfVEmRUXdZee4AGhuPD2nmNgn+Z5uSEQ6aYisTFKywi
qzGsfVZcMqlV+pPN8MLZdOWhWaOMHsSgBDlg6qnmTBV0PpA7bsxr2TDQd225+eEO8fQKJ5ko1YdU
0BoqmbaxCBUoQiQGinHvraVFlTdl2k35gjgx0TiXlKfKURzQHVHEjNVlghLJ8SgWXnIyYJ4imeHN
3KywAYhWf8TECbsFlw4FZVlaTo0RR3dZhE6GaR99026bjWkdHdMrhXV1lfRQK2p+isidT+kZinKD
Vk8s8PmCyZXCyxQ+JH/CYYYhCei2gCnr7JmJ90whotnmrzZZisrELNFs4fVWVIVbnOk30HdtI+yr
pKG6Lp9weLfckKibknkTEZvGV/TwyfhVwyJPDMFqJmcpiHTj04SaTTyQ/wB2L9lU10ugm6TZZ8eE
hCH8MChF+IizNyQALAdlQqqZME5TppEJkU/KTKszrGotvW9Ccbo+0mRVZ9Fmi/qFNhwCGTtPsgua
oE7NXU4KrTibOqyrvXkZYcPUqM8gdJlmZRe8mCaEQk9WWbEi2U2HC3fmVdVvofQ/XSDIyikeemqa
1OCPprgLuj1TKgZMA68qqrKmi68qZk5RipRZXyhENppFKibiGlU7olWkyY855j+WAok9U+hk7UV7
KJ0XOULKLKGFfpW2yoArBVV5tpBRDSzdCgV7hVmZ20ZdDI+3p7vO6dMuk26oQ81UkounNFVWor1l
RW0D+UM1gi5vJuqduSO5PDUpvemj2nEOsJUQi6rKUxkZCEDaWTrRAQh08ezKPF5CgKrVZsL7LJGK
KiruDKiMJWJ7IISomRlTREom66Cjuz6S+h9HZNaRqqB1ZUKpJ4qQoZBkEr/KqXV7o0AR9CGoaKSa
K3VCXZVKgj/V+y8QWik4TyAAcleLjFo4rBAE0Qy/KfkskNTFZQwATt8rLFUSDFxyKvWV5MZVkJVU
UHMHTFpJCiPRRe8/Zc0z7s8COEMKO6f7Jk86p1ZUTmqdkzMvLT+ZCEWVVX0Km+eCiqExRYuFdHA/
ELYjBhW0V1Ev9VjAeJF/bBTxGbcl/qI69NDpiHXWFVos8ETFZMakWhjqj/Vpin1TIssSIqL33o4W
vB54eSpdPloqq1dTXKFa9ZUnULmdFFSiqhRMKK6rwld82kbjZW3VMbqhTwR/dNiQkJwmf4VEVBBH
Z1H0BYJ0/KUMAQhA2RoBBk0UKP8AisprD/CFk0VYUxqFSqcJk6EgFBF1XxN1FoIRWIXVZh0VEU26
O8vO6vv21MhiQ/Zd17L3VZCQT9UKSvO+rqs1A6LxfZDqhF1qijwQ4ppdUzVldVK2grMtklFonDc0
UMQXBWfxRh4nN1TFhVQ4TLxW9tFiu66zpJis2EfhZYqFU/8A6uhCMJodGb/EoSMidARUYR0RHsid
2BvH31tFNy4KcCyIOiypJ5XrqeXRORdWqn5ol7rLBUYQYHrz/wCUWNBT1B0yurzEUVyhBQDqnBr0
lRc0ISU0KAayuwQq/wALr2TqivJmCurK08uJWBP5gs8FUQbq8o0ydFN00WQMiOqOgw9eKtxOWIAq
ih7qLMK6Ar00XVZMnl7yCeIrmqq6u5k/pdJ0V1Sfixh+iOY1UWeoMggeRVWIWyGRjiCywwhNmy+y
87/C2tFpWk0qypZUos0MssiDKEd0SvhGTpxIDRn9NvOmhwgjOs77gTL801xZNaWYIVsn3R3VRu3b
gqSdUULsI4gjFF9kO6ZlAURzhTGUNK3k+i07LyKzBbMqqiZbNQu6eFPaR95Qe+vL0kZnv6r2V02g
VVtdk6dUsrLqtuF/ZOKELqEVfjywvvgrSZMj0lB7qIcggFCOTp25KCLnZPyKGJRihoComErq0uV1
WMJia9gspjY96LZP2qrTzwfssuOFsrLFYrMgoaqEd5srIgCqrzRPVE/RHRMEyp901kdr0wUfSKyr
ENAisxXidUX6LMUMQclFhFMVXkoWXUydUsmTc1ZOSmB/dUj+yz48bPaBdVYJo4Qhli2DydHNGPui
+Itk0VnW1gsnwjRP+cKqqaKGIEJ8ypErsiy2ZbHVNiW7LMIn9WvuKUXXVWTf8S8zH3UWWJwuhTvO
ydt0+puNZXV9GblIwGsKhjuFmFijBFbung5rMWBXhw81CEAu6eKqvZM7nsmw8L5XRM5W1EvHxB/U
NgeSO08tn7oi6zuyz4WSJ/1LPFACOxWWKEghXT5lzVStrFH3XnVY02GXPsmhhif2X9uP7LyrzMvO
oWrVGndHDWaH6Fosy53lm7K82lRW7bhvRe+mlpE91ReHijND/CzDEQblzkSh7JlmZEtQclliLQdA
mstlbaYVK8fG/tw190wDBZicoTPR14OEAAOib8ousWHCph4exCeSINIgWITGsJCOLC0UB5EWRjZ4
T2XkX5oU8cURXQfdCGHDEPsoXgWf8mIgfyxLOEH5FYUQsiwUPvKkqW3nv6gU+4aH9l0CqrI/bVRH
pwI4t0+klF7T7zAUUfwguiI5KKGFNlK/qRDN0VAygh/NHZGGEUhAhCy/MRWVPz5Be9VDhw0xcSp7
LCgZqOUfxWGK/mXhRmLsuoVbqwTsrMF2UGH/AJlQnmoceHlQrCji88Kh6sydQ9kFCO8hEgE4Vdb+
gjeNuL6QvddXTSyyNV19VohD0lHNzfQIYL/whBCgAmdMSy/u1Rhw4yyepJXjY/m/xUf4qMXsg47m
f6YE58o2isKAjzROU4RHIhlmAIQ/yGl1BB/jI9VkQEoFRQe6Ontuapx6W6CI0CYRkAEfsnKpoJTJ
5U9RCeURl3k69k0IQcbRvMuUWJYyYBZovMv0hQwAL3kY/gKt4qlObxo4nRMBIiIOCnCexVtEcX6k
CjRRCRWHKHfNJl34kIaAOyifpoO4CfrrrIl0XEmFZ33tfSiEZPKgW1WTrxYucnWeP4RJKaEOnjVA
svJORdHtPKfJB+6EKy8xdP1TibLJJ18oxdl8pl7p5wp1FEimR3dJ04oFQlFRd053oT9NzRdl39F7
72m6cSAnZVKEI5qGDlCE5snNIYV0AsF25lNBD86PZRRdYpFP1qosaLlZAKFHQ+iLqyfvMHSYjqIe
Z3h3h3VZtqG5p0dNrGkSpVYfinYfaR8GCFm/KFmdM7LzetQHpVZeqc0ZN+RAIACdE/VRNdtFUyeb
aWQPZH2lChJt/XS3G14DLyWZt72TwrYorSpJzX1mPEbsFnJZZIaQhMjikdhNhcq0nRA8pP2TLDw+
pWUWXun7zHun0v1UUjqZASfe11P14J96dyImRMNee8pKizHov1KtFVX9BfUO+5G5AQozVXhwyA6q
GEdJnRQOEIEIYbgJ8SLN25KGFQmHogCGT6wok820DtwrSb0etExTw+XW2r3ThMzeyp6G3EAdV4cN
0YiU6HaZ1GJqhYp+JQFBuioqgJ0BpdXuZAp9ObgraGT9T6OJD2XbSDpvPppbiX3bcgnbg4cTLtZc
3/S7ppZuu5Kxj3lmHIqGq6lOyYaLoIqGWUoaWHF14um4btN6VTab6rKgR+/pPbggmFtEI3MSxPeR
BRgNv4TrZkdGY2hDyEhENJiO99903oL6wyPUJlk3bFBk6PrkMf5rGcIQ3JUUXeboQRGiFZHQ/OM6
CNIHB39MsinCCEKblue67eiX0NIdlTg4sE2j/lEScjclE9V8zdZ4eSyRSI0YcPSGTaT9BFdwivZP
peYQV1RVHHtuRIngnCzhOnQ030Q90O9ZlZDaNZofKm5oA86Ju8gE/Hun9HM2kYeu5dP6X7HdjdMv
jcNPDgQGjMECEyBUTWNZZ+QTJ1DFpbd2T6qam9IOkIyfWE3pRl86wN4G3bLCGnKvDPwnlBic4QyZ
CHmUyp1TdNBCzHh6aT6QE6EUm10uqj0wa33kHvqfSFB76s8KA5qgUeEfdMswTp03XetwFtB9EGga
An1ZXYraP76Qu/H20iQ3I3UG7+Fh++qqzDylXQiQxoVeyhCKdPN9xTS3JUVddfUSJBfOqkm0U9A+
dR1UOq24CbdH2WGraiDzRw4+Se/dHDPJEdU51PvaqmmyBivOiv6kNy06HL6B88U6pu4e2htGeEVW
QlUXOsiJugAm6bqirq2YU+IXTMsxTD1FtDbwKnrJ3leqOtkYgs4NQhiw3HKR0ZuQ3VpNaV5NCFmx
Kqll03r+glV00puL6G0OqcffirI72urqv5XULwYvLH/KLWkZnvppOgW1VbOl46BMGVf2TK+uyr6M
foFuAfdv03TIdlm/NJ5MoYempgE8dVRX0MOaeKGqdZYT8zFEdLxehNqPpg3NRxY9uHzLKfLFebLM
fyzoqoUVUwVTpYIPfqqI1pN2aHqmFkRDNzKnqnb0p+LCpwNdDKlkDzExDz3gijt0WzRMOSrLZBJW
bEr2Q8oZNBWdQ53lOfHt6rSTabFWVlZUhJVmTXVtVlVUGiyAOq+4urq6urqitK0mKoFZPFRtF52K
srK0u/Vc0QIUKLyutosmhr7LZhVVYraiH3WxFCvMFdVLy8wVFfTVUuFYqy8qsrFWKqF5VZeUqy8p
VlZWnZWXlKtKyqq+iW3VN7Zf/8QAKBAAAgICAgIBBAMBAQEAAAAAAAERITFBEFFhcYEgkaGxwdHw
4fEw/9oACAEBAAE/IZaV2XBqOI8lLBMHsNiSSbJvJgSKcDY8TzPgySfJoYos0KJvooaEfQ1DNCtx
xonhcaa+miTQmsuNCt9GhYEPnfLjviODT7Em9kXzMkiKLLnhy9iTyVJPFyTxLiJoWD5JJFJNElxJ
Li2N/VYkyQ2WKeyS5FJTK+5fEvBblUSxuyWSJs8CSSTJ5lq0+dSzJHkgjyfPEF9cJocaJomhcTHE
joJ+YHNWOeM4LLnJhYnWD4J8HwTDriSyCy4JZLExHPyfIx8bNjQqvo+TEWN44a474T+jfHZpmmZY
niSSeG752NQy6N/TN8Rvih8ac3XDXC+jSuGPAhcOJJyTROSWWTxJNfTo1xRXMk8TBPCSOCEPsRoW
xDdQfAlZokkybN8pLJ/+ExgnlZI+jU/TclJFcIhSRz5KEiBIa6FJnPEEdEIwsFzxNZMPPGBG+GOC
IfFj+hj8GvokmuXk8898LI+NGzYuCIn/AONmV9v6mb+rRsahI+SeGhEOCBjaDazy/ofRo19Xf064
1H1NQO39T3wwuMCzPDabpRw54eT+XLRhGeIGqII5+DJBBg0YfML24kS7ZHLIevpnxJBCM8KyCCKG
RD4giiMkP78wjYzDENcNwVMIsN5ZU19GjA/J4MfTBAk2SbMmudmjZsijQ80ag0/XCyjz/wDJ/Rs1
9WR8JWOxIjhmCOhnR1x3zon6Xw8DwTLqybQ0uy4LsieuWP60t64giiG+GiOPas0Q2hqGdcQuzXD4
cDwjR0LHLaMkVo3koYs8vlDLVk+ON8vleR3c/QuEjCiMi7CL6Vw+HjmEPhMvZPkng3HLxylNEGXg
Yscp2I88YNjprhjyzY1xvB/DiBxJQiLII5T5f0NR9CyMWRi4jhwbfGjQzQuGuXjneB5NcO2QbjhB
KUTKG6QyPW34HQpcTX074gRhC51xoSo+EyaHEDHysDyLjZAxY4ToZoSlEWPi/o8GPoQ28vJuR8xy
/o2IsjRJI+I+vR88a42PhjfXDELJkaLuuCcOU8QRQlw6OuNEYLNEWNGxY9P5FXEimY7Fw++Fzrho
ddRwxctzI5X0IWWe+RUzszwaH45YsMYsMnh44Q39G+ZgXbHLwjxsiUyExOcivOh5N2yK/wDnl9O+
HxNGxkcIWOIGrjh4+hESRRBHkr6kh3/9N8QQMeRKxxBmO+F9BxwRAlXDNkobIIsffZt9ClkTgYrc
H8lkjs0QtIpZ4cQJxQU35EvxxEkHQsGMnscTIslejDgY9MeQ4NL6oGj+SCKIsZ10M8nkUnAsGuEr
LMxY42fnl8d8eCDHM/RIhdi1fyETJNwgpYaGwbtR2J+B1ogTiRlgnQ2E/rXC4dFE8bEUF3wkfOhY
NZN8aHxs0jyZLgTMaIL4gggSZNY+iaE+GSZEpNkD5Yldm+PQ688lk2SpZN76Nc4QTcfTo8j1kqHB
lw+SSmxKEQMNMXe0J6TJUEbHoaooyZNGGN8Y2N38Cs69GA8GeZseF652QbHkR548GoGRME0ZXMmk
YRUWLIxHoPP/AMW+H9WxM8EC++swr6Eo2jswUM22JxuHArcZGWECD6HV94kULAmJ/QsPoYuieJob
k7E5yOONc6Eta4V1xvhdjg0LJH0rJUZ5TaG5yvpS7HhFll8RlmeEN8uS2DR88QQJWVxbIZZkEUPm
RXEZ6F5JeiSW9kcb41y35NmvR5XDyLjZriWlXrhEcbHTHRQt+uYEp4xfDt89DfXfHsWSCUctEQiu
FXuZEuXxvh/ROh9fRDI4Skc8YiRIYh17LMwvIpbDSq5I5qDyNiwbJv6tiNm+NcMw451z0dkGuDy+
Fw3giC4TNE8WwoQom2ShioJQ3QvqmzYkROBIcI1wyWSa4mzI3wxOEeiPIlxP0EaNkEtGBqO1zoRH
goNiErGqyJuOdOkefp0Q+ZG7+iNMjiYJ7GiD0bZKLIdCOMCkniJdED9kDGL6N8b41xEbN865lCZ1
x0JSUhieBy2B2QQdpIohLiOhYOK69jV+BwYhmkNGyeJJU+5E/q1xv6mdGoEPHEEU8kiQzlwYE+Eu
0GfRl6Ig0btHwWKS+WY42IR5Hw1QyKmR9DiOIzYqNjGZqBxCfEk5XY2b4iccNuE+GvwVBEmjYic2
bsm+FkYnfEs1HFtFty3wxs0MyGPXGmaH+z9kj4S+xvhiJi9jUCxxElI2YEaPfO/o6Mj/AOfomKAu
kJ2OMCVj4kNV0IupGizMiKI74QUIeTUnU/gRfHCRBrh39il9ijPERXO+cv6qcyxDGaFhjwYTFcmv
gTEjmRygryQbhjyMJsnxw1jhqMohtwyS2Q4Mc2sECyOjpgtrhkDyYkPow4WeXEceIKhET4KTuSth
xOSDLOxuFJ/cURgg8MTOY1Y1NM19EwiZ0Xboaayb4VjMIas1xCrohORFCRXOlRuDTGRSesGjb3x0
PB5+m+hM/cwvB2eeVuzD+DJv/wCE/RrP1vnZmkJlmzwEzwhFZmjZompMQhMdlzghJegkPHEQKhl5
EyIP5EkgG9oIP4EWfsys2TYmI2b5dDvjAhDEQbHiBfuPY7+RjQ8BZ7Hm1xsr2SI2QxiLhn2EillS
Vomckj8C8npGyKTgxI0liII8kDUaIcSRsxDsSTeBYNlDkgspaUiyh6Ga4eeXSNlyTw0xD4b8cLBG
+G3NCYmRuhOBdJZIlFS2i0jh8OfmgeRcG/h8aNln5CKgk1zKG7FJnj3xiPI/3yjyP6F9b419KyJt
jxCJIfcRVdDYux2sUfBVkTSiSXY7Ed4GZ+hUUpT2UmxXhGUEDxkzo0agXgxH0FbQ+PLZEiQvpZIs
uURQl3gS4Zo2xuvsysEC48CGnIlDQaEqyfYSQ5K7G0nxD4knBEvzx++GJ4e+H44ikzfhuWUvxwnT
mbKJ+aE7kzZPPjjaPDNmHRFjQ8C8PiKI4Kn4PAniDWbIGqyTmxJCg29CbSbWkaWeBjyP9iD+D416
fTGSL41xsiiqk4RFi88bLw/vxH1pX7FzrnQxcPiSTIa6KHv54PECX4M+iIsnJDFUZQyuB7pCXQlE
xbtDZ1ClvORuPks2JECJRR8DUDVTx54VcHxvh6414njHCxxHChk7PgiH6HO+dMattiMomCoJj2fJ
c5JfRFDSGktHhCKSJJaJREi7JG9E8YDwRC98VVWO5E6aEaN8LI3fNTZ8fSzZ5NiRFwlxtDcdibpA
6K52KXwh5IpceSJU14MStEOHtEjNm3viiTwhfQn+o4iTXEzZrhQYqfAiK4Zv/wCDxxF8aI8/T55h
vR0hIWSDBYxKWODyLfodoQZIY7LojYPDJYSJ39yCbKFlMsynLPBKlDrAqFA4PexhD4GrIELhD+jJ
U2dEx9OhGWXL7Y8/H1W3wuJobNoMOEjR345gRBHC4ST4EiKQ1oSKjcjrhEcohcLi5LN9fUsWZGuX
5ErnA3xoaUUQ2MT2OZ3w8k9kO4UwNNvnf0PBkRr6sCFx44wMB274WH7O1w40b5fKND+t8Tw13AkR
BiJNcbBqqccBLMTTJVKxs0c9IvSac+hIZE2oyZfBNyOY/IkyeyOiZdGEtPgaVGowiVTHgeTY8wJE
cIeBIgaoShEDwjRH5FqcE8rvhOBu+EzZ15F0ODcCLnBZBHJDSzsOLb7Fx8GCRwfwXA+Sng1DM8Wm
eiuGxsm+JwiJZrJEyLJN4419CRIrLFg0MsjsZrjYht6LgyLDniRr4Z58n2GVD+jviMzfDy+ViY3x
o2dCXGhbDmyEsDsgshkKbfCLg1ykbFh+uJcG+XnljyPuQoklS6KBLxg0MchqaDgGEXJOxrYQEWpt
PqCYpG53TwIJQvEFgkNUySTExNrIwqIKrhIFb54SK3OiUMaaNzNjTHQ0TxoRoWOZrjSI40IZs8kk
qRswNfQ7wNz6KBtsh2MsgSPbJonhuxGHGTY8j5fjhK+ZmS3BL+/O54gXGEeeD7JcjFt9cEjRQlst
ZYojBN0NmESxyyxR2+/G+ZJMoyWJk8pVLGb4g1zJg2PLiHxpysPh64xRk7vifH0Qaia+qiIkgZJJ
IzfDwJSxkpQWJi0S2IWWS5gTXsNL9CJHAiklqiB08iUtqCnyKVIo7gXkjflOSaS1SlRQOx3BYq7i
K6FrspwOaSV4gRVY2ySZr7gZArjuBJFkLobljQvBNSVTF6I+QpGkJ9sbixLhDwVxsePJo1zPDVcI
g/IfLPAlLhcLnAc6JXXKnD6lzEF6Z39Ovp1zsMSuskO0V2LhI08Kk8I4klDF6FTkiuYbJWJxiDyQ
5MIy+HnwOsdD2xZ+hfZDIIs0l0+IqeKI/XKa2TV8IxpMVDwaI+hDx9SGNngf0eRCUsVcFkzROpI0
EzGjRnI8LDESTbLs8UmyFPrwKk1+zwdG2/JArTFOW0JymNtp2RpQoVv+x13BuaLVrBalUf8ARN8f
FiLmSY4NGrIJGKMkqehJXI54V+hCdsTT7CNmXlDrMPUGXIkLzxP0eRrglnleSb+rZ5MiQjh+hmCe
xCz6HkeBY4x8o2eOEMhkfT55gfEFl8oWRDfQoYhCHB8EJIpXLWiBKx4IIFglxGuFoZTdKDT7LOuN
m+JFkVIqTXK4tvhWafM6+lsW7HKWJ1b5SK6SNDn6c/STjKMuXDV/RGIYnjaIl1kmVLdmKMiieiAV
kMmzQk4JvZOIXVj5Fq5KC0rYpZfdMizYo2iYkIWRJhnyZZs/x/AtbbeXdfYRqaXGZr+S0gyppBDl
fkxoS1eGSuMiUR9jsEkwjpkSJdrFw/o2XZoeFc98aN8eRfRFmB4r0fJgcWuIriBLjfL58vjXOh8I
04kYcmuY4yikTB88quGmX5J5RFcTZNCXDEM3SjlE/sk+BzIivah98YkdcMeRrlDyLiDoiKIhr2OI
K4c1JvhnmSo5SuOW4JPjQeJIGPHG+ZlmlIpxCb8iTm3oiFkLbYkuShJDcORNs3xRjoOhmAtiCgrj
/wAEtyna5IiFy0TWtGxYHO9CpFbKOyCiPzbCccnr8DGjt5RJilNY4A3mSxi8xKGwrzROexMpHgU1
Qos2qHjEC+g88tf7s2ZXCfYzHGv/AIzge0JTHoaP2LjZo9G+F9XXKakqOI4kkbJNcqB/IWeW1H88
eBZf0650SLEMrmOVdjpjK144R0vJ8iQlN9iyj3wdR7F+zL9mqK+4gjhQoiDspygSrBSnfG+WN+iD
Q8mDsalYLblkCasY3kXnhYsrXGHDV83AhEwhNOph6IElfIc3UfajaQxMUpoO5pQKRTUYF4+QRIVS
qfIxTAuxLJELhYKYYWYEXb+4suo/IitqPgtm5M7/AIKucvsgin/QksXo2EN7+/BXAtgVJNH4KomS
H7HigmbFDwaELA8CGhhKkZoQuyzf/wAMnnjwXRo8iccaN/R4+h0b5QhmvoviS5GvM/Q1J45mROk3
ZSW5qfpRN3YsjVCpqPzniefYeSGayOF7Mq0WyBI1HCmEhRMDc/eScG36FEEJ3YrKMbG2NJYE88Ub
KE7E/AjojBHsNa4s6FBMKD5yfo9FVMmvpPo0LA+cwSN8ZDJKB8BLcsV4IhHHayL5F0PmHEI0SIWJ
+4i0pQWESyZIWSTPBHoZx58jZwnUjWt40LaTkfnMi1NAkScp+DBiMs3sjeqNNDPgoMvl8YLMCHge
788Zka8WJ6k+B48iF9D4iRmIHhcdDZHE8pEn9cSa52b+j9HgxxMjIh8TxNj+hcwJEUbvnoUpyJUb
wJQZaRdp3wjf0NWKS2640zRqxZ8nxwzIkxRoejZn4OoWhSMYxgysREL4Gtu8HS1JsvMiYhApHGrM
kiEx4IsjlPyLN+zZtcPB6FzsySLbpCVxV2TX72zI8cRRvl4RHES/oXNARt+h1hXDPdCpLknoMSYJ
jnscnbjKi+L0H/gFWh0u1Cp5cwI8pYNpikonyQNpfCLnV0ZYU3NinXJjmkn2FuDpyPEEGySxM2Gv
9BYJSwY0hqGfmxa4RHGxmeHzMNiplcvnXG/pmo5W44wk1BPDwYJMvoWRiUi+mTY3y65y/oZFifDY
kIoThyTzrIz5FFlxoU8KyuzJFPIvIjeiIoqlBNn8kGD8swNXkXwRuxm6Lbg2aIybXLyWPGRZEKxk
YHwQbRxsQMSX/mL/AHfgkUtuYsULzxJsVfRHwPPCOhCyPIhDexmMsavHc/0QFYhLvMjhsOTbAR2M
xIxrA+awJ0tsnrsiEJL7lMjGRHcjguElljF3+x60qZEdg1nLG0kuj0HYywfkMusiIIGiBxtgtUWL
BoWxM8LIiRsnjf0xKHb4VoQ+FxNcrjI11f0JfW+FUZRK30bq+Vb4XEk8RyxLY1g2VsgOCeEPJFC4
jnXKQzR3JoWQLhi50HkKhqjfyehK3bLn0abx/IlXeCm66HX2N2bOkiZEyPwFV90RZrjRNDdcF2FV
Dxwe0TkvjR4ErYxRDs52GM2PoZviu8nRRHEj4zePX0LBNpWZQTbNKr7mKVU5/AikSN92fJi+MkZ/
kapDlUIZWv2QqoltR6NwiG56ErFBOqUiCoLpDN0gCUW4l2fIdJafUC8oKSyZJGSRsicHROwXkQPs
cyyPxBpyY3CNQqIGdlxJhwxCN8wPhoQqGx6vmq53wzf0Pl44kTvjX/wQ+PfCxwzfCl/HEImxj4WZ
EP6NcaI4XCGrKmxcMVcFZ/bPkm/GpJ8i/BP9Hj4Oi/2Iop3/AMMSuqHmF0QeSOhD9BKfAu/JkfcX
xJqiEQiowRlkw7HKZ19yJ/BN/AxssIHSwxvHGFxCTzJHEmzXLsiyIX0i+4TkSGlKaTySCXPUalkf
uJfYC1kYssBEbH5FSl9xI9SWkJWaFUfBB7JuljGEpEWkGt5YPom1QlP/AMBWaRqisk6IKLhQ5n8M
cgZdk8RJ2J+bHytGG2xNSPKvHGhPsyb5gjjfGjJsqRI4WOZoX1LPG/oRIjfM/RUT9akuNca4lo3X
N/ShS39JGuJEfHGXNEiwRSYuhYezXgzjlbN/kjRgn5Z+kDDOB5Mr2KsNEoTqB2ncjP5OJ/IhkcfO
C2jI8P8A3ZN+DDMmA6ZHiltk8mGVy+d8Mx9T0LzX++xmTyK27RkJYCujN1JPY18cLGXkPkaiScK/
3wPJaYtkyw8iDShASGfaDf8AkLMmbvgJej2LmS/AmU1Yjc7nWB+WMkJjdMrZgNwu4wLdH44n7hsc
4YkOeibeyeCHsmoIpm4EuNf/AC8iwISjHhGKMXw/o1xrjfHwMXG+K4avn4+hxwt/XBgb6QpInmBV
lSJx7+hmUjRo39GXCQ22uEOIXRlZ14Q0NXk3BEsT8iYtkJ01h4Lae7Isainx56JjhOOH70PPiGK/
sf8AphHvjUnY/wCRu4KgasaccEDxOPuSDbl9kD4uByso0ZfCyP6EDRBBM4Nsig2JR+fAnqNVFeF2
8My3yJi0n2STKMvuZIGpFD0PNCCfFZ7Mlv5Hc3OfAijD8MkOLFTaKkZksLsdhP2KsQI3khMCd79i
XyMY2ZU5QrETfwPsiyOK2R9UnkRJOiBKOILm8z9Gx/RHEc7IsYvPO6xzFkEczxJr6pNVwnGOIriK
JND51wzHC5yLPKEaVjZNZspyYnipyUoKYZeD5LMixjFHosrZBVWKII7F54WWx9eCWqGuyuGRUENu
NkqZ7KJhianscU25RljWpfzIlmhkfD4bnlWxIeeEhulgknjsPD9iTExRoXYlmRQdDkrlrYpFqUQe
JEkO+Z6G9GXDE7xwjLVE7YTpMacCVNPPkqhLCO2kvHEFxWZIpJ0qL+loiRdjanFZKMhOeFj/AO8I
WjcHqiEaPfC698v6Hxnnd8eCOV9CfEEbfEnccfP02fA/IscMglquWhz1wyfBD2a+hNtRaWIS4Ygi
xBKSxFNCUQJtjlZEeCJYovamJ0QJQBPVSlhuo+RtqKH2IWHQ5jJDcp+x4ceh1NyeiDJPirxIg7oc
JK0MJK0klWedobxBsQbOiGGBnoPO2RjGFfSuUVFwQFkdLhZkZs0+CyngdKRZMwYLHLtsaKaiMKwP
Y9mTJHyJi45iUJGiZbkVVjkiVsVeWOFAQg5omapuUKOYY9g8fJEtCOxZFgXn6tG+XxDwEUa+hqzf
CyuXzI8GvIk5NcQRXCeuWmuHd/R519M/WjQjZs0MuVntfR8Cx9DMBUS44nhEeBIiWOEsUzWxp4TE
nghvCk2JUqdlhI2aUar+RMqap0hj7NmbCi0Tv2RY1TP6ETQ/mf7B1LehkTYjZRpFD/csxJjUG5+e
4WBOSVJYXRhpiLHKFW0kgSLNfI2IkNbZOxNizhCUPgeZ5MiTQyDHGuNjFJZ/MWR4M2bGtmxdGBMp
PQdsaE5RMY01MWyRLOGYh5fBibHQYbyPyRkhwTpbggoJUS17MzKSxBNvFqYQWjgf+kRsbsdAshEK
9h5sbl1hIy5s+EutDt+/o1w2JZHxZ5NEECtryPOPZFcPPDob5nQ8fS2bl2TxskbH9DNcxx8jfEm4
NfTvmeXkjhEbKqPzw+XgwF0ZUoSUPHGRrgscMWXJ5PAgsWLaW84HkSmKEN6B6vTXqB2Tk60NOfPm
ieSvYpuGy2OZGGK82LYuxeyHljbkTIQq0M+x+RmXc2xXVV+RMzPg+mSnTqdbGy2OGWgMfDzOMF9l
10K3w2dRruSGhJtxFm4pG0IjbHG+JumeTXCZkQ+EHhCYoezBsm2NrJTUxI2iG8FzZFBifTskFx8i
QjuTIz4bG4Q8jRWx2pgubshrBDeVJUalByvApqW4rEr4GNj4joe3VrRO15QSIETImWM5giEvJPY8
cU4kniaJ4i+LMEPp8u0RRSmUduMk2JjGSk1PEW6OBZ8LmZK+lsy4wa4X0P6GX9GuEuWRxoURehi2
a5sYHxajpjya4iaQo2ZiIk2NjVE0RTIxpcF+ylQanccwUGHKqHse+46dsSkMn2i0Sv2xCqaeGMdf
CTK1dMVw2w6NCufuSEqZP2/0EbJbsdJUH5FDE2ROUxqqLhI0jqxTM6FLZWB2j8lQPI/0iu0LalGr
gZgkRJZHfCayySTX0rhGjafgxsYQIbMjGmJvslJ3G2BONJRqCGEOJ+5CzyKhEPQqBw0SMyG4b4m6
GqNksS2jorG+xxIzumqDUaRxBQ0NlaFCmI5b2W+QIfI0v1gkzMDpI2LsRsZ7QlZBHDXEWzZFlL6J
NEk2a5fGyXETkX0a+tWnvnx2Li4+hqh8a+jfPgxeuGKm0mhDyagvH0S2kppY4diFcRY4lxjUjtjV
T9DAjoVTdEqSgQL6GApyuEzI5YKHRFNU/IxIjJq26JtB0ksYQiOLaebM5IoasrIMoGJUyrwPG7ay
N3UNOvZKVkcL/eSztkTJrsdOciEyQtgJddkEG70aEBzgHBpNtf78jTNfYUgsvfke92yNpkca+h8R
wjRBRwIngorREcuwuENDS4JS4AqjUSyaGrlkLo4EzNukRNmWj+2J5U5IRqS8iAVT4CxXt5cp9jWZ
CvoaWR1nlmEPI+kXti7Z4GcBC4HxvnXLV2VGfjib/wDjIuZGYNmuVvh55mho8+eGbk2bgXXOxv6k
bNGjDrhZsw/4Cc86fFp8TUIwQLBjDMk2WjCwQO/ofQ2w2bkkYiwyJWtt9sa1hlX84RMmriMk+2JN
rsyV+tNEptmWRp3I/vD1Gw9yRqQ7HoNNu3HsSr8oSJ+RBQEXhIznTZFSeDPtGzQIRpjdhIhJEltJ
3MDtQkVJCJ4XohQxqMiIf0Y5k64adHQwOxHYXKCqWPdIIVJBbqCwmTJ4Gh1Y2i4HLk3OWNWhR7Mc
zFEt4FVCx8jrts2CTYsJEySaMCkrliU3JizxywMGW+VxMJ+eEflG3XF8LH/xZoRodviKffKyTvH0
XDiKNXxvmSc8PlfVNfQ18VnhuWoyiySeM8b522NL+nYlZEB44caLnyUJ/KSJdrTH6LoL22v0MTJf
M6MrgO9seIRka8IxOjApK2D3a2Ex3jaKDZIl/tCpO2b+41hdDZo2aOwNDT0NtRMSzj2N3CzCnYiY
8jGTWKmiowQtkw+DVkPZsgjmY1w8oWDJ/ShKMcaGQmIWly4MQG7ZGrmuIz0/gmS4ZQczkjEMTtQR
rI2SmT7qLoTsLq0M4i3hF1b9SPtAdCXcjLIlt7F4QqXHNyMWB3xciEwieH9DFg2TjpG1MGUWpNcY
wzy+MfU/o2T+fopvo3zNF5fMGjX06Zs6NmvrXERkxjJZ2RQmUevC4f0SaNkrX0vjfCeNEhHrbHtf
4KG0jFw30Nti1EkSSqJOx3l9x1IS9ImHJrA4u6EkmycRldCwmTXgkqcZMSVmDkbeMkHTJR/I5UOX
yiKy66N5lFOv9EsZkedEUIR4EJK3YoIRsuSnBDWVxkkN5T3wVjYqhk72VcmTZuENzXm9iYkNkRkX
HkFARWZGJdCGcCfYi1KQX2FXSHtrA2KMe0QiXniYt0HDhpM0SrkJDPBwLlKWJcMjmBr6K+jXCHxr
jzx4gXDonhsWHMFcS065Sll8mEaJJr6F54lUi+IoeXxvlrlcyNDIJm1to2I2a5g3w64qeEL6MumJ
CLHSXEwS4iJwJ3LbY08XQUVJIpsQ4KU6mDLaofQaE2bypTS9l4J92pEhae57JwX9GCwhbRJmdEa1
UmfqRqRJARvb8i8LSJbxkiysYrDLVi2qxCILk0InD7l2Tbb4ZGryGpR4fkQlDv2khFx+CENk0Xol
zPtHxhvphpCLlOCO7EunB5SLFkllDd4PyN+B5MDJYTbE8WEOikKVBbFtwSUBTQsZHl7ZuxWhBOmz
QbErDlijEHwOJJCKToO/AaEwNxqcmWQQJEVAlxBrhcTwpjhEkmjXzws86jjx9BTY12Unw3kgfMcK
x8NDHnhriZNY4mvon6n9C48QaXCNy1YuNnoe+N/BlSZGs8nZo0WOlBviIQ0smj7h5HgTWPmykePy
dFFdnsLJgJ5QMpdIb5Is+4TklGVRGRu30MHCsZmlWQOMv2KWqRUvqz8rIvEQSJ2zHaJczcQZWQif
5hpKghEu2Q6Z0XIy2LsGQdYurFmViaFpfnE9Y3oSj56xKmDjyGhEvwNoYfkbhv1BY0faFKvkBM9p
Pcjzn8RDUERofWSXXA5BiS3Y+oauiKCZsUjB0vApEe41Siwk+5lmCF2yEfIyNliA3MXKYk5Owxui
q0N6wKmBUrEedoZzPYlyudC4f/wkdtChDP7NFy1wsMrieMl7LEil/wDBj+pseWP6I43/APB5H6Eq
IJpGyHl/RrjZ5R7NfwLPCMPA04WB2+xDpjxxj2TQ3LQ9MZmWXLKk1TGr+F+hmRZglmMBEJbRKSjK
MCZUjay2yMlhIaXO/I5PbeBDjEhS2HRKMIa9tO1OC3adMU37CUC9F4LUM5djZzjQWTeglFNdLiJy
rQ1+AuhlEX7F3PwGL9HlE9ofwJ+fhErweidynTyb/wCIzfEMSyp9qR/t9DQQMwk2NawQ6ISWRhKR
VRUjTRwmkNw+CBukSDgjiWUETZECUoWSOLSjDMnwgQU4JvfA8O4RsXKq+EaII4f0QQRxA0y79cRy
yRX+RP0Qe/pY/XOsCz8EcMiiBD+uDfGvpUcZIh3yxeB8viBOzDjYiB0XDY1djKr/AEnguV/JBHE6
4NY9ET+RTmK6MF6f9nkUJlniUX6Gyp3oWq20OlI0QNbBu8C+0cLiEu0s0xxWbXf2M/nv/eCrwhqA
kQiFA6XwPt8mpdtkIg1EyJMkfJJCcHlDK++Qn4F6cGAZehqn8w5cr7kMSyXs8AfVE0QCVaAkUpq8
HQ+4upjz59DRlENEhJxZhpr0JI/sFaAbgSs18ExrMx9AtX/BPlgZGyD7EaEvZRRohYiSIvwbR5kS
jbz0TkNQIwjLIg+OYviSeXwuXj6Jo3xsvjXoWRYfGjfDERP0Z1zBHEEHxzoYiZRJonl98wbLyhC4
TSk9m+HVCGoWSeGZ4RlNiNcQRzs1ZNCdSYSPT4HnpE5tBvyLNduJMI+g8OmPdiViO5D8jRAGQse1
4jOvI1pzMJWtjc5G/wAlK6yNTivQhgU78/6hMEz5Y6iSffkaW9y+xJuxZJ5C11CWgbTfGMc4E+OJ
sk4JCmRS+xVWiBFKj9ox/ZCUn43IrHWUxFf+lB5vBpYtpQzKC+yWCfQknDJhmSJwgvYmiWmRLMJP
CIoK2HhFpAqJaRGydTZ5HkY0hELYh1EojVXQ11IZQrJ2QZkfUyhDmx5bwIRCETTSGc1hyh8T2rJW
iROHKPRokaRJtNTjhZHifqWTXEk/WsP/AOSOd8uSJKEvoRNceDwa+jY6dfSsFD58miIqTfM19LML
hYkuGKzNcshk8TUE0SHJKCJkSlv1x7MQ8l1PHAm37OkJpwhQJTGV+Bsdn0Kh0bMgzZ9jn0LoM0id
DJT2QttkYhvKyIVK3Y85LpgoTIB8e+h8r4oW3R023AshHwwTglfQylDKGST+R3KvkUT90K6YSv5A
qcBePRKJIZKUr00zFm6YvfPImzPliYKQmVfAwnhVD7R74WgCEISxCHIQJ6JfSA9jfXPAQn5GhEDG
tyWTi7RkMIZnRM5oJVi8lsnvgzyRbUo9yehoWRJPQpDWrNXgnowiZUfVjiSfp3xsx++Fh8TFGiuF
9W2Z+iREV4V9dQJ/Rv6M/YgYhXuPPGWJJ0NEd/HEGTZ2RkRh2SqdGGTkQkoQ+HzhJJy0EjkWT5G6
Jcjujej4G4IKesDxPzkekJKTJMnsjbSSNrzDbIWAuiSR29IlYz5CS9UY2WN2X2M5l8mXQyoUKyAi
zNOkT5PwlihNx5Qvwfj9CVY/AisoSRdyF0X5/wCDWKIaf8CW8GJ7nnoRHmPeUO5p1hEcVBCsQ1NE
WzNj/JOC7IctjAVFqEUhlwLA8Z40xJQTxJSZJSLsiCuxo2RbFlTMpJkkmV9NEktbGwi7GLWGpE4T
E4+sW5DVSPmyTyQXxrmuEafGRr/5PxXGSY4SnhFdkjzyhuxm+FAkq64k8GV5F+xYkeRWx1jjRXE+
DY4TJKQxCxRJM1zJIxjh8SCUKypkQ2hUVcWQoTFwgqM1W2iBWhdtjHJXX5gj2WrgntEjligcoP2O
SXjhui+iHI0XcjGoSwSOhMkpDksiaWEwRIqp670E2vVYQoIrpC+pELCQjAlBCPkUOh4bWPgytz8G
zg10zCIXwJlQktmxa6EaCGh3JNsPRKh+AktPWCCpNBQWGPDYJ1yNhogZWkW+Rj2ZsiDPBPRQItYk
S8ZJklkNDZEVJEjUGeECQc9sjslJE2T6ElbgPVoTj4wzzC145klwSJqSSXjhOn6FgTxyTh4+hNrH
0pjDclRM3xrieXfCRvjRsfCUwiCCmi12YExbMwzBtYnsniTZUi4SkwNis9CIQ0W/k7EOLeRUx+Wd
GyCjK/4Vn+SpGG4mcIUixGBeSc+tig5xOCWvJAbcyoy/3RPTKfVjXSRJLJ9xjKYESVYvCEnQtoSY
G5ER7EolYVlM+mWZ8mQ7gUAniQRy9O7FUlWFAhX6IUDKKMJqDdEr3Q3KkyyMpiB4M5slHsbcsnHh
ETbHGsmNODwbhCywI7zI81B4hGdGNiaVhQuCG0KjYeFwVFhS0mWLMiCCBHCy+GyJoKKGiCboa00Y
cEiE2RKdoU9ifs9EQm1wzo+GjCyB0Wb4WlTJClrYjZl6JHX3I6n9xEMfRh40ZXuuLmFkvmedLntG
eZ5gjiONjdQySbHYs8YZhcRWfgtUST9MXMUNevuJXr7kQplEjulJqOFeSA/UhFqKBcMOR5ETLsZQ
e/SktuGYYsTIaq3T0RI1SccTsJl7pPRNVJ1Ox0YG3OUQHtJE6T9YMZ/sj173IhvZEqWJCR4yfKIS
l4ENaOyOBJCJEp/d42yA6VQJalREUSxmQkXDuPAjQs8SUCCZ1slbUvOhOaUGidWYOHolWShpMTjw
4frhedMYvASl6gy8oNEWZmhTJsVVZ+SSRkU5kplaPyILssqMh4GnhA5gCWGR5D3MMbeYQlA/JoQ0
MzKeSo2siUoTUx+2xwS9mXJLKBL0Ia/CQkl9IayZQS+hL0QG1lsyIsTO4ITKk9SiUzVErcKCDPcq
8kMeSDQ3Lnvj4H9bZpr6N8UV8/TNqRXxFcVHGeN19EkwsEKJZMDJME8uBIjl+tcR9xGRKuJ4i+bU
0Spkt0ESVoVI26YIPlsPUTQsKNQs/wAkjwl5Mux57ocwYMIF9Cq4LOqGlitngMoHNYjgpi/gY08z
114E0RhK9ZHRDbeIFZKwnoUi/ASSr4QjZfyJUmyaXuKJucwQWY3Sdwjs0TJOF4G8yUgbAxqkIZIT
y5J50KlRBRTQrisqxywJgcQRla4W1AQ0sDSo2NNp8HlhDVlJJ8jxZAVIZTAxumSKUjgzw8GAhYfX
BniEIxsUn0jAb00XcCQ0hZfA6szITY5KU7EuljzQJBvJEKJZkKGJCHgauoHFKsk5jAhsUUSxw0yE
I6IMsuhi2PlQNcNKa+pKzKyhDI4jifoSN8ZGSaIqeN8rhh0yzLIY1KVClDRBEIip4/YQxpt/C4a4
mDRXMwVFkCYiJkcmbaB7S6sYigpHmNrJhFUfejLLlqHpDevvR3KJbDqWyXOI8lFFmAS+zY6h0G/M
UQkNvcDla/YXEIYPIzefuQXkSeSkga85BDH4INzAqwrJSoauHye+hxj4HlYHPyNDZyVlkQINqG2S
+hvfFO80LWBDBgYqMKx2i9hFkDGlKNAeGNBlEG1QZGloe+nw4Eb2NoJts+DQ4DcuJookklscYEPp
bI5JXZI9lQNTUVTkR7KRmK0hqkhVkLGCmXoalSSbLZHkghtuuPIJ0+xeJXgttEoicPBKa0Trhmz0
H4i6yT0yjyTjSrXBOx6OjH0UIdEk8Oyagk/nlxMIcrxxr/5zJjlKckcKJsknob6PGeJ8k8JFsQ9M
yMocdj1wvOCbnxZ+x975MVohbCnNnRdyy+wpTwoLUlvPyRLzA9jNLoe+8PgknxYkYNZgUmVIa20Z
W2IZH3wWypayh7ZK0aglwZ0ki9YvYYwlAow/yNtPI2Q8rMAT8ni/JNTWSfkmo22N0OcyO7saLRQQ
4ZPsS9o6L/oPgaRsYM0U4EabT0TLj5LDt74LVNEiJvQ0CjT/AMGjbihdiNlOzpJkQ8xZ6WQ3wxuD
f4KxT9BgZ2ElsS3Sy6BupWg7UeBspLEMWPUgiTREST6PMNQM4VlKCaIPBlJZilTGjeAr26hiWkvo
8myTtBSRsQPZejG0Qg6WjSYm0JQGukFt0Sjg0ph/R5JJGMxxrjcjonRbeOH9NGuVvjXCpjHjnQjZ
mjZ0T5+pHfomB1XgkS36CfC4lksl4RLcm5mxttwh0ZjpE7SyehIgsImMpjkcKIZjfgVc0SpE4ljW
vA2ZFmtDd14Mk/8AM1PZmvTIIPIpt7EvySRRZD8TN6Ex2Xt0kPZiXwMS6ImzKRUIljeRqUsw8hYE
+CNyJ8si0NKFI2uJg2fYm3kRtjWsD2JonIh6FBIWJnImHK9G6EiNXlCJMfKZRyij2RDBGGwya88N
E9xKzRMzkpk2OeELFviYaJJQMSCBIbQpKSjZn2Nlt7t2Pd2D+holhYQ2NESqxO/2Nqx4qZ4RMckY
H2LPN9DrgW6fAnTBEqOBOMf0WBivK4nMo3HEUQpo/Yl9GiaaPkjHn4Di0JY3JsjFjrRWvoYscR0b
PRU+DdufPMJqvoR5GSLlgRPGhTxqDQieGKeUQQRElskJICSkSSPL4i+D7E/EkraFCahDoLNkekJS
+CLngESLmp9sYrafxBMWZ4VHyIh2y2p9EdyoRENjPpGMTtYJMvTpRcn81hCKIfqkH/OiwUFpge4F
Dt2JjbpsV0Pyn2JCWjPjiZsMRezUN6IcZGscfJFiT60XNl8/swtemIbSiRCWJHyJxBQ7SLi2RM4w
NRXAvQVTUwNWbO6ycrzoU0pHTNF7keV7InbYxdk1EMUZ+qHsgWmHQ3yY7HssxkzI9uMiI60TC/xL
ILBJuuEtDRloj3/ejEjMSyxUJCVBK42F2MdgJkbGq3btjtJABajI6EmogqezFWy7dlq15FHVSi+F
LMljRmF/v8hS1oZiZAjXCZJozZoZeRfQ8kCX65PiRkmzJEyQIUEyQrZZxaZJbUH5J8Ek8bGa5g3x
oqVws87+jXOOEtmRM5fWRSJyhqHBPDcE2JSFRhBsRlNiBpFYHcQvY9zYlzsSoWChz+BlF9/gnnys
di7NGh9+xpkqY8UTNZIKagXmckVsTwp739yEX7BFWtieVRNSPUNto1oQtMI1b7xhDS5uexMln8yS
vI3Dsc0dJsfLnsnZQk2kTUsT4wQR1blon5EJpLRKukQwfBPPvQhQ5KpeT/2FCUCeexLvBmSGewkq
YMjyMO0UwyZGpwUVF6TokshbiHPpClui3TXYwpTG0iFBfTGngxUyhZMWNJh8DbKwyaTXTz0P4F3g
tI7eqfRMIgHaCFbshERFOCoH8RYLIShFEIKmt6sabDktYKisjwKlrRcfYs1BD3KSLeIp7n/IfmmE
t/v9jmJqOzOENH9wJRb78QMeBNGXkxx5JYiL4WeEZHXDNCLP4IUDWpDqsGhZwTQ3Rm3eBKplc7kd
zyvok6HQsiJlPIeSK+uFHFdExg2TJPk2PrQ6caGaIdja0hDRPQi260ISv9jAdsf2HYzpdZ+4+TUv
CJqJ6Hnw0PCH0JTeFwOFG2eGE/WilVppaIpE6LYEJlEJKyZ1jBKWpUPBJdfBCeXklJtFktDcOx/g
Ia8ksocOSbH5JFGTCqv2Rsjbb85PaMktCwmSFePYrDTT2heBG68H8Ew3A2iDs2bEo8nyCh1CtbHP
fC0iLHh7IeSFlJlXkrERTNLOPA1eBspGlv7iMkQ/QR5lv2QngsnehIhuNGZZ6+wIgIubItZypCdZ
58FjObNIXwm2vI1fkMAdQdk8bg0TsgK8rXslozH2/wBBVsAtT4nI9j08FItZTUoWmVoyhQSOifWB
ummlDljZsOSha0a+uuR2l9MXzjiYR9DUMl3x88Rxjn+QmBmMvP8AvgbYTFAk0YkegpM8icP6HnjW
BeghwYsjiDr6GjcfQlxB7NcSSNk8SZXk39ojhqx28Ewn54geBZgXYVVexEGGbuxqmdDUkyF5SLm6
VbGNY0j+BpLY6kb/ANNCdXcmfQgaWySJbw0p9iksXCJUtINnjzKSFl/JJdMZNu8mlLY3iMyS2ar0
egG1akkOH2C7twjKbQ01DsykNTZAm7T1BGInY6DlDgmBiao1ZpqSUZihqP5Gk5hQL2TkeXOTR4Je
Q3Y3kYjkmIejxklOIHeS3yJchDbGQ+hODB7Z4QiSWbDMmR2UoSLYiFNMH+kxnnlMS5HLlpkSUMKR
ClJ5rZAl4NsyovS6RGIS2zpPYh9FOlFDJuiTibpDUKGoTPYq1GDyRKVNFp6j7Kn+hyFlzTmJELO1
DquiKSTVS27/AMiVXKlt/KJFlxbK4Y6UilQ+/wDITGnE/NEsoPSeZHF6WREnFsTFMbPBay9YNjnJ
6IMQ0LM8PIjpEQ+WbNndi/8AgnQnYV+sMw4aIbTFcvyYg7gdQsE65mhFngbBhEDYpeh8YLJcCeBN
9GuUsMn/AOcnZhiwOpYhrhZMRZKMi3iiz2PLdDaJJJ+IMs+xal8iGc/2SOLJehDsVzOfkfTF2QMb
FMNZS+LExdF9Gqug6Sb/ACdFEFsU0JVZZb22Ran0kTlDDeiVgJTglVTC7IPa31Y/ytlZbbLRv21Q
lYV+BilM7r5HCV5eDLadokENk8sJ/ZkxK7DG0jTF8lo8N0hz2IghZI0JhwHoOg9mUjDdiPsWuVJC
gw7pEPswE9EUqJHkljVmCa59CgTPQlVrWSaIpD2VBYpoZrq78CqTV6HXnrBciG8Nv0ULWK9jCmrf
QbOQ+Eu2KkWrBBsiSYyIVAqmlsY3MRXn/QJI4AxOJ/UTyNpLJCGmoeqKwJhVPSH/AMHJJwoiiOyd
CVozI41QrcNYmxIYrmHiP9sabOobeu/keLq35cYM0DdUZ5cbfgbdozgIqrDdA6vman7SK3EjppF6
bOkLZnatyhppRBjhjmF6GJxrmDV9USSZ49muVxYhs8JEyMjcFLSyH2ICWdCZQEJLER5JzB9Di+h+
x76G76OxSCbri0IfDEiLPEGvoWPq2UmYeOELPGjGBVYwVw8XslhTx2VJnaEPySJp+cEjJU8wPOyE
q/sZDBUUryeQiFIxhIjBsigagMKR1EqTslct1jItC8ZO38LZMbEJ7r/SUFK8qSQlb7kcilOW4H6s
T6INnv8Aojs21iUQrwFLTE+0ysj4nTzmkbKNDjIpiNYkyRfgIgL2EwZO468jpKyJ9NEfgzIctfkW
fyT0KctktOBuo4kJBZjjAtYIayRFPB0ka4+RtRKtjtFhMSFLPIUXrfB2jQbKaLIVljr5MTXgx5Gp
0hMZKwn/AGSyXwpy/wDgtJjwQltGkfoRRew/c8jm96RCwvAkr/kQ4yJhUoa6JK/yxUN53HQqn4fy
Ia6f4MYIfogRtYSUSsyPwn+/wWM2iRmpbOhPVKG3EZ2Ma1ZG8eCNNK/uQsYijNRJbLC7FYxJ/gJG
1RkyX3I8RRKQKnUuLC/om72kqgk06eCYoHSMm/twh54QsHzxBH3PPOuEzyRlG4qRZZUHlCVlsc/z
AJioqDoBbkjgGTEbqOVxGBT2oIN8iMJ7dDdjwC4feYj4IbZFpmEDJHG+PJr6dnkRgZ4GYX0UM6GD
yJSMVAh4FvpcWoojoteiVVcf9EbMfsvaxHbstW5hjdE9kxZOxppkZIT8DH9iQH+8aIx7ExVCdTXn
+STlQUQhUibJSEJbEhr3BuLLOzEcdpOgUS2aWyVtwbhrBPqfJob3KIuBuo+AeWcUhn+f7sc06IQ2
6TUT+BZN3J+RZKMwmCQch4IVNJClI7pFiTZG3YvJGUKDLI0twPAldiVgQaGk5ETWSD2EhexKcDpw
pLwnApwQbGjyNy6tFKhZifY0TDFIEIqxa1QYrRXV1+3R/wCxBjOlhdUegFEF1LPQer32O7U1ceCW
PghmDhP34Q5j2HsJXCJvImIKIoneIY71YtNMlJClqTbUwThbYnyZqXb3/wCi1Vue51/whrp+RWlw
KSt7XkaW6bSPYJtI9EFKO3gQXHJCkFfEW2lsxdmeLYP/AEeDFDSpEqcN2KtnyMqV13Yah8DrRH0J
8kmuNKq+jHMMVq5F70S00HngMVW0mGOZ73mxZTS7QznIjK+7Eyl5/YoaXcjphaFv8Ddtkeh9YbEJ
ky/o0Rsnifo3AmZRr6WJsmcmx5YzTvhZIxxM38QIVCgoHcjse4Xu+LGRZCw3hF73IyKf2J1I0OW8
k3V+y8wWSyTLyWVmqKyQlqxPPQsSmmPtBDGz7WT75HkjZC6aE3TKXvtEFPpWRThK8j4HkcnToyaH
VwQD60z8Eip5oTiHV/JEfYIXMTA9uzMMTV/0WTmPBrqCKtKSKKVsi0GrcjUNysHwQyB9OEqGg8CO
cEIR5GiIXYy7F6EphQOEqf8A0jMpgrshpkr+4o7GyrW6SWy6R/AhrcsjYTJrSIaTljx5EKphm2rM
Qg0zMUPI9Vl3ok86Eu3QTkC3HQj2Sf8AkCq4ULT/AN4JFfI+nobGy0SeBacWV/YcnlMQh5oduvIv
Ep36FkTBlD8/79kxCT+hJD4pd+x68Ft0VKsCSuBwm1JWPiZZKOF/4Pak6Xgc1E7hj/UMdyn5ZSNd
OXsv3DQs2aI0NENpm9KMmxGrf7GUirOl7HIknZyOO9H2ex8fyJoaGn5KOuhsTE3Kc8WuUNwQqXVE
pvwFTYxORaZjgUbTiehDYJGlvwRxO6VCbnWCEjeWPfaxZe3hC6g2UyPT2TVo+JESLoxxJ45X0Kn6
J19KybMs3BsHjj2PBiluJGAmmP8AKPLkNLaELLeRTpD+77GJh/EjgiSM+BYnAmtrZkhC0VUz0aAC
wNyokSyPTTTwIhzIqYSpxg1/vwXZ3mo0au1dEuXJTTkZgxu2W7MbyeoovHwN0qYoinOsDm2ENVok
7QpYFoSZQvkkN4tsZ+gkhs6layO2zogVEokbzQ8WoNUOxvgbHT8Dt5GtcYdf84sP8DzDGWoavLNB
pYdBFkpakayplIW+jS/ySju3ryKrP2jxruIym190lNuBpjmRN7Y7Rf8ABgNXEuBYqVrZgYlL2/8A
bG8USePuMzyf4GUVc34FGw1E31hFdoy7iTiS9lpFmV+39C0FekaIJdvyKUMJ6XY9tptM3/4Sc7KM
zb7E6GicuK3/ALofcuKN07JaDPe2IKCXRdjm3L7VtkyXvwIheSVfDmaS9Z/AspA4Wf5odlcri0KE
KWlgwHC8ETlqGtksuWZuAvjEcaHIkjuuEqCxG7SmDfs0HmxidRIhdfkxpfkjbDITCqJ3kFxgnNEW
kopJMC1kpm9iTik6xuU4hoRqfsq6UMZYJ7UqhEnwQ+F9euWjS419E/RFGxmmNWZT3YuZQuOYnsP/
AH2HoiaxDkQxZEjbeiSbULY+inCsM6v2I05UskU7V8MtQU7ZJRg8TsjCH2J1EWTUWpKViS+zKmeR
PQ2QKO4diha37JlOx2aCeuiWEpNSPPyKiJLGD9moTMsdIE8JVRCxN6Gbpv2/oWzSnYxa88JLTqBJ
QEhdB5MaIMCnCKh0kklYLfiSIJvBApmSwlk8g1idEoVbZgV5bHYpV/YqTrDSeReYyHW3/qFu2Cfg
h5mKbfZAwKzkYnauEQ2Eb6/1iFVRW48Ids01+8iky4ooShULlwSPfzWZQkhXVCcHWUDgZF+BU7zS
YcFGGhLY76bwk2Jao+7v/eRhkXIzdSX00ltpCIgkQhhpcN4Eh5HZ7FjBlrYjbaJLiBzf6mSn/RlJ
3+EOS253s6AdviV2yxW1NCTZJAcZhPIubuvQ+l2IHoYsGj8DJ7MvieKOiY7DLIducCU5bQLC8n2I
gqtWZR/QW4F0Ow/n0RPpJykcyNcGDQKz0Y9iVmlEUhGA9rKX4FJlE8KrMrhOMcs0fxw71r6EMqUu
GiCLNFi2xZTNjG5YZsWkpLYpIgzMJPeR1mv7Es0Os1OB0nSsNrVNCzJuJM5KHQz7aITMxf8Av9gZ
W3njWDtfAnXx2N5jEjl7MDjQfcyyT5RgNGy6ckV5QuiG2qZNt/joufwG6LT4HmH4EpaLQgkuNPAk
bSsEkw8rrA5NqVrwIhe9E6/JsIiBKvkdMhqV7Gh8HBjxbYItGFE9jdIslaOwzTzwO2I6LL6MNl9d
EiS1pdjVCXZEP0uiQXGZ9khDWoaJc81Ii5pQrbcJECDCrkgsJLXkSOTtK3Xn/ohsQn4Luy12OJf+
DJA3mB8j9yQMozQ512hISFJ9hcCLJjFjZ5FSGXwWz3e/A3X+zxPZM6uuv8iVysi9fDd6EYD2TGMx
i1ngrYmcJexDzHBEN46RLYl/4XZWZQiqEQohQN4J+0O/kTgxgbgbGdGw2Tkns6Z5E0QaalDfxGPB
oiDoi+NktJxxjjZ2Q0tCs33Y8Dal/QqnLQhMoKrbqCtUHSY9cjE7GbLgUtKWTA1I2luT4eBD8RkR
BoSNBFGvq3x0YONCf0LThUjDhzPCyI8FA+Qv6QJRuy0PbDoctUixJzOSiEpyiRVD70QJX5GVQmQs
SRckHS8iVNjSUpT5IWCk5wG0L5SWhG3XTBiLahiloK+xXSVpFUk/Ay0NkTRNjt2X7/IdZkrFaVmD
8Hld0JJtehOWJwbkRJy9ySlU5tKiNbiZKuH7GqxsXRj0Hn0a5HH2PkYaocBG6GWSGyHSHoRFWySR
Sq4wehJBCGIi8bFZOQPae534J90I4lbGxX36EtN6CUNe27Y5OGWWPPsoWiVeXQ9Oh8uBJJT+dDJO
O82J5Df4PSm3/vP3JFbkNaaoo1kVJGFI8C7CofQ+lQpQNUu7Jo9H2cW/z+C72ZEIlvJGotSGhl9u
zZQ+im4kTsWCOv8AgCd9Y0b/ALNaJcf3RUcd7HHMLNzL8FE69G4l0hWOFdGNLh6HNDqZ9CldrIs1
NoWDlh07BNk4GWTcE2oJ4XCJUTPCkQkSKpERAhJKjbMe4TwT83fZbSeBvS0iyJKLEmSdBMqE2RIh
Eog13J0htJeTVkvEFNCgx04aGJSi7f0bE8cVZkdcPlcRUjzPDmX9xiHyRLhap6HndCEimJixLXZj
JLajRBCXsSM+/Qm3Ua7Jjy2ObhcODKIpeRJRIlJFqJHBKCyyvkSZixZHCXbZHlz6SNSF5JeSPsTU
yZg2ibFaRlDMzgTof5GIZFL3CMOag7SZfaNdyhtu+xLZOh4fviV8HE2NkcS+JBsyI9Mob494Ty3A
8O2Wxn8H/RIoE8vRIyFJMNL76J2rFJCkPoQkG8EJKEcJKkUoGlShnO48E9QpmGEKi9iHQ5fSLFoF
Sl14EyTEDW+2xatuk/uVdE/sisyPg8mEMJjHlJJEf54RDzkv44/LX2IDfQmvVjCrEuLJgz38jk7o
+xPmMiLTX2oU9YM7LHSx8j0tJ6IRXTPkn6Tyaih6WP3dIZ3pj5XRjNjMy32JieThfcfJ4OxI9zpj
UrYl+OSEotrImpWSFYxJ5MsgWCzYoYoeOyhlsCkkuH3RI7+0mPJJLEibbIZ/InakK6EnBiIUiFjh
QxaJeREa0GN4kaK8hqHY1DTTGsTz2ZuvkxkIII+meeKE0zfFcDJyb8GWeeFsUiRbfsSuRBIYiGWR
VEHSu4OLcjbdSSeixKUNPWCKUR2I3bZMKjUZZEDpkipI6PKCsMo7WDZgaTDT0bG5a6MU2vkyDJ8i
py4jiKHEEp4amL9jaeyx/HCt4JMwhEKUSUUsKhbcCJLvtFczB4FEKuEUhuGxpY1RUd8LCcH4G+DU
2hpeRLHUNi7N3HSiPwakYNE23Y8OrU7EYRgjKnwXb+h4295oYTOiJyQjTgi6QKFL+SjT9EQroUk3
FsT5ZIqZE7olfELZuU79iW21V5jA1Vi8eUEQtJT8hmi3Z8mE1Bzmp/3ok87lfAK6LFjJpwxI9S8V
QxVwryQE/TGiwJhvfyJ1wQtJksSFcShlMFOIQ89pXZLmOnY56suEL7XukxlVhwQdT4Qh3nwLiILj
pHPgbYsbECpPlZ88LBBvoOlEijhRHM8bHLU1Vmre10MXMe4GbXzMlJh4Z74Gsn2Qm8i1Q7ZEvbOq
mCt9jsiYHSUzq8mRIl2NY4ayZyZF6YnTsn7FG4JW2zImxO+VL4ZN8Mi3NW74NX4HMJx88IYkZJxK
B2F4CEicRAgaLZDElQ5nY0Vkc1iBzVA58k+XJss/oSGqXDssk6LPJb2NL9IaFWeym/sNUKWvMofQ
J2oklpWMjtMrKQ7yLdCYrGymiBsbhGeBq4ZWxoWxRq5I2PZuksgpaGBUKBJYXQ9tHgmWP9CwpBjI
z/a8E7Zwf0vbEGxDCyS9E+m8iNpoUkiJVsOWNiZNEjN4G0NRNC2wOPZFp9GQoix1tpb7Fl7WDJcM
RB3EV9y0RM/98CpOhwS/X/RitqBVhv8AfgkXlOEQai8smY1GixUilsbToXkYPYGIe9ijys8x/BOW
Uf8AbRdCqthI82ZIS6CcVsSCXEXgvvpW/IkvKHSYKRjSZXDDFA1ooQC06YTMbIou1DIDbCblfBCs
fwNaWyGjKY8yX345YhtQ22Jq2CJniyMdN95J+S8CbpCnAyWDOytdIwnhk9S0hK3IVCiyUskDORk2
28kw39hqyYVimKsHijB0TXRBFioQ2LJsaypxJ6FPHvnFODsToeXwNng9cMeuGNKYhOhgRyUW0hqm
UIe3wS35RkMK8j2HJJIlm+JJNfRPEVqzEiDyPBCbjY4etyKoex3ZEWiRCTMnOIFppxUH/f6GpRPo
o+FBYhUyCVobtwNqZGXHCGqMiUmGNOB6s0KJA8MsQBQqEhxbm9IffkEGZ9sDzQd2Qkw3kkVkdkkS
Mbbn5JKF36EOol/6dZpWaCRAlDoVKBB5PwOW/wDgrDdBdmQDThx4IpsYT/Qp9ROfBZ/6KQUP5d/0
JAqim41IquLJ/tWRtW70IQtbFJrPCIs8mxP++S1PEYHg7Fp/MRDiJf7jRXpqkQ1yv35GlJQ86QzK
1QlCRwbETRc+TRIsi+BofArHHke4JzmcRIlwT0NZRoYJDAj9hvBUXvSL1N5BcqUHvpEFJeENl2UI
VC6CWApSKfRa8kv4hi5K/Rkx7RBMtHUfBBS8jEeBc6YmS6GRnvBN6RR9I3QpMYMCWiOxU6GHcDJE
JJ/BAqIzYibHxRrJMwORE1k1gbsZAuEjKOuEWS0UZTEhudskniSRinhG+NDNlR4XGOEnD0E9jApk
l5giZeDc8JReRXQtdzsSL2Reb7FCn9xpTdtV+x6KWh0yGvgbRbRNfAxBgY0SLwhEwrPBZ56GfoZ9
hW0NSUuQlpQTC7M8W30fn9scHJt1H+DtRmRUa3X4HpBnSx7LOpQ6mSWSLTVuCQw21+kLTlya2KTf
sRS6LOS7M+xqypYpZ6GhQZDHB7sVW7YiEWKn7sgaKq5Qh7IJyCF6j+hntDJJwhnu+t/7wRaZTFsv
MlRI9LFA7ifP+YkXYYiewQOXCM42X59DDZDiG0qRMkkpgeTb7otunl2VKWomOPAXkaRKncZOX9xr
ySWX3JMQ5uDQ9CVqzJNIqxY0wm0NOKD0JSmBM4J9fccko/wQehGcQoOxhJFGpkJtDemhrmzzUaZO
oVQvApbeAkYXuRN2H5w7jy7Ig5GiHdip4I7ErtMCCTY0kqJWyZ5FFlseuxpJUxcQLjY+JNm+Gyhs
kkysnhw3XKLkg8mRUc6fgaqeEOJPJ854RD4Y8Fmjxy+Fjjv7DX3CxBr5GRCCAQ9LR1Cg+ICUDmkq
ciZ/Nf78CovCEDQxpY1L3xSlsdo3PwEdjLRhJANfkcmQrNlF4F1NZboQUH3c7GzQpbGt8T2bof8A
A8rmr/fYhtxG2Hxt/IPvREzL+CIWhVSN6JriSoEhhkfIvodbZnmWWZyyBDT2Ira0hF4Nkh3Cb7Ts
tU2gOlZagh6GnZQZ9kbLhyphja1HkpGFYuTImUtGvf8A4WBeRAv03TxLqnqlfGidtbY5JSJP8iEA
QWCVobMmUGWLslJml5EpFShCdwjp5Eqdk9tETIx1HRSIMk5vodsqBR/6JhuUktjeszLeETflUUEX
t7RJHmu9CSSmibljaW++hQkE4UiWHkwB2hqXmEUDbHMcU1RIhIwJZDjhdkQovJWY4pquejo6/kU1
0Phc5UEWQo4dsxSHEQPoaNJlpkdifDobmxCyOJrHPgeCVPEVgjnKJ4YqNm+dls/ZCbsvKC09FGnO
SEi0PJjyIIKk6JgWFUYIPYSg4FR7/gdJxd0igeSEyWX/ACYjtWBUOx3ljexcqHLLQ2MFVXz15ERL
/vyQiy2MAhl2MHalwpUuajHYnN3Scj6bdFHaimICmH0S4ThMo39x56NuEM5vQisvuX1pUNz1Q1fP
WOAbF5GS9Dmysjm3su3CBIQH1Fpj4L8F9iI2ZJb6s+cPJZnZj92KKr7LW9iX3/sfFFlJDVAUpAk/
uJSE855C0SqE66KCK2WyR3g9AjLxNip+lCeHB0nky2esDVwoFBN0SkehOJcCeW4oSv0/InWMieyu
zM/+jimF9z5FYw+wS3QGvPtf8k9CER4kjGxsG0gD5xV7ZiE7WSbv+4+Ro/I9Sp7RgCSIhuhMkTMB
exptSPAlF1EjWlJjY02tFvIQnF7MDzw1lKWymR8kcLjCJ+qUybzwmKeSA0zxBHBDp5od2L2M6Mr0
UHnhPZPEWJXwiP3xvjfER9KUoVW6NqDLI6vUC/ILCQy32XczKD04iLFCf8MwsSBGM2Kr0ihJNSRZ
dC4yIUy1CHhv5I5NUKTeOh/YMJLkglQlFBUnSQVnLdnmnbEoMpQsyowJELBZKtC50ENKnm3I3ogT
D/FHZbIDUkfuyX6ETpRQZbbbHsrH5KqZgioSheP9/mbDzn/fcj9jCnUHyCBDlEB+idvoQ9iRifwI
IXhU/uPAZD5sVyhHbUIZTRMIQ96Fa9f0SU9U3gbvmbIl6EXuv1NP+CFZTTQxB1aI08YJ7IyUurIl
ltCPSTpDYdiXcSGcJbEwaWkLpokveCCgN2iyNjdkwiT7sKkJgz/booc/yLVKsEZF78EOSfzopcha
lhE47Ff59yJtlnHt8EStm8foU1CbBS/kFM8tSUn+7E7VdwNT28DyULpE9XfwJbOEuBQtkoyyRROk
O3oSPYingZdJ4aarFubVoucsXF9Md0v7EdDJxZCHXE5DCTfCyIahcJ6EIgj6GzsWRunzIkJn6Hbh
r6PkjmTXOuFxrjzy6x2bYv2b7RH6INLiuipisfwN/wCdjXTFaFKcCpIZL4LU0XhiZM5WRJ+5i2xs
dCpsTDt4HFfkV1vRGMhMTWpGsiEGDJrB1KstikqAU69jH9BJPb4J2QaFWe8CuopbbohSq3CkO1xL
LsthH3ZC0s3pD0B8NsXodub7FQcN+BqrqxXMxDkhBKo/38EcLK/3/DE6EyryRvf+ZGBGfbEOQ9aG
bt9ypZEs2Z0JnV3C/ZEPS8l8mbBWC210/wDz+BOplMH2fk8RExZkWTxAczCCk2xcMc+5mfzbD/zs
nHcxS4EphDws7YhysRgxCbbLuV8D2TIRJKByQSlZsv8Af7wNxE23gM02p+f5E6di/wCeCqlK0Gze
fsIhTJcqnIluN/QvuEnSWv8AonefUjRw4eKEdNR1CIw6DE0SbMPBCJIJEuJfj/pI0yGqSDiKY/Ay
u0QXVJmJRB7Q2VFSVg2amf5E1PsiEyh5cMMzejGnnKNinYqV6G6CnopmSvOCRUxviK4JFrb5hNr+
RIjklsnxxbjKMFxD7GR9ECw1wlrlRBBsdMTrjXKx8C0yAprRi9wOUvuO3Oi5SKtiiMflSLBaJHse
3fYkpVUjb0foKsZgg9RrbJLUEL5AnkyDNCY0VEg3OhkWklFy2IEJkYpbIBMzpExC778CNzCY6ISE
qkn2gaUJzh/8oTxP9PQmrVsYSItDZFiEpVu+iHMaW56HGZaDwZ7I2MlXbHOGt5IHLJuQlNfq8kkp
EyWz/TJ3ZxZHpZ8Dm57HNwOxLyNQopvoRrYh+pO2n/6OdJ0FadFckoZ66f8AmMUmP+hPpnmyuJPI
q/Q9CK2xqxmCwtK17R/FEU2TxD9kOYkL9wsljU/Y96l7C3I5QkSsGLSWCZAbUQXRN2QxcVBZC0Gl
/JMYVlG84MMh20qpnBeI0eU6ocRMyHFHrSYckvJBuhrEm0b+uC1xb8k+mSUN3DPwJNbkSDzEImqb
OwThIoJnBmQ8R0OhmCslQeD9j3DWmaMGUL8ONcKipyTRVSOBxFcUNRwvZhka4aWWlCUz44eCBUPA
jwgaNwPNc7JMQd+uNGyIlRjjZYKh64w+Vw5eMIjMjsKLkc2exIys4LIqYtMEMBx0sC/iFb4Nr7Cx
DcHvwOGiwMrolMhmqDrt8VlCwKUONFRdvFYJX3GhvujLYlLNJYTCF6nOIsaLOU3SEJTWWQwy3sUg
rK8jjSvI5irCPCnt9EHVP8/+DgzBLQTC1khdyfgxuAh0fBNm4pFpNynoXcPdDstaqhuzLYrSL38j
WSWxCw4n+QpihqG8iqBIbtzmSTU0yhkiPgxh1S3saYC1NsQS1pSNwTo1odc/KE4J2dDOU5kfBQ1C
wbYMROnIyIbwQIbkRkKoLdadLRJ+Ax6orcDaM6cjZSblrJn2JNiZdy/S2RFM+1bko7pJ0dGdwM9C
GpieiZVP8j9goswLyNqERSkneIEi1kahDSRMhmGWsET4JNeRrYsk+IO3BeNsa6ZnRgTHwhzPEPot
UWaskhIhMkk2J5ZMk02eBkfRs7rkMSOSUZ7+ntxZBoeTzxY0YwyUQRsgjiGSa4iEwyyFikxMFYRi
Y8FqHUSP5HwmJFEpTkv0eBq4+483gzZFMoUObEmzXspZmyHyKlhAiSdib7kelEr0Pqz6Rjm26GiY
y2/AbXYeF0JxCxO6S7F3TVDjZNMzdt6QuLbbz5GnYia2ROXbFIVwijB4ci1/vI0+qP8Af70Lmw/0
h7m6HaPFlVNz5HM7Lov2WZVMbW4oex7CsQJoqGU9slBkEvIhJ7ITShE8s6IX7zMCT1Kr/sDXuZbf
yLcisiVpk3QVC7chSYB6RDAagtg+ABKOIdXP8FhO0NKotCbaYUkOUDvVJ0JjLPD0R3abJVLwpjik
1NkJogTJM9bkSIb3SGlqLKX5u1MSapTsc5S4guRyRM7J+xDRDn2KTKxwtGJERO/Azbb+wblwZwK3
AkGhKErE4vGhnlEEdGJusCzcDXaMCUOyE6+CCE1DEr2UWVI53RaSU3Y2jB4DxggzzuMm2TCQ8Imb
O9FTAUBD4SsxA+iHTJ0IqTTb4hSQRQnCHGGDXE32Jfn6MFtXoydpklcwKLi/cws78FpYzY52bISj
FI6yMMSpm5kaMYRU7sd9S2JFsFdlyUqi6reGNbdCkoDSVIhDw8i3EXb7EibBCrQ3RuLssfJY/AOu
Cra/g8w6IRt8CE6yhIKvIwM7GTE0hKEQ34JMH6Gxktfs6MdHxfX+/wBI5K2ScTN+iU6WCd5SWIGV
pP7E7tj1b9mzWHr/ACfsG3Nj3BQJRK2OabwsyaXoqO/KJSL8LVmFXpfAxtDqSijpBSS8m1mZDJlZ
Nj9kp99i75BL2yJt1Fi8Og1mx+UJoKLesFfJRj7l+UF9jBPVTF1yvyKv5M9rokNJzoXGnhwS6gt/
7yPiMBppft/RAm1dwPqVaGrE5Ruos0JDFMEx7GxH9xxZUmO2eQgcS6EN27LGH0JCiyVzTJC4f3Jq
SmCETw8C1VPoxGpGu6aaIFqvCHQoR4TgV1BslWWmJ3KxrTniIbPQrSGXTAqkdlYeBKI4NUJ4JqTI
3Lk7NE6G1oiZfS4R1EwuPRDk1AuMlExejfHwSp+4sx5IOkc+BrjT5wPMzxNDyJNSiWytWuhQQlHg
T7Qzk37C3rsgQNn2UInj7mMiwlyfII+Zfkmsl/6nqQ0dGhKGJ6kolJDIb8EmoX7J+1Bnt6IVpUKY
YSWUDAVgRlTgKdp9YhalNsUiEn3sUaKmehDtn1Ahj00IdE7synWiTr/bRUvqYEN26RMNtSLsvHsb
+olPsvMuuhYWExLVFPeQiYDpnGxtt5H2JXGypzA0NkaRrWp0QRe5bPbyI9wTE20u19yMr9eR1BCS
seWCMNk2yJQTJDFymxplJfqxpv4g320q8Gsh4IkJTXVCoqJ1KmhJtCWSMmcqAlLA6dSs7+RVTDEE
cJX78jWo4/5RP2FXjQc7rSMzPQiIbz/ZhCDXZEfCWeSJbcLAl8jTkpDH0VdCIEbaIWFLL5k8QyOo
peERTm6+A5obDRJ3fwS8V9sDsjMbELKEr2Ti6/JAucqhDlquPQg1QgmCU3Qb7ouw7E0NNijg+48Q
NQl4JsiYkjVCYa4QyFoVN4ENuRaCTTK4Q2WHHCUuGKJIEIgiBKWVo34Kh5Rpmyc8ITIIIZpkUn2V
GbHKccZ0JSKL8jKnqJykiKqbxoRxjwJRg3Y6ZWnHZJDRQhu41hSWRDLkhGRSiCJx9cQIsT8imsyQ
i7Q1S2HKiqkyqn/iE3KUR0iEmshselDkhO/Ik6ECTB4wztkNRcKC0MPUCl8BkrT0lNjTlJxQszJe
PJGiESUMIStO9X/v+Eg0E/8AJEmcv5/4NttwiOhkU9kIvxA2W0uLIKjG4sbwOSOsltyxtYKiCG5Q
7ihWeB8ZbEj92G8xf8FXXNLz5/2hFG1JAODv+SAvMsmM7P7GZex4Kp+RfGhmDAsBULsgmN6HgUhN
bXrgkywmpPkctqk8MbGD2V0fJSxZC5lD2UZ10xqyak+hb4Sw0IZR+3f4kbPMkVj2foR8P/Rzf2MT
q0+iCJ3LzLbLWaJh0PCUQ2IgiQ4k56QjlexOVuFCwUIbNdE7NKR0Sokc5gSloeiVTIDSrTEpG7n7
EUhdCZUJtL9mVim8jaxPggeSFD5ESqIrKCbFaI4RgtkSQlvokG8jVjs1z3xuuEi3hkLu0lxmuJ48
m0MTGjCNSLA8MSHk0fBCJXGuEj45w+aJr6ErEN+YxXCl9ihOW2SgkGX/AEnFhTb9/wDp8SWMtttv
7izk9iR1RoniMk7MrJSVLEsfk3DzqiikVhZydErIZreRZd/wfR34UaTwOj6aW/BR/g0S7Y7RMbbL
guddiaY1KSp4QrQbwNivuLsP5JI1DiBz8ifk2g5bq/6EpseB0Bw4+xZKJRQzSl1OL0Q+Zz0JphfL
Iqj4J/8AoS34Dg2JbYm1E7LseTLJORLPqjT4HB5x+/wb4ppuX4M2Sfw/+EHnK+rkVcx9w2qEXMwU
Ql9yVIzQ3LdjyaNCU+wmaJZsJ9muSZtO/Y1iNolW2xeiaEK0vgpLwNYSIThmTIkey/INrDwNG7Tz
Mf8ASVlMqyjeRfsRrDFaY/6TDJGUQk2PChHQUnZUikM2TOZSLF6EsWZfUENIQ4UURbtq6F9L0aIf
RCSHR7ZGdb0JkIul2ZxNNZ+4iyUein8DXVE2RsZEqmr/AELTTERLFEOcEfI/Q1Sj2S7GoyNiIEEC
cDJU44ZhvsNwv+D/ADF3w2dxxsyhkzA4RM2NWNRXKykPzw3xMCmtcT9G+ci3IkUQT4Eii9KNYztV
I5Icu6IU01PsjROhIu2pbX+/0l8vJ5G+i5WXGhSuyiNFhLYqZFRdYyOWzxMejtkqbViSqJPQmTvw
99E/C5aTpCNtk/8AaKKHb1/0c1zG/wCTfAKriTQrRPQzMWxQZC3k4nQ8OVPwO5jnb9iEFdmFHyKU
9KZbHcZn+aMi7/JVcxmxv4jBdrJ3NT2UvPZEvHsjT25J4LeSksktsaTRkaKDtW4Hw2FDNWL7f+nQ
oWrxSHZCuFB9mLBqWEvj/MmttNub3/qFpZjZvNGSc1gtR5JiHOC+hCJx4JZb6ITJgDxSSqY10Iau
XaJxLRtWGKnY2nlDKxu6JDEKDI+q9GYAo9C3lKEXSNjdUJN430OcqNCWxKzM6IzAhLJqEpcIgiET
Y9VbljWhI9sIGMQEkZKzjsbhXDX/AIIcE9kIUkyErWC2aG3w2dyC7tl5JcKmMDy1Z3MkYbaKhhth
0hYTZLGPy8jkiyV9jSJ4eRSyjPKn7jyy7S3RrOkii0MJIqFNkQg757fClJyaQnOTfDsWLNC+hG39
N5kht8IFhjoFh2fcCHooLaXwaNWSmzYqJ/IRyptiUmmiXAva2Tb9DspIpINku4S7PgQsbPsTri0n
6Ei4MsnraDlRz9SF2mJbY3pl8rG1kqmaSMyPTYj8IzojR/0Q+wEJa4MROsGcFWCRfslvZE5l/gaR
mOzCJZ6X4FpWEwoHNikiCd2Jdks1LS79jqSVbHcq6FnPX4FlKZM9DuOyksmCTfHcuFgTM62/CHnU
aIyXLKKxQxRKh31j/fA50lDCML+iWGuI9M8J5hjpMieQsI4KU/A+CLcCiMYGUkEpiSGKHeZVULTL
K+iWdMk4j8DYuxGl0dk6ZOOmPVIg3kVexKnYsn2G+0iohMYsTbDX0QpOqIQPmeJkQuQhByjNrsmz
/I0s9eR8m4xBL0GBzqxzB9hCdyIlFXkTpkja7DR5Cga9jcbJsJNq1RFRi5UJF1JT1gmSUyUsSORD
Gp4eAxaF5LybN0YWJRpRCjNjHDcWqLgVOcmVBkhj6DtIg6Ii1xlC4qLNGeLmDXNpwNkkNCTOPSI4
+FCR0xSlsKSsPSOuW2+S0iXQfppG2tiyJQqQxsbkzzYll/R3WhcOOSTQtxeSSBUxsqyGkRt6NUNS
LSWD5XGWtjp0q9Rtl6IIPn46KTOolE7PpYQv0leBbNsdjhXHyOrvvoqQ0l4FXNeBt7O7GUZ2ZMCU
lwyc6MIimNZ/33KixB9wVfSH2zsZh+BUindkcGksXbFJGHjPGfBMkeTyPYhr8j1ZEjWq/wCieg23
wmzYGkoQlScqMTtDlu+TvoTN1JMoMSE/0J1KHm3XGCFI6z7djJSZTkbeiNLUEYlkVYmKrlKWVMBi
SRYIj5xw7li7Q2oVYInB++BUjSLBTDYWPRECunU5EgV2Y3ibd+At26kVqSUeyCCanApPHYX/AGGi
MDWg6Y0WHCGtOFY6j7+iZRp64GEeycFvYyS7ZI7U0KzSRpLwj8JClIRYM5JJiRihu8CmBJIgTUUy
mx4g8zxehbFJCczV14ZJNprBsgw3y8JcNCZOCXBo19G30PAscanjYyGyasQDPGsNrX5YgjnPQJ7Q
l2JHtvI7cpn5HKE3HkgVJE/SG3K8tmXVFw09iFYkNSYHkhhWTcD1JbBMfsLMDbYXYubf2E1Ve/Ig
l8RTgy/b+5HIjoI0kiQsEI+kDa17FOJih4hMsoJaHLUt5GsPvBRy7XZNyWcjUrVCUasfTuxFM+CQ
8SQ4j2RKvQsPRNJMulA9+BuENsniMFQPPqZxSVXOEi1n/gN0SCvt+28ux7rOEkTkK9A2BZxRG+iU
4E2tjNJI1ovBgRPghdSPFvgztjkZfLpH8DAaFwPftj4WTmypfRNwuJhQLZFSIJU4HqRTMpQQgHyg
IB+CNYsbbXS6r/om3LNrSj4HuUfitIhKedSRJFvJL8JfIkJ60PWhRUhuhHwNNJqxuupFrvoacwkT
08FymOHiE5EnV+RSsiTAsexg/YgyShNFSJbIjB2Ik2VxrPFtUo6JGlJKMozRdMjXgk32ZZckKeNc
EJNG/pQ1LpcbERBITLaMB9weQjbwSTTn/wBBVIJCWbkxNp7JJDnN1RFqiuU/gxMIm34HJ0ydTwJY
9n0ULoaX5FMt9iqGhN3/AAQiZDYMR81kFJGkStkYIeYG+2JY36SPUgwlrEsjUjUG3oSUfgTuOUz8
iHdGSknpwJZT4Glj+CyQLGh2mIIXCIG4f9DG/slb4jWZl5MKN7GBKW3FFNiaTgzFeDSRgTGobu+2
XZHV+xJrWcJt2O7byc2jagfWmoTDQfO3wk1djd+uxNbRKUDyEkMsEmb+RKJSsh0XlGTK+FlDFkwo
goikPlGhPgnQoepHIShlFecjzHVURkZKUBRyJLXQljUoUz0SWzkLa+lU9jWrlT1I6ainZ7GSq3K8
ipphG5i3Yhrtx6E6vuJw3L9diugswJNw/JdhsEsRD+SpEIQ2wRniJTso4QzUR7Gn9j9BHgSyn4Ie
1oSjZImKCfyDcGXRhOSK0nAlbSKMTjZOHQjLeCK42L+TY9o2I8PPCU6f2M8FA1A3PgWT9xKx8ehY
FSuDVCV20R1I+x9i8RYrS8kp4JsUNxwuewx/jPZY1TdpZX8rE2AMShW4kyV9wkSXA23NdQfG7/gb
cofWZRzY7Rrs3Jgsndb5QphS/L+z+TtEJFXuRzUjpIxCjohP9llRtLwOvvYjixdwIMW/KVEYjQU3
W+4i8jBL4zGDFbxFCcY8uYaJJbn2Jwjx2S464MlCRY/4OW3c7EkX0PRHv7kEnTEFCCh2N5PHYtKG
7gSc7MSIGy8IG7ju6saSxH4GrG3SHMRMfc3w8GSTyG4JJGZH+I21gdXbqis/5sVsTNCQ4Z7OgU4g
Tom3dJi7TKszGtpGUeYbhKKh8LGStcbcDWcJGhGi8MiVBOkob0GWsIcV6EzUUjrmBrgdhbRdlJI8
tijmwkyaMBX3TwSJhzGRk0zsba+UfA54HEnlYSmWLK0Slkm9kIe0ZEdNuoRM11rx/oJRCxCh6BG4
/knET7QlkKmCSa08EJw3oU+jZKtocKNSjeFVJZNRfyscd8LHQ3L99jQ/I06+SUuhzlOPQm/QSqZN
EoYmiWTKvQlNkCJKB5EOcCXnjY8UY0TODwCfZMNfcbosUcV2L8itkYhv7e4/hfflmI16szDjyKbk
WIJia4TFOFgIZD7bAnTAuDLeRlncjGrOBUGQpGydpstaxHwd8/Mn8moLQt/cSVcyI1LNhoiB0EKM
xKUCVOf4QpLEEGvA3U7Mwj4MN/pJ/IblqB+2CTmswJJogzck0p5LIkTUhbtL/f8ACt0Xqych50eL
MDSszxupHbTHCwkkNtON7/yJWvQy4xoVNkmxKUVcFQGpOBcNvPQrexEg/GkOEVpoRhTlMotilwED
XCiansnwLDiTDn8CKTgcFCJw0s3wxql5FEGzA8mE7F0YcJpmRxpfcdKB0gRYSbou2QhA3l9sbnhi
3LopPLBWkwohQlTb9iCgomsC1N3mBZaSHK3M+NWQVkkTllWOvI5GSMz8DkvkxBFPtIabTRbiRLmy
bfyRhycbFQ/BscsnT2oNYEWoqCw2kvubOsjLcO+2ycOvZBJK1olOEvoo6OndoTD6Mz5JSZ/BLNJK
iRWhslMihvBcEPhHZkNRjhOhD58scJ2Jp65yyfY0ddFGhtdcFCZ8nkRukyT0a37H42UTNuyWWimh
LApnwP2JLn4Iw9/Y+KdWKMjYh4kX0oEgnJlIidIQQp3ND/L06AEt049FsE7wha8FoKijoT+fpKUd
iDYkJIjLaK/wFpomFgZn0UakhWxIPUjQpHVGCr1oo8pCaSyK/komYWSAWA92OsiyejJ62IT8UNl/
gd2xQkkZlP8AwRPDscPo+R5zwWhq0M1GDRCtDNih5JRSTcQRTvufongKz7PuEM9CEcrIgyPLFCZv
0OMhSVSO2TfZ6NmWQ3Bvn5NQXkpui3lC2eGS64diLMISbcJWRVEW7XR4TIoRPwITUD0PV26KISzp
7HpNvv8A3yQNwU5kxarPWCWpA1zDuvA3fMU3YnAm/ka9SncDo2xN9E6GxbIrEMxKl9yZyZPRJzF0
+C8PHggzQ9DcBFiqkb8P6MfDXRSmNpyWeC0aB0DjGhZe/JlbPHoToSbxsWYZMPI0mmhac8coIPge
R36NzkQnRKETVc9owPhsmPwomoGihMhT2GaI2OLhQRKcIpsxo8pCWsGhTTAzjUKSBYqE5IOLAwIk
dswTFxpClpWIFbG42OWVbT+wqR4M7lbIdiFfyFiXUhI5tFjCOEJJ8tINLAklAtTyiTB6oKSlmM5Q
hCWFUfEiSxqKJWzf4EUD7XQ3KIFxCGr+NkLspIp0Yf8ABLuxvwE6GhJKEClaG5p1opOcm19jU/Ae
hehYtE4IYn2WO3A+wcJPvjgWVikTpMTey/Qp9EWY8tISxWlD4TL2MmuiIZDwZCwxxPYx/bonyiVZ
LkksFQ5V8Ec1D7MaKrseyLLoey4kn0VJSOiUV2KkyVJtzkw/okIx9w228i8imZGt7JUSKhHkyIhG
gzcv0LJT+BOiCsXQaJzMyntk6gJQoeP0MkOIWRRUUsVZCcS3H+/3kbaSsqn+BtJj08exyXb+H9Ge
tMh2XvNDSp53gqSLfkZmPDdDUuilNIrkS6ZSpiFNwkS5T8FrrJNRMCbiVuRrqYSHkKpI0/IskJyd
xomhickRuFCEyqsX54gasi+CmUeUR1oRu+HhDCU5PghzYiLLpeWJWYWeTRoiW7uaMWJDvZj1hLyL
86v/AHySDsE6HuQaWR1UjVeohr2SzKQ0BToelbcijocm0ILjMwmbPssfYzi3WCh1+B73C6RmqZ+R
z68la2230pJkqZGSjoisfcoIe41T+xgniTZfpEY7cdrDZLT0LkyxwiFsipeDGeyxtiJUk3Q4VESN
il+DLod5Ej+ROCR1MdQMgqtkqhJuhLZYrVHgoe/JCIZZRODZ5bwaNkWn0lRJKknyJWfsWJb4SoIY
yZkTfY048HZuomyc2hiwkR0MmHAUnaUb8MzhGRvQKEocn4Y0nklp0ZGA3OWSJxZb43Ah5MOEDpEx
okyGoaYlCaVFkiiklxgbiLPOuRKViUZdKRGTp7/1jXZdIrTPZdnRb6YkdfgQ20l8CB4JsNL9Dbs3
UM2WXN/IgSp1n9C2wtkug+8dZk0qU/IxE7aBMpbhWy00PFPGRLbWfY7oy7HYHfsabpKZKSCsJ+Lg
bhHXI+hd8EiHfRRuFyQtEuDjGDXQ+xykk1w/2YI2qV5HK5PwQl39iJl5Gl0oXRYjzJleiYQ78img
wvJgIfYsptCOZnwJUbDGNQQp+BGmqA3EWwKlGo7Eucwx7tYHqlSMTzodKShcZOb0Qv2C0JtIZtqg
7es6I1ESyQLwRtCKvAIoX5o+MMwR+ISifccIf4NqjG+menJ/IuuWbohUoUDc3BOEn5Ghm5SvybC6
Hn4N/IdeEeYGTLzBMT/Q3uRNRYZQ5GJIysoRuUrcznPk/MNlTLRKUnProSlNrpbIV+QeYYoQLY6h
9k789jqEOrPKHgbseXwBXCBEbT60McO+NHlrAv2X8jaY118iWnyvyNC1UexEcsSpkVFogPh++WyZ
LL2WVDcmx8G5Q6IiJFmfJBCqWZDkRMaJTyO8GKXCVA60x4NFgWoWq+4stQUnYqeKSxPgVCbykxJS
rSHQ0O4OI0QgOzwGpFiBybA5CZNpJp2OlHDfGTYawghV9oIlssSIXs+wOa8oRkyQl2BkEp0Fl+RS
4jkypMEz0JocmbCTRSJNia3gd4EpTRhLYm1Rko+T9fQnkURZ+Ae03KwIoTlfBshQmPxwujISSZP4
FI/yCCnAUTaok4LKs5TGkXZjqPB6A7RJHBFrwjzsgv50JBrM316LXpdkFk0iQy4bIvjjqLpSRyGz
wwxJWEtpzZPF7HMDp8hB2iKGELig9noWnja3BKGmmRnsbUibcL7iRgSRNxbJczDEsJoo4OwcnaR7
JEFQiEhNJFMIm5ubHTTb0PBSLSlMY+X1HnQQy7L/AD4H8fhYMzTFZ4yTKFiSBEuX0SbVzwKBSyDD
wYRKHoJUIvFJRIzYVxpJCM+f0dtBnDbXhEpMOJY+wbeTwKeJ4eRmyjAu+FT5WeDhBLsdyiRFGGLM
F9CUOex1YlETJ4ENPBcQakJMFKsqMXfyV1KSW/kVIadzGioJs8SWi9p/3Y2YI3Tg9CUuiPQWEu1A
10ZQNEIvCH+Y1rXZfTyQY5NRBB5E2JqpNzVEJcCmyYgJodBZG0oyroVsZHJaHCwvuLWPYoTwRLmO
KGmKSyMbnQmC88vpfQjfg9kPLYnXg63InkbaJoXYwIVWbpEZR9ockxhP9+SyZiH+/ZpJkgYKG17F
Tpnij6LwOsyCcwNJ/ATCZSWoBH0ncbFyQ2X94xinexzf9oEoKS7kjkkNJT0K4xl6CSsUklRHzDtJ
CJASXWhxDgimZzpwQ5T9IdNBd/sViRAnoNkjwNGjx/A8xm4h+B6prCS/Y+xMTBgm+xB4ZtkvYiYW
PNDWazqRuM938E0KE3LHN0KMQJcm2WKSpiCF2x7QPKSUIlXY7ODtBbsZhFRFKiZZQSKsgdrAzbl0
dyXJ0aRYWL1DGULykrLuf0LKujEx0Tyq5QljzB3PwRYlQVsYmI65qVI66JQ3nwcniCmjZRDdCRDs
w8Ey8GMTjcsEAipI1WP2MmUwabsinp4Fltex7ORuSGgT9hm10YkkRfQlBQuRjNhCJfMVKWMzgWbE
nRBChZFlUJUqkW1aG+XkgMlHDhFdQUNKjA0bJoLEtiv0EfJIxMQsw/HCHk2eeUm3CyU1EkEpf2G/
ybniPIpvslicRhUZ07GTBbrVDlUn/q/oav7i7TihKRx+UdHbEMaXfgWrpVEQJGycHwBJDXqQqz+A
0icxugtbySSZy0fIRzO2JSbFCFOJOwC1scHOb5eEKUZZ8i0wMv0kLTZV8dDlOE9Dhze0N2yxx9yU
HgdQ9F1XkwhZR8EMSW2l0dCYKieGzL7N3A6dlErAqaKyy9TgiWv8j/oy5ZFbiRuomm5HneLFRPvB
NQ6G7JH3HCh5L0fkR0+JMMfYi9TFFpFHQ9wNHZPKlC/D/KIw+qG7ro65gjjH0tcZaKSRRRULLz9G
pRY/R9gIcD+DDEpTfQpC+Q7eBPkmSMH1Y6ph9iRTRork0ohZlCSl3+2Kc3ayryPJNkS/AtVlNhvT
paH6TCaTUeGZRHyWSUOyrAnoM4TEPsKtv/dEGi+BzbO+iayJtkohUK8SQhFeRYOfsKSx8G+XBqES
5HkmHwuDIpQz2JKMmhdrlDo+DWOGQY+ifHCxSGKRYHLeBUehJ0FoYbyIYo0KleSMqLtL/pFAUIxT
KsNdh7cmxYNDD8kojmn5Hi2tImmJQPscx9ok1EmVb/Y1PzKyeJjJ9xYkxlbonrnYQh0WV1Ak5Rfy
JtsE6gtZBoyeRuCV5sdQrEomXvgr14MkT0xZP2kE9UMZI5PZCKZGV/w8jiZsimqH/wCkmxBKzWkL
IUeiRsSQ3CWJafVi15SKIPX7HtNiTJ2K7GVyNlvRZiXkUNzB5hCQrkRNpXg0nSotZ27FgiiKNkyh
pqBv8j0EP1w3bHxPkZp8euWLLFlGBCdUbJJGhCshBzpTJHYsQbOWJZmNDQPb4Oqphobi8PH++wka
r5FiyUrsc23pDVWUM9JLyYiS+bBUQnQ8tobmkPS4fTEuhMLpXbFaUeOkIdIuvkUy1afkrVn/AJ+y
jgctwRowvRGzAv3yNwshUrJFy+3++TPCH6MHYb9GGV6KiBiIpWJKMkSOUvoNj+DQ+GNUQpzNqcCZ
zt3IpmRPoSI9lxCM1BFpKhLJuxrUjSeBCEkxCdOMDddDEI4R0iptifEhr/oRu2AhtAxMjaTT8CTV
4uzybAhpCyLQU4eBMqWSRWezCOZ2XySUryti3NbyCWDf2LntgN0oLw8GtFlf0MlQpOvgYs6JTJWH
dV6oZJocyR+hiKsSQ2RSQ3HMfmxW03J2Ck9q2VCGe5HCx2fg3JRI9vFi2lYtOCtAs3ka17gaYTFe
EocwZGZ14KRyMdGJs3WCOyhZO0fQQgmJ3GieuJ4VFmxrhYG4Tyi0o0iVtIfo7IFmTBNH88lm3x7E
Fga+G8m+ExOiZM4E4aYlKlEmLZsVwnZhkxDSo+5EfE2xFlUoIuSWsbgUzIscmtZFzXsN20eBOnbT
5KilnkJELC8DHV+slCeyGJHb/ghAzpfcVpGVvfgSSTjh+VBEKiF14/4RyWwNVSNvRGz/ACXMyxCT
IHpWhklleuIeWk2aE1BxPhjc5G5UaQ/wVk+SzFEWYhKJpkSQPArF0YGzY0NyXrY0sytFkJ2/AJXT
cUaTZVUxrBNIZ4kqcE1BtmR2PVhNTC6Gla7jKIlu/IlPFC0PwU7QmPMDGaZkI01GJVwYdkMXY9w8
CqR3ljf7wbTqCRtmyDdRsaskJrsoW3cCe7f4F9q0eRIij7eCR5HcCQOLeDzP7jWczdtzJE3gUzbj
TP8AbEhI6Gk0S05IHj72JcohlAbXQgu89kcmbiDbrHkSVAoRxTGpV2eBLYkWKo2U36QymcEW35NH
ihQMtNkzSqVfgf4Er8k3JR0dnkek7o/fhPbIiR4ItdEN0Gz3Y0ImipjV7GVwbkl/CG64kohkuBsG
iRZixOuJhljESyZyW3BvhCtJbkltiE6ahfYbhykNmLMDJRdoUSR+BLQZ0YVDYySwUjbLARNyRfhD
GvZgi5XWNJE7WOZETPl15J0kvQ1tKHs8xf5ovjc837EJN6GNjNpCtOJG3pTIjEqVvRC9bw3/AAhJ
Q6EpfA9qFCza+IEXd1Ftz5RnI1Bp/aZ9ipp3fJJimzQKBNITWm/AnmcSM+oSWbIlkUNUNORxHTPa
JIPoTtY8C8DLZtLip44MkHgbZAahKpgaSaJpe1a+w6XuxLcolTKHjhOIjI06GymH88JMRsFXsNCV
a0bzTI09jpm4CU1IyayJ3S7/ABr/ALFoKICSkJjIiPKi57H+GYKdjodklfeYp2yLSI2+mz+TCW2I
CjE9BWv+LKP8Lyhczp1RLpKGqU5HROZFgZGF8CydbP8Agb3pkT9ioui4hJ/KBRLyRIMSiq2jN8kI
4dwQKEZHGy+hGxobQSWv/QPWWTAZHzLgU/Ifsekiy0Va2Tem0/8AehSX7P4DZhlTEjfkwg9ClqYI
cQLU2fgeqdGcHyPBBo+ONcQuNPbJIo2TUEUORKTYujLHKZac8x0ZGEiHEh9GBMm5JmIiD3THKLvN
ioZ/cmW9iUzGBLiT+CAu3Y2UsluLzTS+cEqqpZGXJegkmpsacpdDBgetZ9bM5iXovkYDtmR+hCyg
M9lYKHt9MVFSbqg7X2Qc2lp7PCiP4HONhZU7+xAjL8GGfA85FtkQ0LcJJO7G1Zp1yw4PEGaMGmxq
ssmqzGSoTQ3EIQ9QRKklrBgh5IgaMCstL2yoEylmo/EDlqXwL0TRDyPojBJ/AdGTPaIWshfwWbY6
DBpWMoRJNzYyVCDiXyS0UpE7noOiFtfkmjpOrYsDSLYkxgx9xrgKrogdYrwJ5FLyIS2+4kl0qEMH
dZjIng778nVSVrtoJaG3DSEtxM20qkmzbfaQqijaoZlC+ApfoZoGVExP8lU+nsaEeh40QOgTMmTT
UMkJ4UDm/wAwQRClkGexOad5H91HfCIMiTlXcdjyp8aNOCcfk61CZKN+A4OeyoRKEJ9wrtL8CUV0
TEtG7NeBWLNi1RKPZacbFdEaOs/QmGXlEu0LoqPJRA84FgqoKhmSG7EKk+7F9CIviPsQ0fA+i2TB
LIeeNcKcBV2BykEVkrQdrcSNaT+RQXkT3kxmMaIKedIc2MOsmTbTfkJmnl6VaEOj6qfQqgioX2H3
nvOBVOe2QOg36L5J8mjGdO77gst5dig3l7iuyJFl8wMm6aZc1ZFD2v0WTlQ2JLCyKiYtIFUobOyj
ZlDtlNFBXyaGc+xPEtUaIWmR7Ig8hdX+BOFA7sUTZG5T24hH0NSQOOLNq/gizKkVFjwnJLZP6JnB
DEGiw3IkkexjLVbRClCcYJql0jsLwMI3UjDH/ghrl7ffZ42qSnek1pDB/cIQrwSIER+0Pbf7HvOR
TTeByUQh64Ur77HSOvR0J5LW1HwYpWNyCELJK/HQo5HkSTpMz2KRvNpnxiQrUdk8oa01oeKySxWB
0/ZSMsdSXt0P0FY9ikZDUTlk1xEf9/o+6lHfkRxGCKESgZY9iF4234E0kzfwPlu2GydiH9Ejy67X
+9F/MVj/AHslIVDaB5YrMhNC02QoylDsXoy0N64fQ2UZPgSwoN9E+R5IhjnJeGRZFSeXnhJptJDP
BHC41HFwYHwlKhMN9EIU2+jOR4PgeBG5fyMlobzsStodmRNYFIGAlBdZjq0zXX6MYmZz5/0klF5B
Kw4NTh4Jq4x1keFawiYPvaIr8u/9/sDZvJ4Ity38g5WFBSkjpZUbMBvvkSH7P94LFZw9rY16aMWM
Gh3/AMxs2ar50VZ9jEbeRspIasFdCWJIpaFTp6GlDozaJsbqsFmAtip6INSWJ6Hq0eR3asmNGi2u
LHggY0aLIiFjI3KWC/8AOJ4lokyVgwLEEjdeRJIV3titQjNiRVkkDNEcqZ2LIWm7JItTtUMXI9hq
8sFLQVfuBzfDBJBg9ER/BKv4BBBHmaO4MJuSuKXkg2Job1j0LlVI7zCY6mCeI7MKV9Db8rI2NbYZ
lf7BsBGRM59T6KuYKNrQ9bJo+4NtytFIoswwkPwLgdj+HZJYeghu/kaWyFyNh/pFuGhUmNIJB7ZC
Zf8AkOiarP7JBtssoTwfCEWYSWx/ImAIRLeZE7Mic+Ra9HyV0RUZrBPjnEqSncT6If3Grsf3EdiG
yOw4MSOSGSuiGvBoijtypyxKpiu+IeYGo9Eok2SoJGzOCMqdmp2NyS+EYZYK+SCEJu4DK4bf/RAu
GMCEgrAWhoUJIvTGha2h0QzZxk0UzX++SRPXzMj+Sj/glB14K00iJ4a2Jt9kqFaxbSVLA6RcEcOW
6QmpLQTpsTdWdhryfKzq1lfqTIiFFSx5UvvxcJLihOyOiWiG8DWvkyJZMo9Qr7IXCTVecDombEpd
CTIWU3JSDoSlMaZGDwT9z3A1sQ1LKGGxKzNAudE19FFRgVoJxkK07JzTgLWSeAgk0hsbyNcIq1rB
OE3oJaXWzI1wpCRn9JiVzLBjLXeYkjcwrixyzsuiXUiKCLP4MFjyNsYPmCI2l7E0X2EI7QyS7xiS
bOPSJ3MiQoZUYshGZsz/ACNN81AkFa32JflwgTURGhPTI7UexbiUlY+/7E5HgbN4Sii8tRcltt8C
HnoXYVGm0Jkp0J84JQZwkTQZBye9oHprSaaot+QmG5MngSTRokkxAuxOZbPA5mV9xkcEuSSW2LsT
PYs0SYYEzSbZhkoomEN3fSPBontxljmMfgUH/wAMrhs7cBvwhogtEX0QawbwaIeRO0eGGRLES4gb
IobIi7CWUIN4gcE23AkUiLa9jtDVtCeFJ6FDac77wQNJmsFCUtQoGJ3L2wNLZeDP1ReWCeuIeoYU
lTP9GtENj0Ux5ENSiSnKprUDUmmDlVf3JLaUQ6fxUpIX6fgI1d2H9hVGMkIi0kQj+h8BMkmSAilk
auR/A98DEryU/gLCCW24E3gQkt0RfGUknkbf0nx54g1wrXFk2M1QsDUOceBXuBlE4+Sh2s5GjVo0
O5SEiT8C4bQ+88QJRi2HoZJo57GTpmqZlsmlNjKE+Sc8v2R6lqkPniSE4adBIJFcwyDJwhihxoh6
YNStWeUO7JNYV9mTSSiioEypx+yZrInyuw+hKpklZR12ujosJAqSTQ2IVW0n9iffCYjoQLMxj2ed
h/A0d8shuLFYlXtkRyJqh7S5Zj2W++BlG8mCdlpGlcNooa5FHkTYncM0hVUH5HiSdN/BOTJlDzDo
dPnZtHNSKSkih5JbjxxD1I+DOBiS+JJWR4ViTMk/Q1OiRhHTjRY8lP4PQWMRNCUNy02hxpkAVDPf
RHwsZCtj00LlpV5kVpVH36IRKecCDhYeBvl3I0mX9hY5fGS2nRYQip6FJmL8MgIryQybQnJOicNF
VJPtibJuD24/UGoKm3I0yzeVvX8GS8mFXfwMpPr8F1GZeJNFTIR2KTxJBMmJuGNfvglORpeBeBOi
8Csl1d9SVMoUii6Kiz9DdGUpIFSNjjlNp0a4ZBKRi6JhMWSijz5CQtMKxMmUdsTltT0QlZi6tjYi
QyGzCjfpIy0JFib9EUOn0Q0xAfsbLFJxjxD0WKm6mRzVaWPY9JLjofSRExUTRL2Dak5agiy54byV
lyG9VXRoM/gkWIsSsV4muhIk46mB3XbGGCt9zahon1d5GUycx9xoZz3J49/k8+X7PTodz2R/J8Oo
ooL2dGSPQojD8kGsIavKjYpfO/32FbD6IoxVdm1BAyyzNoTNkijo2ZcnSkwjCVfcld7Mi9cNcSbH
ryWdEJ6IVDSmscbyY9R5oxrl+CK4sSbJfQbGKjYrILKXYUlhZwFjOxSXMZEx1bOr9CKw05P83kjI
WWEcWrF5RA87Ppk/+/70Qi/Q27n0MT8wPF6HgYKLpgThtYgrNUlakZQ+Rl6SHgdNm09Dgy91dCBR
G+yWrBE7FI2bl7b8ktxCFYM6B4BNM70JvomEytjUEPMzkl6fgYvJiiIbr7m98L8hFuJwUKuI2ilq
TFGFa4iuCzGfkTomOUt6MGiOyOzXECUSNRWtClCf3EHTX3LEP4Kpw/Y4TIp2EhVLMQZTg8jCqmuh
N3y5f9FsggO6G7Js/Q7JutyK90R35HKy8URsI8lRRKcvSJtFZmV5JvOD/OyeVCOxucR5SkebSXOx
oyo8WYSS/IopHD7N61oeSrTlaLE6VDLsExEF5yKrTbwVHciVU38lN39hEtxLG6+DH09kTubJYwLl
Hsd5Cpzr9wX9RKb4S70JmxKNmjccEIWOIuCjOS7MwhQV1rh6NmQ4HlnRJ0Q+MIeTsmfoRo88OyB6
4dqS4VOyRCGyHg2QOmZHwLD2doV7NC7aGOIiS8oSClkyBVpYdQPCczB4Y8GRbHlYpRseuIMwMYj4
MlHdE+hB3JNPpGqFovxYkFLCpskMw0hcUxk5KXCSoVOSbLMY/SICNCjjRKhDWJIhyNvoUxgq6QiN
TyoeeiNMwiHfyRFrWzuXL7FIlUSQUybYtk+D9nRYcYFFueN8agZFPyLhQbEsigU7dmK2HXiPgQyR
CSycom7JfA+AJIYlV+RyBQ+EjRFETrkF8wgtdhIpaaHIpK4OhYSUtsZo0vx/wft5LmhL9wvfCc2R
+SDMROGKEnITUifsdEUm9DTl07F2BD3kRkGiy0bhexXL7qBR2hzh0C1vfojRJpeR4VP5ESVJPIcp
cntkJyymjHBkPx5L9zIGnhDXOnXwOsp+liTY9mMvOhXpG1NovrRjA2KlkOyhG2EwiRiZeIMyIeuG
hTEkhHoZt1nl0qmXxFGjyTZs/wDTwNzZ2Lsky+NoeE/geGaj6t8NwxjvjeBPj4IToeR0TISblEqS
mr1+SJYySUfHG6Y0H8C5Jq9yLIlEmcpog3P+YjI0THZS7XR0Q4b8lR8tNEPApZhKUhpNGxj5Z6r/
AJgccJaSwR+TmlLJR7J0kfUDTTM7JTI0QKUeRzGhPxKHbHtKXk2RCagq+LE3Jll/CQziuNiw2WPj
DN44cljyJJ5fEcqMjYTGIYaJMw98NFkBdCIS0bCkSYfuTArwdy34EVYJBp2KTzEHnlckem8fY0GH
JYTDRmWyj8jBj5LZWeQSieUyZ+GOthLEexnwSpgT7PbFFO1TLGqVQRQMXtFexgDwg/hvEvy+h1U5
dR/Is21b9yBQ/dSffMhf8IFNtVJdcF9QifYvCmI2f2GTvdos7DCljV4UNPYkvJVImCJiklN2PpiT
mv8AeSJgrKZMba33Q7MleGREITn5l5MhXQRJqk6oMi36KiU0XEs84mWSW7GKnZ7Hg0LDvnRMGMDO
l0Zdc+OUkt+h8bo2JcxNDU++H+TpdI3T7QvpQ8HTmK5ihJsvI1QJaEiE05Ek28KryW3LExCRwFqL
gg05lokSXshOBbf7A83Gxs8kP7DS6FJQP8Hqhm/yQHp6Ie7dur/gmrOe5Nqdf6iXSlK/95+w2bSb
HY7efsd0kzoU2lZsxp4HTo0YRkL+CbIi2rGII2PJszEiSyBdhSZE4Cw95Fgjlgpi0USnXDyMXhkk
mU24eRmDIbl3y740aXGVolDPJIbO8EzkiRqtgNW21eCJuj0SNhdwMi5tUC+0wg5eKFMTpnVKm+h7
rkSjVy5KVAlWS0sbyQ4a0wsIY6aD+ch5HVBHhPqjPcvbL20VPv8AZKLS2LJA0cLL4XtliZ6MSWZX
ogmekX3O+OXwYoMaaFTzEQknpf6RzsvBIGoax6VhSUpmz7SX9BKxq40g2lq9uL7r2mNJ0+B3pC1B
eOPWStX0LRjRiVHTfRPbgkVNENLho70RLaaKswn2K+HD3KNtjSbFV7mjSMM2NQpJJCqh9cKhRYsa
ENxFmjAkC+mOagz7OujHN+QnHKtESiVJjzzJNQPY7kmcEK+xe0XbkavK+R4LHs/wxb8HhplHnRUP
GSIh61/qJE23g9+P7FlcQoqI/wDf+CZ3DsQ2uiyOk3ZGGXkHKm6IpUO/1/Q2ick5fwQL0NsP2Xok
MTgHcLhAlnUcNGhcEeRECdGR54cwJJ2dBt6PIUDzwzQqYyWvlv6HriAgY0/+BI7pwfKNKgbkwQXg
mCbyg1LQeu49hZ7S1hkMokjYdRP3PBGy16ZkI2IkUGk1l/8AR1JTMKFNtV60YnbxkaUkLxlj8/Z2
LYIBychR1QcoK/yPHxTJQZJZ+BZQX5eyVu1iTTjycof8jjn5oEu3RPBpFFYpaC/C/gZSJeVKMK5P
J8aWxKhT0loIgUpOET7IWIbus7FS5KS4pKaYi2aZgyDFytkmHbhbXyKmCjDXcMfCE0qgq7pWSYCO
aiyhY/OiTw+wlvI2/wBIxufBGrGsiollNTPwJxgmBMh7t/QdkWhoVw4EDiXwkKhmxpcjweR4Xoye
+N8rJoTNk97HDKlTgbs0+J/FiUuFbI2QShfYhpw+G5ZsDtA6jMROBx5gV0bx2xxzb9sdQX9FwjyO
TXfmxuIO6z/vRlLEJW/4Licq/sHbSsdmYkoTkWR6V4slrtKfkOLI5ibQ7DA6JMnIaXN0YqvkdQmd
tk/c2RaLYbsSsdKZnRuSbQQ5kyE8mQswK31wuzI2kT9z/USIQxCXzOAjRKVZJrhcvAjYtI7IEKfR
bUSeRiqhuiDvI0mJMmyJMBSQevyIuYHX0M4yS8CwKsCXObvFIiKHTsSw8RUYR/qG7Ry/BNdZDLME
o4dMp47GVX3lv9wQTqpm7fRgoSxHQ0EsY7CfNyykzkKyhNizx7ljRmMEvyQhvxFi/iLqPhJMRAIn
zroovWgjWnBYJz3hT1JY1GHR8DB+BLonTWydN4XBYynA8vKsrJVLMCz4/wDYuUYD0XNwNBiKRtf2
Gk+5SQkaKDdFR0MrwKF7GzSzbhZG9GhujORix7Hl8Y40PHOibQkpt/Sq+h48lxCvQ8SUeTErLgV4
RZpYRDQ4h1aJnhSbjZUURqEg3Ibii8YVotKwZhhSKHnRIp+C9pehk5l9kOXC9pGTdrO9f6S6u+jL
NDe48sphPA8xMxPZHSA7bJimjsmetGUNnyO0fgcNI1kRxpEiwuKm4GHCdZ4MCCUiFw+HmqO0Rwbg
iyEP6kjZJvjfKIGNamQCnLIUx6D03kSY9ndEuD3kRLAuiPMZCzXryQ7s9lZhdSp2+6GTVN1pibZt
+WP9Y3w6X2E7meTSdiGmFGfNvkqm0taIgn4L4HTS3N5dfiC0W2V3nQuCar+SVSp7OkZplz6XRM04
lE8pORUDmWXYhsfeJyWQK6FCCnoSW2/0IkdhyXVKPLtiqXjIqdFJ+wlMqGLAU9jwzenBPvBitlCQ
XGLIMnuPJAT0KATLKJY0Hgn7MVbypIl9j2IakJF6FiBLgMgocqDNGzY8j2+iys8aMsw5Wfv60PiF
GSHFeSMtYJ0d8fP+gWROPvwmoGc38mD1bI0KGrFs8osqRfCshBQFxAnNO33BhTO62zuSyw3I5e3+
RkBtfCLAm6h/vuKo3GBJL8jnuvJNJtOkYvciHmJMgsF3gyFIzfyMo0iXOjAy0NBUxuhovQykmmO7
G6PEcSVORknjBBzkQeiDRAjh8wOaES2J1UGD58Em+Hyu+VkTvhBL8DxTixuxs7JPITdpdNPgijbU
iZ3TPUCfBBCmNjAW0iNkswO+44+R0RMs1HZUy2YYGyMS8+hpNOZh8lPij2FmxWgt9bSh7EL/AHqJ
/tPSTGQVJCF/kGYz+RcbAYq4k6Yuw7UNrVD7QzuMsTajBfmWj+B33RA7OCMEwzJyxFTyP+cUcInH
V8VEO+UORIlfsSvg7DgFH2G+xCLSp4NmUQ82yz8wPkfkX4DYow4PI7kVuGKbQQ8I/Y+ZG4FLaW55
/lzkWzRHE7Dr2RL5J/ody9vJrHd/75MiVp+iMno+6NeRZTXZhFFCpA24gmQ6nxwn88QnHzk0km0Y
9javQpxNex5TkoF32iZbFoUztDYBVJJpSZwqeMyZxTfYxDfOhSk5eB0nf6PaDs/ZDiWWYTE5Gm2S
4LE8ifAqGw7kMmGPQjGxy3gixRKcLRsXoht0Jd4NimfZNcPJk2JtvFDKE6LscZPY+HxmXn6JNHjj
XCydmxFiyvsNBW4IvsTiBaDZKjt0Qrt2KlVKMkpITBXgn0LDNslc1CtfoeoKmBSWekKjAaobAsOD
+SrsWAn9Bpi7oKOppYJLk2+RR9tITlVEe3X6QhTq0E3Nhhcz2ZlR6wObKfZItSI4wngdWZqLaYVx
uXauy+EolpZ7sMzsSXsdHmEJQl6Kg3DNwfAmzxA6BBWJQlUDtKIls8VDsmLDMbwVJpY3rI0HZjIm
IFfZgbe+WCRmSkOmCRtM3wlIuvp0vHEV+/wVU/6x/GX8ktI7TMfgMqKK+rkWVRDSJRZviD80cJVL
0ZdDj+xhKyRingbbs1mC8CmBOHTwIUpimMMpR2iC4zrs/uA6RMBLUrtgnGlM/wC/kUY5NtLK/wB+
iYRs+I/3+sSJOeEOM+hKDI0JsefY4qCeUSbGj0SkVfI0FkSlzwiENRsgWCSo9FexPhV3IlHoUjcp
oSl/QhSnMr5Msj9Dy1gyUdsWeF5Ew2s8K0+FIlSSmyhpjyqhrZBOfQ5mlNikwmBQ7h9jbQhS6Nj0
Pwmn9kk/Y8MeGJUZrcI3F+Q96hIV53gYpvEy2QZRUBm+/wCHCSf2RRbhIInG+xpHLbGXy4kTaTFp
OkWVyJYlxogaRKLrokhfJMUkH3iMjFHYGLsMjO5gU+vscebhUIfoZTMR9qJKZdEXcWEIJmA8izo6
PwCIU1fkxTRg/QlNzv4aPuCWJ2XBD08joYspYQnZI8tjIkgWZMMeRi/AWAjoRS3PDb9jv7DdfgtK
Mo/kUOLdJjW/uTCaYG2XssoZvn8AShLJfJ574WD9Q1pfAMfonQ3YTsTWSFDh5RsoQZrC0JR0NysW
tJiSXwyWTm9jIqMiYxHoiBvDcCmBQ87eCm/OIRqL0zErDgRtIkibcktkJtmMjbWaH9xpa3Am4MhK
dCTjBhjjoeR5F64TobqYMrI62SqbIVWJDIbMKTZrlFshEbEh8LPC+40Ki6dwoMcLwxpgcmY2y1Dx
15EDV2sFWSrxIR/8E4Eiy2x/RwmEWcvcYI6aQ03SEkmXgk8UqQiYr7Eg2SWWnjj/AJvAyDwSHdhq
I4E4PFCiYnyaQtsUggla0eEwpRyElN8BGOMCxW2TSsI+8CfcLGA3Klot2HhCIuqyR1LL2RRVND/Y
zNL0MS23hsVRNIfJiqxnM4WCVJouj7FJBxQL5sytj2ZDVxkN0iRixxAzb0LCRVZqfg1HET8zsTUD
6fcGWpNoKmZRH1qHDaZMkVM/BsY8/kkRjlSXJzjBqL/WKp4WhKROB7aFT9jaWyUqFNmi6wK0lXgU
tQ4foOSCfHQ7KS2h1xNlpNOSUpyJ1/cn/wDCUkRoWpgSbIJHmR1I2GqPYVCOhEWJ1gk61z2TZNkh
4KrA82RFDLiBjvn2KIZgx6Ert6JDxHC4izQlZq354icCM1ynrJhWRjGtIAiWsjL4l0kVIQ3TSCUI
SXIxzj8q2z/zhoS65LYIxQ3DGwnZdQN9jnNuhW9i8OINwjKDpid9DmfCOqGKCYyg7bYZQ7lkNsMR
FO6InoaRIPEiscyRSMTboYkomWeJbsqoOx0Wc8Ja6El5IhDc5bwNKiR2ybp0dBpX48GzGti08NHy
cUYQscNyaMPBlCk2eBuhZjsxaH+zLfEksNHgclMdm39OWajhaePpmCJE5gxDtLgISaP/AKIm1wdC
AnuSJqCbAmtUmSjpsSoaKFWfwHNjAl0mlRW4EX+xsRHSZ/gzx+yIs5QCF2ZY2BFISHS7HgdSNtv2
bkS7FbKDASE7JRgUzJBNWOIErMDf5JssLPkYyzoQ9jwJU8INQYzgTiRNl4MDUd1v9+eEPog3xFDM
SfcglLHRDfCq+HYscN7kRE4bI31/vAyR8yJblsbv2IIYRsSoSF9wkVAnQSmVlPI0N/ctCPATgSrO
2NKc/lCGjFOhcibgNgBXPSoEad5kzJhO1/BaB2CK40RFB0pHNGKmI8lHtk6wxOUdqE7sbMZt0xs7
5FBJ4KHHAhSE+LN4GI8mWTOoOok5IIKCURFseApL6Hc9iJphT0MY2ZNmx+DRvjBvnY5ix5+CIb+3
Mwa9j75fh551xv6B5++ZofCZDtBVKjGRjrevJQdrXgXvPG6EZ0yRaIscxBsRWRDm5MVcoZw49ieR
x0aYYuCF+BMiXsOLTL2WTnIxYUqSMrbGsDuWpLFH7YhNZwSmPMHgOx+RR6NVsjEOTZsrI33Nmx4F
LcwRJ5LIqVrj0N8PEIbh+XEwoYjEkl2N0NrdUIPiRGrM5Hlz+BsK4MQhPGejfCMm4Ij2iST8QszC
ZJukjX1pIq9KoSh49QvzdwIXRFpwnImkHEYgMEmxYS/QlWGipsOBniISvwxsFR9PZaVVmBUiiVFN
QRJveSLcjlJZ0NB0RYZdnssy6slflKBY0xcl6M+pc9uiRmlDG8n4CYCyNKHkhHodBynJ5sRQSh9Z
Ft8mQ0opEnAKnJKX4MYDSlh9tIHn4KmzKPBpGvohna2JaL+4jX1s0uajn0GZLWNB4EaehmBKBkgl
qZLlaF/Klw9+P0Ma8wIFcoHQ46BMRsajRBGyMVt3oWe27EJm/wAFri2KHq27HCyOlH5Em+BNOmeW
xIyNpIZGo2yKTbxxvNcNXYkJLakYSE4iXxpkT/wWD9BpfLRRI2XPY00voRtwlYyaSdCKGzOPJgUT
Y8kXfCNHQv8Apsoy5HTrlYEPIhyjaTxP/gbG3LZYzrIdQRPHoKb9yUJDJOhnn5HJEdv0XhD/AOlJ
MnkU000s4K+aYnebW8jWstIWUUwkniWUFF2xKNtSW9iOmxB82RkWoFFqV/kVNRTJvqhkRzFEPkcG
8ikWmhC9Ah/u4ZMEXtGw7RYSqSN8RDdSV0SbNEdCQS6EJnHFGXwN+ya5cH6wPhRcXJ3w6gTrsmLE
M8Bu3z9G/o650IeOI8CWlkRRhzNmn4fDdQZZJdDNpSk4aXPTIIUrLyMZoJxsVOBpMcsUkfYYZEqf
YoMGaglWjMae0Rh5HkgY2qQyvAxPAsyLmpRMXxUwyEMtQoEhsqShuXIlOTQn3xMEmvZlbMMnQ9hF
x+j3Y0uDwQ4f0MkpghNJLLH/AJ2NURaRFjzzNc5MXD5WBCpq8wQHh1VLAkfkV2ZGGxcFcEBaklEC
3gdBFQU1RomfmJJJH+Z4Jxpoavep7CmjmYwPKJmurFqZmtCbJUfYzGjwOJGpN5xKfuJZJpXoVSZe
h4Y0Ohsdy9Q7IQKmRyY4+hfmRMnglQ3/AAcLcFEtQGqTaR2xCgrEc9GQgnAngOceeHw5yFaZs+yJ
RBFHoWBsbl0b4nn44Vvl8a4UyNvviM6I7LyOK9cpKLbI9SBU+QYku5JadT2NpiH6GPwpIWpGKA22
BTOCT2YbwN1uaItLotUIVZ2xvlKIOm0NSQKiZNOckDA6bHhCiZKeQ/GReyJZsWSik0VX54YsGyDo
jUi20e/lHgiTOnCOWexWxdDEp8L+SZh0N3CJv2+N8LP0ZCQ0PlUhXgTiGjciLJtbHnyUHHlkWS03
ZH+kLMmA7apF7Z8UOMFsDqijA8WrL/37JFtzPg9j16HNxTYyhjUMkSWmBpZtp+6JM6nRexqTcZLk
9P8AAJXh+D7BjJkkJX5GsaDgqExRAZySMw0oaka2LNGGBRMigvSJyqMSTCJIETVEO4QlKHLO7gIr
ZG8DwmNCljh2Xi2ZGEaNBmRURvjZojrsWMCiPsUUOCowNQ8RzsVx9DJrhdjKlQooynz44RjLgIYe
GLQimK+vUkg7HkssDCtkbuxsJMWjK1Q0UHS3focyT8C58nsiBQqJNGSRnkHqqJZTCY0sdIl2ORdi
SyLLcbZ7CfmRZ52aJHijD4nYlLFciGRsZrAl6CpY5uFL4Nj30RQRYOxJtPwiOJ4yhXw0xbwaNjuy
tcSIMmYUV+h4dcD50yUpQxxECdVob+B57UKiMY3G3ybknpgU37Njg3vYcknFcZ1ZWLNkrHwmemNa
rTsoCVA92NSMis4/NRK5JCkDEyTIFkaCo+4mbbPJJ78TIqNlkPCyJuZgTh9k6j9CKHKcbOjcEyaG
YQJCsQ1KJYFoJLjffFCBqJNlSInszJ47NfRrnDFEr+r+iR3grBo7IjOh5N5KMhTg0yzYdZQVfnET
eM7DtIezqNmh1FsVkgoJ2Oo9nyhnNOFpkhSkEWTZkTI+yLGgyhWpkzZGDosYS7H0kJaIopJNWLAl
x4cPPE/R0IFShKGh/cYgdB1gahOuGZPY1L0qiPyaP4P0EYT8o25QsjGaDtFb40LPCcI+huXI9FDK
WtxPsc5FrBNN0Sx1/QpQkqLREC58cLCbl0VgpLoxGf8A0Q5glr6Howx6nWDpYiPPE9As6Iq+rB7F
kbTIsp3HGeImEEQLkkW/IVs9smMhKZEbvYokbqBuhsasys0QLEl2JFI8o/zFjrjEeiMElfYmizAp
bmSbFrLA/scLQSNjEom0mL0LIipFzGZo0P8A+GudcLnfPvZHXGuF+Am8qHFmTQrZaGoNLaLHoJmr
oTD7IMiTjFLZrPFMcHcPBoWRg57HJDoUdDwYKE0OkJ0KxIlCPJ6MIQkRYlFudQM8GiujVLRkqJZS
iBykmFgiswO1LQ4nBhyhdsDhpCVn6/4xZeGfszUDySJtJwsvogSOmR4EqE+x/I8HyVHsYUNW7G68
kjEe3DHJQ/QSUrdiM4IlEm1xYyQsr2PFvBA5HN0LT6/8IhHCUJjmk9rRJ6MR4GdA5Q5iZU/2PmbI
H0zUDCqAdKsXgKkY6QzuUTRHgWOhCZtjuxIqoQoPw0U6CviextO0JrhpuTC89CilDSTGNBUZY8UP
2WNqHJI4OhpRJKDKdiwkaoWx8fxyoJufpkZriTX03PDSUE54WGeyJ52LdceCYjMDOP2G4GT1w7HU
iiA6dolhkio4EqnoYThjcuuMuEJNJzZF1YPfiaJhCt4Mv7EjGBnoRojfDdGGZExWsiYmUT2UTBkL
8CEtuWjZcQkTx0hqzRHgaVFIefowPEkwPFeQsOJdqc8I0ayeiY+w/tgn9cOIV8UqiY2hqzaMIQlH
lKFVNQUfpDqMC0Mu15HqJG/JQ/ckNoE2jSG5zvQkzbEULvwSgwwvRKvoNYqRraCnPMRsZik8jMik
/MesLoJ7HkZQUZEikqHQ+WXRsmEMZZGDZxoLwhswZi0XqSoL2Xbkc0tfAopQhs/BgfoJzaGnFBJz
LdiK/QokoUqZbyDFkTqxYLPQ1bPYuGP6dmuIN/T5IMb4WBmeN8Es/Iw1I9GSwcuNeSL0vInZKLnJ
LJDfkawKZI5aqbEURIlQldLoVlwtbGlxs/kZB4RBCr2LafCdFJeeEENfUjYqHnglOSGQZeiJshyy
LNwbgXkcllwI3mRYrZs2RUiKL9uH+ZiIopHgg7ljQdLNuWYfC/Q6Gp9lt+B4jj+Dr3xoSD4jzhM0
eYx5UNoYKQho9xvBJ7HQ9MWOlohLQr7JEknWCGsSTKkYnFA5rrRIyQZBp0HF9OUxSWX5LQ9Em2iG
KzCDPwKoFlonB24K0lo1g8TIXYmEFZEQuEssrY3dnaDWc5FqMCG8di9R4zY2WtFNdGiKhn4YyRkV
YQlg8QlJkSE+zKs8mxCiiKY8k2a4jhsXK88aHg74vnfMCzHwInbnYskPHsbhe6NcJSDYsaoszfon
K9kcQ54X3JMDVaP7nIzlMMiHan2O3P3NMZzDRNJuBUVkZbAlBJEkYPRgnjRQ2YG5LOuUm3x8EyvX
Ew/InPFCPSTLhZOfPCZalMz32h5wPCeOOjZuxJtCmSvJ/o2N1A3h0rMhd8tlyRHGj5gUmlmxuo/Q
nMirORVJeRqQN0uNDw1YZjqlcH+jU/yQkxPBlBUpkIChol1sQ2rtb7H4ZYfocZMZKHCguV1JbFT7
QtIYEKTtE29DpGEj+TJEphESR0KYg0sw0QCjZKxS0JqMha7uCZ9HkorF22Jk9k2ENYRfcDeChHp6
IJgb9ltWxk/JDsSwOxYHXL8c9T9My/fLPHEc7RSdOeGknB5EUi88PCNiyO0TfkyXGTGCZdslZcdG
CB2LEXqFPERPjIsjJZRLVb0N37HC+6yGilTSg6oadjpzgxp2yYZsSJ8CsiWYJ24Q1ZF0UIPRH34L
Y7dELrkmnFzX34NuicEiY7GePblGhvuL9wu+tDpFPkYhCNrBspPPE8JpfbhvqT8GjX0ZNHxIsCDy
1A6YvyU3Z4yW05JRaJafZeE8jxbsWWbF8BSMk4n4GavJQoJ6yvYm1pBjTVHO0L6LtkjLnCf97MA1
kxYzpQSDyi46Z9uMFxRKRyZY1Y6EhJyQ5EIkdzG+huXCGp9Dyk2UTYSkgpUzKhpyxwLxV8iSGRBY
WCDDisjlRCHQbENowkSfgSsWQQPH0zXGuGRzonsob4omybMcbMMWXhDQ1NvjI7JiFsd1GfY90uBY
RBw7Y2pwh5YqYt4mQzo3ZsXgi8lYEkAJsTK9l7e208DiMySTZoWREnyRwWTa5ZF64VarhusE2N6G
7riJyJP45JBRg6jBvHThjwmaFYb2TLcjc4ZFBsd6HnBC6JdcadSzZ4MDMZyaNkkmS6JKDBRZFCYY
3JiE42KrJ9krwtGH7TfgW6XRGyEIWgyf/gkhzqxzeNl2sGSgdePBZNbqC7MFYefQat0I2JvwLjLH
DsM3IwGKGLJODMjEDJRSJNmRjcZaI508EKoZJEJi1OCdb8lmYXl4QpJK9aRTJQMTUNbPMMixWLPc
CSIQ4Q7CiHgW5HEv2VEc7NG/ofKyRTg747EPI+W7JJ+BDgbFga4yMaJDsqmeMUNYEk8Fs0cjyRYx
ug+gqJYez5EIidiwk87MYs8NDJNS7HG1eSePAvpS2Fmi+YEL6ESJUJKxIgjJRJUYN0PIriY3zUOM
2TwmBOvogmF5N4NcLJsw54eRmuGTR4GTpWZ4GnZEj8hJQJnBUIFYkWWZqiDHbsPARcUqQ8uyTfsg
pfwKCsdNbD7FQzFsYlhfkLRVQxqaciSPJDw1ZLypwMpSeBymtLclwOiDZVMCo7JsaLyIPlLJEDp/
kgyBHPswrMtmIDLkYy01oolUFpC2ow8ClRDCkYakgS8iFkikObo8whyKxuvPAyhRzox9Wx450PnZ
rnJiIPY/0Y4g8wVcQkJpt0IKw4lAyVHoN5qPA3gWxIvAzECdT0M1CghGhFgYdsjVlLybIqRyU0Rc
sOujwQyLNcaFkkybF6I41wSPgSZBAyNiRsldjvA1UtiykT4Sngl2ej2YOtcQBFKCfzxhmHdkBRsb
HQlV/fhqhbEVNjcuR4K48GxLNUYxv4GC6N0KIko1Y9IvgzhjdTOBIGtFm8N0MT0NCtBOFsSSp+RY
kTIbjGkZ2SYpZz0GzK0YfD+NCLZjx/IrKBtE2iQRb/goci4hJLoklfeNvaRO9F/MWrSKEgQm4fyb
GdiE2J/KMVeIXYukJdLIvbV1ghjJpDeFcbZFwS8EjGRi+ojeEkEOQ6wdGGTeSJ/MXg2JixG54R45
2Pl/Rr6dswNnRsmoEuUuKhk7J426cj/UtodlKiHrgsHaBVKaNnZSY3JuRvsy7fFp8Kg69898aNCk
StUKTZgIVCqVx0MWzIbE/BM8RYZxgQsWP3xS0/oWBNQJ7mx0ZK0N9k2ja5T+lZ4Y+Xo0OvJAFSiW
xUqGocixXRnTFEClaLs2Z5GjQFb9CUQ+bQ1EYFxf4GlRQ2mRtcIynTyUnnBqpsvgTl1tvKYrURU4
SxVvFQSQglJEJA4TMNpljXNDHqj72Zc0jRJJYGdg6tj0kTDSInTYsTvMZSlF5dCTy3sUtwTPMjC/
MQdNdCJigYf0qF37BFT/ACQjXCRtBoTx7ZFnD7NGxdkUO/3w19DUmOev/j3wlB2rhY4KzHkr5B44
RsclUlALCqxv9QmjQo/kuUQdpMhtKJbH+RYmRsk1IhcO2RXE8IYmJ3RRquHEIRVH7IscIcXwmKza
xdDmJFPBiSDHEGzpEyJM81wsw3HvjX0Kx8aNnUAsWWmKmExTWRApLokYkn4G8llWKKr9jR+hWQNJ
oU8I2UQOyJQZOE3UgRuC/wCKAlkYETEnkkUlKt8jJ2IPQqptsMcQsr+BpQ/Y6U6HoO8i9WS3sQtn
Ui/g0UP7ieo59yOqnRYG227OlLFpoTyIWNJ9/wDYJpStsbPbIpiWaUXbLU5flGLReWO2+EeUQNdC
SxUxJKNZExP5FKfyShMlCaY7HkgojjGRjniDfGONI3wsjiPJXLwJBkcrJPyYNE4TBNPyaJvDBI3E
hZKgqkOVKkmBMszxWuUJo2Q+EaPJ4DRhEz6FQkmsMpaJK4WZGvxUCagnz8EufjhIeT1gdux3gJbf
9csRxlpQZYllkiv5PnnyWjUEceCoofknhBkZpV/Iz9Gf9+C2BpMWujwZUEtsVsalH+Boo+CORAj7
mVP5Gpc7NiVjxVsQ1IyLYaTQVH6GdUl+R47I9ghBULfkZGtbLMe1kV1YnEjCXJplZG7bE03kakla
bMgSegpNu8UmSt2+xB0R7xoVgv5FEh2wkK+LkeS3JB7RMfADdEl4QvMk0phD2ZMFBRWNNholmmNJ
lkIhQ8YsJbMOOYsSZKSM8LjRnh8xZlyOnCKIciUMScihPsiDvmMZMZrhCwyWLHMtDSmS/ZEsk2Nt
kJ8PiMFyMl8JoVPoQnZI9BGkC8seSIJe9ikaKcQZWQug4ljmnBKwJzkSILElUgRFjd7E84eYGzNq
aPAeBjboU3dDWKLYSbl4o2z+xCmHhDet26ZI4J+hGrYliGec/Ym/JDIZKehJKjXwKqV9QhvNuxzR
D+xA4gTnEvsLZNfwXRJv+sCk9RNFVNCJIIcqBTzAmgITyJ21B9wP2GESiqluhIlMGhQ0hEiafcnd
IMYJFjshMNnlCgy+w47GoDJooPBIaoENSQ2i3/RDbHFIeJDSkxwl0P8AYjKb+CLLkNQ4hFvjVsqQ
5TThmCeDy4Gdrbv0NbNl4FXiZaE6BnnIuUl6JmfogHyDcNN+UGoUh+VRI/wWhiZg3uR8ES2iQnKI
DlHiSnSoFXA/9mTJMQ16IukNJ/8AAqh0CcaavgTN/cDQ8vsVTP7Dmmj0Y4u8DkhiHSbfKH3fsf8A
lGZzrwavwFMT+x5f2PN+x4H9hNiH9hMS/wBhSQnk2EfBCsvsKWmSqZ/BJUkDJJJQ7YINDWhrhsOG
/BJUTzCjmvkTTyMk/AkQoHniprjJCY8cIDIRAomzAnLwiC0GlxMmbJ/B2agfRboVUJ8mFZNjUMTc
CXf3NmRdh5nZ7FdT5P/aAAwDAQACAAMAAAAQAokD3Kw2uSS5NpUh159iueKY2a2PzS7/AO2uFukg
ptlsmpvtqvtEupk/720hjk38qhiqntPnouqozVawVSzkTyXbafWRupmnqlpktl+ggspngtlttkui
rhy+zw92lq00otnq1n3tvlHA/wDNZaL5busc+ea7aAITyLSgjBA5DS0BbdDR55eqb8fbIf8AWz7X
2qCu+Gi6ie2GfbDnW3XPfijrfmE0frOTvTJvwv8A2vghlwln+vhltCnMDGNqBUMicaizxz4VWwpq
VS6ix1974zy24uvym8xyjm606Xll0piqtrrt4rN2ZBtw39y2x7rz7kq6hjqtaTwwAEJFEGMqTNg6
dLbEUw2yKv7Wx9pmwu0izw5sg609yxwP26y2Jlkm0qpqv1bSJCVepN414/5um8oitn/sgpJ4b7XZ
ktBmkiDkjKTmG8c9Fccyh1d44ukw6ep0/u5s9z/+3/x1dotqujr1ro0Jm1oxS6WRbT0jw27qiv8A
YL8Md6/ccus+BP0N0n39z5XnQkRm88XmfZcPsfMqLee9vvfneMJPePdTap7rpa9sYpPVJ1ZD4e8O
dxK1Ucc+4+Pc8eceILMs/ud0jkIAWUM93cGs8NQ1jsW4SNcO8IZJq8s7P+evdtO9bIb6o557qduL
Y+ROjMipoFqavY/+8MNNucoUeleufvOve3nGfsJOEt1ml27frf8AFnwf8fnXj6mCWm3r3nXTDzrq
OSaG6SeS7L8MzxcymSYi50x20kXEXaSiPfCHuXBja3XaxpzbwnvJv1oTmljynHDz/L3KFzLiTinO
qeKmFL/3rK+GauOWaSOP4iuhP0C5EieRBcivjREHGy+GDHqKSG3Pv7CnvPrnqhtJBZiDvlNOYe5O
T3TEmGaSbKOW2aHtJ7bj3WaqGSuLW2vnMbsDrBt5zV8WT7XXvWjmCny7bzObHr/FGya6HQYpZzgT
wLhA1H7XHxo8Vazg6KBjCKfTNrJHBz9F/haOmKyqmm33oNZIjhi06UC4O7ttJP8Aokqw73oh2x6k
huxvDddMr2ceui6Ync079qDFPpytINH+6z74an2O2/141atYsvtp90tUzfIQLaaxP/8ALMP8XXUu
t4Ya9jsM+/vudqds7sOZ4IIhzWHMuOXS85DRw6q5qaMb+2ljoTa5crBkeTzKrIYIbrs/YeJQGvED
xD0uhAZzvG9NJ5IL25u6/u6Yqoeu9+upOuG83kE0WP8AlnEMmWLfKsMAF02jC6faqL/DreC+q+WO
GCTBy6xaWvFbM0KtQbvZJbr+TuTbnqqWiTnLHnejLXOnZZQspll2J3BBHTATjnzwX5GPP3DcU5Ba
NAP1bC2aWSuSWq3UyqEPDb+KTYb8kh1zf3HWyPXiqK6nnrb6iwwrzCfUgvgYD9B2DtTgt+32yad1
foxjbV1Uj6RvMMqfKm2iWSlyGY2Wj2AfdEy7F+KDZrRPzzKqvXPO7LNCG/XCL3jSrTPZqAtZfvBV
4Y1thgiaEXtnqmwZuXT/AF3qGUxGpoirtgkmt10hIBrH13rgCrR0kUPxsqm7v41h0i018682xux/
6754yfi9w5M3c5f9/sv/AHV688c70xS8O8hmGCDghGc/j5rb5o4YMNcgiuRNnFiLkVQauNOIrrMP
+ttS/wDPKym3vH6Gmzu20KGQOR4WAigHq+ODHHSgSdtkVsKoX6XZW6Svp6j9FnpRRBhr5gU6JWDj
7ee3f/X2HGjrvzJF/jCPa2b7GKT+uyI0ysyAEMq6KXSzh2oaujDmDT/smuDd2gSBRtCZmqNkQ8SK
rXRSEk/hyRd/3HnOGOeD8L/nzTrD2quqTL32vjL2SS8SeFyNP72mULTV4vniPpsMpOHIhEb+/wC1
flkvDxIbBKTi4VHzFXqmquelPx7+9spnS83q345MScWz/d0fht/68loAiwjrxPj1O9vMnguiiQuT
v7u6YdIirGk8HzsaYsUXsc8C1vQXZZ/cbUnbDJuoMTRy+ayjxi0dd3z3rbklq8nm0u7164t58zyP
9ON+9vgxJSqG7kGFDk8UYYv8tFzDwbSfM+KGP31dpFLOuhJhzuL5HRdJEB9bj1Yxybs8zlEBnrj1
73irt5149+8Nu5ito8IgVvvD9M+55G697Le2uHvhkvhD9cOs0VwnLc1TVS9+2L+XP97x7m/Xt4x9
116x5Otmrr8+yqmlrlPFHkhgslzfqAfpv1WjKPwrIziX6KaKNSi5qd1HipZiXUeqtBSmvkDrMB45
/LvWQTu28n0+6x5srivjll8xjmokfpNAnmUzptGHQZZTX2JV3vZer9n3DySr0tfwBPCVOC82liUl
ewW68CQhkHM547op/wCt/wCmCbwrvCyymiqP6GOw+d0ECFGB2Nji6jJJdBkGvIeIUB3tPSGr4hwo
59ITL03EX/t/hRB9DyPOYoeUh2qzyT/PPHT7vWcCxp9SSO+yXkhVUAkOWjfhqmYhcvh3sNrnQBgg
u9flyRKhrmgJI/M52YMzgYkaLX/F9olc2RN8ky7TPTPj/wCxqVKTQFYSjDLoqplvHGEJGNnfQf7y
a8kMqwTJK5zK/c1wgjvVPQVtNdNT/jbpI/J9nBz4oMeimDj/AB2aJsfsvPNNNRijPqIWJ1pkBQDw
ZLLEqinhShjGHfRkWI1J55I0Ky1fxCW81yHUYYkj5+w6yK1+TOapKiCFl7ixoBfPlqsvt+f/AHdw
As67ITNCw+A4q8ldxoQfu0vxV+4dnlqzGpI31A07vbIkGsl84hSaiz3Acrnc8p5OcvLCjhF2ZQOG
ZD+WjTWlWXVuq97eQRekYGsso+i4o7nqQ2amfwn4IuakjUC2ub8BmA3GE7s4hAvWPqKQq83LaJWH
PZY26uCned13wZWruE6gAuNi0Xb4FSMCbO65C0E4g7FztOoRBn8YwZyfii+vDFL4WbHw4yQoaadC
2lYjWgLDVMvO9kW417G1T5EZc68rBJ+EmUBjQcveqN6K4Bm6MYiYoaLHe10EO6iuj/u7H/8A52q5
RsR1eeRfHUe3EaWvk6C9s+ON/EgzPZRlH0GKvCQki3ppTk3koPQMafbjcIffoir1EmtU/wD99NZO
uNafNcdb803bNJckdKikQcxMR8l+1MFXlL2yw7zkXGGMx2bX95elQ3SQ777xQXom3qX5lbfQKyAA
GJ8ZNbsrMv8AHbuG7/zr7ebhgS/ezDe+e9Vc19VsAbzlQbq8S+g7ehDAV0lwHCnDPCTHXh6HjBGd
KLXFmVAOiV48JaW2z3vu/uXn7O32P7XuusasDAJkWGKUB1I1La+RzbcD319nqUTkKs0yAfWNJuOP
MMYw+pj5X4Ex6jXhJD9oW8KEduvyC7bSHv77Pp2HrBbH2pfACAi03YFlLkNkU6ra64ha3YaJ0+UQ
QzM2nCKy5Z//AFLH+boi/DPCtNgbmdiQlvH3GxcWp2wy676yvEx1qUqg3XEdnMrxN4jMsBdUAIPp
I9s6KRBVOt3otOHgNicFsmZvLpXqc8/V2sJ6YgQITJ3esmuAXRQn3y+o3+rqBv1eeR8p01+53x1q
59Of/OM3fYRtfG4G0ztDX60KZTlSkomVgS3kqijiosd+RTd+s4I/LMANOudwovn+40h8plaveVPp
FO0YeNgdohS07DzhCqqPh2QPqY0dYqtOJZNAfayxpeebQ5C6UY43Z0CvH0M1QnFnPJHern0P17o1
2/s0+ppHjbDrbJzrir1/eCiv+sEgMvBQKd8+l1iPTR7LmMKr35wifJRyiZu6TJZHXdMFVmWik8C3
nEIELgToy391x6650o5qiWYTMCl2Tq/tq1j+E4uDt9gaO0D20yHzNBIMmH2p6zyt7t/Je1A3xJe9
CA2EWICUqx5B7atULr5qp5/vgn0EFWk3Fhsb6/QOuh8TVp9zjwBtMcvxbI5SDRp9j7bE/wD9dsZ3
NuWRWtKildFcKXVgM8ODpCOsHWl2yII7q9J5J7Q7s8qNpbmEC2nGZzf5UyirDSmEGvXB/wA15MLr
C1Eqa7rDGmtqfVkQumBFo9+MG0B4hWtzuCm/9aOCI8SmOSz/ALosfA+PEQ5gH0xs2yNNn2Wjbk5p
lLaUmtKJLkktz93i+66/wo2nWSwr0teKebDV+46FC8GQFIzorP7eWHy3w/yU2qOGl83XOO/cKZJ5
RoyFB+Si1K+V/wA5YNQDW77Jcss/cc7qJOoLYRg+XLC1QOfjnMjiMuMyiVLJb/BicgWtlMkVs5m9
A1Vka56v98lYGoqI52ZdS/8AqiqG6HK2wSzuf3n/AJ71wx87pmnBpfYgP6uzYc97XwwrFVWbMhXy
12kT4/WIi5mSa3ido4ZO/wBovt3NSl1ob73JpOxfN5gSaor76+/uPYtbZe+rpwwBI8q2QvVRji2U
MVujuAVH9VLvJwaTXWNvYtZtTvkbx2Gu6TECYVnMsuoKY90N5mWoHcQ9iJoP+dNfdstbtMLUXnw6
17JizTxqxNIqFcz+KhcEP+r/AAQ6SqGaiqChpu37yvpRG1+Eg8oVbw4uOyuhz2uCRxEF4yGb7ufr
LzTj7/WtFlW9p5q/gcqVSFczaCxQ9b8P+LXCCm83iGvaOWyRrRAe2m8vnBleDuaRyioAPSG3CWx6
7EWw3+anfOSOznTT3OW9Sotj41HaO+wuuiJ40V3PqCVBlFvMuezqKmaieYkw6KgYmqicu3VJGvu4
g9lRQ/E0I/VOm6Rq/SPzSibLHrTbj+e91Z+NOwPYGcZ5ZXJp0mTiujmYaYgonsGDn262yxXNkl5+
jQnqNXi+ux9VJOERAEXJCzmWteauHGaG7vfLv3LuvOSCcjmQMXLIEsyuEypjWgTULWwuq4BPxDyW
KyW+v4BJKOo0KC8oZSdodNShA48Q0ziLwLaoaqXeaCKfXi3mzHryOmTqmh6CMm6tn/SnxvOanwGo
NfLCEIX8WuvPfLKqaw88ssgxFziC+29cuB+89veOgDkR63e60GGyP7n2Lra/3PiW2NWTGVPVyyU5
kbyeQtfEUTwYYnD7LHFyKyTqy6CLSBrt49ByDafKFAddSHfiYMY96bgDV8ewrX/jGHD7CTL3fueC
u2zFHEfA9IDi/TnkBdzZr+TuXvFoog6irL7WfDfzOS8g0Je4ZegKxnZrW2fUrVzf2SbZcbDau+DX
jHbiSrqWSuqa2DEI9R3tmdLOUqDm9fDkS3AaC74x9aiiHz+qmu+Wr40O3D3NOi74L5syy7lJ1YI5
6Ptz+B5mv7rvvTijeWSiiWOyjV4yOR4IX2rZeYjUnZOVvER+MrhCOLyCfq+n3iuH9ufg0JkdR8Rw
ALl7FMw0yaE8oZQbt0a/vGzjn2fzDq+27HW3tpFZVNJliH9K5FWQidwy4VqjYq6hG3HP6yCLCCLz
WEYPe5eKIP5c3P5FrxLqOnwyE+ty2aLrHbzjTGmia+KLaIWc7c3hGpgCggbx7OMg15wZ7xXcwmDO
vKym3vHTmO7dhjDYoMCALhBcpnzDqoe/XmLsCrOQgpLDTnrGWymaqOm+emXgYW5NEBLF6EFihlCj
6q9i5CEpwy+u2v7zq7XGDzsGZ5kwS3UA1bZWwJ+oay7yGW0vqVgffb7KX7euqSLT+1ghCOH19Ixa
6O8iHLjr+Xj4S3pLmQI8Jzamffrfm3P7C3EBirsOSqmROBYX1BST5NLKohW8aDxH/DTWqamaCK6O
x26yVWN3VIB5x4YMV16O3nUj5xD1VZgkPj/jFz/DDPqSYfAx9vq83cQqYvYKYd1OrW3Pg4b9rLDu
yDPCiiqeKKeCSMADRoRp8BntP5b86/8A/oz+k3dWjTBn84t0wr++vt9ilvjBasF4gcbP3sdTKUGC
rz7XjGtr4gff4dhrgjrttrskomrgdkX5lHAWk70odUwx7ycUdeddiTAgwoHQ3o3HHwwv4InPgA4/
fowgHPgQvIvQ4I4YgwInvnA3gffY4wIoQI/QPPgPvnvo4vgYQvH3nonPIn4X434H/wD/xAAjEQEB
AQADAAICAwEBAQAAAAABABEQITEgQTBRQFBhcYFg/9oACAEDAQE/ENtt+O287bbbb/dnG3Xz223/
AOL38b/VDY+vg/zH8u/0oXyQOmXqV9JLLLP5vlv5c3+kyyPvJd+cEj/Wb8H+d194HPqAUJ9dWQR3
Dl5yfZR/Vv8AQetjHhGOme7LAmyBkmL6n+oPZ9/oBNmQ2a5GbnBnu89wfXBsWOnu6PU/Hf4r+Y/o
BvvD2L7toWyleXSi7e4TyUcewfuSRP4+/l3+hyG2AeiAdRdIDXCyBkB3HfthZOxn3frPt2P6cPzv
51jP6SJH6Mt7ljEoc6iU+7FIzIZ1OQbRJL+N/mNv8XSGdfhHUWFkr6I9u0/d07hWy7cuo6RPkuwf
G/3fXuXfwr9XQp+oV2JB9Z8CyUeX3+pVzbXkaQEl9Pjn9Vn8Dp1+EPG6+QAn/sALfQl9Z9guosLt
9nnJiceWj0tB+c/rzrtl/D4bTbgiqv8AyIs7g4LdvWNwiClVZHfG9/hz+nCx0nFnBuhC4ncBqwNe
N+17LZnA2W/i9SRd6/ccZC8sWJJ2TVWds5i67/U/Xwb2YdQkxJfd3jyA8iG+b/rro37uk0PcT0Yf
jHLd4yjgQRLaTqM+2bnS2Y9tlmP6o+Xacul9E26+8+wg/wC8uB/2N7EXIseXn5sUt7yTHgcLbs7k
DB7atWwOrbH6/sfvq/1LWNOXq7xkeraUm6Sc7ntSd5zllnwz4FlrZ3doZSnvqZdU1+kjWOxZJdfx
n87bfmOXaDXC7Tu8Bj62YzV7ne7yHAe+y67Z3dpUme3tiyyxzZNjYBhfd04G2ZfmftvQWDWdax/Z
rwi6nu6CR2dWiPUdDacFhvfu7/d3987axj6sv1dqQ/7Sw8PLYg3mwezLrz+jPxZLPxZYWYPfuKas
P7s7t02a3RAdPgJ8v8rb6sPqcekN8If6kg+hBmrIYQm+7XRftgL6cA1l4ZZ/Yht/uJ1LMt2WQlkR
XCLCZ7eXhmx9bTPCb7Y8x3aUd3hwPBBJfVJdwCU92NnwMurLP6U+QL0Qd32G+u/1iyQO5TJhwiwj
cj2h4JfgXUpw8Ww8DLYI6SZx2wmXbzh76tXZb8CLCx+5mrGT+SFnzE9F7G8szZFssEUVbtaOzrCC
hLLLOMgmfb0w7wfrMX1eE54BhLrOS9y3jOD2LJ1PXBdc98Dl/qx9fzH4Bti1vJb6uehsu+wWMj/k
RzkDyE8e2SZw9kZGNvCeJ4XsX0cn3tgXyH0WTBF7w6lHw21tcmlv8vLLLL7USywlyFF6IHvcH4R1
5ZtkljExsWXVpLs8Hd1bJO4OuIzwsGWl2kmkg9JB0R+3nLLMvY6v2nUmflzhPzBwWTMPDdBADOdO
Qlzr9fMTq33iGk9TNm3jIg4yPLCI3aWFeNwtOjyen+2dR3LvCCzvj3nNsC7W/wAZk9y3gY0JQ48B
s4dfPPmnLdfJZLnA6k3skyzl1aWSSR+gR4pd5fgRbduVt4xYvseEuusEZ0OAfcTF97Z1bx55CY7+
NOjwLfIggAJhmQuN+iQdHxz4ZefJEBAMJeHLvAT1UOodLInE54d2sfVKXbNqTLfiRwSy27wB/wBk
5X0PLLxBrsR1wX+QT3w99HHk/pLZD8O6ZeWrc6b36sQredtjfLbg22zHG/BZj4jazb1bPBwdU/SG
M2uCrVs4wnT1w5TdOHgtiIvJeQYnX+y5wsDYddvAifODyC3hx5Ahwn7t/UbPd9h+DW/VBdDqd7Ns
bPbom6pnpZ3j+RizgdrpJLfo5DYwbMFk8A3QdwvJ/WVY470imH5CGGWWe4TrMrx17GO23XWWW/aL
xwPUd2TDe5bG39WvW++p09thnyxzZCH3CM+FpwleiV7sHUvSAO/UjSeH8G8E8PpEdWlkFkdcMcI+
5J5P1Sn34+sgDC8Y4z4DDbst8nLuZQfqDP8AsglyWI+A+R1wuuF4ZH+y71GO2e3CP7tp/YmdMmfH
fqM1ZmltbENHIzJx0WSJb3hLOc/FsH3AXT1k/J/SVKtfuU/gDq69nh9+Zws7mn/I6IIL68BwR7KM
HdmvdkXSNW9ZBncl9nAce4QfTH7N/rJ+mQ8lSereOyEPcoL9yLo6njbbdn8w5bb+ULAnh4J4zjZm
/Ud2ZbhBrWXggmI7Z9si7Yk6iyWGW7DDjIkn4DCJDttupt7jDs9u31weSQWTx9fzPUNBeEuQzwfF
b6zgJZLrqeiy/wAjlbpHvgjt23q/e2UNQjqO4gn2yeA/fAx7aNrMUftb9LN8uzq7HVmRM22Wy35n
Acv8H1HeBd8b1wat7yeG06IP/EBM+oj9EmswgmZj23hjy7XjHXD3CJsdXa6ntsksw21ZUn3bADlc
QyHVpe7bZ4Demy2OD4bxs/wAtAXg5+AQ6hPcF9XdiDYz7tHvyYGwZeHGcrby+5emJZdjq+huxLhG
DhvfIgi0zbsw1gfVnBDThLGTJOAstssJ/A/nd4Qu3aynLbbDxl5Z9PYhjtlL9wbZf5MOFtnk+ll4
jgZDOlueQ4iFoaQ7x9RbcHCx0WLEVYcAO5L3acRjy8bdOP8AnHp+B/N2L5AYcfUnjd5thhhvbPr1
GPZD1a23t4XheQby8vqGG8/X4DLdQ/V5bKQ+Ms1e/luFqhHgsHRDsMmnLpG3jzsOW/N/Iiwg7RcI
d8vJbBuzluCOu52Mu/uceWnlmT7D7nt49vI/cs8PvD0RPl25ONtl3gZ4B1OveQl1suoso6juETzR
vhXGPZxvzOC38a0Tq1bLbNhHfcM8KMWGTh7N0IB230ku8L8NgzjwnhYI036RL6lbbHGTbyWPj7Bb
93oyZBrFYJxaNv2k+yTvCaZeM/xNGvkddEC8FfuQtHgfaJf8y31KQsYVZYOH2Dk94Jl3bJHBe5eH
jeVl3keuCec76nrgfosE+Xu19Sob03ZpBMYX3faziLJ4z+Eq5M4w9m92McMGQFpgPWcnU66mzj74
DkOCZ42ZW6w/Votm222X5Hw8OeJr2X6nhFyziDhhAMC3WGHW8bxnAfHPwBrkIyNeXkxZK23fJDu7
R5Bnt62HZk234HnByce8Lq2yOBLLDDjPgsvzLOXjZyPJba5ZCS+7/S08ksYF9X13ktvPJ8C+/ifL
7k3TS39z3wG+pTpOpjC/S1bcJMWR7PBwHUx5BxsN6smHJbbnbLryTbfwnC/D3b1ZKerTye5OuoR5
Llv1OFtJVhSyWfDeN/Ho5YGcHH7JCQRvvZL1sp4lV7tO7J23aY99xb8Dgngm+7ZtveM7l9fnI61J
8M7ZIDu1QogeyZ2Q6yiTQvUOXuAbLzneTjqfw7OzJMb68n3eNhvd9WfuMOiUsrLptvfLHw2Ytm34
bwufwT2QbBBXkbqbJ1KLa0L0W+uA6XdBDJsH9X13cn4nG/iHC2MeyXoktXlgGwrot7rY8YZ3bFnH
s8Pv4kzPvLBM/wAEiIw6Mj9X7RY6ltGd31yw1whP+8NndDeJRhP4GPmdbpZ1JPgzrYfW7Y3o8gp0
bbD+7/b/AJw8Jxfb6jne7ePu3nv+DmcYRSdXYJJ9w7vGyO3A8mBCyfL0RH2J24vwz4P4D98Z+rZ5
EJ6vIseg9h53dmT225F5Guyw+56426N6nyLThtjjOC2fPzkvJafSews2l3brwBl53bMN7vEftBL3
cYbwM4Pvw2OWPn4twty2/VBCNGEF072P3+52D98GMS3cmcvfDZvqYJ6I+Pj57+D1zki0gw9SC90u
oYLEyO3AOohqd3d7JR1wn1jJvC6+R8A+bhIR6vODbm6Jnp78nDk/rlNsy9+7s4bMEHfwDPsS+oJj
h6/gC2O+UWk5xl3nDcJbNYSHrDjs7kOx3PhD33yZYfhY+Y5Gbp9TG3sdx4ruxn2T4vvjJBCqfqXR
3bt3CecHQ7Y+2TYgb3IxsyzMeGZe3v8Agls8Ht0iny/7C8ul9RKkq9QPU/rPbOoS7z8LefgWQF1x
tt9lex1mUj1AvUOmfYP36n2/RLt2Wst23cGSXS6Z7om9Jjbn4B+PJ49S7urgdvEv3LuSVkn0tBss
bHXU8wR02zNl+495Pm/gWWzZZvRJ9QZbkmZ69EB34LHuR5L1IMdzx6t7l22OB/s4/qOcCScdwnTO
v4W8+UNDjHwHSdWL1I2xT7BeRr2LQujJ8jk4fi/h+uDPuwHV2V47oA79RDKwEh1Dn/Uu8DP7ki9c
ZaGUXce94CF6ZeMj+KTwsHENhOFKdEnZn7EqbdyoIIxLWYn8AbP4ttthkedWWsoG7h022E06I8ng
kyPIWWXVW0L3PTg6nuHJJ/VrDHP4fhbJeMe3dHZs99YXW4yTZhyyXt44e/jJ/INcllgETBPoIYQJ
DxMB1u3gPgelnH/oz5MvrjOV0ujf4ZAwWOiWS6yfbep/2++6lXWXb7rqfEfLeBn8nTuWuXefqDIb
Ezrh8xqWZHAJeOAzrgNBL1nAeM43g4IaZ/DJ1C69W/ryHj3Y7gsAO4Q7hurg2fiPyqOtmpsd8DL1
l41E47l2d5b9rZR7wryORZw+2H8Ie2gCcb8MNNvLDgJskaZBDlstl/FnPr8uzYZGPUzAUsaumfUe
zDLYZQw4e7Js4ODB3LLkX0f4Xq3sixLrs+mQfJMhsLsS2wzwfmcvGQxz8o6Xg94PHphJpnEPXZLo
yPLbch2XlsNgHDbKwE3ZYfq6xw/hD1l7t72XYPqfuRlZDOOjhO4euN+B8tveMlv5R7R5F0d5d1Yh
hjI3Et6jpLDNcQWXJbbDbPrg621npP6SmO/wniGMdsvJYzNTk/22Z4fxecexe/y9KeWQ++DZLbw7
XfwC7EYCXC94NfIHxGdwTq2upHvpYOF+q7YC39Sfu+4/g+Qtbx6YT0y7HBM31w8PB+EyWv5ehtjv
h53aMZ1ky6Wy21bJnA7VwELGZdx6sVmUC/2R8taMO7/CXgLbUyT+B5/44ybt9X/JiON4DXJMZt+P
38/8vJ/L1EPDJeW8fqjE92DJ81N0Fu32tjoS/c68m7QxCrYdwMjuGPLLeKcM/wCAzmP1wWmS7LHu
Xu0njuy9/A5zks5yZFlkixYzbOoJLIG2Nsv1l9Q2y98B22294TID3AxLbpCZMwe15LJ9hN9MREPJ
LxtqXAFDZ2TJlhgWLEiwhSTGTg4fjvxOm8Ex8Tgm+vh//8QAIxEBAQEAAwACAwEBAQEBAAAAAQAR
ECExIEEwQFFhcVCBwf/aAAgBAgEBPxDLLPxZZxjd/g38W/n39HeN+G/HYn8K/wDn7+o/DeM4235H
Bzsf+Jtsxvj83g/O2287PBDPOWcbEf8AkAew72Q8QZtttv6e/Ek+eWcexN1bvGfDf1H4v4m8Fde8
MJH6OZxnKcu8PJwT8Qiyz8Z+z384DfuWG3ru228nu9R5CP6rZbbHAcERPH1+v92fo+J64Ge7y20j
kJIYn2zuOH9FurIssgnyz8LE3nB/4CC3eNwnYYSNvUE9mCOp7Oradx3+Ju5j5ffBwcvGcE3nyZ/R
P0Fh1ZecrrhfynHuFRXT1O+wVmOpf5Dafgfw5ZxtvG228nD588+B+Tf0FyTjc7ZbzfUPq96jkFLa
dSZaWhjO39cOr+qfMOPePeN52Lfzn5xpC/cgcveywdSaWK7NvIR5xD3dnvcZJYN4B2f1t4zjOW8j
nPgWfpHOEz3+Fdzmv/nGjrZ8uknuwL26tm7Rz2Orb+eX9PLLOHnY4eM484eT82WfA42+iw/CF20/
sgZDZ/KejELxY/R3AHRZtZAxMN23nPm/iz45wnPnG/DLZ5Plv53ohvf4V7S7SLK+tq7j8n1bG5dO
10RGn3Mdo13YfuyE48t/XLeDnz45PJ8s/OtYR+H0X+IhjAZfJ5YZHrI8EhrbzYB3PXS8/tPxyzjL
I+J8N4YIrbSHh3TJ6vU7gSZk+J1HVk3jLqwPxeJTf/IcsxaZw2Abzl0I1BnXD+TfzZE/H7s5yz4M
XkaZ4LJBjsule3b7a3y7u8PrkOPEdS3Z1/Gm2cazNvIWzuMdXVlGVF4jsJ/L9/kyzjybfjtt7fdv
zMxgx7uzYsk6afXFtjxjtFgywAWLXt71Z+XSY67ve+FhhkfWwWZ3vCFt1bw/lPzNvHvOceX1bwR8
3+N/mwTgsxl0taeIgA3mDvI6CH1xtvJp+DRxbpdibIsHclMpD07vEtrvOrZ/KfmeDlt5Xk/Am2ie
juYzqSha+FuloEYnoZ/VrywDLcLViHfLW0WOGubY3mlr7vq/iGcqD1fQljGDWEQz873H50jlefOD
4nzNViN0sUxOnuwbPuXcsO+GMjLnpGfyM+rf9urP8sL/AA2v7eiz/wCBCTLraepxZaluW2Pi/wDo
/Hv5d/DvDznP3yPBHxIK2yfPqRWRPVrMiHROpl1+Ch7JeiQ9HAHsrB2s/Y4k/wC5BWkkhlg6tg7L
+EuwyLqLlv4c+Xdtvw9j8OfDOMs4zjI+S4bGvqsYjHUdQfcNiEwHADWJ0dvsckV9sywskWlh7e7x
ull1dXZJZxsd33W2wUC0t+C2tqG205z4t7+wcMfFA1l/kgvvv8ngT0QCWuHAGvstvmzljg7jYTS2
xbw+ydxJDJ3GAIbb7MQW2x1YunhkE3c2pb4YtLfxLD+N538Ch7eXxGtujGQSyMGT+oBlun4a9ltt
ngIF2C8uqOmwmT5sXradwRVg64HUGW8vnIiHeMbu1tuuc/E7/LlvO8b8FwkeHnAs++GDXIM8ljDu
C97l0OdPqXhYG8untguzsMsll16S2GG4vqx6hvccFcLcNbt3D9xL3w8gvwwsWeG7IH6r8Orq34OU
sFoww5cz1vI6n1Ke/Xjbc4OvkSHBNNjBnASy7kPdul0YdZg1tencJIJZwSPbHbLnTgthn+29S2X0
yEI9n5X+OBX8i2/DeP8AnJG0Ra3sLKOF6l0/1NnB5SSPUL17ZBjWIH8j2yYbcl2Tj72QRLrBdIJN
btvei6d2ZDDWX7l6lvQh7nqeMK2juG638f8AyObZYEg5sI9nC4Rr389/AcF5HgWllzpP6SnjHLLT
CeQ0s6T2Pag1lkEW8B3MwbDG8lhBBdbb9z9D2GdEfaK9b6pfV6CfIZncuNgdzi9ifhYe/jPUz/cN
gyIrdq2Ek0K4Lbfw5HBIttKCDgDhju+7IpG02vtpf0gkHU/ZCGWqjVl/y7mJ4GW9hZlkywA2Psw+
7NSRhLPbPdXMX2ShvbYf9sxr1jXbCwdwPxi/C8dumBdvZGHdmLJ6yIP7Y9ThOPbPyPM8CNNicuLs
L/ZmYZgHtgW/yFhGPeDWYrG3qOGCyybNhyNeANWa9T30Qy67f9j2R64PINbPRbOstQWvkPu2fxBn
l9D+DI8PTJXWDcu4PjG0WhP5HAQjT558mOPKOwnyw7eNlydUW2wzKR29X2o/uAPLpbetIxfcEHDD
ZMYEGI0i/wCfUd2dYS/XBPqfeAdZOt16thrnnS+ye+oxZfIN9g2Rtuvlv1Cy+pdH3AdYHeX8F6xr
ss6/cOjhh2yeC345HHfJ13YcLbPfLwJhvY+6AefD1DszatundtsTDwSbZ/I508hBZ9tplvRAFvG3
Q293qy3UuwBHbZ/l0NZV/wCQA1u2BSHII9kO/HLXCR7FgZPace7Y175bJAuz2PI5bLLPicLZIeSr
V4Q8f3BsQf5APwPbZdIHxIuobciEF/hZjMtmBiPgkMpblpbSPacHUOGt714OzHC23it/JP1F/lH9
EL7D+4PAtb2v8LxDpIezt29xPGWZD8cs/Ag2WWfkXmBy+xfVnGWEGHdu9EdRpkHC9dsmbuDbpQ6l
6v7jmp9z/Z6bI92ZbDbb8M5ZLd6vuYM0k0yDDL74WGW1YOMx/c6E9WWsJ6YbLLLORB7Zsg6vXcGO
5a5E+bx9yRn3ss6h0yZiDuP1eCJk8TJ3JMttsXkCvUXv5YYLA7H/AJY3S6e3T3dPZdm7jZBxnw3j
eCY/T8WWY9jgOADWSmlnB3ZWS/RYdn2al9sP3BhKIPuzYvEnTDreAm6Xps6LfQvOTjJdLViYbsCE
gfcemT7aX4MNIGwHVlkcLxnDa/E/SXPbbHiExwR+MIZK9bE1snfCwPXsaTbBkluzPwDjoX1BB2TD
Z49290Y5yGEzOCbRWCP9szhYRttts47gJwPC2nlnGxxnH1HJ+cjrIYeRxbJDIOryILctXtp2xOuo
ZPXuMO57bf7DqV1BnB3y+17vUzMIjG99kzCgD3APL1gO32y7bP7JwdT23ROInXgroSnVkznu26bN
Lo8f9i8eGfifhW34dR9yTZuX3Y6WMOuCY2WXlv3PfPIXqeQYnvh7jtjuXC9iODjsk1Bh3xeH2SC1
JIRshZc2LkY9cbytkaJ9T7JV1kyGFstwWY6vT4Jv4D8OWcANZuk1dZA9l1hHIluQZaSlssRCG7Hd
ueWrHmzweW5Pc4EFmcl7GG6cbeuossg5CZHcY8m84zLbsLpoXkvDjZzzi+h+GWfH7/KQ/wBndYwt
fUaYl26OpgyCW1sJ8iO216EA7+HfGbBl7x6xxnC4R4spgI4fAxbEHImeWOpdsOi7CMHqXa2Ot1dS
/EddNjOBx29NizeF5382bD2fdfYPuBFbWBl0vogi99sSfUSPXUF96IDMPLLeD4kx0Q6vIb74Bpd3
fHrjJIIIM5Tvh53rg7uhZ6rYv9vHJ9cAC3PJMgGxr1A8OGenG3fGXf5gN/eXfu22R9WLdZoWLUhr
vlomHV1g+2F5ONiDZ/kWbBZZwewg6sHF2sjjINgz5PBN7HUvq0fVI+ruyOAW1uha1ZN2+pJ958D/
AHheX8Sw2VX3r2NRpwjOFmdsD1DOIbOhZv8AhCBhBfUcffCceEX3eX+wt4eD2xotSnp5bsWRAz5t
tvAcdpdll1JFdE76sHqz9Ji7F2z7LNk+Av6GHS+7sEA+oOrrrnLY7LuyTzhr2QzpnBz2AWsjy2Ay
OTlh4De5I85YYXsGcp+uAfheMv8ALODPXHWwDEf7KSdseLuFlYEg2D8Wz4b+DBto2Lv9K1BA8nsy
Xw1i0AHVnaZU6InTrhC3zhmOAnnxPPnHhfd+dntyO/iMqwiykRXpkt9kyLxZhh1N4nS0+O28nf4V
hkHUe8MDX1myK4lPu1+o6/Zs6gIO8s6hmL+uPY42++SzjeCDX9F9i8lPRffD8XXkXZAXqS/d4hYb
5aF9kt23aZK+nh6McE/Ek/Atb/lp2cC5iQ0vbZKQeyRRNjfOG3e+QvF1nBwxz45ZYY/R2IkvZj+T
1bMz7hSY9iYMBrIuvIhscXJjd1I+DbxvB+bwtPl67j3Y9iAPBJD0T7Pthb6TpY3/ABJw8f5HJ8vq
PY/kEl6smPLOcs/Q3eDpAG6QYcm958ttk3gTZR3bG8yzyZuSiCeH4FvzfWTbviR6r3JH3Z1CeK8s
b02Woy94HZ0td0hvYTfWX3FjO33m9cbw8evzsHPXIehfan1t24Psa6sju8BBqQeQPuDZP6nkdu+P
jjOGeT8HqTXC9ZZlr22zLnuVsPWSdGJc8nj/AGC6h7yHGfb+uR3fUMJb2PO23d/O+c7IJjNp4tL0
Q1sS77Z62rZX9XUg6N3DhD7h4EEcPDzn4BIwSO7pDm7SCHenpGjY77b7v9t4b1GsFlr6s0vCLbxB
1eOB3svwCH6L1ZwgmMbUh1t/VisRgmb72OzIY6YMyGl9Xa8huzfV5bLNtv4k2e+Xf7i8PJEjtCjD
/DHq2XvbF8l9SX+wew26n2hfOZ7GZP0CJtrHLB/q7Yt/cQeG8vOfopwcDqGkI9v+TSVe7N6LPti+
oMJXi+hhkvcR6l6jybZ/Lt5a2vDZPOoHksG8vuB/qU7Ry/R9SjPt5dEess6+ro5CQr1b3kOuN/JO
5et36+7w31F4xwzf0yxx4hpd3FYSeQQdklEde2GE2S8yd2zlgdE+R5M/M/Bp5Bwtuew/d9aE+Sfc
XnZndPV9/wAP5eA8k0+3l/8AkKXiL7s3bPuQPL1LV/lgY/doIlLY1KnZC/pZz6Swb7rPC7eHc1jJ
YQVmTJh3fZB3eI8l/RfbO+p0tL3LoIipZ10JLs7f6OrOmTo8iYZz7PXEvqHuzUGnqfWcdCXd47dJ
Cwg/Ueloakk4sN7YOhB0iDHAB7l2X6mCDvhs/optmcin71v/AASGJBx3B7O7bEvpvfA8LpHgdI9h
ombeMhnHZy6MNl9X3FnYNP0M59JZMdk3VPbI64S1u80joZBlpjot74BkT3+t2Fs2BX+TaIdq4hn/
AC3UnhdgS5LHGXu9RHtlH8jx6W33Htu3jLpDG+j9Nu4Jx++bV72FyzvY/wAjwIAdQZwdocL8M/T7
YQBt0/8AbaVDvccBSYd7y3qPUdS6bEujB3rxS8tlstydtn2wd/TYAG2jm972Ti6S5xa+cF1JHu/r
8W/nO92RYr9ST43e93YYWfYZs6noh4L+IOH1wfadzw+WxB1Lf0jdhLdwwxjuZrIdw2YZ8k2yOXn5
CPy9FyO0cB9ygP7PpBrq3Zhh0g4EteDq3qOOpJnb1xsyZ1fb9J8vphH1/pdkOzDsGRZMHwfhnO/A
/K+xCJZAv+TD/lbQiEGaezgO7Msl0XsFhNeoMgshjEBH9z0Cd+S39JeWWdWYjHqQmzJGmHgZ9+TP
nvXG3j8vRId8DqzIMvF/kk1P8YeA8uzeB7NJZdrZQf29SX54gHbI+X0o+zALD9I+x2XkHsmkcxwk
/wCWREb+DefeHg8/Ktnq2WOT0w7E/wDC6xclsRgwZeNl1mm6ml1fcuxZOle7gHWE4ba9hhrdEqz+
yNwl9fo/bBhnA3pZeciL7t5INn8Dwfl7OThY3vVotcSH2el6yx7uufZbek8CdLU0bfqjtcEI1v8A
DQerq10Fv2wbhu7uMx7h39D08fS+5HHpfVnwDjJt4fOc5J/OVfEkBs4N45fSwvZeLRse4hu/j+rI
wtd4R5BI+ndndGXV/Y2i+mPZb3AFmHhp2/QPvIZZkkFkHD+Bfnuxa42Fw22W221y3qWPbIYZMGRg
ZIswyxBsscl2hIMs+IYcmhGG7J1BgurrxN0GZ7E8ksiBIuiJazYTDLkzVtsMhDD+J+H38frg4fi8
/wD/xAAmEAEAAgICAQMFAQEBAAAAAAABABEhMUFRYXGBkaGxwdHw4fEQ/9oACAEBAAE/EDGNUUoh
ZZS+oYoslYoBv5jehT4jR08zJS14qWthEt3NvzB05rh5j6QKxDgWD4Qr0lzQF+sEdhfUTdh47lXN
pmygo8wEtC/MK12nK8RQYQg501ABUispurbi8GOJfa+IwqWW+ZVsmICghenWYjChFOY85xMYN2D9
JqL0C2l+kt9IIWq63PKXFbVwahbYu8yy9yy9zBpuXSS+FsyNwaapviUjkXkg8XuUWrRj1goFAu3i
LlTEWcfqKj1mKB9I2IE8pc0w1M0t3LstgTRhPeWeYLQ5YJt+qPFIO4YCYWbxWYAXf1hmR1KD1C2a
viZqANtdy5kFQoLVglsY5zzOzUEFkVAvmX1Lw4iMm7IuNoi1LDrqKRyzBRL6HvLW5hbo9YIhFiNS
0bNx3a5nEbGtSmnIfmADH0ndqAFOyKmYNsNRBvBjpNhRxEfKEKRz7+JVi69m4GuPLqW7aiqYMYxO
IqmpbIqYasiWqDMsKQmK6itKo5UTHeII3iKNPEVqnu5ecSwKHsczN3UpvUDAEvT3C8FirBwgizEo
NkUoZL5YhzNsPpEoppyRWtwFWXGFsJiWsdxVzHjxMPeYFmSypY8ZmCsY8SyYTcUFZuUqo3kpuZLp
jZofdl8DXmVg4CZ2dovHPzAwp2NRc6Rs3QxwShHlFIJqupaUy64mBjEE8woauXmErqAIbTFXL1TH
vKGMejMrXiNUZETZKthlxBQNrWKlwvjh7hbthzucB9YVbEVywWdKTBdL2gFh5RVzuj8sFKO5ePhi
FDd3x1DAGXnxGvPTLd1Fblp1bxL0eCsENO2pzbGMQSz2g2HNXHVn0orV1j/xdKuYEXN1KEcXFVt6
PtC71DAepybZL9JrBocLGxl35gOcQAqrus+sFR1ipi6jBTuLwlBOMH2i4i4Ht/H/AIqW2j8/1zNu
/WHOdELw4jV4tlWOr6lm4qpiio2aAm+5bW/aWvLCoArzABSy3LLpGdDEMKcE2pmmXqgZxKNOJdrW
FEYvERSw0eZb1LeoNX6Su5cCU2sGscTtUy0HvOazGuDcFZhuKCqr2nHFMLKQlhuFZtgumrcFx2o1
6TBZDZHZ4lGUDVGU1d4l9Qd6jdtgWcjNbqXWGfxO1y5RqKhpwQ1FouDh6ylrUFS4oJdB4igeYONb
ghx/4mTMEG52dyjTOS3vEvGYWlynmUcuILN7mbpgYGN3qVhTKsTFzOiU3qWoHjGJYAgdl4ZWEzsm
HMoyz1ALTiIBQxGmnE1UCOOImwolimoDhmnSoCcZgPbUrQSqZuNQtChUWCIVb8ahXDEFNuJ4ZzWY
gglfGYDed+kQyw5qK+Qns9odt3Mr5GsdxOSh66lF1viKOiBquIGKmiq8+sCzBcSFVqNGum4qgldx
HcFCHhkiCjWcsKzX/mh+kLo2rMayBRLsg6dlQqnMuAmFW3HAS7S+gxot4H6RVsG4KVl0L9JmtbhL
L5xLJrjiUgTJ5/E5l4jG1uLk9IqM0iXhI6lxbZ6TwRbcEsOcMdnvMGsR3ELxHDdXZ+I4MR0r1lMI
Dnb4iqZVHDMsB7xGy+oWKljWLigZgN4gsHxAqAtSm41nwSilrUo0wLCpVhmX3DinOZQVcrOn/nGe
eJnvEfXMRct5lG2MRrEpq+O5mGYPsi5rqClDjcYql3DcV5zBNP0iLO8RZMQuqeJ6wpwmIHEGqlBH
fiDRiBaRUtypdEbmARfiNHEYtDGD0lYuWOWXKIW9SqvW/s/7DK71czuZMN1AsR3GxdsBKRw9wxuJ
AruWuI3kqBbUuq8oGWaiLArzHJJjhuCKJWwxDOheYZnDXJv04mjJcw0REbM6g9XuUBzC73BZbmIO
WJTV0XEzYXcCqxmLQ4gByMKzxMhxCjWJRaGBBx/4eiYLBG2+IM7lqOSeGsTBxBWcYQ+8u/zMAF0D
5idZgAkbLdTFMQCZrEe25Ru5dACCli84ic6RWVqIVzFsBzWrnqblVbEa6gukQpZq81NdjpiKK9Zb
yRzAAW4HMaZSb4wVMpCqIlmjN2VPPmJ1KQhwrOodpq3pHLHhjYJ3A+JLC04g5bcyseky+SViEbNW
ERV5OZS3TqBZ6ysz1JXEMRuiIuZU21K3HbAauVVDiA3rRuO8zOH2nM4iZqAivcg8zzVdREGu5mV5
mDUc9RBQrITIHxEKc2wMWKy5gyzCWxiFVa0LxHmLmkMlcQi5RxPMXA5zHRC98XDcssoK3NFEVlNk
0AqAMBerh7YPSYW5qUGQZRC2YekvEFwViahr/wAHRHDVT1iI0aNXWCGBqWWgthXynUN+ZQ8hNoS5
pcTBq4UDsVWdEzpNaYeYlhKpC+WI7XPUoyhxwTgsHB4tlNjmjHipsBxRMjSQFHiVljNkqvZL2xzE
zkgFtVCNGHuYSrWMeYJGRmZ7KYALznxMqRKg8qmslQvbAMRK8wb0WzK1m+IAALLqAHEXSPWZdIqk
iF3dRSgtiGDnLESqzLHlLhxZ1UPZjVS7vFeIM7xKziKFkEZKZdeUUSh6nEI1Y84Y1ldy4O8RiscV
K0XqJGuILpgYrXc5LrMWa2TBIUCFwTKlh1MFrpR9IXtV1C6HOoruUJhvTjU21V+IOBmIc4iFeWJW
lvEcteJyPlOnMVdItYdO5RhWqx6xucLp+kFMmsYjWSuJsSro4tmQ5u4lNM7Ta7YbHs/MBbHMS3Pa
wLWm4BVr/wCibhh6uIEkds28zJhsPEeUdmomPpO5RqO77gWspw+0cLEYch5lO+e5eWsp6w8wCm5z
AVLiOuYqL5zAinUGvS5Rju3c0v7Q4zNG4ZTliKVUrHxOL0zJwRMPEtSYzEG0IDmcYgZIIdU9w2eh
LMmwNxtnGesQ5JmG88xKJL02eSWptRTj2mVxglmmZtdDkiG3wOGEBXwEBYmSIC+pfUVRl3T/AOF3
AzArpFzNLICzn1jlzuWE7jdT0YUIvmzE49Y+DE0aVAvqv3FLu9wCuJkTrMoOOYgcGYnHV9y6R2Et
SqgtE2VMzMQrUSdB4uos68SwUedQfMCxdQO7PaVhj1gIqX1LEZNXAQsLiU3KSoa6llyjwWU4U1NY
m6g5zMG6b4iFRU2rtmgEmuZTUp4IJATX0lWPZE8wKHMTF1MJnESqvTH0BDnP1mRyy8LaxLEVWJmS
r4qfBmRc0kKvfzNNGYudxtLqVmVWUS6oHEoz9IpT8RSmjf0iGdYlw9MvrDyxtiQ5teYmWZGeGDOY
jK6SZF8XzL6KZWgVW7iIFKuZ1p6fEQBOotVCYD11GWthuVbW6t9JiE3WvaIIDK1KtfSiJRXdwFrV
0ZgsG6tJe0rHEeBtD7TAcZx+H4uJFdyoqok6GFS1ucRfiLXY/wA/Exd+05esv9S9EV5Q8xLwWr5C
fmI8EsVVZLluuY2gDKzINwpQpdxFWWoLd7UvMXNYh9GbVcvYcD+ojW2dQAbq4W+IKG7MbgspviAo
DHM/6lBsYgUxcvjVxc1jiaXo/wB8zAIqTjX98QygqVFemLg7JkzJRHMAv0IZQIl1jjEx3A9LgtFa
3Mx56o3Fn1OLlFRPSHThHuCqo/SIo26cxtwLOq1M0OgL9K/EAX29xKqYuYh/5zUYcf8AnmAhKu4G
WyA607jdGMTKiOFEqouKxCltMEByiWC6NWzByzJvrMcuIsMPvuUS41ioNOTjE265uLExW5eZwHNR
0oY1FWzjmCA/HsTLbzMN4ZTcVbWYgY0xMSogGdzbKBawSmVB4JxGuop6S9IzLYyk43BdPxKbi4qF
hmGoYtV+GPWpkYhkdXCKShFluJRhMMFqxjNx2kEw1CboqCy3Bepo9IqUYpZ2JWJbVxahTARHJR4i
hO9y22R3BZ0/n5lnAeonE1dzqZ5yRY1eYclC+VqpigQrlCll1ReYZCUzZXx3M2N3VRZWYc1qAHhK
a6JQKMkpgerE7bpn5iiq0uL64YCqqC98ZjgLzeP74lcia75hVt8X9YeO9fmUJ5bIOFQ+kBAaAGva
I4OR+0F1Z2iXIyVBi4sBxh+b/MFUHOJisV3uP3io69GBvU0sy5DTKZTfUpcdzeuX6ix6slAu5aqG
dShQ5upd0A4MyKPpCzH0JyItu34IwCr8uIAswMnyC/MCzUsIA3iaJtWAQvafr8xVykwa4IlKXS99
y+Jmx9JgV1KUgfIiCXBw8F+swmKK4OIuavUEvqOBLt3Fywc7nfUWXzFYLo+YAKehKH4iLbEbHx4f
EquDvolcq57YiFV6L4/uYml2HNGVV2Zwbb58RcVqlRImfUj2me5QbMVHONcSnbcG1g78QY7I3c8E
ywzhipM5glF03MkyRqaVXO4WNq1fzKW2zqFw7hShiCwOKLIpa15gwZ/8UqoPSKn3K2ovUt0dRXDu
pl8JgUGdTWCBFZK0wGmkHTnxAVjncM2Y7YJktecagcPMQbhd0O5bOLqIvJKBZNAGOjSDjBG64mRi
il5/8Fb3A0WTSKU7jwHoqU+IJT1cRwBUNoHHUHL4wQ4VFErECgdoLIOEHQ9QuDiEaOJrP5lJoQVl
fo4nCsvONR0cME03csIOHcz4vWKLbjEKXzAM1jEqkvTBKHTUbRGu5RAFOM88xMGKn6lLP0gKvmLz
9Ee3MbOw1XMKq1M0sMJzbf0hlG82kpbgZJQKQw+F/lgNXfp/fzEUrBn5jXAuiAf3r/sL7CZxx/yW
RrzUVwsb/wAg5RyNkwVu2CIO0z9ZVMer2j0xil/BEX+Il9v9MGReY5aGY8nNlfEadwpG/D65/wBm
Se2H+3bC2vBPeBFKzmGA9dwZYgryahkjdVq6z/eI1YvV8QwKcXn+7uCnvH1/5MB2kwwIiKUGeZWb
MQbFdxVl2v8AfqFIV4lU05cwyqqj5yQtnqFupamjr5hSECbR5NyjcwbrrxE15jW9SzGOCX2y6w6i
3zxOEviLWmJxKlC6zLEW83qpYOeJeY85Z6HvDYpj2HzBsxjgPsW/SGFk+VnrYfmUM2hteY0KdeIA
NMpRsRVNVi/WJcI6qZOpW8E5GGV7LhvIVUWs09KlFpziJFMHmdjDZ5l5msyrY1bVy8pcvOJeYlQm
eSHrNEY1qdO7gYmOo6VAPUuWmwCbCuI0j4lAW83Lpa6qVgbudO4C8Nn0hhuUp2dxqsEVbcxObpl8
2XGYhR7zIIbt1FGYHMbWVnEQ5xmILcckpkovUyAoLxMJwvpGStxskBgZq5lx0ckcF9QLu9ylyDF7
gpF8wFr4ltcaxgiBplIbxB1wcxy7IlgkoFujEGjL1L6wsRtWCBClFQFxM02rzctGvaIRmGaYymmt
Q7WnVy3JNFCQutbiVrXFwd3EG0Yo+kN3eY3jWGKXHGpdjNOZVvhmiZDFIAObmJekRUAp1AyV9JTq
lmuKvEApu85uYSgbq/WIYGm36lPPW45F6yqc/Ql3a5KqWA7PtN7DDhmwF5uAAvXNRLt1Ci8yweY+
xKi2kswXL6ECmzGPzFC3UoDeXPvK04uYJdpjUSBOafUZ1zELzko1B1z/ADF9kq6qUgqe8qxalgK0
cQCgzbFoSo5Bt9NRrtYyl2r39ICmWbCYjZh+023czMYNxarywwAwByKvmAC7lrK1XcdYLgSWjf8A
H7i2vzMlXLL1zHLqK24ucRUo8UfSGZbnUGyXRmKG42CmIsUxUtqoGMMcQ2bhRLMRASiOrqLTriUp
TiW4YeZkC3uOy6xLXtgC3g0R4B6zM7DOGEQHOTmZRsTJ1liqy+3cVSkze7mQ2+E5i225lkdqCplH
MWNzAL7hwagjb1LxAs9rlMCi5e0peSWZaGKwKLuXkmcmIqu4rAfWbsFGsNy8xal9JqK4lqCZBPpM
heiBQz5m9Mhj5meLWI1aiMpX3gujUArVgRtMmrmVjF6uUeyVSrqW1V+8oLTyNxnAOsXC159txFaA
PiVWrm9Q5t7mhUBV4Z5meLrmJeqOJ3Cq3EG1pzLtYrPE5NU6iFdvmLdPPEGgprOdwrSIu8VK0A2y
4w6gtXbKt2mN5hpRwZl8iAdmapxLrgDmpn4ioDR/G4o0YD/5UBjcsrXmYPm9xS5zFT2YheWDFzk5
SLW1RsZvMUYPeKxeXzLADob9Z7XOOoWUrJOd1Lukm4SwInbCwcgXLD6/Sbl1mWtadYlhDd1xLLKx
R9ZnIhpazscfH1ZdHTUppSqP+R3u/My88Ss5I2gKqBNjiotcRRDRiOWYir25itbyzhYXY8TBMGc+
JSq8ym2ijUCdZlW6VzG16JBI0B/0lt8LipRu8MAvFl/32lZNPg7gmK9/mAozsqBacu4WlFBx6kYE
D/kcqWvEQW+OpwGINpXFwXd0lAu1nAjwFQW3Up4hjMXLLukcYIqtMW3DG455RsqVoobL9ImU5jti
UkrMMkUvLHBSryViYoYGCEwrETD7RlnLfU2jlgLAWxfMvGoeSLfEaqJ9YVABJehUtjyGNYm5jqK2
VeNJCyhBzLhAtbqMGHhhUuoNjXpMRiWsHlxMLVm/1EwDsuCCYDN6ZeYVKrHcDDorHGb/ABLN3Uqe
jLGO7GZuCYBnuCV4i3aXbLp3HTG7zDLKajYnog7Aw2ymV1UywaQDEMtNAHHgmF6cZlzyL9v65kYq
41Ym6slue5cBWW+lgOIbsKjEvZz1G04sbpgN2FvUTjdzGGIUBZOpZdlPSPQiSdTpM1bqGRYjBEpp
my6rjBKRA/iZZweIkorUPCU6irxzO0HMAcMTmweIESlIdSi/LuF1RtlUSBug7hMeTqDeW7iu81WJ
o5qoPArdw6BrGMVglh6wV1mWAHAp/vaIH1iPCpsq+ZbLKsviNBZiWk0RbefeImVvi4JrcVzWICpN
kAMV7tS8jeYjpolbG6CLEKrgJYchVyylyrDJRAX1llqmMyiYVCqs4OYBaNPHiXiLW8x2l357mT1A
QK728zWuYqxu9wKovWJeDqbLEArNL+IahxUyn5qHF8TF3oSw4Muo1QL/AA/UmAvOUsO4rp23bmDY
iFqzIWUGW0NOJb36RNN5YKx6wyIwcdlRlTi8+0SjGqD6QMK1hpjRk6hclZ9Yg22tsds6wzHI37Tg
3LoycGCXxVVLCrM2xgK1Ko3cWsREQUjTfc2tMQAFbviVqXmWpTqZu2K9xepYEzz6zbG9ZMsCt8sI
ZBuHgilVUqKGO4vLN9agg7XcoBoMsLEgQqebLuKV6wDDt5zzLFaz8RN5xtNWxdmfEsU3BIotVo+8
CsdDaxCWAFsdxBG9rBQrw+tsvhmptOExHYA1l94WU1nC5hdbIcMjPF3xLqwY6bg9S46Br1nO5lgI
BzEa8XOfpAJnM3ggYEUKeWUuZZ6gzYRKZzAXLC3xVMcj2+f+S2jFSscfOqzAOYI43ErLVS2FyZiU
3y1UwSi5VXK94rRzcAMLSWXO1ucsvaLkoiUvzKKKMHM7Cv8AXAlWs5yRRwHrn+qUcs+JSs3TKEKN
BqFGEseoNjYxyWQVjTUHD2lDdxu5QuxaQKcu4OnjmIvUJYtCiNiyiWqNjTWoFoBuXycyqYhdv15l
mCr6azACm2KUhNOV3EbhnNp6woy6YhYUoiyXpUFlZBqoYNtYuFhbLyxoiQGQpW1/SW32+YCmgYWl
GoQqAbX6/wCxUr6RRrWuTEEAmTxAy3olQKVPMatZBbdPxn6SuOQJ5sE+iQL6Qorx3ApZWbI0QGyV
YMEtvzKWq26hRZRWmIgaAV683HI5oipQji5QMubwe0cR3ELsPPeWO6MjC7OBIhrfiVtVtQ3/AGYG
T1LPNQPTMMnZKWmeohT3Kpo84iX+puq7fxL3rUx0YiU9GZcpAo25nR/rLFUrawstsFz9pnl1MRgx
mv71igGwQ1xsgGkC69bg4JTx3CigICO6Y7PEWuM3BuvT4m2tbzuXiouOI2IuBLGUWaCcdxGmthbH
OOomL4ilekc3U4Wv/GBm3xDwxqFrkiRGxkq30lLo4iQJ61K5So6Uq2MceIBdeCIvpisRA8tCjMHb
rdYLWqDiDAAXHKJp1GRoiRRXcqBoiyVrGom3Hi5VWuHUyDwaZkKY0lq6S8xfQuPcDCllXXcEBRhy
9alMmJXuv2l0JgjmLtOe4deYr9Yco1XxML5gLa6n0h9o8IZclhn1gWLzKBmYYYCrmXMNHzUNpo0Y
6QGxv3ht4mGoMji3+P3AAuFlV8QfUv5jKUCbw61uYJoxr4jl1BGl4qNWVQ79ZpV49ZV7VG7BfpzC
UJb6lRGbry5l06z3FTabl0zQNbtjYaD4mTmGs8BFs3q3niGpGTqNMCpBgchMwYrR8yyuwOYjs4uL
KjOnxBFS9U1iUqNQoj31AJTuHJ5YBcipoR8amWjlcQC13XrDIWiW0CwW48wiCstr0LiKu/BxFWlc
R5VcAu7HZOwmc9wWVTU85D8zML5qJ+EbQBmXjfeGLlxdylkVOLlCLiVfEBQGINWTD1DslsF1xiV0
aWBWLqDxfrEHrGqqZGqX51FW9als+I5CwJ1KKtiNiEFzBK0qoAupaxhpPZjaQNN1KCPACujPP1+Z
lnDNYfNP0uKmgF01wn/Yle2Is0Rbw89QLFaqnx+4zRvLnxA0Xov61+ZWB3Ct2Qorsf0RMLxqUe5v
UrQ1uLhOhxn+J5MoXsslCr3BwQrK/aF3jmA3dc3GhbwRvAjrHNfuIoCiY9YUJbXiALfhHIl4jWcu
q49U/ECl1/KYlIHrAsp1AcY9ZSHCDT9JTXceGDh8Sm87l1mvSLYXCvfjETiXrmDesRZbYtlH/ZVI
u2KTFXHuVF0zcGm4XWYjfWqtlFZAph6kDDEVtWW9a4uJwoBXpmNrRy5zLgu8nqTZ9HrGomOUyXgz
W5Syl7J2QLstCM3jP5jrqLpcyEfD3g8C+edQ1ipZkOL53Ah0eqjwRZz3BxHVx0puBUwvkSUci/xK
lVhhoLXpME88Qb30/aUvQoB4yZ+JgIncIesSmPVTuvm4vJ9Ir+Jpa51KWcqH98QCkvQsLSpbTnmN
rjzqFjMG6Ipm4ipXMs1ASnFj9GOLc8D3mUBZs1zoi0pSr+xNcrVWHsQGxcy72b7iBhnv6xAmHkc8
S28QXNL6gl34iXZZCzodwASGH1lhq5ZVqogaa1d0XUREprGL6iOR3AaF3NskBmVu0OJUDekauhxE
y3lZXuDWanEOYqvSNtYJWSEw4GvPUouCF4vcrYuuIg5lpXx/vxAuu6sX6/uCBVswFKBAuhyPowUz
i5ajw8FwvF/WasN8rC13lgygKNv7xKRRw3Ft5Oo22WlSrOMMzaJWIuk1ncMXcrYxMvBxKEenMdDs
d+YJtQQqHbcKNZmqAeWLRZEIqNrmS2algxfR5l2g2ecpLLV7xMinO4ANi2cY8fmV73A0tXcN18et
SqZNZPvBgZbw9WAbSGb9G/x7ysRY65GO/Jgz9Iuk09ift+pawNsGUcn4Ji6OuPSDgC1/IhTSc8TD
nTNXC7s2NzkrAWeBzG1ImclYgO84rqVa4WIXRu4VDZfcHsw5qOC+cy1kFUvtCVVMRW2j+U+IuBqu
z3lOTOpQFcY1AU9r+s8R9IreIt5ZZVTQmg8RFa8Tiplw/wCRRGGddQeG5fa2zPwTFss+Jc0jQmRe
5UAYCpdL1fyQB3Fy/QmS51AIpV7gJqiF4D0hnTA4AY70xd3KbDJgh7WJ5gWi7G/Xf6lTLUbvHNR8
ADmBhAK1AFUW+c1cyhYZJAGMHSLs5Gavsr8QLriKdNIVMBy5xBbbRnERFuhNgcxLbZrMM1gusvcw
1T+qEQMxF51fHUZYWx3mV2lnJDXslpxAK2psqAI+8MXNSsnpBpedx1llNERqjcVD8IFmWsxscqzu
KEqra6dQWwy5xEpvLHvUMc90HjN/iLQVu/WCl8xUPjECslxU0u+MR7MNVvxGlct23MqUcd1FMU3x
LJy3ENqt4JbVbHMapEz41EXSWazLo6lkxT6E4SzYXHNQKKaD6xBl2vEtWwYjw5i2zB/fuMrVa4h1
VHDqIGivFxEEWVKpMCD5dQipYn1nO3RcNl9cwS4dP2mjW46sbNSrAo8yrzOMEPKmijbH1hqs3epa
+mp3UvNnpmLJzPZEsOUrPklInTVxSLHEzQsboC+iXG67xCtMu6YztgNjyyybx4rU2y+8s46lvp6T
BYPW5QC0OJaNYxnUxWG6+I7AHNxLouuMMpujZzbV+IY8yrJyt6+pCkFioL5xj7wsAoMpoiF8E7S7
hv2H5hajdKSiBixfSVQL7Qml4hxYY4t1Lzfj8Q2FQoG9xhc7gm1y9QCoOwhTS4FtFBHYyxvIsMs5
iHrKAAuqfPUctNDBAD4ueK+ZVDWrT6syL9/WHaUcQc2b4lZ3Kbs4Ljwpibah4abmFu5t/wBmVBPm
XPV4qa4EqsPEpW3TDDitR6iKWcRYVaHLBLVqICm5NR7O5oFx0RgFTB3iJQCrxMTeTLdLBanUJArW
IAsbiyUvxBCgTNxrhIu2LY5NesEUArRcMj9RhKorYS1bSomInArJi+YqbYBmdtmfpBCOy7zzLFXT
EWim1R+D/YCBRWLT1lkNHDFbHLWIgaS+JaoQyKx6SnEWt+agxOam1QYgYuJqVT6RMHxKss0ar0lf
R+ZkLMDax0ntN+l4gUSrlOXUNMq1YCwDAWneFecZlAj25vmV0YmgGZDbk2fEpDCYucl2y8kpfJMW
d+Y1oEQgW5walMFPHmFr4uBTbk4i0s5lUfJ4zURObi0lXBLm7YMTLOvSPyJxVzARsHecTIBMEQLj
MbZhuTeYYDEuiZ5lBmUm6OAxXfzUoCudzCPcDdd4hnZKW74g0258QGvgSAIuR6Yl401eYMN9ys51
zLyfZiihN5irgYV81KaxzAfaoSkbx7zb5gBoEpr1gs2FFr3mZrqbPMxdpY0rEBOBlmj1tl0qJmoW
sK5ZlQ7P1mBbm75qLmsbqMZIA4eo3UNIbC+7LHSi8ef7MyaFJAKSyjZx2/MWzW4PqfgioBRlqUCW
7iXnqUGAz3HOJWYqwa4sjac5VlfYYqcR8R3jcLxfEw2eSPJ7RdsaZBm4cbPeXYlb5miinmDRVWXP
l3CJtgpBmznKXSA4mAJz8IikKyI1uC1Nc7SrmLO4at1DdxcmMVUXLA7g5jnDiUCyDWY7jbi9R1R6
5/8ALzqpcyWDpjiK0am1Ya9AekUqVzbmmBEKp5uBC3mZVbLpL/2NuWGhDIUQjgF+8Bqt08S9ZoeP
7uOwYhhcnEYUnGx5lgj1fDriUZjkQrEqt3G6/ijrcF1S5wdQ3qyaliAp0mSNnHL/AFEGsWrWZZU2
fMzCpanUWCi3y4gtdC9/3rKAaGWvmIYFlKl56gDox8YEyY4hLS/SGKjZM3FkaguLwiL1MKs3KESm
38Tln3lSj09Mxbp8RVi3WRKWElgULSFNl9RwfWCpxnMwSl3KoxAS8n7j1GsFYiFNZNDW5VSUVmOl
OTES0XR+0yq22piBC8PvE45lG+SOo2cjXUUmtELmrWAwOZggQqNvLMmzgyxJNlTAFd1qtRwJh9JS
2HqlCr6T7IxgcdsyimTKDgqXwNPOILaHML6+YfBgVsOHUC3QJtjSG8+CBhD1WAQWFI+as+1TTULu
g1KCgz3Bu/MsYZG5eMhNUOYiyvMpsaLkuFlHFW+ZQ1431G6wpmUWHC8XZKUcWVKbrxM03LPWdL1A
2qFBHMtZ7hWXKVGGXPiOCQRgI+cQDFuq+kItVNQd7YzOA9cS0nKYr+9pSrHMSgt3+/xL2Xa1nzEI
oPr3qUU3QZLmbo05Y46gS0eBX95qMdn/AGClHZOa5NzK3qZ11C9DR+Zxeb5l1WNhV5buGPTKpTzM
CfWc3FyWwBmcIek1l6TRxyfSWcbxFxXxPKA9y5Uiux8y9dl0ekoBPHuRpScbv3/ycFBgl+eIYFHE
aquYrKCNLOsQDaNdN+Y5YDtq4BS9OMQAD/LI26LuIUecSoctRr1ns8ZnMXuCyKAClMqHESxC0Cvz
G4F0uDqCCMF4iBlviWhqUZrMxe2pQz3i11sZcoCVNyBdA8ylDDVoZWMqfAKX71UIGAUy3fOC4Qa4
EXqwxzefO/EujqZM10axLBIEIiI1wjiJoUbal/hKwBCSBvg3Elo3xqUI2HJzFICoy4jamEPiPAur
x3/XFScmWFtDA7g2AlJFJYr11LpeEamLrChd7g9YI5DNqj6ssbwzK2yyrmi2XVA6bjSQ5H9SjiBQ
U21rqFOm5pNM5zB0glflLJsrzMjPM23hoJbC98QbobcZgOR3zNtEajthjTAFCmx5yv5jGOuZ6KbY
uDdlTIVTGW3LPJMmzGo0FZNnriFuDTGkXfMB7AB8FSmRxmNJaxixsnBxqtRHTPU2ykoXBmGsMVA8
plYtLc+koxXEEDG9SgtRiKGHPccjztDPo7iC3zFrkpuK3cYAFd/34lFIkMgUEa7gGSU6mWDiGjiC
2yv3NKhpz8QTRwzs4iUuLxMqHVRoZqBIGR256mFFUTS+0VB5hTSTQ0RNQfLMWysGmJbVXgzLheD5
jQnLDMesektfZFUbd0EcAMNfMuiJv/kK8cSgBVAEbrZnz7wFWy65lBoR4OXD9mJtMoN3Nb0thEu8
fzOHpPqbgpedkGszahglLpA8v9+IE6BmktZZnNykaZksN23/AHpFao+I4+ZTNdpR8yq4ozBTlZeP
pLwdwqyxtCtsttWaePeUZOBmHNaCNK6NX3BpLuvmW1e8yrw6lHFxullGw4INCOmJjGYautQMzhA8
xLc7jiLn/Z2uqjEt6iK4ma4jZ9JZWDF41OLxL1TmA3DnzMV+1QQAxzncZLbP/mqAFE8gtQ6gwK9X
mWujuWdsG5U5fpR3KQ4Q/RGVrp/zuZF4KIY42iHqTCEUserJl+3cESWLSXjqs/SPsJuKy852+3EL
pLAwkVgmK89HrHdvNc6pFrOoIONRL+8x3goBiu4uOPAX9ojRnJHxcJUJdb7jZHkO4lN0TS0be8Qs
eICKO1+8QaF8S4t3etkVcuo3Lb8XFF0dBNkiVuJp7zN3UC7lb1Agsw+YlpweIYGBJQrwfxK2ilA3
ywc5l24lLFcy86ibuEx8xFMcQZ4xMjWJULzlquIc1wsXGCj/AGFGkVOILqttrBs0x4igBfrEbC4K
xycdTItPrG3GD1gm16P77zQCynL6xBwq44gLeaxg+ssoxKBakzd1UzpzAcR3jE2x8bmSTlwV1M4I
QWiUDuuZzlZxDkWODUdUQyFyzBEZ55lt2a1Gl1uO74llMS6zXzBHjBLsnAwXS1WgiIBawHcyCswa
YH+uYKdko4emn5jQXFXMqsQLoqvMtCxcVRNagAM9kwNGLxCUOYALUDp1mKoXh2YlUtzmpYGYrAoH
qNCXUTTmN23R2RyA3Reu4A12itq/yZYhaMCinbzUuK6MJSohoOM8WTIJ1x/ekGXhYgeg/qFGL1Gz
POpmRMAv2fzCx6stqFb+swIGwf39iOmty4Ojuu/5iiBzoOpSx/cze3QD6Rq061G79MTUGv1EK8Pu
RM3WnfcFutf37h0Dj0ixiNNX3PD+/sxUxRuZ2cRQMP8AUxXK4L1NZZZFiLY4/wDBHOr4hi5glU2a
upaq4uLKrvMNuo0LbiDePMMNEuY+YttkucO/MVMWBbMKOWLKQvO+McRtLukuvHH0uMeAcFb8wI2t
HPjxCNId+7EBc15l5AeblMhgzmaqK2lcQJMnohoIDlvXiCRID5LjT68cS1KUAlFs5xURFLWrTg5r
lv7eIjUNk2kVZF6b1D+OMQuh5JteenbMIBNSxyepz94G0skE73+ZrAO8fzEe7Kqg4dYGJQ3hte1D
FEAobo4+kohw4pJlgV2FZrmCpW7qUBuikwf3iIFeeKdNcQjqq0HMHQdAMQpEz7koBMPmNoDs1EoP
gvJ7RdffEYqiBBpmXQM9W4pE7lXG8Al0n1LgUMzS5k+iU7I531cWHlGw6qXTjEcjKoxBLz1CrvFR
F2KlUijtW4m6uUC9W+v+wWuKyu+J4BeW+4q8KIlKaT/I0tsQb/upRoPERZoHxNy+sArNa1/eYOWL
KJigLVbqBnOs1mbKr4iqndZYKA5vLBtNzkQMWkK8Rqu4NFUtxzoEbtOplyu2FwtrPBKB1AuAC05j
0Mupg5lsRcbYK27lKZiZrv4l1cyNJAi9mTzGgaxKOFPeJHmBYAM81DSWsFgPr62y6xeJQpbxACnM
GXtTUxxyb9JRQp4mzzUeHEGNnzKGFE2kY6UYoMekFmXF/qKHnGL3qWNC0Ot5lpLDB9iIUgBC3zKU
W8uIpbgvH4jij9Iu1b6mV3xAlAy5b+30mMpdtfe/vABTVrXxKaHp+P0yko5DMrBdXDXRYS1c75gM
NqLVjn0lE7o6gWJ6/H+R7YdRt90dNGiZq6+kKcVxDFG5g8RtDAy7/u4xwXvf9/EXDqs/WK0r+YZi
gqBQi36Vm4Jnd3xFTHDcVpbNyrKJV75nNQLIuKfmF2PL3Lozq4IcxGeVAPiGsCDpjmTbHOJsHRKp
t7jzTuIBKjQWr9PEMB5Pq6hgpGUZAMQoobar6xeCmr3uM228wROPohKgu6YgKDF0fmKcqc1KNMYy
EsOotJFSjqYD3o/pLFuBW6P8IxpXUG8GcBCLMbwrvms7ZnfQ4dFr6b8eZdV2s00WF+2uWAhPoRwu
8PH25PaGQOLtA+opizdzKkS2x4C29/B6zINIOKD/AH7wRXe6y+6pYNUdiH0lXWNFsPmJIsLQmM91
6ShQ44nkMI64zq/aNgiaW8c6iBCLikvEUYAts3BaaKnBBtzzAWMBAaTS58RoXNCvoQ6YZaqYreyb
umDUsGljuomFIYy43Ltwxr3mMnVy1p6vMtc8sbCGqHo3DScwBCvH1uYcGXjBqGMtEDVVSSt0ccxK
dzXHtENBxqCAxxr2mKFh+VP/ACXpshTXtG/Rc2FX3fUKZ4McxHHnmIeK1mVU7ubcb1GzDCQGjWIp
1iZOgxDjOo2WLLHYr55lBYWsTAxcxp4hVJl6zqFatwWltncqmh4gxmOi9uptqFCWFVAGncu6Ywzn
fiIr4mBLzjARsM5lo1fH+zYgOEmKtGGq7i7PiAOepYaphaYFeJdTlPz/AOF1AVKy9RK3zCgMErD8
EXancFU4NQKzFKixG2C7lc2dwTOhsOsQwUvFfWJQcbiRprYNxuYS0GYWbdRRaph2es0OmV5PXMLN
GlR9U3ChoGw3yfuOHFlfqYovA1f96StqeVxxMDWOoE053KXmS2pXSIWvUKoxK2U0XE2K8ekaF2+k
rN9wsZYF0y9EcFMl3AWLDCWXDRKCY3Z+YYbPX4mQLB/rCiz3BBx8Mypz3UXLgo19PtLFr4r1jba2
8x1Qc6gUTRdZ48ysrxCrywBe+4hHg3iKN06qNmzgx6Rdg/mF7uYAGjEpSWNW7hZl3Ey1qCpGtrAK
esTAUS9C8X073+IIsxvl9oFwLysod5yN4/r+kag6TW5kAfWsxkuu3mJSW4LlvjcbQs8w0yiqR0N6
nP1S843qNVMA04xkef64sr5lFZF1Xp8xIrpug0lD8ccQSYnRbEc1dV8c6heMFLDvfZHYUBQAu855
6T5iulkK+tvjx3NH5yy6+tVxvj5jIXcA2AlCrq/r4iLbWS7swP2M9wFKgcPfMtAUGaF9m9jLCqhx
d39ZsyodsQ4TGbJeu2xVy+C8vZi/rHCzYGj0gFzZm/WMHVbqupa2CXTmBs9WpYsmWjMGYH0f3iYK
rPcGy/McZ0RdEXGOjmZKvmAhQCFWLy3M1e4OHzPJAMYUyjWdQyExiFjdS0Vv9/EXVYbRmsNw2dQx
5YudZit36xLG8sWgsXG+o5ZVxmYIlAv3gAC9vmZHI1uJeX4QASvOLl1FbdzkVKC0eamEvsl2vFzV
nMeeJVA8MEpGEK+sdLzFzdRGRUWgGoZ5uWu4UFMww5lzeCp1wyscwXnLA1cC7g2vM5NjucE4SUDp
9ZVAY32i2N+0EBt+YqDGTklq5b4hkC6zHVVrmN6ILcDZUpouHJMZTBN3GhbplgOb4n5gv8TNix3C
5H1hwViIuMNBOIlNmcxWN75uBsoXk+D++Y2BWDncCim72dTwxZCC2XVXcoMC7d8efxEKK3SNbxCA
JTS7hUFz2X5jk7RmqrEculf7ETdCquWRavxC7RvH2MytkRdDHBuq7vz/AJEBk5V+kBBHFEWwVt5J
wLOfeNo00PiDZnLS/RiF1qir+8oSk8fWNgPGae8f7KF04r1dRKScn8SjZbjUpKXTVQZW+cy7esKv
Tz7blheA7iKbFl/C/iFmh+faXFfWIFUdaqCtMMQtkBWd3KC4f5FBt7wcXLON1dfSFh5jCE837TkK
mTMuhN9zK7SHRguOCV5mZdpo9PEqmZjJftxN0VcAF7EtJGoevMYuVYVnnfctjzSm7g0NB2zHb5GY
oqHTSQIsuFlcykFZxc5QV5h1M3Wius+0GOSvUeBgzTXzLRmwAu8+IBAJeAo33+ajEpDOyfWEiGnE
WLBbWEPaBs2fEW1q63k6/VzcORycv2rWqlEuKyn7utR8Stnfz8SnGW9VCRQpuihNCir7/vSI4B31
Lu8nR6ylwpjnu/8AJe1pll4fzK2TRmLDRgW4gXojltauo62Cgrhi0AF4tmG5mI+cVh6SjD5ljKAd
OnxMFeoi9QY0tWo6VRQrovVz7p1jM58S3hlr9pnAHzGk3Auiy5YsYHREyfCU4w6l3fLzDIaLG5Qv
FdV6Sm17V3MjOItt16vcxbzE9B1AxiLnzMBQf7MhZbHUoq5Wgdy6E3xLqxMQblATOeZt6rqc6yRY
tr0mj5lVAIkSs9wHiFGK0y9vMFWvnmPfAYKjSXioGacTWjOJfuYCmM3qVQcoQYH7EBhaiy8JzMtj
C48/xGnJ6QxvUH4JZeJniGo76gvcU2SltViS2yqmrdYmS2ilKuiV8YltV7w2x8TNRC9kpecOYM04
7IE+Em1hlHPvNAbF5HeIBcIFsN/aVUSqeoAtoc5gmByFQcUtucX43Ctgu7r+6iCGXN/EuAFga35/
2AMR0v3zGzRi397xhA7FP7wxaqNt3xcUDJOXvEMni4p7h6TELxULtxKplMsOm4jDofmCpXWL9ZQr
prPUQmT1+kHkrXiOQWzWNkUpHLJj+qUBTZ/faXa9LL0Zr1fWWNrRT5mg12/3pBVC2eXxcFpw259s
feBbkJiGZuKU1A2oVUN3XEVC95/M4JV20zNAdQGyjKU8v4htAM9xFL4jZd1K1AoxshpDiafmL6wQ
ZlEYLbbJYWFNwyxAZMJvnvE3f5Cyy0Ac5/iAAppyun1x/kOwrhaSXpL2809/aO7a+8tvd/yXPlA4
hKbTFRiy2BSl0PUVPxOXVF9Zx8wAVFucPz6TF5NKy/MsFTFbuLqGmLZ/ssWOQ0gErgQLQoPi4mGs
0lD23ep3gpW/mvvL0SaGuNgr8l/7uNqZLOSXVvopVe6K1uWuctXL8CivaO2NX2ekSyhyaKxGgORk
xrn7r8RFUBVfY+sJABtj0thdYM6qIi2+am5cmvmIAsB/WZbQAZq+f7UFfmmEwq+ogjzmVzxELMRV
F3b/ALDEWZ+kwxWCC2U9+uZb0JxhuK8vWJVCZZ6jRMLW7u4VaOamM+koy8Zg6f7+5l4Kbvl8/e5Y
m8oP4isVvjxGjHriWZINViLotuJql4l6O5Z6QRc65gYzFjwIWCzCYgo4dZlLbYs795alz5IucTYK
CisG5YRDSsRdWwRBzZuUXcS8cwRK7iN4WCzRKnJ5iC7HhFU6uFjdD4ZRQHPMFQo6sYJgRvAweXic
DVy3sGrYlwpSpBdXE4o4g4X8Rzdf+Ao1xEMjOpQ7miF9CXmyXdgXUw1HuKXog1xzApAtaCUgRo/E
Qt3DjEO9pn7QsGlGn1ihTssl2zurhlU2aL+PtFaBw7jSYFZJ6sssC0+KIVSOXGXFaIrYyF57mhT1
8sv6px1t/ERePAccX/sCwqSmHOf9jbQ5beP5ljkaC9mG/wASozusJ7/slc28RDYmePEatKFvEwoB
Gq9f+MKA+7WjMGL0P99YNT3PX/YiWUx07vLcEWsvtODFo9m5YCn0i5IBZZWp2bHMdlL1mWpeJWQZ
Td1mFjjm172nb5eA7SJzuzVBbLyls7AoqhXholUvIyzadtRRTk5mPdAs4lFAzIK4/MtV1jU3i44C
xxhIiqdQwdXLri50sb3GUjHCRkVjJepU+hFdB4/MAMoMuaoMnux0igli+c4mYKCjNT0hCZVdF+ZS
8rV57hReTzCtNbBScCbKNN/wSk3ZaKBTB1uVIGVLqVtocHpBZNs9S1UPbLIVFWb79+PEeiNUmHji
/wAy6QbByrxuAIgkWwjVi6d+sFnwDioYZCGbv0jFtLcRTL8bibyU1UDatXv0jYFx3NIuLVgISAt0
3v8A7LFW68Tc9lnEKBajnkloc536f5AAw4bRpbnH3jTdaWbTScMby4upS5TahQz6E4qK3XHUq3og
FllmqlgYpdR2eGNi6xCriHtEJjUOyBb5lNCUqpwWx4CeIUteP/NtXqFtv3lk2au6nNwR3LfYY/Vm
AVA3pl8lholue8zHHcFKnMKFmoi73EtDPiWv3hRLGt3xBw31MIaaTGcwXcwJeuahwsDBcsuWHBDO
UQwtRtZWvJOBbg1xqFYw3e7ggGrlEVMSrPPUSl88wFKpxqBZWJgRR+YiUamBcPiJyBuCFcuN+ZQC
iuyZJTTu7lVrBBoXmKqMjMq3hhZ7JiEq8XUWJBDpitIGYwogaeSVkraG/eKQdCvXMFEo1Wfj8zMX
hGzfEquRYeT+qZBUVy3eIBS1wymweJs/upagaGoWIaafZitIYsc9Wn5JdLkt3/eZkDk54xmFI4de
I2izA/FFV9oIrhUqg5auXXwF/T9yiGs7mKENhHVEoq+4Mi+YnsCoQaUzUpas4ftE1irjTnJ/f7BQ
J/OY7GEY96ZJgg8Y+8DgXZXwzWXPUOS3MGcub6xLQmJeolKBXrk8oJWKi2DTXVuV9YqbOHNSyXo6
jvHtNDicyC2mnHi/5I4Mb5jlu8AGZtWZOU23Bsy27YjmKVTrMVVMqbqXaEo+rbxyXx8V8yg7urWV
vQEeQ5en8zAGltO7J+x9ItWeTX0ioc58uS68yxQFIVZiWwwWi425OV24hAKh3VaC9fEzQxhXg6/u
IWTGAXWB4dSqLDK5d/bsm+PmuZSWBxkqJptMGu4J+Lf6MISJoGaaOo7BDV3iaFTBfrDwKLbDUagF
tgHmPnAD0nS3RT+9olAF8Jcmb3cSbbitJC8RUVls/vU+Y0HANen/AH5gpXmt0xcS05o6mCmg0+t1
HYm48A17e35iEXqceoUwVuJWIcJdszSaxUzVkC5kGyqigc4dzJOYGHuYZeScH5iqnfiesJzqYy1U
odmJbcc5qUr1xGjMWluWUbHaAXWrmN1A3eJRjbqpQlpTMFIwbOqhrLkg1L94rz3MBEirAAtHLXMo
sYLouLSAZfM1klgoW/eLZ4lxR1Aq7jlW4ReJercZTeZTjESh7OI7MzA4TQsPUqrJor5IWbXvKTLX
tcocRHMw3mI1zKFJ2Sg5haavzMrbqtXzM7PWVuURjmVUsSu+YAKNQay0zGGwFfecDUWcj01K3MJv
fMUukg85wbigdaaIF7sMYFtw/VjaDpT8/wDIZCc2+sQtUuQvrzCozo9KploDwo+f2xwBaMW+MJUA
yv5IxeWKXjyMGyiUtPWU2Ri0/EC969fSIoOCZb95cjAVl+s7BMb9z8Qr9R95UkY+glfmW2KrcQDW
xPYiJdvBX1jd2UVbVN/3zAcHxCyK0XTOzzuY/ET7zS6FTfp+4uRzz7H+whRoX3z/AMgrAYb494WF
XbUpCpd28xNFUs5Dj+8zHhNgTE4oOTCvWy5nBWsFpa2rfEFFGioVkue4pxwEQBVkWlabSviFtL1M
kPaZKV8S7VqopsrUvYdys2xbrBPAojL1Mk4gpgkSF6llhY4CxHahX3PmG9KJtdGXjRjWYOsN6MSg
r3aEXwIYDmyquSJVUWr0+cVbGRtGRPRn9949ZEoNtouRg15b7IZVYQbMYjomlZpsfvAFdLvLLaBP
Of8AncBLtrvfEu4ESQUsXNH3iorqsMtWBFMh0ncQVVhbn6zSBfh7zLsAzgb+piCUzA2PfqI6K8rs
hIBKc52f33jNbHMpVcOTiWlFI9eksMoF0sSoDaptIrB3GqznVSxWgDCoa9Ja91CxpjH5IbFYSaO4
b6lg/wDHaEVZdwUai8XznczbIJVMsVcUfiPDb4BiaNCzSNkJwNltcR1jUC6ipH2iSorBeEaSLjqV
VNy8OKhTm88wcrUWuC5g9pdp9ZhY1C7hS8b4lAzXUXbcw7ZmKyQsxNktcOpWHMcRpcvMUyauGGGY
KA75i9svP2iFwPzDOWoXTRdQAoK8CcYmC7xGwiu4Mi8wPiKgAa4ZlatV9YDNblNUV3LbdQKaSPKG
cXBbF41UeVUQMEwittGplha5mQ1ULbK8TAlmvmDGvMQh2DzMMcXfmGzijb7Qvrse9Y/u4rjkc95/
2PdRfYv/AGPAoUH0iFVwnPz+oClS/wDDBS3V8uuIJg4BL+WbCYsKcFDZ8o+8COlFxxhT8v0gWTat
/e0OQN4e9n7jfAXgz9fzEooNg5lihd223wEL12LrPE33IPYxDkKeFa5juziy/S8xDm1+V5+tx1vu
PKuvtHNVVpMiOBd9QuQ7xfU4BFZ35qprgKaDxmWCjZEG6s3iaMr5e4fqay6yL6su4WoY+zn9ygX1
KL68y9Qpkoub3UtnFZ5xofZhAHBhg88UwCh3zFNdtL1FEAO6liiiFG+9QBeDOJdBqXQSK4iubDOf
75gte/eOiWo8cMTliYGMKN3BgVvEHa8pAeLjdLFgarxxGvhS+GfofWNHPoDd1jGDjz10EFRNInP1
NHG+4YbiehwFdla5lx3NtyWNF/eXt2Eug7q8XvDzAdq6m1PG1QlWn4u3F5z3GvopYY9voQAext9Z
caTS1n+uXCAum6Jc4Zby8xzbyfHmWniPIOYrBtu0Cb8rL6zxy1XRKH3gK58PeHJKH17/ANlkSWVH
O+XzChBLSNNYvxFZgibQNN8/qAsWvX3lFsfHUcfSzMKtSwO4/ZEuqjGSyWNoGjFy8X6x+iItqVbV
QDSF1mOYWMQpV4j3/MFpepmWGTmuIdM8tQCC2WkphIrrne4hQ3m9TP0zTm8xbwZ5gF6tgyCR4bgl
03riIvrKa7iW2yxtKsuXWBiosbanF+LqWHPEVRea4Y6LrxfUurJg6jS3ZiKpgLlnNSzObDUukjtJ
WwXyRSli6mwqYGprP1hbjcRErzbMVmGNscyq38RLiuIWEz6RoarD6y0LrfcyuZVtYJzmWcEFCzct
rBz8TQxXmBGXqPSWG4MUqnUN0VT5l4TKOYr37iQdTKcKmm+XUVJcYgXlnvAAtL1Nq8JcWs5DRn5g
rpeL/vaJCMCn11EM0w29XdfaASMAa+/94gPtxMUjHb5Ey3veX1a+0MHlWb4wwiA5g+JSFQQCu3KQ
ZGxS8bf65cNUpaneP9nC45T6xUby/wCIrLH4fwxSzgXfpLRwVsPiK2l5H1tY8ub2xcli3YODD+4o
FO0/EoqBtWJSj1X7QCVXvGzXPEHON6+sEEMqX+4UBw2euZke1xUAlDsash0LaRt54IlqKIf5MA6y
v0i0nSc0Lx5h6cL7BwPtn3riKLbPNPMrg3FstKrde8rAcQosc3nEWDu/1EKE5msbYNgqYrJxKXrF
zIs5xKw31Av1l7xREvzFrF6xD3wSzVG/fb2YgGxlaqAMYyGJWlMrd/P+fEpgCptocafZqGWDGxwq
zTRt6IB4oLYXBiPhocHs7c+viNgVAhxY+NUhpcHYol5w8HfrqGLc8Hmp4A54lHwAAAD06mobNTBv
Jy9mACYHeF8xwEfFv+/WIW5ZrfXrGBw9l1GYtrbmQq4cxUv3zEX2byfEtE0AF9nZDbKKrVrRAOld
3IwuO/zAYk4LfcvEJFELaLe9q1e46qL4pzGctPxH49DOIvs38pkBQvf9/Ea203f3/JMoCXpdlbww
Sh3GlyWfYiGTuGYSaKEg1gZ5ZibucRgeMyu5TYRzLiNfz+3EWvdxFEVdJKFitHEb2MIqboiKWUlk
pRt4mzjXE281xBfmXT6T0Z2v/IOK8RQtLeZyhrlmG0B6QWRGYjpwQDhiKcYYlHPEArETCriU5Ljv
MaKsBprmO2BgLh3cFHLvUKHGoQ2uyF6jtGsNRvUvBKvmOqGFGjcXSiHhAKwbf+xUsxzGjLUGnLGn
C0ZzUOXi4xLqIevERKPqi4tnHiUV15ga0RTCdU3K7B4h9UBYMX1DLTFxXA48R6EvOGM817wSLdOP
Ec5gzlINmk0hEppWLrzFKFYo/P5iJfoeOZUaSbIUch3LpzXBACkelRKQsvqJbU0Ga6/qlrCyUadZ
+0DlVK9iWrhU/UpALjXrKtbc5tiFFqtEUmB/vxMVnIL7wwxLy0Sr0UK/5946EtfINt/qcN2KE+D7
S7KN2x4s/EwApoPsr7xNzyfn9TXIRyMyILmrl0iGl/vmFjkaq+40PFj01DGGzOfmFl2az/fxC41Y
O9SivF39JrBu1LPSKZdXM6MBj5A+HcS/BVW2/wDsBm7Fd9dxYVWZyjkuORKAyiwUYkt+rFslcZzK
cJdH+yr+31gzIaKpH1hS11KaXqIgo3PqmFTErnOdzQOFl1D1vqYJS2cfH4mbAMnPGpcKisqaAXfr
/kIuM1dy+BAhoo2Qyl7VmHWM39PHtCnlvQWzBM7W4OnL7LiZdA4q/WVmwLbKxXPECGoOesweBVmv
WJp1b6Zl1wOq3KSL4ty0ye7LcS1uX+pYt3KuCCsUez8zKsImvEUed1mq9IclYyvJebb1iiEgrb2o
riGAA5BKxxxKW6DDXf8AVEahfUr0heBNr9z+oS5bCt9yma6prr/stSiguzNoWRFqw7hFA7qv70gs
hvL5pIaNjf2gnN08QpxcM/qBbbUdpcXWZdNcTHM8zlcUumJlfGIZesDlBTnUoglarPMy/SpaVzU5
ODF4jZqtbS8dykbx4jV4ICeEOqR/EHHtONahrWY7QMASwmKHTAp1ApI8I4AgBa+sBbanPEeMTF8z
FkJwuJnWouaqaMXM9aM7qZXUwQac5CIaKgVrNPJiJQ0PQURaGZWMRoJVrKoIVFBZ9OJlSNzFi0Bu
ooV0MXVBMAqbl3Ruo0wKs5Jk2kbburisuGRzng7lLmYaRLMOJR1Btq4prmLfMeI24rDzF9ncAQ44
v1jm/LNOpztl0bozzrfLGivsMf3MVOSlU7sx9oiBwVG/SVYwqW3mUNWNXKwGagO/j3G6H3hbIW7X
eblB0W+7ACGrucHOk+hHHBe4N7Cy4UqZ3MCrb37zBK40vvBtDpL9y7+8SOFiqs8kRg5LF/WVaNYr
XmArXHzUb4tt58XcS3eaPmIu69J8j6QoO1HusWsMJahypQLS/MsjLHhn3iAgFXTkwXBAEwCY53n6
/SVCAw8FbmWPW9vl9YG2gzLg+YcDz1A0nrGtTS3gLfGCOAr3lZLaqHY6qUN1ziMLGQ7leDGIvLcR
AxDcyPJxF0+krNSjAlnEa4c4JXm/1KoCW+q/zCrjd+su2sMQGi0OdRL+mP3E4loDlPSUfvuOVhGZ
obxQEFF35myjk1ADG83KKOx/MO8u7z3cIpx/MObv+uAGGyG2xrhq5Z5b5AqVdTnmV6+O6fyTGACq
QghSsq3SSuDUtTzXjnEKVIQcfF+JnhYOVa+GMOqppr2qWQepuVvW/wAxEoCzT5j2Npy7qFByaX1j
8QCC34JsTF/uMlbb/wB/cUAFWjcd3vObl9m/1CtHRLMYzHaThqVmXbVf+IBzfcX4n9UyONwFQNmb
nI8xZjKHJV5qNJeBcF2nUQ5Y7B1mK4FnTMpBZY0I9hYDApQy1N9bmYNFbzC6LjbCG8YlCu5TZ1cy
JiCOw9IWjeWI3FqpM+IesrCxUtl8TN1L5TMLTeYGSGsspVxsLXnUHqCXMGqZDjJxDL1Au8By5ll4
l7qD21F8waJ3iF0eyUXBrmpTDiUGlmFdy1Dm9szEDnrMKZm+KiGaylY8SnGCAzYdxIeQ5thjtM3B
rp2XVwumXjYbyWRWT1l0ox3EOMRIgYPecKxjcKBqBYtHKXUsnVwK9q3CzOcajEmLTNQIEFPzMWfc
y5FUnUsHiRt6uJ50SZffEAopHi5TbdU+LZaF1FIKOCoa1hm9TIFbwrm4K6WF3W9/lhZHeq9ZajFa
pzqGwOj4r9Sykysq08/qKsXBRzKcA87mOz8aKVd1WvfiKKtqHlOklOFat+rH9Ty6vpHmhD0npKqD
G6TXiIFHNYdmP75mDk00kdUYdGrtiymlkvjxM4K5XHas2Y8de/29ZYXK9QFa4rb/AHcenMMPtxF3
5lgZ2GJTFFBxuYcHiJ4epYF1bnxASSNrYczJC4gBL4mTw/MCIAv2muNcyroVKVIu1TCVpv0huPJz
FVClarv+/MHA5dLK1VLrPUKITPekM58QmqAOKvm6o5gusijH5go8LQPX/JnXOOYgQSol+bh2zNiA
3FrNQAq/SCPa8TSCzdmpTB0L89ykKwbN39f8ihCRKfTzBcgFDsGnoxxKl3uHePJ6QFgTOL4+bhFM
c4v0GWfWPPEw1NwDd1KCSqMd/wB+ZQ7kKrrv5zHQDhFl43X97wYLEo5oyfphEXdY+rLkWQnGIcUr
Xcps5mtyqTMyOYrnFT0Zh1CVV2YuU3VVVwgoajfcaVKqALbDo0X65qY9XLB2nzBGaS9cxBCZFGJT
yPmOMEWrd1AfzLzkpmZTx1HOisfPEdQoV1BY4lbkEGHMu4xyxFXW4VtMcRCwtJT5mKvk4ltY1zLC
ymKm4wcHoKJtlZY+MwbEDT6S+JeisDcFzBO+J2gt4mi4uL+ZY7c3LO5be8y16/2LmMLbR5iJaxxc
Qcmi8sS0mzNvcCiGqT3jCyZNdxyncDVwNhAq7tZjxNgwC8tMdw1nNzAi0hpfB95o3jdXiLcuG2Wp
jUDlNwFZFvPiUHggZUAw256iRpdEe5QqI0XohcardMFHIwEwYu07Inlwf7MaaMGB9BfgIbZG8FPv
WP8AY9vGmBVH4iltlCqtzcGygNNkxaP4l1EOGLT/ABAL3VL7MAgXS57oICuJiyn0wmCGWgpr9zDh
O+f8gCClBZb4PPxAI2XaD98faM0SkXSvHrHBFjFqyJbyhCro0UbH97Rp4C5ef7cMrBLq+IRAbcsl
iJVlZ38Q3VU4zNedezDEI4TS8p4dxQOZPyRSxxnn15+sOIEIpWOdRwdGhW3j/Y7ypaYpbVuppXDi
Wx5IinKXhqXxXN5m1jxBb6qNqd08QZeGtRWXXEUHQ5lqDmLcvEHXzHB04mTH4lhldupQr11AU9iA
jYFZl6zZq46w2reZzEquGVhyhOQFWfMreFHq8fmBegWLlCYlfj6Rf1/dxjaeJlTmL2aPWUWuWLvM
N3F3Sr8QYDKPnDLBTN1/fWDgAKXn7zMIKyZmM5cgs6v7+xBzfARvGsYP5j0W8GleHf2+IJF0yhza
J69a6jTiwsxDAdTFUGw/yJACGDF+kI1vCZ/vMVFV0LKHKhzLIQvrzWI0Ld74xLaaxFgvFTK4iWKC
l5lr0C14Kl/MDTNlrmYsvEGn1iUZxcS1xL8cyscxOB4lFmniAUtzzNGUMjmWIbw94qFoRadtvxKZ
64gJdMDhpOYZ1P8AKYLvMvipa2FQwMs7mjOZnNy+HEajXVRAiryu2AbJsvEwbXKVTX7gBYesKIll
g5lIlzA4p8dzG2bCNQLSy2VkuNM+0r6wDN0riYAKnJ8xRSA1qy4lMZq/eFC1mBWeupfMrHoZjftC
2zb3HUurrd1GhBuye8vomTAviWtjg3uAy9bqGEFWx1mmBnGHPc2E1FdcSwcYiusGNF2s1OyMyoYK
GPiNQVBZWYnyvuAumIMvTAhxnUVY7XELWGeINUq4yL9JRlirePeDWR8PA99d/qXZwBF2/YfvAARh
WcdXfvLYOccXbXmuajMzKoa3zz/krMjai2WDuJgQRyw5ipFKVfS/7/ICeA7Pn+3KuainPg70wZSG
kUKhqvb6kTAEp0VutcFXuNFJAnL4Gtjq+GpvqSGR0PgPaAG1JRvbunjOW/3LAB0Th75i6SRbBKSe
3MCIDYet+5MsAUuHIz+IuhadtCjxj/tTJswI2r1/uZYRgVQXBORNkziGnvmIRB20BfLr+59oI8SO
+2CSquUcihVuDrolGi1OJYsgu4HqiJpqGWXKGbxNvpcDeeIbCG0fCEE3AoULi2llOYF4YxcLYO+Y
tCsPcKhemIsVcJcAPrLiDcWnLhiM2cBuUUq6x65YUIIeEKX7wRQS6/3xNCVbf4hheVq/iU0WrrPp
+4sOH/f/AC3D6wEHjGYzTBzUFIrDOPbiMWOe8UwzAPKsNIKFvF/SY4VlkotaNZS+HEv4IFSj24KP
81KuiK2ZGdXR5l6JQ0cM9nP0gAuEAkBos2yvzWT1z+Ih7d8xrRpq4yq2VcUK/PqzaDtWf7smAqTK
n0/vaKwF2xCiG18sV7zLLXEotywyvxMlMqqBbjEp+jHFcVNKWvSOXmPcUWta4/UtcnMFbwF8EVDe
ar6/8mVrzABFPx3iF3Peb1xf94lW12ZXd3/sU8R2zRHJVVEDBF5ggZpw+kHtl8goF/e0o2LdlUes
PWYaqXqYihnNFEVDw+IS6Yuq6lqh3iIWUFlIlzD6q6i2E04YOF5zEx5gsr6QL8eZyRW5sxcNHpEs
6hgKfE8JtdbgZrmAjriU7eZb6KipZeJsYuTqIG3fjUoFmo0sbx1Cqa4OOZwKDm+ZQrXS5lVcTQGn
iZPF0wy08xQMblNmuseZRZepk3eGKB5irArG4UhKL4cSyx5zPdCL1LXlqAXZqsV3B7ojnSxpGtO/
Q1LpOio2y25JejZAvRkM+JeWXxQcmDnKd7gljKLAddfwdxO3otH0PeBbdRqOFnrBIRI5clNv+faU
4zd1Jnxx/YgU/VsOrumJl0OMHGf7zKGwDQY+mpdLU7cn/PMvaMBb4NV9oxmk8WYCj0M1vEIojlVr
f6V1Kme+YPGz4z7zHUrdGmu78/3AeojqIZ9fWWoQEDsTg5zx5iuoGscSpig/TMRbTU6rH1H6QseV
vaJZs7fDEbbKxOG4ixewXRgiIUhZat3v8Ja9DwLTdY2VG1ZhoFZrfM2mimuuX3+xEtbDu5Yj1d3F
YNH73NCpTZrPUd0MDCuLjermeMcSxXcqq8zaiYoyl/gyxdqOLjNHxps1LbE3zCupVXfcSxTmpt8u
YlBAo6HEbyteJRw9o1WtWy4lKxoOGO6qmVW1nvVfEsO1MC/UhLN3zzFltsV9YC9169zIObzqAzlf
WI+c1GvbuCgM9NfmWVlULw1+ZxPno9aqHg9rst5jYYvC+v72iga0bBT95uCtr2+i283FAPhV+e/i
Gkib9em9/WKxwWVGikuuswtiKyv+rEIUW3bP93BtoqBloUY1Fa5G0RYc5rExZU2ehF0IKuslw4se
kOqiQgs8wKsRE4ai7agdXRAF9dyiyiWXWHdx3WVN3LGDF8RbLVlXFtLwxBR3VT7MrWIBthsc9s1a
IfEEDFp3G7ItEP8AJeKZ4RHEbPdULwwwTuJyT/kLp8NQcwq2NQt+ImnmpfUx3nmJQPrB8sQxdm79
Zse4le0zVIQCdx6gAubc/WPgCqMEHkbvcd3zCo8vn8RVkwmItsPgwvXctuiYUe4NsdU3Kavv6TNQ
Rql5lUPuTPGSAS7pI0Khz5rH4jyAhipw7POZaDc3KG1mKwRKxGxSyjp5+x8Sm8Qdg/MQzxESU3Kp
yjKNr4lZJS2sIjBMdXa1U94MV5gnMum8sQWwriLIihY9xweMYPTMBs3VShS1D8RpYHkBXl59+2Pn
lFsvnzAzWt1y3G3NQcf8U/ErQZCqgcdZxdxw/aK0N8pi98aZjyNsxbIUv9SsMpCmUlSzWZZBsWy+
HxDIlFfdI8tG3pVvr3/cClIpbkL36EN1jELvjHu/sxAncKtu9eLEalihFeb3/dxrxNL8Nd8aJhKx
dqbNd7lBUmCsVfmLiRL7YCUpy6y4llfMZQpTGqm6ML0A36bjNAYDnqjGLse/iMiwqzjl9rj26NYl
PGY5GEixYmfEysVYx+/mVMjZVwHHiBQiOiGItVZFjxLUPDUKURzWaJsysAJjDEoe/Pu5iG2YhXY8
H2ja2PLMmEfJqCwxCsG7IGwesu36zeOalyVLwKDyQdittR2yiAWUZblYAy568zevSUeISib1Zd9f
WBW5RKYpePeppXVcwFtA5uKMI6gKtXi6mxd3VdxqLd5zcMBQxy+IKOleAFrouFpYXZRz0s6lDQK3
G603SEfDiDZhYgz3VfmWmRU/cbe9xKaOBL9rXLmA8mYlGBvO4NlBH1ju6qr6x22b+rLR0oNxVGEo
xjWIM3dwXUCjubLDLaRe2oYL5jb5l6cwRLVHgrcG3MosMqDXq/qUrpuqU+ai0lOd+sczUzefEHGp
VOS6mF3NFksSrahx4hlW54bZZmKp3GkXohh4YDcTDPP0jp2EenpDFk43FjLi5eqj04NVL3vEV4iq
x0r7/wBUy2ICBzhit3xLoLV/ELMS2ArWE3Mi3GpWMXDHGeY4XpqE0ezFuvEysBqumd+IbqFqj/xU
OwQHkVOHuVrRrmo0FmufCUAcdMKu11NKPcNj1UqpQBLMa6jXCYKlKWD33GhXNRV2zgvGolkBDmdq
xuFEcmpgAyPbNfqGzxFYxdHMQKxfoxS18yrpQ3FYcrzFALEr0HeYN7G224WTjmNrvAnMGiRSqPt/
esQrhiy2OlvIcLmUFgXWyw58eYvhgFTJXeb4NPEqG5AQHWa/nUwroJwAgwRFFx94rJD5Zeq3S5nP
KAplNXgKp4iaNAINZ1+ZRYbUoDB8pT6xLECpnRre/wC9IKD3DwbKTiq+0uJpYL4wMB22V3rP3Yyg
2XHHcEYR7ajOate5Z5B33BAhWthDcAOK5dsBFF7HCa/ctnJbt4ljbUqGowZ9ZuVw/SJUO03uIqdA
MebZVZdC6OLCJ5NEdXYK3ENxLyGLi3iFBm6mhuL02Q3n0iqcy83eJxuEfQfaBWxhdR1pxrEZpRX1
gp1cRosZS4MeIXq94leMbgmnUvQXZ/kMxhlrKvH0mFL2e+p0glVLKkaK9UqFRVqnXiII0wt684hV
hR8aicn/AGUuCdZitfnUIWTm2/7xAqDwJ2MuTtriOimjKfabfrlwa394XDi2Zz/XMhSsPJ9oNFgy
n+SzZzqNstniJOGjLz8xSAKzfvLJXTdYxHaTYjrEy20maaBqtsurC6qci9fmDoteIOW4ILYbWuIt
Z8xbYll01cCKjgqXjeIF5vGtwUiOb0SgTHg7lDUC19oCc6cPcRW1dZftMB5g0tTqWavMXNdTLshB
apIKVKp7qBSamxYRDKuZgvJXER0nFcV+JV1W7lLq4P8AfMvLmXSNijqJPfBKjLZWKmVKzG7zLQdZ
8RAyctPxC8y1TzcLOC5XTuUWGzNQpVWvWDVJuW5KhjFnTjdxOSzcW/WBbhgC+pa5G5d8bgL+5kMQ
xLYb6l8yqzS+8Wke9yzSUOPbuNwZsS7dxECbVrrmZVEu7S4KxUwb3MyoOMueIm3M5yzpeb3Bu6i0
GeIGiXTv0mh0YmKl5xkm4qGHnEuLMmIFjLemIIY1F5QxbzBoC+ERU8Y+0cUYoR6YUZEFMBX4ftKR
aq3T+yWKjePkPjxiUr2EHPBm+JbYlkLa/HV9EqWLcYOYUhW+PSABy68QhTuzXHEvF14b4lA1g85i
3aLh15gOAUYq46tWIo4yhyY9FMaBTBDwiU07S9QKF44jqoeRAaUusVmoDB7JQOynfZZMYLeiY0T8
EHZptnbDbQPy7mGivYuQa1KCUw0y8H5LdSwwsLiCZVBlllp4q/e5Qin4/uorYLVwd+IE8DzN1cHj
+8RRRVXnP96RRXrUTBglYGbAt5YIXRTFgc4ICnpKFGc4+ZtvMWUbahnBtlgcmDxxGggWscxWFBKF
Niu3XiWiotNdw7SYt2qcxE2FU5xyQMpwbiwqzga+PeK4q2s9f1QMFX1mFzYtwNqKvn5gR07Jkiiu
iIVkV0Y+IZmheyJ+c7sIo8RgXetfEpvwVYNe2fmCiJwIxdt7pF6qiQW7a2kQxjlT2lHDAckuaPCV
WqMPljTWwHK5x8xOLa3xFVeI+BEaStQArNOiJtnuJmlL7w3V1BfiUAwu5WdTSoAVrbiq4lGQI7lq
CqmDq/8AkMBQKN+GNg3kc4/uogCrvB/e0ppjMNPrG7NA4ruGLotg6YZRaKFuOkl4O6zBzEzjiLAB
6zPGGZ6zxMVTvmHM4z6wVtNHTkjV4PeYGZcfWNhUtm5V0C10EU53MJFdI+wQBF81MJWKi6HdHxmJ
9UqmjtqcZJy1MYxzmFjnYzFiopjzmUO/awKsu3PpNO/Ny2nTD4jhMXAauKhMzNeJpZDN2VFqg15g
iNA7uPtJCh55lDepRRZrj1I8/Mu527iA1V13BQMpSxl0vJdzFAFLjMEImHR6wbAq0VL45xnx4iCH
JBRY2hjM1n/xFKSqRjaQ5mDdtnELOcxM0pbq5mvHUXe85sIcaspfTR95QoJrk64/MtKjKP1/L2ZZ
yYPXMP0qI5dhdHFQYA0P3/EUcrweIKFNHVpBxAX6iZqGA6M6lUAwwwOl+ImY4VLF2p1AyRSc5uHh
VTy69J4KpFka0ycH3/UAngNO6/qjb74MLsfWKKdDY5jao8HcdjsalSmkxS7/AKoumqQe5KCC1ac8
1KNardQVrVkvmVQtBu0swu4B1Aik1AwLRula5ltcrLGMCAubq+eY5NKXs7g3sHKoF3FzmzuzEFZs
y3qOJk+G47oX2Sroszy8RLXVDquCNFE52IbuW4sE4Y14Illd7g1VlPzKNkpVCaucqi4HEtSG+ILV
4gbePp8wpwHOM/zGrwzQSlFnRngTP1mYCXl9IYAi7xncDA74uKOx9Jw055IginYPpKM15zOEc4hd
nhZC6yiltnzKlq3LlRZx7S+ii8kG87OYqNKOgaL3nuK3azZK0aoshADiWMOWYKGmuuJbcBhHzz7X
MaW1DezuG26PmJWJdpRxMgGsweCAGYswwGW5hkgKgDjM00y9lD+IU5cUTLQ1RtutXHKVvxCkBzUc
2DT5jdk9a8xusENoSlF+sxrgY0Coo/M20xWIbXcCxGWX1mQ/eAhuZDHGogbogAtXUdHBUWUOR/vi
AUdkecmHZOTWLqeqWNV1MgqTmViHeN1OwDD+9PtFoK3n8Q++NKu6gLeeZx4WU8E5snglPMQupfDe
iDQvioIuil1fxPqJZ9YC0BfSN/ECzUSjqGipi+6iCUWrzxEvnibKckKSpMsmIWwuCFR8AeXdEqq7
lgaOKgNLxcQ0cywKA6uaLomSTQVjgPWYGzLqUAN2ufSFtMGWooFmGqYOYLNwfFxMeZlR5ncaqAdb
ibU5CUBWT7SktdkLLKQDD6yinoL6L+Zuks2NcjuHQCObGfIfiKARHNGQ/rlRWCpX5lkqbsLB7xZf
C1fHpcSZWBFq4IIAKWHY6+6/SKwmiFQrODXxxCxq6NL0t9PEsaiHJDCwVJZv9wFqDNVX91GZSg5b
qNhnFvvXrzCoOC1ONV/2JuHdpKLsLaNbl1u7VYuBWKTqWQaVzn3hC4N9v9ihgdjADbHLGgWpr9yn
wpc01f66mUwLtq6jw2CcMUUHsV8jENsd0z4z9GBW0VgK+4V9Yd0BBLE/8gB8TNVl2EHq768wn0RM
S5Dwa9SdWqzr5jDYOOJaigOSC2IcwSWLOCzUet0vBVxcLGtQJLgqzwTMuBmRYtz6S79TZCqrel19
Yr1q814hY3rFRWufQiaDgCX7kBTOefr9pQFECsmncI/J5YLYhkr9zNgq8VeGEBoeaY1rNH4hjSnS
IQGLd4z4lrWRyMLgi8zELksi/wABs3HC4Koa34iqSt6eJkCbKgcVtmOWi1eoBbK7lZeg+G6joHBi
+4KgSN8yl7gDBa5ZktGuKgWRV4LgBDpalvaXZPVOvMCXiWBVsVGLltBi5Q8w092Zs3TYjsJcSO4q
lDN3xLcGoFHMstRziZziMg8oQEMiQsi5Re1cxNG0GbC09BGvoTDn+zLOLmbocxtauzcwlPvA2oui
2U1xHuVrs0304mfDGIaSolWwxCgOeWWA5ObuO+ZgLnAXeJXzcaFmUdDcOA3BwN0y0KNpDQDwMzzo
l1jhjyjBXFwYF3HTcV298wAFYj6TsywP+Bn8TgurmDJKXK8TFja+SVvwzBUZyFx5VxEyC65gXALF
r3mSXiC6Y7qZpVuNlIFfRFVHUtQWluv71gYLq4W4CVALs5gkRuFFkrr6v6iAW7aiW7d2ziiF0W+s
CJQzRFoBg9/wQcAVo+6/17ShUtiZIOrKhS7IhPXTcVpABqhzGU2grjmZ8EAu2OXWriR9NBI7459Y
gFAUYX81Wa9YgcoBVamb+Bj2V2zERAQ0HH9uWdLN2AMfeDBCi6v4mPpbLeRt7vxCJS2axmoOTdKt
aY+BSrVNR0DBiD7RF7AUrzMfhViqWoyW34agnMqOZfGi6NWA+4rjVKoutsRSAvEblPIEXKHVtgvD
jnEAqz4AZ7mdBRtCvYHP7hsIqlM5+axcCJBSioyunEMi/H0Jb0+7H9xFy3ed3DLZtlbviNrFwFD2
uofi84EG4INjcrQ7q6fS4KWPdxMrknpEOJm8es3HxKLQB7xFgFoaj92nJB1iKluWqYoiTF59JYQF
HF1GLXdOho/EBuolTgwFbgce0ZYvKfJG2XS9QokC3qahG49buu4ralPiC+QL51CjRwxozm90y9QZ
gQhSmYdURtFnobXeoncq5hRLOm42Gt7zcwbsDuFNwXXmYEDcH5MulbkyjiFFYlPcFFy1cwVwQdKl
FlZzzNKvEKqoR3HV/SFjBVl16TLpiGWDg3UGCuvzBobByYuRpKYHYAwWtTYxguoWMwQNzg1m7uAJ
dNxYx4feDQDGIl04jVVt1MVXrFaJzKtvqVmvvMDaECnd51B1iWMwiWYlNQZFSzMchYWczBhmVoqq
YioBPEriWDW5Xe3OCpfsl48zIsvvPUFJe8ZnPtC1qvMVeEClco202tLYaEbTmHEE2ysSkL7iloFG
XY1LQ8pVecTvB14llh7opXLnDGi0KyRC86uAHcXLRxn4lJQy1zNExtfn6RORttYDOc9QtCJzMYtv
0gG2kEhwgb/vSZBnmtSpQf38SjR3/wBlKI29xUzvDKSObxnEzqXVZ8n+yu4wKztGivEsPRJLOfMo
eneOJVFJTB3+olNGTHv+okI5bM6Cz6yx44HxS/zMYQRt3i/jcaWDGv8AsCFoqrNkCDPfZzh+kOOn
pvHcBPEQAH95lwoNNIkrNyEpZ344jQvAx6TQVvo+I4t194zNqliWyNDioayi0PMVMjkarqVwcbFt
de3rORN0VLF1ShjxGTejpdE3q8q1AirN6yVCwcAay7v8RYet2J7e0FoMAUL94lrbbp68ywu6Wpi/
J+Y12XbSwZii3HHXwXKgGI46Z8sEaDVGSLttHNGkFUMc63MQy9jmNzwGaZRszuqSvSKSyvp3B3FD
u5ws8QJuXXNwjVYJcAOoirrldEPRSBR/dRlGM818fuAOirlR/dTUbzqn0/dS6usp9ZdULr6wXGHf
7l/RHIsCNKdVMABvUFd+JeBt+IixH7QgaxuC2Lt59oRjL5hxvf1gh0QzeH8xrKiUBlaG1mXs/Q6l
B8Q2bhimZqsb7ldRKDsbIOxIzmUZ3ljtADEuHNQJRZTrxKrM0zGCnG43CKlm4JdM0+0DFVCjawxD
JrzOh3CgnCVmFAuqH4CzIug4wS9vMS2ohVkQLeyU2Rz/AOmQhs9pRcUOrucVAqrxcKL0u0+kxRV5
faIxAXUGW3PMYGBd3BeFmhxBWVeXggN6laxKrfErxU2qo4wxPFS601HOJebhurlcTNV1r++0cXzi
5wrk+IqmgoPzkl8dTF50yyL1x4iNo1yc1FnzVZJden2ll5LqUbRrx3LLR13Ox9ZgYKiWLwgu76ig
OrdwoLOcTaWhlGXFy5KtfpBhXuW6VVGXtKFssZ8V/iADgLr7y2wxVtOsx88bYoOidREwas/2ILTf
L1Ymgtp6Hcb2HkOi/wDkpONUWurgQGioidVAKTKr5fSAYKPMwzgc5VbTjUY9Rw3vA/mCLoBVFXzX
wH09Y1dYujQXjmjm+Ji7YoO7t2xnY2xZKZO9fePgaVw+I6g5AWnNO6BmPYey5bSNcfPtCGmY9qLw
GC8n495bTNjlnBNucmiFQyttnc4Do/cQhbz1p6qDSVc7jvdV4+kMF0sVKPvQRxAl9y6Cy71pI329
3vqKOX4cDURjfUADDmwX8RAVacflcxC3gulk+tyhINb2ReF3RSIqAXSFj/VGnVDmuJjw1bI6lGfp
A1AVi7qVjPXaWkMJdvCvb9wvVZrH7RYN3riFwDDlKxJ9cxNTRvMcRt+KiYMjhUfWWQ3tH2iFSGiG
KOoAaMaD+95a4V0lCXuJlxC5ULbiFlT34hClNLDHMG1PzEA0K3fMojj1bjxXYYM7lj7u4u93cod8
M5heQc4/UcjGeY2wyJYujXPELgwSqheu0ePl61GxqlgF8wClgNJRfMAMA1NoCtagCh1AtMS2Uzrj
c+yWQHudHK6hZh3rWpk39ovAyl1iKfPMs7mWvTfRAb8wJQFqRNjb9oxxqK8oYXBahdkxS/sRXlzz
7RAt5qj3f1cXCfWVhKyhqn2gH1gxdQsqrxONzSN1DDnUSgfwhSKjdY9YHvcciNDVEDN64ll9oCr6
2RKLUWuHqUrdVi66iNQE4ToGTZCCqgfeU0EQ64gWHzFLfm8S04vmLnfvKLQY1i4Uu8NyneYiZHrW
ZgmwzLNqzfJpsi8autwKheP5hWxhMPvKUPZkJWVmjIHmUqzLMhnmpkNsG/EXiCBUzzLatgLFyUsS
wTQzSnmP894tXhSvxGydcsQI1CgzEjVvWDQ92Y190ofCqbmDu50Q2i4tGJlamyg6/iGSsOFiIheg
hznUojaxVo1PrkVpT/GUgEdh6Wc+dfExKz+YfwtqY9jx6wBgO8Hf96SrTZxi96/jxDOMWhoCr243
xEREYm1uvsX4jFbZznmPhugY+0VWsuTxHGwktCqhQay1vfqDP/SDJzwKjnKw1gDYvKD6XVxiI0bX
1f7ApQprqIh8Y1MtNBcrNbtuuolJ4D7xgpSsAFzniW1t7y1yspS/O+pgaVbbr+9YoOm63xcsaa9v
EE+xbJuZRYc+Zu9oUpWj8xq3IYeatqDGndfQgRZQ04vHtzcb0VtrPbwP35lwyssJnFWlvBcVQZkU
kc1fnNxNhjFgr5iJ5cNCri2iDyxx6SoLC61URtOd0agWUPiY4Xp/3UfkMJL2MHzKg5mscs7v5lcI
cGQuOu4JiOzHxGj6KgCiLZ1/fxBQamvhuJZvRi/f9Rl1z/2XKQl0XiXFDNMF9AvqZxrqrZ6QcQTF
OI2o6qi7IpVA9o6qpzcyBcAtQLL6S2OC8MXiy5mOqJTpyvBFrWYMlY9IlMMAu61qBvJbTcArtuIF
pUtpcRMhYiV6xzdNEHDqOeoGMFpKsjolnDRLU/n9mDndvrDm57+0vMdGaqZaWThTbC1MzSoiqjrc
+JxfET6y8VNm59HXrkhVbqctVZ9mAtgW9xqskXOCFovEKumB1NjYbu48qla5jZVgfWWtJ+5yXgJW
JZfKvP8AfmFQ81HxBnP8VHQ3V36sGhrIXrn+zGks0rB3TJ3L6TVHFnMLBOjEAxbvEFAXjdQnQ7m6
w4j+Z72Tm6myBhd6vHpMlfpKCrXXUusVUN0ZXS3hm3sqWcItHUVS81cRhxdwxxzErkefSYGjMVNM
y17xKXBca9PHU4GaazBFTV1ZE8NjmC+hqLwOGAJ7XHaVo/8ACmY8y9k3DBZdZgkg4c1LtwJdA0ts
EKLdJ2BzKyXZbzKwWccnisRsL3mp8RHJI9Hh+fosAm7u3HHH6hB0Nnw7rzAUhHMoQu/B+YSGzvtl
dOPrDFBt3bznr08eY1i+laWqvs4+LmugibIb9+I5IuV36V/kdBsGq9/3KExRdP0jjK9AvDcrZSGN
fZ/szKRn0wcvm5amyttlsc/ZgIBfnm+otlpq3RM5wPMKC+mWa+Io+yP6rdLEBpznUOa85MQKQO/a
HmQDGM8ykoWi0vWvywzIIKT8v9/sMkIoguZQPwtQyDrRr3/vSXnoasV94uFO8wIsZXKsekSon6Pp
j5gWGOsn6RgoG0PI4e6itpNI4iyctdE97jmzbsfI/mDlhynHvXXrFHlzV2/kr23zGriArV9Fc0jr
cc2Oi11y53EDdWy2fiBCzeLSZ6k2POba40V7wjomBPG2UQKl3bBb2Mx0HMx3njH1+0sTTzBpBtFj
piWr+IF28EqahKtr/ELUeNxlBrNwpjQfVKQDco9E46xBVJfDiJowl6ey2JUunbMurJx94jGJd3Fd
0c9o022nZKUAupZ5o9IrNDEpp9GKZMHOYFKC+sGQQ+8TYh1iWL6e5XQo8xaZja+rD8wtFlBgeIK8
oD039f65Shs19JgfbcaCDW3FQOZ7S1WYu4vUwzLLbtl+IlhmVivtDzknTUErOoYDEQ4SwFm81/ek
dJWZZPPD/fMGi/aKWTW68zHLPUDLKY+svHmDyH4guLLzpivUOephxFTRcX0luv71lKt08yuoOKhT
c0cxUinOmIWEBFH0c/SHBuszGb+ZfebzHDHdRM45igGVu2BdBZLRGW1uDm33hbRnicTncwFLxb61
EOCDJXcCCscywKzZ3FekvEEG9KRgXrcyFZgFTY+zcwNjBNML6dVLc9EzeD7QLYip7HCQKBWJ9I3C
nhxFvN0/MGVGuM+syvmIADLuMsrHvKfabXxHSw64CYlNnUopyoqqs+1FQohdZtqUOKEy/MOhhcmb
3KvYoM+ISIPacBgiTBwDXmPNClLJ1i/X6e8CiivEZd+P3GUgFcm8meOImgejXFpfkmfFVahAlKof
iGyrOezMFpmvfLPLBr++sFEmezf9mVcw06r+/MYsHKcZmMG7V8RH6BlwBpdVrLzAuEQT0y3LTYG1
dHB4jF04biygAVt3Apb3LQWUpX38wSyPWIGPMB8evUoqXj9oPrN0MvjOKdHLDDW4qPxF6EXnKe2L
wSsoMMEDodvEtLNXNQWQXq39aIEDBwY1b7+8XCBrhL9v70icqdkBVdhOkMH2M4fowHwLCkaqm4XQ
cOuIpwD/ACEyyN9Z4/u4AGGxjUrhLqA2rOD5hCRdnrNAL1PcS1LUMeBtMej/ADHffv4lCo4XMtVu
3f0jaVwYMv5hYBuMG/WUMX8w6Bfr4gveb2GSVJkZIDTBcseJeFoTWYGXV9Yed6vc4wditx5Vs4YM
c2ixqALVccwwEqN6I2NVHjGY5zpJstVegY+DjMqaY4ll0nmAAK1uvpDzQeDKbwMcQbRku6jixMIu
FJko9onFQ1C+ZYOYJbx1EU6RA7uyaVeIX8RGMjmKmK3qJlWfMd0RUOp8wjdcf1QtaZa2OE+jLcGv
iXbBtyT7S+z36g9MC3uJmGDDAvqOqBgU53uOcnGJfDq5sxdkK9oiiZCLHrGheXEtdHHMVIKZaweJ
QzeZszCq1DiHMU8yhB0Z1ftCDyJLM3L5lqp9pmu0Mi5TxMrq6FfWBwCUFYgBL1+JVS88RYbY3EsM
bilB+YUWn/swG/8AkMQP9Qdlrz0zIiI8EdEdFYloVxzGcb5iVc7PmWs2/Up3/saDlFKM51FsK3DZ
btNzFE3LEKwSvRcvB5nI4nFRngUBX+9YdQt4iAGkKbP7ipZywSxq05gtTn0g5BaOABe+2ONRQH3g
sRCSw9F63Vxq/DTWa46uyOZlS67Ml/z7yrWuZPN/SpRkLLz9L+ZitHfibEWIKM0fMtATOmYSHNGh
ODUSu7qHfjVHLFpYq7faO6VWxg5YuGI0cmGr/ncTZH0G2LVunkuvvM/ZrGSN2IRa63BArF65lbyG
BpfmH2pTXD3AQ5qoi4UgZ2HC+0MCynF+I9lGcFe0qbw7sqPNLGsaxMZOTOPvMA3Dd5Y+Y0SGDqlf
WZmUFmMEaVVkca9Iy2hnKxrz7/WY8BKzlrkK9vmW0QLmjzX4impNN31UJQWjp9oPBh+WZhoU3q/P
1jliKv4nFIIorZvhbeolqi0N8fEN/nUMskTiYv8AvxG2nGZYeyZqo+FUmNReYqbZVvR4i4HHr6QQ
Vbw5v+8xO3jlhrbS64cS4lsoVM3FU5lKde8Aqtd6ixc7ly4JHWleLNwS8ekLspPYJYYJcZw3c6F+
dSyun2gbN4uD2Ii8N4vELNfeUtwHzcXMtvEBStckLEFbaol0Q0W2Xb1F2griKVQnjEzFt8U2fWJA
06sitIPWoDeYM2ZiYEfURv8AMvHNRAwoPDjcutYSAK20mOIKtxBtVS/eMjz+xOTiAKvUG1Rkp/vp
BKYANHwywe/WZVcZl6iDZLKa5l0XCnjMx7RbEWABxS031DFFoJvTAbVbUFQety6pG7lAw5lrldwe
GPB1ZKNko3zMNziJeZRt7fMOm5SjjiGSt5zMUQXFrREVd45z/dTa/cvmBcKsD08wyC5gGKLT3q/t
GUch7XP95hsBYrs9XX9xLUWcYgs1zFwcRpBHeL2Ty3wzxm5YrmIDhrmI54goq6jWMijPrFq30mbG
+oGMSksC9vWN3bcqlOKyZgFTnhKZSqjtujxArLXcw5anG8YuAtDRp5lm1Xrz/X3iMUVXf+IAAAvB
3BoKSuLlsdizOfETmkV1HflxoO3qBKc2iil0Xrr24iiksEU5K0+N7PMqPboF9VLMB8CQ9SJugUax
7u6z5IT0EUrdXr2/EZh4EdSxXwHMJTju4qSttDLAIZ5gnI8EY8jWft9pYulGWU6LDGfrHiJ4tiBk
rAQmsGlcOT4v5gmOBjNe8oFlLQerGR5Tgy+9wQpVoAmO9UMep16QlPAFIfSil4e0tqMbvepQCtjI
Es5Q/idLG81LFpLYRqjhLqpzlVKbcYf9YEJLXrxFbQtTbrMo4OmIA8YV2nEJVRQUc46+Y6MXmwdC
Y6x1CJZpm99PxBtDnBuzUvHEtmjtXis+pGvsZ1nZCQDLR979IabDq6dyiyjeeIll2X8QAErFI7jF
1aogLS9+JZa3Vw0b9+5TZbfcpG4XJzucIYcncRlft7QEajjFwLqaIrZMjijuV8ur0OYj8kvEYiy+
ohQhZA6HMAYcQNI2u7xWvxL1rBFcEiqkVfWAsvLzDAbzqupY5kZcHaLhDkl0uUKpm1YM2ivBEG15
gnI84uXcqTDFPTiNGVF7IG4L7hS2ZgNB6es2URjqWx7RALLGHq9ZkC0yzbnzCAqR3G+4C8t8QsRR
bo0hWbepmNoRRPELHFPtFd1nmXbmZgl21DT5mKVKY5H3NTTTjhhYAqaA5jBYWwqppM3Bit3lPtOY
0lVlmSYjau5fGyZuzuGAXL4N3DdRVwHJbEwdwtzLbL3KcUSJQDvzKbrGIoqRFkALwcEs0cfiVitT
Yia1LEKsrF8Z/wCzRWyupRsBPoiIbXBg3i8MRV1mUu4CRc4hhs4g8iFkUrEUoFX0GIkseyOAS2t6
jVKAr3uC1OXFZhth3coCd5lURs+NQo2ntqA0JzeYqKdlm8/TxLBYR3h/UKKwHClXBRtx46iXNYOY
q6mc3FSZSDtsjQCheDcoqU3RZKljwsjGxve80xhscaV/EoqHEAKx4Rd1mCi7yY5SXqELQLeWFb2p
OE14MvxFFTQLqw8X8RAFZkwrQNAcxwNijlTXHis84fMy1gMl0O6X9M847lh8sBrj8kNrjOize5js
0Xhm7FbHcJDvgJSATTfcCsBhq5Y0N71X9ccYr07Xnj5+kCfhb3DCxWvSaG1RFofs8efSBaMVLXi4
wpA18v8An6iWBmTqNlE7UHuNg5PSd1zAQ3hWiFwILXBj9TG2vB/dsHIpQMY59bGIxcA3ztmdcNMU
RSoLZu+4WBDGIjZQL566/uZZohfbApcjJ44YXwGNYOQzcoQouEVQ21zE3IgXu9OPtL9Bz2NFV+fo
+IRRxQGjP/f65lAtuwqAvkHjLnP8S8801nvx/dQAGvxEYKKr+dSl6nGWUqTiKm4FC7wzJC7rK87l
w1kRxAqLyFf3mDawav8AvWblqhf+wWdbmBfBAYqrGmuIKbDFN8RHn7lEFYd6ysc8jirqICDhcI4D
XodxzFqADt95WwBBi3BA8JE22GUS8kaBV+YtHVAs4I9mr29xOHHBUOamoic9lEW48EooavcRwvYw
yGcMIhza5SusPTHaKHXiDbTTAUFRAcREscRyl53u40obN3W4k2ZckslseU9ZhyJ6xOgsKWHUwaun
tjRq7vzLA2oz1UMjI+kstVyZb/EAKFtSXcsfhFef1C01U1oWYIKF3dyrVW9QRd14i1SElK295Wdz
DWWDOYrwy40cf+Ba4uXh3b+JTuprwi+gyP8Af2IOPPE2XKA+scpCrddQNZl2Bwcsujd0d3xPU+IU
R3Lpu8QGZYtM0eY3kcsBTkcxw2VkZhkKpuPaThevE03DK2I+ZQSzcBdo/MLmFJm2JMi5tz9Y9Kti
vLa3zzFIFa1Dk1niGGCKrbictk0+ko2VEBXMKq+Tid8Si7FD7RqnWZiy8qq8QrWuPjJAHzkjWMVi
2WGW8amArVSuQ9oNOrol7BqBWYT4lCCj1c30axE6hkWA5Zn0W6LVpvPvUACvflYxXjV39MVAYEFX
Lxhv09JnCnLV6GDkpqzslLYoLFCm2/TCvfHURJZFWunGCPQ5r+/EVfbdtEtgW6pxjXEK8KNtuCt4
/twlLLqzqWqNGlowZ/UDWdmO+O8x9Vd0NXG1tFHz+oputmPMWG7XkBoPLiECUti0HA8H1birwDnX
iwmRA7dP78QWhqA3eKgIuBBrXXbCjDmhz+v7MJUi6+p9IHPjNckzC5LbaazSvxr+xMjWm0Xdt516
3Ei1LPQvF4+nrKTOrXgxg9auHGeAKWqrg4194rbsW7z7SvUwq/3pCwjVJ9dfSZKyPPi5wUoM/wDf
mCVqtxJQGi89wBpfbXFxwAitL/upcA5Y9/8AL+sRTS2s5e4KLmhEy7P1MLTXbe4lbbKzCwFUHb3d
/qXhTXdxKGqc0/mb3AWPVSoK2c3qBbU2RPbiIcCgr8SoaibdJiJiM99xl+kyLgzcsFgOyXZqxu9y
nUSxl39YbighQoxGMOCHKAHGI6oJGtmvfiVuoBMtBd8ROWBdOLiohQ35Q6qo3UAWWg/Uu58FR4WT
mcqD1zDalxh5hKMnZUQIFVgqahRUqGUzjmUaKYz/AHia7Lll3L7zDaAKK1MwBxk67gcoWeOqdwd7
usJiYKvTSSqROsS2FsuYMRvjLFAywU+0zN2S1EQxlHEAWh8xVKc9RIcL4rMGgo6YWy2VE8cFlNRx
xpJahTOpeKq6h0TFjcxXiLS8TIJCje7rP1nNczmUUHv/AHxG6q9cR3REoue4oWlMpi1r6ytVVV9o
DrM03Ec3Hw3HAZ948OoCuNEvJZfFQwYq5wGC99Q4NbmCupeFY4ljDOl4n5QyWwbl1sl3tUdVAtxN
rvEABmxzA21cMHR+ZnsuHrF4mgryY/vMGwKgrujzLcELm84gvQMRUbcdQOLIPjMuEFhDKnI+CGBj
bLvMzcyXjZ+YIWNW/j/YlF5WVbFpLpGtTkZ0ZdZINiN/uU43/koMFt4nYo2CQtqLBKsiXh1ogrCK
VxvNH1+kTWqIWusXZrwAygvAAoyLY+uoStRKDHrjzX36g5bcnfBn+58Qkui23x/tRIVpsLvPWviO
iaSyjLdQRowVlk1BUKDxeP6o1BanDByUsDaQUt3NHQekATMrGt84gIFURWiG6V812/viM2b9Tlf7
mAlaOVb3/rAJrDFOlgsVKgMwaNXK/XX6xAZCrAESELSm+YtxcarRAKnnLLxdORzAobPluNWExX8/
uIim11WD+8xEVNc+ta8v7lm6qxXqfeNiQ0Vu4DUi0ut69YAXdVVZ3nco2i4vxBYDHDFdOxfx/H1h
B+PpcXKL2V+oxCss5ijBvZWo2WWmJVEYBoa6loDCuO6ldFzfUrIsra2uOIa62uPMMJJTo+8EPPFa
n0lYSqwZeoqzVN2V/bhjkRcenmFtCReeYQBAcMHnHuxaF5KMxyePsR0ELFxKztdMUpl1coVYjigU
MaRLLiJY4IURzQRaV1BD82UfMKrlW4KcvONEz7z4WX0R6ap4BBzTOWty/QNyhYI5lpby9juAJXA3
CLO0YQmyq1AgUTxOi30ghux35lgTDKGMpVVb3itzG8kwrhf0jhq/iBJSobgywB3ELOQczEF6znmX
g9i2A7cjuFigmVkpNF5CWLF0gXlKYA5Qve6lKhdOr5lgq56EtLMCUFUMUyF9M2C1QBkHzFB0ckol
VK2lhlC2MaRNQHYmUiWM83mDtyzLK+kTS+pdPWW4qX5itli/wQRSTTZwu4GF4NxxeYiUaxlIrBFO
xxiBTd3K2vPUCmApdZIKUI3H8wpczHpLsazWcw85itPUvEEm+YmWBHT1NRetwllnuOF2ThxUqWWI
AzzuFLs0NxEEVn8TIvzQbBuCHo4gg7mAtpfE0byzOnZ+SafeagGjHcwMmYAzdX/MsD5OYMY1pVEP
JPIXjJ9IWihTDPxAxpbaqEDH6K/txyFLHLcToXeRc38f1Rh5QNLhgQgKa/v9wwACjjn++8aBGVa4
y59pbZDR4oYqpZDHLqCF4NuvX9XGBxo3wQrsbpd9Qpbe8J/ekC3RLYA8VLZ7O4Ywfq/5D1wr/PeX
VJcPUpBgPSFh2pVeuIbqjamkS8RDgLy/3UcEpozx18xQWz/sNOMAttTURqcYaeK6uCugDRiuTWom
gWrY6HtELTGolQ0hxFaDeLS4KsM3m+JktlN1iZ4RopjUuCDQKxcbAK0Ot0SyKV3LPMCwl+XX9mOz
Q3WH+xH7j1GLtx7EPa6Gw5eI2Gahr9xmVpV1n5+JuWzdjvEbaIqtRRJV/KBFJYYhpYcFeXEqhYC3
s5gJ4yxn6TDTWkroNfJ/XiZ0uKKzCRRvOMQQcxatzDRbdo2s7EpTcWiomM85jrReXI1w/iE7YQZ5
2REVlpV83UStWwNb8fNREd3f1g6Kl8SrQIBzzMTiJV3mVtEKgGokJQpatcspxzKiGFdcQxuc82hM
AqF0zYJ5vriWw5USLTVp19Z5Yy5mOTxUArBh8eIuONBepxJgBcBMB7tH+Qii8WVKOIK3BgwHcYAY
e4FGmTGcT3BuBkZg2OsTaw6llMgKUHmBdhdHrNLgfWUmyuZcBzTGCobBxMBRmZ2dzTFbKa+Jai6F
pcPMvvDKMNKQTKD7QXGVaq/8irAS8Uy29HrOZnDT7xEAwQZqUEAIV7MJmjpI9G+mVimJx4mRpClN
TcB8yyojYH2gB9MQ5RtBrExBzCnAUcSgK1UaOFZz6xVVSjjxLLDqK2VWJaNnMYiUVVlza7ijoS7N
ag49o7BXG5z1N4QFKlqGIzTcolNrUqsMtwD6xC3RMrX3j4lrMFu2NU8wp3w19pgKFO/pBq1Q8eso
zRUp7q5dCoPvqUUrviVjzEODjKokFuGXgDdjMbrhxOTjnX+RBVdj8wLENkRSrmYNRr5zCuhbdxak
SiqipeZLb3DPwyvBYNq8QtxBP7IAMUdrL7BU3MLCqlzW1x4mZefHGb/MQKip5sHj4/tEvUdDkuqf
8PaOiCOPj++YN3WSqgAV56zcG1q91/1S4ZZ+T4g0tt3lzhv1liUUUgYwYDFg4zTUS9oNNwCprYT1
9fJBRrhhjZTReWz+YgE8AVsd38ePLxMGQMHq1fPmLAbYBev65gLoXj4vcSlODCr5ikWTI9X/AMnG
oJo0RgmB2UXxGlm6WHEVbHdbZgUfpB3lE+n0gmyhtpw/2oCxcVTnX9Utdmq9CoCx2NzfzzRFFZ4q
8X8zMACXZkK5moF1W97lFd4r61NeNN0v1iilU4Of5jkrGtWAf32hm5lXyy9EMZWis2fT8EuLCxw/
vSJTRgLa019a+sIiG3f0jMFF7IBlckuZbfQfb6R2AF2Ip75PtDI0mEbOZaDHAvX9cq3aoy7AOGlv
ZEVKcvXMC2AupTDgkz8xWAcjsgG654I7VjBcDlu4AvFPPMFTY85Iw2V9S5NhXblj1V5jGjbyMvQW
gDmXOVRYGqG94Pd6iOxU6Oy0V1r28Tu5RaPA8wRqa2qweJUi1dnEIQQL7mHVtyudQFxQM/WFucrY
oIpX1jo+lDILKuZIFxDS6Uz5R3BPPcRVqdMTJKHpLhk9FS5t3IYcuN/3DEIUbE4bdwPF5EMkCzML
AsUxKpr0ZWKlqNSyqw0e8ArLVM+0Kr5ziJkaw6ZSBG6iuHcEdyChhEaGUH2PclnINDfnERQFPmGb
fmBQWecsVHm7jYVMwAdn7R7F89wCzoY4y9RN2cEydSlPWDZTEbu4+sql8ym6ybl4S+GepZsVuDl7
l8fWcWjV1ctSEXgcxc4idkvuLfeoHsuos4gkZSm1lFp04uBaesrJiMDh8cxTnmD9Yt0uKwikvPrL
D1IOJXcWM9x5HiUaGqlrEjTSyksuUHMqlMLALjzMG0x3DAHjfvEAYzbzC1xVFzChimI0xMnrEqg+
YoQala1j7RXafSEmWvWJnh2MaWB6ysLWHTelfl36B3Ea0KYvZKiDjoYeBGh3y3/fMfpo+Ryp9K94
BgLXBrj7X95d5DKKUujfFxniVapy/wB+4ilDTlgdJt3FpC2u3iKrRCyi8EoyqmCG1D4imn2DWmX3
Ca68wAbRQ4Za581Gz2pheXKP9cWgDli+tJ/EPELnFXG7/wAmQSeis9J9ZWV4hQX8XplHRblAUEuA
kl3dDuNAiLGC76iFPY7MOL/t88hAuN07yypQQE0/MDkAou6NZfYfmI5LS6qK9KLquoZQUcHD/EsF
tsNf39iI3oVwUr4jscCwcrCtK0br7Qc5C+5UPJ8vHrKKu99rP9i1AzVVf24f8lwaDRyTjNQWiAbG
+3jrMZRRpSgLP64BamnNXf7jAHQ61j4/EE14+M4/iDSVClpqo4oqh4Db+vaBxDBi81mJFAEtzxGV
Vq8S4AHWO/eAis3N79ZRCvVCLRduyUNC2iLojdxnmr3EBtdH3jWogXBjUAOiqD0gCuNxZExHMdGb
igjXJSl9x9HGi8sr1tOFeczC2XIx8wAoabouYDx0G2XgdDKscMh9R4rorIK8U0vBAAgqhzQUH4yD
htqqW7m2rAAO6Wi4GJCPrw/OLuiokBgBxE7t7LQdFThrmNZ548vUYFKzRvZMmmNEagusfMzaFlyg
AUGopOi9zdlgL7gLbXFevEXbwLs7TxAXAW2RfwMnn8f8imQQDw0/j2fSUFG1RgMpv1HHq5iqYDDc
UFVLGqHxLcD0mReImrh3jszHld+YAitwFoOCUhRh1EDTDDjcxwVc3ioagXEYdVl9opWCvzKVndMR
QYyxvZk1cQlVTXEZp9Z08QaFxw9OIII3v6wsBecSiGzEJwMOB3x+4ZjXomOV3KFfMtPY0xQqrHpF
BfKPge0LGkJSt0vcpWBLHEwlvN66l0ncDGeNyyX1PDmBvJMmJ79QU/eWaETMdqV1KTJzzKdiGrsq
BZcq4XscysYmariD0phbXqwD0Oo4N7+8EAvaGt39JhHXUWxj17jlg+sXhcQ8vEytrh9IyDhMTgip
rlq/SYKripQit4mTucK9fWYabRvqUypW17e5diK/JsPnPtCSutnoGoupavg58QOOgssZu4a6Xg+c
kdJLLl45Y7y1HdgBa4pyqvtFCLN6bwMPxEJPQ1uLNGdBxzEFDNduXOfzNNcniGFuKMDq3/s4PTs1
WYqtBIwe1P8A2MzGF7vnP0bITkm21tdVlHPP8SoJoGRmGMootV/dxDZtVp98RpVgszz/AG4m9mbT
NZ+k4kCO20+kaMgrI73RjgmrlKpfYc+MXiZLymgFbLwuR9O5UApzW75YlLTMbuFu2r8QkLUub2Yd
SvgHrfG/MFkj2bQnlDi6qKbAI1TljaQ2K8HjvULVqnXtqUbxB6DGhHOlV6xwCdAq/T+5hG1YV1WM
ekUutiy2jv8AmCqr2OmfiKqxBMoqY+uvp3UwBTC7PHP0g0vVFPj+9ohlvN1wGdxrAsM1/evxAnKa
UPv9XEChep4lwXSaa66hKiYq63MmhaPEvfPVMRODIN2HFQUI34x7RKbyzrlzZCkC8Yiisy7gWIZ2
5su4MAgg6gzoz4z8wl0zKfbaoIY76/2EbbVmwfWUvTjkuXtAjkuplmxsz+5bHiL0ECZw6GvTr+7i
W/3y3VNEo6eqMONYw5T7eqyFpPdij2C+99xfmWN5PsfiUJBhDNRr538QARuSs1h/X0jkjaC6N4XO
mD1Co02cfvySglWl3LmW6j35jXMmWuCGOmZbqbBxK5sMvTmDxb9IgonSud6PSa6GVIlMPAQLOmYG
YS4Nc8RGoqayFZgMlLFBcFn5+k5ETULUcW54XeR+LSDMw0Jdi7K/O6li0KB7HhlIKhE8E4wyXHw6
XXwygFq52+Zdri+JcLysFe+KhgVUGDqJQoPbmG7Ny7wNSzxNqafMba2QofMd01Yn0ZvcRqVp0waO
PE51Usl8wsp7we94v6RMKLgOsZU/3tEqOWuIYsrKERyjomNSmK6OHLEbC44ILYK78wUxYG/eq+v0
lPwEspJbsa9IjsqZENCxKaESVm74iwXLc9wC9wsBvzHCr9Yt4yyjvoxpk+GKExSb9a/UtZ5vMMEr
ZcEH1Zig3KSUDcb0NG/WGIvL68QpDGZk1Y9JS1Kz3BrFv0ltnF48S7u3llXZuW5Dt9P9gUXV1f8A
e8Ay1lhmyaxDXheIrOothsIVg+0toVwY/uoLZU0uupaymYwK4pyLv+9JeAJaOeUxpwQKB18x4Qad
/UPzOQovQ79/mV2baeHT6/2JlLUtGNNY4xT+ozJ7UVUvWwqOlWDg+Y1BboMGMZ/2K8sVW5eFcLhV
vGD+5hAmTm+f+3KHqdVVLtwoXnXEIDEXLOf8+YtxTgDnF/l+ZgGFtuN9faUY9Hef7iJlro9WLYOG
mqz+4WBNRL476zM1I6FdnuG8aOpnqYuhbXG7wh9pUF3pvNa7zUQDwIbFc/SodFCzm6H+8TCiOOmw
5guIpg0RIYOG8QDonIYEVDmswXTqu9/DFUaZQlNvr2eOWGKELyK3cHF2sE4w/wCRd8V6+31jYtx3
nXxFApybxAcjb08c8QuAUWqZv+zCORbjNxYUtzxxAGi60ZaO9zjRF3y4lpYC2A+0AgIr/MvA4u8T
yn03/cRDY5e4EMNO0rnG4TZStcH9UUhSuTxLNUrbDou3F278xAu/GWYjfeeIQWXO3ExypclcJcsb
XQ3EpGA28f1xjUaKUcwE1l4gcAbuj4jBGhin+Rkb+yC1Qryks3iaRKFwLRWPSArX6CvWs+c11CK8
xvB5fYmYlEbW6yG8/Wq1GR1Bomz9Lr6dQwMpQY9fb6yqt7fIVu66r5Y0xEWB7/2pcRYdHgX4rVfM
KabtVvV8/wB3LsuFb30Ra0IUrZEDAGXnxCjYw8HzAV28Lv3lo6GAMr39iXUWFA/9lQdWna9uN4+s
NwSxLMLKfXbq+og0rzS1k3TxvfibJCtLayOvR1fAelhLwi75016VGBWAEotGrTXr1cp4ZyglL1gc
X8bzhhhbxlCiJl43x9aJKUUTeW/fBojg/wAe8Y2CFuceIR5Ow9apho+ZvqaUwVuyFMs4HHkiRnFz
K4xf1gNgQAM76lDlxMVfHMo2QvUbj2uC3Chp8QtMEEDN9Qot4cQ15lhLwP7iClemZoa7lVRyQBC9
Db4h7PKVG6tlYgBVjv8A78GGpZYwU7bl7AdTBUPOINkYuxO5bNhKd5geUQxvHMvJd1C5vDxOAcXG
3RHAD1MxBo24CCyZ0DADOKdRv6xvA4PzN3cAMwQrGpZrMAXbmr8TYPWI43C853PYSBi5alZVGGYa
ZzLi7xuOU5IJMFy6KrLCjcUDGG/SLgv/AIMMM7qVTW+42m+J2DNBKAQbwjqIDV65hgVm8QBm01cq
2MuYp2G+T7GZjKzOODUGCKcq/vUldgDJ8H9cPVVhPkJg6vQ5rr1ZRWDR5TC5wGy/PiPAXgpun9Oo
DbGqt4/5mG5C6q0HD1/dTgaWgy1Bu1ZrDxKEZBvrX4+8FBug8E9MOKVoPrCZDNgsClvon17gwaBW
QfGN/wDImCWku0+kbDBoolmPWWhSgzcEAULXVVtiA2PDHUudxWFxX9/EfJYATnk6oyjvqBIbYG/F
9bmBtwdPBbb9IyUQVrnG/J/sNBppFOHv617O4LmBw8+V99QVaN1jZ39YMtrhVNpWNX9SYACo1ZbV
9jDKuSxFTr6feMo96wr2txaf1RJnFAN+8v1KM4qus49pUTeynkP3xBEFlqjPXxKNnRYZyWf5KMNx
1bs/TF3LjJNe8YrBzg94AaEZu9p/VAbFuK+cTCEs3e+IUAar3QAKvn8zsePEZspXNTSY7uXX2dxs
QEOzf9+o8jsV6YiCJQtvEsgpwc4gjg+PvO4Hg/38TMorine4G+TJbLyLZFmy+ozl2ZW9a/cQBwUL
6lgVm1HxFa7AK8xXylZPJX4jjZ778TM6tHFNf3Mr6luuJoMpOd/2CUAAO7oL4uU8cX26pXmj9vSB
73Swr6ePqrDa1G0DnPPR2vwYIQpDYGbzVOa59WJAhK2lQX7UHzNmWoWasV5WjxZGqRVWrsB44iHW
YYWj23GF9AwrNxGdm1gY8yILoWVpbuv9gLVsXZae7lAcYom1L7V9caZQOxirmnmEEZCvQaaL5z+5
Zj+B3VVG9cLszjN5HYXHEAzk5GBCoqN3eG3qWX6wHjsoUBRD5Uw7HsWL51grf28x2sKF2yC7Stpr
HxmgtXWU3wA+TCoDfykqyeHZ37vm7hIVaVj51qIShgt3wVqv1D2CiNm8/wDPmURuVM31UGVpakIs
KTZ7yovltCety11mmdCKcX3MgHURTmsc+ZedmB/MVkp9GD00TbmLprxLdmEKuB8jP1uZXKsw2zTM
K8hGne2VeanMv0zKNsspwZzn3P1KFDVj0cXA2NCucTm6IZQW7DzBWqYOoML08yjztXQzFgaLp8Tz
2rmzTPZE57i+JYoVnxLx0Pi7YiCrg3TEGJRBqTXRLaXXcM4ceYxVL4uquWO6gj2vMQ4y8EtoVG0h
KAEb46mBV1NBK8Tuocwy9HcTOIluZdKEBS32mOYZVWNSyrcB9/8AYrQ8R3l/2OiOiMHXT9oUU7pl
DHgqlZxG5XaTeCnJ9phcqrtmn4JRFFAB5AhKKvhf71+IipKElxxEDJ0xyIv5JdYC9N3jd+/07iF3
hZjnVhjeoT5AB0paLvPMJAseUy9/OYIAoWqbf35hoqEHLwn8sSudU4JQSzDu5sF01jmVGjPY0/Kd
vDxyrq/P6mAuXIEr4loQoJVDOu71FFlB0iibtvjMGy4Vr4/58wbVMVrHUJzhoq6f76wEGm6yloXD
y4cHxHTBkJb3YMcnq+sSrhBRgxkTl2/WZVWFUbb5zw1mLHFKeD4/crtTCseMcRaCZrLZw84vH1ii
gW7GtW6b9c5zA3at3jB5NW8e58l3ayoo2cZv8ejZDvBqlJQ41zlzDtsABS9vvvb6y/CLrCe0zJIK
pQLjvrPmFzihZ9vHmZ14oNOLrPSZx6Z7uBaoCzJjPB0QM5gjnbn/ACVRqGtxFAa+LllgpOeoFyGn
rFYlpbL4glM5K1ATIqtEdve+XiOqXmo0Wz5gJVXnmcHsIhUy8q2N8+KJWYjZ8RRNWGHGf65RqbLe
fMAUGWBjgyKZtRxjHE06rXRtjKaF9wa61zlzLGCsXR/ekJ2NlsQaAeSxRSwuJv8Aq/qhihwlaPH9
5iNFt56qYOyhitl9+5YCWpzANXtzQ2r7X/E0mIShC0+Cn47gJdOZbr8GYbMAzbeeHhfnuVhrSSVY
cvgtfrDHByVrJl/lQXHIvesf7FqC1Ws+8cVtrbLtraj3olauuPrGtY3rzHEsXQYX9FD9zX1QKsqL
MblObnFNAOB63z+6i8gY0o1yvpENMt07enHtmVyowEyFkKNo9L9Jm6BBnCZ8Apj3nQpQGVn1XPGZ
Y+6hLLB9LT5gXLogVhnI7MM1ePMVZikHigMbbjy4wDsPqcD5vnkdqIa3vXr4Y6YZcmLPjgzglC2P
kV5ZnPyMzPbV550ROwMlYG0cs1o97lyKbxPsFV8RQAIqZHAfMMN1egnj6EBUBaXy+srasLE4u+mY
XiVaP0uUoVtS0rUzBspjxFpSn0jdOZhnvPcS3N5fl+Z0JfiWBqbx3iFXa5i2uMS1buKYxcuidQtM
eszxx9Qz+GFUPzDDsOyI4Viyi7/rlI3smMMWtVq09ZYtQwKmcTTS2/ErIqODr0lnTk0ZjwBSlV1v
Va9IOig5Zj9w2U4XzLzKS22P5mMoztbSHmNQGeom0R3cALTYbepWWZO4K1m+5hmoNvmAYl1UtCFf
UlUDxCqv6QwVcXGItoWNVllVKxrMCJmtTKk1NjRBumDULWB1CWLckqm9wopWY71Zbv8AvWOlGBuj
mULvFxs2CHRxPeFqjGj3Mga0cDj61AAcBWOqgBIAFYxU0HAbzoNQBARoHz+P7qZHqgsax45mqher
gu6M8zTxtrTdePTzAA2ZQJgNhVea9pgrWyuL518nwxb2zotmvvUCkyDV5ut/3iJTKwxnxKIDb1xG
yyuNc8Su1ueOMPPOpjWc0QlvB6stkKgrO6z7JEYSlS9Lo8+uc4guRgBboK7c89ceZYhAtBVyM1x/
XMahFt0o2cYyjuLacKAyyNCcc+8tG1aY27AGhNvebzHkKAQFN3t0Y/sSoraxDeDnaeuLY74nLa9c
2888+Y1KQb2XOPj4CYxsNBWL9/IG4Xba54rPxr7xthIm6Td/7zn8ZLSnI5Mhw47irb0ck988emNQ
mVxkLkrG3yOPOJsBrGCqjF6VvA1v6srAagYX/jwQlhAwYYL11+MRLoTJvdNiFEuGFzvf4+IVqWL5
On68zExim63EFReHW+JYQIbcM9RRUODNNRwVOObYnaKU/vmX1BMDcJSa5SKqp3yR6FNWIcQdsMAD
ir0MzF+MtbcfuC30PEcywuTWZZFa5aw+0eDQ6U2x9mE0faZOs7IRTIPnbEqnD5iFiZKxzCi4NJzC
wKwYHiWAs5PDl/MUE86uiz0hQxX7Y42DHbCqhTr7QzFW3o5v7QenF6Sow6xjHGOYKFRf0pXk24zd
EsYdVVpnWNpvzsOCXdKbz4GX2Po5gRjCtH1+f5jKLbnF5HiG8EspfhFWUzCtHP8AfDzAtoweKigD
jGsmfPmKjdcVFWqN62SvUXgd8+IB6SgAgmXq/BFAY1hgGA+pqBIsTk0ALs9W7XkOCUCLLOaBbYG6
/UJpI6NL6HOQfmpmWIC3QClFcVHqq5BekHvX2XUPJYqM1WEPu487isImBQQC6DF9RYNeOSrY79uv
SBv4uBofofAGpsvgudtvv5jSABnWMfmLNEAt6Yi407RZfLdV269XWpppaTXqhi3jVGJRrPlh5WCE
oTFtldAFXTeWBM+OV1QWvOuvMx4kCA9cwKWnq8xsOxqkqDA3Yx5Z8xLBdFZexEgLyU3PJcr5uZZM
Q3c1Xwa/Mv0jhbzBUAQmRVT5iN5+IlGeftAdo6olyur6iD4OPSDJAqXl/sxbQh114haIX48y70I8
ykoErau4AMnHwBrxcZTN+WmyviC5UbWz1/Us+dZrjEVyXBHSv99JkuQmTkq8y+FZNVfUwIW2EgJm
RosvhuCEr7L2/wB5YM2O059AJbLuzWAXebiV4F6NQQORriU0L7IpwlAuUDA4GplVO+ojQuVMRT1Q
cy/rH4uayQFDWSO37oL3Cg9xXkl4tBZTAydwRorPcPPtMiPN3HbEVX9fEBjWi/kuUoW6jbr4jBqj
3qWeY1DJKRFme+E/PvK3fE90o17wSt8k9o+0CGDuVoLNLq+B+L+O5oWBG94Gv1WftlAM3ViKPrkP
rcZrLB6Vu+YhpFcenpLtWUrn9fiXVrLN1phYEKGQ9/8AkBmS3OK5iSwDnQ95Y0Aug6rFwi0oFDjL
f93EMUWyAKMF8qfL7SslQoNsd8pQyPPulNYKO84fx7x0rYdViqd+ZTDMBmrtQujdUReDRk04ctFH
qcY5uwpsWRoJtc24yS5MkdxKQxinHeM3WJqgyzKPUPp5DECoo2IKc8OGq9L2y4s1qhVrnjCnvLSy
Fq0WGcHp44gkDgCbr9vnxCW1Dqvin3rFe8SLRvtpx8/RH26A+de+fmemCbG4UxQHfLCnpDg8Zv7f
SXRzfm3ctC6xEed/pjOxtG6znfpAItJTyN017VMaGRCq8DGhnqhnDzLKwXGbmwF9u5gjFvcUAA3A
OlvXWYa2ltpBUwusupTAbVYV1VavrEZ0reLmotxrEQbrFe4/32hCKc19I6C+KExVzINhtbdNxaUu
xiqlS9A9SBQrsOqA+ZhZq+KmMXjnqNYaC3R1/wBfpCDCsZsyRDtYUHf9mBsca7iRoI22z7SkbKri
uOPj6xbFMD9nUHbnpvPdafS9s4gDObWaenfqyt0bbRws/n7eI/EqGbU49MVxXeZiYoeAoH++OoIa
eie2jzXxE7MqDl/MAQqjZNMGrtPiXjg04+amJLPW7Xxz6eIYlocCgZ50OO3h6iBYtw2PK4xjDy1T
3L+DBLZV+3qO9HWilK1rOcex5mPG5gpJrh8e1wNVFnKHnOOMVeubq7IMGDoS/OPRWEB2DeIcL+aC
jzGApsNRKwp9UFV1uow1OQzaLXVrnDeOJeCAr1Tk/TUtJWlEsF19pVeBGxX+K/qsbV0OQPj2zmuY
y7JPZxzG+Uxt6vpCICnQAYOjyNvglACvJoW1otANEpPjgQhK7IXeAeagwWAWALeU0LO3Z6wENEUS
zVge2ecdQAu7ktfMtNmEVh7ePmUZKq3b9I7KpVjVfaKL0wW/DCpLAuMwXft1HC2S2pxe4lZpzzLr
JwccQCg5E9cS2CBYWLrtjbVg5r+6jbfmoB1fEcuOe4raFLXEDNXcCVyAjgLv2y/T0bgWe+8cBLtT
07IBCVcJ+YQUCwxmWrmfsFPcI+twTAXUn2gaNu6xUwFaadzWa2QcA/bK8k5G+lP38S8MyABmcVTS
pzzHcQ7LRKameJkdrjjqKaC4s3oOIOS/SHnMrrmJhBuohXFMEOGLmCnMGimsKxtDOamjEykNO0HC
cxaDqXQ7jfcftMRzLXCY0wSvJZb7MxX6jLU88xNtEp9MQLErFXFoKtV7TpKK69YgTkfCEFAMFaP4
iFTxcZPBdVfh/MvrJaN+CMrjAHg3xvesR2caqll2bPIwxLI6iN31fz9oyFlgLTaXz8H1lcoZycL/
AMCUck1rxDtRphz4/EKqm3lCoFUqX0xKthx7c5nMKLa6PPnv2jvgNKMFZd+YpptWm3J/2IECIFNr
+7FIBUshfsdAe3mYMilWGbsec6+xFQqFsCqe/q98w5piDEbvG6cH8w9zALiB16rgiAEpQVQTHn7s
aDG2tF8Xm7+1l7lkyjYUG+RHD+/WNlF3dudxlpYW8NXHWworG/SVrssdMFwha9ZrQvr/AGWTiJg5
q+vaWybFRTKGh+rChsCkXwYB+D6xyWA71gwRssMgeqP9+JUXhoCs5/K/aomjINcsW+1y7lSh3f8A
yp65iJd22faWJVTm8V/spUjn7V9oySwU94f9GaQWoDN6fzHOFmVt1HirxKCAad1iZB2v1YvbWc53
ERR5z/5LionQDV1KLWvHiMV79YttJ3r+6iBbKa1Eb8uBcEQ0v0uZJzuB5WreJRiYznlGCr6S5o+/
4mBY4QqpKe+IFg3Y+p/qi7i6gULzIKg0YXdkHQHd1/XFQEoFaG3+9+ZbUfWl+X7RrrI2brdW+lag
jQyRIzyidrM0JOxLXfiwsqO1qVeWeX1gVS52SBK5+r9NyjdPA3b3/ajUvWE2+QzUwjkAsOSjn2M3
8FF5gfkWeGhWcFdtXmEVo2ApRpzfK9Msa/SpAQgI9Lx4T3jp4AMEr7jE3PK0hln0qFkcYsPRoaty
875gODqiysANfXPhi4BrRVlG868+/iW+MVi0lEG7cOc1WHEfYDHizS/BXtMQGy9ybz8Mx4tebdKT
HneL69YRsSoW91bc/PxSAljLvzA7Dmy67jMuH5uq06W/h9QN9TwyBgPofVmXAnl5nODb5zwOBGjS
ht5btesYAloxbFc2mDs+mpiXiaDSF/7EggPPV4gaH62ddTGXurufZb+DmWrtwAqw25FaPmYiSWRv
kd69ZoBCW05LT48al5ZMxCqimEN+IOR6v75mDLT8zn+gpMv5U4qBbnDqUOVgC0TJ4mcF5nAlVmF2
4xMr0RN3LOeuZhQLVuy7T2qyJAMj4KSjUKuXUJ1Q2d+JlyGwxKiwkKhtk+Y3apM0FvnMzBvI03ay
uHaBgd5Fggu3K5DY+jLwgacat4gUAtke37gtS6F3cyWkVzazEO+DOdU/f/yQ15hw4dyt/WbAYmVr
HTMBG7rFf3rAovidmXQ0O7mUhetRVykHFSxsm3jx/wBjS1q2YYXWPtFtuWVHWJgdmOOZV+JTdtzz
viJhLwi21tazNjRcPiC6lErOqYlac5xMgmb5g3nKJ58zJMwl1t/EQVEca+Jfa2jC/j/Yd8tKqvj/
ABg0kpixMPufSOttHBy1w/3rUJXS5zPIseT4jqwNPsXr6S9SrCl17xdanqrERooaLBzv3/5MKCDh
Z65qPbBbOD/ZfSq2vitfRYSqUbDesfOYKWcKvDjnPvGAaqDxf+ylAoIZD3r6xcIBdxiWns/vrEBc
rgAUbxRXBniMIFZCbsz7Vw7IZRmRW9H95qAaPdLTD7OH6XBaUgLzgP8AYgyw28bghkQfXU5xXFwB
BnnGa9Y3pY5XLZCwW+h/VGEaW+6O+GC5zevo/EVkWcFeihfpKIZoEr3r5qErUJtdEToYQF+h9oVC
2Bvm9xkGgMM3pXHD/EQtrG0LGD2ZWhUVWdVj8TIN0uf71jk2LFvbmXsc9ZH+xDRLqsEbFCnpAtWV
niMQC98YhANgLtaqNiPs9Y0WkIXp8S9u/SGLnXFxpXwoeoBcFGnyRXuHPEIDQyxpFjGV5quZWXiv
xEKxTh0yq6wsA6yP5lpbVjiDRbP1qK2ejOjMTStzkH+8kJtVQvNy0IsIQO86+PqgDpsL0r5f8iN1
o6NcW5vb/Y2RWyjlbo+/zV2Thbi9j7bePmI0caOoZDgb+KmRlXlss5bzubdka1dbp81+JmU7AKC7
qLKgrp4Wm+bcY6+WZOopT1h1v5hFQN9jla/j4jUA0BQNLVCYae2B1FdKSibMk5rz49IVrGum8Ovr
ADGAOFBLPOfpGJ79COQ4BXUykAtu3OSXleXyB15qveMqHNBvA1z/AII/xamFDLnrIMug5lWxaDx3
AJRe4Bz7L+sMjYuoUKm+elm/Ql4FTkbx19mcRktMPbz1GKjnG1Mr8uPVEgVmk6HVufeod68DamqH
qn+0ZCF5KEN1R/ZN3LAfI1YoqsOfl9YBA1gL4YX6nf5Pmu1mBxxHPk+eeQu+nmV0uGw93S8HAfWJ
PG2rBYNUXw58SrJBHYvx8fEuNzRaUGb4rmLwdYrDOKx3H0Xy8eZhZXN9es2vNRVwKG5dLFtr9oiY
XiGjGL9l5zdn+w0+svvPVglWTKOjcUome4O/WbIs2GSeNsVbNXljBDQF3GGC+Izw6KJkeKY62seP
2jkBy86Q6Dup0Xo8wY6pnty750wwl0tDIf34gBS+aXgLeIraytUpzjH5mQ5twTcHjn2PMOgonQPf
D58QXas1mXv8sumzzxT6etwaAIUv3v6QlatQDGCswQ6Fit/2ITK5KPcbK5MTBNdx4nTBzvE7s2RG
6jlucn2meklU+0o5uyUUZ735nPc4LuGyIThilHrGCorepbVxtNestZqZKmK3AFFvVXOA3njmNnTX
6v8AYYlyG/SWtWHJBwebqcEwZ2jpi2RdTXsRoW1atwEILKVxRLQYyL3dn7IraBsD1PxBSWCgeij0
1+oNtL8q5u69/wCucAK733iuIrkaVyMfIA5rOfH91EMrC3ZMGMB8wV0UvhLH4qFkcBNXX9j5ioLV
WNXv1mNbtrJjEYss7ecUFfaA0Em6Sz3lhVQiwNp6espR0aH5iCtsWFRWTAqnJW9xY7DdY+YUBimP
FdQplnFN7v40/eKaFdFX489wzIoHZ6yjLBDn1/bF26WSnV+Zdvex0fWDQyt53KcgoMG7GQ/aOTBH
UFnAgK4UL71HBEATdX2v0+JUw2aXVO52IObfH+X8xVxNDZV9S9V5eKLVr+5jxpCL47+31g9MRvV6
eSn1gOAEdOn6xlQF5dag4LpCvf8Av3Ltss0/EIlZol5nGde8LZtRhWBSKAURsZ/ziKDJ6wIK/sw2
TK83Ox6lxUqrOL3DRar94itueb5jQgze9TY3yA8dw58nfMGWw95eWpSz+9I7Q9d+uJcCZW6idtZ8
ywJsYhvHY4oCYLgqU2Ne2Pf0Is2xfla2OXcQVC0RV1iISK6DV8H9iBzu4jvoeCmW2H0BeDvZ49cy
wvW3W9eYFoDtGO/sSnktmBb2/wBzLm2rIpteLza8vTzNPwrd6zin0x7t9qGsoKGbOfnMUij5P1aQ
ctFNB0WN84Yiaha37r/c7hmVD2OcXWt5+vrV1KUOSisfVfkioFXgrhQrN3a+8UW7tAxS/rfUqGDF
rJQeThM+IUQEyoXky4duDz2xRsCB5wV5c496jXNVeRz3e3FvhgV9VBeDY8Woe71CBZU2rKNaw178
VCdlyADlfbHzzCCu5yYt717tvqwKOkXQuAjJ6WrS2361k/sO2gjj6+nP3ljYkRDFZxivg8GtQOgk
CyFX+IqXy1grhwcmXVYG8Mnzkg4X7uSnNaKmZZbkKi7cjsgJea7CBh5yMm/1FlGgvcCwMqnH9cE9
wLVw4btG8HUULWSI++IQqA9Zmdi1B+IAdkEpa4Hg7lYfG/EKiHJxNpTV4uZApdHzBBDd1B3Ibb7r
ca5JoMl0cdRXIgAv3haa297Of1A0A8C6xX5hDE1WDhdff6+8bezR2K6/7EGmFKAXA3y+cRAwlnrz
xGK224uVW87ZmE6hb9Vna/z7zWUoDvOPvHNq794hZXJlE60jVcdxKfL3AjhEsdSjdYiWQe8pwrzm
CWFax/fWYYaxAqnbLUy8KlX6+Il6FDA9YiZ41EBMw1ZqCsvxOESgKNOb9Z5gW37Qw9CBt5jetykN
5zdzhYaox3f4jObTnPpMbGXFf3pLC9AVrUsvxFLO40humpdl4mWstTbd/uJlzNFXNrofPu3AKQKW
i+v64JeIbRMPsOzHx6QsOS7TV/8AH/sWhc2yoM3ojBS5A4z11+pZEIMmEWprGTg3bC0JO+c6hSsN
tv8Ae8RsunXj/ZjrnCwbcWfT6wmbBAHTTg/vqjI7VpeA6l4wS2lhM7+YAcqpAY9sbgjC26KU2H5l
rY5nGqtiRCtYOsxWwoimXMVwbNNtGbgCqMnFa/q9IxmfA5fbx9yZSzRZ/XxjiBPUFJXeswCFFAXm
vr7YhvbWs1DQTG6xqNQ4ESz2MyoWPBtcK0DC4vmtxDujagZ3jAT0K/EvOQaMwZUl0eqpj2GEx8C3
nr2jKFBCs1Zg+lSgDJZ6LT3YmV264Xn25hA1yy8f5MCgoo/I5mLwurl0Gh33phJb0qCnunn6P4mo
wDMqXkIqvkviNw1ohBgMua5lssRJtb8RCsrmKjjyMS0VY13LicCxthNhyYUUFxvEWxb3cqtkc73F
24rEuOHEKA8+ICi+zBksChR+Lp8w8tkUpXDKcAVwrwefMZIL9pnL56imhnJilffuOCJ4Dwae/PpH
xYRa32mMFYMD/YILTEoNZVD6BuByGTBa6HnVxETYRnbjOlb2vUqCWWcArAdZmXRQdgE4+n91Bk6F
ymSAy/PjEwuorbhtaTrfyQWYI0Rr392as6uqbN7uh+IAO6K8Y+kxpTby2R0938R12WKAP5qn97mQ
WygCsBc86qv4oDWgXlzZo0OL2XVUguR6F0mmzu36TS8KqyMreDg73LFrscBo+z3uKqWLLC88QIoA
pgV6f1kzt0hQHVn9nwRqG6j4qFZEsH6n6l4suU7xxf195YOyiri+ceIv2AZVPtzEvK4LCOwq0ll8
Z7uKUzFNJVy2qrf+VHPqwZ9mMXq12MRij2NYhQimwV+r7f7Kqo5SBWabs+3pmE2taW7uCR8ByR3y
S159PpGpt5CVS7w38wB0+sWjVpHSXs/vmLaBb4lVhSVYXVwKcilg0CYuDZepb1iZcnXUUKVnhjzA
153DYOXUql77CU/ufMB1DbnAPPpEbERYbY1jGh1+9wSI0ZCr7P5lpTdI/MbrBXgim8r3bGKfrFw0
jojFdRtEze4kARq+HibCZt9f65QEpUnJcEjLRS9Y6jy1ABHBocMy1vEXGL8RrAlhn5f8gL7x9Zwv
uOCYbz6Zl4rtl5G8m4ICHoLHC1cyrZnj1uKW4ss5jg7EGDpRr5gsbq2reJdVZjnzL4MuW/7UMuHO
WOcbmcywcjx7zIlc3iIPfOZdL6wLiF7bMX1BI9NRgBZ6lZ+ksNArfruNc0TnRv8AUo90F3fO+fWs
+IIK9AayH9RLIXyKis0AZS6ityQFRlgN3KXIKNF0+c/3EUGnwRC8k2x2v2+vUBDmvq0cfGoxAVQK
zQncVUczR/f2IpUDLUlO8S1GpbS0LElIC0mF59vMxFizFX9ZawG9ekTIwujV416S3Irjk+V419Iw
121DF371mYKi86E1TXBjnx7S2xDOEV3WvvxAvJpYVVd555/qi3C2C3FFpzzLBS5UA/3pKdhnaWwR
RkHZ1KBw4EoZS5MGj9oSnMNU9zINhcncYwbTY44P3KbAawKhlwfa5UbtrJs25xd/SPRLp+PsEdKx
BjGzA/eLYtM6eeOvvGqzV5K9Imwq/QmSZiUWjRKKjffWCCo1VmL1UbYt0ycSlNuLIgH5jaxcD4Dr
qEFscVUIus1n1l16xGxHDimLtz7SqN1ZVFRORu8H4gytpyf3pLEWWuGrgIaK74/qhgeH9JrurNQy
xd8VCGaxc/zn8Q5vul2/nUKy27w/uJU0eZ3e/wDY+wX0YEf8D8cxhm4YV9em40Oe/uRjg5Lx7c/2
oaBnNxe3gPB9YsRQF7KlgddOpyGYWmV6PFr8eYKKsKps3Xnm2pSVbZKcvH1fvAtU8NFtVWuZSm3Q
ulAFHr/kdaBbFAM2/NzGXIoOBivv9ZuWbKAGlpz1S9kIjAlmRVr8y4SkKLA8NTPWMFVRWPXL3zLv
TW5jRb9qmatBYUtLcdLt198e6wypwPlr2gDUsCjOfcV7RfhhfTeS8e0e9ph1fPxmA2NWcy1tzq7f
5itltdyodVVDdgzMa2AHub7z95eBRB21byn1ipG9Xf8AFzApVnfO6eCrtRvXFOs+wVrQGvTH3Vig
YfNU+T3vmYf9LNH/ACU8KWR8gRpy14e6gxvRQB/Pr41LiGlAWTy9cRSuzZwOCFsgM3wkdDNoOfVL
kRWheYefJ3q9/wB+4iqa2NMd502PZMlb6TAEbh4t5ghq5dFjHLNAc4YWEd9sMYdVMnxEQ7IVaC1l
2yh2TDWcdw1DNCbrUA0U4Hrz/cS2FSjo3desfxJwrjcXmMwAz5lAqsbDn3ghp6l1TPPvG+rxAlkD
7y1AYvEJo5eYhFW5WreH0JRkatzzWYO/RGv9iQBVolhpOPpBMEkoaKX3xEFocaYmCsZgAK4zGONB
9YXYO2OCohVmmU2ThiByrPpN7IGG+MeckUCjT8E5V1A0nEGBcXmJTXeYGNzlwwUhQbGYlR2MKPeN
BhXL3mIG90yipuEe2LgLLptxBpFUck7Plhlb8qcyyoHFvnP4ipRfELZDWyGBha9ZYJrlW1gAeBNF
GLx5mVDJaKOTxjxUAvEy9zEzM6aL9PFS4iBY9PtMXnUTXFVKyVfBmo5DRai3dxIu8lbWMAWkK2wQ
mKsJmXgN7y0etTAEOEV3KDfjdD8a+Y1EcdjW/oTboNhx4x/n+UCRSlB54gKQiqFB8ejN9lGo0Ulm
2uCW0GLx1BZcnmIFdIrn2g0XVgXOXd5gU2yPMu61g8/2Isq+B77+0vWG1fPAPxiAGt4pprNb9b/5
DYVujLqilt/seWJvYwthbkqO6zHseIlFSEH+fVgD3D9ZguqLf0v7x5aBEM8y6hgaZ6sIq0GMZlCC
k+2JRsOpUmKjDDqWlV7Sv3MxUZ6jZ59IQe8aAvBnU9BxvUss0+mY6AsFrI9RAhQsx9YrNN7j0C3x
ZmXIhv1e/R8Q6wA0deCXwtYhU9chcudxeIryr6ueKIKFNUs/zLK9COjv/Y+ooIoxnF8QeXBgF58v
l95hhjYKZ/Xt8RSWDZaw5K3r8nvDGYMGQx9ufrxABUJxcqzGaI3Tb0OPrb8xWHK1N1x+46slttO/
7MEWilrqKANpVwFLdvpHIsBk0G7r1W+en2qTqDi/sipW+B4qx9iBBpNOcGF8Vf3ffJgXQYESnzqM
/ENrVWnsEbOhlMaAz/0IkpkdJgKfbnpjsAGr0DXPt+YhMJQG23P05x7Ec2Vg1S1x/aqWBWxzsf7O
IFtXq6ch74/maltUax/v2gy/KDw3z9KhSuEnb4r0/UbpE0mrNv8A3mOhgXTS/wAlpiGkq81e8X8R
1iDXFmbfJ1t2uZXUxsMB4Dr+4jEJWEbPiZuLt5hTYzQFszETJXCRwawzhickkQ16xAigMcPEdXDr
1h5aQw+uPeJQKVgmoFrWlhuvEoqNWpcsYuIwGuWADbR3BUeXcFUfSFsVZHTdG4gwfI5jLnLPpF+i
Gyr4vu/n+qKi6MnFpeONw2uN24BzdbeCvbG4jwa7J7ZYKtKijSnGfmWmis07YoFlJ4OOIh0aoiqa
8dRpSGwOZak3W4DvXiBVC0Ga8SpQNr0QqxRiYH+/yOBtenqAUVzveWGht8zJE1fVRQOPufXuZhan
SdSyDC3zNi6Gr6Y7yu7tIGzjUMr46lCZL2Qayavmab4vEGoVF5fENZLIhwVgNQCogiRgoC30iWdI
mGsVsgts1R9Y8B3+IFYbTMCgPSP2Vx5gNBwh7wBl7NXWYhC42wuGPFTY/iBcZqjd+SW9qYzuYxG0
KjmUsardxwRFd5lCw+yYKPOiYOXtMCWhk7GPIjeL0QVzPggTZTfbzGo0vWcQefd/EKHhWfZgV2Gz
fQSrK1WLXxAEJWRWX+3LLUXz51D1C9rj6MQppcAx9fQgmI6/KWl79p6j3AcMHXcNJ2w5FxEEB1uY
1l8RBZrFRUFYM2RuQkZNUxFTI+0vsbO8vpuDgFweIQDplhd81TEJGXTF46/tRAFBqX5sgUFUL1y/
31igooWBQj+MMrdooif3EKjxSNoYIp7cwbxcpmWsarOPG4KB8QWoyajmXMdkqIN34Je3CQHr4g2D
a4YLvDZklgWgtcW7XrEtbRnwxgcr0Rc9DOLuEi7Mb5Y7+wUN9wmSkrXWqfWFC4eFleBKN0snb6EV
TeK2vT9y7AGUNug5habEhe6z58yqwS2/qI8g59jmPACoBbC6NC2VfHtMLJXY7PeGbGbbL5+P15m8
kGq139q9oQbW1dlCyvHd+p8UwBCirnfWJQpKIOcKzckWu4aLEVvt8S1YV9XzfuwFSA24fP2mJyG2
aKss8YGDCoO6BQNe5AGhlFgI1/cRL6qQQdo5+cx2SJaZ59v+e8xv0YotTS86+YJ2+0MbKHUHkJHA
kfU7gKogtXk37IJiFMwEtam7t8fqDoQQrKpbX2meu2GTrH95mEvA9/8Ate7MC+jofPXdeZhwzHBn
m/7cUgKY2S+f7uENp545gILKm+DrHP8AsLEzgfXGGhe/aYXa1Cqql4t642+FCNBNNtrxnOe3PsaV
oEXb/IBsiv8As+0N5TkMHpCqFyLJDVSq+D6Opb2MNCuop3a5yPqRK64jN/jX1iEUuGHyMurRjWSn
EwMuQ78rl37RA2vaEBgnKRFL6od1bBTEKqm6mDrEUGhxUaPMUtBjoia4i6Rzqqq8PrBINngfIrH8
MfDyyos0UeKYlVc57Lr8xeeD7TPmlZUTA4jVQA1cKjkvXUtQUz63Fg9VEwxWhxHfX0QyxYbY2UXz
fExF35l1fdMBy48wgGARgZ5isFJQKwvVwAErzBN3F9QoETuASw4biagb1czXicHMLkTFxa26zABw
3eYoFBBQu69Jcw4gY2iRNELLi8VFM0al5G81qKxbnXt/y4WVpd35l5cNZxdf3MD9E9v+xDI3ecam
E3lhh027wd5/vpLv9xA265jbc11KQeuZxV81Es+YnK2uzqXUzw244qNDQ55i1AOcy4nHVR9oHnmN
+R4xmW5UZ95oHot1L61b45goFF2q7xKx1dGJqjV6omAgrBTUQIR0sW6lmczLWYFZ4lL4zmUgOKXF
4iVZg0QHkK8wVRzZAA+JkFfEy5QUt+hKizQPsRQ95cNHXPFUwpsSOrQlF213GC9g0aszfxKFDV0Y
EyesHsLem/5gZQA0yye39UT1tOuAH8sK2BrG9QtIDmpmq3JUyBVGMwS2pnF84l5V2t/eK08Qsm+L
5jVg0INsU+Y1vvu5UpQhfxCVpp8kB+Mot3WInNQZCARGc1VQRCNmL7ZghkeOP6oAhsb7tqO+TVVl
cEOENgweiZON9bPt1GYa8qln7viPCqW7kur+uPvBVVsGg2zqoiCWYvBodpQesFS2FFE4u2nnlzeV
iSWjLaxBasUrrHHnP27gTcKZVRl9DedszzoaymfXH5j0UF4Vx/ZX6THc5Xwc/g9mONM024u14fp8
QctRwnWLmJD/AD+JUCNgoD+6+8aaD0My1LhWvj3jXW/lnK5P74lfA4N8Ul79fa5TgpN3XOeP74l3
lBWsVLHv48QikixzRQGOPVywHtuMItsqdqNwz+TZvPg8QC7XgwqWVjxXzLkusxg8/SLbIwOWW8F1
fX75likFjaBCvkls3PLho+IciTjVrzX0lfEMvf8AfWFLgdphdVW/+vca3QDUIdppwcaebLJaXspA
fddXXXC5qszruSe1ufX28QOAMqbVj776g9UU3T+t+YRgzjbyWuYpoDk19pWsFdzCBTQ0cQywVmoO
kPU4goUBqiZYx3xfP2lRRswPMffp3sOLMRZccMTLCuwMVG1Ng9gc5MbBtdvXxCQ57IC0vUlmwpei
pZK6fCA7qOccyydiUdb8xgJEdQnrQ4VSYdezGbULoH77lg1Db295Xy+BxRAciwv1jW+zj0jwUcn1
i+XDuCrAcRTTAWkV3DwLiYRyQqu6hUbXxcPWDzMwSzuDF0comXM9SILjNRqySuoUSj1JVbNe4HNc
s1USlFW9czBXn1hsi4fEFFrPcmVoYUC95qWupHC6PrALasNwXhrmoKi6ERGll7vmUO4jgeBrNfaW
OzNd+f8AsZs6TH93AqLs0V6S5xyxv3EcqlqeeIlsjwr4i5znB9pccJzAdSeIPkOFx1+4MTpKd51E
SX9EXlHgVMqoN4mfdOcMcxoeBqKbizeeAgyjxLsZqXPR3MuFXLdof+MjOo2UdeItXi+JeK+0VTeS
Fim2c1denpBgbpkA3R5heZz/ALLAoxAIeqxBqhRj1iza1u+IgrDL3P8AfSAvLFP2lBUE1RV23n4j
rgBbcqgDZil5rHjiNCa5EHIbxMgriMBz+SNgCNjevLT6EVA8R84Pww5FRzLtC80svZoD4iAhWmse
n+xuUyPO9SxAcLjuVUVvXEszfeYeCk4cxXR74lE5C+pRcKm3VwBDKs2NFph4/tQINZuLiRHgqve4
QaI+cHMBTlnqDlUOb6NSkFMW8H7jU7B6KljeJwXK/O8pd+kdYrkA24urzfzGqXXXdkRCUCwsDYX5
36R0emwOJ4rL5y95rZKxaceZnXS5YLZgggAswUtr+5iUZQMNGw+z8dRDEuKGs9eJUFWgW3b3AtND
JYZCMMzyd37wE3QL9BGjblbrwTzwtuNw8sLlfj9QKYWqrV5uohmlWl/7mJ4Lohk2/de8dRulOF2f
xAOVyWPD+o+saCyUFaTG/B9UUP5bGf5OOIXcGKRNF1js4OISpNYja0D27lhcLtis9jKBFgFlXA14
JjAIfeFSjk7FZ161FtgacS9q3IrTsxFRqA5xmKo5QOMOK5ch6teZfrmgANGBwFY/ZAeAFzMvq9aZ
TLRa8DcqwBENno+ZrgHU5K3ddH1hi1GLwbxf5+Ylpu6Aq4KBTqoBgrWaP7UVrNAfHqQFtLXcHSDc
ueBpefEFVG8U8f34jV4rpNuK35i4G4gH9komaCyjK9Zhg91pc6z6CvxEWrueE5IrQfaKMoXYl+9X
D7a4FCv8neKq6WeZkTFzFlWc4f0RfHgTtv4+kK/KAUGHVdzCEIKKV6BzXmcbqxg1Xn0hisbduxwO
WJXAF9mZQio1fEdktR9YbcLuzAUUN/3rBgBaZSVSlncE3v2PrGRmjepjMCwc7jBfoxul0aSPKEmj
4iaFb5iWq9xLo3AlaMyALTxAqsoRFbWvM3qy5YAb+0aBz93/AC4pMYg5RpyVz3PjFKTb0SlpLqru
dtGI5XliBQZgEwVGwSQVW23jUpEicBfxORrxAqO8xAL5qWa1RZ7S22UF4x3GkbN1XMTGF4hil8y1
b1/4OE1zTAhQNbxFyU94Kt7hYl5x/wCGh7RKG7YBeJnBezMGag43xNnEOG8Tb2lFq1KoPC8xKNQ0
jquoiFVljd6XOGXVV1C1LDSwGgw0OLlgQvN16VCGc8HgaqFp0DQ+uoXUNCV9ItlFC59qlInXyx/k
TQ22/Za+7GhWyFwePa/Wqi3Km8/b+7lCshYn1Pwy0bdujnH/ACLeOAe8gPn7S6llVyxuyKh5f77T
F8vxxGN6w6YdgNVqD4C9fH7lLIG4m7/1i1SmesSo7KtKY/sxpnLZ3CCcNRzdrdY/s/aWoYZrR4+z
EADIa3EDXyeIsrk5rllpSFfBjCKfXP8AZh80Da869cP1gneSbdsqTyA/CPQlmahXvwQAg+cdftzL
zrulbfj++k3c71tctd736Q24UCNXOSUusEdtoGVeXj1lredZSOwg2MqvGZeGje2b+CBH3GM323B1
F23p/bPaU4CaDkuj8zIwaVSrBv7nxFDgS889flhyz6PSAGTnBepZRpDGdRLgeH2glYsM3nv7TKzU
54jkossJnZr2qbTaovkxSfiYrXmqxtX29uYjbbDMAB/O2AVt1Sga9qf7RZTV+BQO7djgISjBVq9c
VnHiD4UCNZxLat5HxBJIG1VtcVzg59YwQVsz6y0kN25219Y6sV23qMrWy6s15ea9Obhl2Az2NFcU
dyz90EHhv4qr5p6jNG9Gwdvr/rMxrLq+HpMgl8BmWNst52H0CJWCxkQ9c/aa5dafn6x10548R9o4
tuFS0UYLWQMUhT1mMKucj/Y1fRlaOP74hfvhq+OIoGVwKx7zBCqyUF+sBC7Ec4BSzxKhknd3AmKs
9o+KnkLrEHNhaiCm6ujdynsg6XLfiNFOvakgWPpn2l/cnI4/ETogFqqJwLxt0+MH1g/CykEzsw+r
M74FLMyinpNhcvpjpLzbzZECqqnVRonRzAzsbvuZpUODY1MIQc3qPswHN1LUh8B36RChRYWRKrY8
wsTYvF7gyu3TqVto3vuJ1D0Tptem40lwrValFV1yMwGbfMGLkdTOC/IhF2rwhXY5ispvUvFWRovJ
4mLnXNdRptqr64nzIr16y2tGYIwqwqHwS8e8PWUluH6waqNLPiOZiqg0jsu+NTBwriCcxCtXDuFt
6weP/BYcrrDA2wZ4OIOBq93K8y8uMyrQxW/rX5gBHLAlGx3xmpRtZKLAwUUEApp2X/kQ6iCsBXPc
Euzb8yrWj2gqzUpwzctVipmpe2Ywuql1xiOKDDNKlt+Ii5iyXnHrAutNqA6LlGBt7F/xBTyOXPFf
3zLK2HJ6umoOClwF+W/1BZTH63GqOT3i8WQMgWnfWUggW7W91Wr5/wCwEWJ4OgWBIrMvY/5NpUKF
+nyD5lrFJw8eJSgTFEIxwZPtBBur59ZWVFPbzAzmjHvLA2o4l5smT1/sRsJvDvo/vvAQLKHHj++k
bybiElBw2C1/faYtYzQ+P+sNOkd+Of71iFVtN9R1t3DQFTi4NVNMtd7jjgNnR8xuPQxb5frLNasE
YK8eJg6Ljp8EXEjimPf+o5CI2Xxw945aCjWfL0M9XHoGayH2DV9RFwEee74ikKW+8QgIqVxsfiY6
iMMF0fuXhk0Ju2sv3+WLQU4szX/IgBtaHgOf79w3Ft3T3n/YChlcKNd/W/mIUU9Z1xE1uRg75/WI
3pcNNcXGkZvT9S73YKW59cQdza1d1/VKrqt+YhlAAntP1MfViwgKOvL7wrYj2K1afmLgIaFbbKx4
867xYSC7OaVXtXzANSYAALAe9fnzAkGVAPWvhY1nR455uUqhQXxU4ahLSoo8V+ZBazkp2J/yKLAM
KMZYUZz6MC+/WZrg0A4Cqq+3d3ynqYkpgdVU+LsX25KK1kkwcgceuy9WkSsXSnClyoRyqN4gWWFx
ffEYwUO2Mgte82RaNP8Ae0bXYyln96xKtvNZhTBq4QNM5r5g2FLCrbQX3hjduWvcioNOveILIphf
SF6vI2e3xCusmr3sgApG2/EErNhH0GcMQFsv+QipT44lKquC0wsQAIOH++I7gFLtN5dFy4W7rVsQ
B7vfLHXWmMiqCuLxl+nrMw/T6w5v5g8nG7ItbLi9ysKX4bzAo45zqNUuSOM08IOnc5tbuOg5yTAb
wyy+QWWv73jYpk77mKojS9eY9Isa65hWArdeIVtRq6ColAPiEHAdy9rftCAqOiuMXNlwPccCVlMQ
3pngVuX2qWjFgzxGgHOTRKQ2vmA7h0ykt2XBmyoA1rD/AGZiaTdeYKwZDmNNGYAy3iN8aYFWpZKA
DqOQt/DEMawXK5HPD9oeQXMyqwBcJAcmb9j83MqBWPmBdbnZM0l87yf1woLtKMOmVZXMsqGNdu5x
Oh9ImrLwWVXNxwYaeZkdsRO3GpZfWJd6Lhg05gUsdVELEhkWOAC0z+YWaNQWxUbzKJdt+ILbtZsR
cCN1QzqPfniAGC6zBRu7L9v4gjMyU/N/cgchbvB3f2YqC0QGnIfhI4XNb85iQCy9P7mdu0b8BFF7
FXEM9Y9aq7a8Vj5lzZjTi3/blHSmSxC9/uGh0zd9n7v6RwNAH0/6qWz1EaLXzAGw1mvPfzDByqUK
rXEsFbXe41nObLFKGndGveN0VKt16+2pgCs51VGXwYlyLLiruv6/mOrTS3v6y6b55qWMtUKTZf8A
2NEqveJdpermVQrp74/MdzbdDLadpfAVleMykoBUXL7fiIis2cn1gBBdD4HrHLuInjt7ZYKi0cmq
3fmcgwa55W9HOd6jgR057eAwQMK1fKTFFjm/Mvyc4K0S/jjL9X9TayLbHPrtqWFwFBgDH98w2Szj
tj45uG4eAK538/iHbiU9Hr978RWbZyfQflmSWtLH96fMrbCgcGa5/EbEGnBz+OINwt9+vf1iVe2A
eOfxKKJaDre5qYK3/ePrKQjLEIthSaFbtfxBtiVi0yWVaekrSxcXTBXj/kocAihgHV+qMdmsYsA2
1xn3bloRBYvsLASsZSt/XLesAO7ta1mrP4nAIgrNYIbnJbuBvY2N4L9kFSRmjnDfnDNGgw5zr9x3
wppOX8KieVCTSCPzYPi5QahDG6D7NC+swcA5SxYqvGLgl1iljTb/ANmNLUuqP7cARpw4DcFoAFNu
P8irol3e3Ga+v8xGrSy23mi/vLoWY2sWtjyvxuI6XiiApzW6ZWkPT1nBmVr1T/ktwXIHYZz76/mG
CWBcbYa4q+Rq3v8AHuysLFLByquoNAsZ4dDMnyfMtCu2IHYV0FZh8EWwM5VSrxfQe8DAAUb5Rer/
ADDBcjAq+XY+zLR0YSQ82tc6llqZNW1oLTpfWvmXqY2ChccWYc+faPZ24LnwvW/hhxbnqsPBwQK7
XsF/g9vEtqHaw1PgKqgWEadL9S42gHVQX5pOe42l59oYQhpJYYFhBk041BSSNz5o7qWJ1OLgoEFg
VfgeY4HKaTqYmKSw0g2NZ8SwUOW7xAgbu5bTlLCrBXm5YLqauN5ohDoVKBa6ZC8TexxHy6lU5uBr
KpOetl31/VBBa34gt3eE0Si2nNzxUcWVHGKzAiMN3uqiZDT7QtNl8wFF4Kac5QmQOWZgNdDhmb5L
YhLebaDqAcxC5xKqFlKAGyZAm2biEBUSl52ggHvfvL2oAgirLYDH83OWaile0QYMzPBki8rviKhe
ElKOO0wmmJg8LzMFI32dTLTxLyD3UyNfMLXGp95eFigpE8tolgoHIl7ihxSlvl5m0KFc+IwpC1A9
v76Rt7kpj3ithev1MgdG/gaz9IAdmvjJBga63zGsqqb/AL0gqVnYMXoO8X9+o2C6XB7yzStpYntL
xe/qZ/LBVYBTfdoXntuYYELLc5tH3o35gKXwW+I1O28weDa+nM6wP1B2LOr1/f5LNxgeYQF1a4aq
ABAYpd0xcygYV6/59ZRhdKqFwlLVncZaYdsawY3fdzOGk7ho+O9S0MYBWuLfGZk4utO3V9EIOq1A
88RkSWNr2/sxMxVndvbfeZWInDz6+kt5ILqwZ5xfPjnzj6MG2e3Rvx1Kmi2rFxxWcveDUfqpbBly
/eWdOJRuKpNwgNYV/MI7DvHFnz9ZtktvD5/PzDYuJAMq9/aAQxeE4+u75+0Lg0R6Vn6H8YgFstG6
xr0xDtfjWftKYu1JOP5mIBijiq2V9Itb1ajf1lDpo1CQginfdxngBW0+IFQ3YeIF5LML6sx8zj5i
nPLrzGzQdvgB9chi9xSygFBLuqq65+IsgsmVF5zru8kzKQ0LFU8vNvnzGj4u4E6H6meI1w8BhHbh
F81/fiHXUdeoH1gRSZTxs59CIVZC1vnEUMyE+xUQVq/RNPF7da6assFAGUtydVV35j8sJS9AP7qP
YlC1ziYlJdekvG+Cjrz9IqWTYVQUH97S+rJ2viCbUWpTxxCgZfzeYqJgTB7S1O7ZvohJcoY285ll
44/EarIDoDUqQAAFbsoPpULAvRThp+9/eVkGTKaFPHhiLAQI/XzefDAKuNbcBAGC1fZ37wgjw6KN
DPvmq9IpRSyyBZ0Yu/RhqWOwbL5N8ctcZqpVM4LA+gA/JtzD0h45HA0xfFu03HRJShrpWO3IA1Ky
cuGObtOVXnIxy0S4YedcX6+xGpdlljeYsgX0BR6HcI9jDm30gwENZLqbmp649pnA6lcBz1KRpQL6
ixO7jNl9R7Dhy6hAN4VBYFulyzgKearxHwRoaSAoVx3CNtxOUvjzLmwVvxKmvIXCWu5w3FRF8ytA
tdQuc2QnDEHbeX2gsCK9cQlYM89TDmFWUx1Esc5lqFLAq3si0hEMHr/kTLZvuNC8HuBboVq8HEV0
OpgCYxmyLvGSBTTOCG6PW4tpydZ/uiACwFL3qXY3l4YtldEFRidiQyxKvqVDOiUaGLNQFWaxTHFG
LlzxKtzHCkAqqXNm00xEbc3L3eLxHK95guPibfxL8cfiWOR/s64NWzkmeyCZLsY1aofSJZhi5ftL
u2OjsuGPWNAiUNHnMpdBlBjpluBgMdHmNkL3DUMaW9KP8iUppS99IKqLUFUq9mGcg2pK2myy4GwL
Lx4x+Y3WX+jf1g9Dt6hGWbJmCmmB85mAdROigdy2xWMncQdc3dnpCMA2JgiGClieSOOW8gDj/sp5
38NQmKhbfn9/aDIQst/SOEVoOK1m/piKFVrPPQ/MYA70e8wEp9mJu2hBJMJR0riITXi3iHAKCjlM
vsfv3x4TTH91KJ7EMrdO/wDuoxa1ovwry/SEFDTB2+YjpzIr0gaB5cQGF7Ge7y/MJMtgctOL+kVA
qMOzv018wWAbGqe4Iu92IU9P6ldIjdst/o+8I1mjNsDQ4f7UPlwQ7a+N/EUMW4cn09b9IlGtheWj
x3+4iOIUl3TVt+lI9UyX+j6fKCUOTR/f3EtylLBu+z6XMaN+Dzy+/wBYUKJfbz/feJVIpmth/XLx
dXb7v2l0ZC2/MB5NWaTg5I/H/IXqCgrONfWVjQlkrFLdcD3nqVUMio5S08B95ewUmVabx2ZJli0V
pU/j5iiaFZxoH3ItFBY3TfpNQindHN/3zHxECk49YV/AH7v14i+cgjv0+su3nd6uZuiDRdsH4IuT
QODZTYLkwPb4Rpop1i/mE8btu6ljVTv1nwleIvrO7LreEgghxedZzCQylNGv7MryCoqmVsYjmBax
bxW42aROKNwuQ1r5ivSsAhkpvHuEAlyANWhvxz9IaGNlsLe/Lx66xCSa1xpQ8+lzAAFwndXftDco
Fz6fuWIRYI0sHjq38RRaB5Sm60bbvRc2dxsxs29/nFXeYmQrgV2+XrgNwBG7WSZW7R+o1HxtK8KV
gIKAIgSgx/VAZcDszXXtAlDdZefQjlpLDv8AW0wnoVdYeOISjct5YQ3JejP1llaX6w1gNEzBTUen
khsAJHWQf0xwLfJjiFU3uYffTsHklZLkv5RIEQG+obAHHJHYLyB+Jhc9aAeB3qVhrF4IiXFoPaZg
WmZmje40j8O5lDLqACXfrxDBDSnpAtd3Ai5RDFERkW4IudZr2/2AI2+kXQLXZFJbOTqACUDxe6g3
h0RKXEoA1dWjTMtc6iwEgK4xMCrzcstIA6ecf5Mzg3muZxGGuo7s3BoKzxLEm7bzc4QektaPEs3f
GZbeSXn0igjxiCZxgqAXmWFyiy9EsbYQllV5l3jgv7TIHTzKKjVW3KSziPOcMsg5x6S8IOYcdZ+0
vmbLZ7zBQGdWfMKKnThliXRu3dH4hWBkaTtx+Cbl1l6uPtMS1Kj0CIbmqEeIki3xCQefmEBjQECr
hq9tAvnl+1eCMKA3mnjqVm0r0gKWmdA1Xr6/SI9wJzYQBJEUN9XtiFGV0Upwpn4iqAw6hSm6301O
kVDVeal1dAdNHH0+sujWicoF0LiBYaYVW+cTEXOS3R/EQEHVYf4qAQi5rPqwdDenpFYFo3LDauKh
JYNDCE6DF6muvX9QGy3IW75f9l/FOjn6eXn041BZZaLXR6zHSLNhx+5aHBzMbbBwCsc3XdWlgzgC
4AaL8QaGPILqoGqYHLqW8QK4ysBZTgfIjK8Bq2hi/Xre5U2gVrDV6Nc+1eIRADYVatfOJk2YjBRZ
Rj+xHsxeWheva4+AM2Pfl96iaXJxTuv5+ZsUqgwtqpWDUu+avn+8S6DlTm296z/kQgwDgeF/fb8R
I7KWcrU76CUW6y9NUQVw4LcUijpj7M1YZpOYSGq1bMN0LGrf7s7i4M0ijcDkg6mbNWhRu82XjyxV
1g4LGqVdXiEmRhYzgtPZ+qGhKgU2U2f+feMKgXW+IapFE33DoaLKsBdCmLqzfv8AvxGOtD0/9uKI
iwpXkS/r+YiA7igBam/J+bqMgHZ8iueUXPbzC2UBm2roIK3LlKhtUI0aL+yE6LKtpR8SvEaLvHn3
hgZavNmf73lKOamN5dsUV8YzMplaiCCjg7jAgTi+YhnlFtUXX5ZizDD1OPtfl3iKDbizhWIuxiCF
trjf1YCiuR5PCB7L7s2mNBbvPoehx3KWKK2W4W+tLz1ENhLXaBoMiWJzirzuAMom7Mt/a1YNs+QW
8rXn6RUQ92v9g4YmreYSppcl8y0JpLiynFUi3m/WWQ296fEHkCtABMtAc49P9YilzV+kaVAltkcs
+u4mVGXHVZ/yBC7Rs8MvCPCeGFRUK8jf96xtmsNEVhaXHQydRoOkoPmYj5s5F8n8Qmw0uSuIKIWs
vvz+Za6FanoNPO5giQo9K+8rRVeniAIbvwwXAlkras/dFecReD8TKbW4VCmFgLJltzgecfWFixMV
MjrWokNDzzAabxWJdlnvFrd3C3Fb+8AlGX4hgXDEFBviF1/ZjKtDtoo+CKyoWL8FxAul5Y1eIPHP
0lrZqYjO+P3AATmAqwfWIlBmi/MQadriAbYE5lQ0wME42yhLAWer1i5ljbEEpeN3GhEOwlMWh7Y0
ktq+pbTN+Ihnu9dTLhR59YllHpKw+koBC8hXx/rKDYXTf6lilFO/rCLTgxo2194ILMp+mIAr2P7z
BYPBdB6P+RJZlKvccGK92lhKFvUUrSjg0/zOwRTPeCX4vJLTDGDHNQmxLLI7219ZW6rPDFOcywzB
ky4w4ljAM27OINeDFnrMinSuoS6ra6z1eIgaZyOctsoiG1sV/wAlLttbV5xES6/JM/6iRt6sut2u
o0002VmNkuhMvf8AZgtlvZurlRxIS/J6vHUFsr8T09v7WMUOlXo8efbeY0J1MwXoHUQgVlB93oOf
UlV/LqcJZhrDdMPt1H0F7WE3CtRk4c7r3mbRFtLgvy4XzF5tb5W5YkcqYN9/3mEKKhafdvVxBbXA
4UC17CvVrmKDLVHOMov0+CC7GjWGrrD6c/S4FdEV3qvXqaldtZqv65Qrpd1s/v1E24bc8a+v2g8l
pQGw5fnHvKGLb3vT4i5MTKdV+fxKXRN2+h8/aIBQg0r/AJ8RiS2MamIPllrc58RUxat7gaLDly1X
nfEoGVRjxWr4wwmkKC7NvTRCBi4gBtXWi2OG5LC7POhMzC50bmz9R0qw2YQL+YI9+KiCtORzebiF
ZXAPy/dllFnM2X3+N9cTIvFew5qkMe2k8xUOq/dG6hm184piqyUoWDVGt0+p5xpJadebiYWDWCuP
8mauggUMvVbYQ5MYruJAIveOIizvBf73mxa8JpPN7hCqBjJuXvItFr5tTrmKUVBzq/F+31lPm72C
g/5MEhBwhDvrPfEpBslLZaw3n88wSeCFV20vxM7irXQ27+zn5m+K2LSu93SxoNGfErN4v2OiUwAA
iFlzjh8Q0mPM19L64CMKgGV7/tSgRBNV1BZIXg14iVVMtiOpd8gBj8JRbFMXDIAHdS17Od3Cs8RA
QpjzcxLnLaUEMKCrLIBY01qISD4jaLahQtYYZCwGXyO8QStcs5gyCuwEvo5QzUsAM3DaxlYHXUqI
NOYU0EM2XxG0A/B3+JeXQOYFjZdVKu2JhPX+uYwc13AUIbgUXZcwKmA8vEHNOVgFGHmNzQb3LGbB
qNt8PT1h4LZKZitXMtw9zJzmPbOIcEcF/qCCGjHyH2gEtZJUsAO81FTTF2PczysurXELu3MbQwRI
Vg3UwHTxFZsMdRXnDfiCccQKhWC7ZUhha22ekUXD6MTpvzAIaaxLKaG6ggRLYLuWVvPMAvgqAKHU
Bzk0ZlriqP79RyoWuoC27IDgtoeqw2KvHUa3cRt6x2rRiFIUKB3nt4hTgvDrxmWz1dwQ7PpBXDd3
Lt1eZQBFsU9a/vSC2NAry/qD3GI2FcBqWqnRCXJxk0S9tVKonpBNAEX4CJAsYf3vE6g1XLeq30/2
pWyYXV5VXOMQwrY9os3NKn1hJrRyG8R1yirGWLls2hRr9YV2UcgrZWYZhzlvkgcATghgtcrrRDOe
Blg+e/70LJIedF9cWfSu496UCis11X/IMhqmFuAbePB5Y3jQKYHQdQns5rDsHgPdeIbvjTo8UKsM
YbPeHmGsY3X9T5Jj6M0pR/vHpPSwjNZoqMy2YFcgUr9D5IpRqheiGKqCUxXnu/oS0o0AFqb0doFP
NS3bRW8hW/ho9fGO02CI0aC/rFHUKW3jPP6/5KarKj46PH+RruDPK3+/EJIxp3mvMSmQFrHm/swr
MQFLWLwfG/V6lRKD68zPStk+xKOBSxS8vJ7RaDDYNjmHQtHNeIwmsO/pGnBXEaza2EVhAq8LdyhE
vIPrHOgLpsyzIlLrVjNB9WY2iZYWgRDuj4DmVJ7f1t/esReRQAGKK13cCigGgc/Eq3Q0sO6xHOf7
qKhEbOdwD2OQA7cHBt6u+4LdKxXofDh+JZZaz48RFWgV4KgDBptowx4hV0RVuDTzBsu49yNAy5Ka
ZrcN2kS08m/PMzpKIVl/Sw/DOBX+1US4ApOOrrMwBkAous/oIjoCrUUEFoBxvKbOKMc7ZWeVo7f6
3/JnCjOFvlj+1FQKu0gFu8jUEFwKYMXd87198w29sCs1GG7u8jrB7RyIBcc2HCZrsNes5IAOaMA/
BL3q3hxqWAoAtXO4Fppb3kiwvyEQpMKr0ibaShKVHjLBThaCOq43LOLFYFWzE2kLWyaCorXA5JuF
o1eI4K27mSrwTyx1HSF61AajJVQySywGfSXmOijEs5eTnURUw1iYQWlx5gKU3qKm2AIAkb6DrmIX
VdNQ6AjnBrEABcvSZGN6JSRVYnQ36xMNFQtptDNLYxpOzKKFCSgyN2FeLqO7CuKLGNXLMPUC83l4
iWB4S7s5x6QoCZK+p+oZRC7Kigpum/mFNE0xMLVDmImuSoBoTEGcCkSkxRBRQOd+ZRWTp7mAbe8a
54cxA4r0haxVx7xsA73As0zUNkXWTMKeVmJY0O/pHkrePrEZQc2+hKci6esqrJzXxMJeswRRK2j5
4lA0lDq+/wC95iyiuGYpssqXiuAqplvLcEblTa6JdB6mKYiFHz+rlhrC9sqiuOcRt03iJjLVcQRT
bZqLow4FH9JgVEUuD0P5hUlFVMPSZglhrh/mEathMaWEGu+fxNFM6cx0e3F6/v3GqdFrGFbBLrVw
VbbPf1+sKtAbWuHj8fEGFcGGv7PMfmWsrNY9PDMit71jff8AekyPpd6jKOAN2w8SqqzHxFJeFaOM
+IACagQFTsNnvANBVevhY0CF1Mf2JkPYZnw/2BXGrbGqw3WvvzLwi4DBiz+6il2GtwOJf8uk59Lf
f/kHQy8h3ja9ffxKNqq210HUZIjygtTb7cer6yg1rQrQHjzHZc/XF1Xt9Ya2do0g7H6fERhRDH8Y
AAFOAbuqlKmSmha4PBVcavm4mqC0yUOC+/PHll0FLlhizkK1lr1dygy5rK4oetxoTwc0Of4jUBpR
RWCJj70z6/3iHALeOnXp+LhN6VVmTzBbCzC3X9v2jWku2Jw/8gEcjRb+5guo2ZVe/OogUy7zLacZ
q9RiA2uKDUt2CLMNkH1oUJGmgUzuxx4iCkDCrAdxVSBFVePi2WewKEQoLvmoGRFQG6LF/bXe5U4g
YvF6/PUVao6Q3R9tRdlbON3GULFcpvRxHM8pjBG3EXsMVFUrpAmvtcqEXXBbvjfDT9LxEd5S8as7
T23MQi7DGJcFXW4gRRCvNDMhinB/cVcBTPv/AHpGDQmswgBN5KFC4o98RjAW/D0g0D55iwgSsJII
GG7aA9JUlZKlvpVTA1wXRWvW3MIRUbcLwhu/ptlCLSt6TF3jZwnN9RJyDSGXlrH97XwQFVRdhQbd
DEYTYx5tTk2t49HqhXXb04uUSgrp+ZXgYHPMAVsaphGxcLPP+DCnMAxzzErNV3xKsr1rqBAVcK88
ZgMoKueoDY1lpMWzm/sX6QgHTIccfqK3K7fmCwCnZzKNgme9iY1DM3+R9Y1AghpiJB1lJsJbCtEv
BLhM2pwz8+sbgHzw+jLBFZoxriXzYjPD3DjnGX89QzSA1D9LezuWytOWCDdy/vgH9yrLGRlAbdKx
aQquIMUyvQETdNDhgMEr0zLBLzqW9h1KxWT5gcJTdzVIVmmKGn0RgVRbmFiMZg40ghx4P8l3beWA
mFxyGvpMChuBaa077lA2cp62H5gAS92ksMBvsGZGLEliJg8yu2pocxVNNMFWu9VKuq4harVx0rlF
ay8zWog/MKp8ZzNUaOYgkHeF60n2go+AzBKPdTgMA2lXz+YVgNQBapb6mWwBbUYPUu7g0WnzLLHg
jYZwlEdbrFVFyrHMzsSub7gO++Zhlw7iVV94UVjByw86gIdhh+zBa1AqlUP4eZai8FXdfHtFDG1f
o/2GA4pS9MqaUM54zAzVyvjjF8/5BX4p/wBgTSvy+YAml21z5lKEXMtWW5TbglQmCZr7PeF0aIt3
cOa8HqPaPLy016QBQY35gFzxOcXCosXG/iMWmtP7lVZ8u/jiC5XTBNcDecjzn63BlS3y+H7VA5Fo
m0LGvykzSche35zn5hcDTQMGnUoQawKHbyGPf0lDggdAMgf159ZR9C2+8QeyLUF1ft6dviK8pspg
/un7zdUUX4KPl94vYw0YyIsT5g2gkbXwH9RiACLUeeGFvP8AVBlQFg5ao9OvaHmD0Ga4ri+YeWWM
th5Xx+b5hE5DRSvL+8fNIzNY4p5qWsuC5w5Mff5hSvUCrK1XUBcmha8Vv6Esk0LMeNSgmUra7+nH
sRF2ygLfF3MPFaPiJbtbnOoMqCjTGrQLuyN4u4C0LbOomJeAFuTo8EKbBFtY8N/2JW4glm6lTIvZ
NhB8/eKm0q6qtWnjHmFpg5tqm/1Eu42ANb4uCeyYEZmHZmLEEaDj0f8AIY7afTX6moR3mHEaC6/M
cw1w3junPpBCxQAot9+5n7cADjkUTi0q6N+0CwOVNfX6V7xwsjq/SGWtAv4/cq8q1rMGDNemI4gU
/EEmS+YcVh9YDBPnOIzMTWB/ypaisg8HeKP9lIhUX2F7nHnO5StAJWA0+1mfNdZuYxnml0DCay65
PRl0xJhs2BwZXdfeIyiw3wcnX/JQ10aLVfzHCwKtRz4lUnY10D8y8WVeEOUZlO4oeTv+7gSxYCL1
ivrCF0LjZ4/2LQFt3AOVaG4I4fOJULQpgC8aiRpKBoLiDh95kWgcMNQPBq2P0ULxwTB1RWsmdeIe
LQSy6HHp/MBkMiF05/5WSE1datx6331F4SgLxfC/Ga7+krIwSr7MVX9+akWroDD16zSOtHdln0TE
QJ1OBXlYcI12RoMMFpUcXnOP7iaIuQCdK85K3yS6jzQaW+v76SqBV9FRRKlugwwqmTOH11MHbXrF
wrWSBbY1NU55JUyo6i1rHsiDYFvmJRatYdP8SxS7xGKt8fEFMv5JrIic/uFYBjVFb7j0G4XD4zNy
B8MKbuDW5ZKMn2ituKwVEoWc7lk11h1k/UXNViKo7ntuouHMK0ocekqI1mX2KzEqE7lhwXFCjTCF
cEXKjXc24Y5gsRdSyrOcMstejiOLvfzLVq2qsRgYDPrr/Yl2BisfMGSrZQ4M1BV9ZYzmo+RXL+YG
Abov7SwjSx7R1YAd6cQobaYxKDLSxeGWDEXD0iANUUP3gdqjhdZzXeIJyxLP71lEAMguV4G/f+3G
tSaw7db9/pKxFtUlmiq9LisWczYKfrcMg13i4tbF1zvxBRtmVWVTV/P+xACxxWM/zFHbddH8y9gI
4TECaCsc47jcqvHNRCrPJV+eICK1W6T+8QBdrJ5qIaWbxt/ahVqGTWMeIgkoc8Hj7QrVS4zdwpfs
GBjDBlVt9D99Q67VgFVYDtT49y8AQtOH1efT6QHrMzPtMNoh0nSy8tcaijrjiPOAe0E2LSUPf1zK
DACwG3v/AJC0EGQvyvmaABDoQxrz9vMNcgCUVmsP5wdSj8ojQuNdSiKG8myAArYtNtfm/WNU2HYZ
S84+8YiAN05KPUxQ805qWXhcrlfL40xKmhgafN1/Pw3Wt4Qqju9/zKALXIEemPiZgMxYLLxZFgWt
avFROrBjpPxj8QEYqrb411GbeyXxjiqnnjZYcf1RgUlg4aJUMe0x7p8ShBgNRBkh1DIXgptP+SpT
k+3I9gqI9nnMst29phw7ppznrCiNJ8Ml/OYQ71I7t0zkLXjv1mBFBM2g1fwtSpauTaU5V3xC0ZV3
f97wa6ZwLDVSqWPv/kfS2nmGqHLzc2a7sSsB+OI7N1XD9/rCZGyV8zBaou1e0yKKrk1ef3L5IVYn
f7gdWy8pSxulusd+8LKVxgJ3xDATWyZNZZBTBThBzmcZWDRLs2LjTKC97gaFXo2ezCz0hbPaYjUI
b9l6GnXvDG0FHkvwU4qEwtcgWfV0w5jCwUAMUcB9PSBLalV/WXljt+paA2Dfs1HsOEQ0OT2lZXAN
Ja0F/UjlVhbbM7/yCUq+QZPqEWIN37N/8iAMVj5iB3rxzFTte0LFZrEyjbBYs04CJ1WXYsfBVQxp
L6N9ywBamg+jf+RfV8G3TnvOjpyQxBaBGs4xwX/bmRkUtavdzuGKclBAKrB/dwkDRQXkc9Y69yCv
ylAMWfHTEBxks5OH23LDAFBbTJe+zx1LYDQSVy0KN4PnxELEHkNLt9jn4hiqsKFVjacY38w0VyBt
5hsshsa1DbnA1ef7cbGu3MwJY3UbAL8zXukjs9YlY4uAV4lOcaQWTRARoM6OJhsNIz0v8/EYwts/
3zLaneJQUtca1FxK1GIlWesLPl5hQA29zJZNXFBtbvdcQKoWU05IbDaATVuD8vtLtqoDgQ9cRXmo
jRL55I3bhu47PmCwIBLKuYgBDcmNSyFMRtu/+xJWWNHREteW44L56gxgoWtwEcwlLMMaSke0oTUF
LBblqA2FR5isEsM194ql8XLpW7o5+I3TmuGIg394VBV1O6hkpg5PD7EEc6CuDxzyRgY8vuXisc9S
x2psLzYwB9bfjmAl7VDegXbV/Rh1DVaC8s47ljC5xe4wCRfpKU58bhiy8j5f2xgxVC7hS0tcf3vH
Ai/BKFTk98+IbdY4Q9ow0OaF4oPHxMbgiXmUvY9NRi0GAKGdUtTty67mQuehi5U2yFX7LMv0JxnF
RF6DZ25+8vGAAfgrSitpXPizChtJw4eJeolo62TjmLfVUfa6ormGXdCN+GsEMClBcAcAQUEdLe3P
1394KrqGqQ0vv31MJ5LK87aD0uGlhrKOU7p8/aoFRNlcrjHHGOqIvKWya2s/qLa5def65dkBC5z/
AKqHQhQ9K/F3cAm28Z6HvXfPMvpXxm8VxMwN92XeYyyODL2Psc8yhxV8ui7YtJlzwHXrgmU8nVy+
YCuWtvQr7/qEXhSi86KgZGWlIAUUgtfb7xA5owjG6H1lyhxjMyPCpQ8Yei8RgpeHolkLhozaVPks
QS7qk3SsM64xwXWoiu5YrVI1X88QBTtVdIGhvvDxxmbA0hbehv5uFSkwau8pX336xgDAPPMEBe3q
Ig54LxmKm1oK3r/kuAKMY5xApKxdGdX/AGo70bPHWvSIcMe2ZSwrhmEFLsLhaVQ2VxFC1/LEsScj
CaogMHtfSWPkLzAlwJga1G67Dhxw/wCfJCsL29cUU/Vh2WblAuKOIIHQFx8RNgqsUp/seemXvigo
rstL26fk4gg0sB0g49vopLGqZJjd1jUaoCl+5akuqVn1IDe7g/vMatnT0IlZYpbXrKsc4/v3NWxo
b5KhsbOCvn8kWSjbHtCYuo5LUCAjgNQ1UqC/LET6rEFznCvCv2JeCEt2X13uIiaaBXevPPURepQb
M8ZX8zAFhTs3rqYr2GN8Z9sw0sBeV1W28dZgsZgcGm8fMMtE0MaOB+vzEBVoglcYzXsysLZ5Na/5
LpIMClCWqfQfpKHQKiugrPnCe9RyjaCeGMfhmcoc37Sm4I1i42BELxeYrRxTGwq01mEEsDadTCiq
fpAW4Q45nuLMiBss5iW8n0hFCDjG5ylBvhlCqN1uU1vDFoFZ8ShrW4my78ygqNZxAVR63AWLBvuL
Yir0zbxuAvBjmZRZScOLuLUIWPIYH6wLvjEAzizKMxxJeEP/ABHBgU84qKhxxuFCGoQsL4mhe8TA
51mILHrDBQXGmuPzHQCpe2lIVULt9IjdPiAhz8xZKoqOLr/CDioUNwpIGl1LBTR3LKUo3vqLfG7l
YurqbNtXFzWbqyEGrCNz79QvJVBgDGXrfiXdngl2q9Hne3jJQkhkbdn0YnFXFhaxe9YIQUkzM0XW
Pjx7QKAXyH09QxjyepS0inDK/wBcXCdWtSgI/KMJai6xHCZ5D94Jm2W8VrM1AWNdRKxWNev9cutd
23T/AHVfMO+rfdsoR4srL36wltj8yrfO9V4Zfeqddyg0sLeOGIECIzdZxy/qKaTQTL1R+2Vpt5yy
dl3nQHukoVkP0Ie+X/kWTjJsPD5398zPTLUwKujukvT01Y3y3lxVfeCixMB85944Wra5r8Hr5xDw
Bo04sfw4+kpC2Wqyg6+8sBjp1x10X8S//NSz7+/6gkQugxF3b9cekwFT3eBUEoVisEBvY5FcX37n
H7iAkBqGP6/iCW0lUYvgv+M+ICnau1+gL8UQyznsejGI4BovTPpFIFQoHLxnqADlHLNZxHXaFUrk
v6GovJeWPqPPUBlQuNXeb+sQbryA2XevpOFo37HH0iwWvmvrMsaaot33GtvWM4L33PYfMu6gvGNw
EtQN22hHaoFCNULv3YCMGICVZ2LdFntNcgisozefpKitFPCAxV3rl7Ma4HkVbv4glagE91/iZF1j
vl5lbFwq5rEFxVdj7RTsZWW3CjISt16SrSLlbP8AlykaXEcFKUzWn/sIVqeWGIGt5NPX0iFNA+YN
Z1o4lBVV5olFur7g0dFUfmOAZVaX9IsbAYLYY1tqlNR1eBs7b/5EqwQbULuWMSoXPUdS7IJQtpTE
BN40FrB2XW5gGhq/iO+QOnKbiIti+JRJ9EGi6NVywC7ih9N/uaVgivK4pRZLf8+8BWbulrlhjaLy
nEtbADe8Shlw81NFk9VOvwRxy/EeKAZlX5+8xEq2ztx9D6ysKFZoXq/ufEtxNaUu/b1jdmA5dGPv
crIoWHomJYYwb0X4xnHxL9oujbebfeVRI2zjj/v/ACc+dsqhvAd8kbIF0OfD8/SMojQFTmu5uymS
lXjcogSXXdlf3pEuXAFmc5zAEGjD76idibomgZfT6wjBurhrPDiWAaNlY/tSm2+Zm6o47mVPO9xJ
AApQhuXkeSWdhQupSDeVzgC+6qJMUB95TjHxG3TiFcesopTH1mjUS+oEGsU4gNVNusSxoUt5zf4I
GwH3EXfst/MpYamrb8/mADC1DUTQKGcYa6mpa6uMacUCgYzmAdTyvcaEoF3EVih+sDTiJkeTUuMP
tLC04qNuGOJtb9YchMWvDOW/+QW3q43Ylf5BqlLwYgW3oj4KIuKxiNGq9mAAF5mFHZm+GLGqvPe5
aVFiwp29EQlUtxV869ZnxoGE49/iFyg5pr1PErCtmeL5L98/8hlukGc8l+kEEtBDQYH2cHzKBEEd
7jA/536y485f90TE6H0eICzwxEamQiOi9QrHRzmUK2tVWqfSbhvG5s2AO5iQ2N4OH0iOFBsuzLxH
uVWeW+eZehc5xoi1cVcK14FwWqir5df1xKWkBYDy3XVSlFcMZXXYffEEDTq9fC68sMWxTbT8HmK9
xYqo+tEIO6q0sBz59PWaQb4Ld4+Zg18Kg9kPn67iIVg7yPLFylC11TWS94PWDMyCuys885H4xDvi
RGax2RD1smA9DpqvAZinVQu10VdAHheeoWAq0mq6DjUEBZch5H9n01ABQNrx5/u3qGZ5UgaVBPgp
/iF0GLoq9udZGEGIXJyvf9qBZFX14iXGFjOS9d7/ABFDEHZcr9RhQjNO9H1r0gCLLQOr1R6emvaG
1ZsqGgf30lhOO+OP73iwK4Fd+WUFLtlghDb6QaZ+15ijA08Mc4W+jL44u+5VZ2xq2veMKgNxdWJx
3R6spi6Vzsp85YJqRMtF2Y+8OYm3ItgeeVz2jdhsOEEz6rBzzEUOlao2/glqvda8v98xwjVswM04
fpBUQ2cf3mApWzzzi4AkOlHiDfkOCEgqKapkMWnhzj1hC9WpZkL8wAm3buv8mHs3i4PMhxFraxHU
sXeZTKqXEbX6s0ByV2rf6gNQHEoE3xZEF05vMJKJQFV0fuV2XjcFbNHuChTImzjmY3gb56nPvlqU
SgG8dy9iRUKZcVLhXoiezKbi+DUF3Sx4XbiWOatXxr9y4h3uooMrbcximlY9Ip0av7x2yqeD3h41
9YQspZiZTqGVcNfqvMdVXG2O7z6QTtkr2OQ9PoxldClGmbzR7fSUq9jQ2Sq+x9ZThGoRsMvsr6xE
AOXIBT7zAXZuA4Hz7REHghg+DeP3NrRvFX/eJbgU90WrDRvcQtAQOMyw9ZqnX+RGlfbMRI5NG/8A
sC88DTDVCp7YgWrTCdcxAWcPPiXqAWofmZWWlvJNrmzbFRatKN58ymkWVQ39PmWrsx1KFDTWkqCI
mjqCDMGt3Mdrht2H5mdFm9REZXWILgkqznV/GYAurNY18wQqyrb1jMQ2HkZiVIBkhYFQhQCvR1mN
G5KSlrZUeIsYpIGbrU7mr8XiO3eNS2T3r5gIKwEyGyVbk1KLJkN8ZiZLcDAF9rKgZASqO7vHpFq+
AweZhYImEeGO7rz9f1KW3DeIFFPrGwzI01MGO4+EADoDHiM8wgNwDWVzoD5+8ICtga/31ggoW46+
8yOtKstf64FQDLAcnDGfV5IumQqYG99hV8dZYYshk3nGfXeemcDxRprOvv8AQmePAvxtT1x57jhd
rKH0lTRRQMahaZMDM4I2vjMEKKz6xRrfiUolpN4hD3HzBzrd85vGvMqJk29/7ERcFUVRqVN5N0+v
1gBoK0XiW0BoPVi5OV5ax4itCNAc+/UeMovYRx6TUWoOXg/fH2cWF8J1vry/VxGPnOq1Rz77l5GN
xRV90fnUPGmm5PU8zKb1+XA+m4IsVmaPiPj+9rg7VhRS5oPdqCcqTohRPp7dkJDA7dLz9q+0B7NG
K8V4MeW5rYVcGa3eDPzxiLJo5JnmCiy1z93PxGQoCrxjXx9NSwt2dlYGtyqEgLpsNFfV9JoIOHm/
W6LigooyXuFrV24OZUSnLsVm/baezMQKpTwj3Q4DK4wedwTZtbTrn5+9dzNPZL0Xo+nxKqU1a+8L
BTS1G4WSyyoc+UzUZCHSzXE1yqFekcc4l0tLdOpWwEc0KKLrh7Q748mzsPpcS0AZEKLTBVHJ7cQ+
xTuzJXVZ0/DAloIoKqjg1kXPnEQRWj8f9irgunb0X+IibM9+sZaC36JXZqslsa0RW73dS6oLrm3c
0kVmpxANNKLZ3z1L0UrhR5hbECMsAFy4oO7lFgfeCxlF1jMQllm6irk1WY0tBcsUNFZnI8cQQVar
OIKXfxOTD7KhpeZmOLMFZ/sQui+S4qBhlgK1S8lnkYkCmWnD5I5A0BeW2HS2n4mBXQrKb6yV2qRO
bJxBQJ7PP/INVu2swAYFFaIiMDJHXXrC7KPrn9cA+HU4s1f4PaVo8GMXtftASl9J7alTZC3NGvuX
K4AOXNN8axcA5UdK8v4r3hi2Y4rLqtd4idOTfNCXWDftj0llY4uU63jBzzxxF22pbaUefR5loCgM
+75YE95iTuVcVEVq04l4BzcGR6VQ+I+ShdsDZx0HVcxKYAvd5wxSiirxuIAwAdlylhuuCt+Im0mh
F3dZ+spA6Di4h3ZG9wDdPRHsiLSvXjhl0I0Yp3NmPrFWjd1iA4aGiFGyu8S0LvnqGxPnEArTkrll
0inPpKZjWbgZMnjqNlFXnNyxbYQR+Km9wjz0fMrtotpcdnvWfbqWgCM4uoZS7lGhejDoquYtLTEn
vZY0cU2QX0SgbI4UzWPSNjOYJzv2l17Mx3XmOG0xAxScyjFmiXr0gbl0pVxXyVcTdD6Sgsoo+Yre
c8wt2mTm2irgWVXjmIVa0tYPWBqiXnn316TEELWgHG/7cGuAXgwK56g+mJXh7t1GDSmhbe7yY+eJ
lsopK5+uLldhw0bz6+MRBi3q/MauoOnPvLKKBrxK/YHOjqOjZwDHED3RIJm5dDWZiROLgUSku7qo
FMqM4lQK0ZPMc4wFfWmYss21jWIocXwvvAEG15x/Y3ORfgqg/cIGFeV9hglsIFhlf9zEZVazQP8A
PvKEAUYCv71qFRcUxa9CsQPkllt7xxCvKigpfyxAgICVxBqCvSwDJj3fiUKBbVDZxz8RKEqhQbcc
+/1IubFWyjOc/D9uJSsVoV64H5+CPLJTjOfX+94fuNFv3+lvpCiAJwzR/feJC0DTiuPW2ORXSgZM
4Hv/ALLUdKsx7fb5jqLzVXBio80bVVsoGg43MoANuXfrCQOGisusvW5UMHlvGP8AIZUgpQfN/avd
hRrqqA/f7x2DLVcH9+oioqmizWggvfT3JQ8Xo6l1oa47g3FUGCabArz/AMmRoVtY6rw7a1AQVfuh
3Wqr0zn7wkEvI474/tRKXLCnFs4p54jg1gThFwhzfguKSKBQNC9+bzwSqSk2Vg8W/dgqhzuvzMgY
Ar/yVAcHG/b7wI67A2+kVbbIp9yN73dBd8cx0HLUdxm7t1uIxGxl1HgcVxqBFAQXcXmGsKrrOahV
Rkj5FVqUtZZmDjBAurGeCDAoYyqVwejOJ1lmxKgssMxDyP2D/YlsXRqDSU66gBhdOGIk0nFdRJY8
RVMgJ1FWMWZmW22HFvgCEM7vZvUKC41TTzEdgWvMMtHadu8+JvxYMc9sEghApKoqvpFPKUAI87e/
Pox4ldBvlL/n4hUuUtluArZgGsPqcxAwAyNFCb6tPp1BDA3e3muvaDYhYrAOcr5+8sBpGMm8e0dc
t005xjnr6wBTZyI3ld44lDEphzeP3KWTmgRSpzrcIG3ZgVONkqURrBjY8PxLAAUfLLwhR1ABcMPL
q/iYDA2qXAsjZjjmWzVUquYAAUFFcwmq34GBXtjUQVX0y0DaoaXglRjLBO8xw3thAWu+ZhDJ7G4K
5cwLdPt1LEMLjELOXeMQEoqk7gYKKSuYoZpfbEMALQXT6XCWhbKH1uC0hqrNZuGaqFvWoY5R6xpQ
VUtCoAbp1FgvIFleNxhoSotVXUXCtwbVwXlohayqhoyrVzNpcbHftDNdsdVeCBDLkYz+ZozRuUrf
NQHlqYjZf5ix1RNj0eZQrgad3jXW/wCxFanwbeOuJmEA3S287054lwdugNuO9riNZ6hhXkx24v5g
Nqchcd78PtUuVLX/AAmEFLxdVgmSJ1k6yzmci21UoI7TMKC0o3fr/kc2JRfG4JSVvEvdenrLbIBe
q9I4c8i4v3gXWUznA1x6/MZc+Abdcblgjou1F+n/AGYKOrCC1crgEV8Bo3S+/vN4lZVYmZEj9bpj
a7DcFemAuVjQXnM3m0HsGq0eICMFC0iux1EAJ0yG+8uuIUq1heD+9IbAbeEpoy10ZjIHa7xkLxKC
uwfObGvb48RmjV229GvPO4VHR5XXv5qveKsGqzvX0mKaMB5af1LxRqiC80v3nOXjJ06gcVoLKXer
PivnxNmqonFu36wZzytrBZhfxDBizALppM/T3IQEs98NfT7RHaPVjO924zcGLpjKj0+n0j3lzZdV
bWPpe+vSrlF0zl1vH9xONiz6NAP9xBUusbGk/i/eE5a3VV7RpCmW8d/1/MYAqF33HIiXqo01wzUG
gPr5grvHW4lY54igPzLhJsmtiNNLTs1TniJWjGDHrlBFKCHsahwdqG1sGkLq8VmkbazMe0DGnLzr
GiJnN5tgBuqY9C1HjX+xbZcqv0P6+kUBZn5nLC0LTyH5JZRbvKV/dxK3vXtMwwJasdLXJs7lGQ1x
ncS1rFAQbWVVY6ilkprGY2X+2Kops0QeKySruDnmCnDcs20GJklxiJScDzErRm5tzmEt+Ir5BfxL
N8uYY0L8xJi2ctquIbdmoZuwjOuvIu5imQaiwLHniDZFrikgupo23LuB4LtWIWAjGwulcHnFb8ys
V0Rzz9N+0ZkJq7K9P7uD1s5OFYe+MepAGetjIK/PHiLfWacBrHp95cyxBWpKoKrt+5M4pKrn33/z
E2HS5FBjNYxv0i4CUtoXT/kEUQmiSz6QTEN7YaOl8P191AfsUAOPG931K9b27HLr3jiCGzOblIMG
HF53iKyTRlhoZZWp85rj8RZ5t2yXmjxFZhdmyL13lBhWRhuZQrlLH6/sQICqMIZJcTAqi3OIisUe
t/1QkNUwrqNS79uo26Kra8dMU1fAqNYgcVp6hkFmczOousF5iQvqxh4NBPRyfRlhhKqBG1ruoOlk
d33HmxCJTUGzjrU7kTCn3jDzX253LGDXZzF9sxWj73CpTA7LX6zHrLuIlxlcDViFKrK66gVMQY7x
Atoy0vxFfQ4uK8PY7mcpXHTZyblgre5KjsHx/sCstrA0zj/Y0MgHPiAqVWBE1L5OtRLt9NygDoha
4MmoNaB0aitrKoSpj3dREcbS7+gfWOXtlHD4Xfu/EcuzaKKt9N5hGsOiy497+0vAMwhgrg6/7LJV
rUZdc9e2z1lkvUvLGArDfzDKoHNYs8RVevBfj/ZgUGclROZfmNtWA14jIS878QXK3XJvuB4Etq30
cPpCRrbCx8o/RjlPQrkPVvrsgQhoqTvKflJYsFyuPgr6Q1aq0WGKOLth8iF739cx6sO3lZ7X+4X2
gu+T3iFHcFpD1/a/W/eEj7BL7A9pwkgoq1r59PpA3RwQ+4esT8BbQi6z3DwWab9Yr25aUUY8viGg
Rl+VxXSX2pnP6uJdVYHq8/3mZFth46iAU1avHxzzHpxadGU4+cwpGgqNUEEwDb4T+9oNkUEsORzL
X1FuRltXGt6+0azgwfHv38w8kKG1+c+u5Zl0cDKuz6v0jkNMv+w0V5FUaxcQpQEGyubfoxpYEKtX
+vPtBzVQvsS7bfxNoB3h28fMzs2ZN+r7VMaxjk3/AH5lgw0CU4DM0LQNZlJULL3dy9nO7lWlMfeI
+B/dQWisdcR5NhfMSjbZ15/yK0tF0cf35hlVqq36/wDJSuw1hh0HSuV5pcrS+oy5wU9JujEyErTo
jqGbxcKrg17y+88t45qEKsjuZxkzbRdFJ9CZG3Rh1Qrj3IaNB55d/wCwuckrHMqpW60b7glBlgpV
DPPOI+VF3iZK7mwcRQxzK2elQU2rxFpoZWhysupjv1UMs+SVVuoqS3ELcXzBN0Z87hZdBy9QJpN4
38waLGlS6/EVeLeczf8A4NV/ZhlsBpP7zEy2FlylAAxuj7y96YahKiBzAObcphmC/ESEw7Qu6z8T
AEEi7Waz1o/sQhzNsL4tD/dnEAlWVPSGcBgpgPAGhxzRKyaFgfyuDnMuYAQS8ofPxBAA8kSy660f
ERhxbSheG7xrqBhKhBa8nw48wV4CxN63nh48QWihQUJxQ3Z59ZgjQtQ4UaDOYGFrYLX24lo1kbAH
G7cZK/yd5FJtcmHjXj6R6MAo3zeZbrGwUzM1sZUNsoAIOTzGcIDSc+P7mWKYvbV4lrSb243KqprY
f6jQrVJ4rEOjlL1/dygRvAcOYaZC7/yIouaTX97RLS6dVKXN8rVn3jqAbZKzK3Hs/n9uJg0rmAVa
byqohSX2IZbAg5lrExgjdwBKgzg3Ci7i1t7oA0tJSJHjMwccwsL6Z2xZZxC3jNwBypiFZX3FRdXr
MoraVfxKYYV3BoNPaYK0rmYHrzMqi7gUN5grK23cTK7HzFShWuX6xwmH1+YGnqt0Tejwl07uXglZ
J3GXjAcvx6wxqtGXFXfBvo8yiFeVFfV49u4OeAptfXXMDELVcko7ijFmbq5VKQpvJUWiBgwLzGuU
pgCnnBj0l6dGUXGOPqfxDIvN2tOM+YJWw77g9dyx1FrLirq4WwoCJQBt3n+xNY4ObWFAF7s+kBpM
6MvEKhVGm38sqL2FXT6alkkMFUoDa7RwG/BLkn5F9kfVhMC19PtCoqyDo3x37SgQ9qSXXi/OIeYW
2M9C5QnV/oNEP4kxdQFtAa8whZCsB41OAc+BZ368SmlxZYU7fhiOQ1bVcswsBq42GThXuv7hSmNL
R+0D6LWNF7/uYrJthm+UvPoSpSzcf39iPgDl7o/iIpoq3jP6gAHSVtFz65XtHSgFKXls370QCAqQ
pjnz2/SUaz26reoLzqKccefB9ZbkF3jd4fpKwVM5unyysLjYfTyxWODnbXZ7QckvedZV/nxKU5ML
1cRUbV+sukts61frM0GK31AEcHGYG8FcN8wKdXW3xBdXfN1He7y4msmVA+/3iVtCq1XUsS15MV95
WEcAaLNPC1zW6cY1GVWmg4rHOer8ESmpLWHr6RV6qA4LrHMqAJTl9v8AI8XammiGZAHj4ff9RSx5
RBVWo5P7uZsrFFPcFBNI4gHYBd1BQbNzOXZeOZdl33Acd8pqKi0esWQqKVN7M7FNdQTA+sGjW+5Z
2jWjIOS4XXQzLWDcVUSoaYZVmKK4itS28xsqxyR6j1lFDOuO4IveiMKrpKdm5VgMNv8Ae0LF2Aaz
EtoomwVd9wEDRqmIXbBkGx1LtKqwWmtvi3HjxMnyIzarUOaP63DhNIDDSvHKtfO5W20BhFT0TwTD
rDhW93/sDUABPoPYBzAXmARwYL+g5l1AkW7Q2avnFfWDUDWsuMNBhrVwUDFFLN7q8OJlPFyRoNv1
uo6kqmQ9mvR11EbBG7trxXxW4B54ZMcavzKtXfDomz1vPRLxJbsHaU+z7+Jdqbr5KF1yYgFharN4
qotBZVWMEur/ALMqI0eDQ9e0vkuufzNjOdZgVW7WNZv8wuUUVKYvV/ePeDZ2wkVLmLWbOz7xdONp
3F3asBWHH4/EF2KG7qBzZNuJhBpqAheLte+GHmAP7jIcA6lWjT33Kq72dwBS0JZbeI2awsqhFLAU
aZS8u43i850xKnMapwwo8eschELzxAHny+0NS6PMsqAzMgoOMTZam6uOAcQDTJxvUbDCmtQXCmFU
ly3FFADi9yyi8RiOBXe5guLfLDYsSni8H/Itqn0QsVNN1LxVNBAlsyBr0RNzfDxD7nK+18/qOBAp
SpKl2xsx/bhiky5/2L6Hl+sALsAMVyjGFGAOYjMGwDPK76x9Y+SrYKnwe8FxHaqqxNHTfcGwpLrD
i8SzY31j0hAZUeNe/tEBqcTBG/Diyu+JyCLbrLDnQUU0df2YlwsGGfSXlg76T519YhLBtwrx539I
cTtCqP1dRVVexHWOL9YQstXTnlr8w/uYh9vWbdWwEt6w9vUCfyLlr08xFliinC/7EsL2p4MbjRR6
GvPxAVirrs5/yUda8PnuUCWthVWvr8S4Xtt+txUW1kxua1vnCnH4hhd2oR+30iXYVRL3ioci7GO6
/wCnvDycM81u5ZqKWr2P4gZkjQ5/sfSGlsuTenWdXca0lB9W+vtUKFlrX1u/liOJqqt78f3csutU
mqW8/aOtmkVBq+69rP1Ei04MmBlzcLtW/frglDAWw/3rGl25barVf3rCuwyGcQxQZOyqqpSURRdD
6fMOwJ6QYBwH3qI5AW3gGYrCrnEFvgTnuEiLC/SVEgDriBF12Mv7gGvg8xsCFH+ZQKxkcXd5+Hvi
aJKsbtlu0q634LlOXlC6tYfhb81UTS1NG6s1/vxGyKLND3cRW6s4v0goQjr+1GzOqq6lVssTnvMT
g7YF7lgdOl6GEUgi2nBDdUVVpMbaZjRGnrEyvqYNob9oiiZldLo1AcVrDKeZaEKXIPMsWA1BqW4F
GVMh76gqNrlXC48RgoRKGsOv3AM6dVLW29SuRAM0ajgazBBOm6qXPLaDbuWG4NVGo2I1j+1LKyDN
zCyYz7TCjFvPUCSmDOeZtXSFqMV63++oiG0jyO3xV48eM1hvEauctVeoO53ZGDw+N/mCE7DDQFGX
tf6qZWTbAKwLyvf4DeWbhF2RlCF5xW/iBlrZfTjdcALvctOAJCwTXF5rMEhbaXSvF3eOfPcs0WMD
TeHOvXPvHQxkBsFduO/cgCADbiXPCd7+8WJSaBYNJnHvEDDnBa9SH9ReIo2VIBF4vjrn/C52MIAN
Gmr5fXoqHzipbvWb/UWQLZpqoCrAoKotw381j9QGDRyKXVBz4+sYbNF4buOIFe3v+qYlC9nJ3n+4
hmAoZx5ZVNiXnO/7EYWiDPxr9REAANDdf9hW0LwTiIrT1wRGwYj/AH96wht74fr/AHiVlLcg+YUf
A6hUFNazGa5THiIYFzAQbbhvIF9zIvqIpZo5iNHN0TTXNflLo1RWcaitSbnMUDqGAhXXMzbW5dKU
ji5QDllEtc6ySsubHmAeIZyjVLg1/k2Khrj2i1C6IFiuOQggFIrWtxrRhd4Imzi4CjcHTzEHeGDr
+qBBaVhqtGX6StFDwTA8U9jxAzxUAaDGPrKe0tVVr3XPOfWOEFASsvrABBo8l3KS1S44hAOj0/io
QFRK3uJAgHB9D7PxBb2ilOCvvHQsJ7dUZc5aHUBMhZqEaAfeCDKJrg8xICqyPWIDlgF6/wDYYvrq
9fqWVmFlSyqr0/vMZJTvl+LjG+vAKo6F1pjZ1GreP4nlgBuvXR5mBoNKj249YFBdxjnsOXDnvUdJ
RLgMy4j4a98xC2PyR0xoyw5GsFGGqD21EZnLlpeK+83eG7f8+sFKGzEQAKEdesClRRbRWcf7Kki6
ZXMwq2uyl0ZhBa3tgaF7aIG6hV2FHi/zKXeh3j7QsDlgFXnr+3K5S2i3a8xgG2+NVKEp57dsEb1R
uvDn4BguSFtmv1M/UFt5N98YJRuBlty/1SynBTtj1fWGRlthdY5+suWW0E7Dn316fem6bVUNGx16
/mJfRaynfXxFKq4aX6/aC1YTR41GcqF5o7dRbtkGIl7aUQ9ZgoG3RHICw7lq9+iWVS05GkieY+cV
OgSX6TNE4u5RCFYblraNLuOgwpx6kDl0IKi4QaRHj4iAqK1ulc4zVfWtRVoluw0wo4wXmn+4gUJX
qsSkwWFHOYBzdrL9F/EKMFKzWtRKqUcyhMGAohMFKKg7LPDGSikxj5gAS3MVGVh4iaS86JYobzC/
AvviKtKZkoZF+v8AMUDL8QKbX5J6yxUwFcOIF3D0G3zBaXCZxUaQZbV1EC5cpej4/rip1ZpQVHLb
HcRnZ1VDCEjGtZGENZ4BHEW0UqToGQSpRsbUWesFIsIJM6UI5Ltq/OJQMhbSJhj0NRSUizfutZ5M
wHitqdFNqedV1U32y0FFfdeuHxL0sW6fa/VzOahRV7Aq+uT5iV5vqXvefV+DES1VqKUoC61hN9az
BlaGqzdOarYWcGAvjZKhhYVs7o/uYhoG8iKPJv4lZlThLBK2vtUcCdsga9d253A3Qbqzb5W8tzFx
L3a3nWbl7pgBolvn++sp+s2ueFKDrJw/SZM2PFVz/svQ42OD196JTfBs0OLaObv6x2ywi+e+MdS7
UPhisxEbfIMyaAwNv91GBqot3bDMVjPV8+vpCgACUibx5gLJ8sAPpa+iINGz7n/ZdgOz4lWUP4al
ChT9zUGLHJuoG2/HMGzTon2jorVLj1lrNkJarVsFQL0VxLmXNlzkpnqUaG3EQFww0Ly5iBbYeK5g
kWmFvp/M0hjwOS4uBgxAauWOQ0wLWqjC6YOb0GrNS5AyYYCqGpgrpuvEShZLwYjFYMKUXakTFq1c
c0WsQVpeDiDBZFPhiBUBTV44/sSs6AuVe0W/G0/nr8TNQDRd8Dfd9Ndz0DgQXgD2M+IIWk3+X6fe
IAGHJnxHcAz5iy0bWVe4pAIC0pe6/EJA8LN8/iDpAcuX89R6irLzGsA3u/EW6WTVy0s7awQK1akb
r0/uInxKbLpczQUUNAQBlqyW7MGioW2S69cyygORcD7Rsg3LXfnOjBAQWDTJrPGpd/Zwd1xb6ED+
cr22tqhd2hkPLgMrzjR1MfbEaXORyY+sAAoVhnlNehj5l/J2DyYxK9w5pTGPQ9YTViJsNt/tIcGU
uq5/qmu1CfFH8Sugdb+WMrpcCXiCxVE3v+5lISBeM1NS1fN6yQKQNBj1mIXTlqpRfVFrfn/sY22b
DvDf3+kLV28EcUqxwcfMS4Jbk/v7UIKaMlZm7/MYmtQEvnLNXoVcBYV6/wDYTqWbNaIZYJvBa8V9
YiA0Cmynv7QqKxSuL3v1/tRL6pQFXWj8e3OI9aoNMTLcoUL1FbYwhzafi8/uMgwu6D4h6n4hUbay
2dyw5yirlOIuKmQt2TJbBbndRKsuX6Q7G1aCsIaW8dSwWBIPSyOb8DrP+RkAV6irLJuHESAb8mPo
wgzrYyjt8L1F1YCEbH3ibDg/NMpAtPWHcBKUwW+5+frEMkNh3NoQqPNT6RIsx8h9OZZavNSxlxiY
LdalZp9YigZZgHzLeCR8dUJ9V/MuCQTEVA/MtZMPMUNxcnjUW271C8Nysps1qvzKd0QK7mBwW3eI
V6wMXRGSjKZ+Y2vZuYQp9OcRaG7DcFzAeY4FdeAbMwMgZSXaG0fmGUKaA0lWvps9iEQ3NjgJfug/
qO60VFQpU4rq8b6lU6DYm3jBjv2l0K4VaLGz4953rxoWN2NuAp5eohzeACs1ivUyfMzijIFLvbvJ
n8S1cbpBRHet/uJ4tmuR7o1iJQjKLhQ2eD85jZEZbwH3HgOYYEqCeXrv9wE3JBY3V4g6qyKoV45w
/JFWUC6ez/sxZAXJ1CprRUqUu8tVePpM+F9PzSc7+sXd5N8f3pELbd2JVENup4D9QUFKBorNpj2j
pptc11LnYsG92ShaRcyolLXERDjg9IVOR666+uIcVx366+kyQXgqs8MDNNV8vjxEsP0eY42yVyy4
ypZJZ5MymyirKvPx7wNE5VMsV63zADZG3MAGquU96mbf8YsersWz1jaYALTIrX5iQ2XTjiNLKUz0
+sUpLtfQuAzkMdItluy9hHV+lQL+xHDVYcesuJ3C0TJ57mOCrxcRv1xFekVvvzziIVFrMpSHEFsE
EsHKcyks4XjDX2YwBnw5v/hDItBbMtucTLaXXuH+9oytB0+fTwS3G8WdsqYQv2Vfv/set8mef4+s
ZurTVcf9jFVfL8y7GaCz5/UuQL1j1U2DVP3Bxg0I+sCvxALtdBGhuYeFxC7p0KUZpxvX9zUqA0tV
vgiKw0a3jHEBAWfTslivo74M37XMaW4QQ880x80wAbI6c5gXAcIX6uonHQUaVWgz7RJJraEPDxCc
zFy9ij1/2WQlUN6wb5fSOLogBVf32hAzmuZfV67OJaLDsKaa3Ki5LkeCz5lbPPeNCY/MABMePFkd
U9gL6/6RSvBPD+3MZ7Di42UrY9sa+8pG6piVJt1Ggt1r8JeKxMtf3rCgKorf9xE0AoNF78f3cuMm
WvXFv5Jbbvdf3lzGZAANIf3P15qD0gHzazWO/wB9xC2tXT3PgxAiAGiKvBl+s7RGSqP5WJvI5FJ+
395iKNjPsPPNPiUjltev+sSjLkaqJlDc7z/ErItC7qxMf7ApN2wFY5/vSZEM1mXEtY1LugBO3TG3
z/rFtdlxxKBDJnPpMmxZVerEkF9pWIVnB7zF6cgTQdf3iMN7FZ4zLtRbuGO0UaJaPowzG1hxX4gs
qt5GcPgPmHxtCuOv2/rg6NDlGIksLy5ztPxA1W28+f2QQsiq7i3KqcRUDV+Y5rnqFFKJ4hjFQLau
r7ag986I0Yr1lUxzsJheVmxge4alibW5hiC8D4gKVpa9P5lBDnol0PaUsM4Ae0cDT1A0BR1xHK3T
vGIQ1wWVQ/qjZAt2xgXugSPIxuOXy4cwoDVp1DU4HHpCOg5xUVVXlK4iAt1jGy4Pmj3jWGbC985f
tCENpWmrRo8RF0BkxVq18+sdQXQXej67+/UcLRFDLV8Y3i9xzmykaQ8ecU/OeY1WltGVgAWe7bys
XkgvXEbcwWrYbW/tFDZBu8VCW6y8HEHZNeckqDSJTsg63DRvP9UvWhp3zWICxjYccv7iwwopAxaj
fbP+RlbaI15vn3fmYReKvNXfEFzWXeYoYPDqABSeRbIgU0FdPzDWEXOCCapV75hCtm8N6lAoxvvW
YCy+lHVyiAbhl5cfn6RKVduvOWK1EsMGPMAleX1lqCN8WTNo5v0mCrK64iqlcxUq8kaFPzF7SzTT
0XAIst9xOQM/39xGvHN5gTA6IVW8xTFZcxN+WGaETmcMGDVsvESphncvS0rJOaf+QVo0ZamgDaYM
KEvH1myXbU0hMWGNQbKnKsXBJbWlHh39IvDlp/v3hOG97y/n6Q6IeYhu6M9ZgrDUKeKbce1xFrGa
XTya8EB3FYlMMYunRs39oV2lwSs3TCLBTZ9f2wzkpTz6/uJarD4lPJaF6FjucpC8kbIVo/2Du4Tq
Ghow0OCud+kbSFRO30v7ysTgLlRWV3BaDaOqx7xkbdKfSIRRNgyQ6cVK9u5aOGmb01yesrIlQulM
d/X7R424mD0P7zBXtmy+cn4js7dJfBzxCGEPCn5h4qhaw9j8yx9gNtrr3g4gW2mjuGmiXjHNZhRF
NmW3JZR/HWpSCasXHA/qWC4HnHJ+ZjORvYbtuILSqvZ4+IKsgMXmi/r/AJDgg6B6uftiFEdgXcVh
rCU+cbgaAnmU6qsFessAcmQisSzLWaqBL0Dij/ksUsu0tGTXpmoBgBQFcU02GzXzxLnYqlu71/e3
gjPUWCIgX/2/aEtFMeBu35YnU4XZdd+P9hU3XArN4/7LY1woVVbL9vxB9FdADp+fzFQ8JZkuth9j
2liF4Xbu3+94rnlcur0V9CWKoMiz4/cNsMDI47hZOaNRDHCGY+LPVRLXCdx4KOFEQFBRd5yPiMg7
XHiYM1/bm1vNg44MsB6s3WIoXDK2ZoDzBGko3dek0zf1GH1ZZpaD9vtcPRRBnOgH6TZdgrUsru47
rmMrbZyHv+YhnLUwU3bhjhRqCIP3OYKYPMVp68TNxxiqSFthxm43ccOqjDakz9otZzmJsPSG6m2q
4mNs1vHEAKUqmPkmYSvSKC74lSNEtsW+cwQqGIocv7iAJbrXmYUAt7jsrqwXjP8AVHS6Jf0m5Hh3
/WwssMc1xmCIr6uJVJur1uHDU4hgpOXulrrXBWUxf93Cg1mzQe37+SEHQDZKvb3f+dyqvDG3FyvA
HOgxuFcFiwxlr+r1zDTGBu7Vty3fJrHlcSxXK0aDx9JaAdFi8mz94igRxnZr9RYrU6y1GySZexoG
VIpEds5nJW6uYFkGsy+0prPWV4AgJsQRD1/l+0YACrjr5ihLIYHbKYqL4xUdq1Sze3+ZowLxWioU
gL7f1y8wLUXvHUXXQVtc3DWBZkvnxECLfPEADK24lUwektypeaz/AGYFsuxqo1ZgXEqDqaFL4qJk
K88RNmSqejAoKpcjf+QYCffmLBINWyqcjmIDydzGo3C7UMcGLuNVCqOfWJY3l3RUpuNzomHA1jnl
/wDBxMNyqyG31guxLmgiwLw1TmCUXRKqZqnZVxqt+UYqFq83xDYI915/iCyTERNboObhZJpyZRxZ
7ssBUSFZu2/OR7YiNgCs6xet64RhQgxTi7Kv7R63I/bf9iPwohHgT58xIuNjh719fvElykzTkliR
YBriPiDjFy2B0wpqH3adef8An1gwUaQzt496m7wBdXxb14mLoX5/zUNYFGza/P8AMz96AgrjNx3F
19iIRWVdJiAaj1T+4dugWYe/tub+KogyrLx6faZZ7X0fGvnUYizHcMWb+35Y+ZRgU59P0+Zb1U1W
GFUeJE/Wt+YqLXFDUUuq2rNa69IsaUDRCagLXrv/AGCAOTrw/uUUFtTW2v8AIwEVw59n+SwI4G2v
SpuA8sev6hlEtGt5/T7RFYHeSWDRWoWWJh4lKFu1S1FsyZeYlhrXP4hgaF5pdEqFM3Y/XfrKMCLV
Rm86rOivviV2KK2pTxXWv+mILLh2XT2cfT4vIRoYlyEMdW+YwAbDFdD9M/aVNtrRYY4v4qo4xQKM
+pnz+pbNmDThu1v4Pj2SwqggjiuphWwax4CWhYepUGo3Bwq2BiFb3rLAjamItN0HmIUW+i5gUBYC
suKrMaq3K4xl1RHBVn0zBwADB/f2IdwHJkthiyaslqyePWVQr5gqBV63AgAzlPj/ACJxLlZ/ev0i
iGbYbyGPpEoOCeN2j9w2bRULWjGf7qWJcBnecf7LFoucNRui8YjuKg4fxLi2XVTAXfhlG4YPtChR
S8cz4godZI0DYGZYA7YH0JtfJ/MsAWi7YbDwj9ot7jaxVZ3EmJRq4W0CV+kAt545hDF3XpNC1x4i
VXtz3KcHuXcfMHMogjTTzAcg8uY0aFmAMRl+skPalFO2dfL4+kQBRGkGqrvx3Abc0gL2DWd03K4r
RbA2d9VcW7U6KTeQovk459pThkx0nGXor6RyQFFVzgI8UrPPUVtqhw2ZlSVtrAsvCqeI8AI75hZ7
fBW4Bc25szCA3zluB4oNVUKy+ToeDc5gymuau6v2gCKBstW/3H4q3fRAj2avO5l2A3LSotcszqNh
BCm+748+IRqur1vzFpp7fz3HrMHgYiIO/WCadVrMXKm659KixA1/bhYUC17zhSvYwMp8JSoY3x4i
wnd4IVHtWDIAYWQt2ZZWcWziorNvOoijtLZito9txFJf+y5kSg+MRKE5uLOTUd5K+ssyurOoiV2I
cQMQCdpoqVsCcmqmQMuumN/WLSAcnGoLmggiFmqluXBY5PpLLB5ogXmswAyuKLOnE1GVXOXF/eYX
wL4pxj8EvsqEtew68B5hBtBRlowC/wBvWEbhAR7YH9wwqfm5p/yLcqXTSDmCTwUWqp2+34g0lRll
3VfiNJrxcSzVLwWGfMXUF0JRYUejQMB3CN42gJ8ww261BYau+d6j21kkuyn/AD+2TsOV84/seYwN
5RqQd71B9G1IePbU4lCGQ7MZW/EF2XYGw4caP3AibJGV9T1lHV7HfqfxGiSgWt+a+upwdTQbWkDI
DYKtVfmjzMLmzRyd5a5hSgs3mvr/AFwq4EUu5Y6C1ResSNWH6/8AIACNg1by/wBUsFt2zndH7lXs
hQ9aUxXpG4LK1j1qVm10veUoQINB0OPvEFCuHo/b9xselXcvBgCmuP7MYKGraL3MfI1/sbuGiZsD
OP72lqmo0rVbfjn5lbZJlnwD9O5TMU2H59YBFOWh65Pp9JgiNgHN1TPupcGXBz4dPv8A93HqKrZy
csVRSgwHn+I6YIwW5DmXA2svx969o5JosDAmf39ZdAXVL83f5jKNhtfWcC7rmEtGzcEUtohRRZWH
cttDF69YaexqOwVGMkeNEXHSA2jaiKz6QIMnFnXcZBc+YuQeJi05bzfvNzA1xESzpiJgMXcs4xj0
jq5qzghalRNB/eWXIDx3rmVh5qkL9WVh8nPrGr8RRRQqD8zS4OHDXcpywwuqIXzAE9Q/vmo1oWXi
AXLyxzRbgiUOL+IslDjFwC1c3qAuwt3EIB0DcPWDGhMS1COeJd+bCB3eIHKbN/uHhjdPR8PMR7jh
lSA0uvHcaSlAKxNALL3KFnLijEyqqK+JlTFm3xUQ2l6RHXHNsfG+PMSjcAelj/e0xrGlBIqBxxwW
9xDRiqoZxZ+L43LOKVDZeXnv1+0WIFxfxbMw9T4jik0NOKlU2DdLf0nlLyVZuu4uOfy4LDm7miVB
LrJymcQznPiNbWkNecS0u8pu714w5jHOFI2Gk60xcgFG7GavG8VX3wRuh0HYC/rfxKCLRxz/AJDM
FHkxCxbKC84iHfDmhzUEWSBe/rCCzXiml4lKipbPVDSzb6F/vzNEVV01hP7E2ehMvMpM5Z0XMNI3
R3UFZoiEa9cQaQ31G6LRGsJRx1AXIXy8wlgXencqtN9S43JWombMkTMRPeoFmAXSs9QD1ZlViAY4
U8QS2L6i86auHbqAlXZmOWNgPpBcF1nZBlQiVcIFCessSuO2OrmLIbmCxo6uKBk0mY8YrccZgINv
X1mRgzfGM8+DjuZx3tTlFA+DMbICg0ZcZ+9f1TcGdXyCJYcK/WCkCG6jwQBh/MfmJP5S2r3MFW45
qHplqNXk8CB9Il130vP9ctHlb9ZawmIvh3HobQ7NZi4AM3hjq1kp2hIHIq+LrEpEagqC6v2YjHNF
qXl47uiYecpb28pjvWftDEBXQA637erCcHtRwUdzY9yBoo+0E6Frwlofb58THhiXnxrxEWCXS8D6
ziYAp7OoLUNhIZCNLFd5/MRAgL14/wAIWCxtfrmWVi6rzp/cvYZXZsOaqIQorrxC4TLQP95hmM4q
NFRAph+1yygymMDLBiyuQ4/Sa+cmg1/sqrZzjCZgWMlMJ1V/uUEHK4pz7fWAKVDmsuWaACIZK/yB
yxnbHX9+5jSsLRayUL8JEW6QcU/eAo27xZAyMbK1NkAQOLtaX+qbyVto7xy5g5FLwd5IstilJCyz
QZYpfG5WENbWtRWg0GMMIL27uUmBMNxLwRfM0UYy1uObGaWynSDlMmVxENLBbXHEGVl6uJuzLK77
4h64ZDwa+IKsGUWowMe3+TCl6Y8Jv7TMWl6PDZ+4JZY0ziI3URbdsSgLRUsqAuvoge78wtTqF0Z8
TSMeuJtMX4l3NuXmE8FM9ZjMbwAuUESI3cC1eqX6QwhbCzGVcTNbcR19t/EKNi1yRTAu5YAaejUy
EP0IgDGCxjkBFZauoAy8aqJHQujqJVQW9QWK1im2afzA2askM3/PaKCxpDh5dZyTOjRzXXh7v1gX
TijQeOJSEW3edvEQYN9EArGldefxAhDWGU9sn0nPbuK73XjqpazV0QAYc6qKynMG4q+66gwkBqNZ
9JzxpkSlmDNYOHz1hutKMhlAuafaoFEFqocgMcrTedecx1GrYer58APB8ZiwXwwVGTjPpGovI9MW
m+WJknx5qY4NcZR7gGFNLAFhTF1C0LThLYPmKDMHXDNK7dwx4v1+syUccjEQtWRRyUxsoD0zL0gX
lvExA7JgyMlzItEgAmsauAt2BqI3YStFZmOzN5gOVaMniOuDu5k+SBavc2rcO2fpGojm6g9pz8/O
oFfcaOCEUOSkpiWqFpzBjJRWbTuGhJmYALOWpogYuahpt4ZbmOuOJvnmzFzdjxd047JhKFH+xkLl
+8CmQDYtx38x1LUoNYbuGrTZxnv5Yhram0PCLf8AM8fWi7zjPz/bl6hofjxBAtCV3yNzJm4s1RX4
lNAJuVNKecSoDbfCIi1ikVou7hz1MTHfEozehrNTUW6CesohKSqJ1HoMhoa8QQfsjvHjc9mGkJp2
i9F5P8hF03HQy/gx6QBFwrKFYVnF517xJYdWfW8fL8y5rDqyuqlqytOgscdP4YJeqlPf+f8AJZ2g
sqpjg+qRBxDNmf7cBdTDg+Y74K4t8wAF5DEBkU7K8wl4jHddQsKtgHelbuvf6QpRUpr1P+xaCLux
w7uohVI2vRhYLUqlXsWPxfvACgkWw1ogW1xAcmpZOpW6Apz8vzKAkChbL5ja1GNPb9MxNEqWaXz/
ANgAMKwvMuqxNG+tewMyVgxrqCcwW6L/AMhjlFXS06/2XlbOBxriGKtLQbuNcEwJeeYCm0olKwHX
x3zBkYA2dKRm5G9bq39RoYoIhR2Na8xG1gzChgvi2K0b5SALou7wzAOT0gXQ7qzGfMoR49H/AGIr
xY44P64iN7aLdTRgtn9xS8g6jdBnHEKU7b/vmNgO78QLco2KjMqU4luEYmhjMZGbEb6tPxAYzJdf
SXUGDLAhwPJKaCJ5NTUwwZ4VnFSjIC4hyU9pQ5LYAoXXrDDCKwYd+kB4GJX0VzKKPeIW0WYDxlmY
g4h3u8x1woeCU+UbONxM3oiN6EOUE0y6r4vUDYMyZQfWK42iiuIgRZFW/Mt9SMVEz9o4F2ynDRea
3UKgqIwaKSmZFbQFJbgSvaWKDqwGd175jzQ3Z2Vn3+npEENtqqPX+uHwC1Ss29x8sa2v7e0DUEbM
XP3mCy1tMx62MA5gMtKq5d0wB29oWpO0swRaZaExorPz8SoFaKW0bwTtpuvWW6I6gBfeMjiq8ASn
rS2lFs7eDVbfEqbCxKs5AG8emoPdZBpnTG84fLGZwWjBQZHC1LzZBgm2+IwQo9anowCs2WTLTFaf
lb6TCdFu7sgV2DPgjwtdtEFRVdlX8Qk/YxqDeAIETPgpGgFEuqvME7HXMbYqVnHcVxbRSc5lqBOV
tA1fPO5ZbDTZmYqV28YiQrF3UAGgHxANtjWIHbD0RIjDZACwO7lIsVUzZY420MFtC3AAtY6MxIZp
6mBa+MxYVFRwPtHqOhW3P9UDxPbQZrxUqnNRnj+ZgKX0qWUe1znrv5iQp5Rvk8S7gqsHiv8AfmJt
i3j6RrJVuiU7KMF7/qv2gDKGwrnr6S7yW7usRgAIeQul/uuIZVuzBXKYW2S8LdC5r4+ZWNiOEbxX
7i8IG6C6flUuXmXnNwo0VKEUAPLcApQOLlgDVDs/rYkEzycyxkXArv8As/EJWBF6ArPW/eb8WR7D
OKMMl8MaYararDa/WVIbdaQoZ+xBUzFC7OmIpjXMrzEwUhpBrxEsxzA9cJ7sVCqrIC37ywbZxloM
V135llHSKW3XDWTEz9WVdGCtY6ju2YTSfEYtcmfylwtSAzff6nCVlU0VAFBh39CG0OArGqr5lEUp
Ojb98kX9joq4+kKohcNmaWVyEJ+ph1gQrLRz878xi4Al82fmWjipm9WxFJkGsWvB94jEFBpKY4P7
xFsohmX9p6fHMdmoZa5tgabnIdebzKtgM1xzr7QIbZTrRj9ygWIWrn+MrhC2B3/AiVGs3dXiFhyH
i4qTZClze/1fvFdCqsjDVYfDdf262rhbc1XrzUXds2+cr+Ze3ODrF/1zJC0Npc35xxEIaGdwUcmU
4Eab9WZa5CymWl1jDf8AyGa6M4vFy1rOyz9xb5zyiQqlvBcWizLncLxLhVuCFhawFXGY6o1BreHi
mIrpyFt4gJXvKjbeU+0PzFk3g+D+9pdDI5l2bph1GE3i9wVzHIQHBmUSlu9xYMth1FQQAPEsDQHE
2D7y2xaDOc29RIobeYKDISt+n6Yk0k0iCEHsLf3luAN6iI5xmNrah5YTo7NXBSh5cS0arTqCbAL5
lOgFb7PMJFFpi3n/AJcZuitN2kMs8CKZl8JjgzXmcmHkYYxEDDeevxMwFgZeAH4z58QTZIANV0+F
1L0BoI0pzivTmLYwVK1accY9/oRZMcpNDrx3xqvSOKUKZvfsrHxAXcZjCX7/ANqW83YCUjz8xIi4
oWQa2xoFGrbuAAHIYmhSnJfOUPr+IFgaPeW66M1048kVaIqtWu+d1x6SwkuRis0NlcvsEsNKbgoy
vZV/zEKTGMvSsSkW83vmGT13i/PviCxwUHMHPGdxit57MQwUsNZqB3BXe5SYAHNR9sBgR/YiMV8l
lQuwhgu8kDMteCFlz4Y2aHcEK7p1R556jVbx6QAaoQtqVk5NeOIwayDXbfPRKIqhN9QVITIqtkDs
5fMRZVlsqUOWphoGeIacB5hRpnERRQB945Je5m0quZgxRfQP3KLVbDKvXZGUXSMfBFbpsj9mXEQ4
H5IQHsGYSc8wICx/4S8CxQsNsQOwNaJTgc6FSircxDBVsKKnAK1W4ODNMNa+8a8VV3rz/kACJXOd
Gf8AfSouyK7xaNa4t+8I20IWHn7x+pxaby5YGBCM5tCL6oUM2zIfWW7OKsy/2ohxPsRyKC3LhbDi
WVyMlWSuELVMUHgfPrGsUUzSXav2++5wpMFsXUPC/D9yxUCHTUBKyM5dtfQ/MrcFVbTj7ZZeEJsd
EtMV6fWJ0HSH2WnivWolCtxdcd9SxKV2bIUAuQjXPEuBl2lYa/7EMjKXjiUIrdoa9qw8n9R13oaG
Kf7mZ66tbNpMGKNK1Vd+8bIKo31k/GZUJZnXrLWLUw2Vy/hIDKktBdO/xctHQx5mRQIXXi6+kuTM
iyO9Y+8No02lwa/PxMIK6i854+T/AGIOgW3HX4f7EyMRtLE2ee94joqbUZrwxiCtBMb/AIkZhh7F
4/PtCjUqs5cZ+3+RtF8hwKH3iVRKb+X5lTSq5rqVYMbgbtILOsufxDl709huvTL+VhtDSm73/eke
rLHDqE9UPvFBt7ALzEpMIqgxSt/3pBtsW6zCKx94Ik5OL1AFgioNpWHzKiuti+5YCxUW3hMFXHPU
EhRbMZAr31Fa0QmHjHcvArEriqdS45cZvv8AqgDgrW4mO8jPwRaNh4iq1tjZDjTvLKApW4KUa1EG
cEQtRRjm5YIFhbbUaafiBCtNe8AAckHGmiBb6QbYswVKbz+48UmVx1Ghd0QWKHNOcxDh1KQl3EHH
cFVbi62z7Rjsc8wwood8ShSawXG0b2x37TABC8WisWYzQQDXBSoqGRc/3tKBCpXDqpUKtLbSxq97
avfiNVw3YYsD/fpEpbYAgNkt5qOikknJEG9dlzKyeWnsY6dwQ0o9Jj7qoLS+b5g4qDS2HpjP+8QP
NTVGg+cQcESqyzEPLZocesHKnBUXoFVBV5MW4JVG1obTWaL6dt/FRVkBgA5PbfMYnW8hoVVK816f
bPRCtrcWlPi6VuzBm5h8JVzegLnGVdPe4gWAllbNdm3fxEUwWLajXLvx6kpcaMalauz6QEhDGGri
0Db2ijSvxLLRy7nvC8xKy7diRK02Bry+Y2WcJHK3T3BEAXW7jSozNt4loTdXi4SiHWJY3wQ0KQ7i
IQhqy9kLCAqqPEKJCtjKtGEvcpmnPMo0NJu5d+Z8RoDymcRcNBDt3L2tgDGrtLdmHxBwUM2J/wBh
lqx8xxUFzT3CuAaKonb+bippsA8cweGY0WKNED4YwMGArL+/8ncWV+rGKq13BQrfgCUTgI+8JdnY
V+IeHCAV541x9vtDPQohLWXfzcQ4KZNUO/mC2/lWN8eMSuCpv3lwVyW4W/vMS9J9UIsvWa5r6wdk
GjWeYlL2UuoWqUV5HpHYKwlwDQeHPiUGCAbSzbuvZKN+nGfU8wCNwTmnpEJdzhc9zGil5GOdV7Pv
FWSTFJfecVzNIAvArle1bghI4WMdvsy7QjCynfrN5uIUxnzZBwL+HUqYqscOseS5a2Fa+eBrnBZB
hqaMmePeCE0YFuAHSaoD8kG0BplbuBlTQgfmClYqp/I+YGqu8ucNeIATuH1qXoLA83V/qGa6o65A
/f0nS5dmq/Qvuxs7LNqv8ICHIlu39cKABahy1dfMQFgRHPHETB0KHRn7BLLQLWE5r/ZaKwJkRay/
X9PmEF3XCVv3vPMS+AwJhi86/iJZtMBDT8vjcIQwgFKh0ha+wUNgb/f8SzEIk+6V8MAWjo/MYxVe
cP2+I9VaBegez3uveEqSUieMVV4cH/cYFUFMFdNcZKfiWAF038wyX1pglHCsqdxXhljWomgtHFw4
K84hwHJ8/wB4mQ8ig3XmDkb/ACjo2sMFMq6HkjVtzDdQFXGmaCNpfswpDTuWauFu1wQyZrocyrIO
SOi25jw0ZyJfmZAR5hSjnEUZvpLMDMFtWxhZSmD5IKtssi1plvDB1zR3E3YEo7XEEwF7b3BXuu1R
1C4KoHCmNBpVM9XHNTBm7SKHQ8EbLWmi5q7M18RdK94OBdS4jIMVRuljolyi00+IlSi+rggNb85G
Cgpcq/vEoW2MBSZbp1CUIVV67mINqirF21DdNi8mLqrfPvru1iRVtlQXOfq1ZeIFkFhaPaw4Q52Q
A4GojkpoPV/2IUKRbX23hzjGff3loGLzXOB3iM2Uq0m0KcXeca9oS2rYo28/9l9SBf4MD/VMhkLt
qq8RQEBq1Q95hMSeboPJr8wHSO11r0PpMXMjdQX1L4rEBQAdPS8GMrWMnEv26qyFjBeG7HprzaLm
MUUZcndYO4RsWl2FXbtMPF8w4UTkaFC1TnPJ3FhOxky/32gYOO31hM9XMRAauEKgPEaMiHcSyy1O
P1KsBrV99/aAyAl49I13AJm426pZM5tyxasA85zLKruKxYAKTD6wM2wzq4ODBRVeJjJSqg3WH2jD
ZVm4KabpDSaF8kBT5jPAdQIFjpa5suWbXDMDOzUKBdUa6msmabi5L5jTVPH/AIr1JhqzUqrLuncK
qqZa0UV+sA1LRMnBn81PIvj05/EyJl+0aCwq/TKfiLpazjkilMJVJmwz1PUOZkAYfMJGqrMRq2nk
nn6MPKegyyraKr1vupZ26ziGvGv8lSYHIwZ7imgsMP7nfAxeT2h6lZMvKJhRAakGgun9eYwduYzX
msNQcooGwr5lLIolL+0FETTP1hzlMYOa8H68xZES6uAwDpdiy9kG6W4Dow3VW1/fEdEAs75eiBy8
L0vJjqXFU20d32/SUBcJhLH01CSzQuq1YXj9fmUyjQhvEFX1mWaf2pV6kA0Xq01cMOVANPX8y7A6
z0f38TCo3bbMDf2lpTRFKgnOv76wzRgyMr0LqzvrMNgpgce0fAoHJzuvoS+3tu85H+9YA0LHNFt1
HgV0lK5x/sIB4U7eZcitFxrV/wB6x0tqCZ9v+QBeRDN+YKfEHmh+EF7GXoqs/eIosXFPf29OJjZ8
Ll0ch3Zf+x76Kh49o7ptYlCZb8wEFFQGqCn3YoDR5eKyygjBh8MzGPPcFCl238oNcIs0fY1X1O8x
GFGVOLFT5XzHQEvQxWaKWBBEE5OI2mVvJbAiudGYQClhmiBzu0ryxZqoZHj++IEFG7KUKfvAZulc
GvaCnVpEeJeAPN9yqzqWOl9xAekod+YtqwB9YBqi8TaaO/vFLIEUuuB5iu13wfEsCCnNQVsNMoLc
JseJaubXqNMTfJUUbsvld3G1rFsY4GESqbmthzEaOJVrkJtXHcoMjb4ihUC1a1Boy7lJq6rmYHTf
Matd8QwNlU5mAXr4lq3XJnK22jnx7xWzFWjbG6q2SJgtrZW4bqq7LyfT1GKqhClHqhIAXNQ1yMXK
GQRumBSiG7CPYS5aiCyXmBBcBm8niXABCKrl36Lk+k0VWIlLwxmugeNcRmUXg5tM34H65vczQ5kF
wtRLW07li9jG0Woc3Xdecx6CIkJsz96z6VE59cqDi69UveSAkMJRaz3601Bg4g9iWj791qJiBdgx
n0hFR7XtIgxI4zgzE4oypij2jPBUyq8DJ/fWW2yu3yw3fcDGwTKLasvN+eb5NqkiBmK4LbMBXHhH
xXWRxgLb4LRveUObb/trB+ofo364uAJme14b6MZU4/MzjWpQwvj+4iKW8uibwo4JSLSEqwlBzDeW
e4KoQrPmALMx2V7wBRRNIYcbJnateMxtzuWaLd49JylB188zLdHTA4K3W99yiBPXphBtpWKIsIWm
olwfRLgbGnH9iHCwa1xonNTrUGhit5uD6AlOxz1Fo7wajqg7S7jd1sqHO+KiWU8S9DHmM4cc9zBH
KiN8ZiKIIKm9fpHw+scPSXVU5igcBR6fzFRAIRTnK39fpFDKyiElvJ194mA5xHoaAYDiv9iFNBTF
Y/r/AMgwi1WOTZGTG1obIuGq1nR4fmYq+tyLrM5lEpY+PLLC+rDJXqYdOyIBVwjD7mGXNipfbtbx
/DFezNFOR4d9/MRt1uC5vYhTi6ye6qgeqIDgAqgjhaAKexv0gg7UZM16ymEsOj3mldD0NxzxBhXJ
vz/ZblSVANUNa/yZu7LXav8AfeNu2iHOc1+YDFLRZ/PiGRQvViqX/swJUumRK8jFK6t7ziMLz8Xf
kP1j9sDak2M+eZQyHtYAKgo7H9cbFjM5WU59JlHBY0qnr5uEtpwDe5QCgq/TqMMbAM3oYphlrS4l
CmnuX/zEuGuL0I/glmmlC8U19qmsCB9I/b8ShUlW+dV81R6wpCOn5v7sscXJV7zK/EbK6Yr6R2Nt
tncaLEURPuP0l2aLTGhp59YooCKVijBcxl2aXdBWHOmACpkpz8xK3scwhy3V48zV1sreQz+QhVli
IeQ3jRv2SHYOV0kbUQdXLKXrriLNDitSwuBe+JgtL7Xz1NLMGsRADGcRCm6ZvJ9YgcLHL1uOBg3v
wxKlLbZekpZYxG/xUSzOHGH7xRNw4LHJA3CrwGFxQ3pnUWlC90updRa+jULK+oguU14SCBoeYDBi
rpGCrRa81HaUxpgBo+d+pbk8M1LboDzccrsjI7bi8D4JgprcLMhXNShdquam47+kol1bd63NWZfC
NVkgF3HELeYBWFtg0W0W+/8AkTb0j+KezEYs85hkTuWiGRlpn+foxHgZGlqbPf7y0JE5S6QyFOeM
45th3I1nbVF/qNRxpjv1nCHmnfP5isC0LUijGDFpnNEHEClIZc+fErViBc4C6o8Gr6JgxoCdWwqr
WFV8te6tzNoGKqjHGtuccZjOyGyzkV9ePSBbQaZHN0Guddbjag3VELOr5azXsSwPhVymnvHxjMdc
wwAtu/t9YpRtWKcHzBFGiVlaLV+8zBgVw4v7Q7pAV3br19Yu3ILsyDWC+YqC2fcOtVR97lk3BK8C
IG+P6o5lcRvk3lHWvGe8SwaIqYFQEwVpLrjxCpHurqChyO/NU/JGUmhwNbzmEQxj6Q2wGdVGnMrv
UzNrrSDMLtRzXMNugZp+8MgNBaf3rK3SnIu5TBWqHBhq8QCYGzbccBRk+IKPJ5mZAplBHYbNcw2G
76Kg0KvNwBDOHFmKPvDCFWX4KgUcQgU2faVwe5YCDWI2ApFcWwUHWIti51HluswPRzEWyUFDMmGB
Qty5lQBjj0mwXmXV+Y6PvOUsEchdS7dSgfSOdvMqPlyGEWJEoD+8SuDIul4KuAmOFucvp0XLaZTF
e1/iH6QZ5EzoKsreuoliAwin1lqRKKRqo9enByespELyqjXUEk8oBm2VG1U9PxfzKJPU1K6IG/HE
NKUpad21i8eblTd2AbA1mvf6RkkCxI0nGSFfMueOKrGr9P8ANXAEChCjr/lfEACt6of3UF9KXSzx
+5nFuWrl1p37sSRULTD4c3f2ghSsfB3jXpGs2DVUlLw/3tLdxZZbd/u5ZlV9VFvHj5m3FOTIPXrq
N8TsArPn916yncbtyPR4jy4DbRxRbgrx/tNqxlFZfH/fkOgwrl4xk+0AwbcLLr6ke5BBaaBFWd+/
1+8UWQwG6trffUyuMLWx+3H8w1CK0Ac5/wAMVh0FCvBR8Y8QzKQC3OH7D6xbNb1ArL7+ZtEAw9K7
6xctYKOnim8w4Bd0SMsaN14ZZhknjN/oJU9XQ4zy+LlQAWovqs+l4+JqeSyn3jRAz9IPAGVvwblC
usLV6/mOuApSv6cNgeMzCkAvlEePY+SCix/CWl1mNyjLQFbgDQ55dMugHkqnNX18wtTLnJuWFoXu
r8wLZtfFfWHlnq8SgYDy+/8AkqDOVTR6wG2jUAVNwa7+kXEXOIo4Z7uWBa12RV5GO5ZW8ze6jqIE
RrPN6i4QoIe0Wzi5gobl5ZVNEAJzenUZyAfgIGKKcsRAjnhijSsHctqsupVtr4HmLKg3SbaliiW4
yPmco9BBFRrMYqvOJQ2F7RFyDNBFO2LHIMMylo2XNxQHXzFtUUSscqOeopZx1DKbmDMpEunPmB6Q
qcYr+x5x7tM5NZGJAHUC1QnfcNxJSWL5K8Y11D2G7AKvGqmR2TU5yfnEtMClGBvPvr6xAVMA+ysV
/esqAqCtrIcfDm+PECIW2yvChjfj0emAaGFGrLfv9pRrV5NDmvpf5iGBqIXit6N5/tLWLOwdb37S
uCi8ClVW4FkPDUrRFtrJglfDk4SvSJYUBEKwiqItsDY3re7zid5Gv1Tbnx6yoEFboDKjnZ/kUAFG
KgqwfDv17iRI6CYFTV6tv/cxgksgSJumtrn5Q+VUbHIBKrVntK1qAVarN5+rUu7KvNXeYNDTGriN
Eqwo5RqrZjZFQdV/VBbUvgHEqLmzVETmWJZjF4i2t7Mef5jqdHX3mEkGsV6QAG8NVm2OXp3cBRsp
ee5k52HDCSNbh9AyLNxAmw23LkhN52p9tw1jmIS3luUBtZw9zOtb1M3SeYtBUuXTaVAI/VDAUNlV
ELyRbQ53GtsNmLYlb4mdQLLGDcxiWTGia3mMJuBRrAWx2kCM5HvFKlVNj7arzLgFhxp3n6wiXRwz
mj294zFnALVh+fvNS9HS8mL/AK5emEpfVf2PSOAKulw7gYPQrzf6l/QGr5i3F10t/bjAw5mbFhLa
YNG7kFOPMym6MUc+X+uV76tb1iFgNNF1LwNOVYlVK2c/pHBdlg0vcqpBfD0Y7o9cuMtngIq2Vo3R
6pBAugV0LCt65YGy4bea51cs9bVOT/JYDTYA+LxEUrnINhjVcd65mgJtSue6/wAiyFKW7LeuK4jY
opyHPiIvxQpbovP4PfNSy6EpgCwP+f5BRKsBSlkDPv8A1QEFa0cX6bzLMyw75779f3H7sCp2H8fi
W3k2Q0lVe4AUJWYy8Me0YExZfZ70xDUdYzr9j+ZSIviNNfVj0inZ8n2dyxCwzVUnfeiEoO4q9kjI
QqzWLw/EVTIuw4zR9iG5C6tqoBTV20VQVf5iDSGiP0rcNVlWspWu4OI2W1u6+ZQSkYWqdPfjyQMV
2quJS8FCl2a9/dhYo11cSdVUt8fx547hRMP2Aob1ziI3Nl1KEmC8mzzKNKec1AfqDEGkLs2mfrMi
KYukye8y3dNV8wsDNq7zDiMZ/wAQYyF8CNRqp6HmVljCz5lkoQYBxKd0194WaMawMXi5gtTJxBQK
Bd5gCyVTMI3F2yB9Z0OK5iQq1gVFsqjdwM0HA059I2Xs/SXSx7RqVz/k0o60SkE3j6f+LUpmEQy6
8RNU/LC8BXmpaqzLJsq5ZdGZXdYqNi7TGCI0NjyPcbQGoVEZrOOIWhXXcFFeIVGvpLns4tp9YBQN
lpQ1Rsaz+Y5IZcA3twhrWpVS0CMlA05pvnO/WIkjtW03tpx68MaGaNnWY4A2Vot57guQVnGO/fib
cxSoNZp8Yr5mdvt7KU0U3oa8QSxFiLUd3Vvnrn1m9N7hd4p/DKYqlng1R9vbogN23Yt5/VQs61dp
cPzLmZGoE2L+YaUfJPzFAAWFNmPrr/IqinasS3XtefSIUaZU8XSPPH1hHWVBnjFLrf1mHd+CijdY
2nvr5OI2AVqrLaf94jCxV5QBcJyO9+d2xdrLBWsgqA03Z9/aMUTB3l3SjyM36twhXAClx/Wo8jBn
LxqMU1ZVHETalGLl2hbTqIGueOYYRK09tSmQVzgiLDsuv73lopQKG9eYQzbx+5BTaFOQOJdqdRAK
DzEoRB2R5sSqYLUq6mm76gHHqC4bhukz3v6xgFLL5JaZANHX7lAAG46u4vxaljtjUveUlFtzL6bl
TEGzzEzLSqar5xKMPpBxqabmDiu4EwMxecSmgq6gAg1VesyztGUu14hpgQt2Rrg2LM/2IGxQ6oQu
PSkHABaf2IOiBVneOIu7vF3m7lNRtkGIZWb4rErxa8wzSgFLydcy/SvnOyg5v9wI4Qm3DFPsTIhW
2xKp8kYjhdEr+3Xn98SvKnOBy+kG+evA4zLlgWXKhB9vvUR7B5dDF/N/WGkFAEoL947oaqyvOXKT
UHkLc+SvEKuUVKPHRFwAYbSn+7lyEs5rj9RFkLlnBWy2be/BGvRHD3/s/eJGW3hyv/aiSIdmriCm
JxasXf2INAKFFTzh86MTkRzbYGTKe0qsLIuj+Z/2PGqhkQsxjkfqQLfBKGm/jnx9IjKtqcPtnH9c
zopjQPnOsyiWYETjT64PZZdBbEc0Iv8AUudgWqaoziKNQkBOMuO7lKH1OW1x3R95QKjAoqoFYOlP
DB0jGQXrRGAbAjTOnXzvuWrNKc5rLn6wWWgLGai/4wukzivOBklVqO3BAKG13fn/AGNbADgIvp2e
gt69CVkEM2ZuZTTjLLyaorPzEq051NaqBMCldGJblTrnBv8AyK7Lo4g2tVvUMiLa0HiLXVhdc/mL
SXZxCcIxcNl31KAFBI0tBgj3bChuvmN3GmCUviHAOF6lBojgoDZaQItBCYrX5SDWTbF7imKzn8wM
Gjt+37lAJky+8pmOcSjMsTFcfMS1aNYqBvCGZWsWELtS6ioDLvEuEGjmGwUYiFlpvOI1OqK1KGuN
eZdLDJtqpRbF8F3iAVR4l1aKekXF32zHuhtOOpUXWa5YUVlPJEUtsDk5lCZOjinmFpMo1jrtzn4j
VAKmW8tqlrwB7XF4EvZfrDEFVoNMqTRK1qvbwSqW+zOsGWjTo1E8w8Dr/eO5cc77Pf8Ax/EzMaLA
fNedY3oiiipi9qhSndh3HavHKSwpt6E2sr2S9kNpQCIvUusoLHRXvjNsyrQ2LQVluunjn0mVyoAV
ppxnw1NjBB2G8mwVYFUlAVxbVteYoo5hhT8OYrfIIt5entK9BVIKPefX+opWAKsY5Gj6fiCQiGAw
FwMzN7+IUJgjLkVh49NxchRsfeLSksN0zKNjSRCtiVUHQGDC5v8Arm/A4jzrFOLzHJYcq5JSg+0F
mlLruHMOsVFXFg0KqItNjusk4pzGbCBQe4CZFU5PU9v65SzbbwEOl/uFp6HPEzwe0aEoa02ZzEoE
MlygShz+I3zDG43ElViJcNdUaB/rhDhTpgl5i3FqKihohfn+ubaviA2eocKdwBmNhxTZCzCS+Ns/
EWnlepcNgDdDr2mA8GkYgJc3kbjGAR20xn+uayUrNIKr/sSglisi64iVGx6Uf2Io5LkcrglEQYQ0
QovgUb9Jdjs6vSQaNIAcFy3qJccrMs0fD2en0hBOcPThM+WX6WxR6hQIWp37QkbAtFFs7cYCMNrd
xVVzn5i1pc4vH9zBOFLoNOKgmJlby0/mWYxD0P7XsRHLLozxzAFC3F6Jo7uKW+f3qBURKDabONwv
AoVd7DsvMbKrJdTxgfrEYYGha55pwFfR8RGrF0WtYfjuiVVJDVnet8XLIE3brgXm+f8ApTUIV4NI
9fFcuIOstRwDKenXh6hwIJCZedvtUqINALS2HsevpHIee+h3dX68xuY0grDZZ9Vlr9w4eduI1sBh
BZiz3/2UHaQyeX6qEgssRLUeb9iIrRqmfU/cAq3aPkrfzUbEWNULS/8AGGu9ArIn/YjurdW5VPTx
HVUxvhY3Iqy07o+sNi8FmORwH9iIUpaMh3GAXGxrHPt/nmPVSXiIIJl2qoUFKoguDjRu5RpbFiq3
5itfH0iKGLYUP0xEUGTGpRqie39uJ3GZsHDHREtC8OoIsteQ6jarWGUQLmpk2mi7r/Jsp24fEbVl
LUOJgtdkLYDx+pQ0rjuWVRhNzlp1mLg9ZQYDgYjh5ggekVPiKmPELWu5Sm9SzGvP2iqo6r6S35x9
ZzVl5nKh4IQNiy4KYHcwVEyK1UsUeCdBXMqdZ4YAotTe5RKFyZ9JZA0zfqsRou+mLS83h6lgleqY
OYCagquTfNwhUcu2YKqLwvrKiguz/wBgDAovOOd/SFAAXS7ouXcQsoTV3uscnHU0F0GzO/z95YHI
0qkpNLzXD8xkKF3jqAFlDX98xDB2vmairgcL7HiV4IUqkPOL9/pABQKorFeuAf0RYORuRvkwBbru
VK1sM5Axea4+vtDTR3VWayXYUXnG847hABcINvk92JA8Vgq0WGthh41KRlrJk/Wbz5lgQCkHnHpK
S7C6zMkbMUdTBV8QlXrqYg2dSyoTZT/eZhoVdurJZmZ5DGNSxQoQLS3r9xnAt+GITD5Zr/hBFusE
BSxxxBZcMqW6lsovI/3cQAMsGI0MkNViW0w3wku9sLLXb5mZvPF9Rq0XvJGznSXRKKgp61GnoTqB
+HX91LVdhupQaWhLQHNZI1DUIa9BTgN11bKzYa6lDWKTzKKBqYtzzHFHca1UQjdKbEBV1LHDqCxa
eIZGYw83ziO8NuSPaAAwu4Clgq/74m3aOISTsrR9PSULgFbq+K+a+SGidntfX95hIODAPFwO0A18
2I/a+WKOD+7ZdIWsoRRGAETBSR9wMpvybhtOQoqs0PjD9Jc1FUOHF1zFFhX0xTR1XOLq4yYLQev+
x7WCU3dIn8PmWocrLVi9PfD3KpEIVaaWX1Y6NZ2P5+0fQLy8EbAblTLrAQQSCod5iySoaS+85PEV
stwj/kTmlQBgpxk2vVy6yYTR6dt0b07InTpB0CqWnz4+8COArRK1Rk3VDV/EVUqtCtnYp8OMTFEl
PZjeCtufvGgg5WoBvLnTFFwYVVf0zE8DloyHy/H+zPlJM3m2q0+T2IwKzMW/Pj1z6xBaA4E8f3UI
Ymu5ce7Uegm63TvfqsdIr2Rzf1jNCLkGstR41gvyp17/AMQZCgxxeY6QBr7t/djDg6U8mjN+NzuE
aRt4yfV95Q61Wi18/iaxHQ9hKHFYFPa8yyzWomwM3mXQpR4DmBHCLtev0Ru4XELgd1gs7mABsdQK
hTN3C2CaMeP6osVcNqlq2scZ/EqIVPMMZdmz8QbMtYjpQWV1cbXMaq9l6hnzWPySgSriqomKA7M4
1BFjZDOOGGETjT2mFI9wl5HmeDxAt4YUnjXpEwvNRCzgZwAWv0H7itKaPz/yH5LiYLbZeLlnIuOH
motqm15gmSvzEyAqGDDYSgowSiWcuokWmoVhZYIF6RBRKqYrEKA2WUMK64isl8cdwUlPL2GMxK4V
4CoX2L4lwXrW86gIEAMYu1x3NniZZVlq9Rq03amWgoqGWCtb6tSbvjxE8FKYsH9ce03yVaqV4r+9
5fXNrut+/sRQaFgFr5qEWahmoNVW3a+YqBdjpPmZgAbtHiFKuTAa656vPnMbig3FbDwb7rfjehUP
VafAy/3tG5sSgOgXy9pRwYwhgUccuDHF3n4XwDqruuTlvdehA1XrUCmvug0W0RvN1tNMNqISaHXn
D99YiotLdMtUA7px8QuMF/1yotDGNOOYKA2HMdU3u/eIldUrJhmA8sUOoQO3JruEbRr6QxYZdW3G
apdnHDKMjWL99wqW8yrDFdwuqrHMuwgLq2UFgj1MKmzuEQLYPLGGwVjGL3n1zMOyzd8s0M2eGDUb
goLipxxxB8ai5tB9JdWwvdx7H2jRnPmZazFdq3LwoAuwhkvTGiUzjMMlbYQ2Lpur3CrarXPEQA5u
ZXm87hckFcFOGs16TWoiA5yR0Ws9x55nLnn/ALKvF0GsV/VBbZDKBLpUCy1vt6/iJtGJelpnfr9o
ADCv4lIDpS/WU6YQ9pmJQWvPPNZb9U9pQEO1y2PuxtgrjcwhL5HLD+f9jGeZnuKCBLXTVfslBa7c
r1x9fpAALUR8s3bkrb8nnUyALN81bENKDle3PqzGDtN48baceb6thTXgoQ/iYpDUulvLzrOZRsqc
g4fY4j9gqjbg6/i4Ei5qXbxTRjiohiUqa/JQ31LMHTU9swzus3VPFoIloU3wrLx48Sl+Rd50PJ1O
2JfyLZeZYl3S7pM+o+szbQmrXSWq11F6/MAs7LrPt15i7Iuz9D/NwmEpkQ38wjZOYb84iE014BPe
UGp9E/NZl5aRZlxqaahx5/wlxanItYbwMCxQBtxx8qXFCFAmeKXH3g9YDDsDiy/HPiKVPRYA0Ft3
LQDLbXm83fTxERhjVMvWU3YFd26tMzN0ypB4wGT8zJFFhlNGm8c8QMBo3KaYB0X9ottW5CWLfi5Y
RRSbApuppZfb9P8AfpAEoW6o5eMRSzw8jK2OhgF3G9gp+YJkrDmD9GYq8pAYKCiMwuFo9+YXRbGs
R1YlM537S1DsQoHkCAUstW9SgLKBQy+U4o95ipixkXRBPJxG5YLgeeJWVNuR0ZuI56rMQlVtu41a
bt90X8ksCOS+tzdOK+v8TgXmbM5zKrpmm5QfmWLXZTp8RyQAmGF1T6ekC+MGfvBUfOYi44jdPfmX
4N9xwAy4hTJltzrPtBXYbweZihxiphJ264lo3nBdupYANBYVoriLm9RhUacwA0WcXLEXS6YrsAUy
2phZS4L4P1HJdM0ZrOM5eZSadK7os9FB9JmAVgeefyS0N6y1rPZEwoyPH9mK7qvhrEPXNU5zf3it
CqgYD55W36wyGIpXN9S65KxcWOlbC2E3uijq3i5hozBRTmi10vpf1igUgXmdQ8GSi12Ezwa4s0FK
KmFaeisRiYeYVngrw+uYlZXeQ7Ofx7EeCsqn6+0rbwrMv20K2MxDVdq4fjn8zFUN4Iw7YZcqebqW
o8YgIji1nmUMspvEaKnDPPFwXgUJHQLfOokCBVikX1IlF8RF5xwytsIVAIxd4mBRF3dZ4mZot5mH
Zabv8woMfEAwLbVzAUVRmnceAue4tsYDdyxk3zAo79ZQohu4MLMsUiDZiC1KVqJUateCpgLipVG4
qygddb8QoXm4LixVasTPipkRxdxPBI7LjquIIeprqLaz14Yd6OuVqFfrFrQdG3/keZmsZhRrMODL
Cy9yhAqQZp2QzZcLy6a+CFrHjsDLXRW4Cd/3UIrs6yA6Ia9GhKq+MejHksBSFtZrmZIhUXSjbfcO
6QzhzRf4iZ8FjY0OvmK9CrAbd0esQxsKtXgX4NesynIqABu10afiJ/BR+brUKEoGPyW3zWYyAAMU
2njo9o+N+qEs+wXogB4DmV/sSwJ915MK/IT0luE1Wrff/YgwW/vCvBVo/oQhgddjZk8f5L3stGse
jAkShsDnlzR9SU0exFZdU3URJCw4YnhI5u4BMXoC33t9IRszYgr83DLcN2B9yIrXagvosRkq4UIX
e2aYc+jHPjFirVnoilcTZx7bmdA5B+Jg0/RIXXtNN+8FG6FFm5soEto5esY4JDBkfUwtP6joF1W2
75AhBdZyV8MsJQC2jUKLmGMfuUVJvIbi0NR3a59JgWLNeksiWV2YSciGkCtKeJYT2RAc8/35gZuv
WKx2HPufmGxaHUtp56mHOgPDv+9Y0EjiHkwwtRjTVT5EWVXqCxfEtoHc3FKUSKhK2V83FTXJuXt+
uagrAaKzM6GYoW8kEX8A88Rqo9v+fmXSgpNsqF33GrjvPEtrH1hhHnEEAcISgHGB/DUUOc4z1smX
ZvPu3+5RlZZcaqI0lvgxLZ5Mx3V1X11Bq7133LsABz60z5mIMvbXEvI6mS0vTnqCJomi2WJIN8ze
H2gyTPIxrwsblC7I+MxnAYVjN+3xGlF0GjV7x6Zr/hZfhGAgSt37HzAQWqaFo+pAy1qm1uIUYQv8
vvHG3fJvXmAeeCujv2gWFDROM+/OfX7S34U20aXPi6fS/SVAgobN08enkVfllY4DIuFOF1dHy8rF
YkTdR+OGOvLkOXSw43Rn4/sjZtgtJbzfrqviV090phXOCGyb4Pn/ACXAD79+X0mH0ttU+3x9oRwq
IDVafdCVlKg4dn6mtBNxd+EcRHpFbDxGVpEM05eYHXG8blBdXeQlYIFmaj0PWI2mMsetmyVrX9/M
caPadAqmsRvRplqWosv1jVcMRGDNlQpV+souunJUKRW61GCIZpcqMAoFqRC248iLQn2XqGDt6RZ0
8xZ2U9wOLmRiINFDbcaIbO/dgQWLq2jUsPWs/X8RodYjZVK4l2VmGCN3cwLGKm0B8Fy5OqzmBzWm
Pu8MQ2MsBbKtvHUGtpgNXe4Kgclx4i4x+aMSg5wrbzOmFt/3iKbfG7ghQCj/ADbIoKpN60ecEPHw
swDGv7uYit3abxDG9AXNQdNfYMcTkOQXGsHvXjUrEdMAunPAwYOpSs4zydF369fWaKKqtlXRnHL/
AMZAWZvdvTj8dxqyOre674gAbK4tmkSEsB0Y8blpwgJQBX11Xr6S3iFg3tn41BVnq7K6JaIqqhof
m7L9PNZv6g7eXLl+/VJbK1hiroK7VI9KNoKbF701w+kyjzqyno5Mw08I4WNU+0It9GxdWmyq3T7e
YoecUEd1obOoWV3Nqa5H3iAhLkpXpiHGlhQh4KT8kDEcVBCvP7+IVppAm4yrLab9peJsJDStjPVd
m5Qdp4S4j6NPvCvxisKcPrW/iEWSkTaNfs5lBfSGNfZ95a5MyBQuz3d/8CiwAAceOeeYm+xT+RmE
bYzjMbDU4eScGVpVblhVmNbav6ypF0bejUtAsevCio1jedUxvbZZB94rrLGx4PaCqnb6RKNnjVdy
8BW/V6zFemSOZftM63BzH1xKDqWJzUVC6HOpbSe8dLDLsDUOdd9TAPmBQQALWr+82U+sbAtRxjio
mF7lweGWp/XEbT2l4LBoBTxNiGHiJpOGvxL6G/2ZtnbmKWeKjWmr5l5viXSXNActS9rNXn1lF3n/
ALG1imBc/P5jhe2WPci2He/SFAurLWICuNr8f5GlO9fJAbq99HklKus5DjgijnMAFsMBfEyDZej+
94C5MVKNJVuW8RomnfctOaqUDy7xMzgm4jRfvGIcU6gl4Tp3AlgGmlTY3n3+OJaQpvAs6mBgHtXw
AeGLJIJorlKrrblLKqOdi7aDKn/GBZSLXk569P3GBkGVP69nzXtBEWBKZu8acrXueY2VgWlnZvvq
t+M74wDm9fo8eJvbXK5dLr2/txUgRQs0qPHf4uNxk5Btm3Po9QDupvHXBBSAg7eNfqZyrOTt/vvF
F3b56/cvoPJ4c/7Ghpmn4RlXShrgVmRlTmI2FNxc68oFEbpmCeWMsEgq83FYuMBGzMVBv69zcW2H
gxUF6GJEKrVPtqFgUY4l6LhqBmGYs455TrmIEsGDMyXSmZ5HE5LpywDcw1ghS09kQcLgaWCuLtip
dXywsypzFSih6zY4jqLwsHpxf99pQG3jHrctReCILFkKeoqmM8xw5jyJh3KsUdF5m6uJw6gHPTDk
YNfWUNvohinntzEWMgtzz8xu7389RwMuHsSWQe0ujkMY1iVQAXfLBoAHEJCq9THYIXdLx/feZYBw
g3mAQOXX94iatrMtvDVy8+THtXLfzthClS1YKN38EoVSguhbn3xWJYEoUuLeaXkd9BByMbKyUXbG
KDWPtGnhVbtZ75YzW1KKZ1m6e6j4vFP8gLOaBvsviD+ENb0JveUvmVcJ5AmAfP1i0EBQFH8+8eAU
kaVYv0sc+fWIrS9nUXlqqBVfDXz4ZbRkDVVWrziUQGh9JqvPAOZaUrongGdNh/kQqWAKfjCZIGFV
yZ1xUKyV4G68xyAaVZ+b5m6hbEFrX5Yj6ltslr58EIjotgQB0egSumFP1WX9WXcpY3RyvrDwkWGd
r+tZi1U2KW0fan6S4gNBm719IWiCuWVzrj/ZQ42V7GfvuU4gpj3BrnKMsITFjkY1UaowK3qOqHea
Kit4mXNWfxACwpAKOMRMnKMHBrMKvJr4lTLFeDiNYN15eN/mJVsx9Iu7ANL1DExo74qOoUA4fSK1
S7XRGSW9dRrooiUJxAXL01XcSih3GqPK8TFXawC9b1WpZtdBrziJUer6VFmOW1glIsAsOfMW6ur4
g7MNWTnEpbXU4I/THtIB9rfzGaH9mI+5CY9cy/1KUbvf0igFvmutQulDWFlig9UzAayv3SOlHMSa
uK83mpyac0nMHQauNhphPsRHBARTAot13KGAgFea89y/IqjZ6SjCo5xzE2DVEQnHCot3nia2gay1
L0m7d9RtZY+utwFtRd1zj9wiv+UoDdHGoqLBQqY+fE0TQ2gjk+3eMShUEYsOf1uUBcMBd8TcH1YX
UCqNLQM+uYwbGnIgUV55457gMh2LS0twUYMJjHPeRPcrVp6c7ex1FGy6CKgtzg5qj2g9SfQ/tRwb
uEmy6uvmUIdksccp35JcumwBnK9+qxugaK63x+YxyNbA8ELRVWv7zE4xvHv/ABPmJiRteKyTntdP
AMYocF8x2mg0S/rjHrCy7pGRsoTbMsZNcTEqsd6mDviCrvF5gFH3grY5C9QsazcRoNnAVqYUaXVm
pRG158BqFCwT3gg6lrrUFPY5SYoF31ALZjDMrtL1UO2BceJWbNt+sRZrc8Ocy26CiUVRUNI7lJZ1
HHrNFPJG+aqXl4o4i8C0a9IAG71LcklMzQvc58E3ReWVsfSIfzLu5avqbjdcG2KBhbtneZdFEV7M
E9qdQDCxG2nY/f5lHr0QVo9SWyq5Cz3zHaoGlXftCsSuCV8DqWdl+YaytwVhy+gR7Oi0LTsvrL5B
WtDVU/PEpmg3gYYNb4+UwjxVTa6rOcRMNjIFYVgxe71xxcw4pwAF91uIzsgbu3GeMsCUJjlnXn8S
/YFE0RoPWvoS8CgdNojxogULcfNs8gOD3H1jlzl0PVx81xCAiFNhnCunB7wmNM8k232A/MbvMUNg
OL+IbQuvqkbcFtXKNJcyr2ZS0xnsFZHm8xRVtcv8Sm4Dbq5Skkcr3KApW20a4KtBt+kfRRXoFnyn
xErXbhh396gKENmrwL9pgTC+FvHtw+0QLwOlgGscSmBdATNUuPfrzGEzkX/essuDQ98YfT7Sv2TP
mGwRFfeLc2jTxZ/MUDRKxAalqFlfMMrbkDZTefSVOd0YPP8AfMS6VqWybDPiG5Ycg6eD8+8yqaVW
GVBZviZAY5TjzCwiL5JdoswA/G5iQ1bbZWQuD8CY1YEdMu7I334xKqQum6IqA8cEDmq7xHmqIpdt
ZtxENGAhL3HB5Wy8fuLz3LstjsV6wcV5x/4LS8IPvNn1iJfF4i4htzGz5hMuap+lf5NSi7xreX/J
a16VRBGbBr3P39JZT2DPfP1grEacvI/qKfQavUauz3KdbuHGlj9LS1Grvp2kaiOcs81X6gBcDu+Y
3uOqrURTRcNZf+RMApMh/uI0uhet83NCppuvXEAAKEovnj7/AEjRKKNdLUc7JhTq8fYgQ7Q6rRMm
hjv0jCM1m+f7MdDVAKBuISGIYAlvYF0xroCw01miUrU4Lq99xGXbaBnTJrl/5DAWZ7Hg6K9tylo6
lWAuQ4cruEaoBU6VoD2t9yJN0UvlxFCyWW9Fl2iA1WNn5ZagGtDzn/spQOLfSnvEWG8A85PvCymH
uq/sylQdZXiWH6BgCDLQxWng1MMcVjHzOBjhgGSnG4Gz7EYdPyqOPqZgl/M2W7uNddPpEAIsqNXV
GtSwXBeZbVvVXnEth6CogIaUuXsW4KIICaM3EtV8QLa6zEcFp9I3RwjruYln+pmOsadQq7TXEciu
SE0O4poQrmIAshqwjFgTPOYu/Mq7i8uOZe6XG5mlYeoFt3/kY428ypmtbiDIPEaqjuVvl4ivLEoS
euZktZ/E6HUUC7RmnJLQAhvrdRt6Gnm4iF60BiAMI1uEs122fCwKGhHCRc5AYu+6efpF6A483LAW
tXWoPCkAa9Ybri8W88+v9mkxZhxVtLf4m5lGB6vbf4hdizRlWtnb+pSQ5lv5waxCLJ8t5p+dkJMq
cZ2195bnReGfAhCi4gYA/LOzsQMMAPTH0mxRbE70exAWcnz/AHcA+00bO35r4j86RS85/j7QFRga
7Qo+77EViFvW/f298wTJRqnen5vcBYgGUdsKwOgse77j7JfqwkMxYwavsnFBZK3FlbOPGdcQ4YmC
vk1Hngfqf7DumLkNpZ+EXiitsrRnGdw9yF50pT6dfqKgaa+tl/MoTLNVwj18wh4aNDxePt9WVA4F
V6ESAYqhIldZb6cQm7baTLzqXAF4z9GIGwBoeDiIwEDcxK+XjzMhbtF8ZvUGkf7K3GHWOLR+0yZN
LqbK2R1zF2G7fniIXDKu5W1LCqP7EaCAFrTjv6SiKNKV3i/vDDk6W/SerWJZq+5jPn4iLrHEKzbL
/k2PJ9SCjQQBbPEUwWm5Srigw41C3FxGrYXKeJUMRAjLC4I+0vfvCrBtPHQ/uNIV1DQbVlKxB9Cn
xExbjQXirgWoaCYLWBv63+4EUHZ9U/EDFVhV3kfM0LAjwmb+kQuttSsAVT9U7ZazIXavWMkD2dwQ
+BqYEat3jEwNbgxFA19Y1tszKuc2TAzZuUoq3CxgNAYXHzGEUKVisP8AVFxWXO2Z8NDbxAdWBQut
wTrSq+tzDarAeBt/MewcEyGjctaBt+MQVUoU0+spEUJvWoelYrt2737TPmjbXdZ/JDEQgl2Wu/fa
XqHAhazrG7rNfW/MGvKGCMqDb767eItNAttOFW/GvEYbRQKr+8y6psVR7mv7mZzvk22FVa+L+kuV
10Xpr8SjYpel41A2vYaXlzqKLBeK6gOgWzZ1B72WFbeDGdQahdpeQdMsCrWUWzviCAqlZYegKOIr
2c3cYlAdaiLwvvAspS7y4gRWPW9Tk1VdBxzOCs+WVodmHLwQLIOZiWi7hTC8Z8QxadLriVacyo4o
y9IJV7c6l2ZLsicC3MLw65DzPCqe5glvCM3slA8XCbAoi3zBamajBabmdDucpWdQ2sDyi2rV2Shs
cLqeBgq1rMrwg0mNjeILecx6POYNMDjCy3e4l5oYu+5js2AuMjd+v3iuTFSlOScMoLClcqrD6XAQ
2G/H9iVUGZwPlmMFGjglUQKNHGIBNi8Vz/Zl097cSx6dv2lfVhPbXjEsLUBRldAfQ+nMW5VXHbdf
fHvHd2X0F8RGo4AL5hex5HLX4hE1owL5RVw3A9REIqC8NP3CNKQ6Q8X7XDvFQWXKX8EdUBccWa92
/l8TDYYXxm2GpABfM+wwdjOGuOefTvMVW01XP9URxnVeVkBirHyUHEkUBphdVEzoq/8AsuqjnnHE
Gschs2Zr6xgUVjfpWPdjsxAZrR88/wDYwLdq21bv1lK7YarXpxzHbyscX/MUWVTeL/tTIZooxXHc
UIgNuxD+xM58OuMkvQsa9pcg022v6pkA0rjw/wBcsQJR9H/Zkc0R1Hz7ahHQNNGdQKkqudtf33lC
wVRVOSz7JBsHNZZgtguz3lsalab6mBVAALdwDoGFcf2YZpWuG5QIm12V/eZZcFnDe8QWlWUcVcG1
iCkig33CNFaxiohuLb1eb+sCguwuvO4U9qH2z+5wvvMLrT6wUCckbINDEeiOQO4IQF8QS51uoBu2
9SymA/EdVcyF4/UsjbRZ6/1zFJ4x6ww2cQ1uZyGMRcDBrLdceko0CsFr1jL5lc4KNmix+oAM25B4
y/yVDW08JT+YIoNnwf8AGGaglmsWFvpNUyVrJRACUyXR5birbUsNY9ZltIaONE+4Q15lJ5Dh66+/
zBoCBZnuVYVS8Kr+xL2usNerLVev+wSVwFfWKMNU3bqM2VgdlGK4W+MdwbAbK6yYY9pko3/dRkR9
m/P1iwBd053FZBpM1ioQFDWaKruB5Ef1+ImiWbHg1mGXS6wvvfzGpYF2FF1x9CW56AK3jfL+I1ok
0Obitw3sDkpr8Sl4JkxSZv6pewF9ed4lr02h8s2/aKwWvRrIzJ2TG0Y3K2F63HIHaGhECAGjcoMS
4Sm7g0sw41L/AApjUDL5mRaNeZydzCLaJaUwYaYM7Ko7+JkA6xUuDNmOdRX0b3KiI+ksSZeZQnCm
u4FUbq9xo54O5tbDxCmKtKihDVYZNxfIaac1Kty7YuxyXDUAX4N8/WNloD4jdXa3ubGMhtbi7gra
8RMdS3DUNXzMG7Di2MgTPD35iqULrN4BgBo029zBLueH/IeZd8EW4wWyAzFpFOD1de0HD3UFtawu
Y1uOghTmoGtlpzNwpcrdYMwQNpexx9vr4hsENh05z9vmIlwKaPp+oAF3QtXMBEC2lUMOBELtWUIK
iDLtfph+Jd0PHotyus8/9m/UZ2xZ6t033GaonNdf7HmwPCFvR9D2lpBQNLWN3+I4X0JECvCPpLzv
YBqA8BVDWsx51steRqXwfFdTgXAvrMyxl3Watr8RiFgAPq8758dx3Fjh2v3lFaBvgvG/SXBur+mY
3gXkzz/NSyCzhxWF/wCRbOHH+zGorerqVu5NXiFgAFytdn98StUIFK7g39LDypK1iNrFtZuYyBOG
f7qWkRWExnt+lS5qo14jpbSXnXE5tkBo+3tAdFQKh0CX1XMFZQpM7E/7BCGGMSywU5e5Y2sgBjQG
DwfSMWFt5jAYKcMZiJmuSmh9w+kGSAXmjgioF4W/TmUsbGmDvcQuBlJ9vxFiVHD3QdxZrcTmzWHX
BKMrflq8agWGUbC2UA7HNcxirOQMZ8Q2gsaya5mCs4Vl84OtQW8Bj3I809MT+czX0x6xAZrMe/pG
yroBfpBCXmmvrLuD56mLC8cwZIYvEXW8TG15F49QjtHgfoTbDxfwRAKOy31/qgKu/wC/iNrWQK+P
3Eqa1WJYtrZ9L/2JuZUBR0F/iMLKlPqI4ElhSawfwwYAsmN3v7SpAcgr9P8AYtBduT1r7xhtlbNb
bc/WKtFrXiPT3nF1Lt0dQ5R3RekX8VCssuo5BXJVe8HFaqJyt5zuXsKIav05l7KwOIsiswYFOwet
YhTalXsJnfrFCXYRpBly3pXmV1y2/n9RFDu2/b8xQytSo60Wr5z/AH+y6SWzk4xCKDV2ifWogZtU
deu2UABpWtHUM3K7G1cV/fES8ciuf43DSbKqr8c5JXqjAXG/9lfBME33+4p8WNu0vdcQvA2qWi68
5LrFjKJRSSaO5XEALaPf7kNDXgwyja7pS5vFTmmDYFP2hIsz9YAmjtzUEQ28QvNpzuJ5AlITAcGz
UMQYfMRtytgUhQWqvjNTErQ5gHIx8XLilDWdMYK2MOp2jBupsL+kxOWbvuUGxd/M4twVg2bxMArx
mLsXcS+A1KqFZ3NvDTEwz7qrPUScCkSwcERHJvg4jkT2SzIljTFkMNML51ELk067jmsNh6xwstpj
+9oNvQ6gN+0orUJSAtviVSjjz16eZRePBKfWBt5BbcawetxoWBmNg1mEFaXmEq1nrGuOcRMcDGZb
Wti7FH8zCjtsTJrH3hCFAJeDW9GNfWoxGXptz4e79fqxa5oM8Ud9dX8az9Pl1b/Yh3aMEWRt/MpX
WqO6/wBnYPb/AGYCVAtWO6yvWOftLhNTa9dVLkVhgeH+3xLqulRGzB/vxDVvFbmCMFhT2fszAkco
at6/uojBWMl0FtrUcYpinndH2gi2FLapy/r5g6wLG7Pb3+IZCkAVjb/2CZcjkxiXgXLbg6gWmXpi
EiEb4KhrOQcmPMMTaaDTjF+8JdcbfR594DoVZfWJepYKvTH4hmyqZG9+mzMI0TFtesRw4D58zqQL
7W/1EC121BcqTBmEDBYAekvrZNVCVtrGH0hQNq2Vn6RWFVY91CFTbE3torjzucWL/wCISsOfP91F
UF0O6/7G4GtK4iZLr1/PaC0plaqqV5hQDFanjn+7jAyVM/3xLWLoh5xbitQkgiMSuqv194wtrpVp
4iNBSIEV1iu4tRw7faZDeYIHmOl6zl9ksLyVqZFt5ZbEtEiAp7SmVw8eYh1jBLa5vLHkhEFWfpB8
CfT/AGOUtgfR/jBpYZqNmjMUgFhSw4uJsw2Occy4Abs+gfv5hrNpeg/ri2bCn3WFNirFPaCgAoGt
6r8TgjyvUBVN1HV9y826hnMVxsr6Nfr6x4uI0FFrWWSBk1ipbGTuoy5wmXqX+YjA4e5ZTmOiyOOH
18bghiDivv46hiXQEVu0x9dPvKloLzT+YqIllRKo7lwbDzVVCoC2Nsq+THj0iAaQdviCRq7gMVGy
UK68xq3DdE8ikYF3XpDUa1jFuPHsc0RIxROSOvaVSVY1rK2zPtHzCLQwYNV6v0lFKAGqaxzT94hm
BGlxM8IutcwRxPof4hmVGSsW/MYVABAWdIoUNd3LAkdoiFEClgh0ZvmMqs437Rqbq8tc9QqW09ZU
26viLowrogAAzf0bhr7xKlYQw415hUzRUFBNBubauWIwxcq55hUY5jaolHPccirZWHvMeoL4gabW
zWBpyRFElyxSbWNg1q7rhiCsVEjwTb29SmoJil1ErjLqKsmSK6bxweYDkrgcbv8A2OV0794rV8Wp
/e0dTBKbhleo2FczSAtiYO2UWmVAdBWfdX4mETOCcGGLtm1wsVLt6zLLuoNfi44KvDGdMAFx/wBx
SqyiUusTLQhZu3b9/iDjR5BDLY+71r4RwrWsPn4oIhFzl99QcbYDx2zitwiQYeYJaijwfxKtEsMF
ezKoavfQhnu9itms+P3L39Qvpmr8HfTDuKRYVjn6XGkbS55WvjLDWU232rjt9uofYSg8f1RbtWsN
Un+TMFK4vwPwbP1EE0YbujWvxAhizR99SozFK0uWpRLq+usRbXadcTBkV8XAtsG3jiDQhfdePpAO
BSXPmoEM2Rey8RAByDahiOIQVGMBjxqKCNhXGpUQDL0qYB0ld7P64qlEzZcVkLhluCwlcG8eksck
I9ZUVVeICIBY8N1DlYeuoCVgVL3KDGvSAqeJQnIUzKGsM4+0BYt2VniiMAoYRO8wc/25lgcLryv2
jylLfpUFAXe7MwpRyMbPoS3MbRN3/EFLVtVXviMACM42bxK6bouGJeMBz5uGTwSxA7trERV7xcPE
W1Auu4rRxp8RWL46mW0bXK7194GFTZ0V9ZbTAlMsuChXXrLshV5Cau8zKg5K97iVhd3dfP6gVSyx
RPiZzQFfwzAWWtRqRXTzW8xNDjxAtDvErGIa7mV3vuLBwKVlZmsfEJkfD1uF2eY5RTcXQMtNOdRs
Kc0faOzt+JlObhbEuo+5lk2np7/eEUyBeKpp8J8eJnajZ6S1kfKdRnTemJNqYM3Gu+RWK2w2O/Na
mbLXnGRlAhyD/sMCh4ijhPWD3lQW0cZL/wB/UAUUiWtNpy3usa7Yxp2rDa+OopALWadsNGjmM+Bh
eFjF76iDvILnnLF2SgyYKUL7X9cekBUUbBEXXhuUJHZi/mUO6bVlq8wDapmpQIwYthHaotGcTSIk
2yViATNaPcFAC6edRO2eupUMY16+8swjggtCKXmoVi1jRCcS8aPvBCm79P7mCIvnJBZbDi45U1Zi
DxyriCjh6mBRKRjca8hal23iBQ3xrmWa00WVA0+eoUvwVHgLXkhSWPC5gq9IiB0fP8MVfBmUaLDT
NVnZ8kwMCaX0g7XXTeepRFBH2mD+dTdNRssVVHK9HrCrMAuCLavFxhkwJWPaHAZuh6mJZdjZ2r9k
iq06el1n649pcoqswvEB7qWQNncwPc2rt6IEorQ4Ov6icZKuGQW1NcEqmwmg7As1DDupGS/XWAjD
nbc/eWYUP1YNWCDi2/39IlWqzp/vSZBoQt8RaBWi3jPx/kzVzjvxn/IWAW8tkCxQECbvdxcXWsrh
pOqHXxDRkGh9ofU+YEq8BVV8sB8b5Dxg6uHh3AAACw17Ma4HVAbq8/O4D9GjqvX3ZeiYuFzg/wAg
RVrCjFy5UhoPj2bitsLyhd/Exrk3nx4+kCCngZqWhvXncaopUnvf+y1GNllWs/EdpSPDX9uEg5FP
N8TMBVv0iIAtnDXUcdLB+ZYcl3l/vEfRypXMNCU7td495UOwK/THBsKamBTQ2brxHRMlZFrNDfus
WgSlyzZ1X3mZaYPrLDoD7ZgKpwb9oIT/AMl4bc7nAYHFsyKYXA+ZrT3hYWZzR3j/AGHFG0wrLEFo
9IlWbHkckLpd/JcIBLADjj/kqZmhPMYgtHx1CWwpXzMgMauBlzZEjWQkVpXLmCZU2hXsRcvnXzLF
LXy/yWL9vieIOFgtlf3tFTSu6/vEV3rQ+0aARpyHEvNGeIGRbDuFCDVLmU5vKr6oz9yapKLfpX7+
sXJwFfY/McjmsfMBhsRadTAtZzBZyi/JFy4ZkjrHxiXWftLDMxEDCr5laxqeeInTcCIpsK+Jajb4
nnGWIBHCOmJuAZBpGlhqbFmiVis69D5zWQqDno/vEEaFhRf73lCWb0ylska5jKyK4zxAZSWLxUOk
osL/ALxC7lmy+f7EpWRAxRV/v/spiK2jK/2IkBLYy4vr0/2HbCm1cJrPznzUxyBOeM3+jP5lFsgM
ti5+c13DEsUBcvU/tSwtcK1jxzrzLpjjirj1YI1bdn0gbdGYq6CBq+YgsIWrANi8WoIhRbwGZcGz
jxKtrjF3uZS7TFRLWtQBZrp3DFVbyXM1FM8SxyA6u6lmgLgCGtdrqHAZRzV+P7qKaYlXX2iYAVUD
A2ELOHlvmYL1pC2uzzKLUGBnZ73CCivL+IEhzydOoCZPCupgdkIJhu9zkelS5cJUq2iyuolYXbxM
Drv1f5+4D+YpAz5inrxOhTdvY/r7y8Xd1BBaADoIsFaBjbFlYtwfeaYz6wNmPMXE4ViFBaZyHe5R
bBu+kufgB9QqARcUlvDBVEriogKVakHgz95rAslN0wa6ZSK942RQwWDTgLzftCTz0bb75ug9APbA
AO9rLdGyx0dQz7zbyXcDvLOGmLz95cVttorMRhyvaYgFogPdb+v8wemAEOiK1AKbWs6CGMjjbKul
VozxDBUUBmqeeckZRAVjxFQYOR5Mf3xHHwUW42NfW4x1GQ3dUZNUHPUrQI5xnLzzGzoS0KPB8QaB
letFWY49PmEwABHdf1Qi3AaOPrFWQM/NsHIA21/2I43irgYbY2Vgu/hYAZMEwXP+oQKldc5GOCnk
ME1AmOf+RjTuqYqtFo+kdbXiKCUBVsuFo26zTQ/v7TLIc8RE8ALJQW6sl+MTFOlpey6uKuWoCUO/
78zGldVBhVzeI5XQTUCqihxKrCha54KlisrV0+n/ACITa7rzX+RfisU8/wDGIK2kqm+SCgD5DuVh
UYS5kwS7oa9oBXzwQBudYXu9fqUUNEv0iWOFRrP9qAXUDsmFsU096/0hRWsOo9MSqO8FQMnISkWf
5jru+vSWUovOWOSnOfpChOj++0MYEy4rJMilcl13G1nDlLCrD+oj8MBvPUrGpx8y38x4eYDYMuvC
fOYHYY7Ynk+YYbXOZdPtErzGxqgWy+onhnQzlxC1eVc5g4DFaIo8YJsjFj9fiZWDMKcRZBqoWwKQ
MCJzMqYjJlqDLJuzFSzow/KBYVCPrEjjuGjLXMCY8ytKw2ZqLoaQpz/fxLiwgovnqMNOyv8AY4Aq
3WagU2ByNn9/Ylxcizajp+IR9Qtv9umXMGax4P8AsBxmQXk94VBYKXi5dRKEUoviWms8qh4B9dRj
W7MX4hAhdd4PeABstV8zezO3O4rBL7JSOXd1qbAtTAcwsURUHP8AyCvTfjPpNIF6iBrnEsNOLb5Y
FglhDCAN+n9+JRqnHEozzLGzELqqomIXxdsBM6CKUN5KPmZ7R/Kb1sq2/OKhQLatnH0gCqHY5PEG
lu91EJivTqLa1jcLEC311ArRzq2CEQ89RW1dyy7IfEyVJoDuIjY2VvKr8r9IKSB4C9f3UVWTDwQA
N0PEdqjEaIGTd8RC8HGZbHiNoLm0LxUspkxeTOS+sWzUyGS3mPCpdPX5jguUhrgWrLLg+dcZiZzK
6Gin3e8zv8q5Xv7fEzPfNe1z9pqI1ejB/wBj3oVVvjn3z9GGoYVk5of+wQGAA+JxCRlIpbbCOUrL
ead6jeRb4F9vrKS6HF3gv3/ri0oNUvNN/abFlVqX2zQrefF0TgGxRd5j2AhQGQ1/ekpGTtVLq+cb
+0FKNNjbjbjxGi4G17UA+b/2a2rtV0Z+/wCYggWLv01z9JVBvkMyFLFNRRSxbrqUcVEnXcAIUvYc
UNf3pCLUR7r9S2BRRrM0lpWKv+xAUbZ6/uolm72YNq3vGGChpinu3gLvGoRUAYOognpyalkXlzEC
GFqdVAp0XXm4HBNR0PHUsqGhA3nqDydhuDyMlnEoOlsPvLhp28xA3TLfpAKshimA4OgLH0CYti/P
Tv7koVeTkKJpgGt9y5Jw8W4iC05e+pZjkceYCxVu4dW4WzJvG6s95nQVS3zf4gpRmKQeB+kDQKYc
PvKaVq42C3xHSeRjQMcyjIKL9YNIa4fI4+0zt3hM9pllBUotvHdxYBXir92vxMg5v9oGczCFFVHJ
5CDtftBXDFruLWI1Q8Zi2vHiXSy0BfMReYxwJenslq8tQDKGy9eIDKW77xFQLUBcmg+8qsBQSgW2
HGv65gG6O3UaBUSgxlUqYeKJYpbkxcLiqwDn+PvLETtQXZcecRy44PcsUYPEXExc8rKQwBgAFb7g
lJKxTbxL4GXn+9IglnLDqKlpzVXKrU7sQj65avLb8SgYts5PSKiOMStE3xPDmjBZ5+zKJMEZ9JQX
rxANmqgMnLNwEycVKBDT1r+4l9XXCX4iOQK4KuBZs83HZbD27iqoNbdQrQ3fHMApWDiLmLVghwY+
0CwKauXb0HjzA4cQMtr8wrBAF4XmIsS0cREsY7dwwDoY8O6DggVvu8wte668ZltDZdtXF0sWY+Xf
vMoifJhDlXhlKwFVN2DfmJBWE87he3Fw4c5uclS0bmnxEFCpRfHbCxKGb43+KfmEwGhYnLuEEO/p
iF7uLz6cseQ9aYhtfeZezuCcu8yxTGZiisY+szeNRF6Uq4IDRzBfeEG+51HOPmGMTG4r0pKvW4eE
6TBRGUeVd5g1AXgp1a/HML6Ft9XP4AmNfI89/uFKU3s8/wBX1mw4habvjsgvJSvNxCNyoBGT5qu/
3cK3LDD5rFxXQArNdV/sJBcjPWH+9GYiLxW83cARbotvvmViKhs1j/fpGDjUWUNJ71xxAQYTYRAK
S+LPGpm9rLLq9wQjMQyoP3CSUAdBk6/uoR2SCAyl6iV6E8E2aETGOPu+0AVcqLz/ACwqFktbuVAV
4rcCkO6N1wxkSm7iFrjGPMbNRHGtQaNXXcAQDEvv/MxrjS28RE64mltwXmIURd9PiK0pbJQ5/syr
yJb9pUW6zXcwueNRTXKwrHYnszAW1RrnuKsF++oKUcCmEvfzA1U85y6/UyyWtK+dsAgYNSw0tekx
FmivTLG0HC0wWHGJQBnr1iCg1xfU0AtbpgrQgVMxFoagF3BF7zFuZTiAtvusHoDMtlaLlU5u0QF3
jbfp+yBsB2681+4FVDW/pKKAtpT8ShS87+koLzYy8QBbgmYGm71MJzcHEwl0PJAtqAyYwvxHGvrH
zKEbuuKlZHk/MrCP/JmU8XOyzT94Vsy69YXsyGIAUMFa9I5WqvEYsN/9Q07wSrJWGyg7lzUKPYdD
MTuhnimcUDAAJjOfafYbBwIXV5uErWFvAEeIxNmrOY0pXz1GDGE+sIisu24IFIGpQXvdFMT+w9Qg
iCnFc/qIDkVbGM7ziW2EM3nzx6xSVgVR2yefpeNxYtmgxbCXGyCpTt/FRqVeFHhEuotOIEo5O4zV
ZfxMCr9oDjlxXmKq+DQ5JauTxOJv0jSRbrPEAmHwlcBbbf73lLsWP64IRUv5lVRTxA49cSgW2c+0
8jLDCi3Xylo+ktS/iZGs+kQyVojQuq/sRNcnbKLCwZYyK0mrIWO16TGf65bggbVYIoMGVgFspaqD
3iLUbomOSObvmDOG5YU6chNAwMVchxFvyLq8H+D5ixOsj3lWpUVRyVnrf3r4itAbnIcV3KEa4gPK
UIVC715hT4w/ZhW6ZQfXzKGolTbshMr6xilZWKiDJmXdgbGW5XLRALXqB8yhTazzqXkK/B6/f3hV
oDT1v8LDNwcJiIG88WxaJRQ/X/JeYZteErMYrcVVVf8Acxtw0RUqTS9NOP7MGIm+u7s/JDMAHD7f
H2jZJzdlAHiCqtL2xn9zEAgDa3BWZoSl6hT07r6kT9QJsbP9gC02DnZ54hawaDIV98x3QheGN/u4
1WvPeYGDeVm31jmwvPrCAgUOrSVXykv7VWzLXGc2IwIwstwKT8QthURcoousNwiLxcoGD4hI1ckG
31iBQmBCkzNrlIA2Umh+8UQcOJZsgrt/v4jzUx+/3Ebnqx9Mzadl/wB6TlAzi+rqKBZd9Z/7NlMG
b/cSoAvvVwFXo6YE6HogDsNo91bAKBDPhuZq5QYo316QPIoo3cuYrC7eM8S4JyuNyjHmAq2KaxGK
sn4lbrGYMGq/ESx1evSDQozmFtYbxEPbLv0ikCzpNjTiqg4Gub9pVLON16EKK4JbHqfuM9wEXZmC
3BS+zDcrZ115qV03Btn3lmu/Kv2mAUuRMjKR1OoOFW3iZrYLpYzNZjkNYlLxcEr1GGZ1ZtDMRl51
n+9YqRQDm7e5gF0/fJKu69ZVbzeo8jAQPFYgHmk4rcGYLpuvBmUTqUYTeK36/aMRWznUMTuBL4+0
q3RlY2RzJSyU5/7f0OoNsVVRiCzBmu4e3qlgtvT1GHIHMMVlHCEBB32VuHlYq6dHrM4AduVM4lwQ
FU3Z4/5CG0sFAT0ycQAorXqjjnOX6wWN8hvIeYoV85gZauIoWz1jjGrqrilAWQ3BNL5L3GMQzIZf
SI01KArG4g7QOe5pZc/Wai65isi/WbFqQNqs+kegEPHcan+qA1RxEoNdzKlcQzv7yzbiosMiCgi0
b+YqF5KIgLVnuZEtIFLZ5hZV4d+ZUsYIFLDMwIBMFAp2MRoL5gWxoYLxBv3f8gbajo3YQvjb9ViK
sxWGJSqFNRG0WPQa+8cKvTmBVRsBruDp5mEoybgscKYtr7xCvpUzKjUz6VHAcRzv9YrWAxWColG1
1nr1hLcai7bxjbuAo7Vv6TGBstA/LJ7y2TgXHHQgcb/hYCQ21X9zGKltDjin9RPJlKOQIv3/AGfM
fM0Q5MOIKEp57lyqWq5Zc52o4esyum/MRQhUGM3vHww1ggxs2CF+5EMoVbawSrbJcX23n5jh2Y1F
NcNnLf8ArMeCsxquyhplAcR55Jr8LI2hV5P+6mCJkxfEy2V5D0/yIVjHiNbIBab/AIzFzhO2JaXe
x45/MK/DUJg6WsncaEoqyg14YaWKqsN9Q1IPGYmjg0zupQyy8XxHNCISnabiw7XuLdWhszHBgcmd
TddHr7zAvOC7qblaN/SOBzxf9/ZmAPOf76wSrS78zF3HXkYYFxea31LwL13xGSiizPH9mGCy26zf
UdBi8enrBoXirirb2k7MwWKNYSAyBetQlAw59YqnJzRwRiU4N0S5FqZ9ImXI1+JVi1qO4OtzKvRq
VLHGfkjZXGWJsltxVrzzKFe1eYJzTWP7+1DZedwooWuT9YmHGLmdy7xNErIDO5eYZLrNRsWkbubD
Lj++Yl59JTmb8TDAtfMo0aVfxLXV5Jgcs5caJWhumDQKiLt6TAitVbnMaTmAoDbfmFAXLGqdWdcV
AuQqqeLzXxOB77uFiyAJ1dRQNAhpLHqg4ZrTFcWBIzNMXEoMuidwCaU4rcQqGzmYLbKCO4NZjH0l
FCdKdZqX4C5Lnv8AvMzEUpdhuokATQqtQrOmvXtUbLNSiD8wTlsgiaXrqIw45g2Fj2QHNlUFunNP
tAUu/eEo2ILf8Za9buqlqK4plFeg+MRA+GIUA3KVpfOInVrl0ESi2GSiWXBiW6uWpdy0Kw25jRZl
f78RWH6SqmT4lGTi+9ximqIkVcqgCLLz4i0McZgdmeotpYYJepS7MQyt5lVSNuY2PCT22fskc3MZ
p6Z/MBU2lj72/iKBPY9R/Etds2zh9I5p1BkOLlrK8QYc+JQuvSKU81LhoDFEGjlfGMRtNwETZipT
0eYC2c3AINjDzxLilWrE8QRE4YI0bV3XKodIVZtrF/3rBAFuL5IKkYtxxaExCjf5gbAAyg6+kQtk
ok0Y0sDdA3MqnkVuWmWAW3zxM9dWuMSlf5Ry24fWEs7Mbt/UoG1hl3uEoFJwaai/EBemecQGW8xq
qcf3UAWCcN8e0LUw8v8AfmVSsqThon5iOMo+pj8Qtk1sMzHSlTBJOAB05ZeUoP8AfmKkrsq/aVBg
XdViAdDVQqORg85lMF+/WOD2/veCi+08Z9JxGvT0h4eeIOF3qo/tctKGaL8wNL0Xa/EAR3uYGRxz
H6gYlErFW/mZKKzi+v64WigbDd9f7NAC2bOX+xEhEsF5ZnNU4ft/kbaqxFH95hdNXRo5m02AqvS4
K2jkxc01jdkoUl0XojVhrURaF69Ipq6al/3mam/WK8F8tXLYHB+YKGcbzNAw83AAro1LIHX5igeX
99ogvC6x8xrGLUc/Muiqqv1/kaUVhrecnUBNs0n99YLhyGJR8F1OLOZ7ckuyapJppzDBFMV1nMaw
9/8AzmY4W9zHm5bGaSLRfJLrPOoIWhVrvMSDQAQ5S3RvRHHnENrIZrxL20CvSUjCwCWPiMdCz21/
MaHRDJ4uvxGAaB/vmG0VpfOvzFwUqqe4jQ3XR61UtIKTqMYqi6cX3ArAeksKYppe5Z+KggrHPB7m
VKaBZxMVE717TBdsMbfggFV2PUqG8j6R8nHFSrUlN5ikVm4Zc+0W+AIsrxCeKIJedE2XCwFRaHEp
BtlR/vmF5CiU5bqUZfaohNfSNZQDEouu5ht4JwoQd71Kug43KyV9I0at7cSqTYHwzC5g8Um5QNmi
sEoMiZKQ3HVNBioGnaK39giDwvWFvJPPESusl3C71GljSy9mfvGncwVNxIkbFHCKhTGXQ5eP6oob
5/D/ALFaAz3Hnm87lip6AxbV/WFKdyzK1UqnsyVFZXAAsgPLGYAob/IRaXbzECsNGK1KpQWyHx/p
M3ShdBW4W2ByHfcox5Bfjf6n3blqTEtXAdd3EGUs75hSErtlxAMZrn4lUMAx4cfmJaUtZKzFiiFo
lL3KjQYUJn1jFeG7rc1QYZ9/5i15I2vPX7jpgK3rcoMVJ46mMB2hVbp+ogi5c7KqYVACgnNFMIuE
TdcER0731fEO10FR/eYW4gr3mN1zTG+pcREm1aAR+0z4FCgqnL9bjW2lsefbU4GtX2YIUS4KccTD
s1VcszGux+ZbAH15iIBxVMNS3LBU04tZ3mVgeS9QoKUVAu8YiJqSjJTxGlaNxGq26hgOV8w0oeYj
o0bmGdDol4wrtvH/ACKtkdet/wCrGkHePnxKMAuMezn+8TDZuxkXef8APrKGSRd9TsN99X/rCQzV
XXE5ANjRX9zMbMAAYRLVTjEEI1qXjB3jiZLOUSpLDd3iAQCqNMVqjWhrcyIKKIuQ8RBQdyw1ZWc8
4JgJ1qYUO6+v9caoXr9xaE8mvWJw7Wpz4jpat3KAHPEHNZ0faLgzPG4bcS1IOEplLqeETioYDXiX
q3d94qXqqillRqlvPUGvSCLCjfGJeS84ianob1viAOjEFpYXcuwMqY1XpOGOcXkNR3ROFRGii5+y
FwLJoPMARauldwrfIfmFpOD8x0FFquv5gGYTBKiqx+e5hNxpa2zBDVogqccRZ5BXiAc4b8ympRMb
3/alC4ClYtlYcU2ejcIYpfrX3jkoHBetZmlO/iapzuXptgSlWtqpxD+USr0miORF/s37hilV6TBE
DjFzeUodMSxx1M4HTiK7Nu4hrvUTaqrvHEzLp4s6m6GsqTOm1dkw0Y77mYTNai217OI2qV9G4giG
qqG5DmWlC74g0UtVbcUiJnm4N0HaxqwnBpCKqHPDEYDhdxMBY3WNI6YlalW8ELvG4jedy2sw4Ldi
vkf0sBY4dy1jf4CcxouKpevzAAGGDTvMW+KKmR2zVdJ4lbBf6n+IK1AXT5ngs0KMBV/mWbwF/VEG
jozBwSBo7bv4qLQFX3EpYyFm/MbAdZmutdwslKyg/f7xo3PNfSNbAWubxFsF3e8qQtcqZmJVXPnD
X1iqhnAGy/7HzHyqPHr/AFQoihXN6INs6bxuMmXWniLarSz6y6GsjDPBFCxvR1Gpd7r23/yUx5qG
Zv8AmKyrFFDLZ/sPZVOmiCRVp1Rnz9/pMRNVh6dvYRx2fMMARyZJaFAA34iRZNtIMW14l4bFALru
FUi6ZW2wM7NTTkC1NuVftKc6hS7vDGiaZo4GP9+sALznQKcDDrGEthiAQ0C7UnnzKb3onoDjM0NH
cSr10RqpyvtUJ6HUGmaMbjrMd1LFmAcyy6zQV8xaZta+JYk5Gq1WJaaItxQwyFimcTQaWrqLejgK
goFWoN/2GZ1lxyyrBBfLUbrGVxjcWunQZeVA4mdSv3i05TnuAHXGaVnj8RgKjvz1OBqdRCHadwAL
3HaFbzmJcC837Q7mWUjXzEwippPn+YAY5uZw9pZa1U0+kYqAF37Ql3jLNpBePmadxWupqn/gvuCL
wy6VuIm6xLw3xqX0QMUxS/DMRWT3hkNMwN4rqaDZFWH6Qwz6YlNiQdLarMQUGuJRdppj3mBTBoBy
M4SYxiFgt0FVniK0sJRxQZlTtujt7wA1d3cyvycOgf1C6kXmtQEKS/CS7yc+kQVd4iCWNDVniWDu
YRcWeZzeES1Wk70xVcgKxx/kogrS2s1AdOTBO4H1cmdKX+ZZEZcicMesa1KUp+Y7B+02ZbgWKC3R
W2FIrcvxGrt3c37QM+sAvIZl00YtiE8QBsuuOpUF1qIcjFxAUcsxKrnUKBcuqgXj/Yh3wMFag1YA
8R4axg6U0OfHnMy2JjMvVh5h34fHmXNlniJguL4jSx1HKaqqrt7mQ9GodsncXOZAGeYCxQeGBUU3
fXYn5gYtcz64+hAbcYgXYoiAO08wKChTChQUwNrHhmDi2Afmcti6U3h/yBzeP4fEwMsAZUtJd214
P+SgFvD9ICi8rqFuQvauyFDSrs10Yjo32/SHsgq02lONZmYMKhstf+zJMrS8PmBTi179GBq15dTA
JTZn8zBVtmQfWAiYoll2ys0N5g6ecuqlNDtq6lJ8I26xmIhNgfWxPpC5NHrFowVQGOf8iAVbbYKW
KVh8wOAOaR5LgIbLWsZ/EoZZQpvxcIoHbZo+PbiFeAKJe9n0M+GCiVUtU3GvKxQwOo2yBLvdVf3n
ICjjlpgXRsZ5/wAiTsq4TW1ebvXEcMPELhMWrMNpCEKp8NQEzBd7mXge1x0VjuLkt+IqB7uohQME
vSAdMLIre2WQXjB9fxGgnJx1/ZmHtwnUusjrfH9X1lW6VWLY6ZcKLyu3N9+n+y8hO7b6fEKUI9vc
qFX6Jr6mLqXYwFkGng77hYi848/1wmYDHUNrhxhzAt6nHpB1WDR4gGBQDKdxbiX6SiGbczC281Ci
h3WIKac8QCwxcbJfmJsmOvmFrurv6xWjm5zVVxKWbxcRLWWoK5mGK1EzZHOTVQFLavXmIuKmMEyO
4hBVeZeORio7uAroWsz0mQrOcRLoOuYbA5SUdtJFXY47gQpG3Tzj8zbVeko0VVDJhZbZ5ZRe3/ZR
3xCARAuHtdRVCsLY9/xMcJd46OYJuEy75hynFcazKLwWyCHBd6SFXTN5ayJmWNapsw4jl4dEDPUG
/GF3lo7lSky1RK8XAV5eL7y/MKtZXORjivWNgl1H3z9IZNitDH+xmSuOV2y6AKfXc2o+JrMRzZlO
F9oqZlAyOIhXhmtzF7MMXe/mWyfpKAKmRraFjGXmKOxIZEpltQVPpBbJb2wUoGeDqL53eIQLcpkD
URXYdRKM8QS/1MhudERq7o/rlZrLzEaOntKHMMmr4RaUKvEOq3zE1q/WWd58ThhFCjB18QoADCsl
83jrUdZjDTrmX0BphaARbPOeYKd+FfSYpOT83/krJTKgP3/ETQNELuVsSABoNOWARS4DMwiJxvHo
7YIZNEIpNL611Hu7SW8LEUrgI8prGf1ArWKWAUXIVcvdx6QQEK8dxFgbXXpE63PtgjzZd+JjgpAT
t8zB0rG/Mcyr4tNxqEGkDiUVURu+IRzqx3uUkhL68VGEW1LOcQSyqM4SNWQSnNn93AULIJX9zAWn
KYaKfcYXRXlgZpRT17/UpdmB6vP4lAUhXA36Qh05eeP64a8B6/n+1MXQkdPDjuOgci2sPuV8xKCL
S4vlDWbkcDWPqfDCtgC3erH0sm9hTabtdZ9IK8vWjiMQUBeIWoU2C/EUCF+GPdcjEFpEwz3KPczM
LHXcuasTBfE2yvtGQVl6mPGd3MZVYbncBvcOxMGSpYyquIisA05qKi2cUPXn4+/iULAiSmFofsQi
S6b/AKobRZgBdzEEwwBmpVyp4czhCiauNoqJo7lEX0FiJa2b0EUyXlcBfr7ShoaLdMMwGCw+krFi
rItzAaJV3LotlaB6gHufBxCJoA/YjqXRxLHLy/mKikzNxVSvX7/iWiF6csNedfSoByEJrO7z9YiW
ekUcmOZdCntLwVmD0QW67i1WsrwURwapm/T7wU+SWY5XAWy54ESvE5oIWlvMaNejfUHRbRxEAVrI
9kcGm7EhnSmXEFtC7+kDz3uK+StVEspmDEzAlgFq5gHiJiAgmqpmQbDiZay1axr4LtjxcvIqnqEl
YAqZrMq1pWx6cfMRsWy7uIfME1TaIThxsY0l183qOHIMlM+syueGVuE5C7w8Oq+srVvgtAmaa3i4
Uoyd+sA0MtVAB4pOHk+ZSBFWuYlyIFV+Il7VZ1KCcRYFrbmGxmty6UYlK4Z5mUaxWYW9XfctUq5l
9oBA1eftcqJft1DDs8yypkGx4mTbncQsY9I6xdY7jUraqqUATnCSgsc2n3hWhM8S0fDvxFBQidue
4AzVwAOeIiqDrFyw9sWrTD1DwrB3O8uxyDrPzPEpy8RZzN20nPZEQzYbJQCXl98SnGAC28BX4gOm
OmRf+ERqnHFTY37xKoJDQGGqFWfiXzxKZVi9RpRLMDmIVCsKe/64t33BojXFsykslcT06oibIYA7
Msde2Iqha1RR7SqRbkJY44CsPpB9CWIZWXtAa+uYqFwDVQUAFtgEVkl3yYmNYGCz3gil2fEBKKde
YNkHDPe/1MiwzK+SAvAVErZYzBzRnb+oK5bKMVsziDKVTb3/AHGMm2l03n2lxqs5owy5qvKn+4gE
FR1yVVvpM0CT7WH1JVeXtHEftEiVXjH88Sv+iGU3TUtsr2OXn63EmulaPTEUac2DUUS7a0XkiWtF
kXO45a24uUoAt0dRLF7yekzPtEeriYijGmXLVrn0lFNfMsC6da3EcYDuOtL34gmjbp8y7YNi77f+
kBBnguBg0ODP/IPW3FBLBcaxKEHDhe4WLVWBcH9+pX5VLLl04WmETeT9c/7KuM6ROWwwGrxz/MXh
cGbiBUXHZtYnNUeYHBvVwiVtxGRyBhqWRNdkRYdNQUg3i4NI3kzFQxnFTJa8Z/vmBWs4GaAj23kJ
duvX7Q3tIMdTbF4jqmexrMFs9F/WCooIShkLx/kBbTc2jX+QyxBiqK2L8MvCtnJHsxEShxDAkJZV
ckBut7xLihfXUyIPEQ5mKBqUOFHT68dx2oxi+5Q8LAMS1dWDM6FwXVxAapHNPxEF5fF3FUWOReox
qh4UXXjzLUOx+Y27iswVlU0/WWQGhxmZbyOcesBQizQwxTMvrCvMKBKsFSFyf31ilzAxtt3b6P3i
iBDi+pQjRE5yRWuCky2rKV7ywA124hhRuKaHBLQi7iodRYOncc3N8TCciAA6GGMcTZRxAtE/rj4c
yjAYOWUerjEWVQHiFrscMuhyXMNmtG4ulHe3dRN1rDLVQ+RlGyj4uU0tlXAUEFf2ZYbXyuFWjl0W
RCj8MBatwUxs9YbZQA6mWssHKJlgyg4gpDuyF5GyKwDJ9IyX6Br6TmlLmuoF3sdRrJ1iAUU3mplo
syhkDxBKyWIZsCsp5JkuHQfNH+TDb59ZRrqCprqpQAelxEzB+kWhiqi0LMDBJhmFUal15A/n4ioA
NaS4kWniHLlaqUFjlJdEBxEAOnm5yS/mKwVc1AvsBRs8wyDSjOd4qLYKaryUxh6YinJ/4iRybXdM
EQuvF16S61beTMqw4cZ4gBzFeYZY3tbqW9DALMzWChPPY/3xLBtqX7orKYXpeIxIwC8UPrUB8LoB
K4baMuoQDHB3DICgiXHE3wr1jZZQV64ik1h602xVNo61zKcm28twSIzvLKAVXuDwnxGoJaqN7/sz
aVAS3YF/zDwqW0G9f5DBr45156lcUeaMldxksDWvn6x2isadH9cXUHTbr9ku3ZV54lNrvF8jC6OW
/wAMnUsBUW0Y9Io2g6TB4lbTLS57jKul4IrK2Y12l98QNgC2L3UAtk0eftE0JvXVS30W68QNk03r
z/EzJg4TCxysKKOJdGtlf30g4JyRKHNZx8xuzxqbu+otcZuLYfEGJi06ZVSx90wRa4veYUUSqPzF
xVallqsdSlXXMQULfMVg23BEweKm3czHtt8Shms+Idqt9ZRsbCtxIWOaz7SwuGDMF0dcSh3ZzOkp
qFQaN+YastHTzLcQHXBfE6UgmRZjxEqmDSnxiIGNWAyGat+a94m7D3mFL8sHc9vWFTbdxgv2FRNO
jzL0G8UrqBQXYbO+vtG75OIWiAO28RKFNOsQz0DiJhsdlRynIrkvFzFw3DnBQZ0wq3uBg1FNVZRm
Nm4uoOF3HVazK7zAW8VKaBODXpAyWsRckrwfFTJQ89SrIYeNLNc1j6w1wOJTVnEDV8EqyP5JRQ6l
gL8xVxk1RuOY/EQSunNRxAM/eLAyvLolUytpuXQNIMsZ8TU2EKc+Y9Ra1swy6F2lrjWiKXjWZQmz
blg8FxRrkuLRjOYLIAW8zILxeu5SON9xCrXw3GuuOYXFrNajwHwY4Fs1zuLiXpX7QMIfMyS7czpU
zkX0TLzd7YqCVFZS1jEOxa8xbTp1EDSVw2wKgpw8yoLpWEP7zKxYrpxA5WHvMOPRFMBoCjpghQur
INi173HZwdBK1MkpfUa5fM1KbeCRKFt5viXIXTdBWGCiwraajLQuy62QAg2qB6YgBVUKzg1mUCgu
uOcReKtyNfO8yisVJse/gnLIBFd100WzY9dxdyNM1GdCFeYAaFrtykdbArU+8lXEdNYV9PrFSbu8
zGMvUvRu+iA7SZB4gaKldkEZB45jHYaioALeXEdcFuu/SGDNrMNsF2+3H2hQg3XL0/31gUCV2f6/
SU8gvwRRTHM7xuqdTZcbXx2+xDomtYHivR1MMPGYPvUXFS4s/K7liBVFPMG96m4i6G5fuCLUe0fE
WiMFaekxzlzACVh6YZhkZlA2pc1EEfJiBN9EaAeL+YF69P76w58XXyf5LtnUMjzXPmILcVafFweY
0VyEcJ1US1xjGCUuOjMsbt3on3YgxrMMLwSqtPaOwRbjlgpZAV2uWl9YMLyaIdssTiAXThwlbVDL
+pyLhR4CBG17QtWouATg2lsoU6axLoXztlBKwuDbSl1VoeLmdOY24hCNac1fEsSub44jZS/aHhcf
EQtAcYmcrcDHtCwFgt5M/wCQjTlzcKqlp1ncVXQN1uFvbFod4px8fE0TNcS0WCT1AmO7wzBosR7h
Y7dvt4efWNIcg6liBl6IAyIAIYbnT4nkjiU5xiWaXnGeINLncKZV4iu7XcEALu4BpmFit2RUeqgN
VtAUd5iDHf1hazrqDNBzLngnEC6xe5VhXDiCNNDt5gQoFickEbYFxAus1iWeV8S80XkeXREFyWt4
iANLUwDAqgAQzIzqaWq0BXLEzgmOFwDIepmBcqmO6smcAD3C4a9oxhJehIJitiy1Y6JfkkDBlLwZ
ejOiUB9YSwmEgBzAQ4O46U8+niJwvBwxslXMZXiC1Dq8aJZSFKQvv9yxq2XBCpXg+0wqhfZMWyP3
l2x1dcxQQXQFwBDY9cZlgtVzGtrV6dQrUcmYArYXmLkadPYhJe3JzdR8wN55jTN5YzR/fuIwLpRW
/eVBKt11AIiXWTzLRAqa9bftHBfAcRySiUhsqoke0p6XqaB0taHM8WKe8y0GwZPUY1BRc7V/bhKs
GzMvBaSiDt9Q3RqtcP8AblLcjcurNXupY1yjLXFCrgpSHP6Ra1B8wgLesoU05Wg94YGxvjHXcRA4
75/VSiq3k1FtlTRaiCMqHPTn8xxl8Ha9EEIRtdj5gKpAKR6dhmV9LgxRjfHOvHiI7Bl8UmEjpCjF
239/MdYKLXaf1S4tSkctbuFBR8zB09ITgbhFcDbFASiBFAAXgxCjDG04jiUPlJlRLc3ZFRCwv2m5
vQ+Mw46OYtg4uj0iYTq/74gEclM9aPzM3lsWUL8cdxbsHMLdt0YjeoLYrEViwukNR1fcGCuJrGoI
ZdVUpgtiJm3dyrI4d6jHNHfOYUEHRv3J0Mq2z6xcr3sl09uJRlMLBLrXnuVjJUIFe/jUEbJhQNRs
rzcDO8xdSWKM+GFo4us3Ey59YQFeiq3uU+fruWCi1wVG1RzXv/XHzYuUwo4vJWeYRitXFWF1pbbX
9USikWmRtyVFacJyiC0oo24uUuOVolUHRxNtJ5ZgNFmbuBfXqhBcA5hw3iYuBpt3cSgkOHLoOWUN
kJzECsekVQOEiKGc8R4ozjdbhUNeJZJVuK94Gg76lVa7xR4lgCha1MVOMVuBTaBdW8SorrEYtcuG
C257gW0DSb1NjxqUO34lSnCxU3SsMQuKekVIu814ijLzDWXfE56mFmrIIwTtqauWo3nXvmIchc5i
VR5iGLybeJhEtv7xMHW4mhYVWo4PeCqu8S8zcvT9cfmGBqC6rWp9RiGm7tgIX8x48sxVaOluP+49
4NgKvfJb+JjtgdH97QRd6drNJNGQOP652C9ZlaDRhl1Uu9Dt+8PKku6IuvzChnbcShA2X/fEpzQH
N1m7gAwpq2cf1zKQHnmFscPMABdKp+sHncFQKshzUeoo+cajKLC0DKCGcAdefrESF5JNf5K/bBWh
QO6NyNDDm9Nb/cTvN6jABBTcQXeOBu5lg20Hl6lBAarl/wCy0g0bqO/ErINY94ot8KiYWPCLXIYV
ofWBUQNXg8Ru0hglEftpq3ETKZ3GRucW3xHIF+EmC7iThnHtUBQ1HQuu8fX3jQHU0PTVcV9InB2t
i1YBeTe/PwNRZ25YDCktFMvTHl0Cy3+Juglsa88xzRdKYiuLL8RQxa6l7yN3Cld7KX8RsA1k01Ds
IL4zMmAyNOomdepjEXOLhOTXtNgLErVYisSkGAuo0IImxev3hbJ1FsGX8oHQsutDMyBZmZwTzmWC
tzArmHXioZwZqWLYwcSqd8EyQqKdbh1Kzqyessw84lUB3NmvUjWVqLfacZxXU2/2Z4Zc4iMNdTKp
KMsWrONXTAWMZeom8xVk7lVtE3AuyVdGqQfMYMAyt8f1/Mwbt3RkQljdtZHUsuJTXcusTBhn6QAu
nDFY0G4jEJ1AFKxsim61mPnEY2J94rjVOIu8L5SUuSn1ic288xYmLubC85lXbUK1KbTvEDHrBncL
V8aiHLnfmEWVVOFQpW2dxEQA8yxqvRgBBv0gLWi4AKsWKBWK4zLWwthYUS3ZBIpj8xdUlHcAYr2I
Ahn68xAt31xAreTfMtSEXLmFXKOTwMKF+pUVjTgUCXChdf8AjTG+ZkzDa2kNRUV/M0I+YDHhHXiC
Sqs241DahOIPFzWY9swArGyohACuXQ84iWDWDcxZ5aIlPGpZXnWX+8TY6xBZNSt2FeJtM1FMNwLw
3iEZhBx3Y/NRYVBdreMtQegvFuWHeUUrXnqEYIqTaXlvuBMZXZUsrLnCwWEwcZ3ERbX61Bul283L
k7rH98QcBc5GAs2eUJiibwxFWa4gIlj2jobFZ3Do5GU/MMBNfH9iPAcuReI6TXHX9xBhUlthviDj
Ftd2yupa44hui2RwzYrTE4I2quKDcVqioX7I5UVcLHFzbAEbaymiK9ZeIKBnuCDlG6ax55gui1oF
EuLQN8pZBDq46kqPMQ5K4DcAM1TuWzttDjETHkAC3Tt1/wAti5RDsWfWsda/DL4EbEfd5ZaLVbnA
P9U2bcheT1zKkgXgPQ7Zdy+vl7XOvwgrUaDf1/rjTSgwpNIYw0QyrDaOD9y9CG+jxXrKyHco/wCR
hTjPjxBLymDJLVj5YPddp/f25jMivrFFpENwFCkGzFQy7VxEqnXrMgIYb65gsVktKLKurxEUNpin
qAZ3iWmNblMjc2BwVFFC8XCyZ+kVS1f4gXxCt24KmTOq78TKHc2iUji5VAGLhaM4iuojZW5mxuFm
AgQpw3KshytRxBpkYt2hkcV1MXqaKUOpSqrVqwlFTIK3Naja2Rlh0kMLgWGuP77wbaGoPEKXWNwG
BqlV5u4CpxUITUZOjqMbEcO4FJi/MbCxzMvJuFKBjTzLUcYxvcQGrc74jlZHJ+lsQoQt3RHaAzmy
BhX6wab4g8QpnSG2XWyU38xo5UwLGySwtl5YaOfiBgW+alEXy/mVBe9VGhwblog8ZWpRBLlItv1j
ux94FqycwVgd4OpaKXk8RwYpc5lCmWynh7lAsFjVC51KPLXrEWjOeZlHLqZUOzcyLVWsxDGjV8DF
NaLy0ogrjhbd+keSca3EcIWiOW8lIfFEKxfqRtbndxqryRaWEKjR7otFy7L8RNfKdkboDBkm3tKo
A9YClALeZYALTXmJHtzDL1mW6Jp6uiXHw/ZavpDQDKsusH7+UYt7Bu6CiI5HbxMUaLKaK1UAvZdl
MA3eeI6l3WxEOFLuZSCK3C5HtGYLYs4iRzl5i6tspz/dRAi/7IdzKwDNtv7I+UOs/SOPg+WIbG1z
+JsEyW3KBsJzcvS6SjEYBs2mP5hPFmPFq41sHq8QIhm1BW7xCUAt2bL+JetwXuOZaNlcxeG1YI4Q
U1K7dkSAx8cxVgxGVL28wg8J6SrWmsxAocuE8THkTkP0+PmU7kKpitu/Q5+e970lwqYXg746lFIl
jv8AqjRRC8mdEDVZWCkOBAD3d3/E5QUsFg48vsy8fLKlB4gZnHvEq2aLtQH1YWGmgBfua9X4hqnC
rCh68fWALVU4dfOX1j8w88soob8GgmRAHleYMhJY5eCOVl2kINOjTEU8bgbgC9YlAWBLz3L+hqFa
7IyZYzfiAklE34Znm6ghS3vuOSs1zEXQwwKQ8y1WsxKKqvWC2Yexv4ILRvB5iW3mIudF0Q5K6PtK
xAEXqAQdvMw9AP8AIDiLi7JRLE33NoHJuX5YjAuabqCoiWcxAUKbHmNwLdSg6RuZq2IZhWTjT/4B
wtxmIhn2ndiLuokIOGPIUplNNy3ihlAjwaaiJUpwwEO7EDa6HNOYjjAcMrQdXmPN0A4viUhq2Amy
DefeZq5zVRWZksZvcTQG+ajQAHvFpv6yyLKzUsYRUoOeMcxK4Rq7xXHpA+25k1lYmbDGc8/1QGTL
wThvMNELKsuG+KiV2rUACvWIwFfeCq3mOFXUE4q6OyKlf2iGDJkzUNKOeLlyIAOIgy56xAA47qBy
Nh4hsWmbdHY5+JSJJ5SN7reDmpx2Bs5Nxtq/xNlYNkLTenESgPsmXkmKTJEiuTGSbHXjJClwRzlU
pUBaWY5lbKcCVAVY5wWXDXMag9ir01BhgDwoVVX0E3NY9INhGu61BbW0BqZzK4vbuLOyJV+nmNNy
oC4Xm4TUs6xuEgivCjpMC1xShfs/SAMitH0M+0AWhG2r/cC4jG9bK+0WnBWcf3mA1+gmmh11B0Nr
KYgHhiQ3Iw2P9qevLazBXeGTGYJfYZ9oWagcvpn9wpgHLKRDfN5hTQcYCGfpFapeLUiIaZWEagPF
3OdxFyp6LCWggvjfpMvUVddY02Ct09xJnHWvxC41LqixPWMpILWnEcU1auXioNIM4KczOuEG8oWm
cO7iZhri5drFqiUmwNoces5mEvBqOc9CpqJ4ZGcoNbxs0p8+sPQOhlNfN99zbopYquA7xtlioYHI
1rjODUFppdjEvDn1iZSmlNrm/wB+YpXoCaxKoA4O/BN8gbC+2pTLFW2D3/sTicMlMX3DKYzaHB/f
aEgBvEqvPvCUzylQOjvywwWt8gqu3dwke8pVzaeuL6g67MLr+ZfaKXSmD5xGYYxYWniKAKDZoIT0
sF5NfEZFGrVbTEbMZDowRavAq+iln0Y2vcG3zNiSoZXraDeZ2ZS1iDD5xKpUCnu0osM7XiCqbqrE
KU7QbAygaJpHGJRCjqyqmFTr0oIlOvTlxgcMPcH53qgfZXcKVdro5RvzbXaDmfejSZtxnjt3ePSa
wgMuX4xQkzV44coqqjnJB0QRrKopsxcRQiDwkyaSPcoGqzDpwm8L3uFDkuWWGmNchmADW0Ebyekq
4F+vECr66lFNwyG/EopxuICJxLBi41HANV3LC8I428xRIZ8xcSjk7mEwe0TkU69IKc3EMhb5gBux
euYK59F/39cA2imczPbbBWtMUq7YFVqcYhTrusfWDyM7zBQVPMziy6RFx49JgoZ/yAGQ3BWEK4al
WsV5l8cnKpdKb8Qwcr7jr2e4vYBzWoQaDbzCiFh4xC7XaaYWS44ITa07CWWrcESLcF1ApH2nK+oN
WQhdBaCWAputmJgQpCDbRdg8xlRR0Aa+Z//Z
B64
cat > "$WALL_DIR/petrel-desktop.svg" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="1920" height="1080" viewBox="0 0 1920 1080"><defs><linearGradient id="void" x1="1250" y1="0" x2="1920" y2="0" gradientUnits="userSpaceOnUse">
    <stop offset="0" stop-color="#2A281F"/><stop offset="0.35" stop-color="#17140F"/><stop offset="1" stop-color="#0A0907"/></linearGradient>
  <linearGradient id="seam" x1="1250" y1="0" x2="1389" y2="0" gradientUnits="userSpaceOnUse">
    <stop offset="0" stop-color="#fff"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></linearGradient>
  <mask id="fade" maskUnits="userSpaceOnUse" x="0" y="0" width="1920" height="1080"><rect width="1920" height="1080" fill="url(#seam)"/></mask><radialGradient id="vig" cx="700" cy="560" r="1250" gradientUnits="userSpaceOnUse"><stop offset="0.45" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity="0.5"/></radialGradient><radialGradient id="candle" cx="1655" cy="470" r="330" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#FFB000" stop-opacity="0.09"/><stop offset="1" stop-color="#FFB000" stop-opacity="0"/></radialGradient><radialGradient id="eye" r="1"><stop offset="0" stop-color="#FFD27A" stop-opacity="0.95"/><stop offset="0.4" stop-color="#FFB000" stop-opacity="0.45"/><stop offset="1" stop-color="#FFB000" stop-opacity="0"/></radialGradient><filter id="bloom" x="-10%" y="-10%" width="120%" height="120%"><feGaussianBlur stdDeviation="6"/></filter></defs><rect width="1920" height="1080" fill="url(#void)"/><g mask="url(#fade)"><image xlink:href="painting.jpg" href="painting.jpg" width="1389" height="1080"/></g><rect width="1920" height="1080" fill="url(#vig)"/><rect width="1920" height="1080" fill="url(#candle)"/><g transform="translate(1414.8 225.5) scale(0.4804)"><path d="M377.75 126.25 L369.00 129.25 L362.50 132.00 L355.00 135.75 L346.25 141.00 L338.00 147.00 L331.00 153.00 L324.50 159.50 L319.75 165.25 L325.50 171.50 L331.75 180.25 L334.25 184.50 L339.25 195.25 L341.75 202.75 L343.75 211.50 L345.00 224.00 L344.75 231.50 L356.50 232.00 L368.50 234.25 L379.50 238.00 L389.00 242.75 L396.00 247.25 L400.25 250.50 L409.25 259.00 L415.75 267.00 L421.25 275.75 L424.75 283.00 L428.50 293.75 L430.50 303.25 L431.25 309.25 L431.25 313.75 L431.50 314.00 L431.25 323.00 L429.75 333.50 L428.00 340.25 L424.00 351.00 L420.00 358.75 L415.75 365.25 L409.50 373.00 L403.50 379.00 L397.75 383.75 L392.00 387.75 L380.75 393.75 L369.50 397.75 L360.50 399.75 L354.25 400.50 L350.75 400.50 L350.50 400.75 L339.50 400.50 L333.25 399.75 L326.00 398.25 L313.50 394.00 L307.25 391.00 L301.25 387.50 L295.25 383.25 L291.00 379.75 L286.25 375.25 L279.75 367.75 L275.50 361.75 L272.50 356.75 L268.75 349.00 L266.00 341.50 L264.25 335.00 L262.75 326.50 L262.50 321.25 L262.25 321.00 L262.25 314.00 L262.00 314.25 L253.00 314.25 L243.25 313.25 L235.00 311.50 L225.75 308.50 L215.00 303.50 L210.00 300.50 L203.00 295.50 L195.75 289.00 L190.25 293.75 L181.50 302.75 L174.50 311.50 L169.50 319.00 L164.00 329.00 L160.25 337.50 L156.50 348.50 L154.00 359.25 L152.50 369.75 L152.25 377.25 L152.00 377.50 L152.00 385.00 L152.25 385.25 L152.25 389.75 L153.00 397.00 L154.75 407.00 L156.50 414.00 L160.25 425.00 L165.00 435.50 L168.00 441.00 L172.75 448.50 L181.50 459.75 L190.75 469.00 L182.50 477.50 L178.25 482.50 L174.25 487.75 L169.75 494.50 L166.00 501.00 L162.00 509.25 L159.00 516.75 L156.00 526.25 L154.00 535.00 L152.75 543.25 L152.50 548.25 L152.25 548.50 L152.25 553.25 L152.00 553.50 L152.00 561.00 L152.25 561.25 L152.50 568.75 L154.00 579.25 L156.25 589.00 L158.00 594.75 L162.50 606.25 L166.50 614.25 L173.00 624.75 L178.00 631.50 L185.00 639.50 L191.75 646.00 L195.50 649.25 L196.00 649.25 L200.75 644.75 L210.25 637.75 L215.75 634.50 L225.50 630.00 L233.75 627.25 L242.75 625.25 L251.00 624.25 L262.25 624.25 L262.50 614.25 L264.50 602.25 L268.50 590.00 L273.75 579.50 L276.75 574.75 L281.25 568.75 L289.50 560.00 L298.50 552.75 L308.00 547.00 L319.00 542.25 L330.00 539.25 L341.25 537.75 L352.25 537.75 L359.50 538.50 L368.75 540.50 L378.50 544.00 L388.75 549.50 L397.75 556.25 L404.25 562.50 L409.75 569.00 L414.50 575.75 L419.00 583.50 L423.00 592.00 L427.25 603.75 L429.25 611.00 L431.50 622.25 L433.25 637.00 L433.50 643.75 L433.75 644.00 L433.75 650.25 L434.00 650.50 L434.00 664.50 L433.75 664.75 L433.50 674.75 L432.25 687.00 L429.00 705.25 L426.00 716.50 L423.75 723.25 L419.75 733.00 L416.25 740.00 L412.75 746.00 L407.50 753.50 L404.00 757.75 L398.50 763.50 L392.75 768.50 L385.25 773.75 L380.50 776.50 L374.25 779.50 L364.50 783.00 L358.75 784.50 L352.50 785.75 L344.75 786.50 L345.00 794.00 L343.75 806.50 L341.75 815.25 L339.25 822.75 L337.25 827.50 L331.75 837.75 L326.50 845.25 L319.75 853.00 L324.50 858.50 L335.25 868.75 L343.00 874.75 L355.00 882.25 L366.50 887.75 L377.00 891.50 L387.75 894.25 L396.75 895.75 L404.75 896.25 L405.00 896.50 L418.75 896.50 L419.00 896.25 L425.00 896.00 L439.50 893.50 L453.50 889.25 L466.50 883.50 L474.00 879.25 L480.50 875.00 L491.75 866.00 L499.75 858.00 L511.75 869.25 L519.25 875.00 L525.75 879.25 L533.25 883.50 L539.50 886.50 L546.25 889.25 L555.50 892.25 L566.25 894.75 L574.75 896.00 L580.75 896.25 L581.00 896.50 L594.75 896.50 L608.00 895.00 L622.00 891.75 L628.75 889.50 L637.25 886.00 L647.00 881.00 L656.75 874.75 L663.00 870.00 L668.75 865.00 L675.25 858.50 L680.00 852.75 L674.25 846.50 L668.00 837.75 L665.50 833.50 L660.50 822.75 L658.00 815.25 L655.75 804.75 L655.00 798.25 L655.00 794.25 L654.75 794.00 L655.00 786.50 L650.75 786.25 L644.50 785.25 L637.00 783.50 L630.00 781.25 L622.75 778.25 L617.00 775.25 L607.00 768.50 L598.50 760.75 L594.25 756.00 L589.50 749.75 L583.50 740.00 L580.00 733.00 L577.25 726.50 L572.25 711.25 L569.25 698.00 L567.00 682.75 L566.50 674.75 L566.25 674.50 L566.25 670.75 L566.00 670.50 L566.00 664.25 L565.75 664.00 L566.00 644.50 L566.25 644.25 L566.50 637.00 L568.00 624.00 L570.00 613.25 L571.50 607.25 L574.50 597.75 L576.75 592.00 L580.75 583.50 L584.00 577.75 L587.25 572.75 L592.00 566.50 L595.75 562.25 L602.00 556.25 L607.00 552.25 L613.00 548.25 L621.25 544.00 L625.00 542.50 L632.00 540.25 L640.25 538.50 L647.50 537.75 L658.50 537.75 L669.75 539.25 L676.00 540.75 L682.75 543.00 L689.25 545.75 L696.25 549.50 L703.00 554.00 L708.00 558.00 L715.25 565.00 L719.50 570.00 L723.00 574.75 L727.00 581.25 L731.25 590.00 L734.00 597.75 L735.50 603.25 L737.00 612.00 L737.25 617.00 L737.50 617.25 L737.50 624.25 L748.75 624.25 L757.00 625.25 L766.00 627.25 L774.25 630.00 L784.00 634.50 L789.50 637.75 L797.50 643.50 L803.75 649.25 L804.25 649.25 L811.00 643.25 L817.75 636.25 L826.25 625.50 L831.25 617.75 L837.25 606.25 L841.50 595.50 L843.50 589.00 L845.75 579.25 L847.25 568.75 L847.50 561.25 L847.75 561.00 L847.75 553.25 L847.50 553.00 L847.50 548.50 L847.25 548.25 L847.00 543.25 L844.75 530.25 L842.75 522.75 L839.75 514.00 L833.50 500.50 L827.25 490.25 L819.00 479.50 L809.00 469.25 L816.25 462.00 L821.00 456.50 L825.25 451.00 L830.25 443.50 L834.75 435.50 L837.50 429.75 L840.00 423.75 L843.25 414.00 L845.50 404.75 L847.00 395.00 L847.50 390.00 L847.50 385.50 L847.75 385.25 L847.75 377.25 L847.50 377.00 L847.25 369.75 L846.00 360.50 L844.00 351.25 L842.25 345.25 L840.00 338.75 L836.00 329.50 L831.75 321.50 L827.00 314.00 L823.00 308.50 L816.25 300.50 L809.50 293.75 L804.00 289.00 L798.00 294.50 L789.75 300.50 L784.75 303.50 L774.00 308.50 L764.75 311.50 L756.50 313.25 L746.75 314.25 L737.50 314.25 L737.50 321.00 L737.25 321.25 L737.00 326.50 L734.75 338.00 L731.00 349.00 L726.25 358.50 L719.25 368.75 L711.75 377.00 L702.50 384.75 L693.00 390.75 L682.50 395.50 L674.75 398.00 L666.50 399.75 L656.75 400.75 L645.50 400.50 L636.50 399.25 L628.50 397.25 L619.00 393.75 L607.75 387.75 L602.00 383.75 L596.00 378.75 L590.25 373.00 L586.25 368.25 L582.25 362.75 L578.50 356.50 L574.25 347.50 L571.75 340.25 L570.25 334.50 L569.00 327.50 L568.50 323.00 L568.25 314.00 L568.50 313.75 L568.75 306.75 L570.25 297.75 L571.75 292.00 L575.00 283.00 L578.50 275.75 L581.00 271.50 L586.25 264.00 L590.75 258.75 L595.75 253.75 L600.75 249.50 L608.25 244.25 L612.50 241.75 L620.25 238.00 L626.25 235.75 L632.25 234.00 L639.50 232.50 L646.00 231.75 L655.00 231.50 L654.75 224.00 L656.00 211.50 L658.00 202.75 L660.50 195.25 L662.25 191.00 L668.00 180.25 L673.25 172.75 L680.00 165.25 L675.25 159.50 L668.50 152.75 L660.50 146.00 L652.75 140.50 L644.75 135.75 L633.25 130.25 L622.00 126.25 L613.25 124.00 L603.25 122.25 L595.25 121.75 L595.00 121.50 L580.75 121.50 L580.50 121.75 L574.50 122.00 L561.25 124.25 L554.50 126.00 L546.25 128.75 L539.50 131.50 L532.75 134.75 L524.50 139.50 L519.25 143.00 L508.00 152.00 L500.00 160.00 L488.00 148.75 L480.50 143.00 L473.25 138.25 L467.00 134.75 L460.25 131.50 L451.50 128.00 L445.25 126.00 L438.50 124.25 L425.25 122.00 L419.25 121.75 L419.00 121.50 L404.75 121.50 L404.50 121.75 L396.50 122.25 L390.25 123.25Z M327.25 855.75 L328.25 855.50 L334.25 856.25 L341.75 856.50 L342.00 856.75 L348.75 856.75 L349.00 857.00 L359.25 856.75 L369.25 855.75 L378.50 854.25 L394.75 850.25 L402.75 847.50 L410.00 844.50 L419.50 839.75 L425.75 836.00 L432.00 831.75 L439.00 826.25 L443.00 822.75 L450.25 815.50 L460.50 803.00 L469.25 789.50 L476.25 776.00 L483.25 759.00 L489.50 739.00 L493.75 720.75 L497.50 698.25 L499.75 677.75 L500.25 678.00 L500.75 685.50 L502.50 700.00 L506.75 724.25 L510.75 740.75 L516.50 759.00 L520.50 769.25 L523.75 776.50 L531.25 790.75 L540.00 804.00 L549.50 815.50 L556.75 822.75 L560.75 826.25 L567.75 831.75 L574.00 836.00 L580.25 839.75 L589.75 844.50 L597.00 847.50 L609.25 851.50 L621.25 854.25 L637.50 856.50 L650.75 857.00 L651.00 856.75 L657.75 856.75 L658.00 856.50 L665.50 856.25 L671.50 855.50 L672.50 855.75 L665.75 862.50 L656.75 870.00 L647.50 876.25 L636.25 882.25 L625.75 886.50 L614.75 889.75 L604.25 891.75 L597.50 892.50 L594.00 892.50 L593.75 892.75 L582.00 892.75 L568.25 891.25 L554.50 888.00 L542.75 883.75 L529.00 876.75 L519.25 870.25 L511.00 863.50 L502.00 854.50 L500.00 852.00 L488.75 863.50 L481.50 869.50 L470.75 876.75 L459.25 882.75 L452.00 885.75 L445.25 888.00 L437.75 890.00 L426.50 892.00 L418.00 892.50 L417.75 892.75 L406.00 892.75 L405.75 892.50 L397.50 892.00 L391.00 891.00 L377.75 887.75 L367.50 884.00 L357.50 879.25 L346.50 872.50 L336.25 864.50Z M655.50 471.00 L655.75 471.25 L661.75 471.25 L662.00 471.50 L665.25 471.50 L672.75 472.25 L685.50 474.50 L695.25 477.00 L704.50 480.00 L716.00 484.75 L730.25 492.25 L741.25 499.50 L752.00 508.00 L758.50 514.00 L765.00 520.75 L771.00 527.75 L775.75 534.00 L784.00 546.75 L790.25 558.75 L795.75 572.25 L800.25 587.75 L803.00 603.00 L803.75 610.25 L803.75 614.00 L804.00 614.25 L804.00 630.25 L803.75 630.50 L803.25 639.50 L802.50 642.75 L797.00 638.25 L788.25 632.50 L780.00 628.25 L774.50 626.00 L766.75 623.50 L759.00 621.75 L749.50 620.50 L741.50 620.25 L741.25 620.00 L741.00 613.50 L739.75 605.00 L738.00 597.75 L735.75 591.00 L732.75 584.00 L730.00 578.75 L725.25 571.25 L722.25 567.25 L717.75 562.00 L713.25 557.50 L706.75 552.00 L699.50 547.00 L694.75 544.25 L688.00 541.00 L682.25 538.75 L675.75 536.75 L667.75 535.00 L662.25 534.25 L646.25 534.00 L639.75 534.75 L633.25 536.00 L624.75 538.50 L619.75 540.50 L612.75 544.00 L603.25 550.25 L599.00 553.75 L593.50 559.00 L588.25 565.00 L584.50 570.00 L578.00 580.50 L572.50 592.25 L567.75 606.50 L566.25 612.50 L564.25 623.25 L562.25 643.25 L562.00 666.25 L562.25 666.50 L562.25 671.50 L562.50 671.75 L562.50 675.25 L563.50 685.50 L564.75 694.50 L566.50 703.75 L570.00 717.25 L572.50 724.75 L576.25 734.00 L580.50 742.50 L586.75 752.50 L590.50 757.50 L596.50 764.25 L602.75 770.00 L609.00 774.75 L616.75 779.50 L621.75 782.00 L630.50 785.50 L636.25 787.25 L645.25 789.25 L649.75 789.75 L651.00 790.25 L651.00 795.25 L652.00 805.50 L654.25 816.00 L656.25 822.25 L658.75 828.50 L662.50 836.00 L666.50 842.50 L669.75 847.00 L673.00 850.75 L673.25 851.50 L661.25 852.75 L646.25 853.25 L646.00 853.00 L641.25 853.00 L629.25 851.75 L617.00 849.50 L610.00 847.75 L601.25 845.00 L594.75 842.50 L581.00 835.75 L570.50 829.00 L559.75 820.25 L551.75 812.25 L547.00 806.75 L540.25 797.75 L536.50 792.00 L532.25 784.75 L527.50 775.50 L520.75 759.50 L517.00 748.50 L514.00 738.25 L510.00 721.25 L506.00 697.50 L503.50 673.75 L502.75 659.00 L502.50 658.75 L502.50 653.75 L502.25 653.50 L502.25 646.75 L502.00 646.50 L501.75 617.00 L502.00 616.75 L502.00 612.00 L502.25 611.75 L502.75 604.00 L504.25 594.25 L505.75 587.25 L508.25 578.00 L510.50 571.25 L515.75 558.50 L522.00 546.50 L530.50 533.50 L539.75 522.00 L550.00 511.50 L561.25 502.00 L572.75 494.00 L582.75 488.25 L591.50 484.00 L598.75 481.00 L613.25 476.25 L628.25 473.00 L640.50 471.50 L652.75 471.25 L653.00 471.00 L655.25 471.25Z M617.00 471.00 L617.25 471.25 L617.00 471.50 L606.50 474.25 L593.50 479.00 L587.25 481.75 L574.00 488.75 L565.00 494.50 L553.50 503.25 L547.00 509.00 L539.75 516.25 L532.75 524.25 L527.00 531.75 L522.25 538.75 L516.50 548.50 L512.00 557.50 L508.00 567.00 L504.25 578.00 L502.00 586.50 L501.75 586.25 L501.75 527.25 L502.00 527.00 L502.25 522.00 L504.25 513.00 L507.50 504.75 L511.00 498.50 L516.50 491.25 L523.75 484.25 L530.50 479.50 L539.00 475.25 L547.75 472.50 L553.50 471.50 L559.25 471.25 L559.50 471.00Z M382.50 471.25 L382.75 471.00 L440.25 471.00 L448.00 471.75 L455.75 473.50 L462.50 476.00 L471.25 480.75 L477.75 485.75 L484.75 493.00 L490.25 501.00 L494.00 508.75 L495.50 513.00 L497.00 519.00 L498.00 527.00 L498.00 586.25 L497.75 586.50 L497.50 586.25 L496.00 579.75 L494.00 573.25 L489.75 562.00 L481.00 544.50 L474.00 533.50 L469.00 526.75 L460.00 516.25 L452.75 509.00 L446.25 503.25 L438.25 497.00 L428.25 490.25 L419.50 485.25 L409.25 480.25 L402.50 477.50 L393.25 474.25Z M344.25 471.00 L344.50 471.25 L346.75 471.00 L347.00 471.25 L359.25 471.50 L371.50 473.00 L386.50 476.25 L401.00 481.00 L411.50 485.50 L420.25 490.00 L427.00 494.00 L439.50 502.75 L449.75 511.50 L460.00 522.00 L470.00 534.50 L477.75 546.50 L484.25 559.00 L489.25 571.25 L491.75 578.75 L494.25 588.25 L495.75 595.50 L497.00 604.00 L497.75 611.75 L497.75 616.50 L498.00 616.75 L497.75 647.00 L497.50 647.25 L497.50 653.50 L497.25 653.75 L496.50 670.50 L493.75 697.50 L490.25 718.75 L485.75 738.25 L480.00 756.75 L474.00 771.75 L469.00 782.00 L464.50 790.00 L457.00 801.25 L448.00 812.25 L440.00 820.25 L434.50 825.00 L427.50 830.25 L418.75 835.75 L405.00 842.50 L398.50 845.00 L389.75 847.75 L380.50 850.00 L370.50 851.75 L358.50 853.00 L353.75 853.00 L353.50 853.25 L338.50 852.75 L326.50 851.50 L326.75 850.75 L330.00 847.00 L333.25 842.50 L337.25 836.00 L341.00 828.50 L343.50 822.25 L345.50 816.00 L347.75 805.50 L348.75 795.25 L348.75 790.25 L350.00 789.75 L354.50 789.25 L363.50 787.25 L369.25 785.50 L378.00 782.00 L383.00 779.50 L390.75 774.75 L397.00 770.00 L403.50 764.00 L409.25 757.50 L413.00 752.50 L417.25 746.00 L421.50 738.25 L427.25 724.75 L429.75 717.25 L433.25 703.75 L436.00 687.75 L437.25 675.25 L437.50 666.50 L437.75 666.25 L437.50 643.25 L435.75 625.00 L433.50 612.50 L431.75 605.50 L427.75 593.50 L421.75 580.50 L415.25 570.00 L411.50 565.00 L406.25 559.00 L400.75 553.75 L396.50 550.25 L387.50 544.25 L380.00 540.50 L375.00 538.50 L366.50 536.00 L360.00 534.75 L353.50 534.00 L337.50 534.25 L332.00 535.00 L324.00 536.75 L317.50 538.75 L311.75 541.00 L305.00 544.25 L300.25 547.00 L293.00 552.00 L286.50 557.50 L282.25 561.75 L277.50 567.25 L274.50 571.25 L269.75 578.75 L267.00 584.00 L264.00 591.00 L262.00 597.00 L260.00 605.00 L258.75 613.50 L258.50 620.00 L258.25 620.25 L250.25 620.50 L240.75 621.75 L231.25 624.00 L225.25 626.00 L219.75 628.25 L211.50 632.50 L202.75 638.25 L197.25 642.75 L196.50 639.50 L196.00 630.50 L195.75 630.25 L195.75 614.50 L196.00 614.25 L196.00 610.25 L197.00 601.25 L199.75 586.75 L201.75 579.25 L204.75 570.25 L209.75 558.25 L213.25 551.25 L218.00 543.00 L227.00 530.00 L234.75 520.75 L245.25 510.25 L252.25 504.25 L258.50 499.50 L269.50 492.25 L283.75 484.75 L296.00 479.75 L304.50 477.00 L314.25 474.50 L329.25 472.00 L337.75 471.50 L338.00 471.25 L344.00 471.25Z M499.75 424.25 L500.25 424.50 L500.25 425.25 L503.25 433.50 L507.00 440.75 L512.75 448.75 L518.00 454.25 L523.75 459.00 L531.25 463.75 L536.50 466.25 L545.00 469.25 L537.50 471.75 L532.00 474.25 L525.00 478.50 L519.00 483.25 L513.75 488.50 L509.75 493.50 L507.25 497.25 L502.75 506.00 L500.00 514.25 L499.50 513.75 L497.00 506.00 L492.50 497.25 L487.50 490.25 L480.50 483.00 L474.75 478.50 L467.75 474.25 L461.00 471.25 L454.75 469.25 L455.50 468.75 L460.75 467.25 L468.50 463.75 L475.00 459.75 L481.50 454.50 L487.00 448.75 L492.75 440.75 L496.75 433.00Z M511.25 379.50 L511.75 380.00 L516.00 389.00 L520.75 397.25 L526.00 405.25 L530.25 411.00 L536.00 418.00 L542.00 424.50 L548.75 431.00 L555.75 437.00 L563.75 443.00 L572.50 448.75 L579.50 452.75 L588.50 457.25 L603.00 463.00 L617.00 467.00 L616.75 467.25 L556.50 467.25 L547.00 465.75 L537.50 462.50 L530.25 458.75 L523.25 453.75 L515.50 446.00 L510.00 438.25 L505.50 429.00 L504.00 424.50 L502.50 418.00 L501.75 411.25 L501.75 395.75 L507.50 386.50Z M492.25 386.50 L498.00 395.75 L498.00 411.25 L497.75 411.50 L497.50 416.50 L495.75 424.50 L494.25 429.00 L490.50 437.00 L487.00 442.50 L484.25 446.00 L476.50 453.75 L469.50 458.75 L464.00 461.75 L456.25 464.75 L452.75 465.75 L443.25 467.25 L383.00 467.25 L382.75 467.00 L396.75 463.00 L411.25 457.25 L420.25 452.75 L427.25 448.75 L436.00 443.00 L444.00 437.00 L451.00 431.00 L458.25 424.00 L463.75 418.00 L469.50 411.00 L473.75 405.25 L479.00 397.25 L483.75 389.00 L488.00 380.00 L488.50 379.50Z M807.00 296.75 L815.75 305.75 L822.50 314.25 L827.75 322.25 L834.00 334.25 L838.25 345.25 L841.50 357.25 L843.25 368.00 L843.50 373.00 L843.75 373.25 L843.75 380.25 L844.00 380.50 L843.50 392.25 L841.50 405.25 L838.25 417.25 L834.00 428.25 L827.75 440.25 L820.25 451.25 L813.75 459.00 L806.50 466.25 L803.00 469.25 L811.00 476.50 L819.75 486.50 L827.50 497.75 L833.00 508.00 L837.25 518.25 L839.75 526.00 L841.25 532.00 L843.25 544.00 L843.50 549.00 L843.75 549.25 L843.75 556.25 L844.00 556.50 L843.50 568.00 L841.75 580.00 L839.25 590.00 L834.50 603.00 L829.00 614.00 L822.25 624.50 L815.25 633.25 L807.00 641.50 L806.75 640.25 L807.50 635.00 L807.75 625.25 L808.00 625.00 L807.75 613.00 L806.00 597.25 L803.00 583.00 L799.25 570.75 L794.00 557.75 L786.25 543.00 L778.50 531.25 L772.50 523.50 L767.50 517.75 L757.50 507.75 L748.00 499.75 L734.75 490.50 L720.75 482.75 L708.00 477.25 L694.25 472.75 L678.25 469.25 L679.25 468.75 L683.25 468.25 L693.00 466.00 L707.75 461.25 L720.00 456.00 L727.75 452.00 L735.00 447.75 L747.25 439.25 L758.50 429.75 L769.00 419.00 L778.25 407.50 L785.75 396.25 L793.50 381.75 L799.75 366.25 L803.50 353.50 L806.00 341.25 L807.75 325.50 L808.00 313.50 L807.75 313.25 L807.50 303.50 L806.75 298.25Z M192.75 296.75 L193.00 298.25 L192.25 303.50 L192.00 313.25 L191.75 313.50 L192.00 313.75 L191.75 314.75 L192.00 325.25 L193.50 339.50 L195.25 349.00 L197.00 356.25 L201.00 369.00 L206.25 381.75 L212.25 393.25 L216.50 400.25 L221.50 407.50 L230.75 419.00 L241.00 429.50 L252.50 439.25 L264.75 447.75 L272.00 452.00 L279.75 456.00 L292.00 461.25 L306.75 466.00 L314.00 467.75 L320.50 468.75 L321.50 469.25 L305.50 472.75 L291.75 477.25 L278.00 483.25 L265.00 490.50 L251.75 499.75 L242.25 507.75 L232.25 517.75 L227.25 523.50 L221.25 531.25 L214.25 541.75 L210.50 548.25 L206.00 557.25 L200.50 570.75 L196.75 583.00 L194.25 594.25 L192.25 609.50 L191.75 623.50 L192.00 623.75 L192.25 635.00 L193.00 640.25 L192.75 641.50 L184.50 633.25 L178.25 625.50 L170.75 614.00 L166.25 605.25 L162.75 596.75 L160.00 588.25 L157.75 578.50 L156.00 564.75 L156.00 549.50 L157.75 535.75 L160.75 523.50 L164.75 512.50 L170.50 500.75 L177.75 489.50 L185.00 480.50 L190.25 475.00 L196.75 469.25 L193.25 466.25 L186.00 459.00 L182.50 455.00 L176.75 447.50 L170.00 436.75 L164.25 424.75 L160.25 413.25 L157.50 401.25 L156.00 389.00 L156.00 373.50 L157.25 362.75 L160.25 349.25 L163.75 339.00 L170.00 325.75 L176.75 315.00 L184.00 305.75Z M620.25 169.00 L622.00 172.50 L623.75 179.00 L623.75 186.25 L623.25 189.00 L621.75 193.50 L619.25 198.00 L617.75 200.00 L614.00 203.75 L610.50 206.25 L605.75 208.50 L601.00 209.75 L594.00 210.00 L589.75 209.25 L586.00 208.00 L580.00 204.50 L576.00 200.75 L572.75 196.25 L570.75 192.00 L570.25 189.75 L575.00 186.50 L583.00 182.00 L583.50 182.25 L584.00 184.00 L585.50 186.50 L587.75 188.75 L589.75 190.00 L593.00 191.00 L596.75 191.00 L600.50 189.75 L602.00 188.75 L604.25 186.50 L606.25 182.50 L606.50 177.25 L605.75 174.75 L604.75 173.00 L605.50 172.50 L618.75 168.75Z M379.50 169.00 L381.00 168.75 L392.00 171.75 L395.00 173.00 L394.00 174.75 L393.25 177.25 L393.50 182.50 L395.50 186.50 L397.75 188.75 L399.25 189.75 L403.00 191.00 L406.75 191.00 L410.00 190.00 L412.00 188.75 L414.25 186.50 L415.75 184.00 L416.25 182.25 L416.75 182.00 L424.75 186.50 L429.50 189.75 L429.00 192.00 L427.00 196.25 L423.75 200.75 L419.75 204.50 L413.75 208.00 L410.00 209.25 L405.75 210.00 L398.75 209.75 L394.00 208.50 L389.25 206.25 L385.75 203.75 L382.00 200.00 L379.00 195.50 L377.00 190.75 L376.00 186.00 L376.00 179.25 L377.75 172.50Z M646.50 165.00 L659.25 165.00 L659.50 165.25 L669.25 165.75 L673.50 166.50 L668.25 173.00 L664.25 179.00 L658.75 189.50 L656.25 195.75 L654.25 202.00 L652.00 212.50 L651.25 219.00 L651.00 227.50 L648.25 228.00 L642.50 228.25 L633.75 229.75 L628.75 231.00 L621.25 233.50 L617.00 235.25 L608.25 239.75 L602.75 243.25 L596.50 248.00 L592.50 251.50 L586.00 258.25 L581.25 264.25 L577.25 270.25 L570.75 283.25 L568.00 291.25 L566.75 296.00 L565.50 302.50 L564.75 308.75 L564.50 319.75 L566.00 332.75 L568.50 342.75 L572.00 352.00 L578.00 363.25 L584.50 372.25 L593.00 381.25 L602.00 388.50 L612.25 394.75 L622.50 399.25 L627.75 401.00 L634.75 402.75 L644.75 404.25 L657.75 404.50 L670.00 403.00 L675.50 401.75 L682.75 399.50 L689.50 396.75 L695.50 393.75 L699.75 391.25 L707.25 386.00 L711.50 382.50 L719.25 374.75 L725.00 367.50 L730.50 358.75 L733.75 352.25 L736.00 346.75 L738.50 338.75 L740.00 332.00 L741.50 318.00 L748.00 318.00 L755.50 317.25 L763.50 315.75 L773.50 312.75 L779.75 310.25 L788.50 305.75 L795.50 301.25 L802.25 295.75 L802.75 296.00 L803.75 304.00 L803.75 307.75 L804.00 308.00 L804.00 324.25 L803.75 324.50 L803.50 331.00 L802.25 340.50 L799.50 353.75 L795.25 367.50 L789.75 380.75 L783.50 392.50 L775.50 404.75 L766.50 416.00 L755.50 427.25 L744.50 436.50 L731.75 445.25 L719.00 452.25 L706.25 457.75 L691.25 462.50 L675.50 465.75 L660.25 467.25 L645.50 467.25 L645.25 467.00 L636.25 466.50 L627.25 465.25 L611.75 461.75 L601.00 458.25 L589.50 453.50 L581.50 449.50 L571.75 443.75 L564.75 439.00 L554.00 430.50 L548.50 425.50 L538.50 415.00 L530.00 404.25 L523.25 394.00 L518.75 386.00 L513.50 374.75 L518.00 363.75 L521.25 353.75 L523.75 343.25 L525.00 334.75 L525.25 327.50 L525.50 327.25 L525.50 269.25 L527.00 256.50 L529.00 247.50 L532.25 237.25 L534.75 231.25 L541.00 219.50 L546.75 211.25 L552.00 205.00 L560.00 197.25 L566.75 192.00 L569.50 198.25 L573.50 203.75 L578.25 208.00 L584.50 211.50 L591.50 213.50 L599.75 213.75 L605.00 212.75 L610.75 210.50 L615.50 207.50 L620.25 203.00 L623.75 198.00 L626.50 191.50 L627.75 184.25 L627.50 178.50 L626.75 174.75 L625.50 171.00 L624.00 168.00 L624.75 167.50 L632.25 166.25 L642.25 165.25 L646.25 165.25Z M340.50 165.00 L357.50 165.25 L367.50 166.25 L375.50 167.75 L375.75 168.25 L374.25 171.00 L373.00 174.75 L372.00 181.25 L372.25 186.75 L374.00 193.75 L376.00 198.00 L379.50 203.00 L384.25 207.50 L390.00 211.00 L394.75 212.75 L400.00 213.75 L408.25 213.50 L415.25 211.50 L421.50 208.00 L426.50 203.50 L430.00 198.75 L433.00 192.00 L442.00 199.25 L449.75 207.25 L455.25 214.25 L461.25 223.75 L466.00 233.50 L470.00 244.75 L472.75 256.50 L474.25 269.00 L474.25 327.25 L474.50 327.50 L474.75 334.75 L476.00 343.25 L478.50 353.75 L482.50 365.75 L486.25 374.25 L483.75 380.50 L477.25 392.75 L471.50 401.75 L465.00 410.50 L459.25 417.25 L451.00 425.75 L442.50 433.25 L433.25 440.25 L426.00 445.00 L418.25 449.50 L405.75 455.50 L395.25 459.50 L383.25 463.00 L372.50 465.25 L363.50 466.50 L354.50 467.00 L354.25 467.25 L339.50 467.25 L324.25 465.75 L308.50 462.50 L293.50 457.75 L280.25 452.00 L268.00 445.25 L255.25 436.50 L244.25 427.25 L233.50 416.25 L224.25 404.75 L216.25 392.50 L210.25 381.25 L204.50 367.50 L200.25 353.75 L197.50 340.50 L196.25 331.00 L196.00 324.25 L195.75 324.00 L195.75 308.25 L196.00 308.00 L196.50 299.00 L197.25 295.75 L204.25 301.25 L211.25 305.75 L220.00 310.25 L226.25 312.75 L234.25 315.25 L244.25 317.25 L251.75 318.00 L258.25 318.00 L259.75 332.00 L261.25 338.75 L263.50 346.00 L266.00 352.25 L269.25 358.75 L271.75 363.00 L277.00 370.50 L280.75 375.00 L288.00 382.25 L292.50 386.00 L300.00 391.25 L304.25 393.75 L312.50 397.75 L317.00 399.50 L325.25 402.00 L332.50 403.50 L338.50 404.25 L351.50 404.50 L362.50 403.25 L372.00 401.00 L382.25 397.25 L393.25 391.50 L403.00 384.50 L412.00 376.00 L419.25 367.00 L424.25 359.00 L429.50 347.75 L432.25 339.25 L433.75 332.75 L435.25 319.75 L435.00 308.75 L433.25 297.00 L429.50 284.50 L427.50 279.75 L423.25 271.50 L417.00 262.25 L411.50 255.75 L407.25 251.50 L397.00 243.25 L389.75 238.75 L382.75 235.25 L373.50 231.75 L362.25 229.00 L348.75 227.50 L348.50 218.75 L347.75 212.50 L345.50 202.00 L343.50 195.75 L339.50 186.25 L335.50 179.00 L331.50 173.00 L326.25 166.50 L330.50 165.75 L340.25 165.25Z M353.50 141.00 L363.50 135.75 L372.50 132.00 L383.00 128.75 L392.25 126.75 L405.75 125.25 L418.00 125.25 L431.50 126.75 L441.75 129.00 L452.00 132.25 L459.25 135.25 L469.50 140.50 L479.50 147.00 L486.75 152.75 L492.50 158.00 L500.00 166.00 L507.25 158.00 L513.00 152.75 L519.25 147.75 L530.25 140.50 L542.75 134.25 L555.25 129.75 L568.25 126.75 L581.75 125.25 L594.00 125.25 L594.25 125.50 L602.50 126.00 L613.75 128.00 L627.25 132.00 L635.75 135.50 L645.00 140.25 L655.75 147.25 L665.50 155.25 L672.25 162.00 L670.25 162.25 L660.25 161.25 L645.50 161.25 L645.25 161.50 L635.75 162.00 L619.25 164.75 L609.50 167.25 L600.25 170.25 L590.25 174.25 L580.50 179.00 L571.75 184.00 L565.25 188.25 L560.25 192.00 L554.75 196.75 L549.75 201.75 L544.00 208.50 L538.50 216.25 L532.50 227.00 L528.00 237.75 L524.25 250.75 L522.75 259.00 L521.75 268.25 L521.75 274.25 L521.50 274.50 L521.50 331.50 L520.25 341.25 L516.75 355.50 L511.75 369.25 L505.25 382.75 L500.75 390.25 L499.75 391.25 L492.75 379.50 L487.50 368.00 L483.00 355.50 L480.50 346.25 L479.00 338.00 L478.25 331.25 L478.25 273.50 L478.00 273.25 L478.00 268.00 L477.75 267.75 L477.50 262.50 L475.50 250.75 L473.00 241.50 L468.75 230.25 L464.25 221.25 L459.25 213.25 L453.75 206.00 L450.00 201.75 L442.50 194.50 L436.25 189.50 L428.00 184.00 L419.25 179.00 L409.50 174.25 L399.50 170.25 L390.25 167.25 L378.25 164.25 L369.75 162.75 L354.25 161.25 L339.50 161.25 L329.50 162.25 L327.50 162.00 L334.25 155.25 L338.25 151.75 L345.75 146.00Z" fill="#FFB000" fill-rule="evenodd" filter="url(#bloom)" opacity="0.55"/><path d="M377.75 126.25 L369.00 129.25 L362.50 132.00 L355.00 135.75 L346.25 141.00 L338.00 147.00 L331.00 153.00 L324.50 159.50 L319.75 165.25 L325.50 171.50 L331.75 180.25 L334.25 184.50 L339.25 195.25 L341.75 202.75 L343.75 211.50 L345.00 224.00 L344.75 231.50 L356.50 232.00 L368.50 234.25 L379.50 238.00 L389.00 242.75 L396.00 247.25 L400.25 250.50 L409.25 259.00 L415.75 267.00 L421.25 275.75 L424.75 283.00 L428.50 293.75 L430.50 303.25 L431.25 309.25 L431.25 313.75 L431.50 314.00 L431.25 323.00 L429.75 333.50 L428.00 340.25 L424.00 351.00 L420.00 358.75 L415.75 365.25 L409.50 373.00 L403.50 379.00 L397.75 383.75 L392.00 387.75 L380.75 393.75 L369.50 397.75 L360.50 399.75 L354.25 400.50 L350.75 400.50 L350.50 400.75 L339.50 400.50 L333.25 399.75 L326.00 398.25 L313.50 394.00 L307.25 391.00 L301.25 387.50 L295.25 383.25 L291.00 379.75 L286.25 375.25 L279.75 367.75 L275.50 361.75 L272.50 356.75 L268.75 349.00 L266.00 341.50 L264.25 335.00 L262.75 326.50 L262.50 321.25 L262.25 321.00 L262.25 314.00 L262.00 314.25 L253.00 314.25 L243.25 313.25 L235.00 311.50 L225.75 308.50 L215.00 303.50 L210.00 300.50 L203.00 295.50 L195.75 289.00 L190.25 293.75 L181.50 302.75 L174.50 311.50 L169.50 319.00 L164.00 329.00 L160.25 337.50 L156.50 348.50 L154.00 359.25 L152.50 369.75 L152.25 377.25 L152.00 377.50 L152.00 385.00 L152.25 385.25 L152.25 389.75 L153.00 397.00 L154.75 407.00 L156.50 414.00 L160.25 425.00 L165.00 435.50 L168.00 441.00 L172.75 448.50 L181.50 459.75 L190.75 469.00 L182.50 477.50 L178.25 482.50 L174.25 487.75 L169.75 494.50 L166.00 501.00 L162.00 509.25 L159.00 516.75 L156.00 526.25 L154.00 535.00 L152.75 543.25 L152.50 548.25 L152.25 548.50 L152.25 553.25 L152.00 553.50 L152.00 561.00 L152.25 561.25 L152.50 568.75 L154.00 579.25 L156.25 589.00 L158.00 594.75 L162.50 606.25 L166.50 614.25 L173.00 624.75 L178.00 631.50 L185.00 639.50 L191.75 646.00 L195.50 649.25 L196.00 649.25 L200.75 644.75 L210.25 637.75 L215.75 634.50 L225.50 630.00 L233.75 627.25 L242.75 625.25 L251.00 624.25 L262.25 624.25 L262.50 614.25 L264.50 602.25 L268.50 590.00 L273.75 579.50 L276.75 574.75 L281.25 568.75 L289.50 560.00 L298.50 552.75 L308.00 547.00 L319.00 542.25 L330.00 539.25 L341.25 537.75 L352.25 537.75 L359.50 538.50 L368.75 540.50 L378.50 544.00 L388.75 549.50 L397.75 556.25 L404.25 562.50 L409.75 569.00 L414.50 575.75 L419.00 583.50 L423.00 592.00 L427.25 603.75 L429.25 611.00 L431.50 622.25 L433.25 637.00 L433.50 643.75 L433.75 644.00 L433.75 650.25 L434.00 650.50 L434.00 664.50 L433.75 664.75 L433.50 674.75 L432.25 687.00 L429.00 705.25 L426.00 716.50 L423.75 723.25 L419.75 733.00 L416.25 740.00 L412.75 746.00 L407.50 753.50 L404.00 757.75 L398.50 763.50 L392.75 768.50 L385.25 773.75 L380.50 776.50 L374.25 779.50 L364.50 783.00 L358.75 784.50 L352.50 785.75 L344.75 786.50 L345.00 794.00 L343.75 806.50 L341.75 815.25 L339.25 822.75 L337.25 827.50 L331.75 837.75 L326.50 845.25 L319.75 853.00 L324.50 858.50 L335.25 868.75 L343.00 874.75 L355.00 882.25 L366.50 887.75 L377.00 891.50 L387.75 894.25 L396.75 895.75 L404.75 896.25 L405.00 896.50 L418.75 896.50 L419.00 896.25 L425.00 896.00 L439.50 893.50 L453.50 889.25 L466.50 883.50 L474.00 879.25 L480.50 875.00 L491.75 866.00 L499.75 858.00 L511.75 869.25 L519.25 875.00 L525.75 879.25 L533.25 883.50 L539.50 886.50 L546.25 889.25 L555.50 892.25 L566.25 894.75 L574.75 896.00 L580.75 896.25 L581.00 896.50 L594.75 896.50 L608.00 895.00 L622.00 891.75 L628.75 889.50 L637.25 886.00 L647.00 881.00 L656.75 874.75 L663.00 870.00 L668.75 865.00 L675.25 858.50 L680.00 852.75 L674.25 846.50 L668.00 837.75 L665.50 833.50 L660.50 822.75 L658.00 815.25 L655.75 804.75 L655.00 798.25 L655.00 794.25 L654.75 794.00 L655.00 786.50 L650.75 786.25 L644.50 785.25 L637.00 783.50 L630.00 781.25 L622.75 778.25 L617.00 775.25 L607.00 768.50 L598.50 760.75 L594.25 756.00 L589.50 749.75 L583.50 740.00 L580.00 733.00 L577.25 726.50 L572.25 711.25 L569.25 698.00 L567.00 682.75 L566.50 674.75 L566.25 674.50 L566.25 670.75 L566.00 670.50 L566.00 664.25 L565.75 664.00 L566.00 644.50 L566.25 644.25 L566.50 637.00 L568.00 624.00 L570.00 613.25 L571.50 607.25 L574.50 597.75 L576.75 592.00 L580.75 583.50 L584.00 577.75 L587.25 572.75 L592.00 566.50 L595.75 562.25 L602.00 556.25 L607.00 552.25 L613.00 548.25 L621.25 544.00 L625.00 542.50 L632.00 540.25 L640.25 538.50 L647.50 537.75 L658.50 537.75 L669.75 539.25 L676.00 540.75 L682.75 543.00 L689.25 545.75 L696.25 549.50 L703.00 554.00 L708.00 558.00 L715.25 565.00 L719.50 570.00 L723.00 574.75 L727.00 581.25 L731.25 590.00 L734.00 597.75 L735.50 603.25 L737.00 612.00 L737.25 617.00 L737.50 617.25 L737.50 624.25 L748.75 624.25 L757.00 625.25 L766.00 627.25 L774.25 630.00 L784.00 634.50 L789.50 637.75 L797.50 643.50 L803.75 649.25 L804.25 649.25 L811.00 643.25 L817.75 636.25 L826.25 625.50 L831.25 617.75 L837.25 606.25 L841.50 595.50 L843.50 589.00 L845.75 579.25 L847.25 568.75 L847.50 561.25 L847.75 561.00 L847.75 553.25 L847.50 553.00 L847.50 548.50 L847.25 548.25 L847.00 543.25 L844.75 530.25 L842.75 522.75 L839.75 514.00 L833.50 500.50 L827.25 490.25 L819.00 479.50 L809.00 469.25 L816.25 462.00 L821.00 456.50 L825.25 451.00 L830.25 443.50 L834.75 435.50 L837.50 429.75 L840.00 423.75 L843.25 414.00 L845.50 404.75 L847.00 395.00 L847.50 390.00 L847.50 385.50 L847.75 385.25 L847.75 377.25 L847.50 377.00 L847.25 369.75 L846.00 360.50 L844.00 351.25 L842.25 345.25 L840.00 338.75 L836.00 329.50 L831.75 321.50 L827.00 314.00 L823.00 308.50 L816.25 300.50 L809.50 293.75 L804.00 289.00 L798.00 294.50 L789.75 300.50 L784.75 303.50 L774.00 308.50 L764.75 311.50 L756.50 313.25 L746.75 314.25 L737.50 314.25 L737.50 321.00 L737.25 321.25 L737.00 326.50 L734.75 338.00 L731.00 349.00 L726.25 358.50 L719.25 368.75 L711.75 377.00 L702.50 384.75 L693.00 390.75 L682.50 395.50 L674.75 398.00 L666.50 399.75 L656.75 400.75 L645.50 400.50 L636.50 399.25 L628.50 397.25 L619.00 393.75 L607.75 387.75 L602.00 383.75 L596.00 378.75 L590.25 373.00 L586.25 368.25 L582.25 362.75 L578.50 356.50 L574.25 347.50 L571.75 340.25 L570.25 334.50 L569.00 327.50 L568.50 323.00 L568.25 314.00 L568.50 313.75 L568.75 306.75 L570.25 297.75 L571.75 292.00 L575.00 283.00 L578.50 275.75 L581.00 271.50 L586.25 264.00 L590.75 258.75 L595.75 253.75 L600.75 249.50 L608.25 244.25 L612.50 241.75 L620.25 238.00 L626.25 235.75 L632.25 234.00 L639.50 232.50 L646.00 231.75 L655.00 231.50 L654.75 224.00 L656.00 211.50 L658.00 202.75 L660.50 195.25 L662.25 191.00 L668.00 180.25 L673.25 172.75 L680.00 165.25 L675.25 159.50 L668.50 152.75 L660.50 146.00 L652.75 140.50 L644.75 135.75 L633.25 130.25 L622.00 126.25 L613.25 124.00 L603.25 122.25 L595.25 121.75 L595.00 121.50 L580.75 121.50 L580.50 121.75 L574.50 122.00 L561.25 124.25 L554.50 126.00 L546.25 128.75 L539.50 131.50 L532.75 134.75 L524.50 139.50 L519.25 143.00 L508.00 152.00 L500.00 160.00 L488.00 148.75 L480.50 143.00 L473.25 138.25 L467.00 134.75 L460.25 131.50 L451.50 128.00 L445.25 126.00 L438.50 124.25 L425.25 122.00 L419.25 121.75 L419.00 121.50 L404.75 121.50 L404.50 121.75 L396.50 122.25 L390.25 123.25Z M327.25 855.75 L328.25 855.50 L334.25 856.25 L341.75 856.50 L342.00 856.75 L348.75 856.75 L349.00 857.00 L359.25 856.75 L369.25 855.75 L378.50 854.25 L394.75 850.25 L402.75 847.50 L410.00 844.50 L419.50 839.75 L425.75 836.00 L432.00 831.75 L439.00 826.25 L443.00 822.75 L450.25 815.50 L460.50 803.00 L469.25 789.50 L476.25 776.00 L483.25 759.00 L489.50 739.00 L493.75 720.75 L497.50 698.25 L499.75 677.75 L500.25 678.00 L500.75 685.50 L502.50 700.00 L506.75 724.25 L510.75 740.75 L516.50 759.00 L520.50 769.25 L523.75 776.50 L531.25 790.75 L540.00 804.00 L549.50 815.50 L556.75 822.75 L560.75 826.25 L567.75 831.75 L574.00 836.00 L580.25 839.75 L589.75 844.50 L597.00 847.50 L609.25 851.50 L621.25 854.25 L637.50 856.50 L650.75 857.00 L651.00 856.75 L657.75 856.75 L658.00 856.50 L665.50 856.25 L671.50 855.50 L672.50 855.75 L665.75 862.50 L656.75 870.00 L647.50 876.25 L636.25 882.25 L625.75 886.50 L614.75 889.75 L604.25 891.75 L597.50 892.50 L594.00 892.50 L593.75 892.75 L582.00 892.75 L568.25 891.25 L554.50 888.00 L542.75 883.75 L529.00 876.75 L519.25 870.25 L511.00 863.50 L502.00 854.50 L500.00 852.00 L488.75 863.50 L481.50 869.50 L470.75 876.75 L459.25 882.75 L452.00 885.75 L445.25 888.00 L437.75 890.00 L426.50 892.00 L418.00 892.50 L417.75 892.75 L406.00 892.75 L405.75 892.50 L397.50 892.00 L391.00 891.00 L377.75 887.75 L367.50 884.00 L357.50 879.25 L346.50 872.50 L336.25 864.50Z M655.50 471.00 L655.75 471.25 L661.75 471.25 L662.00 471.50 L665.25 471.50 L672.75 472.25 L685.50 474.50 L695.25 477.00 L704.50 480.00 L716.00 484.75 L730.25 492.25 L741.25 499.50 L752.00 508.00 L758.50 514.00 L765.00 520.75 L771.00 527.75 L775.75 534.00 L784.00 546.75 L790.25 558.75 L795.75 572.25 L800.25 587.75 L803.00 603.00 L803.75 610.25 L803.75 614.00 L804.00 614.25 L804.00 630.25 L803.75 630.50 L803.25 639.50 L802.50 642.75 L797.00 638.25 L788.25 632.50 L780.00 628.25 L774.50 626.00 L766.75 623.50 L759.00 621.75 L749.50 620.50 L741.50 620.25 L741.25 620.00 L741.00 613.50 L739.75 605.00 L738.00 597.75 L735.75 591.00 L732.75 584.00 L730.00 578.75 L725.25 571.25 L722.25 567.25 L717.75 562.00 L713.25 557.50 L706.75 552.00 L699.50 547.00 L694.75 544.25 L688.00 541.00 L682.25 538.75 L675.75 536.75 L667.75 535.00 L662.25 534.25 L646.25 534.00 L639.75 534.75 L633.25 536.00 L624.75 538.50 L619.75 540.50 L612.75 544.00 L603.25 550.25 L599.00 553.75 L593.50 559.00 L588.25 565.00 L584.50 570.00 L578.00 580.50 L572.50 592.25 L567.75 606.50 L566.25 612.50 L564.25 623.25 L562.25 643.25 L562.00 666.25 L562.25 666.50 L562.25 671.50 L562.50 671.75 L562.50 675.25 L563.50 685.50 L564.75 694.50 L566.50 703.75 L570.00 717.25 L572.50 724.75 L576.25 734.00 L580.50 742.50 L586.75 752.50 L590.50 757.50 L596.50 764.25 L602.75 770.00 L609.00 774.75 L616.75 779.50 L621.75 782.00 L630.50 785.50 L636.25 787.25 L645.25 789.25 L649.75 789.75 L651.00 790.25 L651.00 795.25 L652.00 805.50 L654.25 816.00 L656.25 822.25 L658.75 828.50 L662.50 836.00 L666.50 842.50 L669.75 847.00 L673.00 850.75 L673.25 851.50 L661.25 852.75 L646.25 853.25 L646.00 853.00 L641.25 853.00 L629.25 851.75 L617.00 849.50 L610.00 847.75 L601.25 845.00 L594.75 842.50 L581.00 835.75 L570.50 829.00 L559.75 820.25 L551.75 812.25 L547.00 806.75 L540.25 797.75 L536.50 792.00 L532.25 784.75 L527.50 775.50 L520.75 759.50 L517.00 748.50 L514.00 738.25 L510.00 721.25 L506.00 697.50 L503.50 673.75 L502.75 659.00 L502.50 658.75 L502.50 653.75 L502.25 653.50 L502.25 646.75 L502.00 646.50 L501.75 617.00 L502.00 616.75 L502.00 612.00 L502.25 611.75 L502.75 604.00 L504.25 594.25 L505.75 587.25 L508.25 578.00 L510.50 571.25 L515.75 558.50 L522.00 546.50 L530.50 533.50 L539.75 522.00 L550.00 511.50 L561.25 502.00 L572.75 494.00 L582.75 488.25 L591.50 484.00 L598.75 481.00 L613.25 476.25 L628.25 473.00 L640.50 471.50 L652.75 471.25 L653.00 471.00 L655.25 471.25Z M617.00 471.00 L617.25 471.25 L617.00 471.50 L606.50 474.25 L593.50 479.00 L587.25 481.75 L574.00 488.75 L565.00 494.50 L553.50 503.25 L547.00 509.00 L539.75 516.25 L532.75 524.25 L527.00 531.75 L522.25 538.75 L516.50 548.50 L512.00 557.50 L508.00 567.00 L504.25 578.00 L502.00 586.50 L501.75 586.25 L501.75 527.25 L502.00 527.00 L502.25 522.00 L504.25 513.00 L507.50 504.75 L511.00 498.50 L516.50 491.25 L523.75 484.25 L530.50 479.50 L539.00 475.25 L547.75 472.50 L553.50 471.50 L559.25 471.25 L559.50 471.00Z M382.50 471.25 L382.75 471.00 L440.25 471.00 L448.00 471.75 L455.75 473.50 L462.50 476.00 L471.25 480.75 L477.75 485.75 L484.75 493.00 L490.25 501.00 L494.00 508.75 L495.50 513.00 L497.00 519.00 L498.00 527.00 L498.00 586.25 L497.75 586.50 L497.50 586.25 L496.00 579.75 L494.00 573.25 L489.75 562.00 L481.00 544.50 L474.00 533.50 L469.00 526.75 L460.00 516.25 L452.75 509.00 L446.25 503.25 L438.25 497.00 L428.25 490.25 L419.50 485.25 L409.25 480.25 L402.50 477.50 L393.25 474.25Z M344.25 471.00 L344.50 471.25 L346.75 471.00 L347.00 471.25 L359.25 471.50 L371.50 473.00 L386.50 476.25 L401.00 481.00 L411.50 485.50 L420.25 490.00 L427.00 494.00 L439.50 502.75 L449.75 511.50 L460.00 522.00 L470.00 534.50 L477.75 546.50 L484.25 559.00 L489.25 571.25 L491.75 578.75 L494.25 588.25 L495.75 595.50 L497.00 604.00 L497.75 611.75 L497.75 616.50 L498.00 616.75 L497.75 647.00 L497.50 647.25 L497.50 653.50 L497.25 653.75 L496.50 670.50 L493.75 697.50 L490.25 718.75 L485.75 738.25 L480.00 756.75 L474.00 771.75 L469.00 782.00 L464.50 790.00 L457.00 801.25 L448.00 812.25 L440.00 820.25 L434.50 825.00 L427.50 830.25 L418.75 835.75 L405.00 842.50 L398.50 845.00 L389.75 847.75 L380.50 850.00 L370.50 851.75 L358.50 853.00 L353.75 853.00 L353.50 853.25 L338.50 852.75 L326.50 851.50 L326.75 850.75 L330.00 847.00 L333.25 842.50 L337.25 836.00 L341.00 828.50 L343.50 822.25 L345.50 816.00 L347.75 805.50 L348.75 795.25 L348.75 790.25 L350.00 789.75 L354.50 789.25 L363.50 787.25 L369.25 785.50 L378.00 782.00 L383.00 779.50 L390.75 774.75 L397.00 770.00 L403.50 764.00 L409.25 757.50 L413.00 752.50 L417.25 746.00 L421.50 738.25 L427.25 724.75 L429.75 717.25 L433.25 703.75 L436.00 687.75 L437.25 675.25 L437.50 666.50 L437.75 666.25 L437.50 643.25 L435.75 625.00 L433.50 612.50 L431.75 605.50 L427.75 593.50 L421.75 580.50 L415.25 570.00 L411.50 565.00 L406.25 559.00 L400.75 553.75 L396.50 550.25 L387.50 544.25 L380.00 540.50 L375.00 538.50 L366.50 536.00 L360.00 534.75 L353.50 534.00 L337.50 534.25 L332.00 535.00 L324.00 536.75 L317.50 538.75 L311.75 541.00 L305.00 544.25 L300.25 547.00 L293.00 552.00 L286.50 557.50 L282.25 561.75 L277.50 567.25 L274.50 571.25 L269.75 578.75 L267.00 584.00 L264.00 591.00 L262.00 597.00 L260.00 605.00 L258.75 613.50 L258.50 620.00 L258.25 620.25 L250.25 620.50 L240.75 621.75 L231.25 624.00 L225.25 626.00 L219.75 628.25 L211.50 632.50 L202.75 638.25 L197.25 642.75 L196.50 639.50 L196.00 630.50 L195.75 630.25 L195.75 614.50 L196.00 614.25 L196.00 610.25 L197.00 601.25 L199.75 586.75 L201.75 579.25 L204.75 570.25 L209.75 558.25 L213.25 551.25 L218.00 543.00 L227.00 530.00 L234.75 520.75 L245.25 510.25 L252.25 504.25 L258.50 499.50 L269.50 492.25 L283.75 484.75 L296.00 479.75 L304.50 477.00 L314.25 474.50 L329.25 472.00 L337.75 471.50 L338.00 471.25 L344.00 471.25Z M499.75 424.25 L500.25 424.50 L500.25 425.25 L503.25 433.50 L507.00 440.75 L512.75 448.75 L518.00 454.25 L523.75 459.00 L531.25 463.75 L536.50 466.25 L545.00 469.25 L537.50 471.75 L532.00 474.25 L525.00 478.50 L519.00 483.25 L513.75 488.50 L509.75 493.50 L507.25 497.25 L502.75 506.00 L500.00 514.25 L499.50 513.75 L497.00 506.00 L492.50 497.25 L487.50 490.25 L480.50 483.00 L474.75 478.50 L467.75 474.25 L461.00 471.25 L454.75 469.25 L455.50 468.75 L460.75 467.25 L468.50 463.75 L475.00 459.75 L481.50 454.50 L487.00 448.75 L492.75 440.75 L496.75 433.00Z M511.25 379.50 L511.75 380.00 L516.00 389.00 L520.75 397.25 L526.00 405.25 L530.25 411.00 L536.00 418.00 L542.00 424.50 L548.75 431.00 L555.75 437.00 L563.75 443.00 L572.50 448.75 L579.50 452.75 L588.50 457.25 L603.00 463.00 L617.00 467.00 L616.75 467.25 L556.50 467.25 L547.00 465.75 L537.50 462.50 L530.25 458.75 L523.25 453.75 L515.50 446.00 L510.00 438.25 L505.50 429.00 L504.00 424.50 L502.50 418.00 L501.75 411.25 L501.75 395.75 L507.50 386.50Z M492.25 386.50 L498.00 395.75 L498.00 411.25 L497.75 411.50 L497.50 416.50 L495.75 424.50 L494.25 429.00 L490.50 437.00 L487.00 442.50 L484.25 446.00 L476.50 453.75 L469.50 458.75 L464.00 461.75 L456.25 464.75 L452.75 465.75 L443.25 467.25 L383.00 467.25 L382.75 467.00 L396.75 463.00 L411.25 457.25 L420.25 452.75 L427.25 448.75 L436.00 443.00 L444.00 437.00 L451.00 431.00 L458.25 424.00 L463.75 418.00 L469.50 411.00 L473.75 405.25 L479.00 397.25 L483.75 389.00 L488.00 380.00 L488.50 379.50Z M807.00 296.75 L815.75 305.75 L822.50 314.25 L827.75 322.25 L834.00 334.25 L838.25 345.25 L841.50 357.25 L843.25 368.00 L843.50 373.00 L843.75 373.25 L843.75 380.25 L844.00 380.50 L843.50 392.25 L841.50 405.25 L838.25 417.25 L834.00 428.25 L827.75 440.25 L820.25 451.25 L813.75 459.00 L806.50 466.25 L803.00 469.25 L811.00 476.50 L819.75 486.50 L827.50 497.75 L833.00 508.00 L837.25 518.25 L839.75 526.00 L841.25 532.00 L843.25 544.00 L843.50 549.00 L843.75 549.25 L843.75 556.25 L844.00 556.50 L843.50 568.00 L841.75 580.00 L839.25 590.00 L834.50 603.00 L829.00 614.00 L822.25 624.50 L815.25 633.25 L807.00 641.50 L806.75 640.25 L807.50 635.00 L807.75 625.25 L808.00 625.00 L807.75 613.00 L806.00 597.25 L803.00 583.00 L799.25 570.75 L794.00 557.75 L786.25 543.00 L778.50 531.25 L772.50 523.50 L767.50 517.75 L757.50 507.75 L748.00 499.75 L734.75 490.50 L720.75 482.75 L708.00 477.25 L694.25 472.75 L678.25 469.25 L679.25 468.75 L683.25 468.25 L693.00 466.00 L707.75 461.25 L720.00 456.00 L727.75 452.00 L735.00 447.75 L747.25 439.25 L758.50 429.75 L769.00 419.00 L778.25 407.50 L785.75 396.25 L793.50 381.75 L799.75 366.25 L803.50 353.50 L806.00 341.25 L807.75 325.50 L808.00 313.50 L807.75 313.25 L807.50 303.50 L806.75 298.25Z M192.75 296.75 L193.00 298.25 L192.25 303.50 L192.00 313.25 L191.75 313.50 L192.00 313.75 L191.75 314.75 L192.00 325.25 L193.50 339.50 L195.25 349.00 L197.00 356.25 L201.00 369.00 L206.25 381.75 L212.25 393.25 L216.50 400.25 L221.50 407.50 L230.75 419.00 L241.00 429.50 L252.50 439.25 L264.75 447.75 L272.00 452.00 L279.75 456.00 L292.00 461.25 L306.75 466.00 L314.00 467.75 L320.50 468.75 L321.50 469.25 L305.50 472.75 L291.75 477.25 L278.00 483.25 L265.00 490.50 L251.75 499.75 L242.25 507.75 L232.25 517.75 L227.25 523.50 L221.25 531.25 L214.25 541.75 L210.50 548.25 L206.00 557.25 L200.50 570.75 L196.75 583.00 L194.25 594.25 L192.25 609.50 L191.75 623.50 L192.00 623.75 L192.25 635.00 L193.00 640.25 L192.75 641.50 L184.50 633.25 L178.25 625.50 L170.75 614.00 L166.25 605.25 L162.75 596.75 L160.00 588.25 L157.75 578.50 L156.00 564.75 L156.00 549.50 L157.75 535.75 L160.75 523.50 L164.75 512.50 L170.50 500.75 L177.75 489.50 L185.00 480.50 L190.25 475.00 L196.75 469.25 L193.25 466.25 L186.00 459.00 L182.50 455.00 L176.75 447.50 L170.00 436.75 L164.25 424.75 L160.25 413.25 L157.50 401.25 L156.00 389.00 L156.00 373.50 L157.25 362.75 L160.25 349.25 L163.75 339.00 L170.00 325.75 L176.75 315.00 L184.00 305.75Z M620.25 169.00 L622.00 172.50 L623.75 179.00 L623.75 186.25 L623.25 189.00 L621.75 193.50 L619.25 198.00 L617.75 200.00 L614.00 203.75 L610.50 206.25 L605.75 208.50 L601.00 209.75 L594.00 210.00 L589.75 209.25 L586.00 208.00 L580.00 204.50 L576.00 200.75 L572.75 196.25 L570.75 192.00 L570.25 189.75 L575.00 186.50 L583.00 182.00 L583.50 182.25 L584.00 184.00 L585.50 186.50 L587.75 188.75 L589.75 190.00 L593.00 191.00 L596.75 191.00 L600.50 189.75 L602.00 188.75 L604.25 186.50 L606.25 182.50 L606.50 177.25 L605.75 174.75 L604.75 173.00 L605.50 172.50 L618.75 168.75Z M379.50 169.00 L381.00 168.75 L392.00 171.75 L395.00 173.00 L394.00 174.75 L393.25 177.25 L393.50 182.50 L395.50 186.50 L397.75 188.75 L399.25 189.75 L403.00 191.00 L406.75 191.00 L410.00 190.00 L412.00 188.75 L414.25 186.50 L415.75 184.00 L416.25 182.25 L416.75 182.00 L424.75 186.50 L429.50 189.75 L429.00 192.00 L427.00 196.25 L423.75 200.75 L419.75 204.50 L413.75 208.00 L410.00 209.25 L405.75 210.00 L398.75 209.75 L394.00 208.50 L389.25 206.25 L385.75 203.75 L382.00 200.00 L379.00 195.50 L377.00 190.75 L376.00 186.00 L376.00 179.25 L377.75 172.50Z M646.50 165.00 L659.25 165.00 L659.50 165.25 L669.25 165.75 L673.50 166.50 L668.25 173.00 L664.25 179.00 L658.75 189.50 L656.25 195.75 L654.25 202.00 L652.00 212.50 L651.25 219.00 L651.00 227.50 L648.25 228.00 L642.50 228.25 L633.75 229.75 L628.75 231.00 L621.25 233.50 L617.00 235.25 L608.25 239.75 L602.75 243.25 L596.50 248.00 L592.50 251.50 L586.00 258.25 L581.25 264.25 L577.25 270.25 L570.75 283.25 L568.00 291.25 L566.75 296.00 L565.50 302.50 L564.75 308.75 L564.50 319.75 L566.00 332.75 L568.50 342.75 L572.00 352.00 L578.00 363.25 L584.50 372.25 L593.00 381.25 L602.00 388.50 L612.25 394.75 L622.50 399.25 L627.75 401.00 L634.75 402.75 L644.75 404.25 L657.75 404.50 L670.00 403.00 L675.50 401.75 L682.75 399.50 L689.50 396.75 L695.50 393.75 L699.75 391.25 L707.25 386.00 L711.50 382.50 L719.25 374.75 L725.00 367.50 L730.50 358.75 L733.75 352.25 L736.00 346.75 L738.50 338.75 L740.00 332.00 L741.50 318.00 L748.00 318.00 L755.50 317.25 L763.50 315.75 L773.50 312.75 L779.75 310.25 L788.50 305.75 L795.50 301.25 L802.25 295.75 L802.75 296.00 L803.75 304.00 L803.75 307.75 L804.00 308.00 L804.00 324.25 L803.75 324.50 L803.50 331.00 L802.25 340.50 L799.50 353.75 L795.25 367.50 L789.75 380.75 L783.50 392.50 L775.50 404.75 L766.50 416.00 L755.50 427.25 L744.50 436.50 L731.75 445.25 L719.00 452.25 L706.25 457.75 L691.25 462.50 L675.50 465.75 L660.25 467.25 L645.50 467.25 L645.25 467.00 L636.25 466.50 L627.25 465.25 L611.75 461.75 L601.00 458.25 L589.50 453.50 L581.50 449.50 L571.75 443.75 L564.75 439.00 L554.00 430.50 L548.50 425.50 L538.50 415.00 L530.00 404.25 L523.25 394.00 L518.75 386.00 L513.50 374.75 L518.00 363.75 L521.25 353.75 L523.75 343.25 L525.00 334.75 L525.25 327.50 L525.50 327.25 L525.50 269.25 L527.00 256.50 L529.00 247.50 L532.25 237.25 L534.75 231.25 L541.00 219.50 L546.75 211.25 L552.00 205.00 L560.00 197.25 L566.75 192.00 L569.50 198.25 L573.50 203.75 L578.25 208.00 L584.50 211.50 L591.50 213.50 L599.75 213.75 L605.00 212.75 L610.75 210.50 L615.50 207.50 L620.25 203.00 L623.75 198.00 L626.50 191.50 L627.75 184.25 L627.50 178.50 L626.75 174.75 L625.50 171.00 L624.00 168.00 L624.75 167.50 L632.25 166.25 L642.25 165.25 L646.25 165.25Z M340.50 165.00 L357.50 165.25 L367.50 166.25 L375.50 167.75 L375.75 168.25 L374.25 171.00 L373.00 174.75 L372.00 181.25 L372.25 186.75 L374.00 193.75 L376.00 198.00 L379.50 203.00 L384.25 207.50 L390.00 211.00 L394.75 212.75 L400.00 213.75 L408.25 213.50 L415.25 211.50 L421.50 208.00 L426.50 203.50 L430.00 198.75 L433.00 192.00 L442.00 199.25 L449.75 207.25 L455.25 214.25 L461.25 223.75 L466.00 233.50 L470.00 244.75 L472.75 256.50 L474.25 269.00 L474.25 327.25 L474.50 327.50 L474.75 334.75 L476.00 343.25 L478.50 353.75 L482.50 365.75 L486.25 374.25 L483.75 380.50 L477.25 392.75 L471.50 401.75 L465.00 410.50 L459.25 417.25 L451.00 425.75 L442.50 433.25 L433.25 440.25 L426.00 445.00 L418.25 449.50 L405.75 455.50 L395.25 459.50 L383.25 463.00 L372.50 465.25 L363.50 466.50 L354.50 467.00 L354.25 467.25 L339.50 467.25 L324.25 465.75 L308.50 462.50 L293.50 457.75 L280.25 452.00 L268.00 445.25 L255.25 436.50 L244.25 427.25 L233.50 416.25 L224.25 404.75 L216.25 392.50 L210.25 381.25 L204.50 367.50 L200.25 353.75 L197.50 340.50 L196.25 331.00 L196.00 324.25 L195.75 324.00 L195.75 308.25 L196.00 308.00 L196.50 299.00 L197.25 295.75 L204.25 301.25 L211.25 305.75 L220.00 310.25 L226.25 312.75 L234.25 315.25 L244.25 317.25 L251.75 318.00 L258.25 318.00 L259.75 332.00 L261.25 338.75 L263.50 346.00 L266.00 352.25 L269.25 358.75 L271.75 363.00 L277.00 370.50 L280.75 375.00 L288.00 382.25 L292.50 386.00 L300.00 391.25 L304.25 393.75 L312.50 397.75 L317.00 399.50 L325.25 402.00 L332.50 403.50 L338.50 404.25 L351.50 404.50 L362.50 403.25 L372.00 401.00 L382.25 397.25 L393.25 391.50 L403.00 384.50 L412.00 376.00 L419.25 367.00 L424.25 359.00 L429.50 347.75 L432.25 339.25 L433.75 332.75 L435.25 319.75 L435.00 308.75 L433.25 297.00 L429.50 284.50 L427.50 279.75 L423.25 271.50 L417.00 262.25 L411.50 255.75 L407.25 251.50 L397.00 243.25 L389.75 238.75 L382.75 235.25 L373.50 231.75 L362.25 229.00 L348.75 227.50 L348.50 218.75 L347.75 212.50 L345.50 202.00 L343.50 195.75 L339.50 186.25 L335.50 179.00 L331.50 173.00 L326.25 166.50 L330.50 165.75 L340.25 165.25Z M353.50 141.00 L363.50 135.75 L372.50 132.00 L383.00 128.75 L392.25 126.75 L405.75 125.25 L418.00 125.25 L431.50 126.75 L441.75 129.00 L452.00 132.25 L459.25 135.25 L469.50 140.50 L479.50 147.00 L486.75 152.75 L492.50 158.00 L500.00 166.00 L507.25 158.00 L513.00 152.75 L519.25 147.75 L530.25 140.50 L542.75 134.25 L555.25 129.75 L568.25 126.75 L581.75 125.25 L594.00 125.25 L594.25 125.50 L602.50 126.00 L613.75 128.00 L627.25 132.00 L635.75 135.50 L645.00 140.25 L655.75 147.25 L665.50 155.25 L672.25 162.00 L670.25 162.25 L660.25 161.25 L645.50 161.25 L645.25 161.50 L635.75 162.00 L619.25 164.75 L609.50 167.25 L600.25 170.25 L590.25 174.25 L580.50 179.00 L571.75 184.00 L565.25 188.25 L560.25 192.00 L554.75 196.75 L549.75 201.75 L544.00 208.50 L538.50 216.25 L532.50 227.00 L528.00 237.75 L524.25 250.75 L522.75 259.00 L521.75 268.25 L521.75 274.25 L521.50 274.50 L521.50 331.50 L520.25 341.25 L516.75 355.50 L511.75 369.25 L505.25 382.75 L500.75 390.25 L499.75 391.25 L492.75 379.50 L487.50 368.00 L483.00 355.50 L480.50 346.25 L479.00 338.00 L478.25 331.25 L478.25 273.50 L478.00 273.25 L478.00 268.00 L477.75 267.75 L477.50 262.50 L475.50 250.75 L473.00 241.50 L468.75 230.25 L464.25 221.25 L459.25 213.25 L453.75 206.00 L450.00 201.75 L442.50 194.50 L436.25 189.50 L428.00 184.00 L419.25 179.00 L409.50 174.25 L399.50 170.25 L390.25 167.25 L378.25 164.25 L369.75 162.75 L354.25 161.25 L339.50 161.25 L329.50 162.25 L327.50 162.00 L334.25 155.25 L338.25 151.75 L345.75 146.00Z" fill="#FFB000" fill-rule="evenodd"/></g><circle cx="1609.0" cy="311.5" r="13" fill="url(#eye)"/><circle cx="1700.8" cy="311.5" r="13" fill="url(#eye)"/></svg>
SVG
cat > "$WALL_DIR/petrel-lock.svg" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="1920" height="1080" viewBox="0 0 1920 1080"><defs><linearGradient id="void" x1="1250" y1="0" x2="1920" y2="0" gradientUnits="userSpaceOnUse">
    <stop offset="0" stop-color="#2A281F"/><stop offset="0.35" stop-color="#17140F"/><stop offset="1" stop-color="#0A0907"/></linearGradient>
  <linearGradient id="seam" x1="1250" y1="0" x2="1389" y2="0" gradientUnits="userSpaceOnUse">
    <stop offset="0" stop-color="#fff"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></linearGradient>
  <mask id="fade" maskUnits="userSpaceOnUse" x="0" y="0" width="1920" height="1080"><rect width="1920" height="1080" fill="url(#seam)"/></mask><radialGradient id="shade" cx="960" cy="400" r="900" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#0A0907" stop-opacity="0.6"/><stop offset="0.5" stop-color="#0A0907" stop-opacity="0.72"/><stop offset="1" stop-color="#0A0907" stop-opacity="0.92"/></radialGradient></defs><rect width="1920" height="1080" fill="url(#void)"/><g mask="url(#fade)"><image xlink:href="painting.jpg" href="painting.jpg" width="1389" height="1080"/></g><rect width="1920" height="1080" fill="url(#shade)"/></svg>
SVG
PIC="$WALL_DIR/painting.jpg"
if command -v rsvg-convert >/dev/null; then
  RES="$(python3 -c "import glob,re
for f in glob.glob('/sys/class/drm/*/modes'):
    m=re.match(r'(\d+)x', open(f).readline())
    if m: print(m.group(1)); break
else: print(1920)")"
  ( cd "$WALL_DIR" && rsvg-convert -w "$RES" petrel-desktop.svg -o petrel-desktop.png && rsvg-convert -w "$RES" petrel-lock.svg -o petrel-lock.png )
  PIC="$WALL_DIR/petrel-desktop.png"
else
  warn "rsvg-convert is missing, so the wallpaper is the plain painting (install librsvg2-tools and re-run)"
fi
gsettings set org.gnome.desktop.background picture-uri "file://$PIC"
gsettings set org.gnome.desktop.background picture-uri-dark "file://$PIC"
gsettings set org.gnome.desktop.background picture-options 'zoom'
gsettings set org.gnome.desktop.background primary-color '#0A0907'
ok "Wallpaper: Caravaggio's \"David with the Head of Goliath\", with the emblem keeping watch"

# ----------------------------------------------------------------------------- VS Code
step "10. VS Code themes"
if command -v code >/dev/null; then
  BUILD="$(mktemp -d)"
  mkdir -p "$BUILD/extension/themes"
  cat > "$BUILD/extension/package.json" <<'JSON'
{
  "name": "bureau-theme", "displayName": "Bureau", "publisher": "kell", "version": "4.0.0",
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
day = dict(view="#14110C", fg="#E9E0CC", muted="#7D705C", sel="#3A2E18", line="#1B1711", accent="#FFB000", onaccent="#120C03",
           border="#2A2217", side="#100D09", bar="#0A0907", barfg="#FFB84D", barmuted="#7D705C",
           green="#A7B36A", amber="#FFB000", blue="#8FA7B3", teal="#8FB3A1",
           ansi=dict(Black="#1E1912", Red="#C8432E", Green="#A7B36A", Yellow="#FFB000", Blue="#8FA7B3", Magenta="#B98A9A",
                     Cyan="#8FB3A1", White="#CFC4AE", BrightBlack="#6B604E", BrightRed="#E0664D", BrightGreen="#C3CE8A",
                     BrightYellow="#FFC34D", BrightBlue="#AEC3CC", BrightMagenta="#D3A9B6", BrightCyan="#AECCBD", BrightWhite="#F4ECDA"))
night = dict(view="#14110C", fg="#E9E0CC", muted="#7D705C", sel="#3A2E18", line="#1B1711", accent="#FFB000", onaccent="#120C03",
             border="#2A2217", side="#100D09", bar="#0A0907", barfg="#FFB84D", barmuted="#7D705C",
             green="#A7B36A", amber="#FFB000", blue="#8FA7B3", teal="#8FB3A1",
             ansi=dict(Black="#1E1912", Red="#C8432E", Green="#A7B36A", Yellow="#FFB000", Blue="#8FA7B3", Magenta="#B98A9A",
                       Cyan="#8FB3A1", White="#CFC4AE", BrightBlack="#6B604E", BrightRed="#E0664D", BrightGreen="#C3CE8A",
                       BrightYellow="#FFC34D", BrightBlue="#AEC3CC", BrightMagenta="#D3A9B6", BrightCyan="#AECCBD", BrightWhite="#F4ECDA"))
json.dump(theme("Bureau Day", "light", day), open(os.path.join(out, "bureau-day.json"), "w"), indent=1)
json.dump(theme("Bureau Night", "dark", night), open(os.path.join(out, "bureau-night.json"), "w"), indent=1)

# ---- Petrel Files: file and folder icons for the explorer
base = os.path.join(os.path.dirname(out), "fileicons")
os.makedirs(os.path.join(base, "icons"), exist_ok=True)
def page(band, mark=""):
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 16 16">'
            '<path d="M3 1.5H10L13 4.5V14.5H3Z" fill="#E9E0CC" stroke="#8F8673" stroke-width="1"/>'
            '<path d="M10 1.5V4.5H13" fill="none" stroke="#8F8673" stroke-width="1"/>'
            f'<rect x="3.5" y="11" width="9" height="3" fill="{band}"/>{mark}</svg>')
ICON = {
    "folder": '<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 16 16"><path d="M1 3H6L7 4.5H15V13.5H1Z" fill="#3A2E18"/><rect x="1" y="6" width="14" height="7.5" rx="0.6" fill="#E9E0CC" stroke="#B9AE93" stroke-width="0.6"/><rect x="14.4" y="7.5" width="1.2" height="3" fill="#FFB000"/></svg>',
    "folderOpen": '<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 16 16"><path d="M1 3H6L7 4.5H14V7H1Z" fill="#3A2E18"/><path d="M0.6 13.5L2.6 7H15.6L13.6 13.5Z" fill="#E9E0CC" stroke="#B9AE93" stroke-width="0.6"/><rect x="14" y="8" width="1.2" height="3" fill="#FFB000"/></svg>',
    "file": page("#A8987A"),
    "code": page("#D89B3A", '<path d="M6 5.5L4.6 7.2L6 8.9M10 5.5L11.4 7.2L10 8.9" fill="none" stroke="#14110C" stroke-width="1"/>'),
    "web": page("#3A2E18", '<path d="M6 5.5L4.6 7.2L6 8.9M10 5.5L11.4 7.2L10 8.9" fill="none" stroke="#3A2E18" stroke-width="1"/><path d="M8.6 5.2L7.4 9.2" stroke="#FFB000" stroke-width="1"/>'),
    "style": page("#4A7396", '<rect x="5" y="5" width="6" height="4" fill="none" stroke="#4A7396" stroke-width="1"/>'),
    "data": page("#FFB000", '<path d="M6.5 5Q5.5 5 5.5 6V6.6Q5.5 7.2 4.8 7.2Q5.5 7.2 5.5 7.8V8.4Q5.5 9.4 6.5 9.4M9.5 5Q10.5 5 10.5 6V6.6Q10.5 7.2 11.2 7.2Q10.5 7.2 10.5 7.8V8.4Q10.5 9.4 9.5 9.4" fill="none" stroke="#3A2E18" stroke-width="0.9"/>'),
    "doc": page("#FFB000", '<path d="M5 5.5H11M5 7.2H11M5 8.9H9" stroke="#A8987A" stroke-width="0.9"/>'),
    "image": page("#3A2E18", '<path d="M4.8 9.4L6.8 6.6L8.2 8.2L9.2 7.2L11.2 9.4Z" fill="#3A2E18"/><circle cx="10" cy="5.4" r="0.9" fill="#FFB000"/>'),
    "shell": page("#14110C", '<path d="M5 5.6L6.6 7.1L5 8.6M7.4 8.8H10" fill="none" stroke="#14110C" stroke-width="1"/>'),
    "py": page("#9A6A1E", '<path d="M6 5.5L4.6 7.2L6 8.9M10 5.5L11.4 7.2L10 8.9" fill="none" stroke="#9A6A1E" stroke-width="1"/>'),
    "font": page("#5E7A72", '<path d="M8 4.8V9.6M5.6 4.8L8 7.2L10.4 4.8M5.6 9.6L8 7.2L10.4 9.6" fill="none" stroke="#14110C" stroke-width="0.9"/>'),
    "archive": page("#9A6A1E", '<path d="M5 6.2L8 4.8L11 6.2V8.8L8 10.2L5 8.8ZM5 6.2L8 7.6L11 6.2M8 7.6V10.2" fill="none" stroke="#3A2E18" stroke-width="0.8"/>'),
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
      ok "VS Code: umber and amber theme, IBM Plex Mono, Petrel file icons and a block cursor"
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
echo "    1. Log out and back in, so GNOME loads the top bar theme, clock, emblem and lock screen."
echo "    2. Run bureau-login-boot.sh (v4) for the boot animation, login and pre-login screens."
echo "    Undo everything: bash $(basename "$0") --undo"
