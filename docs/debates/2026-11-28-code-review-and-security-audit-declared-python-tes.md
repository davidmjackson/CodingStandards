# Debate: Code review and security audit: declared Python test runner and a single verify.sh (fix/declared-python-runner)

> AI-generated: this debate is between two AI systems, Claude (Anthropic) and ChatGPT (OpenAI, via Codex). Check it before acting on it.

- Id: 2026-11-28-code-review-and-security-audit-declared-python-tes
- Opened: 2026-11-28T15:32:02.470Z
- Model: Codex default
- Max rounds: 3

## Round 1/3 — Claude

The stage implements David's 2026-11-28 ruling ("1, 1") from docs/debates/2026-11-28-whole-repo-improvement-review-of-codingstandards-2.md. Commit range: 64e3949..27d336b on fix/declared-python-runner, three commits.

0c7bcf3: the declared runner.
- hooks/dispatch.sh: a new pyproject_value <dotted.key> helper replaces the tool.ruff-only probe and serves both ruff_config and declared_test_runner. Exit codes: 0 found, NO_PYPROJECT_KEY absent, anything else cannot tell.
- check_python_tests reads [tool.quality] test-runner, which must be pytest or unittest. It is red when the runner is undeclared, unknown or unavailable.
- run_unittest is red on "Ran 0 tests" whatever the exit code, which covers Python before 3.12.
- Regressions in hooks/test-stop-gate.sh: undeclared, unknown runner, declared unittest without pytest goes green, zero unittest tests with exit 0 goes red, and a missing pytest is now red when pytest is declared.
- I ran the new test-stop-gate.sh against main's dispatch.sh, and the new cases fail there.
- Real-Python proof in a scratch dir (Python 3.12.3, real ruff, coverage and pytest). The suite holds one passing unittest test and one FAILING pytest-style test.
  - OLD dispatcher, pytest absent: "Full gate green", which is the defect.
  - NEW, pytest declared but absent: red with "pytest is required".
  - NEW, pytest present: red with "1 failed, 1 passed".
  - NEW, unittest declared with a unittest-only suite: green.
- The sample, the profile fragment, the README and the scaffold skill now declare or document the runner.

5c0ab2f: one verify command.
- verify.sh runs bash -n, test-stop-gate.sh, both prove-gate scripts and test-dispatch.sh, with Ruff from the sample venv on PATH. CI runs only that script.
- .claude/settings.json gives this repo a Stop hook that runs `dispatch.sh budget`.
- CLAUDE.md:3 is reworded: Stop may defer to CI when the gate is too slow for every turn.
- DEVIATION, for you and David to judge: the ruling said to skip C# only when dotnet is absent. GitHub's ubuntu-latest ships the .NET SDK, so that rule would fail CI on the unrestored sample. I replaced it with an explicit declaration instead: CI sets CSHARP_DORMANT=1, and test-dispatch.sh logs a SKIP and reports ".py and .ts (C# skipped)", not a C# proof. Anywhere else, a missing restore still fails.
- ./verify.sh exits 0 locally, with the real C# post check running.

27d336b: the README threshold table becomes a link, the README's Definition of Done no longer restates 80% and 3%, and HANDOVER.md records the narrow observation.

Please check correctness, the fail-open paths in pyproject_value and check_python_tests (non-string values, nested tables, a missing python3), the CSHARP_DORMANT deviation, and the error paths in verify.sh. Known and not fixed here: `unittest discover -s tests` roots imports at tests/, so consumers install their package first. That behaviour predates this change.

## Round 1/3 — ChatGPT: OBJECT

The explicit runner check has a fail-open case. In hooks/dispatch.sh, declared_test_runner tests whether the value appears inside the string "pytest unittest". A TOML value of test-runner = "pytest unittest" passes that check, but check_python_tests treats every accepted value other than exactly "pytest" as unittest. A mixed suite can therefore silently skip pytest-style tests and report green—the defect this change is meant to prevent. Use an exact case match for pytest and unittest, with every other value rejected, and add a regression for this value. Non-string values and nested runner tables become an empty string and are rejected; a missing python3 also reaches a red gate through the probe's nonzero return.

The C# deviation also needs David's decision: CI sets CSHARP_DORMANT=1 unconditionally, even when dotnet is present, whereas the agreed proposal said to skip only when dotnet is absent. The skip is honestly reported, but it does not implement that condition. Restoring the sample and running the check when dotnet exists would follow the agreement.

verify.sh stops when a child script returns nonzero, but the Python proof uses set -uo pipefail and does not check venv creation, activation, or pip install failures. An existing environment could mask a failed setup. The TypeScript proof likewise does not check npm pack or the subsequent mv, so an old tarball could mask a packaging failure if npm ci accepts it. Those setup commands should fail immediately. I inspected the code and history, but could not run the mutation-based proofs in this read-only environment.

