#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

source "$SCRIPT_DIR/environment.sh"

if [[ $# -lt 2 ]]; then
    echo "Usage: $0 ENVIRONMENT RELEASE_ID [SSH_ALIAS]" >&2
    exit 1
fi

load_environment "$1"
RELEASE_ID="$2"
SSH_ALIAS="${3:-aubgolympics@server15.superhosting.bg}"
SSH_PORT="${SSH_PORT:-1022}"

REMOTE_INCOMING="$REMOTE_DEPLOY_DIR/incoming/$RELEASE_ID"
REMOTE_TARGET="$SSH_ALIAS:$REMOTE_INCOMING"

echo "Syncing to $REMOTE_TARGET"

test -d "build-output/$RELEASE_ID" || {
    echo "Build output not found: build-output/$RELEASE_ID" >&2
    echo "Run 'bash scripts/deployment/build.sh $1 $2' first" >&2
    exit 1
}

ssh -p "$SSH_PORT" "$SSH_ALIAS" "mkdir -p '$REMOTE_INCOMING'"

rsync -avc \
    --exclude='.env' \
    --exclude='.env.*' \
    --exclude='venv/' \
    --exclude='__pycache__/' \
    --exclude='*.pyc' \
    --exclude='app.db' \
    --exclude='.git/' \
    --exclude='*.egg-info/' \
    --exclude='*.pyo' \
    --exclude='node_modules/' \
    --exclude='*.sqlite*' \
    --exclude='.DS_Store' \
    --exclude='build-output/' \
    build-output/"$RELEASE_ID"/ "$REMOTE_TARGET"

echo "Synced to $REMOTE_TARGET"
