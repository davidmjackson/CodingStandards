#!/usr/bin/env bash
#
# This repo's one gate. CI runs exactly this; nothing else is the gate.
# The sample proofs build venvs and node_modules and plant files in the samples,
# which is why the Stop hook runs `dispatch.sh budget` instead (CLAUDE.md).
#
#     ./verify.sh
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

bash -n hooks/dispatch.sh
hooks/test-stop-gate.sh
sample-repos/python-sample/prove-gate.sh
sample-repos/typescript-sample/prove-gate.sh
# Post mode with real tools: Ruff from the Python sample's venv, ESLint and
# Prettier from the TS sample's node_modules, both built by the proofs above.
PATH="$PWD/sample-repos/python-sample/.venv/bin:$PATH" hooks/test-dispatch.sh
