> Sanitized portfolio copy of AUTO-REPLY/Store/SPEC.md, 2026-12-07.

# CS store: the contract (version 1.1, for stage 0 to stage 3)

This file says exactly what `cs.ps1` does. The builder builds to it, the tester tests against
it, and the sessions' prompts are written from it. Design and migration plan:
`..\Reviews\DESIGN-cs-store-2026-12-07.md`.

## 0. What changed in 1.1 (after the independent design review, 2026-12-07)

The reviewer found no showstopper and seven major faults in version 1. All are fixed here.

| # | Fault in version 1 | Rule in 1.1 |
|---|---|---|
| 1 | Regenerating `follow-ups.md` would erase each persona's own history | **The tool never rewrites or replaces any old file. It only appends.** Follow-up state lives in the store; active sequences are seeded at the switch (`followup seed`) |
| 2 | Exact-match keys would miss a claim that a model catches today | Canonical keys are enforced, **and** `claim` prints other sessions' recent claim lines for the session to judge |
| 3 | A session falling back to files could have its claim missed | `claim` reads **every** session's `claims.md` tail, whatever its mode, until stage 4 |
| 4 | `check-start` hid the master switch from a session that had just been summarised | `check-start` always prints the switch rows, the holiday lines, the report lock and the time since the last finished check |
| 5 | The importer would re-read lines the tool itself appended and double the approval count | Every appended line is registered at write time; the tool only counts, it never declares a type automatic |
| 6 | `lock acquire` had no old-file line, so unmigrated sessions would see the browser as free | `lock acquire` and `lock release` are refused before stage 4; only `lock status` works |
| 7 | After cut-over, undo would take hours | **Appending to the old files is permanent** (they become a journal, rotated monthly after cut-over). The watchdog and auto-revive keep using file age |

## 1. Fixed constraints

- **Windows PowerShell 5.1 only.** No compiled programs on disk (the PC's application-control
  policy blocks them, and we do not work around it): `Add-Type -TypeDefinition` in memory only,
  never `-OutputAssembly`. No installs, no modules from the internet.
- **Database:** the SQLite that ships with Windows (`winsqlite3.dll`) through P/Invoke. Working
  sample: `poc\db.cs`, `poc\poc.ps1`. When calling a C# `params string[]` method from
  PowerShell, cast with `[string[]]@(...)`.
- **Script files are ASCII-only.** Build any non-ASCII character in code.
- **Text the tool writes** is UTF-8 without BOM, `\n` line endings.
- **Local time is Malaysia time (UTC+8).** Store local text (`yyyy-MM-dd HH:mm:ss`) and UTC.
- **The tool never rewrites, replaces, truncates or inserts into an old file.** It appends one
  line with `[IO.File]::AppendAllText(path, text, UTF8 no BOM)`, retrying up to 5 times on a
  sharing error. The only files it replaces whole are its own generated views in
  `AUTO-REPLY\Store\views\`.
- **Customer text never goes on a command line.** All content arrives in a JSON file (`-In`).
- **Customer text is printed as a quote.** Any field a customer wrote or chose (message text,
  profile name, shop name) is printed on its own lines, each starting with `> `, under a label.
  It is never printed inline and never interpreted.
- **Every field is made safe before it is appended to a file:** line breaks become ` ⏎ `,
  control characters are removed, the middle dot `·` inside a field becomes `•`, and `|`
  becomes `¦`. So no field can forge a second line or a second column.

## 2. Invocation

```
powershell -NoProfile -ExecutionPolicy Bypass -File "C:CSStore\bin\cs.ps1" <verb> [<action>] -Me "<session name>" [-In "<json file>"] [-Store "<dir>"] [-Root "<dir>"]
```

Sessions call the **deployed local copy** in `C:CSStore\bin\`. The source is
`<Root>\AUTO-REPLY\Store\`. `cs.ps1 deploy` (Review only) copies the source files there and
records each file's SHA-256 in the store; `health` reports a mismatch.

| Parameter | Meaning | Default |
|---|---|---|
| `<verb> [<action>]` | See section 5 | — |
| `-Me` | The calling session's roster name (`Staff A`, `Staff B`, `Staff C`, `Staff D`, `Skincare`, `WhatsApp check`, `Main`, `Weekly report`, `Important questions`, `Token report`, `Review`) | required except for `health` |
| `-In` | Path of a UTF-8 JSON file with the verb's fields (BOM tolerated). Sessions write it in their **own** folder as `store-in\<verb>-<random>.json`. The tool deletes it after reading it successfully | — |
| `-Store` | Folder holding `cs.db` and `snapshots\` | `C:CSStore\store` |
| `-Root` | The OneDrive company folder | `<OneDrive>` |

**Output.** First line is `OK <verb>` or `ERR <code> <message>`. Exit code 0 for OK, 2 for
`ERR store-off` and `ERR not-yet`, 1 for a fault. Then `key: value` lines or simple rows. A
list is capped at 20 rows and ends with `+N more` when cut.

**Errors.** Unknown session, missing field, bad JSON, database busy for more than 8 seconds,
or any exception: `ERR <code> ...`, exit 1, nothing half-written (each verb is one transaction;
file appends happen after the commit). If an append fails after the commit the verb still
returns OK with a line `warn: file-append-failed <file>` and an `events` row of kind `fallback`.

**What a session does on exit 1 or 2:** it carries on with the old files for the rest of that
check, exactly as it works today, and on its next successful call reports it with
`log` kind `fallback`. This is why the file steps stay in every session's instructions.

## 3. The switch: `STORE-STATUS.md`

In `<Root>\AUTO-REPLY\Store\STORE-STATUS.md`. Only main edits it.

```
global: ON
Staff D: WRITE-BOTH
Skincare: OFF
```

| Value | Meaning |
|---|---|
| `global: OFF` | Every session verb answers `ERR store-off`, exit 2. `health`, `import`, `backup`, `report`, `export`, `deploy`, `roster` still work for Main and Review |
| `<session>: OFF` (default for any session not listed) | Same refusal, for that session only |
| `<session>: WRITE-BOTH` | Each write verb writes the store row, then appends the matching line to the old file (section 6) |
| `<session>: STORE` | Reserved for stage 4. Until the contract is revised for stage 4 it behaves exactly like WRITE-BOTH, plus `lock acquire` and `lock release` are allowed |

Read the file with up to 3 retries 250 ms apart. Missing or still unreadable means `global: OFF`.

## 4. Roster

`<Root>\AUTO-REPLY\Store\roster.json`, loaded into the `roster` table by `cs.ps1 roster sync`.

```json
[{ "name": "Staff D", "kind": "persona", "staff": "Staff D", "brand": "<OEM brand>",
   "folder": "Customer Service\\Staff D", "session_id": "<session:Staff D>", "log_file": "run-log.md",
   "log_order": "append", "cover": "Staff C", "active": true }]
