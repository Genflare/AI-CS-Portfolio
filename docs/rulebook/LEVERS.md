> Sanitized portfolio copy of AUTO-REPLY/LEVERS.md, regenerated 2026-12-07 (condensed).
> The rules, the lever table and the per-lever "how it works" sections are kept. The
> per-refresh note compiles, use counts and readiness checks (2026-12-01 to 2026-12-04) are
> reduced to counts; individual chat cases, customer names, store-buyer handles and
> customer-specific figures are removed.

# Levers: switching on the topics bots used to leave to staff (owner, 2026-12-01, OR-2026-12-01-F)

Owner: "add a lever for the not automatic because of our own rules. Totals, Payments,
Complaints, health claims, stock, and delivery dates can be inferred or given estimates. Once we
have enough in the approved notes (and make sure these are all written down). We're allowed to
turn on the levers allowing for those, Exceptions are if we're unsure here, then only ask a
staff."

The aim is a fully automatic CS system. Each lever below covers one topic that FLOW §5 keeps
for staff. **OFF = the old rule (staff answer it). ON = the bot may answer it automatically**,
from approved notes or as a clearly labelled estimate or inference.

## How a lever works

1. **Notes first.** Every lever answer comes from written, approved notes: an owner ruling,
   COMPANY-KNOWLEDGE, a persona KNOWLEDGE.md **Approved** entry, a CS-taught answer, or a
   staff-proven answer (same answer 3+ times in 30 days, no correction). Personas tag new ones
   `[LEVER:<name>]` in their KNOWLEDGE.md; the learning refresh copies them into the lever's
   **Notes** list with the source. If it isn't written down here, it doesn't exist.
2. **Ready.** A lever is ready on a channel when its notes cover every case in its "Ready when"
   column. Then main turns it **ON for that channel** (owner allowed this), writes the date in
   the State column and tells the owner in one line. The owner can switch any lever off at any
   time.
3. **When ON:**
   - Use the matching note at High confidence (FLOW §3a), or infer from the notes and what you
     can see (the platform's order page, the staff quotation in the chat, the listing) and say
     it's an estimate ("about", "usually", "based on your quotation").
   - **Unsure → staff.** No matching note, notes disagree, the customer is upset or threatening,
     a lot of money, or any medical risk: send at most the "let me check" line (VOICE §4a), draft
     the answer, flag ⚠ Needs human. Never guess.
   - Log it in `auto-replies.md` with `[LEVER:<name>]` and the note IDs used.
4. **Still never, lever or not:** typing bank account numbers or wallet addresses; any change of
   payment details; promising a refund, return or compensation (staff only; the one approved
   wording is PR-D-0012, Shopee's own automatic refund for an order Shopee cancelled, never a
   refund from us); saying a product cures, treats or prevents a disease; saying a payment
   arrived unless it is verified exactly as FLOW §5a step 1 says (a Wise or bank notice in our
   own mailbox, the platform's own payment record, or a ERP payment record; owner, 2026-12-07:
   "Also a ERP payment record").

## The levers

| Lever | ON means the bot may… | Ready when the notes cover | State |
|---|---|---|---|
| **Totals** | add up figures already given in the chat (staff quotation, approved price list, the platform's own total): goods + shipping + extras, deposit/balance at 60/40; always "based on your quotation, the total comes to …; the invoice confirms it" | currency, what's included (shipping, tax, packaging), rounding, 3+ staff-approved worked examples per channel | OFF |
| **Payments** | explain how to pay and what happens after (approved terms); say a payment is recorded **only** when it is verified as FLOW §5a step 1 says | approved payment wording ✓ (PR-C-0020, PR-C-0005); where to check receipt (ERP payments, platform status); what to say while finance checks | Terms: **ON** since 2026-11-25. Receipt: **ON only for a payment verified as FLOW §5a step 1 says** (Wise/bank notice, platform record or ERP payment record; owner, 2026-12-02 and 2026-12-07): verify, thank, mark unread for staff |
| **Complaints** | acknowledge, apologise like a person, collect what staff need (order no., photos, batch, what happened), and give the approved fix for that case | late parcel, missing item, damaged, wrong item, taste/texture/caking, a reaction (always also to staff), each with its approved fix | OFF |
| **Health claims** | describe a product with its approved wording (listing, registration, approved notes) and plain ingredient facts; add "for a medical condition, please check with your doctor" | an approved claims list per product and market | OFF |
| **Stock** | say whether something is available, from the platform's stock status or a staff stock note; "restocking" if noted; no restock date unless a note gives one | per-product status notes (in stock / restocking / delisted) and where the bot reads stock | **Shopee: ON** since 2026-12-01 (owner: "just claim if it's available or not based on shopee … if shopee is constantly wrong, switch it off"). Other channels: OFF |
| **Delivery dates** | give a labelled estimate from the approved shipping rules (cut-off times, courier ranges); for an existing order, read the platform's tracking status | shipping rules per channel (Shopee, Lazada, TikTok, DRC export, OEM delivery), cut-offs, weekends and holidays | **ON for Shopee and Lazada, dispatch only** (owner, 2026-12-01); OFF elsewhere |
| **Shipping cost** (added by the owner 2026-12-02, OR-2026-12-02-F) | give a **labelled** shipping estimate read from a courier's own quote page (UPS and our other couriers) in a tab the owner has signed in: destination country/city, weight or carton count, service; "estimate from <courier>, final cost confirmed in your quotation" | the courier accounts signed in for the session that checks rates; carton weights per product | **ON for couriers the owner has signed in** (none yet). Otherwise staff ask for quotes on our WhatsApp group; the session drafts the ask |

Refunds and returns are not on the owner's list, so they stay with staff.

## Shipping-cost lever: how it works (owner, 2026-12-02)

Owner: "We'll log in to UPS to check the prices there. and our other couriers as well. I'll log
them in to a session. Otherwise, we ask for quotes on the whatsapp group."
- The owner signs the courier sites in, in one session's tab group (which session: owner to
  say). Only that session reads rates; other personas send it the destination, weight/cartons
  and service, and it answers with the figure.
- Use the courier's own quote/rate tool. Enter only the shipment details (country, city or
  postcode, weight, size, service). Never book, pay, create a shipment or change the account.
  The press-once Login rule applies if it signs out.
