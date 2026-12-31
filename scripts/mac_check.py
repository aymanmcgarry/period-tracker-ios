#!/usr/bin/env python3
"""Runs on a Mac: builds once, then tests on the simulated devices of one plan.

    python3 scripts/mac_check.py main

Pictures and logs go to out/. Test purchases always work on iOS 26.2 and older. Newer simulators answer only at times, and are skipped when they do not.
"""
import json
import os
import re
import shutil
import subprocess
import sys
import threading
import time
from pathlib import Path

OUT = Path("out")
UI = "CyclamenUITests/"
TOUR = [UI + "TourTests"]
WALK = [UI + "TourTests/" + t for t in ("testSetupReminderAndCalendar", "testDueLateAndLogging", "testLookingAheadAndPaying", "testNewEachMonth", "testAroundTheApp", "testPlanningAroundIt", "testHowWasToday", "testTheDoctorPageIsFree", "testThePlanPageThatDoesNotCome")]
ALL = ["CyclamenTests", UI + "TourTests", UI + "HabitTests", UI + "ScreenCheckTests"]
REFUSE = [UI + "RefusalTests"]
RANDOM = [UI + "RandomTests"]
LANGUAGES = [UI + "LanguageTests/test" + n for n in ("Spanish", "Portuguese", "Japanese", "German", "French", "SpanishInSpain", "Italian", "Korean", "Chinese")]
# Every screen in Arabic, then the main ones in the Emirates' digits, in the largest letters and in the dark.
ARABIC = [UI + "ArabicTests/test" + n for n in ("EveryStep", "TheOtherScreens", "OutsideTheArabStores", "TheEmirates", "TheLargestLetters")]
ARABIC_DARK = [UI + "ArabicTests/testTheEmirates"]
DARK = [UI + "DarkTests"]
# What free covers, buying and restoring by hand, what is kept, dates that agree, and the end of every page.
STRICT = [UI + t for t in ("LimitTests", "BuyingTests", "SavingTests", "DateTests")]
ENDS = [UI + "PageEndTests"]
ENDS_LARGEST = [UI + "PageEndLargestTests"]

