#!/usr/bin/env bash

set -euo pipefail
umask 077

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

source "$SCRIPT_DIR/environment.sh"
source "$SCRIPT_DIR/sync-backend.sh"
source "$SCRIPT_DIR/passenger.sh"
source "$SCRIPT_DIR/health.sh"
source "$SCRIPT_DIR/python-deps.sh"

if [[ $# -lt 2 || $# -gt 3 ]]; then
    echo "Usage: $0 ENVIRONMENT RELEASE_ID [--dry-run|--apply]" >&2
    exit 1
fi

load_environment "$1"
RELEASE_ID="$2"
MODE="${3:---dry-run}"

case "$MODE" in
    --dry-run|--apply) ;;
    *)
        echo "Invalid deployment mode" >&2
        exit 1
        ;;
esac

if [[ ! "$RELEASE_ID" =~ ^[a-zA-Z0-9][a-zA-Z0-9_-]*$ ]]; then
    echo "Invalid release identifier" >&2
    exit 1
fi

RELEASE_DIR="$INCOMING_DIR/$RELEASE_ID"
FRONTEND_RELEASE="$RELEASE_DIR/frontend"
BACKEND_RELEASE="$RELEASE_DIR/backend"
RELEASE_LOCK="$BACKEND_RELEASE/requirements.lock.txt"
WHEELHOUSE="$DEPLOY_DIR/wheelhouse-$RELEASE_ID"

# Downloaded wheels are only needed during this run
trap 'rm -rf -- "$WHEELHOUSE"' EXIT

if [[ "$MODE" == "--apply" ]]; then
    exec 9>"$DEPLOY_DIR/deploy.lock"

    if ! flock -n 9; then
        echo "Another deployment is already running" >&2
        exit 1
    fi
fi

echo "Environment: $ENVIRONMENT"
echo "Release: $RELEASE_ID"

# Validate target installation
echo "Validating $ENVIRONMENT installation..."

test -d "$FRONTEND_DIR"
test -d "$BACKEND_DIR"
test -f "$BACKEND_DIR/.env"
test -f "$BACKEND_DIR/.htaccess"
test -f "$BACKEND_DIR/alembic.ini"
test -f "$BACKEND_DIR/src/util/permissions.py"
test -f "$FRONTEND_DIR/.htaccess"
test -x "$PYTHON"

# Validate release contents
echo "Validating release contents..."

test -d "$RELEASE_DIR"
test -s "$RELEASE_LOCK"
test -f "$FRONTEND_RELEASE/index.html"
test -d "$FRONTEND_RELEASE/assets"
test -f "$BACKEND_RELEASE/src/main.py"
test -d "$BACKEND_RELEASE/alembic/versions"
test -f "$BACKEND_RELEASE/alembic.ini"
test -f "$BACKEND_RELEASE/src/util/permissions.py"
test -f "$BACKEND_RELEASE/requirements.txt"
test -f "$BACKEND_RELEASE/wsgi.py"

# Validate target environment
echo "Validating $ENVIRONMENT environment..."
"$PYTHON" - "$BACKEND_DIR/.env" "$APP_ENV" \
    "$GOOGLE_CALLBACK_URL" "$FRONTEND_BASE_URL" <<'PYTHON_SCRIPT'
import sys
import os
from pathlib import Path

from dotenv import dotenv_values
from sqlalchemy.engine import make_url

config = dotenv_values(sys.argv[1])
expected_app_env, expected_callback, expected_frontend = sys.argv[2:]

required = [
    "APP_ENV",
    "SESSION_SECRET",
    "SECRET_KEY",
    "ACCESS_TOKEN_EXPIRE_MINUTES",
    "DATABASE_URL",
    "GOOGLE_AUTH_CLIENT_ID",
    "GOOGLE_AUTH_CLIENT_SECRET",
    "GOOGLE_REDIRECT_URI",
    "FRONTEND_URL",
    "ADMINS",
]

sheets_keys = [
    "GOOGLE_CLIENT_ID",
    "GOOGLE_CLIENT_SECRET",
    "GOOGLE_REFRESH_TOKEN",
    "GOOGLE_EXPORT_FOLDER_ID",
]
cloudinary_keys = [
    "CLOUDINARY_CLOUD_NAME",
    "CLOUDINARY_API_KEY",
    "CLOUDINARY_API_SECRET",
]

