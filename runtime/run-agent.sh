#!/usr/bin/env bash
set -euo pipefail

usage() {
    cat <<'USAGE'
Usage:
  ./runtime/run-agent.sh --save-account NAME
  ./runtime/run-agent.sh <agent> [options] [backend arguments...]

Options:
  --api                 Use the default API profile.
  --api-profile NAME    Use API profile NAME (implies --api).
  --account NAME        Use saved ChatGPT/Codex account NAME.
  --save-account NAME   Sign in once and save ChatGPT/Codex account NAME.
  --claude              Use Claude Code instead of Codex.
  --resume              Resume the most recent Codex session.
  --gpu                 Add the agent's compose.gpu.yaml configuration.
  --build               Rebuild the image before starting.
  --build-only          Build the image and exit.
  --setup               Run the agent's optional setup.sh and exit.
  --shell               Open a shell in the agent environment.
  --config              Print the resolved Docker Compose configuration and exit.
  -h, --help            Show this help.

Examples:
  ./runtime/run-agent.sh lean
  ./runtime/run-agent.sh lean --api
  ./runtime/run-agent.sh lean --api-profile CERN
  ./runtime/run-agent.sh amplitudes --api
  ./runtime/run-agent.sh amplitudes --api-profile personal
  ./runtime/run-agent.sh amplitudes --api --gpu
  ./runtime/run-agent.sh regular-functions --claude
  ./runtime/run-agent.sh hepstack --resume
  ./runtime/run-agent.sh --save-account personal
  ./runtime/run-agent.sh six-partons --account cern --gpu --resume
USAGE
}

# Saving a ChatGPT/Codex account is global rather than agent-specific.
# Internally, use the lightweight "minimal" agent image only as a container
# in which to execute `codex login`; the saved credential lives outside all
# agent state under ResearchAgents-private.
if [[ "${1:-}" == "--save-account" || "${1:-}" == --save-account=* ]]; then
    LOGIN_AGENT="${RESEARCH_AGENTS_LOGIN_AGENT:-minimal}"

    if [ ! -d "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)/agents/$LOGIN_AGENT" ]; then
        echo "Login helper agent does not exist: $LOGIN_AGENT" >&2
        echo "Set RESEARCH_AGENTS_LOGIN_AGENT to an existing agent if needed." >&2
        exit 2
    fi

    exec "$0" "$LOGIN_AGENT" "$@"
fi

if (($# == 0)); then
    usage
    exit 2
fi

if [[ "$1" == "-h" || "$1" == "--help" ]]; then
    usage
    exit 0
fi

AGENT="$1"
shift

if [[ ! "$AGENT" =~ ^[a-z0-9][a-z0-9._-]*$ ]]; then
    echo "Invalid agent name: $AGENT" >&2
    echo "Agent directory names must use lowercase letters, digits, '.', '_' or '-'." >&2
    exit 2
fi

USE_API=0
USE_CLAUDE=0
USE_GPU=0
DO_BUILD=0
BUILD_ONLY=0
RUN_SETUP=0
OPEN_SHELL=0
SHOW_CONFIG=0
RESUME_LAST=0
CLI_API_PROFILE=""
CLI_CODEX_ACCOUNT=""
SAVE_CODEX_ACCOUNT=""
BACKEND_ARGS=()

while (($#)); do
    case "$1" in
	--claude)
            USE_CLAUDE=1
            ;;

        --api)
            USE_API=1
            ;;

        --api-profile)
            if (($# < 2)); then
                echo "--api-profile requires a profile name." >&2
                exit 2
            fi
            CLI_API_PROFILE="$2"
            USE_API=1
            shift
            ;;

        --api-profile=*)
            CLI_API_PROFILE="${1#*=}"
            if [ -z "$CLI_API_PROFILE" ]; then
                echo "--api-profile requires a profile name." >&2
                exit 2
            fi
            USE_API=1
            ;;

        --account)
            if (($# < 2)); then
                echo "--account requires an account name." >&2
                exit 2
            fi
            CLI_CODEX_ACCOUNT="$2"
            shift
            ;;

        --account=*)
            CLI_CODEX_ACCOUNT="${1#*=}"
            if [ -z "$CLI_CODEX_ACCOUNT" ]; then
                echo "--account requires an account name." >&2
                exit 2
            fi
            ;;

        --save-account)
            if (($# < 2)); then
                echo "--save-account requires an account name." >&2
                exit 2
            fi
            SAVE_CODEX_ACCOUNT="$2"
            shift
            ;;

        --save-account=*)
            SAVE_CODEX_ACCOUNT="${1#*=}"
            if [ -z "$SAVE_CODEX_ACCOUNT" ]; then
                echo "--save-account requires an account name." >&2
                exit 2
            fi
            ;;

        --gpu)
            USE_GPU=1
            ;;

        --resume)
            RESUME_LAST=1
            ;;

        --build)
            DO_BUILD=1
            ;;

        --build-only)
            BUILD_ONLY=1
            ;;

        --setup)
            RUN_SETUP=1
            ;;

        --shell)
            OPEN_SHELL=1
            ;;

        --config)
            SHOW_CONFIG=1
            ;;

        -h|--help)
            usage
            exit 0
            ;;

        --)
            shift
            BACKEND_ARGS+=("$@")
            break
            ;;

        *)
            BACKEND_ARGS+=("$1")
            ;;
    esac

    shift
