#!/usr/bin/env bash
# =============================================================================
#  bureau-login-boot.sh  -  PETREL styling for the boot screen, login screen and lock screen
#
#  BOOT    Replaces Fedora's boot splash. By default it reuses the firmware's ROG logo;
#          this swaps it for the PETREL insignia assembling itself: the triangle traces
#          from its apex, the crescent sail rises inside it, the hull streaks out and the
#          lettering sets in. An amber speed line underneath fills as the system boots.
#          The disk-encryption passphrase prompt is restyled to match.
#          NOTE: the ROG logo that flashes for a second or two right at power-on is drawn
#          by ASUS's firmware, before Linux exists. It can't be changed safely, so this
#          leaves it alone. Everything after it is ours.
#  LOGIN   The night Goya with the insignia's crescent (from bureau-theme.sh), GOST type,
#          an amber accent, a 24-hour clock and the full insignia at the bottom.
#  LOCK    Lock screen text in GOST lettering. (The lock-screen picture and the clock's
#          triangle come with bureau-theme.sh.)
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
  background-color: #050A0B;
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
  A="$WORK/ply"; mkdir -p "$A/svg"
  # The PETREL insignia, traced into parts (logo units), and the animation that assembles it
  cat > "$WORK/parts.json" <<'JSON'
{"tri":"M999.0 197.0 L861.0 436.0 L858.0 442.5 L865.5 448.0 L868.5 449.0 L871.0 448.0 L997.0 229.0 L1000.0 225.5 L1723.5 1478.0 L276.0 1478.0 L411.5 1244.0 L414.5 1244.0 L423.0 1229.0 L423.0 1228.0 L421.5 1228.0 L421.0 1227.0 L820.5 535.5 L820.5 534.0 L817.5 529.5 L813.5 526.0 L810.0 524.5 L404.0 1228.0 L401.5 1230.0 L394.5 1242.5 L393.5 1246.5 L252.0 1491.0 L252.0 1492.5 L1747.5 1492.5 L1747.5 1491.0 L1004.0 203.0 L1000.5 197.0Z","sail":"M570.0 379.0 L571.0 380.5 L598.0 389.5 L625.0 400.5 L641.5 408.0 L679.5 427.5 L705.0 442.5 L732.5 460.5 L773.5 491.5 L802.0 516.5 L811.0 526.0 L815.0 528.5 L819.5 534.5 L833.0 548.0 L851.0 569.0 L867.5 590.5 L883.0 613.5 L897.5 638.5 L907.5 658.5 L925.0 702.0 L934.5 732.0 L942.5 763.0 L951.0 805.5 L955.0 831.5 L959.5 871.5 L963.5 938.5 L963.0 1019.0 L958.5 1084.5 L955.0 1115.0 L949.5 1147.5 L1035.5 1145.5 L1053.5 1146.0 L1047.5 1156.5 L945.5 1160.0 L936.0 1180.5 L1077.5 1176.0 L1078.0 1177.0 L1072.5 1185.5 L1081.0 1185.5 L1258.5 1174.0 L1258.5 1173.0 L1199.5 1172.5 L1203.0 1150.5 L1205.0 1120.5 L1205.0 1064.0 L1202.5 1022.0 L1198.5 984.0 L1191.5 938.0 L1182.0 892.0 L1171.5 851.5 L1158.0 809.0 L1143.5 770.5 L1129.5 738.5 L1111.5 702.5 L1095.0 673.5 L1072.5 638.5 L1051.5 609.5 L1025.0 577.0 L1004.5 554.5 L976.5 527.0 L947.0 501.5 L927.0 486.0 L896.0 464.5 L870.0 448.5 L863.0 445.5 L859.0 442.0 L857.5 442.0 L816.5 421.5 L792.5 411.5 L760.0 400.0 L732.5 392.0 L694.0 383.5 L668.0 379.5 L634.0 376.5 L595.0 376.5Z","wedge":"M402.5 1229.5 L263.0 1238.0 L263.0 1241.0 L395.0 1243.5Z M1480.5 1258.5 L1480.5 1257.5 L1349.5 1173.0 L1258.0 1173.0 L1072.5 1185.0 L1071.0 1186.5 L761.5 1206.5 L740.0 1206.5 L711.5 1208.5 L711.0 1209.5 L612.5 1216.0 L601.0 1215.5 L562.5 1218.0 L558.5 1219.5 L425.5 1227.5 L422.0 1228.5 L414.0 1242.5 L414.0 1244.0 L553.0 1246.0 L553.5 1247.5 L558.5 1248.0 L596.0 1248.0 L597.0 1246.5 L699.5 1248.0 L701.5 1248.5 L702.0 1249.5 L728.0 1250.0 L766.5 1249.0 L1024.5 1253.5Z","P":"M748.5 1249.5 L701.5 1249.0 L696.5 1257.5 L687.0 1268.5 L681.0 1273.5 L669.0 1280.5 L658.0 1284.5 L645.0 1287.5 L630.0 1289.0 L611.0 1289.0 L587.5 1287.0 L586.0 1286.0 L596.0 1247.5 L553.5 1247.0 L510.5 1405.5 L505.5 1412.0 L499.0 1415.5 L491.5 1417.0 L472.5 1417.0 L469.0 1432.0 L594.5 1432.0 L597.5 1417.0 L565.5 1416.5 L558.5 1413.5 L555.5 1410.0 L554.5 1407.0 L556.0 1397.5 L582.0 1302.0 L587.0 1301.5 L610.5 1303.5 L644.0 1303.5 L669.5 1300.5 L688.5 1296.0 L703.5 1290.5 L714.5 1285.0 L728.0 1276.0 L741.5 1262.5 L746.5 1255.0Z M534.0 1143.5 L531.0 1158.0 L562.0 1158.5 L569.0 1161.0 L573.0 1166.0 L573.5 1172.5 L561.0 1219.0 L604.5 1216.0 L616.5 1171.5 L619.0 1166.0 L623.5 1161.5 L626.5 1160.0 L638.5 1158.0 L657.0 1158.0 L674.0 1160.0 L686.5 1163.5 L694.5 1167.5 L701.0 1173.0 L708.0 1183.5 L711.5 1196.5 L711.5 1209.0 L755.5 1206.5 L754.5 1198.5 L751.5 1189.0 L746.0 1178.5 L740.5 1171.0 L734.0 1164.5 L723.5 1157.0 L714.5 1152.5 L701.5 1148.0 L682.5 1144.5 L665.0 1143.0Z","E0":"M733.5 1287.0 L731.0 1297.0 L749.5 1297.5 L753.0 1301.0 L753.0 1305.0 L723.0 1417.0 L721.0 1420.0 L718.0 1422.0 L706.0 1423.0 L704.0 1432.0 L829.0 1432.0 L844.5 1382.0 L835.0 1382.0 L830.0 1392.5 L823.0 1403.0 L814.5 1411.5 L802.5 1418.5 L794.5 1421.0 L785.5 1422.5 L761.0 1422.5 L755.5 1419.5 L755.0 1414.5 L769.5 1362.0 L781.5 1362.5 L788.5 1365.5 L792.5 1369.5 L795.0 1375.5 L795.0 1386.5 L794.0 1393.5 L803.0 1393.5 L819.5 1332.0 L820.0 1327.5 L811.0 1327.5 L804.0 1341.0 L795.0 1349.0 L786.0 1352.0 L772.0 1352.5 L772.5 1348.0 L783.5 1307.0 L786.0 1301.0 L789.0 1298.0 L791.5 1297.0 L819.5 1297.0 L828.5 1300.5 L836.0 1308.0 L839.0 1315.5 L839.5 1323.5 L838.0 1334.5 L847.0 1334.5 L856.0 1297.0 L857.5 1287.0Z","T1":"M897.0 1287.0 L878.5 1337.0 L878.0 1340.5 L887.0 1340.5 L894.0 1326.5 L902.0 1314.5 L911.0 1304.5 L918.0 1299.5 L925.0 1297.0 L932.5 1297.0 L937.0 1300.0 L937.5 1305.0 L907.5 1416.0 L904.0 1420.5 L900.0 1422.5 L883.0 1423.0 L881.0 1432.0 L959.5 1432.0 L961.5 1423.0 L943.0 1422.0 L940.0 1420.0 L939.0 1415.0 L969.0 1303.0 L972.5 1298.5 L976.5 1297.0 L987.5 1297.5 L993.5 1300.5 L998.5 1306.5 L1000.5 1313.5 L1000.5 1325.0 L998.0 1340.5 L1007.5 1340.5 L1019.5 1292.0 L1020.0 1287.0Z","R2":"M1039.5 1287.0 L1037.0 1297.0 L1056.5 1297.5 L1060.0 1301.0 L1060.0 1305.0 L1030.5 1415.5 L1028.5 1419.0 L1024.5 1422.0 L1011.5 1423.0 L1009.0 1432.0 L1082.0 1432.0 L1083.5 1423.0 L1066.5 1422.5 L1064.0 1421.5 L1061.5 1418.0 L1075.5 1363.5 L1077.0 1361.5 L1097.0 1362.5 L1102.5 1365.0 L1107.5 1371.0 L1109.0 1376.5 L1109.0 1385.0 L1107.0 1400.5 L1107.0 1413.5 L1109.5 1422.0 L1115.5 1429.0 L1121.0 1432.0 L1125.0 1433.0 L1138.0 1433.0 L1143.5 1431.5 L1151.5 1427.0 L1160.5 1416.5 L1164.5 1408.5 L1164.5 1406.0 L1157.0 1404.5 L1151.5 1414.5 L1146.5 1419.0 L1142.0 1419.5 L1139.0 1415.0 L1137.5 1390.5 L1134.0 1376.0 L1130.0 1369.5 L1125.5 1365.0 L1113.0 1359.0 L1128.5 1357.5 L1141.5 1354.5 L1154.5 1347.5 L1160.5 1341.5 L1165.5 1332.0 L1167.0 1324.5 L1167.0 1318.5 L1165.5 1310.5 L1160.0 1300.5 L1154.0 1295.0 L1147.0 1291.0 L1139.0 1288.5 L1132.0 1287.5Z M1130.5 1303.5 L1133.5 1308.5 L1135.0 1314.0 L1134.5 1324.5 L1130.5 1335.5 L1123.5 1344.0 L1116.0 1348.5 L1108.0 1351.0 L1100.5 1352.0 L1079.0 1351.5 L1091.0 1304.5 L1093.0 1300.5 L1095.5 1298.0 L1101.5 1296.5 L1117.0 1297.0 L1123.0 1298.5Z","E3":"M1209.5 1287.0 L1207.0 1297.0 L1225.5 1297.5 L1228.5 1300.0 L1229.0 1304.5 L1199.0 1416.5 L1198.0 1418.5 L1194.0 1422.0 L1182.0 1423.0 L1179.5 1432.0 L1305.0 1432.0 L1320.0 1384.0 L1320.0 1381.5 L1310.5 1382.0 L1305.0 1394.0 L1298.0 1404.0 L1289.0 1412.5 L1277.0 1419.0 L1261.0 1422.5 L1237.0 1422.5 L1233.0 1421.0 L1230.5 1416.5 L1244.5 1363.0 L1245.5 1362.0 L1257.5 1362.5 L1265.0 1366.0 L1268.5 1370.0 L1271.0 1376.5 L1271.0 1385.0 L1269.5 1393.5 L1279.0 1393.5 L1296.0 1327.5 L1287.0 1327.5 L1280.5 1340.0 L1272.5 1348.0 L1267.5 1350.5 L1261.5 1352.0 L1248.0 1352.5 L1247.5 1351.5 L1261.5 1301.5 L1267.0 1297.0 L1295.5 1297.0 L1304.5 1300.5 L1311.5 1307.5 L1314.5 1314.5 L1315.0 1327.0 L1313.5 1334.5 L1323.0 1334.5 L1333.5 1287.0Z","L4":"M1370.0 1287.0 L1367.5 1297.0 L1381.0 1297.0 L1384.5 1298.0 L1387.5 1300.5 L1387.5 1305.5 L1358.0 1416.0 L1356.5 1419.0 L1352.5 1422.0 L1347.0 1423.0 L1338.5 1423.0 L1336.0 1432.0 L1459.0 1432.0 L1472.5 1382.5 L1463.0 1382.5 L1457.0 1394.5 L1449.0 1405.5 L1441.0 1413.0 L1430.5 1419.5 L1420.5 1422.5 L1395.0 1422.5 L1392.0 1421.5 L1389.0 1418.0 L1419.0 1303.5 L1423.5 1298.0 L1426.5 1297.0 L1442.5 1297.0 L1444.5 1287.0Z","all":"M1370.5 1287.5 L1368.0 1296.5 L1381.5 1296.5 L1385.0 1297.5 L1388.0 1300.0 L1388.0 1306.0 L1358.5 1416.5 L1357.0 1419.5 L1353.0 1422.5 L1347.5 1423.5 L1339.0 1423.5 L1336.5 1431.5 L1458.5 1431.5 L1472.0 1383.0 L1463.5 1383.0 L1457.5 1395.0 L1449.5 1406.0 L1441.5 1413.5 L1431.0 1420.0 L1421.0 1423.0 L1394.5 1423.0 L1391.5 1422.0 L1388.5 1418.5 L1390.0 1409.5 L1418.5 1303.0 L1423.0 1297.5 L1426.0 1296.5 L1442.0 1296.5 L1444.0 1287.5Z M1210.0 1287.5 L1207.5 1296.5 L1226.0 1297.0 L1229.5 1300.5 L1229.5 1305.0 L1199.5 1417.0 L1198.5 1419.0 L1194.5 1422.5 L1182.5 1423.5 L1180.0 1431.5 L1304.5 1431.5 L1319.5 1382.0 L1311.0 1382.5 L1305.5 1394.5 L1298.5 1404.5 L1289.5 1413.0 L1277.5 1419.5 L1261.5 1423.0 L1236.5 1423.0 L1231.0 1420.0 L1230.0 1416.0 L1244.0 1362.5 L1245.0 1361.5 L1258.0 1362.0 L1265.5 1365.5 L1269.0 1369.5 L1271.5 1376.0 L1271.5 1385.5 L1270.0 1393.0 L1278.5 1393.0 L1295.5 1328.0 L1287.5 1328.0 L1281.0 1340.5 L1273.0 1348.5 L1268.0 1351.0 L1262.0 1352.5 L1247.5 1353.0 L1247.0 1351.0 L1261.0 1301.0 L1266.5 1296.5 L1296.0 1296.5 L1305.0 1300.0 L1312.0 1307.0 L1315.0 1314.0 L1315.5 1327.5 L1314.0 1334.0 L1322.5 1334.0 L1333.0 1287.5Z M1040.0 1287.5 L1037.5 1296.5 L1057.0 1297.0 L1060.5 1300.5 L1060.5 1305.5 L1031.0 1416.0 L1029.0 1419.5 L1025.0 1422.5 L1012.0 1423.5 L1009.5 1431.5 L1081.5 1431.5 L1083.0 1423.5 L1066.0 1423.0 L1063.5 1422.0 L1061.0 1418.5 L1075.0 1363.0 L1076.5 1361.0 L1090.5 1361.0 L1097.5 1362.0 L1103.0 1364.5 L1108.0 1370.5 L1109.5 1376.0 L1109.5 1385.5 L1107.5 1401.0 L1107.5 1413.0 L1110.0 1421.5 L1116.0 1428.5 L1121.5 1431.5 L1125.5 1432.5 L1137.5 1432.5 L1143.0 1431.0 L1151.0 1426.5 L1160.0 1416.0 L1164.0 1406.5 L1157.5 1405.0 L1155.0 1410.5 L1148.5 1418.5 L1144.0 1420.5 L1141.5 1420.0 L1138.5 1415.5 L1136.5 1387.5 L1135.0 1380.5 L1132.5 1374.5 L1129.5 1370.0 L1123.0 1364.0 L1110.5 1359.0 L1111.5 1358.0 L1128.0 1357.0 L1141.0 1354.0 L1154.0 1347.0 L1160.0 1341.0 L1165.0 1331.5 L1166.5 1319.0 L1165.0 1311.0 L1159.5 1301.0 L1153.5 1295.5 L1146.5 1291.5 L1138.5 1289.0 L1131.5 1288.0Z M1131.0 1303.0 L1134.0 1308.0 L1135.5 1313.5 L1135.0 1325.0 L1131.0 1336.0 L1124.0 1344.5 L1116.5 1349.0 L1105.5 1352.0 L1078.0 1352.0 L1090.5 1304.0 L1092.5 1300.0 L1095.0 1297.5 L1101.0 1296.0 L1117.5 1296.5 L1123.5 1298.0Z M897.5 1287.5 L878.5 1340.0 L886.5 1340.0 L893.5 1326.0 L901.5 1314.0 L910.5 1304.0 L917.5 1299.0 L924.5 1296.5 L933.0 1296.5 L937.5 1299.5 L938.0 1305.5 L908.0 1416.5 L904.5 1421.0 L900.5 1423.0 L883.5 1423.5 L881.5 1431.5 L959.0 1431.5 L961.0 1423.5 L948.5 1423.5 L942.5 1422.5 L939.5 1420.5 L938.5 1418.5 L938.5 1414.5 L968.5 1302.5 L972.0 1298.0 L976.0 1296.5 L985.5 1296.5 L994.0 1300.0 L999.0 1306.0 L1001.0 1313.0 L1001.0 1325.5 L998.5 1340.0 L1007.0 1340.0 L1019.5 1287.5Z M734.0 1287.5 L731.5 1296.5 L750.0 1297.0 L753.5 1300.5 L753.5 1305.5 L723.5 1417.5 L721.5 1420.5 L718.5 1422.5 L706.5 1423.5 L704.5 1431.5 L828.5 1431.5 L844.0 1382.5 L835.5 1382.5 L830.5 1393.0 L823.5 1403.5 L815.0 1412.0 L803.0 1419.0 L795.0 1421.5 L786.0 1423.0 L760.5 1423.0 L755.0 1420.0 L754.5 1414.0 L769.0 1361.5 L782.0 1362.0 L789.0 1365.0 L793.0 1369.0 L795.5 1375.0 L795.5 1387.0 L794.5 1393.0 L802.5 1393.0 L819.5 1328.0 L811.5 1328.0 L804.5 1341.5 L795.5 1349.5 L786.5 1352.5 L771.5 1353.0 L771.0 1351.5 L783.0 1306.5 L785.5 1300.5 L788.5 1297.5 L791.0 1296.5 L820.0 1296.5 L829.0 1300.0 L836.5 1307.5 L839.5 1315.0 L840.0 1324.0 L838.5 1334.0 L846.5 1334.0 L857.0 1287.5Z M570.5 379.5 L598.5 389.0 L634.5 404.0 L668.0 420.5 L705.5 442.0 L738.0 463.5 L766.0 484.5 L787.0 502.0 L811.0 524.5 L404.5 1228.5 L402.5 1230.0 L263.5 1238.5 L264.0 1241.0 L381.0 1242.5 L396.0 1243.5 L252.5 1492.0 L1747.0 1492.0 L1000.0 197.5 L858.0 442.5 L827.0 427.0 L792.0 412.0 L753.0 398.5 L715.5 388.5 L671.5 380.5 L633.5 377.0 L595.5 377.0Z M585.0 1286.5 L596.5 1246.0 L701.0 1247.5 L702.5 1248.5 L695.5 1260.0 L683.5 1272.5 L674.5 1278.5 L658.5 1285.0 L645.5 1288.0 L630.5 1289.5 L610.5 1289.5 L587.0 1287.5Z M604.0 1216.5 L616.5 1169.5 L618.5 1165.5 L623.0 1161.0 L626.0 1159.5 L638.0 1157.5 L657.5 1157.5 L674.5 1159.5 L687.0 1163.0 L695.0 1167.0 L701.5 1172.5 L707.0 1180.0 L710.5 1188.5 L712.5 1203.0 L711.5 1210.0Z M820.5 534.0 L847.0 563.0 L868.0 590.0 L883.5 613.0 L898.0 638.0 L910.5 663.5 L925.5 701.5 L936.0 735.0 L947.0 781.0 L954.0 821.0 L959.0 860.5 L962.5 903.5 L964.0 938.0 L964.0 1003.5 L962.0 1047.0 L956.5 1107.5 L950.0 1147.0 L1035.0 1145.0 L1055.0 1145.5 L1048.0 1157.0 L946.0 1160.5 L936.5 1180.0 L1069.5 1175.5 L1079.5 1176.0 L1071.5 1187.0 L755.5 1207.0 L751.0 1189.5 L745.5 1179.0 L740.0 1171.5 L733.5 1165.0 L723.0 1157.5 L704.5 1149.5 L689.0 1146.0 L664.5 1143.5 L535.0 1143.5 L531.5 1157.5 L562.5 1158.0 L569.5 1160.5 L573.5 1165.5 L574.0 1173.0 L561.0 1219.5 L420.0 1228.5 L419.5 1228.0Z M999.5 224.0 L1003.0 228.5 L1724.5 1478.5 L1724.0 1479.0 L275.0 1478.5 L411.5 1243.0 L543.5 1245.0 L554.0 1246.0 L511.0 1406.0 L506.0 1412.5 L499.5 1416.0 L492.0 1417.5 L473.0 1417.5 L469.5 1431.5 L594.0 1431.5 L597.0 1417.5 L565.0 1417.0 L558.0 1414.0 L555.0 1410.5 L554.0 1407.5 L554.0 1403.0 L581.5 1301.5 L587.5 1301.0 L611.0 1303.0 L643.5 1303.0 L669.0 1300.0 L688.0 1295.5 L703.0 1290.0 L714.0 1284.5 L727.5 1275.5 L741.0 1262.0 L749.0 1248.5 L1483.0 1260.0 L1349.0 1173.5 L1199.0 1173.0 L1202.0 1154.5 L1204.0 1130.5 L1204.5 1064.5 L1201.5 1017.0 L1194.5 959.5 L1184.0 903.5 L1171.0 852.0 L1152.5 795.5 L1132.0 745.5 L1108.0 697.5 L1081.0 652.5 L1051.0 610.0 L1021.0 573.5 L984.0 535.0 L946.5 502.0 L909.0 474.0 L869.5 449.0Z","geom":{"A":[999.5,198.0],"B":[253,1492],"C":[1746,1492],"W":14.0}}
JSON
  cat > "$WORK/bootframes.py" <<'PY'
