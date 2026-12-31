# Why people come back, and what may interrupt them

**Why someone opens Cyclamen next week without a reminder:** the white petal has moved, so one look says where they are in their cycle and how many days are left before the next period.

**First open to first answer:** six taps. `testTheFirstAnswerComesWithinTwoMinutes` fails if the robot needs more than two minutes. A new person has to be timed too, on a fresh install.

Nothing anyone logged may be lost in any of these.

| What happens | What the app does | Test |
|---|---|---|
| No internet | Everything works except buying. The paid screen says the App Store can't be reached and offers to try again | `testTheStoreCantBeReached`, `testLookingAheadAndPaying` on iOS 27 |
| Offline when the plan should renew | The plan follows its own rules for extra time, and the dates stay | `testOffline` |
| Phone call or another app while logging | The same page is still open with the same day picked | `testLeavingInTheMiddleOfLoggingComesBackToIt` |
| App closed halfway through setup | It comes back to the same question with the same answers | `testLeavingSetupHalfwayLosesNothing` |
| Notifications refused, or turned off later | The Reminder switch shows off and says why | `testRefusingNotifications` |
| Apple Health refused, or taken away later | The switch shows off and says nothing is saved there. Dates in the app stay | `testRefusingAppleHealth`, then a real iPhone |
| Full phone | The change is refused with a message, and the last saved dates stay | `testAFullPhoneLosesNothing` |
| Damaged file | The second copy on the iPhone is read | `testADamagedFileComesBackFromTheSpare` |
| The plan ends | Paid screens close. Dates, saved copies and free features stay | `testThePlanEndsAndEveryDateStays` |
| An update opens older data | Files from version 1.0 still open. Notes are optional in the file, and choices a version doesn't know are skipped | `testAFileFromVersionOneStillOpens`, `testCopiesWithoutNotesOrFromANewerVersionOpen` |
