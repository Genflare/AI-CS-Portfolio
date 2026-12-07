> Sanitized portfolio copy of AUTO-REPLY/LEARNING.md, regenerated 2026-12-07.

# How AUTO-REPLY learns from the staff personas

The automatic persona never invents. It learns from what the staff personas and their humans are
actually doing, and it only **uses** what the owner has approved. Owner's instruction,
2026-10-22: keep the projects learning from the current services and update them frequently.

## Schedule

Twice a day, at about **13:20 and 20:20 MYT**, the main setup session refreshes every project's
`learned.md`. (Session cron jobs expire after 7 days, so recreate it weekly.)

The refresh agent runs on **Sonnet** (owner, 2026-11-04) and follows `HOUSE-RULES.md`. Tone
patterns in `learned.md` follow its section 1 (customer first, elegant no, 情绪价值).

## Sources → project

| Project | Read from (read-only) |
|---|---|
| `OEM/Alibaba Enquiries` | `Customer Service/Staff C/`: entries for the Alibaba channel |
| `OEM/Social Media Enquiries` | `Customer Service/{Staff A,Staff C,Staff B}/` (WhatsApp, SaleSmartly, Instagram, Messenger, TikTok DM) and `Customer Service/_Shared/learning/*.md` |
| `OEM/Sales Platform Enquiries` | `Customer Service/Staff D/`; also Staff C's Duoke notes for the **<OEM store>** and **<second store>** stores (<second store> = <OEM brand> under another name) |
| `<pet brand>` | `Customer Service - Pet Brand/` (Staff E) and Staff C's Duoke notes for **<pet brand>** stores |
| `Skincare` | `Customer Service - Skincare Brand/` and Staff C's Duoke notes for **<skincare store>** stores |
| `Others` | anything for other stores (e.g. a store the owner has not assigned yet) |

In each persona folder, read: `KNOWLEDGE.md` (Approved and Pending sections), `style-guide.md`,
`question-log.md`, `run-log.md` (latest entries), `training/examples.jsonl` and new files under
`conversations/` since the last refresh. Brand folders: also `_Shared/COMPANY-KNOWLEDGE.md`.

## What goes into `learned.md` (per project)

