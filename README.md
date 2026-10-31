# ResearchAgents

A unified framework for domain-specific research agents.

Each agent lives in `agents/<name>/`; Docker, Codex launch, authentication, API profiles, and accounting are handled by the shared runtime.

## Private state and Codex accounts

Private credentials and accounting state are kept outside the Git repository in
`~/ResearchAgents-private` by default.

On a new machine, initialise the private directory with:

```bash
./runtime/init-private.sh
```

API profiles can still be created with:

```bash
./runtime/init-private.sh PROFILE
```

ChatGPT/Codex logins are saved once globally and can then be reused by every agent:

```bash
./runtime/run-agent.sh --save-account cern
./runtime/run-agent.sh --save-account personal
```

Use a saved account without changing the agent's session/history:

```bash
./runtime/run-agent.sh six-partons --account cern --gpu --resume
./runtime/run-agent.sh six-partons --account personal --gpu --resume
```

Saved credentials live under `~/ResearchAgents-private/codex-accounts/<name>/`
and must never be committed to Git. Only the selected account is exposed to a
run using `--account NAME`.

Do not run two `--account` sessions for the same agent simultaneously; they
share that agent's Codex session state.

## Run

```bash
./runtime/run-agent.sh minimal
./runtime/run-agent.sh lean
./runtime/run-agent.sh amplitudes
```

Useful options: `--account NAME`, `--save-account NAME`, `--resume`, `--api`,
`--api-profile NAME`, `--build-only`, `--setup`, `--shell`, `--gpu`.

API keys and accounting state live outside the repository under `~/ResearchAgents-private/api/<profile>/`. The default profile is set in `~/ResearchAgents-private/config.env`.

Scientific source repositories default to `~/Programs`.

## Agents

- `minimal` — minimal reference agent and template.
- `lean` — Lean 4 formalisation.
- `amplitudes` — scattering-amplitude and scientific-computing research.

## Adding an agent

Copy `agents/minimal`, rename it, and edit `scratch/AGENTS.md`,
`.codex/config.toml`, `env.sh`, and `image-setup.sh`. Repository-local Codex
skills belong under `scratch/.agents/skills/`. Add `compose.yaml` or `setup.sh`
only if needed.

No changes to the shared runtime are normally required.

## GPU containers and suspend/resume

On Linux systems using Docker with cgroup v2, long-lived NVIDIA GPU containers may lose GPU access after suspend/resume and fail with:

```text
Failed to initialize NVML: Unknown Error
```

This was observed with Docker using the `systemd` cgroup driver. Switching Docker to `cgroupfs` fixed the issue: the same running ResearchAgents container retained GPU access across a laptop suspend/resume cycle.

`/etc/docker/daemon.json`:

```json
{
    "exec-opts": ["native.cgroupdriver=cgroupfs"],
    "runtimes": {
        "nvidia": {
            "args": [],
            "path": "nvidia-container-runtime"
        }
    }
}
```

After changing the file:

```bash
sudo dockerd --validate --config-file=/etc/docker/daemon.json
sudo systemctl restart docker
docker info | grep -E 'Cgroup Driver|Cgroup Version'
```

Expected:

```text
Cgroup Driver: cgroupfs
Cgroup Version: 2
```

GPU Compose files continue to use:

```yaml
gpus: all
```