# plan: (iPhone model, iOS, runs). Permissions are asked again before each run, because the app is removed in between.
PLANS = {
    "main": [("iPhone 17", "26.2", [REFUSE, ALL, DARK])],
    "small": [("iPhone SE (3rd generation)", "26.2", [TOUR + [UI + "ScreenCheckTests/testMainScreens"]]), ("iPhone 16", "18.6", [WALK + [UI + "ScreenCheckTests/testMainScreens"]])],
    "smallagain": [("iPhone SE (3rd generation)", "26.2", [[UI + "TourTests/testBiggestText"]]),
                   ("iPhone 16", "18.6", [["CyclamenTests/UnlockTests/testAnInterruptedPaymentFinishesOnce", UI + "TourTests/testBiggestText", UI + "ScreenCheckTests/testMainScreens"]])],
    # After the date page and the paid page got tighter on small iPhones.
    "smallest": [("iPhone SE (3rd generation)", "26.2", [[UI + "TourTests/" + t for t in ("testSetupReminderAndCalendar", "testLookingAheadAndPaying", "testAParentSaysNo", "testAroundTheApp", "testBiggestText")]])],
    "buying": [("iPhone 17", "26.2", [["CyclamenTests/UnlockTests", UI + "HabitTests/testThePaidScreenComesByItselfOnce", UI + "TourTests/testLookingAheadAndPaying", UI + "TourTests/testPlanningAroundIt", UI + "TourTests/testHowWasToday", UI + "TourTests/testTheDoctorPageIsFree"]])],
    # Only what failed or changed in the last full run.
    "again": [("iPhone 17", "26.2", [[UI + "ScreenCheckTests", UI + "TourTests/testAroundTheApp"]])],
    "new": [("iPhone 17", "27.2", [ALL, REFUSE, DARK])],
    "newagain": [("iPhone 17", "27.2", [[UI + "HabitTests/testLeavingSetupHalfwayLosesNothing"]])],
    # The test App Store on iOS 27 often gives no answer until the app has been started again. So whatever has not passed is started again, and nothing may stay skipped.
    "newbuying": [("iPhone 17", "27.2", [["CyclamenTests/UnlockTests"]] * 5)],
    "buyingagain": [("iPhone 17", "26.2", [["CyclamenTests/UnlockTests"]])],
    # An iPhone app runs in its own smaller window on an iPad, and Apple's reviewers do try it.
    "newsizes": [("iPhone 18 Pro Max", "27.2", [TOUR]), ("iPad (A16)", "27.2", [WALK]), ("iPhone Duo", "27.2", [WALK])],
    "newduoagain": [("iPhone Duo", "27.2", [[UI + "TourTests/testDueLateAndLogging"]])],
    "newsizesagain": [("iPad (A16)", "27.2", [[UI + "TourTests/testDueLateAndLogging", UI + "TourTests/testSetupReminderAndCalendar"]])],
    "newlargest": [("iPhone 18 Pro Max", "27.2", [[UI + "TourTests/testNothingLiesOnTopInTheCalendar"]])],
    # The two delete questions, which now have a Cancel button.
    "questions": [(phone, system, [[UI + "TourTests/testCalendarAndFixingAPeriod", UI + "HabitTests/testDeleteEverythingAsksOnceAndStartsOver", UI + "HabitTests/testDoubleTappingSavesOnce"]])
                  for phone, system in (("iPhone SE (3rd generation)", "26.2"),)],
    "planaround": [("iPhone SE (3rd generation)", "26.2", [[UI + "PageEndLargestTests/testPlanAroundAndTheYear"]])],
    "smallquestions": [("iPhone 16", "18.6", [[UI + "TourTests/testCalendarAndFixingAPeriod", UI + "HabitTests/testDeleteEverythingAsksOnceAndStartsOver", UI + "HabitTests/testDoubleTappingSavesOnce"]])],
    "newquestions": [("iPhone 17", "27.2", [[UI + "TourTests/testCalendarAndFixingAPeriod", UI + "HabitTests/testDeleteEverythingAsksOnceAndStartsOver"]])],
    # The finished translations, which stay out of version 1.0.
    # On the smallest screen, where long words are cut off first.
    "languages": [("iPhone SE (3rd generation)", "26.2", [LANGUAGES[:4]])],
    "languagesnext": [("iPhone SE (3rd generation)", "26.2", [LANGUAGES[4:]])],
    "languagesagain": [("iPhone SE (3rd generation)", "26.2", [[LANGUAGES[i] for i in (4, 6, 7)]])],
    "arabic": [("iPhone SE (3rd generation)", "26.2", [ARABIC, ARABIC_DARK]), ("iPhone 17", "26.2", [ARABIC[:2]])],
    "newarabic": [("iPhone 18 Pro Max", "27.2", [ARABIC[:2]])],
    "newarabicagain": [("iPhone 18 Pro Max", "27.2", [ARABIC[:1]])],
    # In three parts, because a slow Mac needs more than the 40 minutes that one part gets.
    "strict": [("iPhone 17", "26.2", [STRICT[:2], STRICT[2:], ["CyclamenTests/AppTests"] + ENDS])],
    "strictsaving": [("iPhone 17", "26.2", [[UI + "SavingTests"]])],
    "planends": [("iPhone 17", "26.2", [[UI + "BuyingTests/testAPlanThatEndedIsOverAtTheNextLook", UI + "BuyingTests/testRestoringAPlanBoughtElsewhere"]])],
    # Whether a quick second tap on a date gets lost on iOS 18, and the two tests that failed there. The test App Store there answers late, so buying comes last.
    "smalltaps": [("iPhone 16", "18.6", [[UI + "HabitTests/testTwoDatesInARowAreAlwaysTaken", UI + "TourTests/testSetupReminderAndCalendar"], [UI + "TourTests/testLookingAheadAndPaying"]])],
    "smallscreens": [("iPhone SE (3rd generation)", "26.2", [[UI + "ScreenCheckTests/testMainScreens"]])],
    "strictagain": [("iPhone 17", "26.2", [[UI + "LimitTests/testFreeStopsAtTheNextPeriod", UI + "LimitTests/testFreeStopsThereAgainWhenThePlanHasEnded", UI + "SavingTests/testTheAnswersFromSetupAreKept"]])],
    "strictlargest": [("iPhone SE (3rd generation)", "26.2", [ENDS_LARGEST]), ("iPhone 17", "26.2", [[UI + "PageEndLargestTests/testPricePage", UI + "PageEndLargestTests/testCalendar", UI + "PageEndLargestTests/testPlanAroundAndTheYear", UI + "SavingTests/testEverySettingIsKept", UI + "LimitTests"]])],
    "strictends": [("iPhone SE (3rd generation)", "26.2", [ENDS + [UI + "LimitTests"], ENDS_LARGEST])],
    # The faults the UAT rounds planted on purpose. Here every test has to fail. Those in the date and plan rules are caught by CoreTests.
    "faults": [("iPhone 17", "26.2", [[UI + "LimitTests/testFreeStopsAtTheNextPeriod", UI + "BuyingTests/testRestoringWithNothingBought", UI + "SavingTests/testTheAnswersFromSetupAreKept",
                                       UI + "DateTests/testTheYearSaysTheSameAsPlanAroundIt", UI + "PageEndTests/testSettingsWithoutThePlan", UI + "SavingTests/testMovedFirstAndLastDaysAreKept", UI + "PageEndTests/testSavedPeriod"]])],
    # The calendar hung once. "scrollold" does the same with the calendar from before the fix, and writes down where it hangs.
    "scroll": [("iPhone 17", "26.2", [[UI + "ScrollTests", UI + "SavingTests/testTheAnswersFromSetupAreKept"]])],
    "scrollold": [("iPhone 17", "26.2", [[UI + "ScrollTests"]])],
    # Every page next to its kept picture. "record" makes new pictures, which someone has to look at before they are kept.
    "pictures": [("iPhone 17", "26.2", [["CyclamenTests/PictureTests"]])],
    "record": [("iPhone 17", "26.2", [["CyclamenTests/PictureTests"]])],
    # The five faults of the last round. Each has to be noticed by the test, or the page, that is named in LAST_FAULTS.
    "faultslast": [("iPhone 17", "26.2", [["CyclamenTests/PictureTests", "CyclamenTests/UnlockTests/testOpeningTheAppNoticesThatThePlanIsOver"]])],
    "random": [("iPhone 17", "26.2", [RANDOM])],
    "newrandom": [("iPhone 17", "27.2", [RANDOM])],
}
BUNDLE = "app.cyclamen.ios"
LAST_FAULTS = {"the flower keeps a paid color after the plan": r"error: .*today-plan-ended-1 \(.*looks different",
               "opening the app doesn't ask Apple about the plan": r"testOpeningTheAppNoticesThatThePlanIsOver\]' failed",
               "a saved note opens empty": r"error: .*edit-sheet-note-2 \(.*says something else",
               "the Lock Screen line is a day ahead": r"error: .*widgets-paid-1 \(.*says something else",
               "the symptoms for the doctor are cut off": r"error: .*doctor-full-1 \(.*looks different"}


