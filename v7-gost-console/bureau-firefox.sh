#!/usr/bin/env bash
# =============================================================================
#  bureau-firefox.sh  (v7.4, PETREL)  -  Firefox styling to match bureau-theme.sh (v7)
#
#  Dark only and soft: warm black, muted orange, slanted GOST lettering throughout, web
#  addresses in the fixed-width GOST and turquoise, the open tab marked with an amber line,
#  warning bars in red. Pages that don't pick their own fonts are shown in GOST too.
#  Start page, as a console: just a search line on a framed screen with bracketed corners.
#  Type words to search, or an address to go there. The search address is at the top of
#  ~/.local/share/petrel/start.html.
#  It opens when Firefox starts and with the Home button.
#
#  How: Firefox's own customisation files in your profile (no add-on, nothing to sign):
#    chrome/userChrome.css   - tabs, toolbars, address bar, menus, panels
#    chrome/userContent.css  - new tab page and blank pages
#    user.js                 - turns those files on, selects the system theme,
#                              and sets the start page as your home page
#  Websites themselves are left exactly as they are.
#
#  Usage:  bash bureau-firefox.sh                  install / update (then restart Firefox)
#          bash bureau-firefox.sh --no-start-page  styling only, keep your home page
#          bash bureau-firefox.sh --undo           remove it again
# =============================================================================
set -Eeuo pipefail

MODE=install; START_PAGE=1
for a in "$@"; do
  case "$a" in
    --undo) MODE=undo ;;
    --no-start-page) START_PAGE=0 ;;
    -h|--help) sed -n '2,/^# ====/p' "$0"; exit 0 ;;
    *) echo "Unknown option: $a (try --help)"; exit 1 ;;
  esac
done
START_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/petrel"
START_URL="file://$START_DIR/start.html"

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
    # Firefox copies user.js settings into prefs.js; take our home page back out of it too
    if [[ -f "$p/prefs.js" ]] && grep -qE "petrel/start.html|OpenGost Type B TT|Petrel GOST" "$p/prefs.js"; then
      if (( FIREFOX_RUNNING )); then
        warn "Close Firefox and run --undo again to reset the home page in ${p/#$HOME/\~}"
      else
        sed -i '/browser\.startup\.homepage.*petrel\/start\.html/d; /font\.name\..*\(OpenGost Type B TT\|Petrel GOST\)/d; /font\.default\.x-\(western\|cyrillic\)/d' "$p/prefs.js"
      fi
    fi
    ok "Cleaned ${p/#$HOME/\~}"
  done
  if [[ -d "$START_DIR" && -f "$START_DIR/start.html" ]]; then rm -f -- "$START_DIR/start.html"; rmdir --ignore-fail-on-non-empty -- "$START_DIR"; fi
  echo "    Restart Firefox to finish. (The stylesheet setting stays on; it's harmless with no stylesheet.)"
  exit 0
fi

# ============================================================================= install
if (( START_PAGE )); then
  step "PETREL start page"
  mkdir -p "$START_DIR"
  cat > "$START_DIR/start.html" <<'HTML'
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>PETREL · START</title>
<meta name="color-scheme" content="dark">
<!-- PETREL start page (bureau-firefox.sh v7.4): one search line on a console screen.
     Change the search address below; re-running the script rewrites this file. -->
<script>
const SEARCH_URL = 'https://duckduckgo.com/?q=';
</script>
<style>
  :root {
    --bg: #0D0B09; --ink: #D9934A; --soft: #B07A40; --dim: #6E4A26; --rule: #3A2A18; --faint: #2E2215; --hi: #E6B65C; --tur: #55B3A8; --red: #D3523C;
    --gost: "Petrel GOST", "OpenGost Type B TT", "OpenGost Type B", "IBM Plex Sans", sans-serif;
    --mono: "Petrel GOST Mono", "IBM Plex Mono", monospace;
  }
  html, body { margin: 0; height: 100%; background: var(--bg); color: var(--ink); font-family: var(--gost); }
  body { display: grid; place-items: center; }
  /* the screen: a thin rule with bracketed corners */
  .screen { width: min(760px, 88vw); padding: 22px 30px 20px; border: 1px solid var(--rule);
    background:
      linear-gradient(var(--soft), var(--soft)) left -1px top -1px / 16px 2px no-repeat,
      linear-gradient(var(--soft), var(--soft)) left -1px top -1px / 2px 16px no-repeat,
      linear-gradient(var(--soft), var(--soft)) right -1px top -1px / 16px 2px no-repeat,
      linear-gradient(var(--soft), var(--soft)) right -1px top -1px / 2px 16px no-repeat,
      linear-gradient(var(--soft), var(--soft)) left -1px bottom -1px / 16px 2px no-repeat,
      linear-gradient(var(--soft), var(--soft)) left -1px bottom -1px / 2px 16px no-repeat,
      linear-gradient(var(--soft), var(--soft)) right -1px bottom -1px / 16px 2px no-repeat,
      linear-gradient(var(--soft), var(--soft)) right -1px bottom -1px / 2px 16px no-repeat; }
  .bar { display: flex; align-items: baseline; font: 13px var(--mono); letter-spacing: 0.1em; color: var(--dim); }
  .bar b { color: var(--hi); font-weight: normal; text-shadow: 0 0 6px rgb(230 182 92 / 0.45); margin-right: 14px; }
  .bar .status { margin-left: auto; }
  .bar .status i { font-style: normal; color: var(--tur); text-shadow: 0 0 6px rgb(85 179 168 / 0.6); }
  form { display: flex; align-items: center; gap: 14px; margin: 18px 0 14px; }
  form label { color: var(--soft); font: 16px var(--mono); white-space: nowrap; letter-spacing: 0.08em; }
  form input { flex: 1; background: #0B0907; border: 1px solid var(--rule); border-radius: 0; outline: 0;
    color: var(--hi); font: 19px var(--mono); caret-color: var(--hi); padding: 9px 12px;
    text-shadow: 0 0 6px rgb(230 182 92 / 0.35); }
  form input:focus { border-color: var(--tur); box-shadow: 0 0 10px rgb(85 179 168 / 0.18); }
  .keys { font: 12px var(--mono); color: var(--dim); letter-spacing: 0.06em; }
  .keys b { color: var(--soft); font-weight: normal; }
