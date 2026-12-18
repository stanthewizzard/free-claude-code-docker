#!/usr/bin/env bash
set -euo pipefail
image="$1"
container="fcc-smoke-$$"
token="$(python3 -c 'import secrets; print(secrets.token_urlsafe(32))')"
test_home="$(mktemp -d)"
trap 'docker rm -f "$container" >/dev/null 2>&1 || true; if [ "$(id -u)" = 0 ]; then rm -rf "$test_home"; else sudo rm -rf "$test_home"; fi' EXIT
mkdir "$test_home/.fcc"
printf "ANTHROPIC_AUTH_TOKEN=%s\n" "$token" > "$test_home/.fcc/.env"
chmod 700 "$test_home" "$test_home/.fcc"
chmod 600 "$test_home/.fcc/.env"
if [ "$(id -u)" = 0 ]; then chown -R 10001:10001 "$test_home"; else sudo chown -R 10001:10001 "$test_home"; fi
docker run -d --name "$container" -e PROXY_AUTH_ENABLED=true -e "ANTHROPIC_AUTH_TOKEN=$token" --mount "type=bind,source=$test_home,target=/home/fcc" "$image"
for attempt in $(seq 1 36); do
  status=$(docker inspect -f '{{.State.Health.Status}}' "$container")
  if [ "$status" = healthy ]; then break; fi
  if [ "$(docker inspect -f '{{.State.Running}}' "$container")" != true ]; then exit 1; fi
  sleep 5
done
test "$(docker inspect -f '{{.State.Health.Status}}' "$container")" = healthy
docker exec -i "$container" python - <<'PY'
import os, json, urllib.request, urllib.error
base = "http://127.0.0.1:8082"
def check(path, expected, headers=None, method="GET"):
    req = urllib.request.Request(base + path, headers=headers or {}, method=method)
    try:
        with urllib.request.urlopen(req, timeout=15) as result:
            assert result.status == expected, (path, result.status)
            return result.read()
    except urllib.error.HTTPError as error:
        assert error.code == expected, (path, error.code)
        return b""
assert json.loads(check("/health", 200))["status"] == "healthy"
check("/v1/models", 401)
check("/v1/models", 401, {"Authorization": "Bearer invalid"})
auth = {"Authorization": "Bearer " + os.environ["ANTHROPIC_AUTH_TOKEN"]}
assert isinstance(json.loads(check("/v1/models", 200, auth))["data"], list)
check("/v1/chat/completions", 204, auth, "HEAD")
check("/admin", 200)
check("/admin", 403, {"Origin": "https://foreign.example"})
print("Healthcheck, API, authentication and local Admin tests passed")
PY

