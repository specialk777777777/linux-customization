#!/usr/bin/env bash
# =============================================================================
#  bureau-firefox.sh  -  ПЭТРЭЛ styling for Firefox, matching bureau-theme.sh
#
#  Day   turquoise frame and tab strip, drafting-paper toolbar, signal-red focus
#  Night black frame with phosphor-mint tabs, control-room toolbar, lit-red focus
#  Follows GNOME's light/dark switch automatically.
#
#  How: Firefox's own customisation files in your profile (no add-on, nothing to sign):
#    chrome/userChrome.css   - tabs, toolbars, address bar, menus, panels
#    chrome/userContent.css  - new tab page and blank pages
#    user.js                 - turns those files on and selects "System theme - auto"
#  GOST lettering for the interface; the address bar uses IBM Plex Mono so web
#  addresses stay unambiguous. Websites themselves are left exactly as they are.
#
#  Usage:  bash bureau-firefox.sh          install / update (then restart Firefox)
#          bash bureau-firefox.sh --undo   remove it again
# =============================================================================
set -Eeuo pipefail

MODE=install
case "${1:-}" in
  --undo) MODE=undo ;;
  -h|--help) sed -n '2,18p' "$0"; exit 0 ;;
  "") ;;
  *) echo "Unknown option: $1 (try --help)"; exit 1 ;;
esac

c_step=$'\e[1;36m'; c_ok=$'\e[32m'; c_warn=$'\e[33m'; c_bad=$'\e[31m'; c_off=$'\e[0m'
step() { echo; echo "${c_step}==> $*${c_off}"; }
ok()   { echo "    ${c_ok}[ok]${c_off} $*"; }
warn() { echo "    ${c_warn}[!]${c_off}  $*"; }
bad()  { echo "    ${c_bad}[X]${c_off}  $*"; }
trap 'bad "Stopped at line $LINENO: $BASH_COMMAND"' ERR
[[ $EUID -ne 0 ]] || { bad "Run as your normal user, not with sudo."; exit 1; }

MARK="bureau-firefox.sh"
STAMP="$(date +%Y%m%d-%H%M%S)"

# ----------------------------------------------------------------------------- find profiles
# Firefox 147+ keeps profiles in ~/.config/mozilla/firefox; older installs in ~/.mozilla/firefox.
mapfile -t PROFILES < <(python3 - "${XDG_CONFIG_HOME:-$HOME/.config}" "$HOME" <<'PY'
import configparser, os, sys
conf, home = sys.argv[1], sys.argv[2]
roots = [os.path.join(conf, "mozilla", "firefox"), os.path.join(home, ".mozilla", "firefox")]
seen = []
for root in roots:
    ini = os.path.join(root, "profiles.ini")
    if not os.path.isfile(ini):
        continue
    cp = configparser.ConfigParser(interpolation=None)
    cp.optionxform = str
    try:
        cp.read(ini)
    except Exception:
        continue
    def resolve(path, relative="1"):
        return os.path.normpath(os.path.join(root, path) if relative == "1" else path)
    picks = []
    for sec in cp.sections():                     # the profile each Firefox install opens by default
        if sec.startswith("Install") and cp.has_option(sec, "Default"):
            picks.append(resolve(cp.get(sec, "Default")))
    if not picks:                                 # older files: the one marked Default=1, else all
        profs = [s for s in cp.sections() if s.startswith("Profile") and cp.has_option(s, "Path")]
        marked = [s for s in profs if cp.get(s, "Default", fallback="0") == "1"]
        for s in (marked or profs):
            picks.append(resolve(cp.get(s, "Path"), cp.get(s, "IsRelative", fallback="1")))
    for p in picks:
        if os.path.isdir(p) and p not in seen:
            seen.append(p)
for p in seen:
    print(p)
PY
)

