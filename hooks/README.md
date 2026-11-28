# Hooks

One dispatcher wires the standard into Claude Code. There is deliberately **one**
hook script and **one** settings entry per event — never one hook per language.

## Files

| File | Purpose |
|---|---|
| `dispatch.sh` | The single dispatcher. `post` mode formats + lints the edited file; `stop` mode runs the full gate, on Stop or in CI. |
| `settings.json` | Template for a consuming repo's `.claude/settings.json`. |
| `test-dispatch.sh` | Acceptance test: `post` mode with real tools across `.py`, `.ts`, and `.cs`. |
| `test-stop-gate.sh` | Hermetic test with stubbed tools: the gate fails closed and its output reaches the agent. Runs in CI. |

## How it dispatches

`dispatch.sh post` reads the PostToolUse hook JSON on stdin, takes
`tool_input.file_path`, and branches on extension:

| Extension | Action |
|---|---|
| `.cs` | `dotnet format` + analyzers (build) |
| `.ts` `.tsx` `.js` `.jsx` | Prettier + ESLint |
| `.py` | `ruff format` + `ruff check` |

`dispatch.sh stop` runs the **full gate** across whatever stacks are present:

| Stack | Gate |
|---|---|
| C# | build + analyzers + tests; coverage comes from the project's coverlet threshold |
| JS/TS | `npm run verify`, which owns tests, coverage and duplication; red if the script is missing |
| Python (`.ruff.toml`, `ruff.toml` or `[tool.ruff]` in `pyproject.toml`) | Ruff check + format, tests under `coverage` with the runner declared as `test-runner` under `[tool.quality]` in `pyproject.toml` (red if undeclared, unavailable, or zero tests ran), 80% coverage, 400-line modules |
| Without `package.json` | jscpd duplication |

## How it fails

- **Exit 2 on every failure**, with the reason on stderr, which is never empty. It is
  the code whose stderr Claude Code passes to the agent. A formatter failure counts.
  A red Stop also writes to stdout, because exit 2 with empty stdout and a missing-file
  message on stderr does not block.
- **Unreadable hook input is a failure.** An event with no edited file is ignored.
- **A stack that cannot be gated is a failure.** `.py` files with no Ruff config are red,
  and so is a project where no supported stack is found at all.
- **A missing required tool is a failure**, never a skip. A project `.venv/bin` is
  added to `PATH` first. A `.cs` file with no `.csproj` above it is left alone.
- **A second red Stop exits 1.** This is an escape hatch: it prevents an endless loop,
  and it lets the agent stop on a red gate, with the failure shown. CI treats both
  codes as failure, so CI is the backstop.
- **`verify` is trusted.** The hook checks that the script exists, not what it
  enforces. Proving a coverage violation goes red is part of adoption.

## Install in a consuming repo

1. Copy `hooks/dispatch.sh` into the repo's `hooks/`, executable (git mode 100755).
   It must stay in the tree: Claude Code treats a hook file it cannot find as a broken
   hook, not a red gate, so a dispatcher kept outside the tree would fail open.
2. Write the CodingStandards commit it was copied from, the full 40-character SHA, to
   `.standards-sha` at the repo root. That file is the only place the pin is written.
3. Copy `settings.json` to `.claude/settings.json`.
4. In CI, check the pin first, then run the same gate: `npm run verify` for JS/TS,
   `hooks/dispatch.sh stop` for Python.

## Pin the copy

This step fails CI when the copy differs from the pinned commit's dispatcher or cannot
run as a hook. It also leaves the standard at `../CodingStandards`, so a `ruff.toml` with
`extend = "../CodingStandards/profiles/python/ruff.toml"` shares the pin in CI. Locally that
path is the checkout beside the repo, at whatever it has checked out; CI is the pinned run.

```yaml
      - name: Dispatcher matches the pinned standard
        run: |
          set -euo pipefail
          sha="$(head -c 40 .standards-sha)"
          [[ "$sha" =~ ^[0-9a-f]{40}$ ]] && { printf '%s\n' "$sha" | cmp -s - .standards-sha || printf '%s' "$sha" | cmp -s - .standards-sha; } ||
            { echo "::error::.standards-sha must hold one full commit SHA on one line"; exit 1; }
          [ ! -e ../CodingStandards ] || { echo "::error::../CodingStandards already exists"; exit 1; }
          git init -q ../CodingStandards
          git -C ../CodingStandards fetch -q --depth 1 https://github.com/davidmjackson/CodingStandards.git "$sha"
          [ "$(git -C ../CodingStandards rev-parse FETCH_HEAD)" = "$sha" ]
          git -C ../CodingStandards checkout -q FETCH_HEAD
          cmp hooks/dispatch.sh ../CodingStandards/hooks/dispatch.sh
          test -x hooks/dispatch.sh || { echo "::error::hooks/dispatch.sh is not executable"; exit 1; }
          [ "$(git ls-files -s hooks/dispatch.sh | cut -c1-6)" = 100755 ] || { echo "::error::hooks/dispatch.sh must be committed as 100755"; exit 1; }
```

**To take an update:** copy the new `hooks/dispatch.sh`, write that commit's SHA to
`.standards-sha`, and open a PR. The step proves the pair matches.

The dispatcher needs the stack's tools: `dotnet`; `npm` and `npx`; or `ruff`,
`coverage` and `npx`.

## Prove it

```bash
# from the profile's Python venv (so ruff is on PATH), with the samples built:
./test-dispatch.sh

# anywhere, no tools needed:
./test-stop-gate.sh
```
