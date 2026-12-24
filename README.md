# Cyclamen

A private period tracker for iPhone. You log when a period starts and ends. It shows your cycle day, your estimated fertile window and your next period.

- `Shared/Core`: the date rules, with no Apple frameworks. `swift test` runs their tests on any computer.
- `Shared`: storage, colors, the flower and widget faces, used by the app and the widgets.
- `App`: the screens. `Widgets`: Home and Lock Screen widgets.
- `Tests`, `UITests`: run on a Mac. The UI tests walk through all 24 steps and take a picture of each.
- `scripts/make_project.py` writes the Xcode project. New Swift files are picked up without running it.
- `design`: the approved look, logo and steps.

## Before it goes to the App Store

- Fill in the two placeholders in `App/Links.swift`: a contact address and the public privacy page. Neither may show the owner's name. `python3 scripts/before_submitting.py` fails until both are set.
- Pass on a real iPhone and a real iPad, with each permission refused once.
- Keep the Apple Health line in `design/store-listing.md`, and use Apple's own iPhone frames for the pictures.
- Make the release build in Xcode Cloud. The signing key never goes into this repo or any other service.
- Declare the medical device status, and get the owner's go-ahead.

To build and test on GitHub's Mac, change `ci/mac-run.txt` and push. The pictures land in the run's `out` file.

Fonts: Epilogue and Hanken Grotesk, both under the SIL Open Font License (see `Shared/Fonts`).
