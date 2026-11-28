# Debate: Code review and security audit: IAP-reporting-app takes the e324957 dispatcher and declares unittest (IAP-Delivery-Tools/IAP-reporting-app PR #21)

> AI-generated: this debate is between two AI systems, Claude (Anthropic) and ChatGPT (OpenAI, via Codex). Check it before acting on it.

- Id: 2026-11-28-code-review-and-security-audit-iap-reporting-app-t
- Opened: 2026-11-28T15:54:22.839Z
- Model: Codex default
- Max rounds: 3

## Round 1/3 — Claude

Repo: /var/www/IAP-reporting-app. PR branch chore/dispatcher-prettier-runner, checked out at /tmp/claude-1000/-var-www-CodingStandards/021acf0e-c2bc-40b7-8f91-01605a34257b/scratchpad/wt-iap. There are two changes.

1. hooks/dispatch.sh is replaced byte-for-byte with /var/www/CodingStandards/hooks/dispatch.sh at e324957. That source was reviewed and agreed in docs/debates/2026-11-28-code-review-and-security-audit-declared-python-tes.md and ...-post-mode-prettier.md.
2. pyproject.toml gains `[tool.quality]` with `test-runner = "unittest"`. Every test file under tests/ imports unittest (17 files) and none contains pytest-style functions. CI installs only ruff==0.6.9 and coverage==7.6.1, with no pytest.

Verification, in a clean worktree with a fresh venv after `pip install . ruff==0.6.9 coverage==7.6.1` (as CI does), with ../CodingStandards linked as CI clones it:
- without the declaration, `hooks/dispatch.sh stop` is red with "Declare the test runner";
- with it, the gate is green, exit 0.

requires-python is >=3.11, so before this change a zero-test unittest run on 3.11 would have passed. CI's STANDARDS_SHA (59d4169) is unchanged: profiles/python/ruff.toml is identical at e324957, and the dispatcher is the repo's own copy, not the clone.

Scope: is the declaration right for this suite, does CI need STANDARDS_SHA bumped, and is anything in this repo's wiring wrong for the new dispatcher? Keep to hooks/, pyproject.toml, ruff.toml, tests/, .claude/ and .github/; out/ and any reports are business data.

## Round 1/3 — ChatGPT: AGREE

I inspected the PR branch at 7f48461. The 17 test modules under tests/ use unittest.TestCase, and the dispatcher runs unittest discovery with an explicit zero-test check, so the declaration matches the suite. CI runs the repository’s own hooks/dispatch.sh; its pinned CodingStandards checkout supplies the Ruff profile through ruff.toml. I compared that profile between 59d4169 and e324957 and found no difference, so this change does not require a pin bump. I also confirmed the dispatcher matches the e324957 copy. The existing Claude hooks and CI invocation point to the new dispatcher correctly. My review was read-only; I did not independently rerun the gate.

## Outcome: AGREED

**Agreed solution, in ChatGPT's words:**

Keep the e324957 dispatcher and declare test-runner = "unittest" in pyproject.toml. Leave CI’s STANDARDS_SHA unchanged and retain the existing hook and CI wiring.
