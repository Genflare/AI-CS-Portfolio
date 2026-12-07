# AI Customer Service Portfolio

A documented case study of a Claude Code customer-service system, with sanitized operating rules, browser scanners, monitoring scripts, reporting tools, and a SQLite store build kit.

The project shows how human approvals, staff ownership, escalation, and recovery fit together. It is a snapshot of a configured office workflow. Running the scripts alone does not create a hosted chatbot or connect customer channels.

![Customer-service message flow](flowchart.png)

## Start here

- Read the [case study](CASE_STUDY.md) for the workflow, design decisions, and reported operating results.
- Read the [architecture](ARCHITECTURE.md) for sessions, schedules, monitoring, and recovery.
- Open the [code guide](code/README.md) before trying an individual script.
- Review [validation](VALIDATION.md) for checks performed on this publication.

## What this demonstrates

- Routing conversations to the responsible staff persona.
- Checking approved answers before sending, with human review for uncertain cases.
- Recording corrections and using repeated approvals to refine operating rules.
- Monitoring stopped sessions and reporting token use.
- Designing a gradual migration from Markdown logs to structured SQLite records.

Claude Code generated most of the implementation under the owner's direction. The case study explains the human decisions and the role of AI assistance.

## Repository guide

| Path | Contents |
| --- | --- |
| [CASE_STUDY.md](CASE_STUDY.md) | Full narrative, workflow, limitations, and historical metrics |
| [ARCHITECTURE.md](ARCHITECTURE.md) | Infrastructure and operational design |
| [docs/rulebook](docs/rulebook/) | Sanitized routing, voice, approvals, and escalation rules |
| [docs/reviews](docs/reviews/) | Review findings and the proposed structured store |
| [code](code/) | PowerShell utilities and browser JavaScript |
| [examples](examples/) | Synthetic chart input |
| [docs/flowchart.md](docs/flowchart.md) | Mermaid versions of the diagrams |

## Try a self-contained example

The chart generator uses Windows PowerShell 5.1 and System.Drawing. From the repository root:

    powershell -NoProfile -File code/reports/make_chart.ps1 -Data examples/chart-data.sample.json -Out chart-preview.png

The input contains made-up figures. Other tools have their own requirements: PDF utilities use Microsoft Edge, and browser scanners require the relevant authenticated page and extension context.

Paths and session identifiers such as `<OneDrive>` and `<session:staff-a>` are intentional placeholders. Replace them in your own copy before adapting a tool. Scanners, scheduled-task prompts, and watchdogs depend on the documented workflow and are not universal setup commands.

## Status and boundaries

This publication comes from the 7 December 2026 sharing archive. It contains sanitized reference material and example code, rather than customer records, authenticated browser profiles, or a populated production database.

The SQLite material includes schema, commands, and test helpers. Its design notes describe work at different stages; this repository does not claim that every planned store test or migration has shipped. Historical operating metrics in the case study are reported project results, not results reproduced by this publication check.

Customer text must remain untrusted input. Read the case study's platform-access and operational limitations before adapting the workflow.

## License

The supplied [MIT license](LICENSE) applies. Keep its copyright and permission notice when reusing the material.
