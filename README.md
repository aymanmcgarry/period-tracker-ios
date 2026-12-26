# Cyclamen

A private period tracker for iPhone. You log when a period starts and ends. It shows your cycle day, your estimated fertile window and your next period. Cyclamen Plus, $4.99 a month, adds 12 months ahead, widgets, patterns, cycle reports and a new flower color each month.

- `Shared/Core`: what is kept, the date and plan rules, the reminder, the widgets' two weeks and the sentences, with no Apple frameworks. `swift test` runs their tests on any computer, and `scripts/break_lines.py` breaks each line to see whether a test notices.
- `Shared`: storage, colors, the flower and widget faces, used by the app and the widgets.
- `App`: the screens. `Widgets`: Home and Lock Screen widgets.
- `Tests`, `UITests`: run on a Mac. The UI tests walk through every step and take a picture of each.
- `scripts/make_project.py` writes the Xcode project. New Swift files are picked up without running it.
- `design`: the approved look, logo and steps.

## Before it goes to the App Store

- `python3 scripts/before_submitting.py` checks the contact address, privacy page, terms, that at least two new flower colors are waiting in `later/`, and that version 1.0 is English only. The public privacy page must match `PrivacyView`.
- Pass on a real iPhone and a real iPad, with each permission refused once.
- Keep the Apple Health line in `design/store-listing.md`, and use Apple's own iPhone frames for the pictures.
- Make the release build in Xcode Cloud. The signing key never goes into this repo or any other service.
- In App Store Connect: one monthly plan, product `app.cyclamen.ios.plus.monthly`, and turn on the billing grace period. Each month: `python3 scripts/add_color.py`, raise the version, test, submit.
- Check the search words in `design/store-listing.md` against each country's App Store.
- Version 1.0 is English only. `translations/words.json` holds ten more languages. `python3 scripts/words.py first` puts in the first four, `on` all ten. A fluent reader checks them first.
- Go through `docs/interruptions.md`.
- Declare the medical device status, and get the owner's go-ahead.

To build and test on GitHub's Mac, change `ci/mac-run.txt` and push. The pictures land in the run's `out` file.

Fonts: Epilogue and Hanken Grotesk, both under the SIL Open Font License (see `Shared/Fonts`).