"""Boot animation frames for the PETREL insignia: the triangle traces itself from the apex,
the crescent sail rises inside it, the hull streaks out, then PETREL lettering sets in.
Usage: python3 bootframes.py parts.json outdir width colour   -> outdir/f000.svg ... (render with rsvg-convert)"""
import json, math, os, sys
parts = json.load(open(sys.argv[1])); out = sys.argv[2]; width = int(sys.argv[3]); col = sys.argv[4]
os.makedirs(out, exist_ok=True)
VB = (243, 188, 1513, 1314)                   # insignia bounds in logo units
FPS, DUR = 25, 2.8
g = parts['geom']; A, B, C = g['A'], g['B'], g['C']; W = g['W']
height = round(width * VB[3] / VB[2])

def ease(t):                                  # smooth in-out
    t = max(0.0, min(1.0, t)); return t * t * (3 - 2 * t)
def span(t, a, b): return ease((t - a) / (b - a))

# centre-line of the triangle stroke (inset by half the stroke) for the trace-on mask
def lerp(p, q, f): return [p[0] + (q[0] - p[0]) * f, p[1] + (q[1] - p[1]) * f]
inc = [(A[0] + B[0] + C[0]) / 3, (A[1] + B[1] + C[1]) / 3]
def pull(p, d): v = [inc[0] - p[0], inc[1] - p[1]]; n = math.hypot(*v); return [p[0] + v[0] / n * d, p[1] + v[1] / n * d]
a, b, c = pull(A, W), pull(B, W * 0.9), pull(C, W * 0.9)
mid = lerp(b, c, 0.5)
L = math.dist(a, b) + math.dist(b, mid)
pts = lambda *ps: ' '.join(f'{p[0]:.1f},{p[1]:.1f}' for p in ps)

