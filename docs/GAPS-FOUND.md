# Gaps found while preparing the rulebook package

> **Resolved on 2026-12-07.** Every item below was written into the live rulebook the same day.
> - **Infrastructure:** a new INFRASTRUCTURE.md covers gaps 1, 3, 4, 5, 6, 8, 9, 11 and 12, the
>   session registry and the schedules. This package's ARCHITECTURE.md is the sanitized copy.
> - **Gap 2:** HOUSE-RULES §4.18, the Telegram ruling.
> - **Gap 7:** STATUS shows <pet brand> as stopped.
> - **Gap 10:** LEARNING.md "The refresh brief".
> - **All six contradictions:** fixed in FLOW, CUSTOMER-JOURNEY, SIGN-IN-ROUND, CS-CLAUDE,
>   channels.md, the checks README and the second-brand persona file.
> - **Still open, for the owner:** who reads email enquiries in Outlook.
>
> The rulebook copies in `rulebook/` were taken just before these fixes.

Durable facts about how the system runs that are **not written in any rulebook file** in
`rulebook/` (HOUSE-RULES, CLAUDE, STATUS, FLOW, VOICE, LEVERS, ERP, LEARNING, CUSTOMER-JOURNEY,
SIGN-IN-ROUND, APPROVALS, QUOTING, AD-DAILY-RULES, CS-CLAUDE, the three `_Shared` READMEs,
channels.md and the persona files). Each item says what it is and where it was seen. Nothing here
is new policy; it is only what already exists elsewhere. A short list of contradictions between
rulebook files follows at the end.

"Main's memory notes" means the main session's own index of owner rulings, kept outside the
rulebook.

## Gaps

1. **The Weekly Report session's Telegram duties.** Besides the Friday 19:00 report, it sends a
   Monday 08:30 "attention" message, answers @mentions in one team Telegram group (office hours
   hourly at :48; off-hours every 4 hours at 02:48, 06:48, 10:48, 14:48, 18:48, 22:48), posts the
   daily ad-leads PDF to the "Bot Discussion" group each morning, and since 2026-11-18 posts a
   22:00 "ENQUIRY SUMMARY" text there. It does this through the Telegram **desktop app with
   computer use**, and checks first whether someone is using the PC (cursor moved → skip). The
   rulebook only mentions this session's Friday lock (FLOW §6e) and its model (HOUSE-RULES §2).
   *Seen in:* `AUTO-REPLY/Weekly Report/TELEGRAM.md` (with `FORMAT.md`, `DAILY-LEADS.md`,
   `ENQUIRY-SUMMARY.md` in the same folder).

2. **Telegram data-source ruling (owner, 2026-11-25).** Telegram is "mainly only for reports and
   human eyes"; the only data collected is from Bot Discussion; ad spend and ad-account figures
   come only from the ads manager's posts there; the earlier ad-list scan and Friday ad PDFs from another
   staff member are retired. SIGN-IN-ROUND has one fragment of this (its Meta Business Suite row);
   the ruling itself is not in HOUSE-RULES §4 or any other rulebook file.
   *Seen in:* `Weekly Report/TELEGRAM.md` (top rulings); main's memory notes (11/25).

3. **Auto-revive scheduled task "cs-auto-revive" (owner OK 2026-12-07).** A second watchdog
   script, `watchdog/revive.ps1`, maps each check's log to its Claude session, prints the PC's boot
   time and "last-woken" state, and flags logs with no write for 65+ minutes as STALE, so stopped
   sessions can be woken. SIGN-IN-ROUND only describes `watchdog.ps1`.
   *Seen in:* `AUTO-REPLY/watchdog/revive.ps1`, `watchdog/revive-state.json`.

4. **How the owner's phone alert is actually sent.** SIGN-IN-ROUND and HOUSE-RULES §4.17-C say a
   new 🔑 sign-in problem "reaches the owner's phone", but no file names the tool or channel used.
   `watchdog.ps1` only prints `NEWKEY` lines. *Seen in:* `SIGN-IN-ROUND.md`, `watchdog/watchdog.ps1`.

5. **The Important Questions desk's own procedure.** It collects every persona's
   `important-questions.md` every 30 minutes, numbers items `Q-0001…`, merges duplicates, records
   human answers in `ANSWERS.md` (one-off vs general), feeds answers back to each persona session
   by message, and marks policy-changing answers "⚑ owner to confirm". It never opens a browser or
   talks to customers. FLOW §3 and CS-CLAUDE only say the session exists.
   *Seen in:* `AUTO-REPLY/Important Questions/CLAUDE.md`.

