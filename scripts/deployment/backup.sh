#!/usr/bin/env bash

set -euo pipefail
umask 077

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

source "$SCRIPT_DIR/environment.sh"

if [[ $# -ne 1 ]]; then
    echo "Usage: $0 ENVIRONMENT" >&2
    exit 1
fi

load_environment "$1"
BACKUP_ROOT="$BACKUP_DIR"
echo "Environment: $ENVIRONMENT"

mkdir -p "$BACKUP_ROOT"
chmod 700 "$DEPLOY_DIR" "$BACKUP_ROOT"

BACKUP_DIR=$(mktemp -d \
    "$BACKUP_ROOT/$(date -u +%Y%m%d-%H%M%S)-XXXXXX")

echo "Creating backup in $BACKUP_DIR"

# Verify target installation paths
test -d "$FRONTEND_DIR"
test -d "$BACKEND_DIR"
test -x "$PYTHON"
test -f "$BACKEND_DIR/.env"

echo "Backing up frontend..."

tar -czf "$BACKUP_DIR/frontend.tar.gz" \
    -C "$FRONTEND_DIR" \
    --exclude='./cgi-bin' \
    --exclude='*.zip' \
    .

echo "Backing up backend..."
LOCK_FILES=()

if [[ -f "$BACKEND_DIR/requirements.lock.txt" ]]; then
    LOCK_FILES+=(requirements.lock.txt)
fi

tar \
    --exclude='__pycache__' \
    --exclude='*.pyc' \
    --exclude='*.egg-info' \
    --exclude='*.zip' \
    -czf "$BACKUP_DIR/backend.tar.gz" \
    -C "$BACKEND_DIR" \
    src \
    alembic \
    scripts \
    alembic.ini \
    requirements.txt \
    "${LOCK_FILES[@]+"${LOCK_FILES[@]}"}" \
    pyproject.toml \
    app.py \
    wsgi.py \
    passenger_wsgi.py \
    .env \
    .htaccess

echo "Recording installed Python dependencies..."

"$PYTHON" -m pip freeze > "$BACKUP_DIR/requirements.freeze.txt"

echo "Backing up database..."

"$PYTHON" - "$BACKEND_DIR" "$BACKUP_DIR" "$APP_ENV" <<'PYTHON_SCRIPT'
import os
import sys
import subprocess
import tempfile
from pathlib import Path

from dotenv import dotenv_values
from sqlalchemy.engine import make_url

backend_dir = Path(sys.argv[1])
backup_dir = Path(sys.argv[2])

config = dotenv_values(backend_dir / ".env")
if config.get("APP_ENV") != sys.argv[3]:
    raise RuntimeError("APP_ENV does not match the backup target")

database_url = config.get("DATABASE_URL")

if not database_url:
    raise RuntimeError("DATABASE_URL is missing")

exported_url = os.environ.get("DATABASE_URL")
if exported_url and exported_url != database_url:
    raise RuntimeError("DATABASE_URL differs from the .env configuration")

url = make_url(database_url)

if url.get_backend_name() != "mysql":
    raise RuntimeError("Expected a MySQL database")

if not url.database or not url.username:
    raise RuntimeError("Incomplete database configuration")

expected_app_env = sys.argv[3]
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

def quote(value):
    value = str(value).replace("\\", "\\\\")
    value = value.replace('"', '\\"')
    value = value.replace("\n", "\\n").replace("\r", "\\r")
    return f'"{value}"'

with tempfile.TemporaryDirectory(dir=backup_dir) as temp_dir:
    config_file = Path(temp_dir) / "mysql.cnf"

    config_file.write_text(
        "[client]\n"
        f"user={quote(url.username)}\n"
        f"password={quote(url.password or '')}\n"
        f"host={quote(url.host or 'localhost')}\n"
        f"port={url.port or 3306}\n"
    )

    config_file.chmod(0o600)

    with open(backup_dir / "database.sql", "wb") as output:
        subprocess.run(
            [
                "mysqldump",
                f"--defaults-file={config_file}",
                "--single-transaction",
                "--quick",
                "--skip-lock-tables",
                "--no-tablespaces",
                "--hex-blob",
                url.database,
            ],
            stdout=output,
            check=True,
        )

print("Database backup completed")
PYTHON_SCRIPT

echo "Compressing database backup..."

gzip "$BACKUP_DIR/database.sql"

echo "Generating checksums..."

(
    cd "$BACKUP_DIR"
    sha256sum \
        frontend.tar.gz \
        backend.tar.gz \
        database.sql.gz \
        requirements.freeze.txt \
        > SHA256SUMS
)

touch "$BACKUP_DIR/COMPLETE"
printf '%s\n' "$(basename "$BACKUP_DIR")" > "$BACKUP_ROOT/LATEST"

echo
echo "Backup completed successfully."
echo "Location: $BACKUP_DIR"

du -sh "$BACKUP_DIR"
