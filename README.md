# kuibysheff-aoc

Example orchestrators for [Agent Kuibysheff](https://github.com/gazalievtimur/Agent-Kuibysheff) (`kbshff`) on Advent of Code style tasks:

1. **Offline bank eval** — JSON task bank + `kbshff run`, score `RunOutput.result` vs `expected`
2. **Live AoC** — fetch/submit on [adventofcode.com](https://adventofcode.com) via a long-lived `kbshff acp` session

This repository is independent of the agent source tree. Use it as a worked example of CLI orchestration, or as an opt-in live regression when developing the agent.

## Requirements

- [kbshff](https://github.com/gazalievtimur/Agent-Kuibysheff/releases) on `PATH`, or `KBSHFF_BIN`, or a sibling/`KUIBYSHEFF_SRC` checkout to build from source
- Node.js (MCP `aoc-live/mcp-aoc-tasks.js`)
- Python 3 on `PATH`
- Provider API key (`OPENAI_API_KEY` by default; OpenAI-compatible `base_url` supported)
- For live mode: `AOC_SESSION` cookie + `pip install -r aoc-live/requirements.txt`

## Resolve kbshff

```powershell
.\scripts\resolve-kbshff.ps1
# or
$env:KBSHFF_BIN = "C:\path\to\kbshff.exe"
# or build from a sibling Agent-Kuibysheff / KUIBYSHEFF_SRC
$env:KUIBYSHEFF_SRC = "C:\Git\Agent-Kuibysheff"
.\scripts\resolve-kbshff.ps1 -Build
```

```bash
./scripts/resolve-kbshff.sh
export KBSHFF_BIN=/path/to/kbshff
export KUIBYSHEFF_SRC=/path/to/Agent-Kuibysheff
./scripts/resolve-kbshff.sh --build
```

## Offline bank eval

```powershell
Copy-Item -Recurse .\bank.example .\aoc-bank
# Edit aoc-bank/*.json with real puzzles (id, text, input, expected)
Copy-Item .\.env.example .\.env   # set OPENAI_API_KEY

.\scripts\aoc-regression.ps1
.\scripts\aoc-eval.ps1 -TaskId 2024-01-1
```

```bash
cp -R ./bank.example ./aoc-bank
cp .env.example .env
./scripts/aoc-regression.sh
./scripts/aoc-eval.sh --task-id 2024-01-1
```

Profile: `profiles/aoc-solver` (imported into each run's protected store).

## Live adventofcode.com

```powershell
pip install -r .\aoc-live\requirements.txt
# .env: AOC_SESSION + provider key
.\aoc-live\run.ps1 -Year 2024 -Day 1 -Part 1
```

```bash
pip install -r aoc-live/requirements.txt
./aoc-live/run.sh --year 2024 --day 1 --part 1
```

Offline smoke (no network / no agent):

```bash
python aoc-live/test_smoke_offline.py
```

## Layout

```text
profiles/aoc-solver/   offline eval agent template
profiles/aoc-live/     live ACP agent template
aoc-live/              live harness + canonical mcp-aoc-tasks.js
bank.example/          sample task schema
scripts/               aoc-eval, aoc-regression, resolve-kbshff
aoc-bank/              your tasks (gitignored)
aoc-runs/              eval artifacts (gitignored)
```

## Agent contract

Orchestration uses the public CLI surface (`init`, `config import`, `run`, `acp`) and `RunOutput` JSON — see [CONTRACT.md](https://github.com/gazalievtimur/Agent-Kuibysheff/blob/main/CONTRACT.md) in the agent repo.

## Related examples

- [kuibysheff-swebench](https://github.com/gazalievtimur/kuibysheff-swebench)
- [kuibysheff-1c-live](https://github.com/gazalievtimur/kuibysheff-1c-live)
