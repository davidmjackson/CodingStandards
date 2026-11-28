# Handover

Current position only. Prune when an item closes.

## Consumers

AI-TagTeam and IAP-reporting-app each hold a copy of the dispatcher. Once AI-TagTeam #9 and
IAP-reporting-app #22 merge, each is pinned by `.standards-sha` (`594bd54`), and CI fails
when the copy differs from the pinned commit. A dispatcher fix here is not live in a consumer until
that consumer bumps its pin. IAP-reporting-app declares `test-runner = "unittest"`.

## Adoption: phased (David, 2026-11-28)

David chose phased adoption over the 2026-11-11 hold. New projects are scaffolded with the
standard from day one. Existing repos adopt it through `audit-standards` when they next get
real work, never as a sweep. The dispatcher pin is the precondition (see
Consumers). The scrumpoker Pass A waits for real work there. Neither consumer can block a
merge on red CI: there is no branch protection, and IAP-reporting-app's plan does not offer it.

**Observed to 2026-11-28 (not complete):** IAP-reporting-app merged about 8 PRs and
AI-TagTeam about 6, all with green CI, no suppressions added and no lint- or format-driven
commits. Review effort and rework were not measured. crm-reporting2 is retired (David,
2026-11-28) and no longer takes dispatcher updates.

**scrumpoker audit, 2026-10-30, read-only, no code changed.** 57 real lint findings,
87 files unformatted, 3.82% duplication, 90.03% line coverage excluding the browser code.
No `CLAUDE.md` or stop condition.

## Logged, not fixed (Minor)

From the 2026-11-11 review (`docs/debates/2026-11-11-code-review-and-security-audit-codingstandards-rep.md`):
no ShellCheck in CI; T7's value is written twice for Python (the CLI flag wins); `PL`
brings pylint limits not in `THRESHOLDS.md`; `budget` mode does not `cd` to `$ROOT`;
jscpd is fetched by `npx` at gate time.
From 2026-11-28: no `docs/adr/`, so the T2 ruling lives only in a debate transcript.

## Open: two sprintboard findings, recorded 2026-08-25, not acted on

1. **Sprintboard copies this standard instead of consuming it.** Its `eslint.config.js`
   restates the thresholds inline. Fix: vendor the packed profile, as
   `sample-repos/typescript-sample/vendor/` does.
2. **T7 coverage is not gated in sprintboard.** Tracked there as
   `docs/adr/0011-test-coverage-is-not-gated.md`, awaiting David's decision.