if (( ${#PROFILES[@]} == 0 )); then
  bad "No Firefox profile found. Open Firefox once (so it creates one), close it, then run this again."
  exit 1
fi

# Keep user.js tidy: our settings live between two marker lines
set_userjs_block() {   # set_userjs_block <profile> <content or empty to remove>
  python3 - "$1/user.js" "$2" <<'PY'
import os, re, sys
path, block = sys.argv[1], sys.argv[2]
start, end = "// >>> bureau-firefox.sh", "// <<< bureau-firefox.sh"
text = open(path, encoding="utf-8").read() if os.path.exists(path) else ""
text = re.sub(re.escape(start) + r".*?" + re.escape(end) + r"\n?", "", text, flags=re.S)
if block:
    if text and not text.endswith("\n"):
        text += "\n"
    text += f"{start}\n{block}\n{end}\n"
if text.strip():
    open(path, "w", encoding="utf-8").write(text)
elif os.path.exists(path):
    os.remove(path)
PY
}

if pgrep -x firefox >/dev/null 2>&1 || pgrep -f '/usr/lib(64)?/firefox/firefox' >/dev/null 2>&1; then
  FIREFOX_RUNNING=1
else
  FIREFOX_RUNNING=0
fi

# ============================================================================= undo
if [[ "$MODE" == undo ]]; then
  step "Removing Firefox styling"
  for p in "${PROFILES[@]}"; do
    for f in userChrome.css userContent.css; do
      if [[ -f "$p/chrome/$f" ]] && grep -qF "$MARK" "$p/chrome/$f"; then rm -f -- "$p/chrome/$f"; fi
    done
    set_userjs_block "$p" ""
    ok "Cleaned ${p/#$HOME/\~}"
  done
  echo "    Restart Firefox to finish. (The stylesheet setting stays on; it's harmless with no stylesheet.)"
  exit 0
fi

# ============================================================================= install
step "Styling Firefox"
for p in "${PROFILES[@]}"; do
  mkdir -p "$p/chrome"
  for f in userChrome.css userContent.css; do
    if [[ -f "$p/chrome/$f" ]] && ! grep -qF "$MARK" "$p/chrome/$f"; then
      cp -- "$p/chrome/$f" "$p/chrome/$f.before-bureau-$STAMP"
      warn "Saved your existing $f as $f.before-bureau-$STAMP"
    fi
  done

  cat > "$p/chrome/userChrome.css" <<'CSS'
/* bureau-firefox.sh - ПЭТРЭЛ interface styling. Delete this file (or run --undo) to remove it. */

/* ---------- Day: turquoise frame, drafting-paper toolbar, signal red ---------- */
:root {
  --petrel-font: "OpenGost Type B TT", "OpenGost Type B", "IBM Plex Sans", sans-serif;
  --petrel-mono: "IBM Plex Mono", monospace;
  --petrel-accent: #C4352B;

  --lwt-accent-color: #2E5A51 !important;
  --lwt-accent-color-inactive: #3E7468 !important;
  --lwt-text-color: #E9E2D0 !important;
  --lwt-tab-text: #E9E2D0 !important;
  --tab-selected-bgcolor: #E9E2D0 !important;
  --tab-selected-textcolor: #1C2220 !important;
  --tab-hover-background-color: rgba(233, 226, 208, 0.16) !important;
  --toolbar-bgcolor: #E9E2D0 !important;
  --toolbar-color: #1C2220 !important;
  --toolbarbutton-icon-fill: #1C2220 !important;
  --toolbar-field-background-color: #F4EFE2 !important;
  --toolbar-field-color: #1C2220 !important;
  --toolbar-field-border-color: #C9BFA6 !important;
  --toolbar-field-focus-background-color: #FBF8F0 !important;
  --toolbar-field-focus-color: #1C2220 !important;
  --toolbar-field-focus-border-color: #C4352B !important;
  --urlbarView-highlight-background: #2E5A51 !important;
  --urlbarView-highlight-color: #F4EFE2 !important;
  --arrowpanel-background: #F4EFE2 !important;
  --arrowpanel-color: #1C2220 !important;
  --arrowpanel-border-color: #C9BFA6 !important;
  --panel-separator-color: #C9BFA6 !important;
  --sidebar-background-color: #E1D9C4 !important;
  --sidebar-text-color: #1C2220 !important;
  --chrome-content-separator-color: #C9BFA6 !important;
  --focus-outline-color: #C4352B !important;
  --color-accent-primary: #C4352B !important;
  --color-accent-primary-hover: #D24A3B !important;
  --color-accent-primary-active: #9E2620 !important;
  --button-primary-bgcolor: #C4352B !important;
  --button-primary-color: #F4EFE2 !important;
  --tab-border-radius: 2px !important;
  --toolbarbutton-border-radius: 3px !important;
}

/* ---------- Night: control room, phosphor mint, lit red ---------- */
@media (prefers-color-scheme: dark) {
  :root {
    --petrel-accent: #E25A43;
    --lwt-accent-color: #0F1413 !important;
    --lwt-accent-color-inactive: #141A18 !important;
    --lwt-text-color: #7FE6C4 !important;
    --lwt-tab-text: #7FE6C4 !important;
    --tab-selected-bgcolor: #18201D !important;
    --tab-selected-textcolor: #DDE6DF !important;
    --tab-hover-background-color: rgba(127, 230, 196, 0.08) !important;
    --toolbar-bgcolor: #18201D !important;
    --toolbar-color: #DDE6DF !important;
    --toolbarbutton-icon-fill: #DDE6DF !important;
    --toolbar-field-background-color: #0F1413 !important;
    --toolbar-field-color: #DDE6DF !important;
    --toolbar-field-border-color: #2E3B36 !important;
    --toolbar-field-focus-background-color: #0B100E !important;
    --toolbar-field-focus-color: #7FE6C4 !important;
    --toolbar-field-focus-border-color: #E25A43 !important;
    --urlbarView-highlight-background: #2E5A51 !important;
    --urlbarView-highlight-color: #DDE6DF !important;
    --arrowpanel-background: #1D2622 !important;
    --arrowpanel-color: #DDE6DF !important;
    --arrowpanel-border-color: #2E3B36 !important;
    --panel-separator-color: #2E3B36 !important;
    --sidebar-background-color: #141A18 !important;
    --sidebar-text-color: #DDE6DF !important;
    --chrome-content-separator-color: #2E3B36 !important;
    --focus-outline-color: #E25A43 !important;
    --color-accent-primary: #E25A43 !important;
    --color-accent-primary-hover: #F07A62 !important;
    --color-accent-primary-active: #C4352B !important;
    --button-primary-bgcolor: #E25A43 !important;
    --button-primary-color: #141A18 !important;
  }
}

/* ---------- Lettering ---------- */
#navigator-toolbox, menupopup, panel, panelview, #urlbar-results, #sidebar-box, #sidebar-main,
.tab-label, .tab-text, findbar, #PersonalToolbar, #downloadsPanel {
  font-family: var(--petrel-font) !important;
}
.tab-label { letter-spacing: 0.04em !important; }
#urlbar-input, .urlbarView-url, #identity-icon-label { font-family: var(--petrel-mono) !important; }

/* ---------- Shapes: squared tabs, a red index line on the open tab ---------- */
.tab-background { border-radius: 2px !important; }
.tabbrowser-tab[selected] .tab-background,
.tabbrowser-tab[visuallyselected] .tab-background {
  box-shadow: inset 0 3px 0 var(--petrel-accent) !important;
}
#urlbar-background, #searchbar { border-radius: 3px !important; }
#urlbar[focused] #urlbar-background { outline-width: 1.5px !important; }

/* ---------- Focus lamp: a lit red line under the toolbar of the window you're using ---------- */
#nav-bar:not(:-moz-window-inactive) { box-shadow: inset 0 -2px 0 var(--petrel-accent) !important; }
CSS

  cat > "$p/chrome/userContent.css" <<'CSS'
/* bureau-firefox.sh - ПЭТРЭЛ styling for Firefox's own pages (websites are untouched). */
@-moz-document url("about:newtab"), url("about:home") {
  :root {
    --newtab-background-color: #E9E2D0 !important;
    --newtab-background-color-secondary: #F4EFE2 !important;
    --newtab-text-primary-color: #1C2220 !important;
    --newtab-primary-action-background: #C4352B !important;
    --newtab-element-hover-color: #E1D9C4 !important;
    --newtab-border-color: #C9BFA6 !important;
  }
  body {
    background-color: #E9E2D0 !important;
    font-family: "OpenGost Type B TT", "OpenGost Type B", "IBM Plex Sans", sans-serif !important;
  }
  @media (prefers-color-scheme: dark) {
    :root {
      --newtab-background-color: #141A18 !important;
      --newtab-background-color-secondary: #1D2622 !important;
      --newtab-text-primary-color: #DDE6DF !important;
      --newtab-primary-action-background: #E25A43 !important;
      --newtab-element-hover-color: #24302C !important;
      --newtab-border-color: #2E3B36 !important;
    }
    body { background-color: #141A18 !important; }
  }
}
/* no white flash on blank pages */
@-moz-document url("about:blank") {
  html { background-color: #E9E2D0 !important; }
  @media (prefers-color-scheme: dark) { html { background-color: #141A18 !important; } }
}
CSS

  set_userjs_block "$p" '// Load chrome/userChrome.css and chrome/userContent.css
user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);
// "System theme - auto", so Firefox follows GNOME light/dark
user_pref("extensions.activeThemeID", "default-theme@mozilla.org");'
  ok "Styled profile ${p/#$HOME/\~}"
done

step "Done"
if (( FIREFOX_RUNNING )); then
  echo "    Firefox is open: quit it completely (Ctrl+Q) and start it again to see the new look."
else
  echo "    Start Firefox to see the new look."
fi
echo "    Undo: bash $(basename "$0") --undo"
