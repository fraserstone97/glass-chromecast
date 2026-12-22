#!/usr/bin/env bash
# Puts Glass Home (home screen), Glass Aerials (screen saver) and Glassfin (Jellyfin) on a
# Chromecast with Google TV. Nothing is uninstalled, and "undo" brings Google's home back.
#
#   ./setup.sh pair 192.168.1.50:41234 123456   pair with the code on the TV
#   ./setup.sh connect 192.168.1.50:37123       connect (the port on the Wireless debugging page)
#   ./setup.sh check                            what this device is; changes nothing
#   ./setup.sh install                          the three apps and their permissions
#   ./setup.sh server https://example.org       tells both apps where the Jellyfin server is
#   ./setup.sh artwork KEY                      sharper pictures, with a TMDB key
#   ./setup.sh home                             makes Glass Home the home screen
#   ./setup.sh airplay                          opens an AirPlay app in the Play Store
#   ./setup.sh verify                           is everything as it should be?
#   ./setup.sh undo                             puts Google's home and screen saver back
set -uo pipefail
export MSYS_NO_PATHCONV=1  # Git Bash on Windows
cd "$(dirname "$0")" || exit 1
HOMEP=app.glasshome.launcher; AERIALS=app.glasshome.aerials; FIN=app.glasshome.glassfin
HOME_ACT=$HOMEP/.MainActivity
KEYS=$HOMEP/$HOMEP.KeysService
LISTENER=$HOMEP/$HOMEP.MediaListener
DREAM=$AERIALS/$AERIALS.AerialDream
WIZARD=com.google.android.tungsten.setupwraith
AIRPLAY=com.ionitech.airscreen
B=backup

die() { echo "STOPPED: $*" >&2; exit 1; }
[ $# -ge 1 ] || { sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//'; exit 1; }
command -v adb >/dev/null || die "adb isn't installed. Mac: brew install android-platform-tools. Windows: winget install Google.PlatformTools, then open a new terminal. Linux: sudo apt install adb"

state() { [ "$(adb -s "$1" get-state 2>/dev/null | tr -d '\r')" = device ]; }
try() { adb connect "$1" >/dev/null 2>&1; sleep 1; state "$1"; }

case "$1" in
    pair)
        [ $# = 3 ] || die "use: ./setup.sh pair <address:port from the pairing box> <6-digit code>"
        out=$(adb pair "$2" "$3" 2>&1); echo "$out"
        case "$out" in *Successfully*) ;; *) die "pairing failed. The code and port change each time that box opens: open it again and use the new ones";; esac
        echo "Paired. Now: connect, with the address and port on the Wireless debugging page itself (a different port)"
        exit ;;
    connect)
        [ $# = 2 ] || die "use: ./setup.sh connect <address:port from the Wireless debugging page>"
        try "$2" || try "$2" || die "can't connect to $2. Is it the port on the main Wireless debugging page, not the pairing one? Same Wi-Fi? Paired first?"
        echo "$2" > .tv
        set -- check ;;
esac

[ -s .tv ] || die "not connected yet: pair, then connect"
TV=$(cat .tv)
# The port changes whenever Wireless debugging goes off and on (a restart does that), so look for the new one.
if ! state "$TV" && ! try "$TV"; then
    new=$(adb mdns services 2>/dev/null | tr -d '\r' | awk -v ip="${TV%:*}" '/_adb-tls-connect/ && index($NF, ip ":") == 1 {print $NF}' | tail -n 1)
    { [ -n "$new" ] && try "$new"; } || die "lost the Chromecast. Turn Wireless debugging on again (Settings, System, Developer options), then connect with the port it shows now. No need to pair again"
    TV=$new; echo "$TV" > .tv
fi
# </dev/null: adb would otherwise swallow the list a loop is reading.
tv() { adb -s "$TV" shell "$@" </dev/null | tr -d '\r'; }

BRAND=$(tv getprop ro.product.manufacturer); DEVICE=$(tv getprop ro.product.device)
SDK=$(tv getprop ro.build.version.sdk)
[ -n "$SDK" ] || die "connected, but the Chromecast didn't answer. Try again"
[ "$BRAND" = Google ] || die "this is a $BRAND $(tv getprop ro.product.model), not a Chromecast. Check the address"

home_now() { tv cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME | tail -n 1; }
installed() { tv pm path "$1" | grep -q '^package:'; }
enabled() { tv pm list packages -e "$1" | grep -qx "package:$1"; }
free_mb() { tv df -k /data | awk 'NR>1 && $(NF-2) ~ /^[0-9]+$/ {print int($(NF-2)/1024)}' | tail -n 1; }
wifi_owner() { tv dumpsys wifi | grep -o 'cname=[^ ]*' | sort -u | paste -sd' ' -; }

save_first() {
    [ -f $B/home.txt ] && return
    mkdir -p $B
    local s
    for s in screensaver_enabled screensaver_components screensaver_default_component \
             enabled_accessibility_services accessibility_enabled enabled_notification_listeners; do
        echo "$s $(tv settings get secure $s)"
    done > $B/settings.txt
    : > $B/off.txt
    home_now > $B/home.txt
    echo "Noted how it is now, for undo"
}

copy_in() {  # copy_in PROVIDER BASE64
    local said
    printf 'content call --uri content://%s --method import --arg %s\n' "$1" "$2" > "$WORK/in.sh"
    adb -s "$TV" push "$WORK/in.sh" /data/local/tmp/in.sh >/dev/null 2>&1 || return 1
    said=$(tv sh /data/local/tmp/in.sh); tv rm -f /data/local/tmp/in.sh
    case "$said" in *done=*) ;; *) echo "$said" >&2; return 1;; esac
    case "$said" in *"left alone"*) echo "  Someone is signed in to Glassfin already, so its server was left as it is";; esac
}
b64() { base64 < "$1" | tr -d '\n\r'; }

