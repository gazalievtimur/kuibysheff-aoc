# Example prompts for aoc-solver

## Offline bank task

```text
Solve AoC task 2024-01-1. Work one turn at a time: each reply must be exactly one JSON object.
Fetch statement + input via MCP, write solution.py, run with home.run, return only the answer in result.
```

## Live puzzle (with aoc-live orchestrator)

The live harness builds the prompt automatically. Manual ACP session:

```powershell
kbshff acp --project-root .\aoc-live-project --agent aoc-live --home homes/work
```
