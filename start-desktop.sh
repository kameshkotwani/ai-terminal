#!/usr/bin/env bash
# Starts a virtual desktop with one visible Chrome, shared by you (noVNC) and Claude (CDP).
# Safe to run again: it does nothing if the desktop is already up.
set -u

export DISPLAY=:99
PROFILE="${CHROME_PROFILE:-$HOME/.chrome-profile}"
SCREEN="${SCREEN_SIZE:-1440x900}"
LOGS=/tmp/desktop-logs
mkdir -p "$PROFILE" "$LOGS"

if pgrep -x Xvfb >/dev/null; then
  echo "Desktop already running."
  exit 0
fi

# Restart a program whenever it exits (e.g. you close the Chrome window).
keep() {
  local name=$1; shift
  ( while true; do "$@" >"$LOGS/$name.log" 2>&1; sleep 2; done ) </dev/null >/dev/null 2>&1 &
}

# Left behind when a container is recreated; Chrome refuses to start with them.
rm -f "$PROFILE"/Singleton* /tmp/.X99-lock

keep xvfb Xvfb "$DISPLAY" -screen 0 "${SCREEN}x24" -nolisten tcp
for _ in $(seq 50); do [ -S /tmp/.X11-unix/X99 ] && break; sleep 0.1; done

keep openbox openbox
keep x11vnc x11vnc -display "$DISPLAY" -localhost -rfbport 5900 \
  -nopw -forever -shared -noxrecord
# No password, so only accept connections opened from the noVNC page itself.
# Without this, any website open in your normal browser could connect.
keep novnc websockify --web /usr/share/novnc \
  --auth-plugin ExpectOrigin --auth-source "http://localhost:6080 http://127.0.0.1:6080" \
  6080 127.0.0.1:5900

# Docker's default seccomp profile blocks Chrome's own sandbox; keep it when allowed.
SANDBOX=()
unshare -Ur true 2>/dev/null || SANDBOX=(--no-sandbox --test-type)

# The debugging port stays on loopback inside the container. Never publish it.
keep chrome google-chrome-stable "${SANDBOX[@]}" \
  --remote-debugging-port=9222 --user-data-dir="$PROFILE" \
  --no-first-run --no-default-browser-check --password-store=basic \
  --start-maximized about:blank

for _ in $(seq 60); do
  curl -fs http://127.0.0.1:9222/json/version >/dev/null && { up=1; break; }
  sleep 0.5
done
[ "${up:-}" ] || { echo "Chrome did not start; see $LOGS/chrome.log" >&2; exit 1; }

echo "Watch Chrome:  http://localhost:6080/vnc.html?autoconnect=1&resize=scale"
