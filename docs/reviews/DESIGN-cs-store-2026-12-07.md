> Sanitized portfolio copy of AUTO-REPLY/Reviews/DESIGN-cs-store-2026-12-07.md, 2026-12-07.

# Design: the CS store, and how to move to it without stopping anything

Review session, 2026-12-07, at the owner's request ("Design the whole thing … we still want to
keep things currently running … a migration that doesn't clash with the current arrangement").
Nothing in this document has been built or changed yet.

## 0. Changes after the independent design review (2026-12-07, same day)

An independent tester read this design and the contract before anything was built. Verdict:
**no showstopper**; seven major faults, all in the first contract and all fixed in
`Store\SPEC.md` version 1.1. What changed in this plan:

| Change | Why |
|---|---|
| **The old files are kept for good, as an append-only journal** (rotated monthly after cut-over). The tool never rewrites or replaces one | Rewriting `follow-ups.md` would have erased each persona's own notes; and with a permanent journal the undo stays "one switch, five minutes" at every stage, also after cut-over |
| The watchdog and auto-revive keep using log-file age permanently, and also run the store's `health` | They must not depend only on the thing they watch |
| A claim checks every session's `claims.md` as well as the store, and shows the session any recent claim it could not match | Today a model spots "same customer, written differently"; exact matching alone would not |
| `check-start` always shows the master switch, the holidays, the weekly-report lock and the time since the last check | A session that has just been summarised must still see the switch |
| The browser lock stays on the lock files until every session has moved | Otherwise unmoved sessions would see the browser as free |
| The tool only counts approvals; main still decides when a type goes automatic | An import must never tip a type into automatic by itself |
| Sessions call a local copy of the tool (`C:CSStore\bin`), deployed from OneDrive with recorded checksums | A half-synced script must never run |
| Stage 1 starts on Tue 15 Dec, and the February dates move | No live step on a Monday; Chinese New Year (6–8 Feb) no longer falls inside a test week |
| Main reads the nightly comparison, including 24 Dec–3 Jan; a failing store raises an ALERT that main pushes to the owner | A fault must not go unnoticed at night or over the holidays |
| Each switch day rehearses the OFF switch once | The undo is proven, not assumed |
| One new sentence for hard rule 4 ("write only inside your own folder"): the tool, not the session, writes the store and the views; a session's input file goes in its own `store-in\` folder | The rule and the tool must agree |

Where sections below still describe the first version (generated views replacing files, the
watchers switching to the store), this table and SPEC 1.1 take precedence.