```

`log_order` is `append` (newest at the bottom) or `prepend` (newest at the top: only the
WhatsApp check's `check-log.md`). The tool never writes to a `prepend` file.

## 5. Verbs

### Keys
A customer is `platform` + `customer`.
- `platform` must be one of: `whatsapp`, `messenger`, `instagram`, `tiktok`, `webchat`,
  `telegram`, `email`, `alibaba`, `duoke`, `shopee`, `lazada`, `tiktok-shop`. Anything else is
  `ERR bad-platform`. An optional `shop` field carries the store or account name.
- `customer` is the phone number with every digit (country code included) or the platform's own
  handle or username. A value with a `…` or `*` mask, or shorter than 3 characters, is
  `ERR bad-customer`.
- Comparison: case-insensitive, trimmed, inner spaces collapsed; a value that is at least 70%
  digits is compared on its digits only.
The original spelling is stored and printed (as a quote).

### `check-start`
No input. Returns, for `-Me`:
- `now`, `weekday`, `office_hours_by_clock: yes|no` (Mon–Fri 09:00–17:00 only);
- `switch`: from `<Root>\AUTO-REPLY\STATUS.md`, **always** the line that starts `**Global:`, the
  line that starts `**Conversation mode:`, every row of the `| Project | Status |` table (first
  two columns only), and every line under `**Public holidays**` up to the next heading. These
  are printed as found; the session applies holidays itself. Then `STATUS.md changed since my
  last check: yes|no`;
- `rules_changed`: which of `FLOW.md`, `HOUSE-RULES.md`, `VOICE.md`, my own `CLAUDE.md` and my
  brand `CLAUDE.md` have a different hash from my last `check-start` (names only);
- `report_lock`: the single line of `<Root>\AUTO-REPLY\Weekly Report\report-lock.md`;
- `locks`: any `browser-lock.md` (in `Customer Service - Skincare Brand\Skincare\`) that says
  `LOCKED until <future time>`, and live store locks;
- `last_check_end`: my last `check-end` time and `minutes_since`; `catch_up: yes` when that is
  more than 45 minutes (FLOW §6a);
- `assignments`: unhandled assignments for me (id, time, kind, customer as a quote, text as a quote);
- `followups_due`: my follow-ups with `due_at <= now` (id, platform, customer, step);
- `claims_recent`: claims by other sessions in the last 10 minutes, from the store and from the
  file tails (see `claim`), as quoted lines;
- `approvals_waiting`: my drafts recorded as `shown` and not yet answered;
- `crons_expiring`: my crons within 5 days of their 30-day expiry;
- `store_notes`: a count of my `fallback` events in the last 24 hours, if any.
Also records the check start in `events`.

### `claim` and `release`
In: `{ "platform": "...", "customer": "...", "shop": "...", "purpose": "auto-reply", "minutes": 10 }`.
1. Read the last 60 lines of **every** roster session's `claims.md` (all modes). Keep lines
   whose leading time is within `minutes`. A line that is my own is ignored.
2. If one of those lines, after the key comparison above, names the same platform and
   customer: `result: LOST held_by: <session> seen_in: file`.
3. Otherwise, in one statement, insert my claim only if no other session holds a live store
   claim on that key. `result: WON until <time>` or `result: LOST held_by: <session> until <time>`.
4. If WON and step 1 found recent lines by other sessions that did not match, add
   `check_these:` followed by those lines as quotes, and the sentence `If any of these is this
   same customer, run release and back off.` This keeps the judgement a model makes today.
A second claim by the same session while its own claim is live is `WON` (renewed).
`release` ends my claim early and appends a release line.

### `lock`
`lock status`: live store locks, the Skincare `browser-lock.md` line and the weekly `report-lock.md`
line. `lock acquire` and `lock release` answer `ERR not-yet`, exit 2, unless the session's mode
is `STORE`. Until stage 4, sessions keep using the lock files exactly as today.

### `reply-log`
In: `{ "platform", "customer", "shop", "kind": "automatic|holding|template|approved|other",
"text": "<exactly what was sent>", "why": "<rule or answer used>", "lever": "payments",
"unread": true, "followup": true }`.
Writes a `replies` row. If `followup` is true (the default), closes any active follow-up
sequence for that customer and starts a new one at step 1, due 1 minute after the send.
Output: `reply_id`, `followup_id`, `next_due`.

### `followup`
The five steps wait 1, 2, 5, 15 and 30 minutes. Each wait is counted **from when the previous
step was done** (FLOW §6d), not from the original send.
- `followup list`: my active sequences. `followup due`: those due now.
- `followup done` In: `{ "id": 12, "result": "no-reply|customer-replied|handed-to-staff|ended" }`
  (or `platform` + `customer`). `no-reply` moves to the next step, due `<now> + <next wait>`, or
  closes the sequence after step 5. Any other result closes it.
- `followup seed` In: `{ "items": [ { "platform", "customer", "step": 3, "due": "2026-12-22 10:41" } ] }`:
  registers sequences that were already running when the session switched. Used once.

### `approval`
In: `{ "platform", "customer", "type", "outcome": "shown|approved|edited|rejected|no-answer",
"note": "...", "draft": "..." }`.
- `type` must be one of FLOW §4a's list: `welcome`, `price-estimate`, `moq`, `lead-time`,
  `shipping`, `sample`, `payment-details`, `catalogue`, `follow-up-nudge`, `product-info`,
  `certificates`, `holding-line`, `meeting`, `complaint`, `other`. Anything else is `ERR bad-type`.
- `shown` records a draft waiting for an answer; a later call with the same customer, platform
  and type and another outcome closes it.
- Output: `run: <n>` for (me, type): the number of `approved` outcomes counting back from the
  newest, stopping at the first `edited`, `rejected`, **or imported line that could not be
  parsed**; `no-answer` and `shown` are skipped. Rows imported from the old file count like any
  other row.
- The tool only counts. It never says a type is automatic and never changes what a session may
  send. Main decides that, as FLOW §4a says.

### `assign`
- `assign add` (WhatsApp check and Main) In: `{ "to", "kind": "rotation|handle|note|template",
  "platform", "customer", "text" }`. Store row only: the WhatsApp check keeps writing
  `assignments.md` itself, as today, because that file is newest-first.
- `assign list`: unhandled assignments for me, from the store (the importer mirrors
  `assignments.md` every 30 minutes, and `assign list` runs that import for this one file first).
- `assign handled` In: `{ "id": 7, "note": "..." }`.

### `log` and `check-end`
`log` In: `{ "kind": "note|needs-human|signin|error|fallback|sent-approved", "summary": "...", "site": "Shopee" }`.
`check-end` In: `{ "summary": "<one line>", "new": 0, "sent": 0, "flagged": 0, "details": ["<line>", "<line>"] }`.
Both write `events` rows. `details` are extra lines, each stored and appended as its own line,
so the run log keeps the detail the learning refresh and the weekly report read today.

### `question`
`question add` In: `{ "platform", "customer", "question": "..." }` → `questions` row, status
`open`, returns its id. `question answered` In: `{ "id": 4, "q_number": "Q-0123", "note": "..." }`.

### `cron`
`cron register` In: `{ "cron_id", "purpose", "schedule", "recurring": true }`. `cron list`.
`cron remove` In: `{ "cron_id" }`.

### Housekeeping (Main and Review only)
- `health`: opens the database, runs `PRAGMA quick_check`, and reports: the switch, the age of
  the newest local snapshot and offsite backup, the result of the last restore test, the
  importer's last run, deployed-file hash mismatches, and **per session the number of
  `fallback` events and failed appends in the last 24 hours**. One line starts `ALERT` for each
  thing main should push to the owner. Exit 1 on any ALERT.
- `backup` (owner, 2026-12-07: "instead of a daily backup, let's make a backup every 4
  hours"). A backup is always a consistent copy made with `VACUUM INTO`, never a plain file
  copy of the live database.
  - `backup local`: `VACUUM INTO` `<Store>\snapshots\cs-yyyyMMdd-HHmm.db`; keep the newest 48.
  - `backup offsite`: make a local snapshot, open it and run `PRAGMA quick_check`, then copy it
    to `<Root>\AUTO-REPLY\Store-backups\cs-yyyyMMdd-HHmm.db` (copy to a `.tmp` name in that
    folder, then rename). Delete offsite backups older than 7 days. Print the file name, its
    size and each table's row count.
  - `backup auto`: the one command the watchdog job runs every 30 minutes. `backup local` if
    the newest local snapshot is older than 55 minutes; `backup offsite` if the newest offsite
    backup is older than 3 hours 55 minutes; once a day, on the first offsite backup after
    03:00, also `backup verify`. It also regenerates the views (`export`) at most once every 30
    minutes. Otherwise it prints `nothing due`.
  - `backup verify`: the restore test. Copy the newest offsite backup to a temporary folder,
    open it, run `PRAGMA integrity_check`, and compare each table's row count with the live
    database (the backup may only be behind, never ahead). Print `restore test: PASS` or
    `FAIL <reason>`; exit 1 on FAIL. The result is stored for `health`.
- `restore` In: `{ "snapshot": "<file>", "to": "<path>" }`: copies a snapshot or offsite backup
  to a new path and checks it. It never overwrites the live database. Putting a restored file
  in place is a manual procedure in `README.md`: `global: OFF`, wait one minute, rename the
  damaged file, move the restored file in, `health`, `global: ON`.
- `import`: reads the old files of every roster session read-only and loads new lines into
  `import_raw` (file, line number, text, hash), parsing what it can into `claims`, `replies`,
  `approvals`, `assignments` and `events` with `source = 'import'`. A line whose hash is
  already in `import_raw` for that file is skipped. Never writes to any old file.
- **Every line the tool appends to an old file is registered in `import_raw` at the moment it
  is written** (`parsed = 2`, linked to its store row), so `import` never loads it again.
- `report approvals`: per session and type, totals and current run.
  `report diff`: for sessions in WRITE-BOTH, every store row written by the tool in the last 24
  hours whose file line is missing, and every file line added in the last 24 hours that the
  tool did not write (a sign the session fell back, or wrote by hand).
- `export`: regenerates `<Root>\AUTO-REPLY\Store\views\<session>\*.md` (marked "generated, do
  not edit").
- `deploy`, `roster sync`.

## 6. WRITE-BOTH: the line each verb appends to the old file

`<t>` is `yyyy-MM-dd HH:mm`; ` · ` is the middle dot U+00B7 with a space each side. Every field
is made safe first (section 1). All lines are **appended**; the tool never inserts.

| Verb | File (in the session's folder) | Appended line |
|---|---|---|
| `claim` (WON) | `claims.md` | `<t> · <platform> · <customer> · <Me>` |
| `release` | `claims.md` | `<t> · <platform> · <customer> · released by <Me>` |
| `reply-log`, kind automatic, holding or template | `auto-replies.md` | `<t> · <platform> · <customer> · sent: "<text>" · why: <why>`, then ` [LEVER:<lever>]` if given, then ` → unread` if `unread` is true |
| `reply-log`, kind automatic, holding or template | the roster `log_file` | `- <t> · AUTO-SENT · <platform> · <customer> · <why>` |
| `reply-log`, kind approved | the roster `log_file` | `- <t> · SENT (approved by staff) · <platform> · <customer>` |
| `reply-log` (when a sequence starts) and `followup done` | `follow-ups.md` | `<t> · <platform> · <customer> · follow-up step <n> of 5 due <HH:mm>`, or `… · follow-up ended: <result>` |
| `approval` (not `shown`) | `approvals.md` | `<t> | <customer> | <platform> | <type> | <outcome> | <note>` (outcome `no-answer` is written `no answer`) |
| `log`, `check-end` | the roster `log_file`, only if `log_order` is `append` | `- <t> · <summary>`, then one `  - <detail>` line per detail. `signin`: `- <t> · <key emoji> Sign-in needed: <site> · <summary>`. `needs-human`: `- <t> · ⚠ Needs human: <summary>`. `fallback`: `- <t> · store fallback: <summary>` |
| `question add` | `important-questions.md` | `- <date> · <platform> · <customer> · "<question>" · open` |
| `assign add`, `assign handled`, `cron …`, `followup seed` | — | No file line |

The weekly report counts "AUTO-SENT" and "SENT … approved" in run logs (its `FORMAT.md`), which
is why those two words are fixed.

## 7. Tables (schema version 1)

`meta(key, value)` · `roster` · `file_seen(session, file, hash, seen_at)` ·
`claims(id, key, platform, customer, shop, session, purpose, created_at, until_at, released_at, source)` ·
`locks(name, session, until_at)` ·
`replies(id, at, session, platform, customer, shop, key, kind, text, why, lever, unread, source)` ·
`followups(id, session, key, platform, customer, reply_id, step, due_at, status, closed_at, result)` ·
`approvals(id, at, session, platform, customer, key, type, outcome, note, draft, source)` ·
`assignments(id, at, to_session, kind, platform, customer, key, text, handled_at, handled_note, source)` ·
`questions(id, at, session, platform, customer, question, status, q_number)` ·
`events(id, at, session, kind, summary, site, source)` ·
`crons(session, cron_id, purpose, schedule, recurring, created_at, expires_at)` ·
`backups(id, at, kind, file, bytes, verify_result)` · `deployed(file, sha256, at)` ·
`import_raw(id, session, file, line_no, hash, text, parsed, row_table, row_id, imported_at)`.

Pragmas on every open: `journal_mode=WAL`, `synchronous=NORMAL`, `busy_timeout=8000`,
`foreign_keys=ON`. Schema changes go through numbered migrations recorded in `meta`.

## 8. Tests that must exist (`tests\run-tests.ps1`, no extra modules)

All tests run against a **sandbox**: a temporary `-Store` and a temporary `-Root` holding
made-up fixture files that imitate the real layouts. No test reads or writes a live session
file, `C:CSStore`, or the real `Store-backups` folder.

1. Every verb: happy path, each missing field, bad JSON, unknown session, bad platform, masked
   customer, bad approval type.
2. The switch: OFF, WRITE-BOTH, missing file, a file locked by another process for 400 ms.
3. Claims: 8 processes at once on one key → exactly one WON. A claim found only in another
   session's `claims.md` blocks, whatever that session's mode. Phone numbers written
   differently match. Legacy-shaped lines (free-text customer, masked number, extra fields)
   that do not match are returned under `check_these`.
4. Locks: `status` shows the legacy files; `acquire` is refused in WRITE-BOTH.
5. Follow-ups: each wait counted from the previous step's done time; a late step; a new reply
   restarts the sequence; each result; `seed`.
6. Approvals: the run counter across approved / edited / no-answer / an unparsed imported line.
7. WRITE-BOTH: every line in section 6, byte for byte, UTF-8 without BOM, appended only (the
   file's earlier bytes are unchanged); Chinese, Malay, emoji, quotes, backticks, `$()`, `'@`,
   a line that is only `'@`, text with newlines, a customer name containing ` · ` and `|`.
8. Hostile input: SQL fragments, 100,000 characters, control characters, a name that tries to
   forge a sign-in line.
9. Import: run twice → no duplicates; a file that grows between runs; a malformed line kept
   with `parsed = 0`; **lines appended by the tool are not imported again and the approval run
   does not change after an import**.
10. Backup: `local`, `offsite`, `auto` (nothing due; local due; offsite due; the daily verify),
    retention (48 local, 7 days offsite), `verify` passing and failing (a deliberately damaged
    copy), `restore`, and writes from another process while a backup runs.
11. Six processes writing 300 mixed rows each at once → all present, `integrity_check` ok.
12. Speed: the median of 20 `check-start` calls is under 1.5 seconds.
13. `check-start` always prints the switch rows and holiday lines, also when nothing changed.
14. Fallback: a failed append is reported, counted by `health`, and listed by `report diff`.
15. The `-In` file is deleted after a successful call and kept after a failed parse.
