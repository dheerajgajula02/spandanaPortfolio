#!/bin/sh
set -eu
IMAGE=${1:?Usage: candidate.sh IMAGE}
NAME="spandana-candidate-${BUILD_NUMBER:-manual}-$$"
cleanup() { docker rm -f "$NAME" >/dev/null 2>&1 || true; }
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
docker run -d --name "$NAME" --read-only \
    --tmpfs /var/cache/nginx --tmpfs /var/run --tmpfs /tmp \
    --security-opt no-new-privileges:true \
    -p 127.0.0.1::80 "$IMAGE"
PORT=$(docker inspect --format '{{(index (index .NetworkSettings.Ports "80/tcp") 0).HostPort}}' "$NAME")
python3 advancednetman/automation/smoke.py "http://127.0.0.1:$PORT" ${GIT_COMMIT:+--revision "$GIT_COMMIT"}
