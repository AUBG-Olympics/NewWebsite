#!/usr/bin/env bash

load_environment() {
    case "${1:-}" in
        production)
            ENVIRONMENT="production"

            APP_ROOT="api.aubgolympics.com"
            APP_ENV="prod"

            FRONTEND_DIR="/home/aubgolympics/www/root"
            BACKEND_DIR="/home/aubgolympics/$APP_ROOT"

            DEPLOY_DIR="$HOME/deployments"
            REMOTE_DEPLOY_DIR="/home/aubgolympics/deployments"

            FRONTEND_BASE_URL="https://aubgolympics.com"
            BACKEND_BASE_URL="https://api.aubgolympics.com"
            GOOGLE_CALLBACK_URL="$BACKEND_BASE_URL/api/auth/callback"
            VITE_API_BASE_URL="https://api.aubgolympics.com"
            ;;

        staging)
            ENVIRONMENT="staging"

            APP_ROOT="staging-api.aubgolympics.com"
            APP_ENV="staging"

            FRONTEND_DIR="$HOME/staging.aubgolympics.com"
            BACKEND_DIR="$HOME/$APP_ROOT"

            DEPLOY_DIR="$HOME/deployments-staging"
            REMOTE_DEPLOY_DIR="/home/aubgolympics/deployments-staging"

            FRONTEND_BASE_URL="https://staging.aubgolympics.com"
            BACKEND_BASE_URL="https://staging-api.aubgolympics.com"
            GOOGLE_CALLBACK_URL="$BACKEND_BASE_URL/api/auth/callback"
            VITE_API_BASE_URL="https://staging-api.aubgolympics.com"
            ;;

        *)
            echo "Invalid environment: ${1:-unspecified}" >&2
            return 1
            ;;
    esac

    VENV_DIR="$HOME/virtualenv/$APP_ROOT/3.12"
    PYTHON="$VENV_DIR/bin/python"

    BACKUP_DIR="$DEPLOY_DIR/backups"
    INCOMING_DIR="$DEPLOY_DIR/incoming"

    SELECTOR_USER="aubgolympics"
    SELECTOR_PYTHON="/opt/alt/python312/bin/python3.12"
	SCRIPTS_DIR="/home/aubgolympics/deployments/scripts"
}
