#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 1 ]; then
    echo "Usage: $0 PROFILE" >&2
    exit 1
fi

PROFILE="$1"
PRIVATE_ROOT="${RESEARCH_AGENTS_PRIVATE_ROOT:-$HOME/ResearchAgents-private}"
PROFILE_DIR="$PRIVATE_ROOT/api/$PROFILE"

umask 0077

mkdir -p "$PROFILE_DIR/dumps"

if [ ! -f "$PRIVATE_ROOT/config.env" ]; then
    printf 'DEFAULT_API_PROFILE=%s\n' "$PROFILE" > "$PRIVATE_ROOT/config.env"
fi

if [ ! -f "$PROFILE_DIR/OPENAI_API_KEY" ]; then
    touch "$PROFILE_DIR/OPENAI_API_KEY"
fi

chmod 700 \
    "$PRIVATE_ROOT" \
    "$PRIVATE_ROOT/api" \
    "$PROFILE_DIR" \
    "$PROFILE_DIR/dumps"

chmod 600 \
    "$PRIVATE_ROOT/config.env" \
    "$PROFILE_DIR/OPENAI_API_KEY"

echo "Created private profile: $PROFILE_DIR"
echo
echo "Add your API key to:"
echo "  $PROFILE_DIR/OPENAI_API_KEY"
echo
echo "ledger.json will be created automatically on the first accounted API run."
