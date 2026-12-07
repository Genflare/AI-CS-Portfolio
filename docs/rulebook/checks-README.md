> Sanitized portfolio copy of Customer Service/_Shared/checks/README.md, regenerated 2026-12-07.

# 30-minute message check

The **WhatsApp check** session runs this every 30 minutes, 24/7 (moved from the main/setup
session on 2026-10-23 to keep usage down). It's owner-approved (2026-10-19 16:15). It holds the
WhatsApp Web tab and a SaleSmartly tab in its own tab group on device `<main-profile>`.

**Assignments go in `assignments.md`** (since 2026-10-23), and a SendMessage too when possible.
Cross-session messages pause after about 10 sends without a human typing, so the file is the
reliable route: personas read it at every check. Catch-up and unanswered sweep: `../../../AUTO-REPLY/FLOW.md` §6a–6b.

**Channels:** **WhatsApp Web is the source of truth** (chat list, in the main session's tab
group). SaleSmartly doesn't always update properly (owner, 2026-10-19), so its inbox counts are
only a cross-check. Telegram is internal only and excluded. Duoke and Alibaba (live 2026-10-22) belong to Staff C and live in Staff C's tab group; Duoke allows
only one open tab per login, so the main check does not open it (see `../channels.md`;
`duoke-scan.js` is for Staff C's session). Earlier note: Duoke and Alibaba get added once they're
logged in.

**Steps**
1. Run `whatsapp-scan.js` on the WhatsApp tab. It reads the list only and never opens a chat.
2. Read the SaleSmartly inbox counts (Mine / Unassigned) and any expiry banner.
3. The script compares against the previous scan (kept in the WhatsApp page's memory) and
   returns only chats that are **new or newly waiting** (`fresh`). After a page reload, the
   first run is just a baseline.
4. If something is new, send each persona a short reminder covering its own HANDLE chats plus
   the new unassigned ones, to show its staff member in their language. Stay quiet if nothing
   is new.
5. Add one line to `check-log.md` (newest at the top): the time, the waiting counts per
   handler, the new chats, and the reminders sent.
6. **Ad leads (owner, 2026-11-06):** new chats that came from an ad go into
   `../campaigns/leads.md`, following `../campaigns/README.md`. Mention the count in the
   check-log line ("ad leads +N").

**Template offers (owner, 2026-10-19).** The scan's `enquiries` list holds possible new
enquiries that missed the welcome template. Send each one to one persona as a **template offer**,
rotating **Staff A → Staff B** (owner, 2026-10-23: Staff C doesn't handle WhatsApp; this replaces
the older Staff A → Staff C → Staff B, so ignore Staff C in the cron prompt's rotation). Record who's
next in `check-log.md` as "next offer: <name>".
The persona shows its staff member the template, and sends only after they approve (see "Template
offers" in `../../CLAUDE.md`).

**Auto mode ON (owner, 2026-10-22).** While `../../../AUTO-REPLY/STATUS.md` is ON, the offer
becomes an **automatic template** message: the persona sends the Initial enquiry template
itself if every step of `../../../AUTO-REPLY/FLOW.md` passes, then tells its staff member. This
check (runs in the WhatsApp check session; **:24/:54 since 2026-12-01**, earlier :12/:42 and
:07/:37; the cron needs recreating within 30 days) never writes replies to customers
itself. WhatsApp Web is used to send only in the fallback below.

## Saving new WhatsApp contacts (owner, 2026-10-23; full approval given)

New WhatsApp customers are saved as contacts in WhatsApp Web so staff can find and contact them
later. The owner ruled that the name (whatever the customer gives, not necessarily their legal
name) and phone number may be saved this way.

**Personas (Staff A, Staff C, Staff B)** ask a new customer for their **name**, plus their
**phone number** if the chat doesn't show it (e.g. Instagram, Facebook or TikTok leads), along
with the general quote questions (`../../../AUTO-REPLY/OEM/AFTER-HOURS.md` item 10). This
works the same whether staff or the persona is chatting: if a staff member gets the name in a
chat, the persona queues it too. They queue each one in **their own** `contacts-to-save.md`:
`- YYYY-MM-DD HH:MM · <phone with country code> · <name as given> · <product or brand, if known> · <channel>`

**This check saves them**, at the end of every run:
1. Read `Staff A/`, `Staff C/` and `Staff B/contacts-to-save.md`. Skip any line already in
   `contacts-saved.md` (same phone).
2. Find the chat in the WhatsApp list (list only). If it already shows a saved name rather than a
   number, don't overwrite it: log "already saved as …" instead.
3. In WhatsApp Web: **New chat → New contact**. First name = the name as given; Last name =
   `(<product or brand>)` if known, matching the existing style, e.g. "Ms <name> (Pet Supplement)";
   country + phone number; switch **"Sync contact to phone" ON** so it's in the business phone's
   contacts too; Save.
4. Saving must not leave the chat open. WhatsApp **does** open the chat right after saving
   (seen 2026-10-23): press Escape straight away and never type. Only save when the chat shows **no unread messages**; otherwise
   leave it for the next run, so staff don't lose the unread marker.
5. Add a line to `contacts-saved.md` (time, phone, saved name, from whose queue) and mention the
   count in the check-log line.
Never delete, merge or edit existing contacts. Contact saving never sends anything (sending is
only the fallback below).

## Fallback: sending through WhatsApp Web when SaleSmartly can't (owner, 2026-10-28)

SaleSmartly can't reply to some numbers. Mainland China (+86) numbers show "Due to regional
policy restrictions, enterprise verification is required…" and no reply box (Staff A, 10/28).
For those chats only, the reply goes out from the <OEM brand> WhatsApp Web tab.
**Owner, 2026-11-04 / 11-06: personas send the request to the main session; the main session
checks it and forwards it here; this WhatsApp check session sends only what the main session
forwards**, using the steps below in its existing WhatsApp Web tab (never a second tab).
Queued lines the main session hasn't forwarded are never sent.

**The persona (Staff A, Staff B, Staff C)** that owns the customer:
1. Prepares the reply exactly as usual: the staff member's approval in office hours ("hantar" /
   「发送」 / "send"), or an automatic reply that passes every step of FLOW (off-hours or the
   5-minute rule). Never click SaleSmartly's verification or Contact Sales links (account
   setting).
2. Queues it in **its own** `whatsapp-web-sends.md`, one line each:
   `- W-<persona initial>-<YYYYMMDD-HHMM> · queued · <phone with country code> · <short name> · approved by <name> / auto FLOW · "<exact text>"`
3. Messages the **main session** ("WhatsApp Web send queued: W-… · <phone> · <short name> ·
   approved by … · "<exact text>""), so it goes out now. The file is the record if the message
   doesn't arrive.
4. Reads the customer's answers in SaleSmartly as usual (incoming messages still arrive there),
   and runs the follow-ups from there.

**This session**, when the main session forwards a W-id ("Send W-…"):
1. Read `Staff A/`, `Staff B/` and `Staff C/whatsapp-web-sends.md` for `queued` lines not yet in
   `whatsapp-web-sent.md` (here).
2. Browser locks as always (FLOW §6c); re-select `<main-profile>`.
3. Open the chat by searching the **phone number**. The chat header must show that number (or
   the contact saved for it). Re-read the last messages: if staff have replied from the phone
   since the line was queued, don't send; log `skipped: already answered`.
4. Paste the **exact** text (clipboard), check the box holds only that text, press Enter, and
   check the message shows a tick. One message per line; never change, add to or combine text.
5. Log it in `whatsapp-web-sent.md` (time, W-id, phone, `sent` / `skipped` / `failed` + why) and
   tell the persona in one line. If it fails, retry once (FLOW §6a step 5); otherwise mark
   `failed` so staff send it from the phone.
6. Leave the chat (Escape) so the list is back as before.

Never use this for anything else: never send text a persona didn't queue, never reply to other
chats, never send attachments, and never open WhatsApp Web in a persona's own tab group (one
tab per browser; a second tab logs the first out).

## Mark open-ended chats unread (owner, 2026-12-01, OR-2026-12-01-G)

Owner: "For any replies that end with a 'We'll get back to you' or similar things that doesn't
reach a conclusion. Mark the chat as unread so that the staff knows to check it back."

Each 30-minute scan, after the routing step:
1. Grep the persona `auto-replies.md` files (Staff A, Staff B, Staff C, Staff D) for lines since
   your last scan that end with `→ unread` (WhatsApp chats only).
2. For each one, find that chat in **WhatsApp Web** (by name or the phone digits in the line).
   If the **last message is still ours** (no staff or customer message after it), right-click
   the chat in the list (or use its ⌄ menu) → **Mark as unread**. Don't open the chat, because
   opening marks it read. If a staff member already replied, skip it.
3. Log one line per chat in `check-log.md`: `marked unread: <short name> (<persona>)`, or
   `skip: staff replied`.
Marking unread is pre-approved. Never mark anything as read, and never open a chat to do this.