**Readers of the old files, and why each keeps working:** the watchdog and auto-revive (log
age: still written), the learning refresh and its compliance checks (run logs, auto-replies,
approvals: still appended, with detail lines), the weekly report (counts "AUTO-SENT" and "SENT …
approved" in run logs: those words are fixed in the contract), the 04:20 ad-leads PDF and the
22:00 enquiry summary (`leads.md`, `enquiries.md`: not touched before stage 4), the 9 a.m.
summaries, the Important questions session (`important-questions.md`: still appended), the
token report (transcripts only), other personas (`claims.md`, `my-customers.md`), and staff
opening files.

## 1. The decision in one page

**Today** every record is a line in a Markdown file: logs, claims, follow-ups, approvals,
customers. There are 230 files, 10.3 MB, growing about 0.3 MB a day. The largest log is 1.1 MB
after 16 days, which no session can read whole.

**Proposed:** keep Markdown for what people write and read (rules, answers), and move
everything that only grows or must be exact into one small database on this PC, reached through
one command that every session uses.

| Kind | Today | After |
|---|---|---|
| Rules (`FLOW.md`, `HOUSE-RULES.md`, the `CLAUDE.md` files) | Markdown | Markdown, with history moved to an archive |
| Answers (`learned.md`, `KNOWLEDGE.md`) | A few very large files | One small file per answer, plus a search index |
| Records (replies sent, approvals, assignments, logs) | Lines appended to files | Rows in the store |
| Working state (claims, follow-ups due, who owns a customer, browser lock) | Lines that several sessions read and write | Rows in the store, changed in single safe steps |
| Customers, leads, R&D requests | ERP, plus copies in Markdown | ERP stays the home; the store keeps only the chat-side notes and the ERP id |

**Why this is the scalable shape**

- A check asks for "what is due for me now" and gets a few rows. It no longer reads file tails.
- A claim or a browser lock is taken in one step that cannot collide. Tested today: eight
  sessions claiming one customer at the same instant, exactly one won.
- Counts (approvals in a row, replies per day, leads per ad) are computed, not read by a model.
- A new persona, brand or channel is a new row in a roster, not 30 edits in 20 files.
- Files stop growing. Readable Markdown copies are still produced for staff.

**What it costs**

- About four working days to build and test before anything live changes.
- Every check prompt changes once, one session at a time.
- The store becomes something every session depends on. Section 6 covers how that is contained.

## 2. What was tested today (feasibility)

| Question | Result |
|---|---|
| Is a database engine already on this PC? | Yes. Windows ships SQLite (version 3.53.4 here). No download, no install. |
| Can our scripts use it? | Yes, from a PowerShell script, the same way `token-report.ps1` works. |
| Speed | About 250 ms per command, including start-up. |
| Several sessions writing at once | Six writers, 300 rows each, at the same time: all 1,800 rows stored, integrity check clean. |
| Safe claims | Eight simultaneous claims on one customer: one "won", seven "lost". |
| Chinese, Malay, emoji, quotes, text that looks like code | Stored and read back exactly. |
| Full-text search (for answers) | Available. |
| A compiled program instead of a script | **Blocked by this PC's application-control policy.** The design therefore uses scripts only, and does not work around that policy. |

## 3. The design

### 3.1 Where things live

| Thing | Place | Why |
|---|---|---|
| The database file | `C:CSStore\store\cs.db`, on the local disk | A live database inside OneDrive gets corrupted by syncing |
| Hourly snapshots | `C:CSStore\store\snapshots\` (last 48 kept) | Fast restore |
| Backup every 4 hours | OneDrive, `AUTO-REPLY\Store-backups\` (7 days kept) | Owner, 2026-12-07: "instead of a daily backup, let's make a backup every 4 hours". `C:\` is not backed up, so this is the off-disk copy. Always a consistent copy (`VACUUM INTO`), never a plain copy of the live file, and each one is checked before it is kept |
| Daily restore test | Run by the tool on the first backup after 03:00 | The newest OneDrive backup is opened in a temporary folder, checked, and its row counts compared with the live store. A failure is reported by `health` and reaches the owner's phone through the watchdog |
| Readable exports | OneDrive, `AUTO-REPLY\Store\views\` | Staff can open the views |
| The tool and its tests | OneDrive, `AUTO-REPLY\Store\` (`cs.ps1`, `schema.sql`, `tests\`) | Versioned and backed up with the rulebook |
| The on/off switch | `AUTO-REPLY\Store\STORE-STATUS.md` | Same idea as `STATUS.md`: one place to turn it off |

### 3.2 One command, many verbs

Sessions never touch the database directly. They call `cs.ps1` with a verb.

| Verb | What it does | Replaces |
|---|---|---|
| `check-start` | One call that returns everything a check needs: time, office hours or not, the master switch, lock state, rule files changed since my last check, assignments for me, follow-ups due, other sessions' live claims, drafts awaiting approval | Six to eight separate reads per check (this is proposal P-4) |
| `claim`, `release` | Take or give up a customer, in one safe step; says who holds it if not me | Reading every persona's `claims.md` |
| `lock` | Take or release the shared browser for a short time, with an automatic expiry | The `browser-lock.md` files |
| `reply-log` | Record a message that was sent, why, and start its follow-up sequence | `auto-replies.md`, part of `follow-ups.md` |
| `followup` | List what is due, mark a step done, end a sequence | `follow-ups.md` |
| `approval` | Record a draft as approved, edited, rejected or unanswered; returns the current run for that type | `approvals.md` and the counting in the learning refresh |
| `assign` | Add a lead for a persona, mark it handled, list mine | `assignments.md` |
| `customer`, `enquiry`, `lead` | Who owns a customer, their stage, which ad they came from, their ERP id | `my-customers.md`, `enquiries.md`, `leads.md` |
| `question` | Add an unanswered question, record its answer | `important-questions.md`, `QUEUE.md` |
| `wa-send` | Queue a +86 reply, mark it checked by main, mark it sent | `whatsapp-web-sends.md`, `whatsapp-web-sent.md` |
| `log`, `check-end` | One line for the run log; sign-in 🔑 lines; needs-human flags | `run-log.md`, `check-log.md` |
| `cron` | Record each session's cron ids and when they expire | The upkeep reminders |
| `answer find` | Search the approved answers for a question (stage 5) | Reading `learned.md` sections |
| `report` | Totals for the weekly report, the approvals table, the token-saving checks | A model adding up lines |
| `health`, `backup`, `export`, `import` | Housekeeping | — |

### 3.3 Two safety rules built into the tool

1. **Customer text never travels on a command line.** A session writes what it wants to store
   into a small JSON file with its normal file tool, then calls the verb with that file. So a
   customer message cannot be read as a command, whatever it contains.
2. **Customer text comes back marked as a quote.** Every customer-written field is printed
   under a label and as `>` lines, as the rulebook already requires for saved conversations. The
   personal-data table in `Customer Service\CLAUDE.md` is applied when a row is written (emails
   and ID numbers are masked; phone numbers and short names are kept).

### 3.4 What is stored (tables)

| Table | One row is | Main fields |
|---|---|---|
| `roster` | A persona or support session | name, staff member, brand, folder, session id, browser, WhatsApp label, cover, active |
| `customers` | A customer on a channel | brand, channel, handle or phone, short name, owner, stage, ad key, ERP id |
| `claims` | A live claim | customer, persona, purpose, until |
| `locks` | A held lock | name, holder, until |
| `replies` | A message we sent | time, persona, customer, kind (automatic, approved, holding, template), text, rule or lever used, marked unread |
| `followups` | A follow-up sequence | customer, persona, next step, due time, status |
| `approvals` | A draft shown to staff | persona, type, outcome, draft text |
| `assignments` | A lead routed to a persona | time, persona, customer, reason, handled time |
| `questions`, `answers_given` | An open question and its answer | Q number, persona, question, status, who answered |
| `wa_sends` | A +86 reply in the queue | W number, text, approved by, checked by main, sent time |
| `events` | A log line | time, session, kind, summary |
| `crons` | A scheduled job | session, cron id, purpose, created, expires |
| `answer_index` | An approved answer (stage 5) | id, project, status, topic, text, source, searchable |
| `import_raw` | A line imported from an old file | file, line, text, parsed or not |

Every row carries the time in Malaysia time and UTC, and which session wrote it.

### 3.5 What staff and the owner see

- **Readable copies.** The tool writes Markdown views into `AUTO-REPLY\Store\views\<persona>\`
  (follow-ups, customers, replies, this month's log), refreshed after each change. They are
  marked "generated, do not edit".
- **Nothing changes in the chat.** Personas still show drafts and summaries in their own
  session; they just fetch the facts faster.
- **Later, optional:** a dashboard page built from the same data.

### 3.6 ERP

ERP remains the company's record for leads, customers and R&D requests. The store keeps the
chat-side working notes and the ERP id, so the daily ERP batch can be prepared by a query.
Nothing is written to ERP without the staff member's "yes", exactly as now.

### 3.7 Answers as small files (stage 5)

The biggest `learned.md` is 689 KB. Its usable answers are 63 KB; the rest is holding
triggers, never-say lists, tone notes and a changelog, and all of it is rewritten twice a day.

- Each answer becomes one small file: `AUTO-REPLY\Answers\<project>\<id>.md`, with a header
  (status: ready, holding or never; source; who approved; lever; date).
- `learned.md` becomes a generated index: one line per answer.
- The learning refresh changes only the files that changed, and its changelog goes to its own file.
- `cs answer find` returns the three to five closest approved answers for a question.

## 4. The migration: how nothing clashes

### 4.1 The five rules of the move

1. **Add first, remove last.** For weeks the store runs beside the Markdown files. Nothing is
   deleted until the store has matched the files for a full week.
2. **The tool writes both.** While a session is moving, each verb writes the store row **and**
   the same line in the old file. Every existing reader keeps working: the learning refresh, the
   weekly report, the Important questions session, other personas' claim checks, and the
   watchdog, which looks at when `run-log.md` was last written.
3. **One session at a time, quietest first.** Staff D, Skincare, WhatsApp check, Staff B, Staff A,
   Staff C.
4. **Change windows:** Tuesday to Thursday, 10:00–15:00, right after that session's check has
   run. Never on a Monday morning (weekend catch-up), a Friday (weekly report at 19:00, weekend
   ahead), a weekend, the day before a public holiday, or within 30 minutes of the 13:23 and
   20:23 learning refresh.
5. **Every step has a test to pass and an undo that takes under five minutes.** The undo is
   always the same: set `STORE-STATUS.md` to OFF for that session and it goes back to the files,
   which are complete because of rule 2.

### 4.2 Stages, dates and gates

Dates assume approval this week. A stage starts only when the gate before it is passed; if a
gate fails, the dates move and nothing else does.

| Stage | Dates | What happens | What the live system notices | Gate to pass |
|---|---|---|---|---|
| **0. Build** | Tue 8 – Fri 11 Dec | Build `cs.ps1`, the schema, the importer, the tests (each verb, many writers at once, a restore from snapshot). All on a test database. | Nothing | All tests pass; owner says go |
| **1. Shadow** | Tue 15 – Mon 21 Dec | Create `C:CSStore`. The importer copies the existing files into the store every 30 minutes, read-only, run by the watchdog script that main already runs (no new cron, no model tokens). A nightly report lists any line it could not read. | Nothing. No session is told. | Five days; 99% of lines parsed; restore tested; no effect on any check |
| **2. Pilot** | Staff D Tue 22 Dec; Skincare Wed 23 Dec; then **no new switches 24 Dec – 3 Jan** | These two sessions switch their check to `check-start` and the write verbs, in write-both mode. Their cron prompt is replaced by a shorter one. They keep running through the pause as a long soak. | Two sessions make fewer calls per check. Staff see no difference. | No missed check, no difference between store and files, no extra calls, through to Mon 4 Jan |
| **3. Roll-out** | WhatsApp check Tue 5 Jan; Staff B Wed 6 Jan; Staff A Thu 7 Jan; Staff C Tue 12 Jan; report sessions Wed 13 Jan | Same switch for each. Staff C's move is the moment to apply the two-level check (P-3) if the owner approves it. The report sessions start reading totals from `cs report`. | One session changes per window | All sessions writing both for five working days with no unexplained difference (to Wed 20 Jan) |
| **4. Cut-over** | Tue 26 Jan: claims and browser lock. Wed 27 Jan: follow-ups, approvals, assignments. Thu 28 Jan: replies, customers, enquiries, leads. Tue 2 Feb: log detail. | Sessions stop **reading** the old files for one kind of record per day and trust the store. The tool keeps appending to the old files as a journal, which from here is rotated monthly. The watchdog and auto-revive keep using log age and add the store's `health`. | Claims and locks stop colliding. Sessions stop reading big files. | Five clean working days (to Fri 12 Feb, not counting 8 Feb) |
| **5. Answers** | Tue 16 Feb: one small project first. Tue 23 Feb: the rest. | Answers split into small files; `learned.md` becomes an index; `answer find` goes live. The learning refresh produces both forms for a week. | Lookups get shorter | The index matches the old section 1 exactly |
| **6. Tidy** | Week of 2 Mar | Archive the journal files older than a month, move history out of the rule files, drive watchdog, auto-revive and the token report's name list from the roster. | — | — |

**Why no new switches from 24 December to 3 January:** Christmas and New Year fall there, fewer
staff are around to notice a problem, and main's own crons must be renewed by 1 January. The
shadow copy and the two pilot sessions keep running through it, in write-both mode, with the
off switch ready.

### 4.3 What a session's switch looks like (about ten minutes)

1. Main tells the staff member one line: "your bot is moving to a faster record system today;
   nothing changes for you."
2. Right after the session's check, main sends it the new check prompt and a short "Store"
   section for its instructions. The session replaces its own recurring cron with the new prompt.
3. The session runs one check in front of main. The review session compares the store row with
   the file line.
4. For 48 hours the nightly comparison is read each morning.
5. Undo at any point: main sets that session to OFF in `STORE-STATUS.md` and re-sends the old
   prompt (kept in `Store\old-prompts\`).

### 4.4 How the mixed period stays correct

- **Claims.** A moved session's claim is written to the store and to its own `claims.md`, so
  sessions that have not moved still see it. For the other direction, `claim` reads the
  unmoved sessions' `claims.md` tails itself before deciding. It is never weaker than today.
- **Browser lock.** The file locks stay in force until every session has moved (26 January).
- **The watchdog.** Unchanged until 2 February, because `run-log.md` is still written.
- **The learning refresh and reports.** They keep reading the files until stage 4, then the
  generated views, then the store.
- **Compaction.** The "Compact instructions" section gains one line: "I use the store tool
  (`cs.ps1`); my check prompt is in my cron."

## 5. Who does what

| Role | Does |
|---|---|
| Owner | Approves the design, the `C:CSStore` folder, and each gate |
| Review session | Builds and tests the tool; checks every switch; reads the nightly comparison; fixes the tool |
| Main | Owns `STORE-STATUS.md`; tells sessions and staff; runs the importer inside its watchdog job |
| Personas and support sessions | Call the verbs; fall back to the files if the tool fails |

## 6. Risks and how each is contained

| Risk | Containment |
|---|---|
| A bug in the tool affects every session | Pilot on two quiet sessions first; write-both for weeks; one switch turns it off; sessions fall back to the files on any error |
| The database is damaged | Hourly snapshots, a checked OneDrive backup every 4 hours, a restore test every day and one rehearsed in stage 0; during write-both the files are a second complete copy |
| The PC's application-control policy one day blocks the script route too | The tool reports the failure; sessions fall back to the files; nothing is bypassed |
| The importer misreads an old free-text line | The original line is always kept in `import_raw`; unparsed lines are listed, not dropped |
| A session forgets the new routine after a summary | The routine lives in its cron prompt and its instructions, not in chat memory |
| The disk fails | The store is rebuilt from the latest OneDrive backup (at most 4 hours old) plus the files |
| The schedule meets a busy week | Gates, not dates, decide; a stage simply waits |
| A new single point of failure | True, and accepted knowingly: today's "everything is a file anyone may overwrite" is replaced by one component with tests, backups, a health check every 30 minutes and a phone alert |

## 7. How this ties to the open proposals

- **P-4 (read less on every check)** is the `check-start` verb. It arrives with stage 2.
- **P-3 (two-level check for Staff C)** fits her switch on 12 January.
- **P-7 (one waker, not two)** and **P-12 a, b, c, f** (roster, safe browser lock, cron
  expiry warnings, log growth) are all delivered by stages 4 and 6.
- **P-10 (scan loses chats after a reload)** can use the store to remember the last scan.
- **P-11 (quotation tools)** is separate and unaffected.

## 8. What is needed to start

1. The owner's yes to this design and to stage 0 (build and test only; nothing live changes).
2. The owner's yes, before stage 1, to a new local folder `C:CSStore` and to main's watchdog
   job also running the importer.
3. A name for who reads the nightly comparison when the review session is not running (main is
   the natural choice).
