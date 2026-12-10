#!/usr/bin/env bash

get_application_status() {
    local response

    response=$(cloudlinux-selector get \
        --json \
        --interpreter python \
        --user "$SELECTOR_USER") || return 1

    "$SELECTOR_PYTHON" -c '
import json
import sys

username, app_root = sys.argv[1:]
data = json.load(sys.stdin)

if data.get("result") != "success":
    sys.exit("Failed to retrieve application status.")

for version in data.get("available_versions", {}).values():
    user = version.get("users", {}).get(username, {})
    applications = user.get("applications", {})

    if app_root in applications:
        print(applications[app_root]["app_status"])
        sys.exit(0)

sys.exit("Application not found.")
' "$SELECTOR_USER" "$APP_ROOT" <<< "$response"
}

passenger_action() {
    local action="$1"
    local response

    case "$action" in
        start|stop|restart) ;;
        *)
            echo "Invalid Passenger action: $action" >&2
            return 1
            ;;
    esac

    case "${APP_ROOT:-}" in
        api.aubgolympics.com|staging-api.aubgolympics.com) ;;
        *)
            echo "Invalid application root." >&2
            return 1
            ;;
    esac

    echo "Passenger action: $action ($APP_ROOT)"

    response=$(cloudlinux-selector "$action" \
        --json \
        --interpreter python \
        --user "$SELECTOR_USER" \
        --app-root "$APP_ROOT") || return 1

    "$SELECTOR_PYTHON" -c '
import json
import sys

data = json.load(sys.stdin)

if data.get("result") != "success":
    sys.exit("Passenger operation failed.")

print("Passenger operation completed successfully.")
' <<< "$response"
}

stop_application() {
    passenger_action stop
}

start_application() {
    passenger_action start
}

restart_application() {
    passenger_action restart
}
