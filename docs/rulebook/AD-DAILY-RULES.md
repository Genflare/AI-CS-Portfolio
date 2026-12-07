> Sanitized portfolio copy of `Ad Daily/RULES.md`, regenerated 2026-12-07.

# Daily ad report to Staff A (owner, 2026-12-02)

Owner: "give Staff A, on Telegram, a quick concise summary on which customers and from where they
come from… an easy to view chart too." Its purpose: "identifying what ads are doing well and what
we should run or stop, we just need clear, easy to read data." Then: **"We don't need to suggest
what to keep, add, and continue, just give the data so that we can decide it."**

So this report gives **data only**. It has **no verdicts, no recommendations, no "best/worst", and
no keep/stop/watch/fix** wording, in the text or on the chart. It runs **every working morning**
(Mon–Fri, before 9:00). Main wrote it for the session that sends it. Follow it exactly and don't
improvise new metrics.

## Sources (read-only)

All paths are under `<OneDrive>\`.

- `Customer Service\_Shared\campaigns\ads.md`: each ad's key, status (running or ended),
  platform and what it sells.
- `Customer Service\_Shared\campaigns\leads.md`: one line per lead (first-contact date, key,
  platform, short name, handler).
- **Stages:** `Customer Service\Staff A\ad-leads.md` and `Customer Service\Staff B\ad-leads.md`
  hold each lead's stage. These are often stale ("enquiry" long after the chat moved on). So
  **also** check each persona's `enquiries.md` for the same customer, and use the **furthest**
  stage found in either file.

## Counting

- **Drop:** `duplicate`, `supplier`, `not-a-lead`.
- Count `AD-07?` with AD-07 and show it as "(n unconfirmed)". `AD-?` is its own row: "Meta ad, not
  yet matched".
- `organic-?`, `web`, `web-form` and `referral` are not ads. Show them on their own rows under
  "Not from an ad", using the same columns, so they can be compared with the ads.
- **Stages, per lead (furthest one):**
  - **no reply:** `enquiry`, nothing after the ad's pre-filled line.
  - **replied:** they answered **after** our first reply (welcome or price list).
  - **serious:** `form`, `quote` or `sample`.
  - **order:** `invoice` or `deposit` (staff-confirmed only).
- **Windows:** each number is shown as `<last 14 days> (<all time>)`. Never three numbers in a
  row.
- **Per ad, also:**
  - the **date of the newest lead**, so a silent ad is visible as a fact, not a verdict;
  - **new since yesterday's report**, from yesterday's `counts-<date>.md`.

**Facts to state where they apply (data limits, not advice), in one short line:**
- **AD-04 (TikTok):** leads carry no card and are only found by asking, so the count is low.
- **AD-08 (Google):** only tagged when the customer says Google. Some `web` leads may be Google.
- **AD-07 / AD-08:** sell ready <coffee product>, not OEM.
- **Spend:** no spend figures here, so no cost per lead. Never guess at spend.

## The Telegram message (Staff A's direct chat "Staff A" only, no groups)

At most 14 lines, plain English, numbers only:

```
📣 Leads by ad, <date>  (last 14 days (all time))
New since yesterday: <n> (<key n, key n>)

<one line per ad: running first, then ended>
<KEY> <what> · <platform> · <running/ended>: <leads> leads · <replied> replied · <serious> serious · <orders> orders · newest lead <date>

Not from an ad:
Organic / unknown: <same columns>
Website: <same columns>
Referral: <same columns, if any>
Totals: <leads> leads · <serious> serious · <orders> orders (<serious from ads> of the serious came from ads)
<data-limit line(s)>
```

- **Never** phone numbers, emails, addresses or customer text. No customer names.
- No adjectives that judge an ad ("good", "weak", "best"). Only the numbers and dates.
- It must make sense to someone who sees only this message.

## The chart (one PNG, sent with the message)

- Use the layout of `chart-2026-12-02-layout.png` in this folder: one block per ad with its
  name, and a stacked horizontal bar with counts inside. **Remove the coloured verdict tags and
  reason lines.** In their place, show one plain line per ad, e.g. "11 leads · 1 serious · newest
  lead 11 Nov".
- Bars cover the **last 14 days**, stacked `no reply` / `replied` / `serious` / `order`. Use one
  colour-blind-safe sequence, darker the further along.
  - Running ads first, ended ads greyed.
  - The not-from-an-ad rows go last, under a thin divider, using the same bars.
- **Title:** "Leads by ad, last 14 days (as of <date>)". Big, phone-readable labels. No names or
  phone numbers.

## Running it

1. Read the sources and count. Save the counts as `counts-<date>.md` in this folder (the next
   day's "new since yesterday" comes from it).
2. Build the message and the PNG with `make_chart.ps1` in this folder (there is no Python on this
   PC). Save them as
   `report-<date>.txt` and `chart-<date>.png`.
3. Check before sending:
   - the per-ad totals add up to the leads.md count minus dropped lines;
   - no digits that look like a phone number;
   - no verdict or advice words (keep, stop, watch, fix, best, worst, recommend, should);
   - at most 14 lines.
4. Send to Staff A's direct chat by the method in `AUTO-REPLY\Weekly Report\TELEGRAM.md`.
   - Don't send while `AUTO-REPLY\Weekly Report\report-lock.md` says LOCKED.
   - Leave Telegram as you found it.
   - If the access request is declined or Telegram can't be reached, don't look for another
     route: save the files and tell main in one line.
5. Log one line in `run-log.md` here: time, sent or not, and total leads.

## Changelog
- 2026-12-02: first run sent at 17:05, names-heavy. Main wrote this spec.
- 2026-12-02 (owner): no verdicts or suggestions, data only.
