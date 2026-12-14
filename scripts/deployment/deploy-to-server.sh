#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

source "$SCRIPT_DIR/environment.sh"

if [[ $# -lt 2 ]]; then
    echo "Usage: $0 ENVIRONMENT RELEASE_ID [--dry-run|--apply] [SSH_ALIAS]" >&2
    exit 1
fi

load_environment "$1"
RELEASE_ID="$2"
MODE="${3:---dry-run}"
SSH_ALIAS="${4:-aubgolympics@server15.superhosting.bg}"
SSH_PORT="${SSH_PORT:-1022}"

echo "Uploading deployment scripts to $SCRIPTS_DIR..."
ssh -p "$SSH_PORT" "$SSH_ALIAS" "mkdir -p '$SCRIPTS_DIR'"
rsync -rc --delete -e "ssh -p $SSH_PORT" "$SCRIPT_DIR/" "$SSH_ALIAS:$SCRIPTS_DIR/"

echo
echo "Deploying to remote server..."
exit_code=0
ssh -p "$SSH_PORT" "$SSH_ALIAS" \
    "bash '$SCRIPTS_DIR/deploy.sh' '$ENVIRONMENT' '$RELEASE_ID' '$MODE'" || exit_code=$?

echo
if [[ $exit_code -eq 0 ]]; then
    echo "Deployment completed on remote server."
else
    echo "Deployment failed on remote server (exit $exit_code)."
fi

exit "$exit_code"
