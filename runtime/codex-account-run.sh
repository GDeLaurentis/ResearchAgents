#!/usr/bin/env bash
set -euo pipefail

CODEX_HOME="${CODEX_HOME:-/root/.codex}"
ACCOUNT_DIR="/codex-account"
BACKUP_DIR="$CODEX_HOME/.researchagents-auth-backup"
SWITCH_LOCK="$CODEX_HOME/.researchagents-account-switch.lock"

if [ ! -s "$ACCOUNT_DIR/auth.json" ]; then
    echo "Selected Codex account is missing /codex-account/auth.json" >&2
    exit 2
fi

mkdir -p "$CODEX_HOME"
touch "$ACCOUNT_DIR/auth.lock"
chmod 600 "$ACCOUNT_DIR/auth.json" "$ACCOUNT_DIR/auth.lock"

exec 9>"$SWITCH_LOCK"
if ! flock -n 9; then
    echo "Another --account Codex run is already using this agent's Codex state." >&2
    exit 2
fi

restore_previous_auth() {
    rm -f "$CODEX_HOME/auth.json" "$CODEX_HOME/auth.lock"

    if [ -e "$BACKUP_DIR/auth.json" ] || [ -L "$BACKUP_DIR/auth.json" ]; then
        mv "$BACKUP_DIR/auth.json" "$CODEX_HOME/auth.json"
    fi

    if [ -e "$BACKUP_DIR/auth.lock" ] || [ -L "$BACKUP_DIR/auth.lock" ]; then
        mv "$BACKUP_DIR/auth.lock" "$CODEX_HOME/auth.lock"
    fi

    rmdir "$BACKUP_DIR" 2>/dev/null || true
}

# Recover cleanly if a previous account-switched container was killed before
# its EXIT trap could restore the agent's normal auth files.
if [ -d "$BACKUP_DIR" ]; then
    restore_previous_auth
fi

mkdir "$BACKUP_DIR"

if [ -e "$CODEX_HOME/auth.json" ] || [ -L "$CODEX_HOME/auth.json" ]; then
    mv "$CODEX_HOME/auth.json" "$BACKUP_DIR/auth.json"
fi

if [ -e "$CODEX_HOME/auth.lock" ] || [ -L "$CODEX_HOME/auth.lock" ]; then
    mv "$CODEX_HOME/auth.lock" "$BACKUP_DIR/auth.lock"
fi

ln -s "$ACCOUNT_DIR/auth.json" "$CODEX_HOME/auth.json"
ln -s "$ACCOUNT_DIR/auth.lock" "$CODEX_HOME/auth.lock"

cleanup() {
    restore_previous_auth
}
trap cleanup EXIT

"$@"
