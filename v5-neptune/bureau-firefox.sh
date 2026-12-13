#!/usr/bin/env bash
# =============================================================================
#  bureau-firefox.sh  (v5, ПЭТРЭЛ display)  -  Firefox styling to match bureau-theme.sh (v5)
#
#  Dark only, as a Soyuz-style display: black throughout, GOST lettering, each tab a boxed
#  cell (the open one in yellow), toolbar buttons as boxed soft keys, a double rule under the
#  toolbar, the web address in turquoise, warning bars in red.
#  Start page: a display screen with the clock, the date in English and Russian, a search
#  line (/ to jump to it), and three columns of bookmarks with Cyrillic beneath; keys 1-9
#  and A-C open them. Edit the list at the top of ~/.local/share/petrel/start.html.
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
    if [[ -f "$p/prefs.js" ]] && grep -qF "petrel/start.html" "$p/prefs.js"; then
      if (( FIREFOX_RUNNING )); then
        warn "Close Firefox and run --undo again to reset the home page in ${p/#$HOME/\~}"
      else
        sed -i '/browser\.startup\.homepage.*petrel\/start\.html/d' "$p/prefs.js"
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
  step "ПЭТРЭЛ start page"
  mkdir -p "$START_DIR"
  cat > "$START_DIR/start.html" <<'HTML'
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>ПЭТРЭЛ · START</title>
<meta name="color-scheme" content="dark">
<!-- ПЭТРЭЛ start page (bureau-firefox.sh v5). Edit the three columns of bookmarks and the search
     address below; re-running the script rewrites this file, so keep a copy of your changes. -->
<script>
const SEARCH_URL = 'https://duckduckgo.com/?q=';
const COLUMNS = [
  {en: 'WORK', ru: 'РАБОТА', links: [
    {name: 'GitHub', ru: 'РЕПОЗИТОРИИ', url: 'https://github.com/'},
    {name: 'MDN', ru: 'СПРАВКА', url: 'https://developer.mozilla.org/'},
    {name: 'Can I use', ru: 'ПОДДЕРЖКА', url: 'https://caniuse.com/'},
    {name: 'Fedora Docs', ru: 'СИСТЕМА', url: 'https://docs.fedoraproject.org/'},
  ]},
  {en: 'MAKE', ru: 'МАСТЕРСКАЯ', links: [
    {name: 'Rhino Forum', ru: 'МОДЕЛИРОВАНИЕ', url: 'https://discourse.mcneel.com/'},
    {name: 'Rio Grande', ru: 'СНАБЖЕНИЕ', url: 'https://www.riogrande.com/'},
    {name: 'Are.na', ru: 'КАРТОТЕКА', url: 'https://www.are.na/'},
    {name: 'Ganoksin', ru: 'ЮВЕЛИРНОЕ ДЕЛО', url: 'https://www.ganoksin.com/'},
  ]},
  {en: 'LEISURE', ru: 'ДОСУГ', links: [
    {name: 'YouTube', ru: 'ЭФИР', url: 'https://www.youtube.com/'},
    {name: 'Wikipedia', ru: 'ЭНЦИКЛОПЕДИЯ', url: 'https://en.wikipedia.org/'},
    {name: 'Weather', ru: 'ПОГОДА', url: 'https://weather.gc.ca/'},
    {name: 'Archive', ru: 'АРХИВ', url: 'https://archive.org/'},
  ]},
];
</script>
<style>
  :root {
    --or: #FF8A1C; --dim: #7E420F; --hi: #FFC22E; --tur: #38D1C4; --red: #E8341C;
    --gost: "OpenGost Type B TT", "OpenGost Type B", "IBM Plex Sans", sans-serif;
    --mono: "IBM Plex Mono", "DejaVu Sans Mono", monospace;
  }
  * { box-sizing: border-box; }
  html, body { height: 100%; margin: 0; background: #000; }
  body { color: var(--or); font-family: var(--gost); display: grid; place-items: center; overflow: auto; }
  /* a faint scan-line over the whole screen */
  body::after { content: ""; position: fixed; inset: 0; pointer-events: none;
    background: repeating-linear-gradient(to bottom, rgb(0 0 0 / 0.28) 0 1px, transparent 1px 3px); }
  .screen { width: min(1100px, 94vw); padding: 34px 0; text-shadow: 0 0 6px rgb(255 138 28 / 0.35); }
  .cell { border: 2px solid var(--or); border-radius: 5px; display: flex; flex-direction: column; align-items: center; justify-content: center; text-align: center; }
  .cell .en { font-size: 17px; letter-spacing: 0.04em; text-transform: uppercase; }
  .cell .ru { font-size: 12.5px; letter-spacing: 0.04em; opacity: 0.85; margin-top: 3px; }
  .strip { display: grid; grid-template-columns: 200px 330px 1fr; gap: 14px; height: 74px; }
  #clock { border: 3px solid var(--hi); border-radius: 5px; color: var(--hi); font: 700 50px/1 var(--mono); display: grid; place-items: center;
    text-shadow: 0 0 8px rgb(255 194 46 / 0.45); }
  form { margin-top: 16px; display: flex; align-items: center; border: 2px solid var(--or); border-radius: 5px; height: 48px; padding: 0 18px; gap: 16px; }
  form:focus-within { border-color: var(--tur); }
  form label { color: var(--dim); font-size: 15px; letter-spacing: 0.06em; white-space: nowrap; }
  form input { flex: 1; background: transparent; border: 0; outline: 0; color: var(--tur); font: 17px var(--mono); caret-color: var(--hi); }
  .cols { display: grid; grid-template-columns: repeat(3, 1fr); gap: 20px; margin-top: 30px; }
  .head { text-align: center; color: var(--tur); text-shadow: 0 0 6px rgb(56 209 196 / 0.4); margin-bottom: 12px; }
  .head .en { font-size: 15px; letter-spacing: 0.16em; } .head .ru { font-size: 11px; letter-spacing: 0.12em; opacity: 0.75; margin-top: 2px; }
  a.cell { height: 72px; margin-bottom: 12px; color: var(--or); text-decoration: none; position: relative; transition: background-color 80ms; }
  a.cell .n { position: absolute; left: 9px; top: 6px; font: 11px var(--mono); color: var(--dim); }
  a.cell:hover, a.cell:focus-visible { border: 3px solid var(--hi); color: var(--hi); outline: 0; background: rgb(255 194 46 / 0.06); }
  .rule { border-top: 1.5px solid var(--dim); margin: 18px 0 16px; }
  .keys { display: grid; grid-template-columns: repeat(3, 1fr); gap: 10px; }
  .keys div { border: 1.5px solid var(--dim); border-radius: 2px; color: var(--dim); font-size: 12px; letter-spacing: 0.05em; padding: 9px 12px; display: flex; justify-content: space-between; }
