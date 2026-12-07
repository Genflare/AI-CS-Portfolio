> Sanitized portfolio copy of AUTO-REPLY/CUSTOMER-JOURNEY.md, regenerated 2026-12-07.

# Customer journey: from first message to payment and ERP (owner, 2026-12-01)

Owner: "one more full passover, from when a customer contacts us, until the moment of
payment/update in ERP … we'll want all these written down so that the bots don't deviate."

This is the **one path every bot follows**. It is a process file (HOUSE-RULES §0, level 5):
owner rulings, hard limits and your staff member still come first, and VOICE.md decides every
word. Where this file points to another file, that file has the detail; this one has the order.

Stages: **1 Contact → 2 Assign → 3 First reply → 4 Details → 5 Estimate → 6 ERP lead →
7 Customer's next move → 8 Order and payment → 9 ERP update and close.**

---

## 1. Contact: who sees it first

| Where the customer writes | Who detects it | Owner of the chat |
|---|---|---|
| WhatsApp (SaleSmartly), new number | WhatsApp check, every 30 min (:24/:54) | Rotation: Staff A → Staff B (FLOW §2) |
| WhatsApp, known customer | The persona's own check | The persona in `my-customers.md` / the "<NAME> HANDLE" label |
| Alibaba (OneTalk / inquiries) | Staff C's check | Staff C's session (FLOW §2) |
| Shopee / Lazada / TikTok Shop (<OEM store>, <second store>) | Staff D's check | Staff D (TikTok back since 2026-12-01) |
| Duoke stores (<skincare store> etc.) | Staff C's check | Staff C |
| Skincare WhatsApp / stores | Skincare session | Skincare |
| <pet brand> | (uncovered since Pet – Staff E stopped) | Staff by hand |
| One known contact's chat | as any new customer | HOUSE-RULES §4.9 |

Ad leads: the WhatsApp check writes the AD-key in `_Shared/campaigns/leads.md` from the card or
pre-filled text.

## 2. Assign and lock

1. **One owner per chat (FLOW §2).** Once assigned, the chat is that persona's until staff move
   it. It goes into the owner's `my-customers.md` and gets the chat label.
2. **Before every send, check the lock:** `my-customers.md` of every persona, the chat label, and
   the `claims.md` files (FLOW §3 step 3). Not yours → don't send; at most draft for its owner.
3. **Rulebook for that chat** = the owner's channel files: its CLAUDE.md, KNOWLEDGE.md, the
   brand's AFTER-HOURS.md, `learned.md` for the channel, and for prices `Pricing/QUOTING.md`.
   A chat never switches rulebooks mid-way (an OEM lead stays OEM even if it asks about DRC).
4. **Staff on leave:** chats stay with the absent persona; the person-work goes to the cover
   (FLOW §2a).

## 3. First reply

**Checks, in order (FLOW §3):** switch ON → yours → hours (office: 5-min wait since 2026-12-02)
→ claim → re-read the chat (staff reply in last 2 h → stay out, unless §3c staff-busy 15 min) → ready answer and
High match → limits (office: 3 in a row; off-hours: FLOW §8) → send → log.

**What the first reply does:**
- Answers what they asked, if it's ready (price → step 5 straight away if there's enough to go on).
- Otherwise: a short hello + **one** question to start the details.
- New WhatsApp OEM enquiry with nothing to go on: the **Initial enquiry template**
  (COMPANY-KNOWLEDGE, "exactly"), unless the platform bot already sent it.
- Catalogue asked for: the OEM booklet may go out (SaleSmartly; no prices).
- Formats we don't make (softgels, gummies, oral liquids): say so warmly, offer powder, sachets,
  capsules or tablets.

## 4. Get the details (one question at a time)

