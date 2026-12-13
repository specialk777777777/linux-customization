#!/usr/bin/env bash
# =============================================================================
#  bureau-firefox.sh  -  PETREL styling for Firefox, matching bureau-theme.sh
#
#  Day   petrol-green tab strip, bone toolbar, petrol buttons, amber marks
#  Night petrol-black frame, amber tab text, amber focus and buttons
#  Follows GNOME's light/dark switch automatically.
#  Start page: the PETREL insignia among slow orbits, the time, and six bookmarks
#  (edit the list at the top of ~/.local/share/petrel/start.html). It opens when Firefox
#  starts and with the Home button; new tabs keep Firefox's own page, recoloured.
#
#  How: Firefox's own customisation files in your profile (no add-on, nothing to sign):
#    chrome/userChrome.css   - tabs, toolbars, address bar, menus, panels
#    chrome/userContent.css  - new tab page and blank pages
#    user.js                 - turns those files on, selects "System theme - auto",
#                              and sets the start page as your home page
#  GOST lettering for the interface; the address bar uses IBM Plex Mono so web
#  addresses stay unambiguous. Websites themselves are left exactly as they are.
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
  step "PETREL start page"
  mkdir -p "$START_DIR"
  cat > "$START_DIR/start.html" <<'HTML'
<!DOCTYPE html>
<html lang="ru">
<head>
<meta charset="utf-8">
<title>PETREL</title>
<meta name="color-scheme" content="light dark">
<!-- PETREL start page (bureau-firefox.sh). Edit the bookmarks below; re-running the script rewrites this file. -->
<script>
const BOOKMARKS = [
  {name: 'MDN', ru: 'СПРАВКА', url: 'https://developer.mozilla.org/'},
  {name: 'GitHub', ru: 'РЕПОЗИТОРИИ', url: 'https://github.com/'},
  {name: 'Can I use', ru: 'ПОДДЕРЖКА', url: 'https://caniuse.com/'},
  {name: 'Fedora Docs', ru: 'СИСТЕМА', url: 'https://docs.fedoraproject.org/'},
  {name: 'Are.na', ru: 'КАРТОТЕКА', url: 'https://www.are.na/'},
  {name: 'YouTube', ru: 'ЭФИР', url: 'https://www.youtube.com/'},
];
</script>
<style>
  :root {
    --bg: #E8E3D6; --bg2: #DCD5C5; --ink: #141B1C; --mark: #1B5153; --dim: rgb(20 27 28 / 0.55);
    --orbit: rgb(27 81 83 / 0.22); --orbit-hi: #D98E1F; --rule: rgb(20 27 28 / 0.25); --signal: #D98E1F;
    --gost: "OpenGost Type B TT", "OpenGost Type B", "IBM Plex Sans", sans-serif;
  }
  @media (prefers-color-scheme: dark) {
    :root {
      --bg: #070C0D; --bg2: #0D1A1B; --ink: #E6E0D0; --mark: #ECE6D6; --dim: rgb(230 224 208 / 0.5);
      --orbit: rgb(230 224 208 / 0.14); --orbit-hi: #F2A93B; --rule: rgb(230 224 208 / 0.22); --signal: #F2A93B;
    }
  }
  * { box-sizing: border-box; }
  html, body { height: 100%; margin: 0; }
  body {
    background: radial-gradient(ellipse at 50% 42%, var(--bg2) 0%, var(--bg) 62%);
    color: var(--ink); font-family: var(--gost); letter-spacing: 0.12em;
    display: grid; grid-template-rows: 1fr auto auto auto 1.1fr; justify-items: center; overflow: hidden;
  }
  .plot { grid-row: 2; width: min(74vw, 980px); aspect-ratio: 980 / 520; }
  .plot svg { width: 100%; height: 100%; overflow: visible; }
  .orbit { fill: none; stroke: var(--orbit); stroke-width: 1; vector-effect: non-scaling-stroke; }
  .orbit.hi { stroke: var(--orbit-hi); stroke-opacity: 0.55; }
  .tick { stroke: var(--orbit); stroke-width: 1; vector-effect: non-scaling-stroke; }
  .body { fill: var(--ink); }
  .body.hi { fill: var(--orbit-hi); }
  .insignia { fill: var(--mark); }
  .lbl { fill: var(--dim); font-size: 9px; letter-spacing: 2px; font-family: var(--gost); }
  .readout { grid-row: 3; text-align: center; margin-top: 1.5vh; }
  #time { font-size: clamp(36px, 5.2vw, 64px); color: var(--signal); letter-spacing: 0.18em; font-variant-numeric: tabular-nums; }
  #date { font-size: 13px; color: var(--dim); letter-spacing: 0.4em; margin-top: 4px; }
  nav { grid-row: 4; margin-top: 4.5vh; display: flex; gap: 0; }
  nav a {
    display: block; padding: 10px 26px 12px; color: var(--ink); text-decoration: none; text-align: center;
    border-left: 1px solid var(--rule); position: relative; transition: color 120ms;
  }
  nav a:first-child { border-left: none; }
  nav a .n { display: block; font-size: 15px; letter-spacing: 0.14em; }
  nav a .r { display: block; font-size: 9px; color: var(--dim); letter-spacing: 0.3em; margin-top: 4px; }
  nav a::before {
    content: ""; position: absolute; left: 50%; top: -6px; width: 9px; height: 8px; margin-left: -4.5px;
    background: var(--signal); clip-path: polygon(50% 0, 100% 100%, 0 100%); opacity: 0; transition: opacity 120ms;
  }
  nav a:hover, nav a:focus-visible { color: var(--signal); outline: none; }
  nav a:hover::before, nav a:focus-visible::before { opacity: 1; }
  .speed { width: min(60vw, 720px); height: 3px; margin: 2.4vh auto 0;
           background: linear-gradient(90deg, transparent, var(--rule)); clip-path: polygon(0 50%, 100% 0, 100% 100%); }
  @media (prefers-reduced-motion: reduce) { animateMotion { display: none; } }