</style>
</head>
<body>
<div class="screen">
  <div class="strip">
    <div class="cell"><div class="en">PETREL-4</div><div class="ru">ПЭТРЭЛ-4</div></div>
    <div id="clock">--:--:--</div>
    <div class="cell"><div class="en" id="date">&nbsp;</div><div class="ru" id="date-ru">&nbsp;</div></div>
  </div>
  <form id="search" autocomplete="off">
    <label for="q">SEARCH · ПОИСК ▶</label>
    <input id="q" name="q" spellcheck="false">
  </form>
  <div class="cols" id="cols"></div>
  <div class="rule"></div>
  <div class="keys">
    <div><span>1 – 9, A – C</span><span>OPEN · ОТКРЫТЬ</span></div>
    <div><span>/</span><span>SEARCH · ПОИСК</span></div>
    <div><span>EDIT</span><span>TOP OF start.html · В НАЧАЛЕ ФАЙЛА</span></div>
  </div>
</div>
<script>
  const pad = v => String(v).padStart(2, '0');
  const EN_WD = ['SUNDAY', 'MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY', 'FRIDAY', 'SATURDAY'];
  const EN_MO = ['JANUARY', 'FEBRUARY', 'MARCH', 'APRIL', 'MAY', 'JUNE', 'JULY', 'AUGUST', 'SEPTEMBER', 'OCTOBER', 'NOVEMBER', 'DECEMBER'];
  const RU_WD = ['ВОСКРЕСЕНЬЕ', 'ПОНЕДЕЛЬНИК', 'ВТОРНИК', 'СРЕДА', 'ЧЕТВЕРГ', 'ПЯТНИЦА', 'СУББОТА'];
  const RU_MO = ['ЯНВАРЯ', 'ФЕВРАЛЯ', 'МАРТА', 'АПРЕЛЯ', 'МАЯ', 'ИЮНЯ', 'ИЮЛЯ', 'АВГУСТА', 'СЕНТЯБРЯ', 'ОКТЯБРЯ', 'НОЯБРЯ', 'ДЕКАБРЯ'];
  function tick() {
    const d = new Date();
    document.getElementById('clock').textContent = `${pad(d.getHours())}:${pad(d.getMinutes())}:${pad(d.getSeconds())}`;
    document.getElementById('date').textContent = `${EN_WD[d.getDay()]} ${d.getDate()} ${EN_MO[d.getMonth()]} ${d.getFullYear()}`;
    document.getElementById('date-ru').textContent = `${RU_WD[d.getDay()]}, ${d.getDate()} ${RU_MO[d.getMonth()]} ${d.getFullYear()}`;
  }
  tick();
  setInterval(tick, 1000);

  // bookmarks: numbered down each column, 1-9 then A, B, C
  const KEYS = '123456789ABC';
  const cols = document.getElementById('cols');
  const byKey = {};
  let n = 0;
  for (const c of COLUMNS) {
    const col = document.createElement('div');
    const head = document.createElement('div');
    head.className = 'head';
    head.innerHTML = '<div class="en"></div><div class="ru"></div>';
    head.children[0].textContent = c.en;
    head.children[1].textContent = c.ru;
    col.append(head);
    for (const b of c.links) {
      const a = document.createElement('a');
      a.className = 'cell';
      a.href = b.url;
      const key = KEYS[n++] || '';
      a.innerHTML = '<span class="n"></span><span class="en"></span><span class="ru"></span>';
      a.children[0].textContent = key;
      a.children[1].textContent = b.name;
      a.children[2].textContent = b.ru;
      if (key) byKey[key] = b.url;
      col.append(a);
    }
    cols.append(col);
  }
  const q = document.getElementById('q');
  document.getElementById('search').addEventListener('submit', e => {
    e.preventDefault();
    const v = q.value.trim();
    if (v) location.href = /^[a-z][\w+.-]*:\/\//i.test(v) ? v : SEARCH_URL + encodeURIComponent(v);
  });
  document.addEventListener('keydown', e => {
    if (e.target === q || e.ctrlKey || e.altKey || e.metaKey) return;
    if (e.key === '/') { e.preventDefault(); q.focus(); return; }
    const url = byKey[e.key.toUpperCase()];
    if (url) location.href = url;
  });
