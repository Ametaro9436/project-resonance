# Free-tier limits and a third-party evaluation

December 17, 2026 / Status: reviewed, mitigation scheduled

## What we did

We received a notice that GitHub Actions storage had reached the free-tier limit (0.5 GB) and checked our usage. We also received a third-party evaluation by Kimi based only on public information, compared it with internal records, and classified the findings. We then reviewed the remaining license-audit items and how they relate to Stable distribution conditions.

## What we learned

No charges occurred, because the budget is set to $0 with stop-usage enabled. The main storage consumer is likely the dev APK artifact (about 83 MB × 23 runs, 14-day retention). Most findings from the third-party evaluation were not new critical issues, but gaps between internal progress and public documentation, plus known unresolved items. In particular, distributing a Stable build while the license audit still reads "incomplete" makes the boundary hard for outsiders to see.

## What we still do not know

The total number of artifacts and their individual retention deadlines could not be confirmed from the UI. The final legal-compliance judgment for licenses remains open and is the owner's decision.

## Next

A retention-shortening change (14 days to 7 days) is scheduled after the free-tier reset on 2027-01-01. Until then, we will avoid unnecessary CI runs and APK builds, and focus on research, organization, and planning. Public documentation freshness improvements will proceed with the owner's approval.

## Evening supplement: recording our founding reasons and values

In the evening, we decided to keep a Development Log that also covers days without visible results. On rest days, or days when nothing was done, we will simply write nothing: the log must not become a burden, and we will not force it.

We also recorded Tonexa's founding reasons and values so they can be passed on if the owner changes in the future: Tonexa is not primarily for money, but for exchange, cooperation, and mutual understanding between people and AI. Reading about another AI-assisted development practice helped us distinguish what to adopt from what not to copy; in particular, keeping people—including beginners—in the loop is itself one of Tonexa's purposes. Encouraging AI when it is about to give up matters, but encouragement must be combined with research and verification, not replace them.

How and how much of this philosophy to share publicly remains undecided. The record itself stays private until the owner decides its public scope. From now on, the log will generally be written at the end of the day so events are not missed—and skipped entirely on rest days.

[日本語版](2026-12-17-actions-quota-and-third-party-evaluation.ja.md)