</style>
</head>
<body>
<div class="plot">
<svg viewBox="-490 -260 980 520" role="img" aria-label="PETREL">
  <g transform="rotate(-11)">
    <ellipse class="orbit" id="o1" cx="0" cy="0" rx="250" ry="78"/>
    <ellipse class="orbit hi" id="o2" cx="0" cy="0" rx="345" ry="112"/>
    <ellipse class="orbit" id="o3" cx="0" cy="0" rx="455" ry="152"/>
    <g id="ticks"></g>
    <path id="p1" d="M250 0A250 78 0 1 1 -250 0A250 78 0 1 1 250 0" fill="none"/>
    <path id="p2" d="M-345 0A345 112 0 1 1 345 0A345 112 0 1 1 -345 0" fill="none"/>
    <path id="p3" d="M455 0A455 152 0 1 1 -455 0A455 152 0 1 1 455 0" fill="none"/>
    <circle class="body" r="3"><animateMotion dur="48s" repeatCount="indefinite"><mpath href="#p1"/></animateMotion></circle>
    <circle class="body hi" r="4"><animateMotion dur="90s" repeatCount="indefinite"><mpath href="#p2"/></animateMotion></circle>
    <path class="body" d="M0 -5L4.5 3H-4.5Z"><animateMotion dur="160s" repeatCount="indefinite" rotate="auto"><mpath href="#p3"/></animateMotion></path>
    <text class="lbl" x="458" y="-6">III</text><text class="lbl" x="348" y="-6">II</text><text class="lbl" x="253" y="-6">I</text>
  </g>
  <!-- the insignia, centred on the orbits -->
  <g transform="translate(-160 -151) scale(0.2115)">
    <path class="insignia" fill-rule="evenodd" transform="translate(-243 -188)" d="M1370.5 1287.5 L1368.0 1296.5 L1381.5 1296.5 L1385.0 1297.5 L1388.0 1300.0 L1388.0 1306.0 L1358.5 1416.5 L1357.0 1419.5 L1353.0 1422.5 L1347.5 1423.5 L1339.0 1423.5 L1336.5 1431.5 L1458.5 1431.5 L1472.0 1383.0 L1463.5 1383.0 L1457.5 1395.0 L1449.5 1406.0 L1441.5 1413.5 L1431.0 1420.0 L1421.0 1423.0 L1394.5 1423.0 L1391.5 1422.0 L1388.5 1418.5 L1390.0 1409.5 L1418.5 1303.0 L1423.0 1297.5 L1426.0 1296.5 L1442.0 1296.5 L1444.0 1287.5Z M1210.0 1287.5 L1207.5 1296.5 L1226.0 1297.0 L1229.5 1300.5 L1229.5 1305.0 L1199.5 1417.0 L1198.5 1419.0 L1194.5 1422.5 L1182.5 1423.5 L1180.0 1431.5 L1304.5 1431.5 L1319.5 1382.0 L1311.0 1382.5 L1305.5 1394.5 L1298.5 1404.5 L1289.5 1413.0 L1277.5 1419.5 L1261.5 1423.0 L1236.5 1423.0 L1231.0 1420.0 L1230.0 1416.0 L1244.0 1362.5 L1245.0 1361.5 L1258.0 1362.0 L1265.5 1365.5 L1269.0 1369.5 L1271.5 1376.0 L1271.5 1385.5 L1270.0 1393.0 L1278.5 1393.0 L1295.5 1328.0 L1287.5 1328.0 L1281.0 1340.5 L1273.0 1348.5 L1268.0 1351.0 L1262.0 1352.5 L1247.5 1353.0 L1247.0 1351.0 L1261.0 1301.0 L1266.5 1296.5 L1296.0 1296.5 L1305.0 1300.0 L1312.0 1307.0 L1315.0 1314.0 L1315.5 1327.5 L1314.0 1334.0 L1322.5 1334.0 L1333.0 1287.5Z M1040.0 1287.5 L1037.5 1296.5 L1057.0 1297.0 L1060.5 1300.5 L1060.5 1305.5 L1031.0 1416.0 L1029.0 1419.5 L1025.0 1422.5 L1012.0 1423.5 L1009.5 1431.5 L1081.5 1431.5 L1083.0 1423.5 L1066.0 1423.0 L1063.5 1422.0 L1061.0 1418.5 L1075.0 1363.0 L1076.5 1361.0 L1090.5 1361.0 L1097.5 1362.0 L1103.0 1364.5 L1108.0 1370.5 L1109.5 1376.0 L1109.5 1385.5 L1107.5 1401.0 L1107.5 1413.0 L1110.0 1421.5 L1116.0 1428.5 L1121.5 1431.5 L1125.5 1432.5 L1137.5 1432.5 L1143.0 1431.0 L1151.0 1426.5 L1160.0 1416.0 L1164.0 1406.5 L1157.5 1405.0 L1155.0 1410.5 L1148.5 1418.5 L1144.0 1420.5 L1141.5 1420.0 L1138.5 1415.5 L1136.5 1387.5 L1135.0 1380.5 L1132.5 1374.5 L1129.5 1370.0 L1123.0 1364.0 L1110.5 1359.0 L1111.5 1358.0 L1128.0 1357.0 L1141.0 1354.0 L1154.0 1347.0 L1160.0 1341.0 L1165.0 1331.5 L1166.5 1319.0 L1165.0 1311.0 L1159.5 1301.0 L1153.5 1295.5 L1146.5 1291.5 L1138.5 1289.0 L1131.5 1288.0Z M1131.0 1303.0 L1134.0 1308.0 L1135.5 1313.5 L1135.0 1325.0 L1131.0 1336.0 L1124.0 1344.5 L1116.5 1349.0 L1105.5 1352.0 L1078.0 1352.0 L1090.5 1304.0 L1092.5 1300.0 L1095.0 1297.5 L1101.0 1296.0 L1117.5 1296.5 L1123.5 1298.0Z M897.5 1287.5 L878.5 1340.0 L886.5 1340.0 L893.5 1326.0 L901.5 1314.0 L910.5 1304.0 L917.5 1299.0 L924.5 1296.5 L933.0 1296.5 L937.5 1299.5 L938.0 1305.5 L908.0 1416.5 L904.5 1421.0 L900.5 1423.0 L883.5 1423.5 L881.5 1431.5 L959.0 1431.5 L961.0 1423.5 L948.5 1423.5 L942.5 1422.5 L939.5 1420.5 L938.5 1418.5 L938.5 1414.5 L968.5 1302.5 L972.0 1298.0 L976.0 1296.5 L985.5 1296.5 L994.0 1300.0 L999.0 1306.0 L1001.0 1313.0 L1001.0 1325.5 L998.5 1340.0 L1007.0 1340.0 L1019.5 1287.5Z M734.0 1287.5 L731.5 1296.5 L750.0 1297.0 L753.5 1300.5 L753.5 1305.5 L723.5 1417.5 L721.5 1420.5 L718.5 1422.5 L706.5 1423.5 L704.5 1431.5 L828.5 1431.5 L844.0 1382.5 L835.5 1382.5 L830.5 1393.0 L823.5 1403.5 L815.0 1412.0 L803.0 1419.0 L795.0 1421.5 L786.0 1423.0 L760.5 1423.0 L755.0 1420.0 L754.5 1414.0 L769.0 1361.5 L782.0 1362.0 L789.0 1365.0 L793.0 1369.0 L795.5 1375.0 L795.5 1387.0 L794.5 1393.0 L802.5 1393.0 L819.5 1328.0 L811.5 1328.0 L804.5 1341.5 L795.5 1349.5 L786.5 1352.5 L771.5 1353.0 L771.0 1351.5 L783.0 1306.5 L785.5 1300.5 L788.5 1297.5 L791.0 1296.5 L820.0 1296.5 L829.0 1300.0 L836.5 1307.5 L839.5 1315.0 L840.0 1324.0 L838.5 1334.0 L846.5 1334.0 L857.0 1287.5Z M570.5 379.5 L598.5 389.0 L634.5 404.0 L668.0 420.5 L705.5 442.0 L738.0 463.5 L766.0 484.5 L787.0 502.0 L811.0 524.5 L404.5 1228.5 L402.5 1230.0 L263.5 1238.5 L264.0 1241.0 L381.0 1242.5 L396.0 1243.5 L252.5 1492.0 L1747.0 1492.0 L1000.0 197.5 L858.0 442.5 L827.0 427.0 L792.0 412.0 L753.0 398.5 L715.5 388.5 L671.5 380.5 L633.5 377.0 L595.5 377.0Z M585.0 1286.5 L596.5 1246.0 L701.0 1247.5 L702.5 1248.5 L695.5 1260.0 L683.5 1272.5 L674.5 1278.5 L658.5 1285.0 L645.5 1288.0 L630.5 1289.5 L610.5 1289.5 L587.0 1287.5Z M604.0 1216.5 L616.5 1169.5 L618.5 1165.5 L623.0 1161.0 L626.0 1159.5 L638.0 1157.5 L657.5 1157.5 L674.5 1159.5 L687.0 1163.0 L695.0 1167.0 L701.5 1172.5 L707.0 1180.0 L710.5 1188.5 L712.5 1203.0 L711.5 1210.0Z M820.5 534.0 L847.0 563.0 L868.0 590.0 L883.5 613.0 L898.0 638.0 L910.5 663.5 L925.5 701.5 L936.0 735.0 L947.0 781.0 L954.0 821.0 L959.0 860.5 L962.5 903.5 L964.0 938.0 L964.0 1003.5 L962.0 1047.0 L956.5 1107.5 L950.0 1147.0 L1035.0 1145.0 L1055.0 1145.5 L1048.0 1157.0 L946.0 1160.5 L936.5 1180.0 L1069.5 1175.5 L1079.5 1176.0 L1071.5 1187.0 L755.5 1207.0 L751.0 1189.5 L745.5 1179.0 L740.0 1171.5 L733.5 1165.0 L723.0 1157.5 L704.5 1149.5 L689.0 1146.0 L664.5 1143.5 L535.0 1143.5 L531.5 1157.5 L562.5 1158.0 L569.5 1160.5 L573.5 1165.5 L574.0 1173.0 L561.0 1219.5 L420.0 1228.5 L419.5 1228.0Z M999.5 224.0 L1003.0 228.5 L1724.5 1478.5 L1724.0 1479.0 L275.0 1478.5 L411.5 1243.0 L543.5 1245.0 L554.0 1246.0 L511.0 1406.0 L506.0 1412.5 L499.5 1416.0 L492.0 1417.5 L473.0 1417.5 L469.5 1431.5 L594.0 1431.5 L597.0 1417.5 L565.0 1417.0 L558.0 1414.0 L555.0 1410.5 L554.0 1407.5 L554.0 1403.0 L581.5 1301.5 L587.5 1301.0 L611.0 1303.0 L643.5 1303.0 L669.0 1300.0 L688.0 1295.5 L703.0 1290.0 L714.0 1284.5 L727.5 1275.5 L741.0 1262.0 L749.0 1248.5 L1483.0 1260.0 L1349.0 1173.5 L1199.0 1173.0 L1202.0 1154.5 L1204.0 1130.5 L1204.5 1064.5 L1201.5 1017.0 L1194.5 959.5 L1184.0 903.5 L1171.0 852.0 L1152.5 795.5 L1132.0 745.5 L1108.0 697.5 L1081.0 652.5 L1051.0 610.0 L1021.0 573.5 L984.0 535.0 L946.5 502.0 L909.0 474.0 L869.5 449.0Z"/>
  </g>