</script>
</body>
</html>
HTML
  ok "Start page at ${START_DIR/#$HOME/\~}/start.html (bookmarks are listed at the top of that file)"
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
/* bureau-firefox.sh v5 - ПЭТРЭЛ display styling (dark only). Delete this file (or run --undo) to remove it. */
:root {
  --petrel-gost: "OpenGost Type B TT", "OpenGost Type B", "IBM Plex Sans", sans-serif;
  --petrel-mono: "IBM Plex Mono", monospace;
  --petrel-or: #FF8A1C; --petrel-dim: #7E420F; --petrel-hi: #FFC22E; --petrel-tur: #38D1C4; --petrel-red: #E8341C;

  --lwt-accent-color: #000000 !important;
  --lwt-accent-color-inactive: #000000 !important;
  --lwt-text-color: #FF8A1C !important;
  --lwt-tab-text: #FF8A1C !important;
  --tab-selected-bgcolor: #000000 !important;
  --tab-selected-textcolor: #FFC22E !important;
  --tab-hover-background-color: rgba(255, 138, 28, 0.12) !important;
  --toolbar-bgcolor: #000000 !important;
  --toolbar-color: #FF8A1C !important;
  --toolbarbutton-icon-fill: #FF8A1C !important;
  --toolbar-field-background-color: #000000 !important;
  --toolbar-field-color: #38D1C4 !important;
  --toolbar-field-border-color: #FF8A1C !important;
  --toolbar-field-focus-background-color: #000000 !important;
  --toolbar-field-focus-color: #38D1C4 !important;
  --toolbar-field-focus-border-color: #38D1C4 !important;
  --urlbarView-highlight-background: #0E3B37 !important;
  --urlbarView-highlight-color: #38D1C4 !important;
  --arrowpanel-background: #000000 !important;
  --arrowpanel-color: #FF8A1C !important;
  --arrowpanel-border-color: #FF8A1C !important;
  --panel-separator-color: #7E420F !important;
  --sidebar-background-color: #000000 !important;
  --sidebar-text-color: #FF8A1C !important;
  --chrome-content-separator-color: #7E420F !important;
  --focus-outline-color: #38D1C4 !important;
  --color-accent-primary: #FFC22E !important;
  --color-accent-primary-hover: #FFD25E !important;
  --color-accent-primary-active: #E0A818 !important;
  --button-primary-bgcolor: #FFC22E !important;
  --button-primary-color: #000000 !important;
  --tab-border-radius: 3px !important;
  --toolbarbutton-border-radius: 2px !important;
  --arrowpanel-border-radius: 3px !important;
}

