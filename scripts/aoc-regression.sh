#!/usr/bin/env bash
# Prerequisites check + AoC single-agent regression eval (Linux).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$REPO_ROOT"

# shellcheck source=import-dotenv.sh
source "$SCRIPT_DIR/import-dotenv.sh"
import_dotenv "$REPO_ROOT/.env"

CONFIG=""
TASK_IDS=()
AGENT_BIN=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --config)
      CONFIG="${2:-}"
      shift 2
      ;;
    --task-id)
      TASK_IDS+=("${2:-}")
      shift 2
      ;;
    --agent-bin)
      AGENT_BIN="${2:-}"
      shift 2
      ;;
    -h|--help)
      sed -n '2,12p' "$0"
      exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      exit 2
      ;;
  esac
done

BANK_DIR="$REPO_ROOT/aoc-bank"
if [[ ! -d "$BANK_DIR" ]]; then
  cat >&2 <<EOF
AoC regression bank not found: $BANK_DIR

Copy the example and fill real tasks (gitignored):
  cp -R ./bank.example ./aoc-bank
EOF
  exit 1
fi

TASK_COUNT="$(find "$BANK_DIR" -maxdepth 1 -type f -name '*.json' | wc -l | tr -d ' ')"
if [[ "$TASK_COUNT" -eq 0 ]]; then
  echo "AoC regression bank is empty: $BANK_DIR" >&2
  exit 1
fi

if [[ -z "$CONFIG" ]]; then
  LOCAL_CONFIG="$REPO_ROOT/agent-config.local.yaml"
  EXAMPLE_CONFIG="$REPO_ROOT/profiles/aoc-solver/agent-config.example.yaml"
  if [[ -f "$LOCAL_CONFIG" ]]; then
    CONFIG="$LOCAL_CONFIG"
  else
    CONFIG="$EXAMPLE_CONFIG"
  fi
fi

if [[ ! -f "$CONFIG" ]]; then
  echo "AoC regression config not found: $CONFIG" >&2
  exit 1
fi

# shellcheck disable=SC1091
source "$SCRIPT_DIR/import-dotenv.sh"
CONFIG_TEXT="$(cat "$CONFIG")"
API_KEY_ENV="$(yaml_scalar "api_key_env" "OPENAI_API_KEY" <<<"$CONFIG_TEXT")"
if [[ -z "${!API_KEY_ENV:-}" ]]; then
  cat >&2 <<EOF
AoC regression requires a provider API key via environment.

Set:
  - environment variable $API_KEY_ENV
  - $API_KEY_ENV in $REPO_ROOT/.env

Inline provider.api_key in config is rejected by ConfigSafetyValidator.
EOF
  exit 1
fi

if ! command -v node >/dev/null 2>&1; then
  echo "AoC regression requires Node.js on PATH (aoc-live/mcp-aoc-tasks.js)." >&2
  exit 1
fi
if ! command -v python3 >/dev/null 2>&1 && ! command -v python >/dev/null 2>&1; then
  echo "AoC regression requires python3 on PATH (home.run solutions)." >&2
  exit 1
fi

RESOLVE_ARGS=()
if [[ -n "$AGENT_BIN" ]]; then
  RESOLVE_ARGS+=(--agent-bin "$AGENT_BIN")
fi
RESOLVED_BIN="$("$SCRIPT_DIR/resolve-kbshff.sh" "${RESOLVE_ARGS[@]+"${RESOLVE_ARGS[@]}"}")"

echo "AoC regression: bank=$BANK_DIR tasks=$TASK_COUNT config=$CONFIG"
echo "Using kbshff: $RESOLVED_BIN"

EVAL_ARGS=(--config "$CONFIG" --bank-dir "$BANK_DIR" --agent-bin "$RESOLVED_BIN")
for tid in "${TASK_IDS[@]+"${TASK_IDS[@]}"}"; do
  EVAL_ARGS+=(--task-id "$tid")
done

"$SCRIPT_DIR/aoc-eval.sh" "${EVAL_ARGS[@]}"

echo "AoC regression passed."