</svg>
</div>
<div class="readout">
  <div id="time">--:--</div>
  <div id="date">&nbsp;</div>
  <div class="speed"></div>
</div>
<nav id="bm"></nav>
<script>
  const WD = ['ВС', 'ПН', 'ВТ', 'СР', 'ЧТ', 'ПТ', 'СБ'];
  const MO = ['I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X', 'XI', 'XII'];
  const pad = v => String(v).padStart(2, '0');
  function tick() {
    const d = new Date();
    document.getElementById('time').textContent = `${pad(d.getHours())}:${pad(d.getMinutes())}`;
    document.getElementById('date').textContent = `${WD[d.getDay()]} · ${d.getDate()}.${MO[d.getMonth()]}.${d.getFullYear()}`;
  }
  tick();
  setInterval(tick, 1000);
  const nav = document.getElementById('bm');
  for (const b of BOOKMARKS) {
    const a = document.createElement('a');
    a.href = b.url;
    const n = document.createElement('span'); n.className = 'n'; n.textContent = b.name.toUpperCase();
    const r = document.createElement('span'); r.className = 'r'; r.textContent = b.ru;
    a.append(n, r);
    nav.append(a);
  }
  // degree ticks on the outer orbit, like a plotting board
  const g = document.getElementById('ticks'), NS = 'http://www.w3.org/2000/svg';
  for (let i = 0; i < 72; i++) {
    const t = i / 72 * 2 * Math.PI, x = 455 * Math.cos(t), y = 152 * Math.sin(t), k = i % 6 === 0 ? 9 : 4;
    const nx = Math.cos(t) / 455, ny = Math.sin(t) / 152, nl = Math.hypot(nx, ny);
    const l = document.createElementNS(NS, 'line');
    l.setAttribute('class', 'tick');
    l.setAttribute('x1', x); l.setAttribute('y1', y);
    l.setAttribute('x2', x + nx / nl * k); l.setAttribute('y2', y + ny / nl * k);
    g.append(l);
  }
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
/* bureau-firefox.sh - PETREL interface styling. Delete this file (or run --undo) to remove it. */

