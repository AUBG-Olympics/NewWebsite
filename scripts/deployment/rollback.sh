#!/usr/bin/env bash

set -euo pipefail
umask 077

DEPLOY_DIR="$HOME/deployments"
FRONTEND_DIR="$HOME/www/root"
BACKEND_DIR="$HOME/api.aubgolympics.com"

if [[ $# -lt 1 || $# -gt 2 ]]; then
    echo "Usage: $0 BACKUP_ID [--dry-run|--apply]" >&2
    exit 1
fi

BACKUP_ID="$1"
MODE="${2:---dry-run}"

if [[ ! "$BACKUP_ID" =~ ^[a-zA-Z0-9][a-zA-Z0-9_-]*$ ]]; then
    echo "Invalid backup identifier" >&2
    exit 1
fi

BACKUP_DIR="$DEPLOY_DIR/backups/$BACKUP_ID"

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

test -f "$BACKUP_DIR/COMPLETE"

echo "Verifying backup integrity..."

(
    cd "$BACKUP_DIR"
    sha256sum -c SHA256SUMS
)

RESTORE_DIR=$(mktemp -d "$DEPLOY_DIR/restore-XXXXXX")
trap 'rm -rf -- "$RESTORE_DIR"' EXIT

mkdir -p "$RESTORE_DIR/frontend" "$RESTORE_DIR/backend"

tar -xzf "$BACKUP_DIR/frontend.tar.gz" \
    -C "$RESTORE_DIR/frontend"

tar -xzf "$BACKUP_DIR/backend.tar.gz" \
    -C "$RESTORE_DIR/backend"

OPTIONS=(-rvc)

if [[ "$MODE" == "--dry-run" ]]; then
    OPTIONS+=(--dry-run --itemize-changes)
fi

echo "Restoring backend..."

rsync "${OPTIONS[@]}" \
    --exclude='/src/util/permissions.py' \
    --exclude='.env' \
    --exclude='.htaccess' \
    "$RESTORE_DIR/backend/src" \
    "$RESTORE_DIR/backend/alembic" \
    "$RESTORE_DIR/backend/scripts" \
    "$RESTORE_DIR/backend/requirements.txt" \
    "$RESTORE_DIR/backend/pyproject.toml" \
    "$RESTORE_DIR/backend/app.py" \
    "$RESTORE_DIR/backend/wsgi.py" \
    "$RESTORE_DIR/backend/passenger_wsgi.py" \
    "$BACKEND_DIR/"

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
    echo "No production files were modified."
    exit 0
fi

touch "$BACKEND_DIR/tmp/restart.txt"

printf 'rollback:%s\n' "$BACKUP_ID" \
    > "$DEPLOY_DIR/current-release"

echo "Application files restored."
echo "Verify backend health and frontend functionality."