</style>
</head>
<body>
<div class="screen">
  <div class="bar"><b>PETREL-4</b>NETWORK TERMINAL<span class="status"><i>■</i> READY</span></div>
  <form id="search" autocomplete="off">
    <label for="q">SEARCH &gt;</label>
    <input id="q" name="q" spellcheck="false" autofocus>
  </form>
  <div class="keys"><b>[ENTER]</b> SEARCH OR GO TO AN ADDRESS &nbsp; <b>[/]</b> BACK TO THIS LINE</div>
</div>
<script>
  const q = document.getElementById('q');
  q.focus();
  document.getElementById('search').addEventListener('submit', e => {
    e.preventDefault();
    const v = q.value.trim();
    if (!v) return;
    // an address (with or without https://) is opened; anything else is searched
    if (/^[a-z][\w+.-]*:\/\//i.test(v)) location.href = v;
    else if (/^[\w-]+(\.[\w-]+)+(\/\S*)?$/.test(v)) location.href = 'https://' + v;
    else location.href = SEARCH_URL + encodeURIComponent(v);
  });
  document.addEventListener('keydown', e => {
    if (e.target !== q && e.key === '/' && !e.ctrlKey && !e.altKey && !e.metaKey) { e.preventDefault(); q.focus(); }
  });
</script>
</body>
</html>
HTML
  ok "Start page at ${START_DIR/#$HOME/\~}/start.html: one search line"
fi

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
/* bureau-firefox.sh v7 - PETREL styling (dark only). Delete this file (or run --undo) to remove it. */
:root {
  --petrel-gost: "Petrel GOST", "OpenGost Type B TT", "OpenGost Type B", "IBM Plex Sans", sans-serif;
  --petrel-mono: "Petrel GOST Mono", "IBM Plex Mono", monospace;
  --petrel-ink: #D9934A; --petrel-soft: #B07A40; --petrel-dim: #6E4A26; --petrel-rule: #3A2A18; --petrel-faint: #2E2215;
  --petrel-hi: #E6B65C; --petrel-tur: #55B3A8; --petrel-red: #D3523C;

  --lwt-accent-color: #0D0B09 !important;
  --lwt-accent-color-inactive: #0D0B09 !important;
  --lwt-text-color: #C98A45 !important;
  --lwt-tab-text: #C98A45 !important;
  --tab-selected-bgcolor: #13100C !important;
  --tab-selected-textcolor: #E6B65C !important;
  --tab-hover-background-color: rgba(217, 147, 74, 0.07) !important;
  --toolbar-bgcolor: #13100C !important;
  --toolbar-color: #D9934A !important;
  --toolbarbutton-icon-fill: #C98A45 !important;
  --toolbar-field-background-color: #0D0B09 !important;
  --toolbar-field-color: #55B3A8 !important;
  --toolbar-field-border-color: #3A2A18 !important;
  --toolbar-field-focus-background-color: #0D0B09 !important;
  --toolbar-field-focus-color: #55B3A8 !important;
  --toolbar-field-focus-border-color: rgba(85, 179, 168, 0.7) !important;
  --urlbarView-highlight-background: #1F3A37 !important;
  --urlbarView-highlight-color: #86CFC6 !important;
  --arrowpanel-background: #100D0A !important;
  --arrowpanel-color: #D9934A !important;
  --arrowpanel-border-color: #3A2A18 !important;
  --panel-separator-color: #2E2215 !important;
  --sidebar-background-color: #0F0D0A !important;
  --sidebar-text-color: #C98A45 !important;
  --chrome-content-separator-color: #2E2215 !important;
  --focus-outline-color: rgba(85, 179, 168, 0.8) !important;
  --color-accent-primary: #C99A48 !important;
  --color-accent-primary-hover: #D9AA58 !important;
  --color-accent-primary-active: #B88A38 !important;
  --button-primary-bgcolor: #C99A48 !important;
  --button-primary-color: #0D0B09 !important;
  --tab-border-radius: 1px !important;
  --toolbarbutton-border-radius: 2px !important;
  --arrowpanel-border-radius: 2px !important;
}

/* GOST lettering throughout; web addresses in the fixed-width GOST */
#navigator-toolbox, menupopup, panel, panelview, #urlbar-results, #sidebar-box, #sidebar-main,
.tab-label, .tab-text, findbar, #PersonalToolbar, #downloadsPanel { font-family: var(--petrel-gost) !important; }
.tab-label { text-transform: uppercase !important; letter-spacing: 0.04em !important; }
#urlbar-input, .urlbarView-url, #identity-icon-label { font-family: var(--petrel-mono) !important; }

/* tabs: quiet, the open one marked with an amber line beneath */
#navigator-toolbox { background: #0D0B09 !important; border-bottom: 1px solid #2E2215 !important; }
.tab-background { border-radius: 1px !important; box-shadow: none !important; border: 1px solid transparent !important; }
.tabbrowser-tab[selected] .tab-background, .tabbrowser-tab[visuallyselected] .tab-background {
  border-color: #3A2A18 !important; box-shadow: inset 0 -2px rgba(230, 182, 92, 0.75) !important;
}
.tabbrowser-tab[soundplaying] .tab-label { color: #55B3A8 !important; }

/* toolbar: a thin rule beneath */
#nav-bar { box-shadow: inset 0 -1px #2E2215 !important; }
#urlbar-background, #searchbar { border-radius: 2px !important; border-width: 1px !important; }

/* menus */
menupopup > menuitem:hover, menupopup > menu:hover, menupopup > menuitem[_moz-menuactive], menupopup > menu[_moz-menuactive] {
  background-color: rgba(217, 147, 74, 0.10) !important; color: #E6B65C !important;
}

/* warnings: the notification bars go red */
notification-message[type="warning"], notification-message[type="critical"] {
  --message-bar-background-color: #5A2418 !important; --message-bar-text-color: #F2D6CC !important;
}
CSS

  cat > "$p/chrome/userContent.css" <<'CSS'
/* bureau-firefox.sh v7 - PETREL styling for Firefox's own pages (websites are untouched). */
@-moz-document url("about:newtab"), url("about:home"), url("about:privatebrowsing") {
  :root {
    --newtab-background-color: #0D0B09 !important;
    --newtab-background-color-secondary: #100D0A !important;
    --newtab-text-primary-color: #D9934A !important;
    --newtab-primary-action-background: #C99A48 !important;
    --newtab-element-hover-color: rgba(217, 147, 74, 0.08) !important;
    --newtab-border-color: #3A2A18 !important;
  }
  body { background: #0D0B09 !important; font-family: "Petrel GOST", "OpenGost Type B TT", "OpenGost Type B", "IBM Plex Sans", sans-serif !important; }
  .top-site-outer .tile { border: 1px solid #3A2A18 !important; border-radius: 2px !important; background: #100D0A !important; }
}
/* no white flash on blank pages */
@-moz-document url("about:blank") {
  html { background-color: #0D0B09 !important; }
}
CSS

  block='// Load chrome/userChrome.css and chrome/userContent.css
user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);
// "System theme - auto" (dark, following GNOME)
user_pref("extensions.activeThemeID", "default-theme@mozilla.org");
// GOST for pages that leave the choice of font to the browser (sites that pick their own keep them)
user_pref("font.name.sans-serif.x-western", "Petrel GOST");
user_pref("font.name.serif.x-western", "Petrel GOST");
user_pref("font.name.monospace.x-western", "Petrel GOST Mono");
user_pref("font.name.sans-serif.x-cyrillic", "Petrel GOST");
user_pref("font.name.serif.x-cyrillic", "Petrel GOST");
user_pref("font.name.monospace.x-cyrillic", "Petrel GOST Mono");
user_pref("font.default.x-western", "sans-serif");
user_pref("font.default.x-cyrillic", "sans-serif");'
  if (( START_PAGE )); then
    block+=$'\n// PETREL start page as the home page\n'"user_pref(\"browser.startup.homepage\", \"$START_URL\");"
  fi
  set_userjs_block "$p" "$block"
  ok "Styled profile ${p/#$HOME/\~}"
done

step "Done"
if (( FIREFOX_RUNNING )); then
  echo "    Firefox is open: quit it completely (Ctrl+Q) and start it again to see the new look."
else
  echo "    Start Firefox to see the new look."
fi
echo "    Undo: bash $(basename "$0") --undo"