done

if ((USE_CLAUDE && USE_API)); then
    echo "--claude cannot be combined with --api or --api-profile." >&2
    exit 2
fi

if ((USE_CLAUDE && RESUME_LAST)); then
    echo "--resume is only supported for Codex." >&2
    exit 2
fi

if [ -n "$CLI_CODEX_ACCOUNT" ] && ((USE_CLAUDE || USE_API)); then
    echo "--account is only supported for ChatGPT-authenticated Codex." >&2
    exit 2
fi

if [ -n "$CLI_CODEX_ACCOUNT" ] && ((RUN_SETUP || OPEN_SHELL || BUILD_ONLY || SHOW_CONFIG)); then
    echo "--account is only meaningful when launching Codex." >&2
    exit 2
fi

if [ -n "$SAVE_CODEX_ACCOUNT" ]; then
    if [ -n "$CLI_CODEX_ACCOUNT" ]; then
        echo "--save-account cannot be combined with --account." >&2
        exit 2
    fi

    if ((USE_CLAUDE || USE_API || USE_GPU || RESUME_LAST || DO_BUILD || RUN_SETUP || OPEN_SHELL || BUILD_ONLY || SHOW_CONFIG)); then
        echo "--save-account must be used as a standalone Codex login operation." >&2
        exit 2
    fi
fi

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd -P)"
AGENT_DIR="$REPO_ROOT/agents/$AGENT"

if [ ! -d "$AGENT_DIR" ]; then
    echo "Unknown agent: $AGENT" >&2
    echo >&2
    echo "Available agents:" >&2
    find "$REPO_ROOT/agents" -mindepth 1 -maxdepth 1 -type d \
        -printf '  %f\n' | sort >&2
    exit 2
fi

if [[ ! -f "$AGENT_DIR/scratch/AGENTS.md" ]]; then
    echo "Agent '$AGENT' is missing: scratch/AGENTS.md" >&2
    exit 1
fi

for required in env.sh image-setup.sh; do
    if [ ! -f "$AGENT_DIR/$required" ]; then
        echo "Agent '$AGENT' is missing: $required" >&2
        exit 1
    fi
done

AGENT_CODEX_ARGS=()

if ((!USE_CLAUDE)); then
    AGENT_CODEX_CONFIG="$AGENT_DIR/.codex/config.toml"

    if [ ! -f "$AGENT_CODEX_CONFIG" ]; then
        echo "Agent '$AGENT' is missing: .codex/config.toml" >&2
        exit 1
    fi

    # Agent model defaults live beside the agent in version control. Inject them
    # as Codex CLI overrides so they apply independently of project trust.
    read_toml_string() {
        local key="$1"
        local file="$2"
        local value

        value="$(
            sed -nE \
                "s/^[[:space:]]*${key}[[:space:]]*=[[:space:]]*\"([^\"]+)\"[[:space:]]*(#.*)?$/\1/p" \
                "$file" |
            head -n 1
        )"

        if [ -z "$value" ] || [[ ! "$value" =~ ^[A-Za-z0-9._-]+$ ]]; then
            echo "Invalid or missing '$key' in agent Codex config: $file" >&2
            exit 1
        fi

        printf '%s\n' "$value"
    }

    CODEX_MODEL="$(read_toml_string model "$AGENT_CODEX_CONFIG")"
    CODEX_REASONING_EFFORT="$(
        read_toml_string model_reasoning_effort "$AGENT_CODEX_CONFIG"
    )"

    AGENT_CODEX_ARGS=(
        -c "model=\"$CODEX_MODEL\""
        -c "model_reasoning_effort=\"$CODEX_REASONING_EFFORT\""
    )

    if [ -n "$CLI_CODEX_ACCOUNT" ]; then
        AGENT_CODEX_ARGS+=(-c 'cli_auth_credentials_store="file"')
    fi
