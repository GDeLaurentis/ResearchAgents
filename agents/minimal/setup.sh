#!/usr/bin/env bash
set -euo pipefail

# Install agent-specific Python dependencies into the persistent
# package volume, rather than the ephemeral Docker container.
python3 -m pip install --upgrade --target /opt/python-packages \
    requests
