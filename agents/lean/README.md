# Lean Agent

Research agent for Lean 4 formalisation.

```bash
../../runtime/run-agent.sh lean --build-only
../../runtime/run-agent.sh lean
../../runtime/run-agent.sh lean --api
../../runtime/run-agent.sh lean --shell
```

Lean is managed by Elan; individual projects select their toolchain through `lean-toolchain`. Elan state persists across containers.

Detailed agent instructions are in `AGENTS.md`.
