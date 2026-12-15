#!/bin/sh
# Run a freshly built image on a throwaway loopback port with the production flags (read-only, no new privileges) and
# smoke-test it (advancednetman/automation/smoke.py: page, health, assets, résumé, security headers, /version.json)
# before it goes anywhere near the live container.  Usage: candidate.sh IMAGE [REVISION]
set -eu
IMAGE=${1:?Usage: candidate.sh IMAGE [REVISION]}
NAME="spandana-candidate-${BUILD_NUMBER:-manual}-$$"
cleanup() { docker rm -f "$NAME" >/dev/null 2>&1 || true; }
trap cleanup EXIT
trap 'exit 1' HUP INT TERM

docker run -d --name "$NAME" --init --read-only --tmpfs /var/cache/nginx --tmpfs /var/run --tmpfs /tmp \
    --security-opt no-new-privileges:true -p 127.0.0.1::80 "$IMAGE" >/dev/null
PORT=$(docker port "$NAME" 80/tcp | head -n 1 | sed 's/.*://')
SMOKE=advancednetman/automation/smoke.py
set -- --attempts 15 ${2:+--revision "$2"}
if command -v python3 >/dev/null 2>&1; then
    python3 "$SMOKE" "http://127.0.0.1:$PORT" "$@" && ok=1 || ok=0
else
    # python in a container that shares the candidate's network: the site is its 127.0.0.1:80
    docker run --rm --network "container:$NAME" -e PYTHONDONTWRITEBYTECODE=1 -v "$PWD:/w:ro" -w /w python:3.13-alpine \
        python3 "$SMOKE" "http://127.0.0.1:80" "$@" && ok=1 || ok=0
fi
if [ "$ok" != 1 ]; then
    docker logs --tail 30 "$NAME" >&2 || true
    exit 1
fi
