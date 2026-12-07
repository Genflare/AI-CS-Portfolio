> Sanitized portfolio copy of Customer Service/_Shared/enquiries/README.md, regenerated 2026-12-07.

# Enquiry log (owner, 2026-11-16)

An **add-on** for tracking what customers ask and where they go quiet, so the weekly report can
show it with real counts. Replying, learning, keeping each conversation going and passing chats to
the right person come first. This log never delays a reply, never needs an extra chat opened and
never needs an extra page read. Fill it in from what you already read and sent in that check.

## Where
Each persona keeps its own `enquiries.md` in its own folder:
- OEM: `Customer Service\{Staff A,Staff C,Staff B,Staff D}\enquiries.md`
- Skincare: `Customer Service - Skincare Brand\Skincare\enquiries.md`

The weekly report reads all of them. Nobody writes in another persona's file.

## When
- After you send, draft or read a message from one of **your own** customers, update that
  customer's row. Do it after the send and your usual logs, in the same check, with one edit.
- If the customer has no row yet, add one. If they come back after being `lost`, reopen the
  same row.
- In the 9 a.m. summary, mark rows **quiet** from the file alone, with no browser. A row is quiet
  when the customer's last message is 3 or more days old and the last message in the chat is ours.
- Leave out suppliers pitching to us, spam, staff and our own group chats.

## Columns (one row per customer, newest activity at the top)
```
| first contact | last customer msg | brand | channel | customer | asked | product / form | source | stage | waiting on | went quiet after |
```
- **first contact, last customer msg:** `MM-DD` (e.g. `11-14`).
- **brand:** `OEM`, `Skincare` or `<pet brand>`.
- **channel:** `WhatsApp`, `Alibaba`, `Instagram`, `TikTok`, `Shopee`, `Lazada`, `TikTok Shop`
  `Duoke` or `email`.
- **customer:** short name or handle only. Never a phone number, email or order number.
- **asked:** one or more of the types below, joined with `+`, the main one first. Add a type each
  time the customer asks something new; don't count a repeated question again.
- **product / form:** a few words (e.g. `collagen sachet`, `coffee premix`, `whey tub`).
- **source:** an AD key (`AD-05`) for an ad lead, otherwise `organic`, `existing` or `?`.
- **stage:** use the ad-lead stages from `_Shared\campaigns\README.md`: `enquiry`, `replied`,
  `form`, `quote`, `sample`, `invoice`, `deposit`, `lost`. Marketplace and Skincare buyers use
  `question`, `ordered`, `after-sale` or `resolved`.
- **waiting on:** `us` if the customer is waiting for our answer, `them` if we're waiting for
  theirs, `-` if neither.
- **went quiet after:** fill this in only when the row is quiet or `lost`. Use the last thing we
  sent before they stopped: `welcome`, `our question`, `product info`, `price`, `MOQ`,
  `sample fee`, `quote`, `design fee`, `registration answer`, `OEM form` (we sent the
  requirements form or its questions), `holding line` (we hadn't really
  answered), `slow reply` (we took over 24 h), or `other: <2-3 words>`. Otherwise use `-`.

## Question types (fixed list)
`price` · `MOQ` · `sample` · `product info` (what you make, ingredients, can you make X) ·
`form not made` (gummies, liquids, jelly…) · `halal/registration` (Halal, NPRA, FDA, export papers) ·
`packaging/design` · `delivery/stock` (lead time, shipping, stock, order status) ·
`health claim` (benefits, safe for diabetics…) · `how to use` · `complaint` ·
`partnership` (distributor, agent, MLM, dropship) · `meeting/visit` ·
`documents` (NDA, COA, stability test, certificates, contracts) · `payment/invoice` (proforma,
how to pay, deposit) · `none yet` (only the ad's first line, a greeting or a name card so far) ·
`other` (only when nothing above fits; add 2-3 words, e.g. `other: formula IP`)

## Example
```
| first contact | last customer msg | brand | channel | customer | asked | product / form | source | stage | waiting on | went quiet after |
|---|---|---|---|---|---|---|---|---|---|---|
| 11-14 | 11-14 | OEM | Instagram | Customer A | sample+price | - | AD-05 | enquiry | us | - |
| 11-10 | 11-12 | OEM | WhatsApp | Customer B | price+packaging/design | 4 products, boxes | organic | quote | them | - |
| 11-06 | 11-08 | OEM | Alibaba | Customer C | price+MOQ | coffee | organic | lost | - | quote |
```