- Every figure goes to the customer labelled as an estimate, with the courier and service named.
  DDP or duties: say they're not included unless the courier page shows them.
- No courier signed in, or the page can't quote it (sea freight, bulky cargo): staff ask on our
  WhatsApp group. The session drafts the ask for its staff member; it never posts in the group.

## Shopee and Lazada delivery-dates lever: how it works (ON since 2026-12-01, dispatch only)

Owner, 2026-12-01: "Yes, dispatch only".
- **Allowed:** answer *when the order ships* from PR-D-0002 (Staff D KNOWLEDGE):
  - Orders placed Monday to Friday ship the same day. There is no cut-off.
  - Orders placed on a Saturday, Sunday or public holiday ship on the next working day.
  - Lazada has the same rule.
  - After dispatch, the buyer tracks the order on the order page. For an existing order, the
    bot may read the platform's own tracking status and say what it shows.
  - Word the reply per VOICE.md. The approved Shopee shortcuts and AI Q&A carry the meaning.
- **Not allowed (still staff):**
  - When it will *arrive*. Give no courier arrival range or day count, because no approved
    range exists yet.
  - Lost or late parcels, or a parcel that tracking shows as stuck.
  - Any promise that beats the platform's own dates.
  - TikTok Shop (PR-D-0004 differs; lever OFF there).
- **Unsure → staff:** the order isn't found, the tracking and the order status disagree, or the
  buyer says the parcel never came.
- **To widen it:** once Staff D or staff approve a courier arrival range per channel (tagged
  `[LEVER:delivery]`), main may extend the lever to arrival estimates and tells the owner.

## Shopee stock lever: how it works (ON since 2026-12-01)

- **Source:** the listing's own stock on Shopee (Seller Centre product page or the buyer-facing
  "stock" figure / "sold out" state) at the moment you answer. Read it fresh every time.
- **Say:** available / not available, as Shopee shows it. Shortcut #1 ("It is available") may
  be used only when Shopee shows stock. Out of stock or delisted (e.g. a delisted coffee
  product): say it's not available right now; for an order Shopee can't fulfil, hand it
  to staff. No restock date unless a note gives one.
- **Unsure → staff:** listing not found, stock shows but the listing is paused, or a staff note
  disagrees with Shopee.