letters = ['P', 'E0', 'T1', 'R2', 'E3', 'L4']
frames = int(DUR * FPS) + 1
for i in range(frames):
    t = i / FPS
    last = i == frames - 1
    s = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="{" ".join(map(str, VB))}">']
    if last:
        s.append(f'<path d="{parts["all"]}" fill="{col}" fill-rule="evenodd"/></svg>')
    else:
        p_tri = span(t, 0.0, 0.85)
        p_sail = span(t, 0.55, 1.55)
        p_wedge = span(t, 1.25, 1.85)
        off = L * (1 - p_tri)
        s.append('<defs>')
        s.append(f'<mask id="mt" maskUnits="userSpaceOnUse" x="0" y="0" width="2000" height="2000">'
                 f'<polyline points="{pts(a, b, mid)}" fill="none" stroke="#fff" stroke-width="{W * 3}" stroke-dasharray="{L:.1f} {L:.1f}" stroke-dashoffset="{off:.1f}"/>'
                 f'<polyline points="{pts(a, c, mid)}" fill="none" stroke="#fff" stroke-width="{W * 3}" stroke-dasharray="{L:.1f} {L:.1f}" stroke-dashoffset="{off:.1f}"/></mask>')
        # sail rises from its foot (y~1185) to its tip (y~370), soft edge 140 units
        top = 1185 - (1185 - 370 + 140) * p_sail
        s.append(f'<linearGradient id="gs" gradientUnits="userSpaceOnUse" x1="0" y1="{top:.1f}" x2="0" y2="{top + 140:.1f}">'
                 f'<stop offset="0" stop-color="#fff" stop-opacity="0"/><stop offset="1" stop-color="#fff" stop-opacity="1"/></linearGradient>'
                 f'<mask id="ms" maskUnits="userSpaceOnUse" x="0" y="0" width="2000" height="2000"><rect x="0" y="0" width="2000" height="2000" fill="url(#gs)"/></mask>')
        # hull and speed line streak out from the boat to the left tip
        left = 1490 - (1490 - 255 + 120) * p_wedge
        s.append(f'<linearGradient id="gw" gradientUnits="userSpaceOnUse" x1="{left:.1f}" y1="0" x2="{left + 120:.1f}" y2="0">'
                 f'<stop offset="0" stop-color="#fff" stop-opacity="0"/><stop offset="1" stop-color="#fff" stop-opacity="1"/></linearGradient>'
                 f'<mask id="mw" maskUnits="userSpaceOnUse" x="0" y="0" width="2000" height="2000"><rect x="0" y="0" width="2000" height="2000" fill="url(#gw)"/></mask>')
        s.append('</defs>')
        if p_tri > 0:
            s.append(f'<path d="{parts["tri"]}" fill="{col}" fill-rule="evenodd" mask="url(#mt)"/>')
        if p_sail > 0:
            s.append(f'<path d="{parts["sail"]}" fill="{col}" fill-rule="evenodd" mask="url(#ms)" opacity="{min(1, p_sail * 1.6):.3f}"/>')
        if p_wedge > 0:
            s.append(f'<path d="{parts["wedge"]}" fill="{col}" fill-rule="evenodd" mask="url(#mw)"/>')
        for j, name in enumerate(letters):
            p = span(t, 1.6 + j * 0.13, 2.05 + j * 0.13)
            if p > 0:
                s.append(f'<path d="{parts[name]}" fill="{col}" fill-rule="evenodd" opacity="{p:.3f}" transform="translate(0 {10 * (1 - p):.1f})"/>')
        s.append('</svg>')
    open(os.path.join(out, f'f{i:03d}.svg'), 'w').write(''.join(s))
