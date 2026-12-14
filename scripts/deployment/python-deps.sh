#!/usr/bin/env bash
#
# Helpers that keep the server virtualenv in sync with a requirements.lock.txt.
# Sourced by deploy.sh and rollback.sh. Expects PYTHON and DEPLOY_DIR
# (set by load_environment in environment.sh).

# deps_diff LOCK_FILE
# Prints a diff between the lock file and the installed packages.
# Returns 0 if they match exactly, 1 if they differ.
deps_diff() {
    local lock="$1" work rc=0

    work=$(mktemp -d "$DEPLOY_DIR/deps-check-XXXXXX") || return 2

    "$PYTHON" -m pip freeze --exclude pip --exclude setuptools --exclude wheel \
        | LC_ALL=C sort -f > "$work/installed.txt"
    LC_ALL=C sort -f "$lock" > "$work/expected.txt"

    if ! diff -q "$work/expected.txt" "$work/installed.txt" > /dev/null; then
        echo "(- = required by lock file, + = currently installed)"
        diff -u "$work/expected.txt" "$work/installed.txt" || true
        rc=1
    fi

    rm -rf -- "$work"
    return "$rc"
}

# deps_download WHEELHOUSE LOCK_FILE
# Downloads every pinned package as a wheel for this server's Python.
# Nothing is installed; a failure here leaves the virtualenv untouched.
deps_download() {
    local wheelhouse="$1" lock="$2"

    rm -rf -- "$wheelhouse"
    mkdir -p "$wheelhouse"

    "$PYTHON" -m pip download \
        --disable-pip-version-check \
        --quiet \
        --only-binary=:all: \
        --no-deps \
        --dest "$wheelhouse" \
        -r "$lock"
}

# deps_install WHEELHOUSE LOCK_FILE
# Installs exactly the pinned versions from the downloaded wheels (offline),
# removes packages that are not in the lock file, then runs pip check.
deps_install() {
    local wheelhouse="$1" lock="$2"

    "$PYTHON" -m pip install \
        --disable-pip-version-check \
        --quiet \
        --no-index \
        --find-links="$wheelhouse" \
        --no-deps \
        -r "$lock" || return 1

    "$PYTHON" - "$lock" <<'PYTHON_SCRIPT' || return 1
import re
import subprocess
import sys
from importlib.metadata import distributions

def norm(name):
    return re.sub(r"[-_.]+", "-", name).lower()

with open(sys.argv[1]) as lock_file:
    locked = {
        norm(line.split("==", 1)[0])
        for line in lock_file
        if "==" in line and not line.lstrip().startswith("#")
    }

installed = {
    norm(dist.metadata["Name"])
    for dist in distributions()
    if dist.metadata["Name"]
}

extra = sorted(installed - locked - {"pip", "setuptools", "wheel"})

if extra:
    print("Removing packages not in lock file:", ", ".join(extra))
    subprocess.check_call(
        [sys.executable, "-m", "pip", "uninstall", "--yes", "--quiet", *extra]
    )
PYTHON_SCRIPT

    "$PYTHON" -m pip check
}
