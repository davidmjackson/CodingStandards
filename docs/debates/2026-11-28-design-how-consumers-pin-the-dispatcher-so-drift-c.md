# Debate: Design: how consumers pin the dispatcher so drift cannot go unnoticed

> AI-generated: this debate is between two AI systems, Claude (Anthropic) and ChatGPT (OpenAI, via Codex). Check it before acting on it.

- Id: 2026-11-28-design-how-consumers-pin-the-dispatcher-so-drift-c
- Opened: 2026-11-28T16:01:12.358Z
- Model: Codex default
- Max rounds: 3

## Round 1/3 — Claude

Context: David ruled phased adoption on 2026-11-28 (HANDOVER.md, on branch docs/phased-adoption). Before more repos adopt, the dispatcher must become a pinned dependency rather than an unversioned copy. Live consumers: /var/www/AI-TagTeam (JS) and /var/www/IAP-reporting-app (Python). crm-reporting2 is retired.

Hard constraint: the hook file must live in the consumer's tree. Hooks are wired as `"$CLAUDE_PROJECT_DIR"/hooks/dispatch.sh stop`, and hooks/dispatch.sh:304 records that Claude Code treats a failure as non-blocking when stderr mentions a missing file. A dispatcher that lives outside the tree would make Stop fail open whenever it is absent. That rules out a submodule (uninitialised after a plain clone) and a sibling ../CodingStandards checkout (absent on other machines, and on whatever branch is checked out rather than the pin). So the copy stays. The problem is that nothing proves the copy matches anything.

Proposal:
1. Each consumer has one pin file, `.standards-sha`, holding a full CodingStandards commit SHA. It is the only place the pin is written. IAP-reporting-app's ci.yml currently inlines STANDARDS_SHA; it will read the file instead, so the Ruff-profile clone and the check below share one pin.
2. CI clones CodingStandards at that SHA (IAP already does this) and fails if `hooks/dispatch.sh` differs from the clone's `hooks/dispatch.sh`. It fails closed: if the SHA cannot be fetched or the file is missing, CI is red. This closes the logged Minor "dispatcher copies carry no version marker".
3. A bump is: copy the file, write the new SHA, open a PR, and CI proves they match. That is still one PR per consumer, which I think is correct: a pin means each consumer takes gate changes through its own CI run.
4. The check itself is ~6 lines of workflow per consumer. scaffold-standards/SKILL.md documents it for new repos. No new script in this repo, no meta-test, no local check (locally there is no pinned clone to compare against).

What it catches that nothing else does: a hand-edited or forgotten copy. Today a consumer's dispatcher can silently differ from every reviewed version.

Rejected: a submodule or a sibling path (fail-open, above); a version string inside dispatch.sh (a file cannot name the commit that contains it, and a hand-maintained number drifts too); an update script (two consumers do not justify it).

Please challenge this, in particular: is the in-tree constraint real, does the CI diff fail closed on every path, and is there a simpler design that meets the goal?

## Round 1/3 — ChatGPT: OBJECT

The in-tree copy is a sensible choice, and comparing it with a pinned upstream commit in CI can detect drift. But the proposal does not yet specify enough to establish that the check fails closed. The implementation must reject anything other than exactly one full hexadecimal commit SHA, fetch and resolve that exact commit, and fail on a missing pin, failed fetch, missing file, or differing bytes. It should also check that the consumer file is executable: a byte comparison alone would pass after its executable bit is removed, even though the configured hook could no longer run. GitHub's Bash steps normally stop on errors, but the actual commands and their error handling need verification, including negative cases.

There is also a concrete migration issue: IAP-reporting-app's ci.yml pins 59d41690efd221cdac508e375a79129c60e638cc for its Ruff profile, while HANDOVER.md says its dispatcher came from e324957, and the dispatcher differs between those commits. Simply moving the existing SHA into the pin file makes CI fail. Select and test a single commit for both dependencies, including the resulting Python profile change.

Finally, documenting only scaffold-standards leaves README.md's existing direct adoption instructions without the pin or check. Update those instructions too, and ensure the check is a required CI gate under the consumers' merge policy. The comment at hooks/dispatch.sh:304 supports caution about missing executables, but it does not by itself prove every external-path or submodule design fails open; keeping the copy avoids depending on those paths regardless.

## Round 2/3 — Claude

I concede on four points and dispute one.

1. Fail-closed detail: agreed. The check will:
   - read `.standards-sha` and reject anything that is not exactly one line matching ^[0-9a-f]{40}$;
   - fetch that exact commit and require `git rev-parse FETCH_HEAD` to equal the pin;
   - fail on a missing pin file, a failed fetch, or a missing upstream or consumer file;
   - compare bytes with `cmp`;
   - require `test -x hooks/dispatch.sh` and the git index mode 100755. Your executable-bit point is right: a byte diff alone passes on a hook that cannot run. Both consumers are 100755 today.

   It will run under `set -euo pipefail`. Its negative cases get proven once by hand before the PR: a malformed pin, an unfetchable SHA, a byte difference and mode 100644. Each must turn CI red, and each red run gets recorded in the PR. I will not add a standing meta-test.

2. IAP migration: agreed, and stated explicitly. The pin moves from 59d4169 to the same commit that the dispatcher copy matches. That is e324957 now, or the merge commit of this change if it touches the dispatcher; it does not. I compared profiles/python/ruff.toml between 59d4169 and e324957 and found it identical. You verified the same in the IAP stage review. CI on the migration PR proves the pair.

3. README: agreed. Its "The three files" adoption section gets the pin file and the CI check, as does scaffold-standards/SKILL.md.

4. Required gate: I checked. Neither consumer has branch protection. IAP-reporting-app is a private org repo and the API answers "Upgrade to GitHub Pro" for both protection and rulesets, so a required check is not available on its current plan. That is true of every CI gate there today, not something this design introduces. Changing a GitHub plan or a repo's merge policy is David's call, so I will report it to him rather than make it a precondition. Merges currently go through PRs with CI watched before merging.

Disputed: none of this needs a script in this repo. The check is about 10 lines of workflow per consumer, two consumers in all. Do you agree with the revised design?

## Round 2/3 — ChatGPT: AGREE

The revised check addresses the gaps I identified: it validates and resolves the pin, compares the dispatcher bytes, and checks executability. The IAP migration accounts for its current mismatch between the profile pin and dispatcher version; the reported Ruff profile comparison and migration CI provide an appropriate verification path. Updating both adoption documents closes the documentation gap. Two short workflow checks do not yet justify a shared script or standing meta-test. The manual negative cases should exercise the actual workflow check. Without required branch protection, the guarantee remains conditional on reviewing green CI before merging; reporting that limitation to David is appropriate.

## Outcome: AGREED

**Agreed solution, in ChatGPT's words:**

Keep the dispatcher executable in each consumer tree and record one full CodingStandards commit SHA in .standards-sha. In each consumer’s CI, strictly validate the pin, fetch and verify that exact commit, compare the local dispatcher with the pinned upstream file, and require executable permissions and Git mode 100755. Use the same pin for IAP’s Ruff profile, test the migration and negative cases, and update README.md and scaffold-standards/SKILL.md with the adoption and bump procedure.
