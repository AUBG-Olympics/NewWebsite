#!/usr/bin/env bash

sync_backend_directories() {
    local source_dir="$1"
    local destination_dir="$2"

    shift 2

    local managed_directories=(
        src
        alembic
        scripts
    )

    local directory

    # Validate all directories before modifying anything.
    for directory in "${managed_directories[@]}"; do
		if [[ ! -d "$source_dir/$directory" || -L "$source_dir/$directory" ]]; then
            echo "Missing source directory: $directory" >&2
            return 1
        fi
		if [[ ! -d "$destination_dir/$directory" || -L "$destination_dir/$directory" ]]; then
            echo "Missing destination directory: $directory" >&2
            return 1
        fi
    done

    for directory in "${managed_directories[@]}"; do
        echo "Synchronizing $directory/..."

        rsync -rvc \
            --delete-delay \
            --itemize-changes \
            --exclude='.env' \
            --exclude='.env.*' \
            --exclude='.htaccess' \
            --exclude='__pycache__/' \
            --exclude='*.pyc' \
            --exclude='*.egg-info/' \
            --exclude='*.zip' \
            "$@" \
            "$source_dir/$directory/" \
            "$destination_dir/$directory/" || return 1
    done
}

sync_backend() {
    local source_dir="$1"
    local destination_dir="$2"

    shift 2

    local managed_files=(
        alembic.ini
        requirements.txt
        requirements.lock.txt
        pyproject.toml
        app.py
        wsgi.py
        passenger_wsgi.py
    )

    local source_files=()
    local file

    # Validate all standalone files before synchronization.
    for file in "${managed_files[@]}"; do
        if [[ ! -f "$source_dir/$file" ]]; then
            echo "Missing source file: $file" >&2
            return 1
        fi

        source_files+=("$source_dir/$file")
    done

    # Synchronize managed directories, including deletions.
    sync_backend_directories \
        "$source_dir" \
        "$destination_dir" \
        "$@" || return 1

    # Synchronize standalone files without deletions.
    echo "Synchronizing standalone backend files..."

    rsync -rvc \
        --itemize-changes \
        "$@" \
        "${source_files[@]}" \
        "$destination_dir/" || return 1
}
