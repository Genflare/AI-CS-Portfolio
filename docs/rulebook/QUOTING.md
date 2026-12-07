> Sanitized portfolio copy of `Pricing/QUOTING.md`, regenerated 2026-12-07.

# Quoting and estimates (owner ruling OR-2026-11-23-Q)

**Owner, 2026-11-23:** automatic replies to price questions give a quote or a clearly labelled
**estimate** from our data, instead of "we'll get back to you on the next working day / about your
quotation". Estimates are fine as long as the message itself says it is an estimate. ERP's R&D fast
quotes are the main source. For a custom formulation, first give the best approximation from the
nearest fast quote.

This ruling **overrides**, for labelled estimates only:
- `../CLAUDE.md` rule 2 and rule 4 (prices),
- `../FLOW.md` §5 and §8 ("with a quote on Monday"),
- `../OEM/AFTER-HOURS.md` §4 ("the price of their product or any quotation") and the
  "about your quotation" part of §5,
- the "Never auto-answer: prices / quotations" lines in the channel CLAUDE.md files,
- PR-B-0014 ("never reuse a price quoted to one customer as a list price for another"). A past
  quote may be used as the basis of an **estimate range**. It is still never a list price, never
  "your price", and the other customer is never named.

It applies to every session, at every hour, under FLOW §3 step 4 and §3c. If staff replied in the
last 15 minutes or are still in the chat, send nothing automatic. Staff quote it themselves.

## Where the numbers come from (in this order)

1. **`erp-fast-quotes.md`** (this folder): prices R&D quoted on ERP fast quotes, by format.
   Use the SUMMARY ranges.
2. **Owner-approved fees and MOQ** in `../../Customer Service/_Shared/COMPANY-KNOWLEDGE.md`:
   - MOQ table PR-C-0018;
   - extra-service list PR-C-0015;
   - the formula exclusivity fee (A45);
   - DRC list A30, in USD, with its own limits.
3. **Staff-sent quotes** (Staff B's `quotations/_tools/quote-*.json`, Staff A's `my-customers.md`).
   Use these only to fill a gap in 1, and only as an estimate range.

