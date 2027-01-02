# The Day the Handoffs Started Working — Backup and v1.5.1

January 2, 2027 / Status: Backup and restore shipped in Stable v1.5.1; AI handoffs being tried on small tasks

## What we did
- Added separate Backup and Restore entries at the top of Settings, with checkboxes for lyrics, settings and playlists.
- Backup file names now show what is inside, and a "Select all" checkbox was added.
- We decided how the AIs hand work to each other: only decisions, requests and reports are shared; everyone can read them, but only the addressed AI may act.
- We tried this with two small tasks and confirmed the loop of request, implementation, report and review.
- As a milestone, v1.5.1 was released as the new Stable version.

## What we learned
- Being able to communicate is not the same as being able to approve. Writing down the addressee and the approved scope may let convenience and safety coexist.
- Lyrics backup is a full backup, not a diff. The latest file is enough.

## What we do not know yet
- Whether an AI can check the shared mailbox on its own is unconfirmed. This time, the owner gave the signal.
- There is no mechanism to verify quoted approvals. We compensate by keeping scopes narrow and returning anything beyond them.

## Next
- Consider the landscape listening mode at a comfortable pace.

[日本語版](2027-01-02-handoffs-started-working.ja.md)