permissions() {
    local p cur
    for p in RECORD_AUDIO ACCESS_FINE_LOCATION ACCESS_COARSE_LOCATION WRITE_SECURE_SETTINGS; do
        tv pm grant $HOMEP android.permission.$p >/dev/null 2>&1
    done
    tv dpm set-active-admin --user 0 "$HOMEP/.SleepReceiver\\\$Admin" >/dev/null 2>&1   # Turn Off, Sleep Timer
    tv appops set $HOMEP GET_USAGE_STATS allow >/dev/null 2>&1                           # recent apps
    tv cmd notification allow_listener $LISTENER >/dev/null 2>&1                         # Now Playing
    cur=$(tv settings get secure enabled_accessibility_services)                         # the remote's buttons
    case "$cur" in *"$KEYS"*) ;; ""|null) tv settings put secure enabled_accessibility_services $KEYS ;;
        *) tv settings put secure enabled_accessibility_services "'$cur:$KEYS'" ;; esac
    tv settings put secure accessibility_enabled 1
}

cmd_check() {
    local name
    case "$DEVICE" in sabrina) name="Chromecast with Google TV (4K)";; boreal) name="Chromecast with Google TV (HD)";;
        *) name="$(tv getprop ro.product.model)";; esac
    echo "Connected to $name, Android $(tv getprop ro.build.version.release), at $TV"
    echo "Storage   $(free_mb) MB free"
    echo "Home      $(home_now)"
    echo "Wi-Fi     $(wifi_owner)"
    [ "$SDK" -ge 28 ] || echo "PROBLEM   too old: look for a system update in Settings, System, About"
    [ "$(free_mb)" -ge 500 ] || echo "PROBLEM   under 500 MB free: remove an app or two first (Settings, Apps)"
}

