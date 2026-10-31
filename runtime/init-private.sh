#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -gt 1 ]; then
    echo "Usage: $0 [API_PROFILE]" >&2
    exit 1
fi

PROFILE="${1:-}"
PRIVATE_ROOT="${RESEARCH_AGENTS_PRIVATE_ROOT:-$HOME/ResearchAgents-private}"
CODEX_ACCOUNTS_DIR="$PRIVATE_ROOT/codex-accounts"

umask 0077

mkdir -p "$PRIVATE_ROOT" "$CODEX_ACCOUNTS_DIR"
chmod 700 "$PRIVATE_ROOT" "$CODEX_ACCOUNTS_DIR"

if [ -z "$PROFILE" ]; then
    echo "Initialized private ResearchAgents state:"
    echo "  $PRIVATE_ROOT"
    echo
    echo "Saved Codex accounts will live in:"
    echo "  $CODEX_ACCOUNTS_DIR"
    exit 0
fi

PROFILE_DIR="$PRIVATE_ROOT/api/$PROFILE"

mkdir -p "$PROFILE_DIR/dumps"

if [ ! -f "$PRIVATE_ROOT/config.env" ]; then
    printf 'DEFAULT_API_PROFILE=%s\n' "$PROFILE" > "$PRIVATE_ROOT/config.env"
fi

if [ ! -f "$PROFILE_DIR/OPENAI_API_KEY" ]; then
    touch "$PROFILE_DIR/OPENAI_API_KEY"
fi

chmod 700 \
    "$PRIVATE_ROOT/api" \
    "$PROFILE_DIR" \
    "$PROFILE_DIR/dumps"

chmod 600 \
    "$PRIVATE_ROOT/config.env" \
    "$PROFILE_DIR/OPENAI_API_KEY"

echo "Created private API profile: $PROFILE_DIR"
echo
echo "Add your API key to:"
echo "  $PROFILE_DIR/OPENAI_API_KEY"
echo
echo "ledger.json will be created automatically on the first accounted API run."
