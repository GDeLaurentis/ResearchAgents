#!/usr/bin/env bash
set -e

# Projects select their own Lean version through lean-toolchain.
curl https://elan.lean-lang.org/elan-init.sh -sSf \
    | sh -s -- -y --default-toolchain none
