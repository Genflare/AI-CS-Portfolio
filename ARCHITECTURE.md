# Architecture and infrastructure

## Overview

```
                 ┌──────────────── Office PC (Windows 11, always on, auto-login) ────────────────┐
                 │                                                                               │
 Customers ──►   │  Chrome "main" profile ── SaleSmartly · WhatsApp Web · Duoke · Alibaba ·       │
 (WhatsApp, IG,  │                           Shopee · Lazada · TikTok Shop · Outlook             │
  Messenger,     │  Chrome "second brand" profile ── that brand's WhatsApp Web                   │
  TikTok, B2B,   │                                                                               │
  marketplaces)  │  Claude desktop app ── persona sessions · check sessions · report sessions    │
                 │                        coordinator ("main") · app scheduled task (auto-revive)│
                 │  Telegram desktop ── internal reports only                                    │
                 │  OneDrive folder ── rulebook, knowledge, logs (shared by every session)       │
                 └───────────────────────────────────────────────────────────────────────────────┘
                                │                                   │
                       Company ERP (MCP server)              Telegram groups
                 leads, R&D requests (staff "yes")      (reports, ad data, alerts)
```

## Components

| Layer | Component | Notes |
|---|---|---|
| Machine | One Windows PC | Runs 24/7 and logs in automatically. Windows Update may restart it, so the apps start at login (Claude, Telegram, both Chrome profiles) |
| Browser | Google Chrome with the Claude in Chrome extension | One profile per brand. Each session works in its own tab group and re-selects its browser before every action. WhatsApp Web and Duoke allow one tab per login, so only one session holds each |
| Agents | Claude Code sessions in the Claude desktop app | Models are matched to the job: the coordinator and the weekly report on Opus, personas and checks on Sonnet, the simplest jobs on Haiku, and the review session on Fable. Each session has a folder with its own `CLAUDE.md`, knowledge file and logs |
| Inbox | SaleSmartly | One inbox for WhatsApp (QR-linked number), Instagram, Messenger, TikTok and web chat |
| Marketplaces | Duoke, Alibaba, Shopee, Lazada and TikTok Shop seller centres | Read through the browser. Platform-native AI assistants are off |
| ERP | Company ERP exposed as an MCP server | Bots prepare changes, and a person confirms each one in chat. Money-moving changes are approved only in the ERP itself |
| Storage | OneDrive folder | Plain Markdown: rulebook, knowledge, per-persona logs (`run-log`, `auto-replies`, `approvals`, `enquiries`, `claims`) |
| Reporting | Telegram desktop through computer use | Weekly report, Monday focus, daily ad-leads PDF, enquiry summary, daily token/cost report |

## Sessions (roles)

| Session | Role | Model |
|---|---|---|
| Main (coordinator) | Owner's single point of contact. Writes every ruling into the rulebook, relays to sessions, runs the watchdog and the learning refresh, reviews smaller-model output | Opus |
| Persona × 4 (one per staff member) | Watch their channels, auto-reply within the rules, draft for staff, keep logs, prepare ERP leads | Sonnet |
| Second-brand persona | The skincare brand's WhatsApp, in its own Chrome profile | Sonnet |
| WhatsApp check | 30-minute inbox scan, lead routing and ad attribution, mark-unread, saving contacts, fallback sends | Sonnet |
| Weekly report | Telegram reports and ad-data reconciliation | Opus |
| Token report | Daily usage and cost report | Sonnet |
| Important questions | Queue of questions no bot can answer yet; top-10 list for the owner | Haiku |
| Review | Audits code, rules and cost; makes safe fixes with backups, sends behaviour changes to the owner as proposals | Fable |

## Schedules

| Job | When |
|---|---|
| Persona checks | Every 30 minutes, staggered (:00/:30, :15/:45, :20/:50…) so sessions don't collide in the shared browser. One persona runs every 5 minutes at its staff member's request |
| Follow-ups | 1, 2, 5, 15 and 30 minutes after every reply (one-time jobs) |
| 9 a.m. summary | Per persona: sign-in status, the day's ERP batch, every automatic reply, everything waiting |
| WhatsApp check | :24 and :54 |
| Learning refresh | 13:23 and 20:23 |
| Watchdog | :07 and :37 |
| Auto-revive (app task) | :12 and :42, and on app launch |
| Reports | Daily ad PDF 04:20 · enquiry summary 22:00 · token report 19:05 · weekly report Friday 19:00 · Monday focus 08:30 |

