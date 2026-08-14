# ResearchAgents

A unified framework for domain-specific research agents.

Each agent lives in `agents/<name>/`; Docker, Codex launch, authentication, API profiles, and accounting are handled by the shared runtime.

## Run

```bash
./runtime/run-agent.sh minimal
./runtime/run-agent.sh lean
./runtime/run-agent.sh amplitudes
```

Useful options: `--api`, `--api-profile NAME`, `--build-only`, `--setup`, `--shell`, `--gpu`.

API keys and accounting state live outside the repository under `~/ResearchAgents-private/api/<profile>/`. The default profile is set in `~/ResearchAgents-private/config.env`.

Scientific source repositories default to `~/Programs`.

## Agents

- `minimal` — minimal reference agent and template.
- `lean` — Lean 4 formalisation.
- `amplitudes` — scattering-amplitude and scientific-computing research.

## Adding an agent

Copy `agents/minimal`, rename it, and edit `AGENTS.md`, `.codex/config.toml`, `env.sh`, and `image-setup.sh`. Add `compose.yaml` or `setup.sh` only if needed.

No changes to the shared runtime are normally required.
