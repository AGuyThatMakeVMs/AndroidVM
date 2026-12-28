#!/usr/bin/env bash
set -Eeuo pipefail

: "${NGROK_AUTHTOKEN:?Add NGROK_AUTHTOKEN in Settings > Secrets and variables > Actions}"
: "${ANDROIDVM_AUTH:?Add ANDROIDVM_AUTH as username:password in Actions secrets}"

if [[ "$ANDROIDVM_AUTH" != *:* ]]; then
  echo "ANDROIDVM_AUTH must have the format username:password."
  exit 1
fi
AUTH_PASSWORD="${ANDROIDVM_AUTH#*:}"
if [ "${#AUTH_PASSWORD}" -lt 8 ]; then
  echo "The password in ANDROIDVM_AUTH must contain at least 8 characters."
  exit 1
fi

HOURS="${SESSION_HOURS:-2}"
case "$HOURS" in 1|2|3|4|5) ;; *) echo "Invalid session length."; exit 1 ;; esac

echo "::group::Install remote display components"
sudo apt-get update
sudo apt-get install -y --no-install-recommends scrcpy xvfb x11vnc novnc websockify curl ca-certificates
curl -fsSL https://ngrok-agent.s3.amazonaws.com/ngrok.asc | sudo tee /etc/apt/trusted.gpg.d/ngrok.asc >/dev/null
echo "deb https://ngrok-agent.s3.amazonaws.com buster main" | sudo tee /etc/apt/sources.list.d/ngrok.list >/dev/null
sudo apt-get update
sudo apt-get install -y ngrok
echo "::endgroup::"

adb wait-for-device
adb shell settings put system accelerometer_rotation 0 || true
adb shell settings put system user_rotation 0 || true
adb shell wm size 540x960 || true
adb shell wm density 240 || true

export DISPLAY=:99
Xvfb "$DISPLAY" -screen 0 720x1280x24 -ac +extension RANDR >/tmp/androidvm-xvfb.log 2>&1 &
XVFB_PID=$!
sleep 2

scrcpy --no-audio --stay-awake --max-size=960 --window-title=AndroidVM >/tmp/androidvm-scrcpy.log 2>&1 &
SCRCPY_PID=$!
sleep 8

x11vnc -display "$DISPLAY" -localhost -nopw -forever -shared -rfbport 5900 -quiet >/tmp/androidvm-vnc.log 2>&1 &
VNC_PID=$!
websockify --web=/usr/share/novnc 6080 127.0.0.1:5900 >/tmp/androidvm-websockify.log 2>&1 &
WEBSOCKIFY_PID=$!

python3 - <<'PY'
import json, os
credential = os.environ["ANDROIDVM_AUTH"]
with open("/tmp/androidvm-policy.yml", "w", encoding="utf-8") as f:
    f.write("on_http_request:\\n")
    f.write("  - actions:\\n")
    f.write("      - type: basic-auth\\n")
    f.write("        config:\\n")
    f.write("          credentials:\\n")
    f.write("            - " + json.dumps(credential) + "\\n")
os.chmod("/tmp/androidvm-policy.yml", 0o600)
PY

ngrok config add-authtoken "$NGROK_AUTHTOKEN" >/dev/null
ngrok http 6080 --traffic-policy-file /tmp/androidvm-policy.yml --log=stdout --log-level=warn >/tmp/androidvm-ngrok.log 2>&1 &
NGROK_PID=$!

cleanup() {
  kill "$NGROK_PID" "$WEBSOCKIFY_PID" "$VNC_PID" "$SCRCPY_PID" "$XVFB_PID" 2>/dev/null || true
  rm -f /tmp/androidvm-policy.yml
}
trap cleanup EXIT INT TERM

URL=""
for _ in $(seq 1 90); do
  URL="$(python3 - <<'PY'
import json, urllib.request
try:
    with urllib.request.urlopen("http://127.0.0.1:4040/api/tunnels", timeout=2) as r:
        data = json.load(r)
    print(next(t["public_url"] for t in data.get("tunnels", []) if t.get("proto") == "https"))
except Exception:
    pass
PY
)"
  [ -n "$URL" ] && break
  sleep 2
done

if [ -z "$URL" ]; then
  echo "ngrok did not provide a public HTTPS address. Check the ngrok account/token and workflow logs."
  cat /tmp/androidvm-ngrok.log
  exit 1
fi

echo
echo "ANDROIDVM IS READY"
echo "Open this address in your browser:"
echo "${URL}/vnc.html?autoconnect=true&resize=scale"
echo "The browser will ask for the username and password stored in ANDROIDVM_AUTH."
echo "Session length: ${HOURS} hour(s). Keep this workflow tab open to monitor the run."
echo

sleep "$((HOURS * 3600))"