fi

PRIVATE_ROOT="${RESEARCH_AGENTS_PRIVATE_ROOT:-$HOME/ResearchAgents-private}"
PROGRAMS_ROOT="${PROGRAMS_ROOT:-$HOME/Programs}"
PRIVATE_CONFIG="$PRIVATE_ROOT/config.env"
CODEX_ACCOUNTS_DIR="$PRIVATE_ROOT/codex-accounts"

validate_private_name() {
    local kind="$1"
    local value="$2"

    if [ -n "$value" ] &&
       [[ ! "$value" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]]; then
        echo "Invalid $kind name: $value" >&2
        exit 2
    fi
}

validate_private_name "Codex account" "$CLI_CODEX_ACCOUNT"
validate_private_name "Codex account" "$SAVE_CODEX_ACCOUNT"

# Capture the environment override before loading the private default.
ENV_API_PROFILE="${RESEARCH_AGENTS_API_PROFILE:-}"
DEFAULT_API_PROFILE=""

if [ -f "$PRIVATE_CONFIG" ]; then
    source "$PRIVATE_CONFIG"
fi

if [ -n "$CLI_API_PROFILE" ]; then
    API_PROFILE="$CLI_API_PROFILE"
elif [ -n "$ENV_API_PROFILE" ]; then
    API_PROFILE="$ENV_API_PROFILE"
else
    API_PROFILE="${DEFAULT_API_PROFILE:-}"
fi

validate_private_name "API profile" "$API_PROFILE"

CODEX_ACCOUNT_DIR=""
CODEX_RUN_ARGS=()
CODEX_COMMAND=(codex)

if [ -n "$CLI_CODEX_ACCOUNT" ]; then
    CODEX_ACCOUNT_DIR="$CODEX_ACCOUNTS_DIR/$CLI_CODEX_ACCOUNT"

    if [ ! -s "$CODEX_ACCOUNT_DIR/auth.json" ]; then
        echo "Saved Codex account does not exist or is empty:" >&2
        echo "  $CODEX_ACCOUNT_DIR/auth.json" >&2
        echo >&2
        echo "Create it once with:" >&2
        echo "  ./runtime/run-agent.sh --save-account $CLI_CODEX_ACCOUNT" >&2
        exit 2
    fi

    CODEX_RUN_ARGS=(
        -v "$CODEX_ACCOUNT_DIR:/codex-account:rw"
        -v "$REPO_ROOT/runtime/codex-account-run.sh:/runtime/codex-account-run.sh:ro"
    )
    CODEX_COMMAND=(/runtime/codex-account-run.sh codex)
fi

mkdir -p \
    "$AGENT_DIR/scratch/work" \
    "$AGENT_DIR/scratch/sources" \
    "$AGENT_DIR/scratch/learning" \
    "$AGENT_DIR/scratch/development-proposals"

REPORT="$REPO_ROOT/accounting/report.py"
LEDGER="$REPO_ROOT/accounting/ledger.py"

# Harmless placeholders for non-API Compose operations. They ensure that
# Plus users do not need to configure an API account at all.
API_KEY_FILE="/dev/null"
API_DUMP_DIR="$PRIVATE_ROOT/.unused-api-dumps/$AGENT"
LEDGER_PATH=""