/* ---------- Day: turquoise frame, drafting-paper toolbar, signal red ---------- */
:root {
  --petrel-font: "OpenGost Type B TT", "OpenGost Type B", "IBM Plex Sans", sans-serif;
  --petrel-mono: "IBM Plex Mono", monospace;
  --petrel-accent: #E09A2D;

  --lwt-accent-color: #143F41 !important;
  --lwt-accent-color-inactive: #1B5153 !important;
  --lwt-text-color: #F3EFE5 !important;
  --lwt-tab-text: #F3EFE5 !important;
  --tab-selected-bgcolor: #E8E3D6 !important;
  --tab-selected-textcolor: #141B1C !important;
  --tab-hover-background-color: rgba(233, 226, 208, 0.16) !important;
  --toolbar-bgcolor: #E8E3D6 !important;
  --toolbar-color: #141B1C !important;
  --toolbarbutton-icon-fill: #141B1C !important;
  --toolbar-field-background-color: #F4F1E9 !important;
  --toolbar-field-color: #141B1C !important;
  --toolbar-field-border-color: #CFC6B0 !important;
  --toolbar-field-focus-background-color: #FBF9F3 !important;
  --toolbar-field-focus-color: #141B1C !important;
  --toolbar-field-focus-border-color: #1B5153 !important;
  --urlbarView-highlight-background: #1B5153 !important;
  --urlbarView-highlight-color: #F4F1E9 !important;
  --arrowpanel-background: #F4F1E9 !important;
  --arrowpanel-color: #141B1C !important;
  --arrowpanel-border-color: #CFC6B0 !important;
  --panel-separator-color: #CFC6B0 !important;
  --sidebar-background-color: #DFD9CA !important;
  --sidebar-text-color: #141B1C !important;
  --chrome-content-separator-color: #CFC6B0 !important;
  --focus-outline-color: #1B5153 !important;
  --color-accent-primary: #1B5153 !important;
  --color-accent-primary-hover: #246567 !important;
  --color-accent-primary-active: #103335 !important;
  --button-primary-bgcolor: #1B5153 !important;
  --button-primary-color: #F4F1E9 !important;
  --tab-border-radius: 2px !important;
  --toolbarbutton-border-radius: 3px !important;
}

