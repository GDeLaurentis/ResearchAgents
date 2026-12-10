# Minimal Agent

Minimal reference agent using the shared runtime.

```bash
../../runtime/run-agent.sh minimal --build-only
../../runtime/run-agent.sh minimal
../../runtime/run-agent.sh minimal --setup
../../runtime/run-agent.sh minimal --gpu
```

Use this directory as the starting point for new agents.

Agent instructions live in `scratch/AGENTS.md`. Reusable Codex skills
live in `scratch/.agents/skills/<name>/SKILL.md`; see the included
`example-review` skill.

The optional `setup.sh` demonstrates persistent Python dependency
installation, while `compose.yaml` and `compose.gpu.yaml` demonstrate
per-agent Docker configuration and GPU support.