if ((USE_API)); then
    if [ -z "$API_PROFILE" ]; then
        echo "No API profile selected." >&2
        echo >&2
        echo "Either use:" >&2
        echo "  --api-profile NAME" >&2
        echo "or set DEFAULT_API_PROFILE in:" >&2
        echo "  $PRIVATE_CONFIG" >&2
        exit 2
    fi

    API_PROFILE_ROOT="$PRIVATE_ROOT/api/$API_PROFILE"
    API_KEY_FILE="$API_PROFILE_ROOT/OPENAI_API_KEY"
    API_DUMP_DIR="$API_PROFILE_ROOT/dumps/$AGENT"
    LEDGER_PATH="$API_PROFILE_ROOT/ledger.json"

    if [ ! -d "$API_PROFILE_ROOT" ]; then
        echo "API profile does not exist: $API_PROFILE" >&2
        exit 2
    fi
fi

export RESEARCH_AGENT="$AGENT"
export REPO_ROOT
export PRIVATE_ROOT
export PROGRAMS_ROOT
export API_KEY_FILE
export API_DUMP_DIR

# Use the user's normal primary group even if this shell was entered
# through `newgrp docker`.
export HOST_GID
HOST_GID="$(id -g "$USER")"
export HOST_UID
HOST_UID="$(id -u "$USER")"

if ((USE_API)); then
    # API profiles get distinct Compose projects, and therefore distinct
    # Codex API state and proxy containers.
    PROFILE_SLUG="$(
        printf '%s' "$API_PROFILE" |
        tr '[:upper:]' '[:lower:]' |
        sed 's/[^a-z0-9_-]/-/g'
    )"
    PROJECT_NAME="research-agents-$AGENT-api-$PROFILE_SLUG"
else
    PROJECT_NAME="research-agents-$AGENT"
fi

COMPOSE=(
    docker compose
    -p "$PROJECT_NAME"
    -f "$REPO_ROOT/runtime/compose.yaml"
)

if [ -f "$AGENT_DIR/compose.yaml" ]; then
    COMPOSE+=(-f "$AGENT_DIR/compose.yaml")
fi

if ((USE_GPU)); then
    GPU_COMPOSE="$AGENT_DIR/compose.gpu.yaml"

    if [ ! -f "$GPU_COMPOSE" ]; then
        echo "Agent '$AGENT' does not currently provide GPU configuration." >&2
        exit 2
    fi

    COMPOSE+=(-f "$GPU_COMPOSE")
fi

if ((SHOW_CONFIG)); then
    "${COMPOSE[@]}" config
    exit 0
fi

LOCAL_SERVICE="codex"
if ((USE_CLAUDE)); then
    LOCAL_SERVICE="claude"
fi

if ((DO_BUILD || BUILD_ONLY)); then
    # All backend services for an agent use the same image.
    "${COMPOSE[@]}" build "$LOCAL_SERVICE"
fi

if ((BUILD_ONLY)); then
    exit 0
fi

if [ -n "$SAVE_CODEX_ACCOUNT" ]; then
    ACCOUNT_DIR="$CODEX_ACCOUNTS_DIR/$SAVE_CODEX_ACCOUNT"

    mkdir -p "$ACCOUNT_DIR"
    chmod 700 "$PRIVATE_ROOT" "$CODEX_ACCOUNTS_DIR" "$ACCOUNT_DIR"

    echo "Signing in to ChatGPT/Codex account '$SAVE_CODEX_ACCOUNT'..."
    echo "This is a one-time device login; the saved credential will be reusable by all agents."
    echo

    "${COMPOSE[@]}" run --rm \
        --user "$HOST_UID:$HOST_GID" \
        -e CODEX_HOME=/codex-account \
        -v "$ACCOUNT_DIR:/codex-account:rw" \
        --entrypoint codex \
        codex \
        -c 'cli_auth_credentials_store="file"' \
        login --device-auth

    if [ ! -s "$ACCOUNT_DIR/auth.json" ]; then
        echo "Codex login completed without producing auth.json." >&2
        exit 1
    fi

    python3 -m json.tool "$ACCOUNT_DIR/auth.json" >/dev/null
    chmod 600 "$ACCOUNT_DIR/auth.json"
    [ ! -e "$ACCOUNT_DIR/auth.lock" ] || chmod 600 "$ACCOUNT_DIR/auth.lock"

    echo
    echo "Saved Codex account:"
    echo "  $ACCOUNT_DIR"
    exit 0