def sim(*words):
    done = subprocess.run(["xcrun", "simctl", *words], capture_output=True, text=True)
    if done.returncode:
        print("simctl", *words, done.stderr.strip()[-300:])
    return done.stdout.strip()


def xcodebuild(log, *words, minutes=15):
    with open(OUT / log, "w") as file:
        try:
            code = subprocess.run(["xcodebuild", *words, "-project", "Cyclamen.xcodeproj", "-scheme", "Cyclamen", "-derivedDataPath", "dd",
                                   "CODE_SIGN_IDENTITY=-"], stdout=file, stderr=subprocess.STDOUT, timeout=minutes * 60).returncode
        except subprocess.TimeoutExpired:
            print(f"{log}: stopped after {minutes} minutes")
            code = 1
    for row in dict.fromkeys((OUT / log).read_text(errors="replace").splitlines()):
        if "error:" in row or "' passed" in row or "' failed" in row or "' skipped" in row or "warning: var" in row or "seconds" in row and "Calendar with" in row:
            print(row)
    return code


def watch_for_hangs():
    """Writes down what the app is doing when it has kept its processor busy for half a minute."""
    busy, seen = 0, 0
    while seen < 3:
        time.sleep(10)
        rows = subprocess.run(["ps", "-Ao", "pid,%cpu,comm"], capture_output=True, text=True).stdout.splitlines()
        app = next((r.split(None, 2) for r in rows if r.endswith("Cyclamen.app/Cyclamen")), None)
        busy = busy + 1 if app and float(app[1]) > 85 else 0
        if busy >= 3:
            seen, busy = seen + 1, 0
            print(f"The app has been busy for 30 seconds. See hang-{seen}.txt", flush=True)
            subprocess.run(["sample", app[0], "3", "-file", str(OUT / f"hang-{seen}.txt")], capture_output=True)