cmd_install() {
    local f p
    [ "$(free_mb)" -ge 400 ] || die "only $(free_mb) MB free. Remove an app or two on the Chromecast first"
    (cd apps && { shasum -a 256 -c SHA256SUMS 2>/dev/null || sha256sum -c SHA256SUMS; }) >/dev/null 2>&1 \
        || die "an app file is damaged: download this repository again"
    save_first
    for f in glass-aerials glassfin glass-home; do
        # The .dm lists what to compile with Glass Home, so it's quick from the start.
        if [ $f = glass-home ]; then
            cp apps/glass-home.apk "$WORK/base.apk"; cp apps/glass-home.dm "$WORK/base.dm"
            adb -s "$TV" install-multiple -r "$WORK/base.apk" "$WORK/base.dm" 2>&1 | grep -q Success && { echo "  $f installed"; continue; }
        fi
        # Push, then install: "adb install" can wait for ever for a question on the TV.
        adb -s "$TV" push apps/$f.apk /data/local/tmp/$f.apk >/dev/null 2>&1 || die "couldn't copy $f across. Try again"
        p=$(tv pm install -r /data/local/tmp/$f.apk 2>&1); tv rm -f /data/local/tmp/$f.apk
        echo "$p" | grep -q Success || die "$f wouldn't install: $p"
        echo "  $f installed"
    done
    permissions
    tv cmd package compile -m speed-profile -f $FIN >/dev/null 2>&1
    echo "Next: server"
}

cmd_server() {
    local url=${1:-} info id name ver
    [ -n "$url" ] || die "use: ./setup.sh server https://the-server-address"
    case "$url" in https://*) ;; http://*) die "use the https address";; *) url="https://$url";; esac
    url=$(printf %s "$url" | sed -E 's#^(https://[^/]+).*#\1#')
    installed $FIN || die "run install first"
    info=$(curl -fsS -m 20 "$url/System/Info/Public") || die "no Jellyfin server answered at $url. Check the address for typos"
    get() { printf %s "$info" | sed -n "s/.*\"$1\":\"\([^\"]*\)\".*/\1/p"; }
    id=$(get Id); name=$(get ServerName); ver=$(get Version)
    [ -n "$id" ] || die "$url answered, but it isn't a Jellyfin server"
    # Glassfin makes its own files the first time it opens; after that, the server can go in.
    tv monkey -p $FIN -c android.intent.category.LEANBACK_LAUNCHER 1 >/dev/null 2>&1; sleep 12
    tv am force-stop $FIN
    sed -e "s#@ID@#$id#; s#@NAME@#$name#; s#@URL@#$url#; s#@VERSION@#$ver#" settings/glassfin.json | gzip -c > "$WORK/fin.gz"
    copy_in $FIN.copy "$(b64 "$WORK/fin.gz")" || die "Glassfin didn't take the server"
    tv am force-stop $FIN
    printf '{"jellyfin":{"server":{"type":"String","value":"%s"},"name":{"type":"String","value":"%s"},"id":{"type":"String","value":"%s"}}}' \
        "$url" "$name" "$id" > "$WORK/home.json"
    copy_in $HOMEP.copy "$(b64 "$WORK/home.json")" || die "Glass Home didn't take the server"
    tv am force-stop $HOMEP
    permissions   # a force stop switches the remote-button helper off
    echo "Both apps know about $name. Next: home"
}

cmd_artwork() {
    printf %s "${1:-}" | grep -qE '^[A-Za-z0-9._-]{32,}$' || die "use: ./setup.sh artwork <TMDB key>"
    installed $HOMEP || die "run install first"
    printf '{"suggestions":{"tmdb_token":{"type":"String","value":"%s"}}}' "$1" > "$WORK/art.json"
    copy_in $HOMEP.copy "$(b64 "$WORK/art.json")" || die "Glass Home didn't take the key"
    tv am force-stop $HOMEP
    permissions
    echo "Glass Home has the key for its pictures. Next: home"
}