6. **No session registry.** Which Claude sessions exist (main, five personas, WhatsApp check,
   Important Questions, Weekly Report, the daily ad report, Pet – Staff E) and their session ids are
   listed only inside `Important Questions/CLAUDE.md` and `watchdog/revive.ps1`. The rulebook
   names only the main session. *Seen in:* those two files.

7. **Pet – Staff E (<pet brand>) was stopped for good.** The owner stopped the <pet brand> session on
   2026-11-07 and its crons must never be restarted. STATUS.md still shows <pet brand> **ON** and run
   by Pet – Staff E, and FLOW §2, §6, §6c and §6e still describe Staff E as active. Only CUSTOMER-JOURNEY
   ("uncovered since Pet – Staff E stopped") and APPROVALS ("<pet brand> (Staff E) is stopped") hint at it.
   *Seen in:* `CUSTOMER-JOURNEY.md` §1, `APPROVALS.md`; main's memory notes (11/07).

8. **Daily ad report schedule and owner.** It runs Mon–Fri at **08:47** in its own session
   (`staff-a-ad-summary`), and main checks the Sonnet session's output. AD-DAILY-RULES only says
   "every working morning (Mon–Fri, before 9:00)" and HOUSE-RULES §2's model list doesn't include
   it. *Seen in:* main's memory notes (12/02).

9. **Token/usage report goes to a manager** (owner ruling 2026-12-01). Not in HOUSE-RULES §2
   ("Don't waste credits") or anywhere else. More broadly, the rulebook has no staff roster: the
   roles of a manager and the ads manager (ad-account access, nightly report in Bot Discussion) appear only in
   passing. *Seen in:* main's memory notes (12/01); `SIGN-IN-ROUND.md`; `Weekly Report/TELEGRAM.md`.

10. **Learning-refresh brief requirement.** Every refresh brief (the cron prompt) must list the
    auto-replies collection and the AFTER-HOURS playbook steps; they were skipped 2026-11-09 to
    11-13 when the brief left them out. LEARNING.md describes both steps but not that the brief
    must name them. *Seen in:* main's memory notes.

11. **The two shareable report pages.** The weekly report and the ad-leads report are published
    as claude.ai report pages, and these are the only links ever posted in Telegram (owner,
    2026-11-10); Telegram summaries must still make sense on their own. No rulebook file mentions
    the pages. *Seen in:* `Weekly Report/TELEGRAM.md`; main's memory notes.

12. **Nobody is assigned to the Outlook mailbox.** channels.md lists Outlook as a Live channel for
    email enquiries, and FLOW §5a relies on Wise/bank notices in it, but no session, schedule or
    owner for reading email enquiries is written. *Seen in:* `channels.md`, `FLOW.md` §5a.

13. **Level-1 and level-5 rule files are outside the package.** HOUSE-RULES §0 puts
    COMPANY-KNOWLEDGE.md ("Owner rulings since 2026-11-23", payment wording, the Initial enquiry
    template) at the top and the brand `AFTER-HOURS.md` playbooks in the process level, but neither
    is among the rulebook files; nor are `learned.md`, `Weekly Report/FORMAT.md` or
    `_Shared/catalogs/README.md`, which the rules point to. *Seen in:* references throughout
    `HOUSE-RULES.md`, `FLOW.md`, `CS-CLAUDE.md`.

## Contradictions between rulebook files (for the owner to settle)

- **WhatsApp check minutes:** FLOW §6 and checks-README say :12/:42; CUSTOMER-JOURNEY §1 says
  :24/:54.
- **Office-hours waits:** HOUSE-RULES §4.17-H (2026-12-02) sets 5 and 15 minutes "everywhere", but
  CUSTOMER-JOURNEY §3, AUTO-REPLY CLAUDE.md, STATUS.md and the Skincare persona still say 10 and 30.
- **"Staff are off" wording:** retired on 2026-11-27, yet CS-CLAUDE's "After-hours conversation
  mode" paragraph still says to tell customers staff aren't working, and the Skincare persona still
  allows "staff are off" once per chat.
- **ERP stage updates:** CUSTOMER-JOURNEY §9 says only Staff A's session updates lead stages
  (pre-G1), while its own "G1 settled" line and ERP.md give ERP to every persona.
- **Desktop apps:** channels.md says Claude never drives the WhatsApp/Telegram desktop apps; the
  Weekly Report session drives the Telegram desktop app through computer use.
- **SIGN-IN-ROUND intro** says the watchdog and phone alerts wait for the owner's OK; its own later
  section records that OK (2026-12-02).
