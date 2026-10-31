#!/usr/bin/env bash
set -euo pipefail

PRIVATE_ROOT="${RESEARCH_AGENTS_PRIVATE_ROOT:-$HOME/ResearchAgents-private}"

for d in "$PRIVATE_ROOT"/codex-accounts/*; do
    [ -d "$d" ] || continue

    echo "== $(basename "$d") =="

    python3 - "$d/auth.json" <<'PY'
import base64
import json
import sys

with open(sys.argv[1]) as f:
    auth = json.load(f)

token = auth["tokens"]["id_token"]
payload = token.split(".")[1]
payload += "=" * (-len(payload) % 4)
claims = json.loads(base64.urlsafe_b64decode(payload))

print("email:", claims.get("email"))
PY
done