def customer_build():
    """Builds the app the way customers get it and makes sure nothing made for testing is inside."""
    if xcodebuild("release.log", "build", "-configuration", "Release", "-destination", "generic/platform=iOS Simulator"):
        return ["release build"]
    app = Path("dd/Build/Products/Release-iphonesimulator/Cyclamen.app")
    left = []
    for file in [f for f in app.rglob("*") if f.is_file()]:
        data = file.read_bytes()
        for word in (b"-demo", b"-fresh", b"-reminder", b"-health", b"-today", b"-unlock", b"-stay-locked", b"-tinted", b"-offer", b"-notes\0", b"-petals", b"-plan-ended", b"-cancelled", b"-no-news", b"-no-plan-page", b"-store\0", b"-price\0", b"-until\0", b"WidgetGallery", b"storekit_test", b"PLACEHOLDER"):
            if word in data:
                left.append(f"{file.name} contains {word.decode()}")
        if file.suffix == ".storekit":
            left.append(f"{file.name} is inside")
    web = sorted({m.decode() for f in app.rglob("*") if f.is_file() for m in re.findall(rb"https?://[\w./%-]+", f.read_bytes())})
    print("Internet addresses inside:", web)
    print("Left over from testing:", left or "nothing")
    return left


OUT.mkdir(exist_ok=True)
plan = sys.argv[1]
if plan == "record":
    # Xcode hands this to the test without the first part of its name.
    os.environ["TEST_RUNNER_RECORD"] = "1"
known = json.loads(sim("list", "runtimes", "--json"))["runtimes"]
print([r["version"] for r in known if r.get("isAvailable")])
failed, built = [], False
if plan.startswith("faults"):
    subprocess.run(["git", "apply", f"ci/planted-{plan}.patch"], check=True)
if plan == "scrollold":
    subprocess.run(["git", "fetch", "--depth", "1", "origin", "c4f9ac6789e243366aca024fccdeadc29f8317f8"], check=True)
    subprocess.run(["git", "checkout", "c4f9ac6789e243366aca024fccdeadc29f8317f8", "--", "App", "Shared", "Widgets"], check=True)
threading.Thread(target=watch_for_hangs, daemon=True).start()
if plan.startswith("languages") or "arabic" in plan:
    subprocess.run([sys.executable, "scripts/words.py", "on"], check=True)
