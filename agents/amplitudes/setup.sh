#!/usr/bin/env bash
set -e

tmpdir="$(mktemp -d)"
trap 'rm -rf "$tmpdir"' EXIT

for repo in \
    pycoretools \
    pyadic \
    syngular \
    lips \
    py-pentagon-functions \
    linac \
    antares \
    antares-results
do
    cp -a "/repos/$repo" "$tmpdir/$repo"
done

python3 -m pip install \
    --upgrade \
    --target /opt/python-packages \
    "$tmpdir/pycoretools" \
    "$tmpdir/pyadic" \
    "$tmpdir/syngular" \
    "$tmpdir/lips" \
    "$tmpdir/py-pentagon-functions" \
    "$tmpdir/linac" \
    "$tmpdir/antares" \
    "$tmpdir/antares-results"