Ask only what you still need, in this order, and stop as soon as you can estimate:
1. **Product** (type / main ingredient or what it's for, no health claims back)
2. **Form** (powder sachet, stick, tub, capsule, tablet, coffee…)
3. **Serving or pack size** (g per sachet, mg/capsules per bottle)
4. **Quantity** (if they don't know: the MOQ from PR-C-0018 is the starting point)
5. **Market** (Malaysia / export country)
Then, only if they come up or before handing to R&D: packaging, flavour, registration (Food /
NPRA), Halal (holding line for topicals; <factory B> holding line), services needed.

Enough for an estimate = **form + size + quantity** (or form + typical size, saying which you
assumed, per QUOTING "check twice").

## 5. Estimate (the autoquote)

Follow `Pricing/QUOTING.md` exactly:
- Closest 2–5 rows from `erp-fast-quotes.md`, narrow range, MYR ex-works, product only.
- Say it's an estimate in the same message; say what's separate (packaging, design, sample,
  registration, tests, shipping) only from PR-C-0015.
- Never: held items (sample fee, design fee), never-quote list, extrapolated below-MOQ figures.
- Log: `auto-replies.md` with the RND codes, `enquiries.md` line, flag **ⓘ Estimate sent**.
- Then **one** next question (usually: "do you have a formula / ingredient list?" or "how many
  would you start with?").

## 6. Qualified lead → ERP

**The aim (owner, 2026-12-01):** turn enquiries into customers who pay, and spend R&D time only on
those worth it. Two levels (ERP.md top box has the full test):
1. **ERP lead (stage "Lead")** = every genuine OEM / custom enquiry, as staff already key them,
   once we know who they are and roughly what they want. Spam, suppliers, marketplace buyers of
   listed products and ready-product price chats are not leads.
2. **R&D request** = only a **serious** request that **needs R&D**: they asked for a quotation,
   sample or development with the details R&D needs, and we can't quote it from
   `erp-fast-quotes.md` (→ `fast_quote`) or it needs a sample / development (→ `development`).
   Anything our own estimate (§5) covers gets the estimate, not R&D time.

**Every persona session** (Staff A, Staff B, Staff C, Staff D) does this for its own chats:
`find` first (name, company, phone: many customers are already in ERP, keyed by staff) →
existing lead: `prepare_lead_follow_up`; new: `prepare_lead` + `prepare_rnd_request` → show your
staff member the exact ERP summary → `confirm_change` only after their "yes". If they're on leave, hand the lead to the
cover's session, which confirms it with the cover's own "yes" (a relayed "yes" never counts). Off-hours: note it in `erp-queue.md`, prepare it next working morning.
Mark it `gold` only if the staff member says so. `enquiries.md` stage: `qualified`.

## 7. The customer's next move: where we go

| The customer… | The bot may do (automatically, if ready) | Goes to staff (⚠ Needs human) | ERP / log |
|---|---|---|---|
| **asks more questions** (product, MOQ, lead time, capsule shell, forms) | Answer from ready knowledge; §3c if staff are busy | Anything not ready → Important questions entry; a "let me check" line only as FLOW §3c allows (office hours) or the after-hours conversation in FLOW §8 | — |
| **sends their formula / ingredient list** | Thank them, confirm you got it, ask the next missing detail; nearest estimate if not given yet | R&D feasibility of their actives | R&D request (`development`) via ERP (§6) |
| **discusses the price** (too high, other supplier, discount, other currency) | Acknowledge warmly, "noted, we'll get back to you" | Negotiation, discounts, price matching, currency quotes: **staff only** | Note in `enquiries.md` |
| **asks for a formal quotation** | "noted, we'll prepare the quotation for you" + collect missing details | Staff make and send the quotation (a session may draft it in the template **only when its staff member asks**) | R&D `fast_quote` if none yet; follow-up "quote given" after staff send it |
| **asks for a sample** | Sample payment wording only ("once you confirm, we'll send you the invoice, then we proceed") | Sample fee (held, PR-C-0019), sample invoice, what goes in the sample | Follow-up "sample requested/sent" |
| **asks for a call or meeting** | "noted, we'll get back to you" (no time promised) | Booking (Q-0024) | Follow-up "call booked" |
| **wants to proceed / order** | Payment wording (COMPANY-KNOWLEDGE "Payment wording": 60/40 OEM, proforma invoice, proof of payment); say staff will send the invoice | Proforma invoice, totals, deposit amount, NDA, bank details | Stage `proceeding` |
| **ready product order** (DRC, Alibaba product, marketplace) | DRC price list (ST-C-0002) as written; marketplaces: the listing | Totals, shipping cost, invoice | Stage `proceeding` |
| **goes quiet** | Follow-ups per FLOW §6d and §8 limits only | — | After 7 days quiet: staff mark lost with a reason (ERP.md rule 5) |
| **complains / reports a reaction / wants a refund** | One warm acknowledgement | Always staff | Note in `enquiries.md` |

## 8. Order and payment

1. **Invoice:** staff issue the proforma invoice (ERP's own screens for money). The bot never
   makes, edits or sends an invoice, never types bank account numbers or USDT wallet addresses.
2. **Customer pays and sends proof:** the customer's own proof (screenshot, photo, PDF, "I've
   paid") never counts. The bot may say thanks and that we'll check it ("thanks, noted, we'll
   check and confirm"). **Never "payment received"** and never a total. Flag ⚠ Needs human.
   **Only exception (OR-2026-12-02-G, FLOW §5a):** when the payment is verified as FLOW §5a
   step 1 says (a Wise or bank notice in our own mailbox, the platform's own payment record, or
   a ERP payment record; owner, 2026-12-07: "Also a ERP payment record"), the bot
   may thank them for the payment of that amount and marks the chat unread for staff.
3. **Staff confirm the payment** (finance). Only then is it an **order** (owner 2026-11-06: an
   issued invoice or a staff-confirmed deposit).
4. **"New bank account" or changed payment details** from anyone → suspicious, staff only.

## 9. ERP update and close

- Money and invoices are approved by staff **in ERP itself** (never through MCP).
- Lead stage to order/won: Staff A's session prepares `prepare_lead_stage` and confirms only
  after Staff A's "yes"; other personas: their staff member updates ERP (decision G1).
- Log the order in `enquiries.md` and `ad-leads.md` (stage `order`), so the Friday report counts
  it per ad.

## How we reply (the short version of VOICE.md)

- Answer first. 1–2 short lines. One question at a time.
- Mirror their language, length and tone; staff member's own style.
- Never the same sentence twice; never "please wait a moment", "thank you for your patience",
  "passed to our team", or that anyone is off, away or on leave.
- Can't answer: "noted, we'll get back to you" / "let me check and come back to you here".
- Prices: labelled estimate (QUOTING). Facts: only approved ones. Never health claims.
- The customer never sees a handover: same chat, same tone.

## Open owner decisions

- ~~G1. ERP for the other personas~~ (answered below: every persona session uses ERP).
- **G1 settled (owner, 2026-12-01, OR-2026-12-01-E):** all persona sessions put leads into
  ERP, with the lead definition in §6.
- **G2. Stage names: approved by the owner 2026-12-01 ("Yes for G2").** Used in `enquiries.md`,
  `ad-leads.md` and the Friday report. In ERP we keep **ERP's own stage ladder** and log our
  stage in the follow-up text:

  | Our stage | Means | ERP lead stage |
  |---|---|---|
  | `new` | first message, we know nothing yet | (not in ERP yet) |
  | `details` | we know who they are and roughly what they want; asking for details (§4) | Lead |
  | `estimate` | a labelled estimate went out (§5) | Lead (follow-up line) |
  | `qualified` | serious request that needs R&D (§6): R&D request raised | Lead + R&D request |
  | `quote` | R&D priced it / staff sent a formal quotation | Priced / Quoted |
  | `sample` | a sample or development is under way or sent | Developing / Sample out |
  | `proceeding` | the customer said they want to go ahead | Quoted (follow-up line) |
  | `order` | invoice issued or deposit confirmed by staff (owner, 2026-11-06) | staff move it in ERP |
  | `lost` | said no, or quiet 7+ days (always with a reason) | lost (staff "yes") |
- Still held and unchanged: sample fee (PR-C-0019), design fee, shipping policy (_TBD_).
