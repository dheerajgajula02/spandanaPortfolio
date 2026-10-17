#!/bin/sh
set -eu
IMAGE=${1:?Usage: deploy.sh IMAGE}
CONTAINER_NAME=${CONTAINER_NAME:-spandana-portfolio}
BIND_ADDRESS=${BIND_ADDRESS:-100.96.78.56}
HOST_PORT=${HOST_PORT:-3002}
PREVIOUS="$CONTAINER_NAME-previous"

# Serialize manual deployments as well as Jenkins builds for this container.
exec 9>"/var/tmp/$CONTAINER_NAME.deploy.lock"
flock -w 120 9

# Resolve prerequisites before stopping the serving container.
docker image inspect "$IMAGE" >/dev/null
OLD_PRESENT=false
OLD_STOPPED=false
NEW_ATTEMPTED=false
PROMOTED=false

rollback() {
    status=$?
    trap - EXIT HUP INT TERM
    if [ "$PROMOTED" != true ]; then
        echo 'Promotion failed; restoring the previous container.' >&2
        if [ "$NEW_ATTEMPTED" = true ]; then
            docker logs --tail 40 "$CONTAINER_NAME" >&2 2>/dev/null || true
            docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true
        fi
        if [ "$OLD_PRESENT" = true ]; then
            docker rename "$PREVIOUS" "$CONTAINER_NAME"
            docker start "$CONTAINER_NAME" >/dev/null
        elif [ "$OLD_STOPPED" = true ]; then
            docker start "$CONTAINER_NAME" >/dev/null
        fi
        [ "$status" -ne 0 ] || status=1
    fi
    exit "$status"
}
trap rollback EXIT
trap 'exit 1' HUP INT TERM
if docker container inspect "$CONTAINER_NAME" >/dev/null 2>&1; then
    docker rm -f "$PREVIOUS" >/dev/null 2>&1 || true
    OLD_STOPPED=true
    docker stop -t 10 "$CONTAINER_NAME" >/dev/null
    docker rename "$CONTAINER_NAME" "$PREVIOUS"
    OLD_PRESENT=true
fi
NEW_ATTEMPTED=true
docker run -d --name "$CONTAINER_NAME" --restart unless-stopped --read-only \
    --tmpfs /var/cache/nginx --tmpfs /var/run --tmpfs /tmp \
    --security-opt no-new-privileges:true \
    --log-opt max-size=10m --log-opt max-file=3 \
    -p "$BIND_ADDRESS:$HOST_PORT:80" "$IMAGE"
python3 advancednetman/automation/smoke.py "http://$BIND_ADDRESS:$HOST_PORT" ${GIT_COMMIT:+--revision "$GIT_COMMIT"}
if [ -n "${PUBLIC_URL:-}" ]; then
    python3 advancednetman/automation/smoke.py "$PUBLIC_URL" \
        ${GIT_COMMIT:+--revision "$GIT_COMMIT"} --report deployment.json
fi
docker tag "$IMAGE" "${IMAGE_REPOSITORY:-spandana-portfolio}:latest"
PROMOTED=true
echo "Deployed $IMAGE. Previous release retained as $PREVIOUS when available."