/* lettering */
#navigator-toolbox, menupopup, panel, panelview, #urlbar-results, #sidebar-box, #sidebar-main,
.tab-label, .tab-text, findbar, #PersonalToolbar, #downloadsPanel { font-family: var(--petrel-gost) !important; }
.tab-label { text-transform: uppercase !important; letter-spacing: 0.04em !important; }
#urlbar-input, .urlbarView-url, #identity-icon-label { font-family: var(--petrel-mono) !important; }

/* the tab strip: black, each tab a boxed cell, the open one in yellow */
#navigator-toolbox { background: #000000 !important; border-bottom: none !important; }
.tab-background { border-radius: 3px !important; border: 1.5px solid var(--petrel-dim) !important; box-shadow: none !important; background: #000000 !important; }
.tabbrowser-tab:hover .tab-background { border-color: var(--petrel-or) !important; background: rgba(255, 138, 28, 0.1) !important; }
.tabbrowser-tab[selected] .tab-background, .tabbrowser-tab[visuallyselected] .tab-background { border: 2px solid var(--petrel-hi) !important; }
.tabbrowser-tab[selected] .tab-label { color: var(--petrel-hi) !important; }
.tab-close-button { color: var(--petrel-or) !important; }
.tabbrowser-tab[soundplaying] .tab-icon-overlay, .tabbrowser-tab[soundplaying] .tab-label { color: var(--petrel-tur) !important; }

/* toolbar: a double rule beneath, buttons as boxed soft keys */
#nav-bar { background: #000000 !important; box-shadow: inset 0 -2px var(--petrel-or), inset 0 -5px #000000, inset 0 -6px var(--petrel-dim) !important; padding-bottom: 6px !important; }
#nav-bar:-moz-window-inactive { box-shadow: inset 0 -1.5px var(--petrel-dim) !important; }
#nav-bar toolbarbutton > .toolbarbutton-icon, #nav-bar toolbarbutton > .toolbarbutton-badge-stack {
  border: 1.5px solid var(--petrel-or) !important; border-radius: 2px !important;
}
#nav-bar toolbarbutton:hover > .toolbarbutton-icon, #nav-bar toolbarbutton:hover > .toolbarbutton-badge-stack { background: rgba(255, 138, 28, 0.16) !important; }
#urlbar-background, #searchbar { border-radius: 2px !important; border-width: 2px !important; }
#urlbar[focused] #urlbar-background { outline: 2px solid var(--petrel-tur) !important; outline-offset: -2px !important; }

/* menus and panels */
menupopup, panel { --panel-border-radius: 3px !important; }
menupopup > menuitem:hover, menupopup > menu:hover, menupopup > menuitem[_moz-menuactive], menupopup > menu[_moz-menuactive] {
  background-color: rgba(255, 138, 28, 0.16) !important; color: #FFC22E !important;
}

/* warnings: the notification bars go red */
notification-message[type="warning"], notification-message[type="critical"] {
  --message-bar-background-color: #E8341C !important; --message-bar-text-color: #FFF4EE !important;
}
CSS

  cat > "$p/chrome/userContent.css" <<'CSS'
/* bureau-firefox.sh v5 - ПЭТРЭЛ styling for Firefox's own pages (websites are untouched). */
@-moz-document url("about:newtab"), url("about:home"), url("about:privatebrowsing") {
  :root {
    --newtab-background-color: #000000 !important;
    --newtab-background-color-secondary: #000000 !important;
    --newtab-text-primary-color: #FF8A1C !important;
    --newtab-primary-action-background: #FFC22E !important;
    --newtab-element-hover-color: rgba(255, 138, 28, 0.12) !important;
    --newtab-border-color: #7E420F !important;
  }
  body { background: #000000 !important; font-family: "OpenGost Type B TT", "OpenGost Type B", "IBM Plex Sans", sans-serif !important; }
  .top-site-outer .tile { border: 1.5px solid #FF8A1C !important; border-radius: 3px !important; background: #000 !important; }
  .search-handoff-button, .search-wrapper input { border: 2px solid #FF8A1C !important; border-radius: 2px !important; background-color: #000 !important; }
}
/* no white flash on blank pages */
@-moz-document url("about:blank") {
  html { background-color: #000000 !important; }
}
CSS

  block='// Load chrome/userChrome.css and chrome/userContent.css
user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);
// "System theme - auto" (dark, following GNOME)
user_pref("extensions.activeThemeID", "default-theme@mozilla.org");'
  if (( START_PAGE )); then
    block+=$'\n// ПЭТРЭЛ start page as the home page\n'"user_pref(\"browser.startup.homepage\", \"$START_URL\");"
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