if expected_app_env == "prod":
    required += sheets_keys + cloudinary_keys + ["SHEETS_EDITORS"]

errors = []

for key in required:
    if not config.get(key):
        errors.append(f"{key}: missing or empty")
    elif key in os.environ and os.environ[key] != config[key]:
        errors.append(f"{key}: conflicting exported value")
if expected_app_env == "staging":
    for key in sheets_keys:
        if config.get(key) or os.environ.get(key):
            errors.append(f"{key}: must not be configured in staging")
    # Staging media configuration will be handled during provisioning.
    for key in cloudinary_keys:
        if config.get(key) or os.environ.get(key):
            errors.append(f"{key}: must not be configured in staging yet")

email_keys = ["ADMINS"]
if expected_app_env == "prod":
    email_keys.append("SHEETS_EDITORS")

for key in email_keys:
    entries = [
        entry.strip()
        for entry in (config.get(key) or "").split(",")
        if entry.strip()
    ]

    if not entries:
        errors.append(f"{key}: no email addresses configured")

if config.get("APP_ENV") != expected_app_env:
    errors.append(f"APP_ENV must be {expected_app_env}")

for key in ("SECRET_KEY", "SESSION_SECRET"):
    if len(config.get(key) or "") < 32:
        errors.append(f"{key}: must be at least 32 characters")

if config.get("SECRET_KEY") == config.get("SESSION_SECRET"):
    errors.append("JWT and session secrets must be different")

if config.get("GOOGLE_REDIRECT_URI") != expected_callback:
    errors.append("Incorrect OAuth callback")

if config.get("FRONTEND_URL") != expected_frontend:
    errors.append("Incorrect frontend URL")

if not errors:
    try:
        url = make_url(config["DATABASE_URL"])
        if url.get_backend_name() != "mysql" or not url.database or not url.username:
            raise RuntimeError("Invalid database configuration")
        if expected_app_env == "staging":
            production_config = dotenv_values(
                Path.home() / "api.aubgolympics.com" / ".env"
            )
            production_url = production_config.get("DATABASE_URL")
            if not production_url:
                raise RuntimeError("Cannot verify staging database isolation")
            production = make_url(production_url)
            if url.database == production.database or url.username == production.username:
                raise RuntimeError("Staging must use a separate database and database user")
    except RuntimeError as exc:
        errors.append(str(exc))
    except Exception:
        # Don't print the exception: SQLAlchemy puts the URL (with password) in it
        errors.append("DATABASE_URL could not be parsed")

if errors:
    for error in errors:
        print(error, file=sys.stderr)
    sys.exit(1)

print("Environment validated successfully.")
PYTHON_SCRIPT

# Preview backend deployment
echo
echo "Backend deployment preview:"

sync_backend \
    "$BACKEND_RELEASE" \
    "$BACKEND_DIR" \
    --dry-run

# Preview frontend deployment
echo
echo "Frontend deployment preview:"

rsync -rvc \
    --dry-run \
    --itemize-changes \
    --exclude='.htaccess' \
    --exclude='*.zip' \
    --exclude='cgi-bin/' \
    "$FRONTEND_RELEASE/" \
    "$FRONTEND_DIR/"

# Python dependencies: compare with the release lock file and, if they differ,
# download the exact versions now so the --apply step can install them offline.
echo
echo "Checking Python dependencies..."

DEPS_CHANGED=false

if deps_diff "$RELEASE_LOCK"; then
    echo "Server virtualenv already matches the release lock file."
    "$PYTHON" -m pip check || {
        echo "Installed dependency tree is inconsistent" >&2
        exit 1
    }
else
    DEPS_CHANGED=true
    echo "Python dependencies will be updated during deployment."
    echo "Downloading release dependencies..."
    deps_download "$WHEELHOUSE" "$RELEASE_LOCK" || {
        rm -rf -- "$WHEELHOUSE"
        echo "Could not download the release dependencies for this server" >&2
        exit 1
    }
    echo "All release dependencies are available."