The session that holds ERP (Staff A's) may also look up a fast quote directly. The others use
`erp-fast-quotes.md`. Never read another customer's name, contact or product name out to a
customer.

## How to estimate

1. **Match** the format (capsule, tablet, powder sachet or stick, tub or pouch, coffee or tea,
   cream, pet, and so on), the serving or pack size, and the quantity asked. If no quantity is
   given, use the MOQ from PR-C-0018.
2. **Give a narrow range** per unit at that quantity, taken from the 2–5 **closest rows**, not
   from the whole format summary. A whole format can span a more than 50-fold price range, for example powder sachets
   at 10k.
   - The closest rows match the product type (collagen, whey, electrolyte, herbal and so on), the
     fill weight or serving, and the unit (per sachet, per bottle, per kg).
   - Use the "What drives the price" bands.
   - If you can't narrow the range to within about ×2, ask first for the serving size and key
     actives, then give the band.
   - Skip rows tagged [unclear] and the "Not priced / unclear" codes.
   - Round to 2 decimals. Prices are in MYR, ex-works.
3. **Custom formulation** (their own actives or a new formula): give the nearest comparable fast
   quote's range first, say it is an approximation, and say the actives and dose move the price.
   Then gather what R&D needs (actives and amounts, serving size, format, packaging, quantity,
   target market).
4. **Say what's in and what's out.** The figure is the product (formula and filling) per unit.
   - Printed packaging, boxes and labels, design, the sample, registration, tests and shipping are
     separate.
   - Quote any of those only from the approved PR-C-0015 list.
   - Bigger quantities bring the unit price down.
5. **Log it.** Add a line to the persona's `auto-replies.md` with the source: the RND codes or
   "PR-C-0018" and so on. Add a line to `enquiries.md`. Flag the chat **ⓘ Estimate sent** for
   staff (not ⚠ Needs human, unless something else in the chat needs them).

## The message must say it is an estimate

Every price message carries an estimate line in the customer's language. VOICE.md applies: keep
the meaning, vary the wording. For example:
- EN: "This is an estimate based on similar products we've made. The final price depends on your
  formula, packaging and quantity, and our team will confirm it in your quotation."
- MS: "Ini anggaran berdasarkan produk yang serupa yang kami pernah buat. Harga akhir bergantung
  pada formula, packaging dan kuantiti, dan team kami akan sahkan dalam quotation tuan/puan."
- ZH: 「这是根据我们做过的类似产品给的预估价，最终价格要看配方、包装和数量，同事会在正式报价单里确认哦。」

## Still held (no figure in an automatic reply until the owner lifts it)

- **Sample fee in any form** (two candidate figures, standard vs new formula, PR-C-0019 pending; never the old USD figure).
- **Design fee** (two conflicting figures).
- **Below-MOQ: allowed from ERP rows only (owner, 2026-11-23 13:1x).**
  - **When:** `erp-fast-quotes.md` has a close row (same type and fill) at a comparable small
    quantity, for example 1,500 or 5,000 sachets.
  - **What to send:** a labelled estimate at that quantity from those rows. Add that smaller runs
    cost more per unit, and that the team confirms whether that quantity can be run (Q-0010: the
    boss decides each trial run, so never promise the run itself).
  - **Never extrapolate.** No ×2, no +10–15%, no figure from the MOQ price.
  - **No close small-quantity row:** say smaller runs cost more per unit and the team will confirm.
    Still collect the details.
- **Payments:** confirming totals, deposits, "so we pay X, correct?", discounts, negotiating, and
  matching a competitor's price. These stay with staff (⚠ Needs human).
- **The never-quote list:** the US FDA package price, the design-gift figure, the DRC per-unit
  USD price or the Alibaba listing price, prices in RMB, "quote from 100 units", and Halal cost in
  chat.
- **Formats we don't make: softgels / soft capsules** (staff-taught, Staff B 2026-10-28, SM A52;
  AFTER-HOURS §3; owner confirmed 2026-11-27). Never price them or say R&D will check them. Say warmly that we can't make
  softgels at the moment, and offer hard capsules, tablets or powder instead (HOUSE-RULES §1.4).
  This list is about price data only and never means we make a format.
- **Also formats we don't make (approved answers, never "R&D to price"):** gummies
  (PR-C-0016) and liquids taken by mouth, e.g. ready-to-drink shots in vials or bottles
  (PR-C-0009, narrowed by owner 2026-10-22). Use those approved answers warmly and offer
  powder, sachets, capsules or tablets (HOUSE-RULES §1.4). Topical serums and sprays stay below.
  (Main, 2026-11-29: aligned with COMPANY-KNOWLEDGE.)
- **No data:** effervescent, lozenges, jelly, serums, sprays,
  sunscreen, pet tablets, blister packs, shipping and foreign registration fees. Say honestly
  that this one needs R&D to price, gather the details, and give the timing per rule 2.
  (Production lead time is no longer held: use the owner's 2026-11-26 wording in
  COMPANY-KNOWLEDGE, "generally about 2–4 months, sometimes around 1 month if we're lucky".)
- **No close row is rare, so check twice.** Before saying "no data", look for the nearest row
  of the same form (capsule, tablet, sachet, stick, bottle of powder) even if the active
  ingredient differs, and give that as a labelled estimate ("for a similar capsule product,
  roughly…; your exact formula will change this"). If the serving size, quantity or format is
  unknown, give a range from the closest rows for a typical size, say which size you assumed,
  and ask for theirs in the same message (owner, 2026-11-26: fix the "pricing tomorrow"
  replies).
- **Retail channels are unchanged:**
  - Shopee, Lazada and TikTok: only the listing price.
  - Skincare WhatsApp prices: still held.
  - <pet brand>: website prices only.

## Changelog
- 2026-11-23: created by main from the owner's ruling.
- 2026-11-23 12:45: `erp-fast-quotes.md` compiled read-only from ERP (153 fast quotes, 143
  priced, 438 lines). Closest-rows rule added. ERP figures are mostly "Ingredient MOQ", so
  packaging is always separate.
- 2026-11-23 13:15: the owner allowed below-MOQ estimates from ERP rows only (no extrapolation;
  the run itself is still not promised).
