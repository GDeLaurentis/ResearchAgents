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

if command -v nvcc >/dev/null 2>&1; then
    LINAC_PACKAGE="$tmpdir/linac[full]"
else
    LINAC_PACKAGE="$tmpdir/linac"
fi

python3 -m pip install --upgrade --target /opt/python-packages \
    "$tmpdir/pycoretools" \
    "$tmpdir/pyadic" \
    "$tmpdir/syngular" \
    "$tmpdir/lips" \
    "$tmpdir/py-pentagon-functions" \
    "$LINAC_PACKAGE" \
    "$tmpdir/antares" \
    "$tmpdir/antares-results"
