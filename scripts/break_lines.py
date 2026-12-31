#!/usr/bin/env python3
"""Breaks the date and plan rules one small piece at a time and says which breaks no test notices.

    python3 scripts/break_lines.py [file ...]     needs `swift`, on Linux or a Mac

Works on copies, so nothing here changes. A break that slips through needs a test, unless it changes nothing anyone could see.
"""
import os
import re
import shutil
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from queue import Queue

ROOT = Path(__file__).resolve().parent.parent
WORKERS = 4
# Another way to start it, such as SWIFT="docker exec box swift".
SWIFT = os.environ.get("SWIFT", "swift").split()
SWAPS = [(r" <= ", " < "), (r" < ", " <= "), (r" >= ", " > "), (r" > ", " >= "), (r" == ", " != "), (r" != ", " == "), (r" && ", " || "), (r" \|\| ", " && "),
         (r" \+ ", " - "), (r" - ", " + "), (r"\btrue\b", "false"), (r"\bfalse\b", "true"), (r"\bmin\(", "max("), (r"\bmax\(", "min("),
         (r"\blowerBound\b", "upperBound"), (r"\bupperBound\b", "lowerBound"), (r"\.start\b", ".start.advanced(by: 1)"), (r"\.first\b(?![(:])", ".last"), (r"\.last\b(?![(:])", ".first")]


def breaks(file):
    """Every line of code, with one thing in it changed."""
    for number, line in enumerate((ROOT / file).read_text().splitlines()):
        code = re.sub(r"(^|\s)//.*", "", line)
        if not code.strip() or re.match(r"\s*(import|case \w+(, \w+)*$|enum|struct|extension)\b", code):
            continue
        # Words in quotes are checked by the tests that compare sentences. Here only the code around them is broken.
        quoted = [m.span() for m in re.finditer(r'"(?:[^"\\]|\\.)*"', code)]
        spots = [(m.start(), m.end(), new) for old, new in SWAPS for m in re.finditer(old, code)]
        spots += [(m.start(), m.end(), str(int(m[0]) + 1)) for m in re.finditer(r"(?<![\w.$#x])\d+(?![\w.x])", code)]
        for start, end, new in spots:
            if not any(a <= start < b for a, b in quoted):
                yield file, number, code[:start] + new + code[end:]


def attempt(folder, change):
    file, number, new = change
    path = folder / file
    whole = path.read_text()
    lines = whole.splitlines()
    before, lines[number] = lines[number], new
    path.write_text("\n".join(lines) + "\n")
    try:
        done = subprocess.run([*SWIFT, "test", "--package-path", str(folder)], capture_output=True, text=True, timeout=180)
        text = done.stdout + done.stderr
        result = "slipped through" if done.returncode == 0 else "does not build" if "Executed" not in text and "error:" in text and "Fatal" not in text else "noticed"
    except subprocess.TimeoutExpired:
        result = "noticed"
    path.write_text(whole)
    return result, f"{file}:{number + 1}\n  was  {before.strip()}\n  now  {new.strip()}"


def main():
    files = sys.argv[1:] or sorted(str(f.relative_to(ROOT)) for f in (ROOT / "Shared/Core").glob("*.swift"))
    changes = [c for f in files for c in breaks(f)]
    free, count = Queue(), {}
    with tempfile.TemporaryDirectory() as temporary:
        for index in range(WORKERS):
            folder = Path(temporary) / str(index)
            for name in ("Shared/Core", "CoreTests"):
                shutil.copytree(ROOT / name, folder / name)
            shutil.copy(ROOT / "Package.swift", folder)
            subprocess.run([*SWIFT, "build", "--build-tests", "--package-path", str(folder)], check=True, capture_output=True)
            free.put(folder)

        def one(change):
            folder = free.get()
            try:
                return attempt(folder, change)
            finally:
                free.put(folder)

        with ThreadPoolExecutor(WORKERS) as pool:
            for result, where in pool.map(one, changes):
                count[result] = count.get(result, 0) + 1
                if result == "slipped through":
                    print(where, flush=True)
    print(count)


if __name__ == "__main__":
    main()
