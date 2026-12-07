# Code

Small, dependency-free scripts (Windows PowerShell 5.1 and browser JavaScript). The Claude Code
sessions call them through their tools; people can run them by hand too.

## Before you run anything

- **Placeholders.** Paths are shown as `<OneDrive>`, session ids as `<session:…>`, and brand
  names as `<OEM brand>` and similar. Replace them with your own before running.
- **Windows only.** The PDF tools drive Microsoft Edge in headless mode from its default install
  path, and the chart uses `System.Drawing`.
- **Internet for the PDF tools.** They load pdf.js 3.11.174 from cdnjs at run time. If you
  handle confidential documents, download pdf.js once, check it, and point the `<script>` tags at
  your local copy instead.
- **Platform terms.** The scanners read WhatsApp Web and Duoke pages through a browser
  extension. Automating WhatsApp outside its official Business API is against WhatsApp's terms
  and can get a number banned. See "Risks" in the main README.

## Files

| File | What it does |
|---|---|
| `scanners/whatsapp-scan.js` | Runs in the WhatsApp Web tab through the browser extension's JavaScript tool. Scrolls the chat **list** only, so nothing is marked read. It returns waiting chats by handler label and new enquiries that missed the welcome template, diffed against the previous scan kept in page memory. Edit the two settings at the top (handler labels, template text) for your own setup |
| `scanners/duoke-scan.js` | The same for the Duoke marketplace inbox, with a logged-out check, since a second login kicks the first |
| `monitoring/watchdog.ps1` | Minutes since each persona or check log was written, plus new "Sign-in needed" lines (state kept in a JSON file next to the script) |
| `monitoring/revive.ps1` | Read-only staleness report used by the auto-revive task |
| `scheduled-task/cs-auto-revive.md` | The prompt of the app-level scheduled task that wakes stopped sessions |
| `reports/token-report.ps1` | Reads Claude Code's local session logs (token counts only, never message text) and prices them per model. The prices are hard-coded; update them when they change |
| `reports/make_chart.ps1` | Builds the daily per-ad chart (PNG) with System.Drawing, because the PC has no Python. Sample input: `../examples/chart-data.sample.json` |
| `reports/pdftext.ps1` | Text extraction from simple PDFs for the weekly report (limits in its header) |
| `documents/docx-to-pdf.ps1`, `watermark-pdf.ps1`, `patch-pdf-text.ps1`, `pdf-pages-preview.ps1` | Quotation document tools: Word to PDF, watermark, correcting text in our own PDF quotes, page previews. Each deletes its temporary files when done; add `-Keep` to leave them for checking |
| `tools/ctxscan.ps1` | Measures each session's context size over time from the local logs. It's how the review found that summarising at 1M tokens made every step re-read about 540K tokens |
| `store/` (**design and build kit**) | The "CS store": the format and the means to build it, not a filled database. `schema.sql` defines the SQLite tables (replies, approvals, claims, follow-ups, locks and more), and `cs.ps1` with `lib/` is the one command every session calls to create, migrate, write to, back up and check the database. It uses Windows' built-in SQLite through .NET, because the PC's application-control policy blocks compiled programs. The contract is `docs/reviews/STORE-SPEC.md`; the plan and stages are in `DESIGN-cs-store-2026-12-07.md` and `STORE-PROGRESS.md`. `tests/testlib.ps1` holds the test helpers; the test runner the SPEC lists (section 8) is written when the store is built |

The watchdog and the two scanners include the review's 7 Dec fixes: a locked log no longer
stops the run, and a missing list or zero rows read now gives a clear warning instead of
failing silently.

## Examples

```powershell
powershell -NoProfile -File reports\make_chart.ps1 -Data ..\examples\chart-data.sample.json -Out chart.png
powershell -NoProfile -File reports\token-report.ps1 -Detail
powershell -NoProfile -File documents\watermark-pdf.ps1 -InPdf quote.pdf -OutPdf quote-marked.pdf -Line1 "Prepared for <customer>"
```

If your execution policy blocks unsigned scripts, unblock the files you have read
(`Unblock-File`) rather than turning the policy off.
