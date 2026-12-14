#!/usr/bin/env bash

check_http_200() {
    "$PYTHON" - "$1" <<'PYTHON_SCRIPT'
import sys
import requests

url = sys.argv[1]

try:
    response = requests.get(
        url,
        timeout=10,
        allow_redirects=False,
        headers={"Cache-Control": "no-cache"},
    )
    print(f"{url}: HTTP {response.status_code}")
    sys.exit(0 if response.status_code == 200 else 1)
except requests.RequestException as exc:
    print(f"Health check failed: {type(exc).__name__}", file=sys.stderr)
    sys.exit(1)
PYTHON_SCRIPT
}

wait_for_backend() {
    local attempt
    for attempt in {1..15}; do
        if check_http_200 "$BACKEND_BASE_URL/api/health" \
            && check_http_200 "$BACKEND_BASE_URL/api/events/"; then
            return 0
        fi
        sleep 2
    done
    return 1
}
