#!/bin/sh
# Integration test scoped to temporary containers and a random loopback port.
# Run from the repository root with an already-built, healthy portfolio image.
set -eu
IMAGE=${1:?Usage: verify-rollback.sh IMAGE}
TEST_NAME="spandana-rollback-test-$$"
cleanup() {
    docker rm -f "$TEST_NAME" "$TEST_NAME-previous" >/dev/null 2>&1 || true
    docker image rm "$TEST_NAME:latest" >/dev/null 2>&1 || true
    rm -f "/var/tmp/$TEST_NAME.deploy.lock"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
docker run -d --name "$TEST_NAME" -p 127.0.0.1::80 "$IMAGE" >/dev/null
PORT=$(docker inspect --format '{{(index (index .NetworkSettings.Ports "80/tcp") 0).HostPort}}' "$TEST_NAME")
python3 advancednetman/automation/smoke.py "http://127.0.0.1:$PORT"
ORIGINAL=$(docker inspect --format '{{.Id}}' "$TEST_NAME")

# Incorrect revision must fail promotion, then restore the exact original container.
if CONTAINER_NAME="$TEST_NAME" IMAGE_REPOSITORY="$TEST_NAME" \
    BIND_ADDRESS=127.0.0.1 HOST_PORT="$PORT" PUBLIC_URL= \
    GIT_COMMIT=deliberately-incorrect-revision \
    sh advancednetman/automation/deploy.sh "$IMAGE"; then
    echo 'FAIL: invalid revision was promoted' >&2
    exit 1
fi
RESTORED=$(docker inspect --format '{{.Id}}' "$TEST_NAME")
[ "$ORIGINAL" = "$RESTORED" ]
python3 advancednetman/automation/smoke.py "http://127.0.0.1:$PORT"
echo 'PASS: failed promotion restored the original container and serving site.'
