#!/bin/bash

# Boots the image and fails if Creality Print does not start or does not stay up.
# Usage: tests/smoke.sh <image>

NAME="creality-smoke-$$"
trap 'docker rm -fv "$NAME" > /dev/null' EXIT
docker run -d --name "$NAME" --shm-size 1g -e PASSWORD=smoke -e VNC_PASSWORD=smoke123 "$1" > /dev/null || exit 1

fail() {
    docker logs --tail 40 "$NAME"
    echo "FAILED: $1"
    exit 1
}

for _ in $(seq 120); do
    PID=$(docker exec "$NAME" pgrep -o -x CrealityPrint) && break
    sleep 1
done
[ -n "$PID" ] || fail "Creality Print did not start"

# The base image restarts the app when it exits, so compare the PID
sleep 30
[ "$(docker exec "$NAME" pgrep -o -x CrealityPrint)" = "$PID" ] || fail "Creality Print did not stay up"

STATUS=$(docker exec "$NAME" curl -sk -o /dev/null -w '%{http_code}' https://localhost:3001/)
[ "$STATUS" = 401 ] || fail "Expected the desktop to ask for a login, got HTTP $STATUS"

# 1F92 is port 8082, the stream behind the login. 0100007F is 127.0.0.1
LISTEN=$(docker exec "$NAME" cat /proc/net/tcp /proc/net/tcp6 | awk '$4 == "0A" && $2 ~ /:1F92$/ {print $2}')
[ "$LISTEN" = "0100007F:1F92" ] || fail "Stream port 8082 must only listen on localhost, got '$LISTEN'"

# The server lists its security types: 19 is VeNCrypt (TLS), 2 is a password without encryption
vnc_types() {
    docker exec "$NAME" bash -c 'exec 3<> /dev/tcp/127.0.0.1/'"$1"' && head -c 12 <&3 > /dev/null &&
        printf "RFB 003.008\n" >&3 && head -c 2 <&3 | od -An -tu1 | xargs'
}
TYPES=$(vnc_types 5900)
[ "$TYPES" = "1 19" ] || fail "VNC must only offer encrypted connections, got '$TYPES'"

docker exec -d -e S6_KEEP_ENV=1 -e VNC_TLS=off -e VNC_PORT=5901 "$NAME" /etc/s6-overlay/s6-rc.d/svc-vnc/run
sleep 3
TYPES=$(vnc_types 5901)
[ "$TYPES" = "1 2" ] || fail "VNC_TLS=off must still ask for the password, got '$TYPES'"

echo "OK"
