> Sanitized portfolio copy of AUTO-REPLY/APPROVALS.md, regenerated 2026-12-07 (condensed).
> Rules and per-persona counts are kept (snapshot: 2026-12-04 midday refresh). Individual draft
> lines, customer names and ERP change details are removed.

# Approval log totals (rebuilt by the learning refresh; see LEARNING.md and FLOW §4a)

Started 2026-12-02 (owner: "Start Phase 1"). Nothing here makes a reply automatic by itself. Since
OR-2026-12-02-E a type with 10 unchanged approvals in a row goes automatic for that persona; main
does that and records it under "Automatic now".

## Rules

- **Source:** every persona keeps an `approvals.md` (FLOW §4a): one line per draft shown to its
  staff member, with the draft type and the outcome (approved unchanged / edited / rejected / no
  answer). The learning refresh reads all of them and rewrites this file.
- **How the run is counted:** from the newest line back until an edit or a rejection; an
  "approved" line adds 1, a "no answer" line neither adds nor breaks the run. A back-fill line
  counts as that many approvals. An approval the persona itself marks "list preview only, do not
  count" or "full text not opened" is shown but not counted.
- **Graduation:** since 2026-12-02 (owner: "Proven Answers can move to automatic on its own, no
  need my OK") a type with **10 unchanged approvals in a row** goes automatic for that persona.
  Main lists it under "Automatic now" with the date, tells the persona and tells the owner.
- **Never graduates:** the exclusions in FLOW's top box, and `other` (the catch-all).
- **Only FLOW §4a types count.** A type a persona invents must be mapped to a listed type first
  (e.g. greeting → `welcome`, appointment → `meeting`, sample-question → `sample`,
  product-question → `product-info`, quotation-email → `price-estimate`).
- **Also counted per persona:** ERP changes in `erp-pending.md` that ended `expired`, ERP
  changes still waiting, and sign-in 🔑 lines in `run-log.md`. Main reports these to the owner;
  the refresh never makes anything automatic.

## Automatic now

(none yet)

## Reached 10 in a row

**None.** No type other than `other` and the FLOW top-box exclusions has a run of 10 or more.
Closest real type: **Staff C `shipping`, run 3**.

## Per persona (snapshot 2026-12-04 midday)

| Persona | Lines logged | Approved | Edited | Rejected | No answer | Best current run |
|---|---|---|---|---|---|---|
| Staff C (Alibaba, Duoke) | back-fill + 14 | 24 back-fill (`other`, no type split) + 7 | 4 | 0 | 3 | `shipping` 3; `moq`, `product-info`, `certificates` 1 each |
| Staff A | 53 | 5 (all list previews or not opened, so **not counted**) | 2 | 7 | 39 | 0 in every type |
| Staff B (on leave since 2026-12-01; drafts go to Staff A) | 0 | 0 | 0 | 0 | 0 | 0 |
| Staff D | 3 | 0 | 0 | 0 | 3 (`welcome`) | 0 |
| Skincare | 1 | 0 | 0 | 0 | 1 (`holding-line`) | 0 |

Staff C detail: `shipping` 3 approved / 2 edited / 2 no answer (run 3); `moq` 1 / 1 (run 1);
`follow-up-nudge` 1 / 1 (run 0); `product-info` 1 (run 1); `certificates` 1 / 0 / 0 / 1 (run 1).
Her automatic Alibaba lines are not drafts and sit in `auto-replies.md`.

Staff A detail: 16 types logged, **7 of them not on FLOW §4a's list** (main to have her session
map them). Most "no answer" lines are drafts she never answered in the session because she
replies from WhatsApp directly, so her runs cannot move until her session compares what she sent
with the draft. One line was flagged for main: a draft written for one lead appears to have been
sent in a different lead's chat (list preview matched the draft, contact name differed).

<pet brand> (Staff E) is stopped and keeps no log.

## Also counted (window 2026-12-03 ~21:00 to 2026-12-04 ~13:30)

| Persona | ERP changes ended `expired` | ERP still waiting | 🔑 sign-in lines |
|---|---|---|---|
| Staff A | 0 labelled (6 replaced 3 minutes past their 24-hour mark; 6 replaced before expiry) | 17 (all level 1: new leads and follow-up notes; no R&D request) | 0 |
| Staff C | 2 (re-prepared) | 2 | 0 |
| Staff B | 0 (her leads went to Staff A's batch under the cover rule) | 0 | 0 |
| Staff D | 0 (no ERP changes) | 0 | 0 |
| Skincare | n/a (not a ERP brand) | n/a | 0 |

Notes for main: the 9 a.m. ERP batch kept the rule (ids over 18 hours old re-prepared before
the list went out; **0 confirmed and 0 discarded without a staff "yes"**), but ran 3 minutes too
late for one set, so re-prepare at about 09:00 next time. Two-level rule kept: every object
prepared was level 1. Cover rule kept: Staff A's session prepared Staff B's leads and still
needs Staff A's own yes. 9:00 sign-in round: SaleSmartly was signed out and logged in again by
three sessions; no 🔑 line anywhere.
