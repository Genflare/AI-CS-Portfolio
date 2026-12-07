# Flowcharts

GitHub renders these Mermaid diagrams automatically. A static picture of the main flow is in
`flowchart.svg`.

## 1. One customer message, end to end

```mermaid
flowchart TD
    A[Customer writes] --> B{Channel}
    B -->|WhatsApp / IG / Messenger / TikTok| SS[SaleSmartly inbox]
    B -->|Alibaba / marketplace stores| DK[Alibaba · Duoke]
    B -->|Shopee / Lazada / TikTok Shop| SC[Seller centres]
    B -->|Skincare brand WhatsApp| TW[Skincare WhatsApp]

    SS --> W[WhatsApp check<br/>30-min scan, routes new leads]
    W --> R
    DK --> R
    SC --> R
    TW --> R

    R{Who owns the chat?<br/>FLOW §2} -->|owner persona| C
    R -->|new lead| ROT[Rotation Staff A ↔ Staff B] --> C
    R -->|staff on leave| COV[Cover persona drafts only] --> C

    C[Before-send checks · FLOW §3<br/>master switch · hours 5 min · claim · re-read · confidence]
    C -->|ready answer, High match| AUTO[Automatic reply<br/>worded per VOICE.md]
    C -->|Medium| DRAFT[Draft for staff]
    C -->|Low / never-automatic| STAFF[Staff handle it<br/>off-hours: friendly holding line]

    AUTO --> LOG[Log · mark unread if open-ended<br/>follow-ups at 1-2-5-15-30 min]
    DRAFT --> APP{Staff approve?}
    APP -->|approved unchanged| LEDGER[approvals.md]
    APP -->|edited / rejected| LEDGER
    LEDGER -->|10 unchanged in a row| AUTO

    STAFF --> IQ[Important questions queue] --> KN[Answer becomes approved knowledge]
    KN --> C

    LOG --> GA{Genuine OEM enquiry?}
    GA -->|yes| ERP[ERP lead · R&D request<br/>only on the staff member's own yes]
    ERP --> Q[Quote · sample · order]
```

## 2. The learning and reporting loop

```mermaid
flowchart LR
    LOGS[Persona logs<br/>auto-replies · approvals · enquiries] --> LR[Learning refresh<br/>twice a day]
    LR --> PB[learned.md playbooks<br/>usable answers · never-say]
    LR --> LV[LEVERS.md notes]
    LR --> AP[APPROVALS.md totals]
    LR --> CMP[Compliance findings] --> MAIN[Main session]
    MAIN -->|corrections| PERS[Persona sessions]
    OWN[Owner rulings] --> MAIN --> RB[Rulebook<br/>HOUSE-RULES · FLOW · VOICE · COMPANY-KNOWLEDGE]
    RB --> PERS
    LOGS --> REP[Weekly report · daily ad PDF · token report] --> TG[Telegram groups]
```

## 3. Keeping it running

```mermaid
flowchart TD
    PC[Office PC restarts] --> AS[Login starts Claude · Telegram · 2 Chrome profiles]
    AS --> REV[App task: auto-revive every 30 min]
    REV -->|session asleep or log stale 65+ min| WAKE[Wake session]
    WAKE --> REC[Session: CronList · sign-in check · catch-up per FLOW §6a]
    WD[Main watchdog every 30 min] -->|stale log| WAKE
    WD -->|sign-in needed| PUSH[Phone alert to owner]
    SI[09:00 sign-in round] -->|Login pressed once where Chrome filled it in| OK[Back online]
    SI -->|code / QR / CAPTCHA| PUSH
```
