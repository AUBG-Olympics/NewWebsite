
#!/usr/bin/env bash

set -euo pipefail
umask 077

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

source "$SCRIPT_DIR/environment.sh"

if [[ $# -lt 2 || $# -gt 3 ]]; then
    echo "Usage: $0 ENVIRONMENT REQUIREMENTS_DIRECTORY [--test-recovery]" >&2
    exit 1
fi

load_environment "$1"

REQUIREMENTS_DIR="$2"
MODE="${3:---validate}"

case "$MODE" in
    --validate|--test-recovery) ;;
    *)
        echo "Invalid mode: $MODE" >&2
        exit 1
        ;;
esac

REQUIREMENTS="$REQUIREMENTS_DIR/requirements.txt"
LOCK_FILE="$REQUIREMENTS_DIR/requirements.lock.txt"

test -x "$PYTHON"
test -f "$REQUIREMENTS"
test -s "$LOCK_FILE"

WORK_DIR=$(mktemp -d "$DEPLOY_DIR/dependencies-XXXXXX")
TEST_ENV="$WORK_DIR/venv"
WHEELHOUSE="$WORK_DIR/wheelhouse"

trap 'rm -rf -- "$WORK_DIR"' EXIT

mkdir -p "$WHEELHOUSE"

echo "Creating isolated virtual environment..."

"$PYTHON" -m venv "$TEST_ENV"

TEST_PYTHON="$TEST_ENV/bin/python"

echo "Downloading dependencies..."

"$TEST_PYTHON" -m pip download \
    --disable-pip-version-check \
    --only-binary=:all: \
    --dest "$WHEELHOUSE" \
    -r "$REQUIREMENTS" \
    -r "$LOCK_FILE"

echo "Installing dependencies in isolated environment..."

"$TEST_PYTHON" -m pip install \
    --disable-pip-version-check \
    --no-index \
    --find-links="$WHEELHOUSE" \
    -r "$REQUIREMENTS" \
    -r "$LOCK_FILE"

echo "Checking dependency consistency..."

"$TEST_PYTHON" -m pip check

echo "Verifying installed versions against lock file..."

"$TEST_PYTHON" -m pip freeze \
    --exclude pip \
    --exclude setuptools \
    --exclude wheel \
    | LC_ALL=C sort -f > "$WORK_DIR/installed.txt"

LC_ALL=C sort -f "$LOCK_FILE" > "$WORK_DIR/expected.txt"

diff -u \
    "$WORK_DIR/expected.txt" \
    "$WORK_DIR/installed.txt"

echo "Checking essential imports..."

"$TEST_PYTHON" - <<'PYTHON_SCRIPT'
import fastapi
import sqlalchemy
import alembic
import authlib
import a2wsgi
import pymysql
import requests
import jose
import uvicorn

print("Essential imports passed.")
PYTHON_SCRIPT



if [[ "$MODE" == "--test-recovery" ]]; then
    echo "Creating virtual environment snapshot..."

    tar -czf "$WORK_DIR/venv.tar.gz" \
        -C "$WORK_DIR" \
        venv

    echo "Snapshot size:"
    du -sh "$WORK_DIR/venv.tar.gz"

    echo "Simulating a damaged environment..."

    "$TEST_PYTHON" -m pip uninstall -y a2wsgi

    "$TEST_PYTHON" - <<'PYTHON_SCRIPT'
import importlib.util

assert importlib.util.find_spec("a2wsgi") is None
print("Package removal confirmed.")
PYTHON_SCRIPT

    echo "Restoring virtual environment..."

    mv "$TEST_ENV" "$WORK_DIR/damaged-venv"

    tar -xzf "$WORK_DIR/venv.tar.gz" \
        -C "$WORK_DIR"

    echo "Checking restored dependencies..."

    "$TEST_PYTHON" -m pip check

    "$TEST_PYTHON" -m pip freeze \
        --exclude pip \
        --exclude setuptools \
        --exclude wheel \
        | LC_ALL=C sort -f > "$WORK_DIR/restored.txt"

    diff -u \
        "$WORK_DIR/expected.txt" \
        "$WORK_DIR/restored.txt"

    "$TEST_PYTHON" -c 'import a2wsgi'

    echo "Virtual environment recovery passed."
fi

echo
echo "Dependency validation completed successfully."
echo "Production virtual environment was not modified."

