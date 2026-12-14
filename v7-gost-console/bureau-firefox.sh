#!/usr/bin/env bash
# =============================================================================
#  bureau-firefox.sh  (v7, PETREL)  -  Firefox styling to match bureau-theme.sh (v7)
#
#  Dark only and soft: warm black, muted orange, slanted GOST lettering throughout, web
#  addresses in the fixed-width GOST and turquoise, the open tab marked with an amber line,
#  warning bars in red. Pages that don't pick their own fonts are shown in GOST too.
#  Start page, as a console: a framed screen with bracketed corners, seven-segment clock,
#  the date, a search line (/ to jump to it) and three labelled banks of bookmarks; keys
#  1-9 and A-C open them. Edit the list at the top of ~/.local/share/petrel/start.html.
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
<!-- PETREL start page (bureau-firefox.sh v7). Edit the bookmarks and the search address below;
     re-running the script rewrites this file, so keep a copy of your changes. -->
<script>
const SEARCH_URL = 'https://duckduckgo.com/?q=';
const COLUMNS = [
  {en: 'WORK', links: [
    {name: 'GitHub', url: 'https://github.com/'},
    {name: 'MDN', url: 'https://developer.mozilla.org/'},
    {name: 'Can I use', url: 'https://caniuse.com/'},
    {name: 'Fedora Docs', url: 'https://docs.fedoraproject.org/'},
  ]},
  {en: 'MAKE', links: [
    {name: 'Rhino Forum', url: 'https://discourse.mcneel.com/'},
    {name: 'Rio Grande', url: 'https://www.riogrande.com/'},
    {name: 'Are.na', url: 'https://www.are.na/'},
    {name: 'Ganoksin', url: 'https://www.ganoksin.com/'},
  ]},
  {en: 'LEISURE', links: [
    {name: 'YouTube', url: 'https://www.youtube.com/'},
    {name: 'Wikipedia', url: 'https://en.wikipedia.org/'},
    {name: 'Weather', url: 'https://weather.gc.ca/'},
    {name: 'Archive', url: 'https://archive.org/'},
  ]},
];
</script>
<style>
  :root {
    --ink: #D9934A; --soft: #B07A40; --dim: #6E4A26; --rule: #3A2A18; --faint: #2E2215; --hi: #E6B65C; --tur: #55B3A8; --red: #D3523C;
    --gost: "Petrel GOST", "OpenGost Type B TT", "OpenGost Type B", "IBM Plex Sans", sans-serif;
    --mono: "Petrel GOST Mono", "IBM Plex Mono", monospace;
  }
  * { box-sizing: border-box; }
  html, body { height: 100%; margin: 0; background: #0D0B09; }
  body { color: var(--ink); font-family: var(--gost); display: grid; place-items: center; overflow: auto; }
  /* the screen: a thin rule with bracketed corners */
  .screen { width: min(1000px, 92vw); padding: 30px 36px 26px; border: 1px solid var(--rule);
    background:
      linear-gradient(var(--soft), var(--soft)) left -1px top -1px / 16px 2px no-repeat,
      linear-gradient(var(--soft), var(--soft)) left -1px top -1px / 2px 16px no-repeat,
      linear-gradient(var(--soft), var(--soft)) right -1px top -1px / 16px 2px no-repeat,
      linear-gradient(var(--soft), var(--soft)) right -1px top -1px / 2px 16px no-repeat,
      linear-gradient(var(--soft), var(--soft)) left -1px bottom -1px / 16px 2px no-repeat,
      linear-gradient(var(--soft), var(--soft)) left -1px bottom -1px / 2px 16px no-repeat,
      linear-gradient(var(--soft), var(--soft)) right -1px bottom -1px / 16px 2px no-repeat,
      linear-gradient(var(--soft), var(--soft)) right -1px bottom -1px / 2px 16px no-repeat; }
  .top { display: flex; align-items: center; gap: 28px; }
  canvas#clock { display: block; }
  .date { font-size: 18px; color: var(--soft); letter-spacing: 0.08em; }
  .id { margin-left: auto; text-align: right; font: 14px var(--mono); letter-spacing: 0.08em; }
  .id b { color: var(--hi); font-weight: normal; }
  .id span { display: block; color: var(--dim); font-size: 12px; margin-top: 4px; }
  .rule { border-top: 1px solid var(--rule); margin: 22px 0 18px; }
  form { display: flex; align-items: center; gap: 14px; }
  form label { color: var(--soft); font: 15px var(--mono); white-space: nowrap; letter-spacing: 0.08em; }
  form input { flex: 1; background: #0B0907; border: 1px solid var(--rule); border-radius: 0; outline: 0;
    color: var(--hi); font: 17px var(--mono); caret-color: var(--hi); padding: 7px 10px; }
  form input:focus { border-color: var(--tur); }
  .cols { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 30px; margin-top: 26px; }
  .head { background: #2A1E12; border-left: 3px solid var(--hi); color: var(--hi); font-size: 13px;
    letter-spacing: 0.14em; padding: 5px 10px; margin-bottom: 8px; }
  a.item { display: flex; align-items: baseline; gap: 10px; padding: 6px 8px; color: var(--ink); text-decoration: none; }
  a.item .n { font: 13px var(--mono); color: var(--dim); }
  a.item .en { font-size: 15px; letter-spacing: 0.06em; text-transform: uppercase; white-space: nowrap; }
  a.item .dots { flex: 1; min-width: 0; overflow: hidden; white-space: nowrap; color: #4A3320; font: 13px var(--mono); }
  a.item .dots::before { content: ". . . . . . . . . . . . . . . . . . . . . . . . . . . . . . . . . . . ."; }
  a.item:hover, a.item:focus-visible { background: rgb(230 182 92 / 0.07); box-shadow: inset 3px 0 var(--hi); outline: 0; }
  a.item:hover .en, a.item:focus-visible .en, a.item:hover .n, a.item:focus-visible .n { color: var(--hi); }
  .keys { display: flex; gap: 30px; color: var(--dim); font: 12px var(--mono); letter-spacing: 0.06em; }
  .keys span b { color: var(--soft); font-weight: normal; }
  .keys .status { margin-left: auto; }
  .keys .status i { font-style: normal; color: var(--tur); }
</style>
</head>
<body>
<div class="screen">
  <div class="top">
    <canvas id="clock" width="236" height="56"></canvas>
    <div class="date" id="date">&nbsp;</div>
    <div class="id"><b>PETREL-4</b><span>NETWORK TERMINAL</span></div>
  </div>
  <div class="rule"></div>
  <form id="search" autocomplete="off">
    <label for="q">SEARCH &gt;</label>
    <input id="q" name="q" spellcheck="false">
  </form>
  <div class="cols" id="cols"></div>
  <div class="rule"></div>
  <div class="keys">
    <span><b>[1–9, A–C]</b> OPEN</span>
    <span><b>[/]</b> SEARCH</span>
    <span><b>[EDIT]</b> TOP OF start.html</span>
    <span class="status"><i>■</i> READY</span>
  </div>
</div>
<script>
  // seven-segment digits, the same shapes as the top bar clock
  const SEG = {0: 'abcdef', 1: 'bc', 2: 'abdeg', 3: 'abcdg', 4: 'bcfg', 5: 'acdfg', 6: 'acdefg', 7: 'abc', 8: 'abcdefg', 9: 'abcdfg'};
  function segment(ctx, x, y, w, h, t, s, slant) {
    const H = (x0, x1, yc) => [[x0 + t / 2, yc], [x0 + t, yc - t / 2], [x1 - t, yc - t / 2], [x1 - t / 2, yc], [x1 - t, yc + t / 2], [x0 + t, yc + t / 2]];
    const V = (xc, y0, y1) => [[xc, y0 + t / 2], [xc + t / 2, y0 + t], [xc + t / 2, y1 - t], [xc, y1 - t / 2], [xc - t / 2, y1 - t], [xc - t / 2, y0 + t]];
    const g = t * 0.45, mid = y + h / 2;
    const shapes = {a: H(g, w - g, y + t / 2), g: H(g, w - g, mid), d: H(g, w - g, y + h - t / 2),
      f: V(t / 2, y + g, mid - g), b: V(w - t / 2, y + g, mid - g), e: V(t / 2, mid + g, y + h - g), c: V(w - t / 2, mid + g, y + h - g)};
    ctx.beginPath();
    shapes[s].forEach(([px, py], i) => (i ? ctx.lineTo : ctx.moveTo).call(ctx, x + px + (y + h - py) * slant, py));
    ctx.closePath();
    ctx.fill();
  }
  function drawSegments(ctx, x, y, h, text) {
    const w = h * 0.5, t = h * 0.1, slant = 0.08, gap = h * 0.18;
    for (const ch of text) {
      if (ch === ':') {
        ctx.fillStyle = '#E6B65C';
        for (const fy of [0.32, 0.72]) ctx.fillRect(x + (h - h * fy) * slant + t * 0.2, y + h * fy - t / 2, t, t);
        x += t * 1.4 + gap * 0.6;
        continue;
      }
      const on = SEG[ch] || '';
      for (const s of 'abcdefg') {
        ctx.fillStyle = on.includes(s) ? '#E6B65C' : 'rgba(230,182,92,0.07)';
        segment(ctx, x, y, w, h, t, s, slant);
      }
      x += w + gap;
    }
  }
  const pad = v => String(v).padStart(2, '0');
  const EN_WD = ['SUNDAY', 'MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY', 'FRIDAY', 'SATURDAY'];
  const EN_MO = ['JANUARY', 'FEBRUARY', 'MARCH', 'APRIL', 'MAY', 'JUNE', 'JULY', 'AUGUST', 'SEPTEMBER', 'OCTOBER', 'NOVEMBER', 'DECEMBER'];
  const cv = document.getElementById('clock'), ctx = cv.getContext('2d');
  const dpr = window.devicePixelRatio || 1;
  cv.style.width = cv.width + 'px'; cv.style.height = cv.height + 'px';
  cv.width *= dpr; cv.height *= dpr; ctx.scale(dpr, dpr);
  function tick() {
    const d = new Date();
    ctx.clearRect(0, 0, 236, 56);
    drawSegments(ctx, 4, 4, 46, `${pad(d.getHours())}:${pad(d.getMinutes())}:${pad(d.getSeconds())}`);
    document.getElementById('date').textContent = `${EN_WD[d.getDay()]} ${d.getDate()} ${EN_MO[d.getMonth()]} ${d.getFullYear()}`;
  }
  tick();
  setInterval(tick, 1000);

  // bookmarks: numbered down each column, 1-9 then A, B, C
  const KEYS = '123456789ABC', byKey = {}, cols = document.getElementById('cols');
  let n = 0;
  for (const c of COLUMNS) {
    const col = document.createElement('div');
    const head = document.createElement('div');
    head.className = 'head';
    head.textContent = c.en;
    col.append(head);
    for (const b of c.links) {
      const a = document.createElement('a');
      a.className = 'item';
      a.href = b.url;
      const key = KEYS[n++] || '';
      a.innerHTML = '<span class="n"></span><span class="en"></span><span class="dots"></span>';
      a.children[0].textContent = key ? `[${key}]` : '';
      a.children[1].textContent = b.name;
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