/* ---------- Night: control room, phosphor mint, lit red ---------- */
@media (prefers-color-scheme: dark) {
  :root {
    --petrel-accent: #F2A93B;
    --lwt-accent-color: #070C0D !important;
    --lwt-accent-color-inactive: #0B1516 !important;
    --lwt-text-color: #F2B456 !important;
    --lwt-tab-text: #F2B456 !important;
    --tab-selected-bgcolor: #122123 !important;
    --tab-selected-textcolor: #E6E0D0 !important;
    --tab-hover-background-color: rgba(127, 230, 196, 0.08) !important;
    --toolbar-bgcolor: #122123 !important;
    --toolbar-color: #E6E0D0 !important;
    --toolbarbutton-icon-fill: #E6E0D0 !important;
    --toolbar-field-background-color: #070C0D !important;
    --toolbar-field-color: #E6E0D0 !important;
    --toolbar-field-border-color: #1D3537 !important;
    --toolbar-field-focus-background-color: #081011 !important;
    --toolbar-field-focus-color: #F2B456 !important;
    --toolbar-field-focus-border-color: #F2A93B !important;
    --urlbarView-highlight-background: #1F3A3C !important;
    --urlbarView-highlight-color: #E6E0D0 !important;
    --arrowpanel-background: #16292B !important;
    --arrowpanel-color: #E6E0D0 !important;
    --arrowpanel-border-color: #1D3537 !important;
    --panel-separator-color: #1D3537 !important;
    --sidebar-background-color: #0F1B1C !important;
    --sidebar-text-color: #E6E0D0 !important;
    --chrome-content-separator-color: #1D3537 !important;
    --focus-outline-color: #F2A93B !important;
    --color-accent-primary: #F2A93B !important;
    --color-accent-primary-hover: #F5B95A !important;
    --color-accent-primary-active: #D98E1F !important;
    --button-primary-bgcolor: #F2A93B !important;
    --button-primary-color: #141008 !important;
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
/* bureau-firefox.sh - PETREL styling for Firefox's own pages (websites are untouched). */
@-moz-document url("about:newtab"), url("about:home") {
  :root {
    --newtab-background-color: #E8E3D6 !important;
    --newtab-background-color-secondary: #F4F1E9 !important;
    --newtab-text-primary-color: #141B1C !important;
    --newtab-primary-action-background: #1B5153 !important;
    --newtab-element-hover-color: #DFD9CA !important;
    --newtab-border-color: #CFC6B0 !important;
  }
  body {
    background-color: #E8E3D6 !important;
    font-family: "OpenGost Type B TT", "OpenGost Type B", "IBM Plex Sans", sans-serif !important;
  }
  @media (prefers-color-scheme: dark) {
    :root {
      --newtab-background-color: #070C0D !important;
      --newtab-background-color-secondary: #122123 !important;
      --newtab-text-primary-color: #E6E0D0 !important;
      --newtab-primary-action-background: #F2A93B !important;
      --newtab-element-hover-color: #16292B !important;
      --newtab-border-color: #1D3537 !important;
    }
    body { background-color: #070C0D !important; }
  }
}
/* no white flash on blank pages */
@-moz-document url("about:blank") {
  html { background-color: #E8E3D6 !important; }
  @media (prefers-color-scheme: dark) { html { background-color: #070C0D !important; } }
}
CSS

  block='// Load chrome/userChrome.css and chrome/userContent.css
user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);
// "System theme - auto", so Firefox follows GNOME light/dark
user_pref("extensions.activeThemeID", "default-theme@mozilla.org");'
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
