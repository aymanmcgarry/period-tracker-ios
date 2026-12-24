#!/usr/bin/env python3
"""Runs on a Mac: builds once, runs every test on an iPhone, then the step-by-step walk on an iPad.

Pictures and logs go to out/. iOS 26.2 is used because Apple's test purchases fail in the 26.3 to 26.5 simulators.
"""
import subprocess
import sys
from pathlib import Path

OUT = Path("out")
RUNTIME = "com.apple.CoreSimulator.SimRuntime.iOS-26-2"
DEVICES = {"iphone": ("iPhone 17", []),
           # An iPhone app runs in its own smaller window there, and Apple's reviewers do try it.
           "ipad": ("iPad Air 11-inch (M3)", ["-only-testing:CyclamenUITests/TourTests/testSetupReminderAndCalendar",
                                              "-only-testing:CyclamenUITests/TourTests/testDueLateAndLogging",
                                              "-only-testing:CyclamenUITests/TourTests/testLookingAheadAndPaying",
                                              "-only-testing:CyclamenUITests/TourTests/testAroundTheApp"])}


def sim(*words):
    return subprocess.run(["xcrun", "simctl", *words], capture_output=True, text=True).stdout.strip()


def xcodebuild(log, udid, *words, minutes=12):
    command = ["xcodebuild", *words, "-project", "Cyclamen.xcodeproj", "-scheme", "Cyclamen", "-derivedDataPath", "dd",
               "-destination", f"id={udid}", "CODE_SIGN_IDENTITY=-"]
    with open(OUT / log, "w") as file:
        try:
            code = subprocess.run(command, stdout=file, stderr=subprocess.STDOUT, timeout=minutes * 60).returncode
        except subprocess.TimeoutExpired:
            code = 1
    for row in dict.fromkeys((OUT / log).read_text(errors="replace").splitlines()):
        if "error:" in row or "' passed" in row or "' failed" in row:
            print(row)
    return code


OUT.mkdir(exist_ok=True)
ids = {name: sim("create", name, model, RUNTIME) for name, (model, _) in DEVICES.items()}
print(ids)
if xcodebuild("build.log", ids["iphone"], "build-for-testing"):
    sys.exit("The app did not build.")
failed = []
for name, (_, only) in DEVICES.items():
    if not ids[name]:
        failed.append(name)
        continue
    sim("bootstatus", ids[name], "-b")
    sim("status_bar", ids[name], "override", "--time", "9:41", "--batteryState", "charged", "--batteryLevel", "100")
    result = OUT / f"{name}.xcresult"
    if xcodebuild(f"{name}.log", ids[name], "test-without-building", "-parallel-testing-enabled", "NO", "-resultBundlePath", str(result), *only):
        failed.append(name)
    subprocess.run(["xcrun", "xcresulttool", "export", "attachments", "--path", str(result), "--output-path", str(OUT / name)])
    subprocess.run(["rm", "-rf", str(result)])
    sim("shutdown", ids[name])
sys.exit(f"Failed on: {', '.join(failed)}" if failed else 0)