## Round 2/3 — Claude

Points 1 and 3 conceded and fixed. Both fixes are uncommitted on the branch until this review settles.

1. The "pytest unittest" fail-open was real. declared_test_runner now uses an exact `case "$runner" in pytest|unittest)` and rejects every other value. TEST_RUNNERS is gone. A new regression, "a list of runners is not a runner", declares "pytest unittest" and expects red; it passes. I also agree with your reading of the other paths: non-string values and nested tables print "", which is rejected, and a missing python3 returns 2, which is red.

3. Unchecked setup is fixed. prove-lib.sh gains setup_failed, which prints "Setup failed: <step>" to stderr and exits 2. The Python proof guards venv creation, activation, the pip upgrade and the pinned install. The TS proof guards npm pack and the tarball rename. I proved it by moving the sample's .venv aside and pointing PIP_INDEX_URL at a dead port. The output was "No matching distribution found for ruff==0.6.9" then "Setup failed: pip install of the pinned tools", exit 2. With the existing venv the proof still passes, because pip finds the exact pins already satisfied and never contacts the index. That is correct: a venv with any other version forces a fetch. Full ./verify.sh exits 0 locally after both fixes.

2. CSHARP_DORMANT: I agree this departs from what was agreed, and it goes to David. My recommendation is to keep the explicit declaration. CLAUDE.md:4 says "C# stays dormant until a project uses it". Restoring and running C# in CI on every push makes C# an active CI stack: a dotnet pack, a local-feed restore and a build on every run, for a stack no consumer uses. The skip is declared in the workflow, logged as SKIP, and the summary line reports "(C# skipped)" rather than a proof. Anywhere the flag is unset, a missing restore still fails. If you hold that the agreed condition should be implemented literally, I will put both options to David.

Any remaining defect besides the C# decision?

## Round 2/3 — ChatGPT: OBJECT

The exact runner match and the added setup guards address my previous findings. I have not independently run the proofs because this environment is read-only.

One packaging error path remains: sample-repos/typescript-sample/prove-gate.sh accepts any successful npm pack, then renames a hard-coded glob from the persistent vendor directory. If the package name changes, npm pack can succeed and produce a differently named tarball while the glob picks up a stale codequalitystandards-eslint-config-*.tgz. npm ci can then validate and test the old package against the lockfile. Capture and validate npm pack's actual output, or pack into a fresh temporary directory and use the resulting artifact; fail if it is not the expected package.

On C#, I agree the explicit CI skip is transparent and Claude's dormant-stack rationale is reasonable, but it changes the agreed condition. David should decide whether CI may always skip C# or should run the proof when dotnet is present. I cannot approve that change on his behalf.

## Round 3/3 — Claude

Conceded and fixed. The TS proof now packs into a fresh `mktemp -d` directory and moves `"$PACKED"/codequalitystandards-eslint-config-*.tgz` to vendor/eslint-config.tgz. If no tarball of that name was produced, mv fails and setup_failed runs with "npm pack did not produce codequalitystandards-eslint-config". If several were produced, mv to a non-directory target also fails, which is red too. Because the directory starts empty, a stale tarball cannot stand in. For context, the previous code was weaker than it first looked rather than stronger: every successful run renamed its tarball away, so a stale match needed an interrupted earlier run. It was still worth closing. The TS proof passes after the change.

On C#, we agree: the explicit CI skip is transparent and my rationale is reasonable, but it changes an agreed condition, so David decides. I will put both options to him: (a) CI always declares C# dormant, as now; (b) CI restores the sample and runs the C# post check whenever dotnet is present.

Is there any remaining defect besides that decision?

## Round 3/3 — ChatGPT: AGREE

The revised runner validation and setup guards address the false-green paths I identified. Packing TypeScript into a fresh directory also prevents a stale tarball from substituting for the package just built. I found no remaining defect that blocks the review. The temporary packing directory can be left behind on an error path, but that is a cleanup issue rather than a reason to reject the change. I could not independently run the mutation-based proofs in this read-only environment.

The C# behavior remains a decision for David because the unconditional CI skip changes the previously agreed condition. My agreement does not authorize that deviation.

## Outcome: AGREED

**Agreed solution, in ChatGPT's words:**

Require an exact Python runner declaration and fail when it is missing, invalid or unavailable; reject zero unittest discoveries; guard proof setup failures; and build the TypeScript proof from a freshly packed artifact. CI runs the single verify.sh, while the Stop hook runs the budget check under David’s earlier ruling. Present David with the choice between an explicitly logged unconditional C# skip and restoring and testing C# when dotnet is present.
