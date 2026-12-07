# Rulebook (sanitized copy)

> Regenerated 2026-12-07 from the current source files (many rule files changed that day after
> the system review; see `../reviews/README.md`).

These are the rule files that govern the AI customer-service system: the automatic-reply layer
(AUTO-REPLY) and the staff persona sessions (Customer Service). They are copies of the working
files, kept with their structure, rules, reasoning and dates. Customer names, handles, contact
details, order and quotation numbers, ERP change ids, payment details, credentials and
machine/session identifiers have been removed or replaced with roles and placeholders
(`<main-profile>`, `<skincare-profile>`, `<pet-profile>`, `<browser>`, `<session:main>`,
`%USERPROFILE%`, `<OneDrive>`). Company, brand, store and factory names are replaced too
(`<OEM brand>`, `<skincare brand>`, `<pet brand>`, `<factory A>`), and internal price figures are
described instead of quoted. Staff are named Staff A to Staff E, the second brand's persona is "Skincare", the company ERP
is "the ERP", the automatic-reply folder is `AUTO-REPLY`, and the business owner is "the owner". Long
logs and changelogs are condensed; `LEVERS.md` and `APPROVALS.md` are cut down to their rules plus
counts.

Two files are renamed in this copy so that Claude Code does not load them as instructions when
someone opens the repo: the AUTO-REPLY `CLAUDE.md` is `AUTO-REPLY-CLAUDE.md`, and the Customer
Service `CLAUDE.md` is `CS-CLAUDE.md`. References inside the files keep the live names.

## Which rule wins (HOUSE-RULES §0, owner 2026-12-01)

A higher level always wins over a lower one. On the same level, the newer dated line wins; if it
is still unclear, ask main in one line and use the safer reply meanwhile.

1. **Owner rulings**: COMPANY-KNOWLEDGE "Owner rulings since 2026-11-23" and HOUSE-RULES §4. The
   newest dated ruling wins.
2. **Hard limits**: `CS-CLAUDE.md` hard rules, FLOW §5 never-automatic, security and privacy rules.
3. **Your staff member's own instructions** (as long as they don't break 1 or 2).
4. **Wording: `VOICE.md`**, for every customer message. Sentences anywhere else give their
   meaning only, unless marked "exactly".
5. **Process**: `CUSTOMER-JOURNEY.md`, then `FLOW.md`, `QUOTING.md`, the brand's `AFTER-HOURS.md`.
6. **Facts**: `COMPANY-KNOWLEDGE.md`, the persona's KNOWLEDGE.md Approved section, `learned.md`
   section 1.
7. **Persona or channel `CLAUDE.md`**: tools, browser, schedule, logs.

## Files

| File | Source | What it governs |
|---|---|---|
| `HOUSE-RULES.md` | AUTO-REPLY | Rule priority (§0), customer tone, credit saving and model split, browser-tab and login rules, and the owner's dated rulings that change what may be said (§4). |
| `AUTO-REPLY-CLAUDE.md` | AUTO-REPLY (`CLAUDE.md`) | The automatic-reply persona: projects per brand/channel and the rules every project follows. |
| `STATUS.md` | AUTO-REPLY | The master switch: global and per-project ON/OFF, office hours vs off-hours, public holidays, pause commands. |
| `FLOW.md` | AUTO-REPLY | The step-by-step auto-reply flow: chat ownership, leave cover, pre-send checks, confidence scoring, never-automatic list, payment notices, schedules, browser locks, follow-ups, after-hours conversation mode. |
| `CUSTOMER-JOURNEY.md` | AUTO-REPLY | The single ordered path from first message to payment and ERP update, with stage names. |
| `VOICE.md` | AUTO-REPLY | How every customer message is worded so it sounds human; before/after examples. |
| `QUOTING.md` | AUTO-REPLY/Pricing | Labelled price estimates from R&D fast quotes; what stays held. |
| `LEVERS.md` | AUTO-REPLY | Per-topic switches (totals, payments, complaints, health claims, stock, delivery, shipping cost) that let bots answer a topic once approved notes exist. Condensed: rules, lever states and note counts. |
| `ERP.md` | AUTO-REPLY | Writing qualified leads and R&D requests into the ERP; prepare/confirm with a staff "yes"; daily batch. |
| `LEARNING.md` | AUTO-REPLY | The twice-daily learning refresh: sources, what goes into `learned.md`, source priority, approval-log totals. |
| `APPROVALS.md` | AUTO-REPLY | Approval-log counting and when a draft type graduates to automatic. Condensed: rules plus totals per persona. |
| `SIGN-IN-ROUND.md` | AUTO-REPLY | The 9:00 sign-in round, the site list per session, the watchdog and phone alerts. |
| `AD-DAILY-RULES.md` | AUTO-REPLY/Ad Daily | The weekday data-only ad-leads report to Staff A on Telegram (message and chart spec). |
| `CS-CLAUDE.md` | Customer Service | Shared rules for all staff personas: hard rules, jailbreak protection, auto mode, follow-ups, morning summary, personal-data handling, file formats. |
| `checks-README.md` | Customer Service/_Shared/checks | The 30-minute WhatsApp check: scanning, routing, contact saving, the WhatsApp Web send fallback, marking chats unread. |
| `campaigns-README.md` | Customer Service/_Shared/campaigns | Ad-campaign lead tracking: AD keys, lead stages, asking organic leads where they found us. |
| `enquiries-README.md` | Customer Service/_Shared/enquiries | The per-persona enquiry log that feeds the weekly report. |
| `channels.md` | Customer Service/_Shared | Monitored channels, which session owns each, browser profiles, WhatsApp linked-device slots. |
| `persona-template.md` | (written for this package) | The structure shared by the five persona `CLAUDE.md` files (Staff A, Staff C, Staff B, Staff D, Skincare), what the brand-level Skincare `CLAUDE.md` adds, and a table of how the personas differ. |

See also:
- `../reviews/`: the 2026-12-07 system review, the owner's decisions, the fixes, and the plan to
  move the working files into a SQLite "CS store".
- `../GAPS-FOUND.md`: facts about how the system runs that are not yet written in these files,
  and contradictions between them.
