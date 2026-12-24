# Rules for this repo

- Approved by the owner on Dec 24, 2026: look 1 (Petals), logo A (Bloom), and the steps (now 25, in `design/workflow-25-steps.jpg`). Price: one plan, $4.99 a month, no yearly plan, no trial, no one-time price (it replaced $14.99 once the same day). A price change needs their approval.
- Something new comes every month: one flower color (`Shared/Core/PetalColor.swift`) and a report after each cycle. Every version ships with at least six months of colors inside. Only promise what is already in the app.
- When the plan ends nothing is deleted: dates, saved copies and every free feature stay.
- The paid screen opens by itself once ever, on a later day than the first look, never when a period is due or late, and never over anything else (`AppModel.mayShowPlan`).
- Cycle reports count and compare. They never say what a difference means.
- Native SwiftUI and Apple frameworks only. No server, account, ads, tracking, analytics or outside package.
- Free Mac build minutes only, shared by several apps. Batch changes, run `swift test` first, and never turn on paid overage.
- Every fertile window says it is an estimate. Never say or hint that the app prevents pregnancy.
- Widgets and reminders never say "period", "cycle" or "fertile", and never mention a price, a purchase or an upgrade.
- Contact, privacy and terms links are in `App/Links.swift`. If what the app keeps, asks for or sends changes, the public privacy page must change the same week. `scripts/before_submitting.py` must pass before submission.
- Don't copy starter code from the owner's other apps.
- Dates never go to iCloud. The file stays out of backups, and only logged dates (never estimates) go to Apple Health.
- Logging, privacy, the lock, Apple Health and saved copies stay free, with or without a plan.
- The math in `Shared/Core/Estimate.swift` and the words in `HowView` must match.
- Never put the owner's name or email in the app, its listing or its files.
- Submitting to the App Store needs the owner's go-ahead.
- Version 1.0 is English only. Spanish (Mexico), Portuguese (Brazil) and Japanese are in `translations/words.json` and go live in the first update after four weeks, if the English page gets downloads (owner, Dec 24, 2026). A fluent reader checks health and payment text first.
- Every new sentence goes through `say(...)` or a plain SwiftUI literal, and into `translations/words.json` in all three languages. `python3 scripts/words.py check` fails otherwise.
