> Sanitized portfolio copy of AUTO-REPLY/Store/PROGRESS.md, 2026-12-07.

# CS store: progress log

Owner approval (2026-12-07, typed in the review session): "Yes, start stage 0, with a tester to
watch and flag any problems that might be very large/can't be fixed. If no major issues arise,
automatically progress to the further stages too."

Owner, same day, through main: "instead of a daily backup, let's make a backup every 4 hours."
Main, same day: anything large or unfixable is flagged to main at once; the owner hears before
an automatic stage step, not after.

Plan and gates: `..\Reviews\DESIGN-cs-store-2026-12-07.md` (section 0 first). Contract:
`SPEC.md` (version 1.1). Newest entry at the bottom.

| Date | Stage | What happened | Gate |
|---|---|---|---|
| 2026-12-07 | 0 Build | Feasibility proved: built-in SQLite from a script, about 250 ms a call; 8 simultaneous claims, 1 winner. SPEC 1.0 written. Builder and independent tester started. | open |
| 2026-12-07 | 0 Build | Independent design review: **no showstopper**; 7 major faults in SPEC 1.0, all fixed in SPEC 1.1 (never rewrite old files; claims also checked in every `claims.md`; `check-start` always shows the switch; browser lock stays on files until stage 4; importer cannot double-count; journal kept for good so undo stays 5 minutes; watchers stay on file age). Owner added the 4-hourly backup, 7 days kept, daily restore test. Stage 1 moved to Tue 15 Dec; February dates moved off Chinese New Year. Builder told to rebuild to 1.1. | open |

## Stage dates (after the review)

| Stage | Date | Step |
|---|---|---|
| 0 | by Fri 11 Dec | Build to SPEC 1.1, tests pass, hands-on tester finds nothing major |
| 1 | Tue 15 Dec | Create `C:CSStore`, deploy, first import and backup; main adds `backup auto` and `import` to its watchdog job |
| 1 gate | Mon 21 Dec | Five days of shadow: lines parsed, restore test passing, no effect on any check |
| 2 | Tue 22 Dec, Wed 23 Dec | Pilot: Staff D, then Skincare (WRITE-BOTH) |
| — | 24 Dec – 3 Jan | No new switches |
| 3 | 5, 6, 7 Jan; 12, 13 Jan | WhatsApp check, Staff B, Staff A; Staff C, report sessions |
| 4 | 26, 27, 28 Jan; 2 Feb | Sessions stop reading the old files, one record kind per day |
| 5 | 16 Feb, 23 Feb | Answers as small files |
| 6 | week of 2 Mar | Tidy |
