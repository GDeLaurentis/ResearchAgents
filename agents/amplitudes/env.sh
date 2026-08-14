#!/usr/bin/env bash

export PYTHONPYCACHEPREFIX=/workspace/agent/scratch/.pycache

export PYTHONPATH="/repos/antares:/repos/antares-results:/repos/lips:/repos/syngular:/repos/pyadic:/repos/pycoretools:/repos/linac:/repos/py-pentagon-functions:/opt/python-packages:${PYTHONPATH:-}"
