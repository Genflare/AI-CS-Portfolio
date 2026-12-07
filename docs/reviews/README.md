# Reviews (sanitized copies)

The 2026-12-07 review of the AI customer-service system: cost, scripts, rule files and
scalability, plus the design and progress of the "CS store" that follows from it. Copies of the
working files in `AUTO-REPLY\Reviews\` and `AUTO-REPLY\Store\`, sanitized like the rulebook.

| File | What it is |
|---|---|
| [`REVIEW-2026-12-07.md`](REVIEW-2026-12-07.md) | The review: where the tokens go, proposals P-1 to P-12, fixes C-1 to C-5 |
| [`P-8-wording-2026-12-07.md`](P-8-wording-2026-12-07.md) | Exact before/after wording for the nine rule contradictions, and six questions for the owner |
| [`CHANGELOG.md`](CHANGELOG.md) | Every change the review session made (C-1 to C-22), with backups and tests |
| [`DESIGN-cs-store-2026-12-07.md`](DESIGN-cs-store-2026-12-07.md) | Design and migration plan for the SQLite CS store |
| [`STORE-SPEC.md`](STORE-SPEC.md) | The contract for `cs.ps1`, version 1.1 |
| [`STORE-PROGRESS.md`](STORE-PROGRESS.md) | Approval, progress log and stage dates |

## What the review found

- **The biggest cost driver was the conversation-summary threshold.** About 77% of the usage
  was sessions re-reading their own history: `autoCompactWindow` was set to 1,000,000 tokens,
  so every persona's context grew to about 965K before it was summarised (average about 540K per
  call). Proposal P-1, summarise at 250K, was estimated to cut usage by about 44%.
- The new auto-revive task ran on the most expensive model, 48 times a day (P-2).
- The +23% week-on-week rise came from the 2 December rule changes: about twice as many tool
  calls per check (P-4). A persona checking every 5 minutes repeated the full routine each time
  (P-3).
- Nine rule contradictions could reach a customer or weaken a limit (P-8); the most urgent was
  the Skincare brand file still ordering the line the owner banned on 27 November.
- With P-1 to P-5, usage was estimated to fall to about 40% of the baseline week.

Dollar amounts and per-session cost shares are left out of this copy: prices change often, and
the sessions work as one system, so only the proportions are kept.

## What was fixed (CHANGELOG)

- **C-1 to C-5, scripts:** the token report now counts long-path transcripts; the watchdog
  survives locked and trimmed logs; the WhatsApp and Duoke scans fail loudly instead of
  silently; a read-only context-measuring tool was added.
- **C-6 to C-16, rule text:** the P-8 edits that only bring old text in line with rulings the
  owner had already made (the banned Skincare line, the 5/15-minute waits, +86 replies go through
  main, the "two gates" paragraph, the payment-notice exception, 10 approvals go automatic).

## What the owner decided (C-17 to C-22, same day)

- A ERP payment record also counts as proof of payment (with a Wise/bank notice or the
  platform's record; a customer's own proof never counts).
- The 29 October ruling no longer stands: new CS-taught answers are usable once taught.
- Payment-details replies may graduate to automatic, in the approved wording only.
- Health and safety answers: meaning only, reworded per VOICE, nothing added.
- Refunds stay with staff; the one approved refund wording covers only the platform's own
  automatic refund.
- The 17:00 "wait 30 minutes" stays at 30.

## The CS store migration

Records that only grow or must be exact (claims, follow-ups, approvals, assignments, logs) move
from Markdown lines into one SQLite database on the local disk (Windows' built-in SQLite, from a
PowerShell script), reached through one command, `cs.ps1`. Rules and answers stay in Markdown.
The old files are kept for good as an append-only journal, so the undo stays "one switch, five
minutes". An independent design review found no showstopper and seven major faults, all fixed in
SPEC 1.1. The owner approved stage 0 and added a backup every 4 hours (7 days kept, daily
restore test).

| Stage | Dates |
|---|---|
| 0 Build and test | by Fri 11 Dec 2026 |
| 1 Shadow import | Tue 15 – Mon 21 Dec |
| 2 Pilot (Staff D, then Skincare) | Tue 22, Wed 23 Dec; no new switches 24 Dec – 3 Jan |
| 3 Roll-out (WhatsApp check, Staff B, Staff A; Staff C, report sessions) | 5, 6, 7 Jan; 12, 13 Jan 2027 |
| 4 Cut-over, one record kind per day | 26, 27, 28 Jan; 2 Feb |
| 5 Answers as small files | 16 Feb, 23 Feb |
| 6 Tidy | week of 2 Mar |

Gates, not dates, decide: a stage starts only when the one before it passes.
