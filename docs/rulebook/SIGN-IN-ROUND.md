> Sanitized portfolio copy of AUTO-REPLY/SIGN-IN-ROUND.md, regenerated 2026-12-07.

# 9:00 sign-in round (owner said "Start Phase 1", 2026-12-02)

Goal: no channel stays signed out for hours without anyone knowing. A person needs about two
minutes at 9:00 on working days. The owner approved phone alerts and the watchdog on
2026-12-02 (see "Watchdog and phone alerts" below). The auto-revive task followed on
2026-12-07 (`INFRASTRUCTURE.md` §7).

## What each session does (at its 9 a.m. summary, and whenever it finds a sign-out)

1. Look at each site below that belongs to you, in its usual tab. Read it as text. Don't open
   new tabs for this.
2. **Signed in:** nothing to report.
3. **Sign-in page with username and password already filled in by Chrome:** press Login once
   (CS CLAUDE.md rule 1; HOUSE-RULES §3.5). Never type, copy, change or show a username or
   password. Never use a page opened from a link. Never retry a failed TikTok sign-in.
4. **Anything else** (an empty field, a failed login, a one-time code, a QR code, a CAPTCHA, a
   "Reconnect" page): stop. Put it at the **top** of your 9 a.m. summary as
   `🔑 Sign-in needed: <site> — <what's on screen> — since <time first seen>`, and tell main in
   one line. Main puts it in front of the owner.
5. Log the result in `run-log.md` as one line: `sign-in round: all OK`, or the list.

## The sites

| Site | Session that checks it | What a person may need to do |
|---|---|---|
| SaleSmartly inbox + its WhatsApp App connection ("<OEM brand>") | Staff A (Staff B's session while Staff A is away) | QR reconnect from the company phone when the WhatsApp App connection says Expired |
| Shopee Seller Centre | Staff D | One-time code |
| Lazada Seller Center | Staff D | One-time code |
| TikTok Shop Seller Center | Staff D | Sign in, code or CAPTCHA (never retried by a session) |
| Duoke (one tab only) | Staff C | Sign in; never open a second tab |
| Alibaba (message.alibaba.com) | Staff C | Sign in or code |
| Skincare WhatsApp (Chrome <skincare-profile>) | Skincare | QR or sign in (Skincare's Duoke stores, <skincare store>, are in Staff C's Duoke tab, covered by her row) |
| WhatsApp Web (one tab only) | WhatsApp check | QR scan from the company phone |
| Meta Business Suite (ads) | None: no session opens it. Ad figures come from the ads manager's posts in Bot Discussion | Sign in, by a person, when the ads manager or the owner needs it |

## Watchdog and phone alerts (owner OK 2026-12-02, OR-2026-12-02-C)

Main runs `watchdog/watchdog.ps1` every 30 minutes (:07 and :37). It reads only the time each
check last wrote its log and any new 🔑 lines.
- A check with no log write for 65+ minutes: main wakes that session and has it recreate its
  schedule if needed.
- A new 🔑 site: main sends the owner a phone notification, once per site per day.
Sessions don't need to do anything new. A 🔑 line in `run-log.md` (or `check-log.md`) is enough.

## What main does

- Collects the 🔑 lines from the 9 a.m. summaries and session notes and gives the owner one
  message: site, what's needed, since when.
- Keeps a short list of open sign-outs in `STATUS.md` until each is fixed.