fi

if ((RUN_SETUP)); then
    SETUP_SCRIPT="$AGENT_DIR/setup.sh"

    if [ ! -f "$SETUP_SCRIPT" ]; then
        echo "Agent '$AGENT' does not provide setup.sh." >&2
        exit 2
    fi

    "${COMPOSE[@]}" run --rm "$LOCAL_SERVICE" bash /workspace/setup.sh
    exit $?
fi

if ((OPEN_SHELL)); then
    "${COMPOSE[@]}" run --rm "$LOCAL_SERVICE" bash
    exit $?
fi

if ((USE_API)); then
    if [ ! -s "$API_KEY_FILE" ]; then
        echo "API key is missing or empty:" >&2
        echo "  $API_KEY_FILE" >&2
        exit 1
    fi

    if [ ! -f "$REPORT" ] || [ ! -f "$LEDGER" ]; then
        echo "API accounting tools are missing from $REPO_ROOT/accounting" >&2
        exit 1
    fi

    mkdir -p "$API_DUMP_DIR"
    chmod 700 "$API_DUMP_DIR"

    before="$(mktemp)"
    after="$(mktemp)"

    cleanup() {
        rm -f "$before" "$after"

        # Ensure the proxy does not remain alive between invocations.
        # This also guarantees that a changed key file is picked up next time.
        "${COMPOSE[@]}" rm -sf api-proxy >/dev/null 2>&1 || true
    }
    trap cleanup EXIT

    find "$API_DUMP_DIR" -maxdepth 1 -type f -name '*-response.json' \
        -printf '%f\n' | sort > "$before"

    # Always perform accounting even if Codex exits nonzero.
    set +e

    "${COMPOSE[@]}" run --rm codex-api \
        codex --dangerously-bypass-approvals-and-sandbox \
        "${AGENT_CODEX_ARGS[@]}" \
        -c "model_providers.openai-proxy={ name = 'OpenAI Proxy', base_url = 'http://127.0.0.1:60001/v1', wire_api = 'responses' }" \
        -c 'model_provider="openai-proxy"' \
        "${BACKEND_ARGS[@]}"

    codex_status=$?

    set -e

    find "$API_DUMP_DIR" -maxdepth 1 -type f -name '*-response.json' \
        -printf '%f\n' | sort > "$after"

    mapfile -t new_files < <(comm -13 "$before" "$after")

    echo
    echo "============================================================"
    echo "API USAGE FOR THIS RUN"
    echo "Agent:       $AGENT"
    echo "API profile: $API_PROFILE"
    echo "============================================================"

    accounting_status=0

    if ((${#new_files[@]} == 0)); then
        echo "No Responses API model calls were recorded."
    else
        paths=()

        for file in "${new_files[@]}"; do
            paths+=("$API_DUMP_DIR/$file")
        done

        python3 "$REPORT" "${paths[@]}" || accounting_status=$?

        echo
        echo "CUMULATIVE TRACKING"

        python3 "$LEDGER" \
            --ledger "$LEDGER_PATH" \
            --agent "$AGENT" \
            "${paths[@]}" \
            || accounting_status=$?
    fi

    echo "============================================================"

    if ((codex_status != 0)); then
        exit "$codex_status"
    fi

    exit "$accounting_status"
fi

if ((USE_CLAUDE)); then
    "${COMPOSE[@]}" run --rm claude \
        claude --dangerously-skip-permissions \
        "${BACKEND_ARGS[@]}"
    exit $?
fi

if ((RESUME_LAST)); then
    "${COMPOSE[@]}" run --rm "${CODEX_RUN_ARGS[@]}" codex \
        "${CODEX_COMMAND[@]}" resume --last \
        --dangerously-bypass-approvals-and-sandbox \
        "${AGENT_CODEX_ARGS[@]}" \
        "${BACKEND_ARGS[@]}"
else
    "${COMPOSE[@]}" run --rm "${CODEX_RUN_ARGS[@]}" codex \
        "${CODEX_COMMAND[@]}" --dangerously-bypass-approvals-and-sandbox \
        "${AGENT_CODEX_ARGS[@]}" \
        "${BACKEND_ARGS[@]}"
fi
