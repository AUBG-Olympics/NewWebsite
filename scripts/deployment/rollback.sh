#!/usr/bin/env bash

set -euo pipefail
umask 077

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

source "$SCRIPT_DIR/environment.sh"
source "$SCRIPT_DIR/sync-backend.sh"
source "$SCRIPT_DIR/passenger.sh"
source "$SCRIPT_DIR/health.sh"

if [[ $# -lt 2 || $# -gt 3 ]]; then
    echo "Usage: $0 ENVIRONMENT BACKUP_ID [--dry-run|--apply]" >&2
    exit 1
fi

load_environment "$1"
BACKUP_ID="$2"
MODE="${3:---dry-run}"

if [[ ! "$BACKUP_ID" =~ ^[a-zA-Z0-9][a-zA-Z0-9_-]*$ ]]; then
    echo "Invalid backup identifier" >&2
    exit 1
fi

BACKUP_PATH="$BACKUP_DIR/$BACKUP_ID"
echo "Environment: $ENVIRONMENT"

case "$MODE" in
    --dry-run|--apply) ;;
    *)
        echo "Invalid rollback mode" >&2
        exit 1
        ;;
esac

exec 9>"$DEPLOY_DIR/deploy.lock"
flock -n 9 || {
    echo "Another deployment or rollback is running" >&2
    exit 1
}

test -f "$BACKUP_PATH/COMPLETE"

echo "Verifying backup integrity..."

(
    cd "$BACKUP_PATH"
    sha256sum -c SHA256SUMS
)

RESTORE_DIR=$(mktemp -d "$DEPLOY_DIR/restore-XXXXXX")
trap 'rm -rf -- "$RESTORE_DIR"' EXIT

mkdir -p "$RESTORE_DIR/frontend" "$RESTORE_DIR/backend"

tar -xzf "$BACKUP_PATH/frontend.tar.gz" \
    -C "$RESTORE_DIR/frontend"

tar -xzf "$BACKUP_PATH/backend.tar.gz" \
    -C "$RESTORE_DIR/backend"

# This rollback restores application files only. Reject incompatible backups.
if [[ ! -s "$RESTORE_DIR/backend/requirements.lock.txt" ]]; then
    echo "Legacy backup without dependency lock; manual recovery required." >&2
    exit 1
fi

"$PYTHON" - "$BACKEND_DIR/.env" "$RESTORE_DIR/backend/.env" "$APP_ENV" <<'PYTHON_SCRIPT'
import sys
from dotenv import dotenv_values

for filename in sys.argv[1:3]:
    if dotenv_values(filename).get("APP_ENV") != sys.argv[3]:
        sys.exit("Environment mismatch; refusing rollback.")
PYTHON_SCRIPT

installed_dependencies=$("$PYTHON" -m pip freeze \
    --exclude pip --exclude setuptools --exclude wheel | LC_ALL=C sort -f)
expected_dependencies=$(LC_ALL=C sort -f "$RESTORE_DIR/backend/requirements.lock.txt")

if [[ "$installed_dependencies" != "$expected_dependencies" ]]; then
    echo "Backup dependencies differ from installed packages; manual recovery required." >&2
    exit 1
fi

"$PYTHON" -m pip check

if ! diff -qr --exclude='__pycache__' --exclude='*.pyc' --exclude='*.zip' \
    "$RESTORE_DIR/backend/alembic/versions" "$BACKEND_DIR/alembic/versions"
then
    echo "Migration files differ from the backup; manual recovery required." >&2
    exit 1
fi

(
    cd "$BACKEND_DIR"
    CURRENT=$("$PYTHON" -m alembic current)
    HEAD=$("$PYTHON" -m alembic heads)
    if [[ -z "$CURRENT" || "$CURRENT" != "$HEAD" ]]; then
        echo "Database is not at the expected revision; manual recovery required." >&2
        exit 1
    fi
)

OPTIONS=(-rvc)

if [[ "$MODE" == "--dry-run" ]]; then
    OPTIONS+=(--dry-run --itemize-changes)
fi

echo "Restoring backend..."

# Reject legacy backups containing a hardcoded database URL.
if ! grep -Eq \
    '^[[:space:]]*sqlalchemy[.]url[[:space:]]*=[[:space:]]*$' \
    "$RESTORE_DIR/backend/alembic.ini"
then
    echo "Legacy Alembic configuration detected." >&2
    echo "This backup requires manual restoration." >&2
    exit 1
fi

if [[ "$MODE" == "--dry-run" ]]; then
    sync_backend \
        "$RESTORE_DIR/backend" \
        "$BACKEND_DIR" \
        --dry-run
else
    sync_backend \
        "$RESTORE_DIR/backend" \
        "$BACKEND_DIR"
fi

echo "Restoring frontend assets..."

umask 022

rsync "${OPTIONS[@]}" \
    --chmod=D755,F644 \
    --exclude='.htaccess' \
    --exclude='/index.html' \
    "$RESTORE_DIR/frontend/" \
    "$FRONTEND_DIR/"

echo "Restoring frontend entry point..."

rsync "${OPTIONS[@]}" \
    --chmod=F644 \
    "$RESTORE_DIR/frontend/index.html" \
    "$FRONTEND_DIR/index.html"

if [[ "$MODE" == "--dry-run" ]]; then
    echo "Rollback preview completed."
    echo "No live application files were modified."
    exit 0
fi

printf 'rollback:%s\n' "$BACKUP_ID" \
    > "$DEPLOY_DIR/current-release"

echo "Restarting backend..."
restart_application

echo "Waiting for backend..."
if ! wait_for_backend; then
    echo "Backend health check failed after rollback; manual recovery required." >&2
    exit 1
fi

check_http_200 "$FRONTEND_BASE_URL/"

echo "Rollback completed successfully."
