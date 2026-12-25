#!/bin/bash
# Integration test: install and run the built package the way FygoOS does,
# then check the socket, the localhost port, External access and the desktop
# entry. Used by the release workflow; also runs in WSL.
#   tests/integration.sh [package.fpk]
set -u
APP=qbittorrent-nox PREFIX=/app/qbittorrent-nox PORT=18080 SHARE=qBittorrent OK="200"
PKG="${1:-dist/qbittorrent-nox.fpk}"
W="$(mktemp -d)"
fails=0

check() { # name, expected (regex), actual
  if [[ "$3" =~ ^($2)$ ]]; then echo "ok   $1 ($3)"; else echo "FAIL $1: got '$3', want '$2'"; fails=$((fails + 1)); fi
}
code() { curl -s -m 5 -o /dev/null -w '%{http_code}' "$@"; }
sock() { code --unix-socket "$W/app/app.sock" "$@"; }
dump() { echo "--- error file"; cat "$W/err" 2>/dev/null; echo "--- logs"; tail -n 30 "$W"/var/*.log "$W"/var/*.out 2>/dev/null; }
cleanup() { bash "$W/pkg/cmd/main" stop >/dev/null 2>&1; rm -rf "$W"; }
trap cleanup EXIT

mkdir -p "$W/pkg" "$W/app" "$W/var"
tar -xzf "$PKG" -C "$W/pkg" && tar -xzf "$W/pkg/app.tgz" -C "$W/app" || { echo "FAIL cannot extract $PKG"; exit 1; }
export TRIM_APPDEST="$W/app" TRIM_PKGVAR="$W/var" TRIM_TEMP_LOGFILE="$W/err" TRIM_APPNAME="$APP"
if [ -n "$SHARE" ]; then
  mkdir -p "$W/share/$SHARE"
  export TRIM_DATA_SHARE_PATHS="$W/share/$SHARE"
fi
lan="$(hostname -I | awk '{print $1}')"
entry() { cmp -s "$W/entry.package" "$W/app/ui/config" && echo same || echo changed; }
cmd() { bash "$W/pkg/cmd/$1" "${@:2}" >/dev/null 2>&1; echo $?; }

# The desktop icon always opens the FygoOS window: no script changes the entry.
cp "$W/app/ui/config" "$W/entry.package"
check "packaged desktop entry is a window" "1 0" "$(grep -c '"type": "iframe"' "$W/entry.package") $(grep -c '"type": "url"' "$W/entry.package")"
check "no CRLF in cmd/*" 0 "$(grep -l $'\r' "$W"/pkg/cmd/* | wc -l)"
check "cmd/main is executable" yes "$([ -x "$W/pkg/cmd/main" ] && echo yes || echo no)"

check install_callback 0 "$(wizard_port=$PORT wizard_port_access=false wizard_window_noauth=true wizard_password=test-pass1 cmd install_callback)"
r="$(cmd main start)"; check start 0 "$r"; [ "$r" = 0 ] || dump
check status 0 "$(cmd main status)"
sleep 2
check "socket answers" "$OK" "$(sock "http://x$PREFIX/")"
check "localhost port answers" "$OK" "$(code "http://127.0.0.1:$PORT$PREFIX/")"
check "LAN blocked" 000 "$(code "http://$lan:$PORT$PREFIX/")"
check "CSP header" 1 "$(curl -s -m 5 -o /dev/null -D - -H 'Accept: text/html' --unix-socket "$W/app/app.sock" "http://x$PREFIX/" | grep -ci '^content-security-policy:')"
check "desktop entry of the package after install" same "$(entry)"

# qBittorrent specifics: data in the share, Web UI on localhost, password hash.
conf="$W/share/$SHARE/qBittorrent/config/qBittorrent.conf"
check "Downloads folder in the share" yes "$([ -d "$W/share/$SHARE/Downloads" ] && echo yes || echo no)"
check "Web UI only on localhost" 0 "$(ss -Hltn '( sport = :48080 )' | awk '{print $4}' | grep -cv '^127\.0\.0\.1:')"
check "password hash written" 1 "$(grep -c '^Password_PBKDF2="@ByteArray(' "$conf")"
check "pending password removed" no "$([ -e "$W/var/webui_password" ] && echo yes || echo no)"
check "window without login" 200 "$(sock "http://x$PREFIX/api/v2/app/version")"
# FygoOS sends Host without its port and the page URL as Referer/Origin.
fy=(-H 'Host: 192.168.1.2' -H 'X-Forwarded-Proto: http')
check "FygoOS asset (Referer with port)" 200 "$(sock "${fy[@]}" -H "Referer: http://192.168.1.2:5666$PREFIX/" "http://x$PREFIX/css/style.css")"
check "FygoOS API (Origin with port)" 200 "$(sock "${fy[@]}" -H 'Origin: http://192.168.1.2:5666' "http://x$PREFIX/api/v2/app/version")"
check "cross-site in the window refused" 401 "$(sock "${fy[@]}" -H 'Origin: http://evil.example:5666' "http://x$PREFIX/api/v2/app/version")"
# Only the window skips the login: programs on the NAS use the TCP port and log in.
api="http://127.0.0.1:$PORT/api/v2"
check "localhost port needs login" 403 "$(code "$api/app/version")"
check "localhost port, spoofed X-Forwarded-For ignored" 403 "$(code -H 'X-Forwarded-For: 127.0.0.1' "$api/app/version")"
check "localhost port login" "200|204" "$(code -c "$W/cookies" -H "Origin: http://127.0.0.1:$PORT" --data 'username=admin&password=test-pass1' "$api/auth/login")"
check "localhost port with a session" 200 "$(code -b "$W/cookies" "$api/app/version")"
check "window still without login" 200 "$(sock "http://x$PREFIX/api/v2/app/version")"

check "External access on" 0 "$(wizard_port=$PORT wizard_port_access=true cmd config_callback)"
sleep 6
check "LAN open" "$OK" "$(code "http://$lan:$PORT$PREFIX/")"
check "desktop entry unchanged, External access on" same "$(entry)"
check "LAN needs login" 403 "$(code "http://$lan:$PORT/api/v2/app/version")"
check "spoofed X-Forwarded-For ignored" 403 "$(code -H 'X-Forwarded-For: 127.0.0.1' "http://$lan:$PORT/api/v2/app/version")"
# With External access on, the gateway listens on all addresses, not only
# 127.0.0.1. qBittorrent treats ::1 as localhost too.
check "localhost port needs login, External access on" 403 "$(code "$api/app/version")"
if grep -qs '^0\{31\}1 ' /proc/net/if_inet6; then
  check "IPv6 localhost port needs login" 403 "$(code -g "http://[::1]:$PORT/api/v2/app/version")"
else
  echo "skipped IPv6 localhost port needs login (no IPv6 loopback)"
fi
check "LAN login, wrong password" 401 "$(code -H "Origin: http://$lan:$PORT" --data 'username=admin&password=wrong-pass' "http://$lan:$PORT/api/v2/auth/login")"
check "LAN login with the install password" "200|204" "$(code -H "Origin: http://$lan:$PORT" --data 'username=admin&password=test-pass1' "http://$lan:$PORT/api/v2/auth/login")"
check "cross-site login refused" 401 "$(code -H 'Origin: http://evil.example' --data 'username=admin&password=test-pass1' "http://$lan:$PORT/api/v2/auth/login")"

check "login-free window off" 0 "$(wizard_port=$PORT wizard_port_access=true wizard_window_noauth=false cmd config_callback)"
check "desktop entry unchanged, login-free window off" same "$(entry)"
check "status after restart" 0 "$(cmd main status)"
check "window needs login" 403 "$(sock "http://x$PREFIX/api/v2/app/version")"
check "window login" "200|204" "$(sock -H 'Origin: http://x' --data 'username=admin&password=test-pass1' "http://x$PREFIX/api/v2/auth/login")"

check "External access off" 0 "$(wizard_port=$PORT wizard_port_access=false cmd config_callback)"
sleep 6
check "LAN closed again" 000 "$(code "http://$lan:$PORT$PREFIX/")"
check "desktop entry unchanged, External access off" same "$(entry)"

check "port 80 refused" 1 "$(wizard_port=80 cmd config_callback)"
echo keep > "$W/target"
mv "$W/var/settings" "$W/settings.bak" && ln -s "$W/target" "$W/var/settings"
check "symlinked settings refused" 1 "$(wizard_port=$PORT cmd config_callback)"
check "symlink target untouched" keep "$(cat "$W/target")"
rm -f "$W/var/settings" && mv "$W/settings.bak" "$W/var/settings"

check stop 0 "$(cmd main stop)"
check "status after stop" 3 "$(cmd main status)"
check "socket removed" no "$([ -e "$W/app/app.sock" ] && echo yes || echo no)"

# Upgrade from a version that had the "Desktop icon opens" setting. FygoOS runs
# install_callback too, without the values of the form: the settings must not
# change by a single byte. The old line goes at the next save.
UPORT=$((PORT + 1))
printf 'port_access=true\nport=%s\nopen_mode=tab\nwindow_noauth=false\n' "$UPORT" > "$W/var/settings"
cp "$W/var/settings" "$W/settings.before"
check "upgrade: install_callback" 0 "$(TRIM_APP_STATUS=UPGRADE cmd install_callback)"
check "upgrade: upgrade_callback" 0 "$(TRIM_APP_STATUS=UPGRADE cmd upgrade_callback)"
check "upgrade: settings kept byte for byte" yes "$(cmp -s "$W/settings.before" "$W/var/settings" && echo yes || echo no)"
check "upgrade: no script changes the desktop entry" same "$(entry)"
# Even if FygoOS gave the values of the install form again.
check "upgrade with form values: install_callback" 0 "$(TRIM_APP_STATUS=UPGRADE wizard_port=$PORT wizard_port_access=false wizard_password=other-pass1 cmd install_callback)"
check "upgrade with form values: settings kept" yes "$(cmp -s "$W/settings.before" "$W/var/settings" && echo yes || echo no)"
check "upgrade with form values: no new password" no "$([ -e "$W/var/webui_password" ] && echo yes || echo no)"
r="$(cmd main start)"; check "upgrade: start" 0 "$r"; [ "$r" = 0 ] || dump
sleep 2
check "upgrade: LAN open on the saved port" "$OK" "$(code "http://$lan:$UPORT$PREFIX/")"
check "upgrade: window still needs login" 403 "$(sock "http://x$PREFIX/api/v2/app/version")"
check "upgrade: password kept" "200|204" "$(code -H "Origin: http://$lan:$UPORT" --data 'username=admin&password=test-pass1' "http://$lan:$UPORT/api/v2/auth/login")"
# A value of the removed setting, still sent by the form, is ignored.
check "save after the upgrade, leftover wizard_open_mode" 0 "$(wizard_port=$UPORT wizard_port_access=true wizard_open_mode=tab cmd config_callback)"
check "save after the upgrade: open_mode gone, the rest kept" "port_access=true port=$UPORT window_noauth=false " "$(tr '\n' ' ' < "$W/var/settings")"
check "save after the upgrade: desktop entry unchanged" same "$(entry)"
check "stop after the upgrade" 0 "$(cmd main stop)"

# Only an upgrade keeps the settings: an install over an existing settings file
# applies the form.
check "install over old settings: install_callback" 0 "$(TRIM_APP_STATUS=INSTALL wizard_port=$PORT wizard_port_access=false wizard_window_noauth=true wizard_password=other-pass1 cmd install_callback)"
check "install over old settings: form values saved" "port_access=false port=$PORT window_noauth=true " "$(tr '\n' ' ' < "$W/var/settings")"
check "install over old settings: pending password written" yes "$([ -s "$W/var/webui_password" ] && echo yes || echo no)"

if [ "$fails" -eq 0 ]; then echo "All checks passed."; else echo "$fails check(s) failed."; exit 1; fi