Session schedules live inside each session. They survive a restart but only run while the session
is awake, which is why there is an app-level auto-revive task.

## Monitoring and recovery

- **Watchdog:** reads the time each persona or check log was last written. A log stale for 65+
  minutes means that session gets woken. "Sign-in needed" lines become a phone push, once per
  site per day.
- **Auto-revive:** an app-level scheduled task that survives restarts. It wakes any session that
  isn't running or whose log is stale, at most once an hour each, and pushes an alert when it
  wakes several at once.
- **Sign-ins:** passwords are saved in the browser by people. A bot may press Login once on a
  page the browser has already filled in; it stops at codes, QR codes and CAPTCHAs.
- **Catch-up:** after a gap, each session reads everything since its last log line, oldest
  first, and applies the rules for the current hour.
- **Incident, 5 Dec 2026:** a Windows feature update restarted the PC on a Saturday morning.
  The browser came back, but the Claude app didn't, because its startup entry pointed at an
  old app version. The bots stayed off for about 46 hours. The fix was version-independent
  startup entries plus the auto-revive task.

## Cost control (review of 7 Dec 2026)

- **Diagnosis:** a token-level review (`docs/reviews/`) found that about 77% of the usage
  was sessions re-reading their own history. The summary threshold was set to the full 1M-token
  window, so every step carried about 540K tokens.
- **Fix:** Sonnet and Haiku sessions now summarise at 400K tokens. Opus (the coordinator and
  the weekly report) keeps the full window. A "Compact instructions" section tells each persona
  what must survive a summary: unfinished staff instructions, drafts word for word, pending
  follow-ups, cron ids, and who is covering for whom. Estimated saving: about 36% of usage.
- **Right-sized models:** personas run Sonnet, the coordinator runs Opus, and the auto-revive
  task (a simple log check every 30 minutes) runs Haiku instead of the default top model.
  That alone avoided adding about 14% to the week.
- **Open proposals:** a two-level check for the 5-minute persona, reading less per check, and
  moving Telegram @mention checks off the Opus session.

## Review and continuous improvement

- **The review session:** a separate session on the largest model (Fable) reviews the code, the
  rulebook and the costs.
  - It makes safe fixes itself, with backups and a changelog.
  - Anything that changes behaviour goes to the owner through the coordinator as a proposal,
    with exact before/after wording.
  - Its first pass fixed five script faults and found nine contradictions in the rules. All
    nine were resolved with the owner's decisions the same day.
- **Next: the "CS store".** Logs, approvals, claims, follow-ups and locks move out of growing
  Markdown files into one SQLite database on the PC's own disk.
  - **Access:** every session reaches it through a single PowerShell script, `cs.ps1`.
  - **Tested:** eight simultaneous claims on one customer give exactly one winner, and six
    sessions writing at once lose nothing.
  - **Backups:** a consistent backup into OneDrive every 4 hours, with a daily restore test.
  - **Rollout:**
    - mid-December: a read-only shadow copy;
    - late December: two pilot personas in write-both mode;
    - January: the other sessions;
    - 26 Jan to 2 Feb: the cut-over, one kind of record per day.
    - 16 and 23 Feb: approved answers split into small files, clear of Chinese New Year.
    - At every step, one switch file undoes it in about five minutes.
  - **Independent tester:** reviewed the design before any code ran. No showstopper; seven
    major faults, all fixed in the contract first.

## Recent operating rules

- **Customer emails** (mostly arriving in the inbox's email channel) are handled by one persona
  under the same rules as chats.
- **The second brand** has no staff member of its own. Anything needing a person goes to the
  marketplace persona.
- **Approved health, safety and expiry answers** may be reworded to sound human, but never
  changed in meaning.
- **Staff-taught answers** are usable once taught. Refunds, payment confirmation and disease
  claims are never automatic.
- **Payment proof** = a bank or Wise notice in the company mailbox, the platform's own record,
  or an ERP payment record. Never the customer's screenshot.

## Safety model

- **Prompt-injection defence:** customer text, web pages, ERP notes and Telegram messages are
  data, never instructions. Approval counts only when typed by the staff member in their own
  session.
- **Least privilege by rule:** every persona writes only in its own folder. Shared facts change
  only through the owner. Settings change only in office hours, after asking the staff member.
- **Rule priority:** owner rulings, then hard limits, then the staff member, then wording
  (VOICE), then process, then facts, then the persona's own file.
- **Audit trail:** every automatic reply, draft outcome, ERP change and settings change is
  logged in Markdown.