cmd_home() {
    local p off="" i
    installed $HOMEP || die "run install first"
    save_first
    tv am start -W -n $HOME_ACT | grep -q 'Status: ok' || die "Glass Home didn't open; Google's home was left alone"
    back() { for p in $off; do tv pm enable --user 0 "$p" >/dev/null 2>&1; done; tv input keyevent HOME; }
    for i in 1 2 3; do
        tv cmd package set-home-activity --user 0 $HOME_ACT >/dev/null 2>&1
        [ "$(home_now)" = "$HOME_ACT" ] && break
        p=$(home_now); p=${p%%/*}
        case "$p" in
            com.google.android.apps.tv.launcherx|com.google.android.tvlauncher) ;;
            $WIZARD)
                # If the first-time setup app saved the Wi-Fi, switching it off makes Android forget the Wi-Fi too.
                if wifi_owner | grep -q setupwraith; then
                    back
                    die "WIFI. Google's setup app holds the Wi-Fi password, so it can't go off yet. See 'If home says WIFI' in CLAUDE.md"
                fi ;;
            *) back; die "Home is $p, which this script doesn't know. Google's home is back on" ;;
        esac
        tv pm disable-user --user 0 "$p" 2>&1 | grep -q disabled || { back; die "couldn't switch off $p. Google's home is back on"; }
        off="$off $p"
    done
    [ "$(home_now)" = "$HOME_ACT" ] || { back; die "Home went to $(home_now). Google's home is back on"; }
    for p in $off; do echo "$p" >> $B/off.txt; done
    tv cmd role add-role-holder android.app.role.ASSISTANT $HOMEP 0 >/dev/null 2>&1   # the mic button searches in Glass Home
    tv settings put secure screensaver_enabled 1
    tv settings put secure screensaver_components $DREAM
    tv settings put secure screensaver_default_component $DREAM
    permissions
    tv input keyevent HOME
    echo "Glass Home is the home screen. Next: verify"
}

cmd_airplay() {
    installed $AIRPLAY && { echo "The AirPlay app is already on"; return; }
    tv am start -a android.intent.action.VIEW -d "market://details?id=$AIRPLAY" >/dev/null 2>&1
    echo "AirScreen is open in the Play Store on the TV: press Install there"
}

cmd_verify() {
    local bad=0 p
    ok() { if eval "$2"; then echo "  ok      $1"; else echo "  WRONG   $1"; bad=$((bad + 1)); fi; }
    for p in $HOMEP $AERIALS $FIN; do ok "$p installed" "installed $p"; done
    ok "Glass Home is the home screen" '[ "$(home_now)" = "$HOME_ACT" ]'
    ok "remote buttons helper" 'tv settings get secure enabled_accessibility_services | grep -q KeysService'
    ok "screen saver is Glass Aerials" '[ "$(tv settings get secure screensaver_components)" = "$DREAM" ]'
    ok "microphone allowed" 'tv dumpsys package $HOMEP | grep -q "RECORD_AUDIO: granted=true"'
    ok "casting from phones still there" 'enabled com.google.android.apps.mediashell'
    [ $bad = 0 ] && echo "All as it should be" || { echo "$bad wrong"; return 1; }
}

cmd_undo() {
    [ -f $B/home.txt ] || die "no record here of how it was. By hand: adb shell pm enable com.google.android.apps.tv.launcherx"
    local p k v
    for p in $(cat $B/off.txt) com.google.android.apps.tv.launcherx; do tv pm enable --user 0 "$p" >/dev/null 2>&1; done
    while read -r k v; do
        case "$v" in null|"") tv settings delete secure "$k" >/dev/null 2>&1 ;; *) tv settings put secure "$k" "'$v'" ;; esac
    done < $B/settings.txt
    tv cmd role remove-role-holder android.app.role.ASSISTANT $HOMEP 0 >/dev/null 2>&1
    v=$(cat $B/home.txt)
    [ "$v" != "$HOME_ACT" ] && tv cmd package set-home-activity --user 0 "$v" >/dev/null 2>&1
    : > $B/off.txt
    tv input keyevent HOME; sleep 2
    echo "Home is $(home_now) again. The three apps are still installed; remove them in Settings, Apps if you like"
}

WORK=$(mktemp -d); trap 'rm -rf "$WORK"' EXIT
case "$1" in
    check|install|home|airplay|verify|undo) "cmd_$1" ;;
    server|artwork) "cmd_$1" "${2:-}" ;;
    *) die "no such step: $1" ;;
esac
