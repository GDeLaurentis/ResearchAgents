# Amplitudes Agent

Research agent for scattering amplitudes and scientific computing.

```bash
../../runtime/run-agent.sh amplitudes --build-only
../../runtime/run-agent.sh amplitudes --setup
../../runtime/run-agent.sh amplitudes
../../runtime/run-agent.sh amplitudes --api
../../runtime/run-agent.sh amplitudes --shell
```

Development repositories are mounted read-only from `${PROGRAMS_ROOT:-~/Programs}`. `--setup` installs their Python dependencies into a persistent package volume.

Detailed agent instructions are in `AGENTS.md`.
