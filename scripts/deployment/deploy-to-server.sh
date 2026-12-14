#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

if [[ $# -lt 2 ]]; then
    echo "Usage: $0 ENVIRONMENT RELEASE_ID [--dry-run|--apply] [SSH_ALIAS]" >&2
    exit 1
fi

ENVIRONMENT="$1"
RELEASE_ID="$2"
MODE="${3:---dry-run}"
SSH_ALIAS="${4:-}"

# Collect deployment scripts
SCRIPTS=(
    deploy.sh
    environment.sh
    sync-backend.sh
    passenger.sh
    backup.sh
    rollback.sh
    build.sh
)

# Resolve SSH target
if [[ -z "$SSH_ALIAS" ]]; then
    SSH_ALIAS="aubgolympics@server15.superhosting.bg"
fi

REMOTE_DIR="$REMOTE_DEPLOY_DIR/scripts"

echo "Uploading deployment scripts..."
scp -r "${SCRIPTS[@]}" "$SSH_ALIAS:$REMOTE_DIR/" || {
    echo "Failed to upload scripts" >&2
    exit 1
}

echo
echo "Deploying to remote server..."
ssh "$SSH_ALIAS" "bash $REMOTE_DIR/deploy.sh $ENVIRONMENT $RELEASE_ID $MODE"
exit_code=$?

if [[ $exit_code -eq 0 ]]; then
    echo
    echo "Deployment completed on remote server."
else
    echo
    echo "Deployment failed on remote server (exit $exit_code)."
fi

exit $exit_code