- **Switch-off rule:** log every case where Shopee's stock turned out wrong (a buyer couldn't
  order, staff had to correct us, an order was cancelled for no stock) in Staff D's run-log as
  `stock-mismatch`. **2 mismatches in 7 days → Staff D's session switches this lever OFF here,
  tells Staff D and main in one line.** Main tells the owner.

## Notes (compiled by the learning refresh)

Each note line in the working file reads `ID · channel · case · approved meaning · source ·
date`. Condensed here to the notes per lever as of the 2026-12-04 midday compile:

| Lever | Written notes | What they cover |
|---|---|---|
| Totals | 3 | 1 worked example on Alibaba (ST-C-0056: goods + shipping said line by line; marked "worked example only") = **1 of 3** needed; 2 staff-taught notes on what a WhatsApp OEM quotation excludes (shipping, customs, duties; never DDP) |
| Payments | 4 | approved payment wording (PR-C-0020, PR-C-0005, Alibaba OEM 60/40 OR-2026-11-26-C); quotation is product-only, shipping never folded into the deposit (staff-taught); Shopee-cancelled-order refund note (PR-D-0012) |
| Complaints | 1 | Shopee-cancelled order (PR-D-0012) = **1 of 6** cases |
| Health claims | 0 | no approved claims list per product; two Skincare entries still in Pending review |
| Stock | 1 | the owner's 2026-12-01 Shopee stock ruling (Shopee's stock is the source; delisted = not available; 2 mismatches in 7 days switch it off) |
| Delivery dates | 6 | Shopee/Lazada dispatch rule (PR-D-0002 and Staff D's dispatch-only note); Alibaba sea-freight typical transit ranges by region (ST-C-0060), 4-carton sea minimum and no door-to-door customs (ST-C-0061), UPS restricted-country list kept internal (ST-C-0063); WhatsApp OEM "shipping quoted before goods ship" (staff-taught). All Alibaba ones staff-taught, each send approved by Staff C |
| Shipping cost | 0 | no courier signed in; one staff figure for a single buyer's order was tagged but listed as **customer-specific, not a lever note** ("so nobody reuses the figure for another buyer") |

**Lever uses counted 2026-12-01 ~17:30 to 2026-12-04 13:25** (six refresh windows):
payments terms **1**, payment receipt **0**, stock **2** (both Staff D's session on Shopee: one
correction of Shopee's own AI assistant, one "not available right now" for a delisted item),
`stock-mismatch` **0**, delivery (dispatch only) **0**, totals **0**, complaints **0**, health
claims **0**, shipping cost **0**. **No use outside a lever's limits in any window.** Each window
also lists near misses checked and found not to be lever uses (address-only gathering, "shipping
not included" price lists, staff sends on their own approval word).

**Readiness checks (every refresh, against the "Ready when" column):** no lever newly met its
"Ready when" in full in any window. Closest: Totals on Alibaba (1 of 3 worked examples);
Alibaba delivery dates (sea ranges only, no air or express ranges, cut-offs or holidays);
TikTok Shop delivery blocked by the unresolved 2 p.m. cut-off (PR-D-0004). Skincare and <pet brand>: no
approved lever notes.

**Shopee's own Chat AI Assistant** (a Shopee feature, not one of our levers) was ON from
2026-12-01 on the owner's "Yes, turn it on", with a watch to 2026-12-04 and the owner's
condition "a refund promise: switch it off at once and tell main". It logged 4 errors (a wrong
"available", a wrong stock count, a return promised twice, an unreviewed product line). On
2026-12-03 the session's attempt to switch it off was blocked by the harness permission check;
the session did not retry or work around it and told main. **Switched OFF 2026-12-04 ~10:00 on
Staff D's instruction**, verified after reload.

## Changelog (condensed)

- 2026-12-01: created by main from the owner's ruling. All levers OFF except payment terms
  (approved 2026-11-25). Later the same day the owner turned the **Stock lever ON for Shopee**
  and, at ~17:30, the **Delivery dates lever ON for Shopee and Lazada, dispatch only**.
- 2026-12-02 (main): owner decisions. **Payments: receipt ON for a verified Wise/bank notice
  only** (FLOW §5a). **New Shipping-cost lever**, ON for couriers the owner signs in (none yet).
- 2026-12-01 to 2026-12-04 (learning refresh, six compiles): notes copied from persona
  KNOWLEDGE.md files, uses counted, readiness checked per channel; no State changed by the
  refresh.
- 2026-12-07: owner added the ERP payment record as a valid verification source.
