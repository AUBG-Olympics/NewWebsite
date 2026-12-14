#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

source "$SCRIPT_DIR/environment.sh"

if [[ $# -ne 2 ]]; then
    echo "Usage: $0 ENVIRONMENT RELEASE_ID" >&2
    exit 1
fi

load_environment "$1"
RELEASE_ID="$2"

BUILD_DIR="$(pwd)/build-output/$RELEASE_ID"
mkdir -p "$BUILD_DIR/frontend" "$BUILD_DIR/backend"

# ── Frontend ──────────────────────────────────────────────
echo "Building frontend..."

(
    cd frontend
    pnpm install --frozen-lockfile
    VITE_API_BASE_URL="$VITE_API_BASE_URL" VITE_APP_ENV="$ENVIRONMENT" pnpm build
    mv dist/* "$BUILD_DIR/frontend/"
    rmdir dist
)

echo "Frontend built."

# ── Backend ───────────────────────────────────────────────
echo "Building backend..."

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
    --exclude='tests/' \
    backend/ "$BUILD_DIR/backend/"

echo "Backend prepared."

echo
echo "Build completed. Release: $RELEASE_ID"
echo "Output: $BUILD_DIR"