passed, left = set(), []
for model, version, runs in PLANS[plan]:
    # 26.2 may be installed as 26.2.1 and so on. Xcode 27 lists one version several times, some of them for a single iPhone, so each is tried.
    fits = [r["identifier"] for r in known if r.get("isAvailable") and r["platform"] == "iOS" and (r["version"] + ".").startswith(version + ".")]
    device = next((made.group() for made in (re.search(r"[0-9A-F]{8}(-[0-9A-F]{4}){3}-[0-9A-F]{12}$", sim("create", "test", model, r)) for r in fits) if made), None)
    if not device:
        failed.append(f"{model} on iOS {version} is not on this Mac")
        continue
    if not built:
        if xcodebuild("build.log", "build-for-testing", "-destination", f"id={device}"):
            sys.exit("The app did not build.")
        built = True
    sim("bootstatus", device, "-b")
    if version == "27.2":
        # It says it is ready while the parts that ask for permissions are still starting.
        time.sleep(90)
        # The notification service starts last. In two runs it was ready seconds after a test had waited for its question in vain, so wait for its own word.
        if any("testSetupReminder" in t or "testRefusing" in t or t.count("/") < 2 for tests in runs for t in tests):
            began = time.time()
            while time.time() - began < 720:
                found = subprocess.run(["xcrun", "simctl", "spawn", device, "log", "show", "--last", "20m", "--style", "compact", "--predicate", 'process == "SpringBoard" AND eventMessage CONTAINS "notificationSourcesDidInstall"'], capture_output=True, text=True).stdout
                if "initialLoad=1" in found:
                    break
                time.sleep(20)
            print(f"Notification service: {'ready' if 'initialLoad=1' in found else 'never said ready'} after {time.time() - began:.0f} s more", flush=True)
    sim("status_bar", device, "override", "--time", "9:41", "--batteryState", "discharging", "--batteryLevel", "100", "--cellularMode", "active", "--cellularBars", "4", "--wifiBars", "3")
    for number, tests in enumerate(runs):
        name = f"{model} {version} {number}".replace(" ", "-").replace("(", "").replace(")", "")
        result = OUT / f"{name}.xcresult"
        if plan == "newbuying" and number > 0:
            tests = left
            if not tests:
                break
            print(f"Starting again: {', '.join(tests)}", flush=True)
            time.sleep(30)
        if plan != "newbuying":
            sim("uninstall", device, BUNDLE)
        sim("ui", device, "appearance", "dark" if tests in (DARK, ARABIC_DARK) else "light")
        if xcodebuild(f"{name}.log", "test-without-building", "-destination", f"id={device}", "-parallel-testing-enabled", "NO", "-test-timeouts-enabled", "YES", "-default-test-execution-time-allowance", "420",
                      "-resultBundlePath", str(result), *[f"-only-testing:{t}" for t in tests], minutes=40) and plan != "newbuying":
            failed.append(name)
            # What the simulator itself did with a permission question or a page of Apple's that never came.
            about = f'subsystem != "com.apple.dt.xctest" AND (eventMessage CONTAINS "{BUNDLE}" AND (process == "SpringBoard" OR process == "tccd") OR process CONTAINS "usernotifications" OR subsystem CONTAINS "HealthKit" OR subsystem == "com.apple.UserNotifications")'
            with open(OUT / f"{name}-system.log", "w") as file:
                try:
                    subprocess.run(["xcrun", "simctl", "spawn", device, "log", "show", "--last", "12m", "--style", "compact", "--predicate", about], stdout=file, stderr=subprocess.STDOUT, timeout=240)
                except subprocess.TimeoutExpired:
                    print("The simulator's log took too long")
        if plan == "newbuying":
            passed |= set(re.findall(r"UnlockTests (test\w+)\]' passed", (OUT / f"{name}.log").read_text(errors="replace")))
            every = re.findall(r"func (test\w+)", Path("Tests/UnlockTests.swift").read_text())
            left = [f"CyclamenTests/UnlockTests/{t}" for t in every if t not in passed]
            if left and number == len(runs) - 1:
                failed.append(f"{name}: {', '.join(left)}")
        subprocess.run(["xcrun", "xcresulttool", "export", "attachments", "--path", str(result), "--output-path", str(OUT / name)], capture_output=True)
        subprocess.run(["rm", "-rf", str(result)])
        # GitHub refuses files over 100 MB, and one long recording would lose the whole run's results.
        for film in (OUT / name).glob("*.mp4"):
            if film.stat().st_size > 40_000_000:
                film.unlink()
    sim("shutdown", device)
if plan == "record":
    shutil.copytree("pictures", OUT / "pictures", dirs_exist_ok=True)
if plan in ("main", "pictures"):
    failed += customer_build()
if plan == "faults":
    log = "".join(f.read_text(errors="replace") for f in OUT.glob("iPhone-17*.log"))
    missed = [t for _, _, runs in PLANS[plan] for tests in runs for t in tests if not re.search(rf"{t.split('/')[1]} {t.split('/')[2]}\]' failed", log)]
    sys.exit(f"Planted faults not noticed by: {', '.join(missed)}" if missed else print("Every planted fault was noticed.") or 0)
if plan == "faultslast":
    log = "".join(f.read_text(errors="replace") for f in OUT.glob("iPhone-17*.log"))
    for fault, sign in LAST_FAULTS.items():
        print(f"{fault}: {'noticed' if re.search(sign, log) else 'NOT NOTICED'}")
    sys.exit(0 if all(re.search(sign, log) for sign in LAST_FAULTS.values()) else "Not every planted fault was noticed.")
sys.exit(f"Failed on: {', '.join(failed)}" if failed else 0)