print(frames)
PY
  RES="$(python3 -c "import glob,re
for f in glob.glob('/sys/class/drm/*/modes'):
    m=re.match(r'(\d+)x', open(f).readline())
    if m: print(m.group(1)); break
else: print(1920)")"
  LOGO_W=$(( RES * 21 / 100 ))
  FRAMES="$(python3 "$WORK/bootframes.py" "$WORK/parts.json" "$A/svg" "$LOGO_W" '#ECE6D6')"
  for f in "$A"/svg/f*.svg; do render "$f" -o "$A/$(basename "${f%.svg}").png"; done
  python3 - "$A" "$LOGO_W" <<'PY'
import os, sys
d, w = sys.argv[1], int(sys.argv[2])
def label(name, W, H, text, size, fill, spacing):
    open(os.path.join(d, name), "w").write(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">'
        f'<text x="{W/2}" y="{H*0.7}" text-anchor="middle" font-family="OpenGost Type B TT, OpenGost Type B, IBM Plex Mono, monospace" font-size="{size}" '
        f'letter-spacing="{spacing}" fill="{fill}">{text}</text></svg>')
label("prompt.svg", 520, 30, "ПАРОЛЬ ДИСКА · DISK PASSPHRASE", 13, "#B9C4BE", 2.5)
open(os.path.join(d, "box.svg"), "w").write(
    '<svg xmlns="http://www.w3.org/2000/svg" width="340" height="46" viewBox="0 0 340 46">'
    '<rect x="1" y="1" width="338" height="44" fill="#0D2628" stroke="#1D4144" stroke-width="1.5"/>'
    '<rect x="1" y="1" width="4" height="44" fill="#F2A93B"/></svg>')
