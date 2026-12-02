# Audit evidence reuse policy

Reuse verified evidence keyed by coordinate, exact version, artifact SHA-256, evidence SHA-256 and review scope. Do not repeat manual review of unchanged evidence. Missing original bytes or attribution remain open even when fingerprints match.

- Recheck affected evidence when dependency lock, resolved artifact, SDK, license evidence or review criteria change.
- Documentation-only changes do not require a new dependency resolution unless they alter audit inputs or evidence.
- Vulnerability intelligence and secret scanning have separate freshness and scope requirements; unchanged dependencies do not imply unchanged security status.
- Preserve original evidence and provenance before marking preservation complete. Temporary CI artifacts are not permanent storage.
- Batch outstanding license collection and review; report only new verified results and blockers. Do not mark CI success as compliance.
- Final release candidate requires full reconciliation, signing and APK verification and maintainer approval.

Implementation status: policy only; workflow filtering, durable original storage and evidence reuse automation are not yet implemented. Current AndroidX collection run 46235285867 is pending at time of writing.