1. **Usable answers**: items **approved by the owner**, copied exactly with their source ID
   (e.g. `PR-C-0001`, COMPANY-KNOWLEDGE section), plus **CS-taught** answers from
   `Important Questions/ANSWERS.md` (general ones only, with the Q number and who answered), plus
   **"auto-ready (staff-proven)"** answers: the same CS staff member gave substantially the same
   answer 3+ times in the last 30 days with no correction (FLOW §3a). Prices, MOQs and policy
   notes are included when they're the staff's general figures; never refunds/compensation,
   payment confirmation, or health/expiry/safety claims. Note the evidence (dates, how many
   times). Remove an answer here as soon as staff correct it.
   **Owner ruling 2026-10-29 (superseded 2026-12-02; owner, 2026-12-07:
   "No, usable once taught"):** new CS-taught and staff-proven answers are usable as FLOW §3a
   says; they no longer wait for the owner. Never-ready topics stay never-ready.
   **Owner rulings 2026-11-02 (these two count as owner-approved, and only as scoped here):**
   (a) Staff C's DRC price list (ST-C-0002, A30, O1) is usable by all <OEM brand> sessions, the hold
   is lifted: the list as written, in "bags"; no stock claim, calculated total, order confirmation
   or other figure. Not on marketplace store chats (those buyers pay the listing price). (b) Staff D's sensitive-skin reply (PR-D-0007) is usable
   in office hours on her Shopee, Lazada and TikTok Shop stores only, for the Oryza series and
   Starlight; it may be reworded per VOICE.md, but the meaning can't change and nothing may be
   added (owner, 2026-12-07: "Meaning only, reworded"; was "word for word"); a buyer with a skin
   reaction is still escalated. Off-hours and Skincare
   WhatsApp keep their existing rule.
   **Owner ruling 2026-11-03 (Halal depends on the factory):** <factory A>'s regular range (food
   supplements etc.) is Halal certified, so PR-C-0012 stays usable for those. **<factory B> is a separate
   factory without Halal certification**; it makes traditional supplements and the like. So the
   answer depends on what the customer wants made. Automatic replies (main session's reading):
   say Halal only for <factory A>'s regular range; for traditional supplements, anything <factory B> would
   make, or when it's unclear which factory, never claim Halal: holding line and hand to staff.
   The staff decline recorded under Q-0052 stands.
2. **Holding-line triggers**: questions seen often that have **no** approved answer yet. The bot
   answers these with a holding line and flags them. List them with counts, so the owner can see
   what to approve next.
3. **Tone and phrasing**: patterns from the style guides, marked `confirmed` or `observed`. Only
   confirmed patterns are used for automatic replies.
4. **Never say**: wrong or risky things staff have said (e.g. "safe to eat after expiry", or
   conflicting MOQs) until the owner rules on them, plus the can't-say lists.
5. **Changelog**: date, what was added or removed, and why.

## Source priority: the CS staff come first (owner, 2026-10-22)

The customer service staff have the best and most up-to-date knowledge. Knowledge files follow
them, not the other way round:
1. **Explicit owner rulings** (e.g. "never say safe after expiry") always stand.
2. **What the CS staff do and say now**, in their chats and in their persona sessions (their
   replies, their corrections to drafts, their latest quotations). This is the authority for
   facts, prices, timelines and wording.
3. **Approved knowledge files**: update them to match (2) on every refresh. Note each change in
   the changelog, and propose a `PR-…` update for the owner only when it changes a policy or a
   standing rule (MOQ, pricing policy, refunds, claims).
4. **Older files and templates**: lowest priority; flag them when they've fallen behind.

## Authority for prices and project details (owner, 2026-10-22)

- **Prices:** Staff A's chats and quotations are the source of truth, and this learning refresh
  is the authority that keeps the playbooks current. When Staff A's latest quotation uses a
  different price than the approved price list (PR-C-0015), update section 1 to the newer price
  and note it in the changelog (old → new, which quotation, date). If it looks like a
  customer-specific deal (discount, special tier), keep the list price and note the exception.
- **Lead times and MOQs:** these depend on the project and the customer. Learn the per-chat
  context ("what staff told this customer"); don't promote one customer's figure to a general
  rule. The MOQ table stays the default.

## Collecting automatic replies (auto mode ON since 2026-10-22)

On every refresh, copy new entries from each persona's `auto-replies.md` (and holding lines) into
the matching project's `AUTO-REPLY/<project>/auto-replies.md`, and note in that project's
`learned.md` changelog any automatic reply a staff member corrected afterwards. A correction is
a strong signal: move the item to "Never say / needs owner" until the owner rules on it.

## Adding up the approval logs (owner: "Start Phase 1", 2026-12-02)

On every refresh, read each persona's `approvals.md` (FLOW §4a) and rewrite
`AUTO-REPLY/APPROVALS.md`: one table per persona with, per type, approved / edited / rejected /
no-answer totals and the **current run of unchanged approvals** (counting back from the newest
line until an edit or rejection). List at the top every type whose run is 10 or more as
"automatic now (10 in a row)", and every excluded type that reached 10 as "excluded, stays with
staff". Also count, per persona, ERP changes in `erp-pending.md` that ended
`expired`, and sign-in 🔑 lines in `run-log.md`. Main reports these to the owner; the refresh
never makes anything automatic.

## Keeping the after-hours playbooks current (owner, 2026-10-23)

Each project's `AFTER-HOURS.md` (FLOW §8) says which details to gather and how to word the
questions. On every refresh, compare it with what staff actually asked and quoted in the latest
chats: add details staff keep asking for, drop ones they never need, and copy their phrasing
when it's better. Note each change in the playbook's changelog. Staff practice wins, as in
"Source priority". After a weekend, also review every after-hours conversation: details
collected versus what staff still had to ask on Monday, and anything staff corrected.

**Holding lines** (owner, 2026-10-23): write the day as `[on Monday / tomorrow]` /
`[hari Isnin / esok]` / `[星期一 / 明天]` (meaning in `CLAUDE.md` rule 2), never "from 9 a.m.".

## Promoting "awaiting owner" items (owner, 2026-12-07: "No, usable once taught")

Since the 29 Oct limit is retired, the refresh may move an item from "awaiting owner" to
**usable answers** only if **all** of these hold. Otherwise it stays where it is.
- It is **CS-taught** (a staff answer recorded in Important Questions `ANSWERS.md` as general,
  or a "remember: …" a staff member gave their persona) or **staff-proven** (the same answer
  given 3+ times in 30 days and never corrected).
- It is **general**, not one customer's deal, price, quantity, date or shipping figure.
- It is **not a never-ready topic**:
  - refunds, returns or compensation;
  - payment confirmation, beyond FLOW §5a;
  - bank or wallet details;
  - health, disease, expiry or safety claims, unless already approved under HOUSE-RULES §4.1;
  - anything on a never-say list.
- It has **no conflict**: no later staff correction, no contradiction with COMPANY-KNOWLEDGE,
  QUOTING or an owner ruling, and nothing marked "⚑ owner to confirm".
- Every promoted item keeps its source ID and gets the tag `promoted 2026-12-07 rule`. The
  refresh lists the promoted items in its report, so main can show the owner, and anything the
  owner rejects goes back.

## The refresh brief (main's cron prompt and agent brief)

The Sonnet agent follows only the steps its brief names. From 2026-11-09 to 11-13 the
auto-replies collection was skipped because the brief left it out. So every brief must list
these steps by name, each time:
- usable answers, holding triggers, tone, never-say;
- copying the auto-replies logs;
- updating the AFTER-HOURS playbooks;
- the estimates check against QUOTING;
- copying the levers notes and counting lever uses;
- the compliance checks: retired lines, waits, unread marks, ownership, workarounds, ERP;
- rebuilding APPROVALS.md;
- the changelog line.
It must also give the time of the previous refresh.

## Rules for the refresh

- Read-only on every `Customer Service…` folder; write only inside `AUTO-REPLY/`.
- Personal data rules apply: no buyer names beyond short names, no phone numbers in examples
  unless needed, no addresses, emails or payment details.
- Keep `learned.md` short: a playbook the bot can follow, not a transcript dump.
- If a source contradicts an approved item, move the item to "Never say / needs owner" and note
  it in the changelog.
- The refresh never turns a project on and never contacts customers.
