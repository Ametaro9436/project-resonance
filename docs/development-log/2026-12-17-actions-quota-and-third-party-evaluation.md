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

[日本語版](2026-12-17-actions-quota-and-third-party-evaluation.ja.md)
