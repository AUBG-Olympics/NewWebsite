#!/usr/bin/env bash

set -euo pipefail
umask 077

# Production configuration
FRONTEND_DIR="$HOME/www/root"
BACKEND_DIR="$HOME/api.aubgolympics.com"
PYTHON="$HOME/virtualenv/api.aubgolympics.com/3.12/bin/python"

DEPLOY_DIR="$HOME/deployments"
INCOMING_DIR="$DEPLOY_DIR/incoming"

if [[ $# -lt 1 || $# -gt 2 ]]; then
    echo "Usage: $0 RELEASE_ID [--dry-run|--apply]" >&2
    exit 1
fi

RELEASE_ID="$1"
MODE="${2:---dry-run}"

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

if [[ "$MODE" == "--apply" ]]; then
    exec 9>"$DEPLOY_DIR/deploy.lock"

    if ! flock -n 9; then
        echo "Another deployment is already running" >&2
        exit 1
    fi
fi

echo "Release: $RELEASE_ID"

# Validate production installation
echo "Validating production installation..."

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
test -f "$FRONTEND_RELEASE/index.html"
test -d "$FRONTEND_RELEASE/assets"
test -f "$BACKEND_RELEASE/src/main.py"
test -d "$BACKEND_RELEASE/alembic/versions"
test -f "$BACKEND_RELEASE/alembic.ini"
test -f "$BACKEND_RELEASE/src/util/permissions.py"
test -f "$BACKEND_RELEASE/requirements.txt"
test -f "$BACKEND_RELEASE/wsgi.py"

# Validate production environment
echo "Validating production environment..."
"$PYTHON" - "$BACKEND_DIR/.env" <<'PYTHON_SCRIPT'
import sys
import os

from dotenv import dotenv_values

config = dotenv_values(sys.argv[1])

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
    "GOOGLE_CLIENT_ID",
    "GOOGLE_CLIENT_SECRET",
    "GOOGLE_REFRESH_TOKEN",
    "GOOGLE_EXPORT_FOLDER_ID",
	"CLOUDINARY_CLOUD_NAME",
	"CLOUDINARY_API_KEY",
	"CLOUDINARY_API_SECRET",
	"ADMINS",
	"SHEETS_EDITORS",
]

errors = []

for key in required:
    if not config.get(key):
        errors.append(f"{key}: missing or empty")
    elif key in os.environ and os.environ[key] != config[key]:
        errors.append(f"{key}: conflicting exported value")
for key in ("ADMINS", "SHEETS_EDITORS"):
    entries = [
        entry.strip()
        for entry in (config.get(key) or "").split(",")
        if entry.strip()
    ]

    if not entries:
        errors.append(f"{key}: no email addresses configured")

if config.get("APP_ENV") != "prod":
    errors.append("APP_ENV must be prod")

for key in ("SECRET_KEY", "SESSION_SECRET"):
    if len(config.get(key) or "") < 32:
        errors.append(f"{key}: must be at least 32 characters")

if config.get("SECRET_KEY") == config.get("SESSION_SECRET"):
    errors.append("JWT and session secrets must be different")

if config.get("GOOGLE_REDIRECT_URI") != (
    "https://api.aubgolympics.com/api/auth/callback"
):
    errors.append("Incorrect production OAuth callback")

if config.get("FRONTEND_URL") != "https://aubgolympics.com":
    errors.append("Incorrect production frontend URL")

if errors:
    for error in errors:
        print(error, file=sys.stderr)
    sys.exit(1)

print("Production environment validated successfully.")
PYTHON_SCRIPT

# Preview backend deployment
echo
echo "Backend deployment preview:"

rsync -rvc \
    --dry-run \
    --itemize-changes \
	--exclude='.htaccess' \
    --exclude='__pycache__/' \
    --exclude='*.pyc' \
    --exclude='*.egg-info/' \
    --exclude='*.zip' \
    "$BACKEND_RELEASE/src" \
    "$BACKEND_RELEASE/alembic" \
    "$BACKEND_RELEASE/scripts" \
    "$BACKEND_RELEASE/requirements.txt" \
    "$BACKEND_RELEASE/pyproject.toml" \
    "$BACKEND_RELEASE/app.py" \
    "$BACKEND_RELEASE/wsgi.py" \
    "$BACKEND_RELEASE/passenger_wsgi.py" \
	"$BACKEND_RELEASE/alembic.ini" \
    "$BACKEND_DIR/"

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




# First deployment safeguards
echo "Checking Python dependencies..."

cmp -s \
    "$BACKEND_RELEASE/requirements.txt" \
    "$BACKEND_DIR/requirements.txt" || {
        echo "Dependency changes are not supported yet" >&2
        exit 1
    }

cmp -s \
    "$BACKEND_RELEASE/pyproject.toml" \
    "$BACKEND_DIR/pyproject.toml" || {
        echo "pyproject.toml changes are not supported yet" >&2
        exit 1
    }

"$PYTHON" -m pip check

echo "Checking migration files..."

diff -qr \
    --exclude='__pycache__' \
    --exclude='*.pyc' \
    --exclude='*.zip' \
    "$BACKEND_RELEASE/alembic/versions" \
    "$BACKEND_DIR/alembic/versions"

(
    cd "$BACKEND_DIR"

    CURRENT=$("$PYTHON" -m alembic current)
    HEAD=$("$PYTHON" -m alembic heads)

    if [[ -z "$CURRENT" || "$CURRENT" != "$HEAD" ]]; then
        echo "Database is not at the expected revision" >&2
        exit 1
    fi
)

# Limit the first deployment to existing backend files.
# This ensures the initial rollback can restore all modified files.
echo "Checking for new backend files..."

FILE_LIST=$(mktemp "$DEPLOY_DIR/file-list-XXXXXX")
trap 'rm -f -- "$FILE_LIST"' EXIT

find "$BACKEND_RELEASE" -type f -print0 > "$FILE_LIST"

while IFS= read -r -d '' file; do
    relative="${file#"$BACKEND_RELEASE/"}"

    if [[ ! -f "$BACKEND_DIR/$relative" ]]; then
        echo "New backend file not supported yet: $relative" >&2
        exit 1
    fi
done < "$FILE_LIST"

rm -f -- "$FILE_LIST"
trap - EXIT

echo "Backend file validation passed."

if [[ "$MODE" == "--dry-run" ]]; then
    echo
    echo "Deployment preflight completed successfully."
    echo "No production files were modified."
    exit 0
fi

# Create a fresh backup
echo "Creating pre-deployment backup..."

bash "$DEPLOY_DIR/scripts/backup.sh"

# Backend deployment
echo "Deploying backend..."

rsync -rvc \
    --exclude='.htaccess' \
    --exclude='__pycache__/' \
    --exclude='*.pyc' \
    --exclude='*.egg-info/' \
    --exclude='*.zip' \
    "$BACKEND_RELEASE/src" \
    "$BACKEND_RELEASE/alembic" \
    "$BACKEND_RELEASE/scripts" \
    "$BACKEND_RELEASE/requirements.txt" \
    "$BACKEND_RELEASE/pyproject.toml" \
    "$BACKEND_RELEASE/app.py" \
    "$BACKEND_RELEASE/wsgi.py" \
    "$BACKEND_RELEASE/passenger_wsgi.py" \
	"$BACKEND_RELEASE/alembic.ini" \
    "$BACKEND_DIR/"

# Restart Passenger
echo "Restarting backend..."

mkdir -p "$BACKEND_DIR/tmp"
touch "$BACKEND_DIR/tmp/restart.txt"

# Health checks
echo "Waiting for backend..."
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

HEALTHY=false

for attempt in {1..15}; do
    if check_http_200 \
        "https://api.aubgolympics.com/api/health" \
        && check_http_200 \
        "https://api.aubgolympics.com/api/events/"
    then
        HEALTHY=true
        break
    fi

    sleep 2
done

if [[ "$HEALTHY" != "true" ]]; then
    echo "Backend health check failed" >&2
    echo "Frontend deployment cancelled" >&2
    echo "Restore the pre-deployment backup if necessary" >&2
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

check_http_200 "https://aubgolympics.com/"

# Record successful release
printf '%s\n' "$RELEASE_ID" > "$DEPLOY_DIR/current-release"

echo
echo "Deployment completed successfully."
echo "Release: $RELEASE_ID"

