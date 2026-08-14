#!/usr/bin/env bash
set -e

umask 0002

if [ ! -f /workspace/env.sh ]; then
    echo "Agent environment file not found: /workspace/env.sh" >&2
    exit 1
fi

source /workspace/env.sh

exec "$@"
