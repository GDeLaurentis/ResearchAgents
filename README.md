# ResearchAgents

A Docker-based framework for running persistent, domain-specific coding and research agents with a shared runtime and separate per-agent workspaces.

The framework provides containerised Codex/Claude environments, reusable Codex account authentication, API profiles, persistent session state, optional NVIDIA GPU support, and accounting. Each agent has its own configuration, instructions, and writable scratch directory.

## Requirements

- Docker with the Compose plugin.
- For GPU agents: a working NVIDIA driver and NVIDIA Container Toolkit on the host.

## Quick start

Initialise the local private-state directory, then launch the included example agent:

```bash
./runtime/init-private.sh
./runtime/run-agent.sh minimal
```

Resume the agent's last Codex session:

```bash
./runtime/run-agent.sh minimal --resume
```

Other useful commands:

```bash
./runtime/run-agent.sh minimal --shell             # Interactive container shell
./runtime/run-agent.sh minimal --build-only        # Build the agent image
./runtime/run-agent.sh minimal --setup             # Run agent-specific dependency setup
./runtime/run-agent.sh minimal --gpu                # Use the optional GPU overlay
```

The launcher combines the shared runtime Compose configuration with the selected agent's `compose.yaml` and, when `--gpu` is specified, `compose.gpu.yaml`.

## Agent layout

Only `agents/minimal/` is tracked as a public example. Other directories under `agents/` can be created locally without being committed to this repository.

```text
agents/minimal/
├── .codex/config.toml              # Codex model and settings
├── compose.yaml                    # Agent-specific Compose overrides
├── compose.gpu.yaml                # Optional NVIDIA GPU overlay
├── env.sh                          # Environment customisation
├── image-setup.sh                  # Packages installed while building the image
└── scratch/                        # Writable workspace
    ├── AGENTS.md                   # Agent instructions (discovered here)
    ├── .agents/skills/
    │   └── example-review/SKILL.md # Example local Codex skill
    ├── examples/                   # Curated examples
    ├── sources/                    # Reference material
    ├── work/                       # Working files and calculations
    ├── learning/                   # Reusable findings
    └── development-proposals/      # Suggested improvements
```

To make another agent, copy `agents/minimal/` to a new directory and customise its `scratch/AGENTS.md`, `.codex/config.toml`, and any needed environment or Compose files. Local Codex skills belong under `scratch/.agents/skills/<skill-name>/SKILL.md`.

The agent directory is mounted read-only at `/workspace`, while its `scratch/` directory is mounted writable at `/workspace/scratch`. Additional host repositories or datasets can be mounted read-only through the agent's Compose configuration (see the comments in `agents/minimal/compose.yaml`).

Use `image-setup.sh` for system packages installed into the Docker image. An optional `setup.sh` can install dependencies into an agent-specific persistent volume; run it with `--setup`. No changes to the shared runtime are normally necessary.

**Git tracking:** the provided `.gitignore` excludes private agents and generated scratch data. For `minimal`, it retains `scratch/AGENTS.md`, skill definitions, curated examples, and `.gitkeep` placeholders. Review any new files before forcing them into Git.

## Private state and Codex accounts

Private credentials and accounting state are stored outside this repository, in `~/ResearchAgents-private` by default:

```bash
./runtime/init-private.sh
```

Save ChatGPT/Codex logins once, using names of your choice:

```bash
./runtime/run-agent.sh --save-account work
./runtime/run-agent.sh --save-account personal
```

Choose an account when launching or resuming an agent:

```bash
./runtime/run-agent.sh minimal --account work --resume
./runtime/run-agent.sh minimal --account personal --resume
```

The selected account does not change the agent's existing session history. Saved credentials live under `~/ResearchAgents-private/codex-accounts/<name>/`; they must not be committed to Git. Only the selected account is exposed to an account-selected run.

Do not run two `--account` sessions for the **same agent** simultaneously: they share that agent's Codex session state.

## API profiles and accounting

Create an API profile with:

```bash
./runtime/init-private.sh PROFILE
```

API credentials and accounting state live under `~/ResearchAgents-private/api/<profile>/`. The default API profile is configured in `~/ResearchAgents-private/config.env`.

Useful launcher options include `--api`, `--api-profile NAME`, `--account NAME`, `--resume`, `--build-only`, `--setup`, `--shell`, and `--gpu`.

## NVIDIA GPU suspend/resume troubleshooting

On one Linux host using Docker with cgroup v2, a long-lived NVIDIA GPU container lost GPU access after laptop suspend/resume, reporting:

```text
Failed to initialize NVML: Unknown Error
```

On that host, switching Docker from the `systemd` cgroup driver to `cgroupfs` resolved the issue without changing the NVIDIA driver. This is a host-specific workaround, **not a required installation step**. Changing the Docker daemon configuration affects all local containers; assess the implications for your system first.

For reference, the working `/etc/docker/daemon.json` included:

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

After safely stopping active containers and changing the daemon configuration:

```bash
sudo dockerd --validate --config-file=/etc/docker/daemon.json
sudo systemctl restart docker
docker info | grep -E 'Cgroup Driver|Cgroup Version'
```

The GPU Compose overlay continues to use `gpus: all`.

## Security

ResearchAgents is designed for autonomous agents running inside Docker containers.

Codex and Claude are launched with their internal approval prompts and
sandbox restrictions disabled. Security therefore relies primarily on
Docker isolation, filesystem permissions, and carefully scoped mounts.

In particular:

- Mount host repositories read-only unless write access is explicitly required.
- Do not mount sensitive host directories or the Docker socket.
- Keep credentials outside the Git repository.
- Review agent-generated changes before applying them to important projects.

Docker containers are not a complete security boundary against malicious code.
Use this framework only with an appropriate level of trust in the agents
and their environment.

## Licence

Copyright (C) 2026 Giuseppe De Laurentis.

ResearchAgents is licensed under the GNU General Public License v3.0
or (at your option) any later version. See [LICENSE](LICENSE).