fi

# Verify all server migrations exist in the release (allow new migrations)
echo "Checking migration files..."

shopt -s nullglob
server_migrations=( "$BACKEND_DIR/alembic/versions/"*.py )
shopt -u nullglob

if [[ ${#server_migrations[@]} -eq 0 ]]; then
    echo "No migration files found on server" >&2
    exit 1
fi

for migration in "${server_migrations[@]}"; do
    name=$(basename "$migration")
    if [[ ! -f "$BACKEND_RELEASE/alembic/versions/$name" ]]; then
        echo "Server migration not in release: $name" >&2
        exit 1
    fi
done

echo "Backend file validation passed."

if [[ "$MODE" == "--dry-run" ]]; then
    rm -rf -- "$WHEELHOUSE"
    echo
    echo "Deployment preflight completed successfully."
    echo "No live application files were modified."
    exit 0
fi

# Create a fresh backup
echo "Creating pre-deployment backup..."

bash "$SCRIPT_DIR/backup.sh" "$ENVIRONMENT"

# Update Python dependencies (before the new code is synced)
if [[ "$DEPS_CHANGED" == "true" ]]; then
    echo "Updating Python dependencies..."

    if ! deps_install "$WHEELHOUSE" "$RELEASE_LOCK"; then
        echo "Dependency update failed; application code was not changed." >&2
        echo "Pre-deployment backup: $(cat "$BACKUP_DIR/LATEST" 2>/dev/null || echo unknown)" >&2
        echo "Run rollback.sh with that backup to restore the previous dependencies." >&2
        exit 1
    fi

    rm -rf -- "$WHEELHOUSE"
    echo "Python dependencies updated."
fi

# Backend deployment
echo "Deploying backend..."

sync_backend \
    "$BACKEND_RELEASE" \
    "$BACKEND_DIR"

# Apply database migrations
echo "Checking for database migrations..."

(
    cd "$BACKEND_DIR"
    CURRENT=$("$PYTHON" -m alembic current)
    HEAD=$("$PYTHON" -m alembic heads)

    if [[ "$CURRENT" != "$HEAD" ]]; then
        echo "Migrations pending: $CURRENT -> $HEAD"
        "$PYTHON" -m alembic upgrade head
        echo "Database migrated successfully."
    else
        echo "Database is up to date."
    fi
)

# Restart Passenger
echo "Restarting backend..."

restart_application

# Health checks
echo "Waiting for backend..."

if ! wait_for_backend; then
    echo "Backend health check failed" >&2
    echo "Frontend deployment cancelled" >&2
    echo "Pre-deployment backup: $(cat "$BACKUP_DIR/LATEST" 2>/dev/null || echo unknown)" >&2
    exit 1
fi

# Upload frontend assets first
echo "Deploying frontend assets..."

umask 022

rsync -rvc \
    --chmod=D755,F644 \
    --exclude='/index.html' \
    --exclude='.htaccess' \
    --exclude='*.zip' \
    --exclude='cgi-bin/' \
    "$FRONTEND_RELEASE/" \
    "$FRONTEND_DIR/"

# Publish frontend entry point last
echo "Publishing frontend..."

rsync -vc \
    --chmod=F644 \
    "$FRONTEND_RELEASE/index.html" \
    "$FRONTEND_DIR/index.html"

check_http_200 "$FRONTEND_BASE_URL/"

# Record successful release
printf '%s\n' "$RELEASE_ID" > "$DEPLOY_DIR/current-release"

prune_old() {
    local dir="$1" keep="$2" entry listing count=0
    [[ -d "$dir" ]] || return 0
    listing=$(ls -1t -- "$dir")
    while IFS= read -r entry; do
        [[ -n "$entry" && -d "$dir/$entry" ]] || continue
        count=$((count + 1))
        if (( count > keep )); then
            echo "Removing old $(basename "$dir") entry: $entry"
            rm -rf -- "${dir:?}/$entry"
        fi
    done <<< "$listing"
}

prune_old "$BACKUP_DIR" 10
prune_old "$INCOMING_DIR" 5

echo
echo "Deployment completed successfully."
echo "Release: $RELEASE_ID"
