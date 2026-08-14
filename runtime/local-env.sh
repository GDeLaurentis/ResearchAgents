#!/usr/bin/env bash
set -e

umask 0002

if [ ! -f /workspace/agent/env.sh ]; then
    echo "Agent environment file not found: /workspace/agent/env.sh" >&2
    exit 1
fi

source /workspace/agent/env.sh

exec "$@"