open(os.path.join(d, "bullet.svg"), "w").write(
    '<svg xmlns="http://www.w3.org/2000/svg" width="10" height="10" viewBox="0 0 10 10"><path d="M5 0.5L9.5 9H0.5Z" fill="#F2A93B"/></svg>')
# progress: the insignia's speed line, a track and an amber trace that grows with boot progress
open(os.path.join(d, "track.svg"), "w").write(
    f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="4" viewBox="0 0 {w} 4"><path d="M0 2L{w} 0.8V3.2Z" fill="#ECE6D6" fill-opacity="0.16"/></svg>')
open(os.path.join(d, "trace.svg"), "w").write(
    f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="4" viewBox="0 0 {w} 4"><rect width="{w}" height="4" fill="#F2A93B"/></svg>')
PY
  for n in prompt box bullet track trace; do render "$A/$n.svg" -o "$A/$n.png"; done

  cat > "$A/bureau.script" <<PLY
# PETREL boot screen (bureau-login-boot.sh): the triangle traces itself, the crescent sail rises,
# the hull streaks out and PETREL sets in; a speed line under it fills as the system boots.
Window.SetBackgroundTopColor(0.027, 0.043, 0.043);
Window.SetBackgroundBottomColor(0.027, 0.043, 0.043);
frame_count = $FRAMES;
PLY
  cat >> "$A/bureau.script" <<'PLY'
cx = Window.GetX() + Window.GetWidth() / 2;
cy = Window.GetY() + Window.GetHeight() / 2;

first = Image("f000.png");
logo_w = first.GetWidth();
logo_h = first.GetHeight();
logo_y = cy - logo_h / 2 - 50;
logo = Sprite(first);
logo.SetPosition(cx - logo_w / 2, logo_y, 1);
shown = 0;
ticks = 0;

fun frame_name(i)
  {
    if (i < 10) return "f00" + i + ".png";
    if (i < 100) return "f0" + i + ".png";
    return "f" + i + ".png";
  }

fun refresh_callback()
  {
    ticks = ticks + 1;
    f = Math.Int(ticks / 2);            # the screen refreshes 50 times a second; the film runs at 25
    if (f > frame_count - 1) { f = frame_count - 1; }
    if (f != shown)
      {
        logo.SetImage(Image(frame_name(f)));
        shown = f;
      }
  }
Plymouth.SetRefreshFunction(refresh_callback);

track_image = Image("track.png");
track = Sprite(track_image);
line_y = logo_y + logo_h + 34;
track.SetPosition(cx - track_image.GetWidth() / 2, line_y, 1);
trace_image = Image("trace.png");
trace = Sprite();

fun progress_callback(duration, progress)
  {
    if (progress < 0.01) { progress = 0.01; }
    if (progress > 1) { progress = 1; }
    w = Math.Int(trace_image.GetWidth() * progress);
    if (w < 1) { w = 1; }
    trace.SetImage(trace_image.Scale(w, 2));
    trace.SetPosition(cx + track_image.GetWidth() / 2 - w, line_y + 1, 2);
  }
Plymouth.SetBootProgressFunction(progress_callback);

prompt_image = Image("prompt.png");
prompt = Sprite(prompt_image);
prompt.SetPosition(cx - prompt_image.GetWidth() / 2, line_y + 40, 1);
prompt.SetOpacity(0);

box_image = Image("box.png");
box = Sprite(box_image);
box_x = cx - box_image.GetWidth() / 2;
box_y = line_y + 76;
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

fun password_callback(prompt_text, bullet_count)
  {
    prompt.SetOpacity(1);
    box.SetOpacity(1);
    shown_b = bullet_count;
    if (shown_b > max_bullets) { shown_b = max_bullets; }
    i = 0;
    while (i < max_bullets)
      {
        if (i < shown_b)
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
Description=PETREL insignia boot screen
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

# ----------------------------------------------------------------------------- login screen
if (( DO_LOGIN )); then
  step "3. Login screen"
  # Background: the night-tinted Goya with the insignia's crescent (made by bureau-theme.sh);
  # without it, the crescent alone on petrol black
  RES="$(python3 -c "import glob,re
for f in glob.glob('/sys/class/drm/*/modes'):
    m=re.match(r'(\d+)x', open(f).readline())
    if m: print(m.group(1)); break
else: print(1920)")"
  THEME_LOGIN="$HOME/.local/share/backgrounds/bureau/petrel-login.png"
  if [[ -f "$THEME_LOGIN" ]]; then
    cp -- "$THEME_LOGIN" "$WORK/bureau-login.png"
  else
    cat > "$WORK/bureau-login.svg" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" width="1920" height="1080" viewBox="0 0 1920 1080"><rect width="1920" height="1080" fill="#050A0B"/><defs><linearGradient id="cf" gradientUnits="userSpaceOnUse" x1="0" y1="760" x2="0" y2="1098"><stop offset="0" stop-color="#fff"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></linearGradient><mask id="cm" maskUnits="userSpaceOnUse" x="0" y="0" width="2000" height="2000"><rect width="2000" height="2000" fill="url(#cf)"/></mask></defs><g transform="translate(181.6 -374.4) scale(1.12)"><g mask="url(#cm)"><path d="M570.0 379.0 L571.0 380.5 L598.0 389.5 L625.0 400.5 L674.0 424.5 L714.5 448.5 L741.0 466.5 L765.5 485.0 L796.0 511.0 L811.0 526.0 L815.0 528.5 L819.5 534.5 L840.5 556.5 L857.0 576.5 L874.5 600.5 L897.5 638.5 L910.0 664.0 L919.5 687.0 L934.5 732.0 L946.5 781.5 L955.0 831.5 L960.5 883.5 L963.5 938.5 L963.0 1019.0 L960.5 1060.5 L957.0 1098.0 L1205.0 1098.0 L1205.0 1064.0 L1203.5 1034.5 L1199.5 992.0 L1195.0 959.0 L1188.0 919.5 L1179.5 881.5 L1171.5 851.5 L1158.0 809.0 L1147.5 780.5 L1132.5 745.0 L1116.0 711.0 L1103.5 688.0 L1086.0 659.0 L1068.0 632.0 L1044.5 600.5 L1021.5 573.0 L1004.5 554.5 L976.5 527.0 L947.0 501.5 L927.0 486.0 L896.0 464.5 L870.0 448.5 L863.0 445.5 L859.0 442.0 L857.5 442.0 L816.5 421.5 L792.5 411.5 L760.0 400.0 L732.5 392.0 L694.0 383.5 L668.0 379.5 L634.0 376.5 L595.0 376.5Z" fill="#ECE6D6" fill-opacity="0.05" fill-rule="evenodd"/><path d="M570.0 379.0 L571.0 380.5 L598.0 389.5 L625.0 400.5 L674.0 424.5 L714.5 448.5 L741.0 466.5 L765.5 485.0 L796.0 511.0 L811.0 526.0 L815.0 528.5 L819.5 534.5 L840.5 556.5 L857.0 576.5 L874.5 600.5 L897.5 638.5 L910.0 664.0 L919.5 687.0 L934.5 732.0 L946.5 781.5 L955.0 831.5 L960.5 883.5 L963.5 938.5 L963.0 1019.0 L960.5 1060.5 L957.0 1098.0 L1205.0 1098.0 L1205.0 1064.0 L1203.5 1034.5 L1199.5 992.0 L1195.0 959.0 L1188.0 919.5 L1179.5 881.5 L1171.5 851.5 L1158.0 809.0 L1147.5 780.5 L1132.5 745.0 L1116.0 711.0 L1103.5 688.0 L1086.0 659.0 L1068.0 632.0 L1044.5 600.5 L1021.5 573.0 L1004.5 554.5 L976.5 527.0 L947.0 501.5 L927.0 486.0 L896.0 464.5 L870.0 448.5 L863.0 445.5 L859.0 442.0 L857.5 442.0 L816.5 421.5 L792.5 411.5 L760.0 400.0 L732.5 392.0 L694.0 383.5 L668.0 379.5 L634.0 376.5 L595.0 376.5Z" fill="none" stroke="#F2A93B" stroke-opacity="0.55" stroke-width="1.16"/></g></g></svg>
SVG
    render "$WORK/bureau-login.svg" -w "$RES" -o "$WORK/bureau-login.png"
    warn "Run bureau-theme.sh first for the Goya on the login screen; using the plain version for now."
  fi

  # The full PETREL insignia, shown at the bottom of the login screen
  sudo mkdir -p "$GDM_ASSETS"
  cat > "$WORK/plate.svg" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="243 188 1513 1314"><path d="M1370.5 1287.5 L1368.0 1296.5 L1381.5 1296.5 L1385.0 1297.5 L1388.0 1300.0 L1388.0 1306.0 L1358.5 1416.5 L1357.0 1419.5 L1353.0 1422.5 L1347.5 1423.5 L1339.0 1423.5 L1336.5 1431.5 L1458.5 1431.5 L1472.0 1383.0 L1463.5 1383.0 L1457.5 1395.0 L1449.5 1406.0 L1441.5 1413.5 L1431.0 1420.0 L1421.0 1423.0 L1394.5 1423.0 L1391.5 1422.0 L1388.5 1418.5 L1390.0 1409.5 L1418.5 1303.0 L1423.0 1297.5 L1426.0 1296.5 L1442.0 1296.5 L1444.0 1287.5Z M1210.0 1287.5 L1207.5 1296.5 L1226.0 1297.0 L1229.5 1300.5 L1229.5 1305.0 L1199.5 1417.0 L1198.5 1419.0 L1194.5 1422.5 L1182.5 1423.5 L1180.0 1431.5 L1304.5 1431.5 L1319.5 1382.0 L1311.0 1382.5 L1305.5 1394.5 L1298.5 1404.5 L1289.5 1413.0 L1277.5 1419.5 L1261.5 1423.0 L1236.5 1423.0 L1231.0 1420.0 L1230.0 1416.0 L1244.0 1362.5 L1245.0 1361.5 L1258.0 1362.0 L1265.5 1365.5 L1269.0 1369.5 L1271.5 1376.0 L1271.5 1385.5 L1270.0 1393.0 L1278.5 1393.0 L1295.5 1328.0 L1287.5 1328.0 L1281.0 1340.5 L1273.0 1348.5 L1268.0 1351.0 L1262.0 1352.5 L1247.5 1353.0 L1247.0 1351.0 L1261.0 1301.0 L1266.5 1296.5 L1296.0 1296.5 L1305.0 1300.0 L1312.0 1307.0 L1315.0 1314.0 L1315.5 1327.5 L1314.0 1334.0 L1322.5 1334.0 L1333.0 1287.5Z M1040.0 1287.5 L1037.5 1296.5 L1057.0 1297.0 L1060.5 1300.5 L1060.5 1305.5 L1031.0 1416.0 L1029.0 1419.5 L1025.0 1422.5 L1012.0 1423.5 L1009.5 1431.5 L1081.5 1431.5 L1083.0 1423.5 L1066.0 1423.0 L1063.5 1422.0 L1061.0 1418.5 L1075.0 1363.0 L1076.5 1361.0 L1090.5 1361.0 L1097.5 1362.0 L1103.0 1364.5 L1108.0 1370.5 L1109.5 1376.0 L1109.5 1385.5 L1107.5 1401.0 L1107.5 1413.0 L1110.0 1421.5 L1116.0 1428.5 L1121.5 1431.5 L1125.5 1432.5 L1137.5 1432.5 L1143.0 1431.0 L1151.0 1426.5 L1160.0 1416.0 L1164.0 1406.5 L1157.5 1405.0 L1155.0 1410.5 L1148.5 1418.5 L1144.0 1420.5 L1141.5 1420.0 L1138.5 1415.5 L1136.5 1387.5 L1135.0 1380.5 L1132.5 1374.5 L1129.5 1370.0 L1123.0 1364.0 L1110.5 1359.0 L1111.5 1358.0 L1128.0 1357.0 L1141.0 1354.0 L1154.0 1347.0 L1160.0 1341.0 L1165.0 1331.5 L1166.5 1319.0 L1165.0 1311.0 L1159.5 1301.0 L1153.5 1295.5 L1146.5 1291.5 L1138.5 1289.0 L1131.5 1288.0Z M1131.0 1303.0 L1134.0 1308.0 L1135.5 1313.5 L1135.0 1325.0 L1131.0 1336.0 L1124.0 1344.5 L1116.5 1349.0 L1105.5 1352.0 L1078.0 1352.0 L1090.5 1304.0 L1092.5 1300.0 L1095.0 1297.5 L1101.0 1296.0 L1117.5 1296.5 L1123.5 1298.0Z M897.5 1287.5 L878.5 1340.0 L886.5 1340.0 L893.5 1326.0 L901.5 1314.0 L910.5 1304.0 L917.5 1299.0 L924.5 1296.5 L933.0 1296.5 L937.5 1299.5 L938.0 1305.5 L908.0 1416.5 L904.5 1421.0 L900.5 1423.0 L883.5 1423.5 L881.5 1431.5 L959.0 1431.5 L961.0 1423.5 L948.5 1423.5 L942.5 1422.5 L939.5 1420.5 L938.5 1418.5 L938.5 1414.5 L968.5 1302.5 L972.0 1298.0 L976.0 1296.5 L985.5 1296.5 L994.0 1300.0 L999.0 1306.0 L1001.0 1313.0 L1001.0 1325.5 L998.5 1340.0 L1007.0 1340.0 L1019.5 1287.5Z M734.0 1287.5 L731.5 1296.5 L750.0 1297.0 L753.5 1300.5 L753.5 1305.5 L723.5 1417.5 L721.5 1420.5 L718.5 1422.5 L706.5 1423.5 L704.5 1431.5 L828.5 1431.5 L844.0 1382.5 L835.5 1382.5 L830.5 1393.0 L823.5 1403.5 L815.0 1412.0 L803.0 1419.0 L795.0 1421.5 L786.0 1423.0 L760.5 1423.0 L755.0 1420.0 L754.5 1414.0 L769.0 1361.5 L782.0 1362.0 L789.0 1365.0 L793.0 1369.0 L795.5 1375.0 L795.5 1387.0 L794.5 1393.0 L802.5 1393.0 L819.5 1328.0 L811.5 1328.0 L804.5 1341.5 L795.5 1349.5 L786.5 1352.5 L771.5 1353.0 L771.0 1351.5 L783.0 1306.5 L785.5 1300.5 L788.5 1297.5 L791.0 1296.5 L820.0 1296.5 L829.0 1300.0 L836.5 1307.5 L839.5 1315.0 L840.0 1324.0 L838.5 1334.0 L846.5 1334.0 L857.0 1287.5Z M570.5 379.5 L598.5 389.0 L634.5 404.0 L668.0 420.5 L705.5 442.0 L738.0 463.5 L766.0 484.5 L787.0 502.0 L811.0 524.5 L404.5 1228.5 L402.5 1230.0 L263.5 1238.5 L264.0 1241.0 L381.0 1242.5 L396.0 1243.5 L252.5 1492.0 L1747.0 1492.0 L1000.0 197.5 L858.0 442.5 L827.0 427.0 L792.0 412.0 L753.0 398.5 L715.5 388.5 L671.5 380.5 L633.5 377.0 L595.5 377.0Z M585.0 1286.5 L596.5 1246.0 L701.0 1247.5 L702.5 1248.5 L695.5 1260.0 L683.5 1272.5 L674.5 1278.5 L658.5 1285.0 L645.5 1288.0 L630.5 1289.5 L610.5 1289.5 L587.0 1287.5Z M604.0 1216.5 L616.5 1169.5 L618.5 1165.5 L623.0 1161.0 L626.0 1159.5 L638.0 1157.5 L657.5 1157.5 L674.5 1159.5 L687.0 1163.0 L695.0 1167.0 L701.5 1172.5 L707.0 1180.0 L710.5 1188.5 L712.5 1203.0 L711.5 1210.0Z M820.5 534.0 L847.0 563.0 L868.0 590.0 L883.5 613.0 L898.0 638.0 L910.5 663.5 L925.5 701.5 L936.0 735.0 L947.0 781.0 L954.0 821.0 L959.0 860.5 L962.5 903.5 L964.0 938.0 L964.0 1003.5 L962.0 1047.0 L956.5 1107.5 L950.0 1147.0 L1035.0 1145.0 L1055.0 1145.5 L1048.0 1157.0 L946.0 1160.5 L936.5 1180.0 L1069.5 1175.5 L1079.5 1176.0 L1071.5 1187.0 L755.5 1207.0 L751.0 1189.5 L745.5 1179.0 L740.0 1171.5 L733.5 1165.0 L723.0 1157.5 L704.5 1149.5 L689.0 1146.0 L664.5 1143.5 L535.0 1143.5 L531.5 1157.5 L562.5 1158.0 L569.5 1160.5 L573.5 1165.5 L574.0 1173.0 L561.0 1219.5 L420.0 1228.5 L419.5 1228.0Z M999.5 224.0 L1003.0 228.5 L1724.5 1478.5 L1724.0 1479.0 L275.0 1478.5 L411.5 1243.0 L543.5 1245.0 L554.0 1246.0 L511.0 1406.0 L506.0 1412.5 L499.5 1416.0 L492.0 1417.5 L473.0 1417.5 L469.5 1431.5 L594.0 1431.5 L597.0 1417.5 L565.0 1417.0 L558.0 1414.0 L555.0 1410.5 L554.0 1407.5 L554.0 1403.0 L581.5 1301.5 L587.5 1301.0 L611.0 1303.0 L643.5 1303.0 L669.0 1300.0 L688.0 1295.5 L703.0 1290.0 L714.0 1284.5 L727.5 1275.5 L741.0 1262.0 L749.0 1248.5 L1483.0 1260.0 L1349.0 1173.5 L1199.0 1173.0 L1202.0 1154.5 L1204.0 1130.5 L1204.5 1064.5 L1201.5 1017.0 L1194.5 959.5 L1184.0 903.5 L1171.0 852.0 L1152.5 795.5 L1132.0 745.5 L1108.0 697.5 L1081.0 652.5 L1051.0 610.0 L1021.0 573.5 L984.0 535.0 L946.5 502.0 L909.0 474.0 L869.5 449.0Z" fill="#ECE6D6" fill-rule="evenodd"/></svg>
SVG
  render "$WORK/plate.svg" -h 192 -o "$WORK/plate.png"
  sudo install -m 0644 "$WORK/plate.png" "$GDM_ASSETS/login-plate.png"
  sudo restorecon -R "$GDM_ASSETS" 2>/dev/null || true

  # Settings for the login screen (the supported way: GDM's own settings database)
  sudo mkdir -p /etc/dconf/db/gdm.d
  sudo tee "$GDM_DCONF" >/dev/null <<DCONF
# bureau-login-boot.sh
[org/gnome/desktop/interface]
color-scheme='prefer-dark'
accent-color='yellow'
clock-format='24h'
font-name='$GOST_FAMILY 11'

[org/gnome/login-screen]
logo='$GDM_ASSETS/login-plate.png'
DCONF
  if [[ ! -f /etc/dconf/profile/gdm ]]; then
    printf 'user-db:user\nsystem-db:gdm\nfile-db:/usr/share/gdm/greeter-dconf-defaults\n' | sudo tee /etc/dconf/profile/gdm >/dev/null
  fi
  sudo dconf update
  ok "Login settings: night palette, amber accent, 24-hour clock, GOST lettering, PETREL insignia"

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
