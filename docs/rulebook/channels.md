> Sanitized portfolio copy of Customer Service/_Shared/channels.md, regenerated 2026-12-07.

# Monitored channels

**Owner-maintained. Personas: read only.**

Every chat the owner has open in Chrome on the main PC is in scope (inventory taken
2026-10-19). All personas share that **one Chrome profile**, and each persona session works in
its own Claude tab group.

> ⚠ **Two Chromes are connected since 2026-10-22.** <OEM brand> sessions use **only**
> `<main-profile>` (main profile, with every <OEM brand> login).
> `<pet-profile>` is the **<pet brand> profile**: never use it from a
> <OEM brand> session. The extension can silently switch a session to the newest browser, which
> makes tab groups "disappear" and logins look lost. Run `list_connected_browsers` and
> `select_browser <main-profile>…` before browser work.

## Primary inbox: SaleSmartly

**SaleSmartly is where customer chats are read and answered.** It holds the WhatsApp connection
once. SaleSmartly works in only one Chrome profile at a time, but in many tabs, so every
persona's tab group can have its own SaleSmartly tab.

- Every tab shares the same SaleSmartly login, so SaleSmartly shows all replies as coming from
  one agent. Persona attribution comes from **our own logs** (`conversations/`, `run-log.md`,
  `training/examples.jsonl` with `"replied_by":"persona"`).
- SaleSmartly already has members named **Staff A** and **Staff B** (seen 2026-10-19); there is
  no Staff C member yet. Don't assign or reassign chats unless the human approves it, because
  that counts as a platform change (hard rule 1).
- Before replying, check whether the conversation is already assigned to someone else. If it
  is, leave it.
- **Status seen 2026-10-19:** the WhatsApp App connection in SaleSmartly shows **"Expired
  2026/10/15 17:07"**, and a banner warns that the plan's days are running out. Fix both before
  relying on SaleSmartly for WhatsApp.

## All channels

**Status** (updated 2026-10-19 15:25): **Live** means personas may use the channel now.

| # | Channel | Status | Where | Use it for | Notes |
|---|---|---|---|---|---|
| 1 | **SaleSmartly** | ✅ Live (fixed by owner 2026-10-19 ~15:55; logged out ~2026-10-21 00:41; logged back in 2026-10-22 ~09:30) | SaleSmartly web app | **Main**: read and reply to WhatsApp, Messenger, Instagram, TikTok, Telegram bot, web chat | |
| 3 | Telegram | 🔒 **Internal only** (owner, 2026-10-19) | web.telegram.org | Team and partner groups | **Not a customer channel.** Don't collect, check, remind or auto-reply on it. |
| 4 | 多客 Duoke | ✅ Live 2026-10-22 · **Staff C's** (<OEM brand>'s Shopee/Lazada/TikTok Shop buyers are **Staff D's**, through her own seller-centre logins, not Duoke; decided 2026-10-22) | ai.duoke.com, one tab in **Staff C's** group | Marketplace chats (Lazada, Shopee; stores: <OEM store>, <pet brand>, <skincare store>, <second store>) | **One open tab per login**: a second tab or PC logs the first out ("logoutType=kicked"). Don't open Duoke in any other group. Scan: `checks/duoke-scan.js` |
| 5 | Alibaba.com | ✅ Live 2026-10-22 · **Staff C's** | message.alibaba.com, in **Staff C's** group | B2B / wholesale | Logged in 2026-10-22 |
| 6 | Outlook | ✅ Live (logged in) | outlook.office.com | Email enquiries | |
| 2 | WhatsApp Web | Fallback only | web.whatsapp.com | Human's tab only | Personas never open it |

### Channel details

| # | Channel | Where | Use it for | Notes |
|---|---|---|---|---|
| 1 | **SaleSmartly** | SaleSmartly web app | **Main**: read and reply to WhatsApp (and any other channels connected to it) | Connected: Chat Widget, Messenger, WhatsApp App, Telegram Bot, TikTok Business, Instagram |
| 2 | WhatsApp Business | web.whatsapp.com | **Fallback only**, e.g. a feature SaleSmartly lacks | Keep the human's one existing tab. WhatsApp Web runs in only one tab per profile, so personas never open it; opening it would kick out the human's tab. |
| 3 | Telegram | web.telegram.org | Read and reply, unless it's connected to SaleSmartly | Multiple sessions are fine |
| 4 | 多客 Duoke (cross-border e-commerce inbox) | Duoke web | Marketplace chats | Confirm the marketplaces and whether each persona can log in separately |
| 5 | Alibaba.com messages | alibaba.com | B2B / wholesale enquiries | |
| 6 | Outlook mail | outlook.office.com | Email enquiries (shared company mailbox) | Confirm which folders count as customer service |

The **WhatsApp desktop app** stays with the humans: Claude never drives it, because desktop
control takes over the main PC's screen and mouse and would collide between sessions.
**Exception, Telegram desktop:** only the Weekly report and Token report sessions drive it, with
computer use, to post internal reports (owner-approved). They check first that nobody is using
the PC, and they leave the chat as they found it (`AUTO-REPLY/Weekly Report/TELEGRAM.md`).
Telegram is never a customer channel.

## WhatsApp linked devices (limit: 4 plus the phone)

| Slot | Used by |
|---|---|
| 1 | SaleSmartly |
| 2 | WhatsApp desktop app (main PC) |
| 3 | WhatsApp Web in the main PC's Chrome (fallback) |
| 4 | Free |
