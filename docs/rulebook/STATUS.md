> Sanitized portfolio copy of AUTO-REPLY/STATUS.md, regenerated 2026-12-07.

# AUTO-REPLY master switch

**Every session checks this file right before each automatic send.** To stop all automatic
replies at once, change `Global` to OFF. To stop one project, change its row to OFF.

**Global: ON**, turned on by the owner 2026-10-22 (off-hours and office hours from the start).

**Conversation mode: ON** from **Friday 2026-10-23 17:00** (owner, 2026-10-23). Off-hours, sessions
hold a natural conversation to gather details and tell customers what can't be answered will
come back on Monday (or the next working day): `FLOW.md` §8. **First weekend supervised** by the
owner (until Monday 2026-10-26 09:00); review on Monday before running unsupervised. Before
17:00 today, off-hours rules are unchanged.

> **2026-12-07 (main):**
> - <pet brand>: the Pet – Staff E session was stopped for good on 11/07, so no bot answers <pet brand> chats now.
> - Skincare: items that need a person go to Staff D (owner 12/07).
> - How everything is wired: `INFRASTRUCTURE.md`.

| Project | Status | Off-hours | Office hours (5-min wait) | Runs in |
|---|---|---|---|---|
| OEM · Alibaba Enquiries | ON | ✅ | ✅ | CS – Staff C |
| OEM · Social Media Enquiries | ON | ✅ | ✅ | owning persona (WhatsApp: Staff A / Staff B; SaleSmartly Instagram/TikTok: Staff C); new WhatsApp leads: rotation Staff A → Staff B |
| OEM · Sales Platform Enquiries | ON | ✅ | ✅ | CS – Staff D |
| <pet brand> | **OFF in practice: the Pet – Staff E session was stopped for good on 2026-11-07, and no session answers <pet brand>.** History follows | – | – | **Instagram:** Pet – Staff E session (<pet brand> Chrome `<pet-profile>…`, live 2026-10-23). **Lazada:** Pet – Staff E session, directly in the Lazada seller centre on the <pet brand> Chrome (owner logged it in and decided 2026-10-27); CS – Staff C no longer replies to any <pet brand> chat in Duoke ("<pet brand> customers are all belonging to Staff E", 2026-10-27 13:30). **Shopee:** Pet – Staff E session, directly in Shopee Seller Chat on the <pet brand> Chrome (shop "(MY) <pet brand>", logged in and confirmed 2026-10-27 15:40), handled like Lazada (owner, 2026-10-27). **Staff:** Staff E only (owner, 2026-10-23); flags and hand-overs go to Staff E, not Staff C (FLOW §2) |
| Skincare | ON | ✅ | ✅ | **WhatsApp:** Skincare session (Skincare Chrome `<skincare-profile>…`, live 2026-10-23). **Shopee/Lazada:** CS – Staff C (Duoke) until Skincare's own Duoke is set up |
| Others | ON (holding lines only) | ✅ | ❌ | CS – Staff C (Duoke) |

## Hours (MYT)

- **Office hours:** Monday–Friday 09:00–17:00. Auto-reply only after the customer has waited
  **5 minutes** with no staff reply (owner, 2026-12-02, OR-2026-12-02-H; was 10).
- **Off-hours:** everything else, plus the public holidays listed below. Auto-reply straight away;
  with Conversation mode ON, follow `FLOW.md` §8.
- **Public holidays** (owner adds dates; sessions treat these as off-hours):
  - **Mon 2026-11-09**: Deepavali replacement holiday (nationwide)
  - **Fri 2026-12-11**: Selangor only (Sultan of Selangor's Birthday); off-hours for teams and
    customers in Selangor
  - **Fri 2026-12-25**: Christmas (nationwide)
  The day before a holiday, "tomorrow" / "on Monday" become the next working day: e.g. Friday
  2026-11-06 17:00 → Tuesday 2026-11-10 09:00 says "on Tuesday".

## Paused sessions

A staff member can pause their own session's auto mode by typing 「暂停自动回复」 / "pause auto" /
"jeda auto" in it, and resume it with 「恢复自动回复」 / "resume auto" / "sambung auto". Each
session notes its own pause in its `state.json` (`"auto_paused": true`).
