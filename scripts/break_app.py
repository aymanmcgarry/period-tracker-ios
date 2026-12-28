#!/usr/bin/env python3
"""Breaks the screens, the widgets and the purchase code one small piece at a time, and says which breaks no test notices.

    python3 scripts/break_app.py list             every break, without a Mac
    python3 scripts/break_app.py run 1/2 <device> on a Mac: builds one copy that holds them all, and switches them on one by one
    python3 scripts/break_app.py deep 1/1 <device> the same for saving, reminders and purchases, with the slower tests that need the whole app

The app is never changed: everything happens in a copy. Breaks that no test notices land in out/slipped.txt. Each one needs a test,
unless nobody could see the difference. Those are kept in scripts/break_app/unseen.txt with the reason.
"""
import json
import os
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "out"
COPY = Path("/tmp/broken")
HERE = ROOT / "scripts/break_app"
# Only for tests, or only addresses. Apple Health can't answer inside a test: RefusalTests and a real iPhone cover it.
BEGAN = time.time()
SKIP = {"Demo.swift", "WidgetGallery.swift", "Links.swift", "Health.swift"}
LAYOUT = {"spacing", "size", "cornerRadius", "minHeight", "maxHeight", "minWidth", "maxWidth", "height", "width", "x", "y", "radius", "lineWidth", "dash", "red", "green", "blue", "opacity", "hex",
          "startRadius", "minLength", "alignment", "design", "relativeTo", "light", "dark", "rowHeight", "columns", "horizontalSpacing", "verticalSpacing", "control1", "control2", "center"}
LAYOUT_CALLS = {"padding", "font", "title", "text", "fixedTitle", "fixedText", "tight", "opacity", "offset", "frame", "CGRect", "CGPoint", "CGSize", "stroke", "system", "scaleEffect", "minimumScaleFactor", "tracking", "Color",
                "dynamicTypeSize", "environment", "ignoresSafeArea", "clipShape", "shadow", "gridCellColumns", "zIndex", "lineLimit", "degrees"}
KEYWORDS = re.compile(r"(let|var|return|case|switch|if|guard|for|while|func|struct|enum|class|actor|extension|protocol|default|import|private|fileprivate|static|init|do|defer|else|typealias|final|mutating|deinit|override|continue|break|throw|some|nonisolated|self\.init)\b|[@.#})\]]|//")
OPEN, CLOSE = "([{", ")]}"


def mask(line):
    """The line with its words in quotes and its comment blanked, so every position stays the same."""
    line = re.sub(r'"(?:[^"\\]|\\\((?:[^()]|\([^()]*\))*\)|\\.)*"', lambda m: '"' + "¤" * (len(m[0]) - 2) + '"', line)
    return re.sub(r"(^|\s)//.*", lambda m: " " * len(m[0]), line)


def closing(code, start):
    """Where the bracket that opens at `start` closes, or nothing."""
    depth = 0
    for i in range(start, len(code)):
        depth += (code[i] in OPEN) - (code[i] in CLOSE)
        if depth == 0:
            return i


def split(code, start, end, at=","):
    """Pieces between commas that aren't inside brackets."""
    depth, begin = 0, start
    for i in range(start, end):
        depth += (code[i] in OPEN) - (code[i] in CLOSE)
        if code[i] == at and depth == 0:
            yield begin, i
            begin = i + 1
    yield begin, end


def trimmed(code, start, end):
    while start < end and code[start] == " ":
        start += 1
    while end > start and code[end - 1] == " ":
        end -= 1
    return start, end


def conditions(code):
    for m in re.finditer(r"\b(if|guard|while) ", code):
        depth, end = 0, None
        for i in range(m.end(), len(code)):
            if depth == 0 and (code[i] == "{" if m[1] != "guard" else code.startswith(" else", i)):
                end = i
                break
            depth += (code[i] in OPEN) - (code[i] in CLOSE)
        if end:
            for a, b in split(code, m.end(), end):
                a, b = trimmed(code, a, b)
                if a < b and not re.match(r"let |case |var |#|\(try", code[a:b]):
                    yield a, b


def ternaries(code):
    for m in re.finditer(r" \? ", code):
        depth, i = 0, m.start()
        while i > 0:
            c = code[i - 1]
            if c in CLOSE:
                depth += 1
            elif c in OPEN:
                if depth == 0:
                    break
                depth -= 1
            elif depth == 0 and (c == "," or re.search(r"( = |\breturn |: |\bin | \? |\?\? )$", code[:i])):
                break
            i -= 1
        yield trimmed(code, i, m.start())


def arguments(code):
    """Every value handed to something, except looks, closures and plain words."""
    for m in re.finditer(r"([A-Za-z_][\w.]*)?\(", code):
        end = closing(code, m.end() - 1)
        if end is None or not m[1]:
            continue
        name = m[1].split(".")[-1]
        if name in ("if", "init", "some") or re.search(r"\b(func|init|case|struct|enum)\s*[\w.]*$", code[:m.start(1) + len(m[1])]):
            continue
        for a, b in split(code, m.end(), end):
            a, b = trimmed(code, a, b)
            label = re.match(r"(\w+): ", code[a:b])
            if label:
                a += label.end()
            value = code[a:b]
            if not value or value[0] in '{"\\' or value.startswith((".", "$", "&", "Array(repeating", "GridItem")) or "{" in value:
                continue
            if re.fullmatch(r"[\d.]+", value) and (name in LAYOUT_CALLS or label and label[1] in LAYOUT):
                continue
            if name in LAYOUT_CALLS - {"opacity"} or label and label[1] in LAYOUT and not value.startswith("Theme"):
                continue
            # Sizes are looks. A choice is broken where it is made.
            if re.search(r"space\.size|\bside\b|\bwidth\b|\bheight\b| \? ", value) or value in ("set", "nil", "self", "context") or " as " in value:
                continue
            # Swift's and Apple's own things, for which there is no broken one.
            if re.match(r"(?!(Theme|Words|Color|Month|Day|Period|PickedDays|Estimate|Journal|PetalColor|Self|Lock|Links|CGFloat|Double|Int|String|Bool)\b)[A-Z]", value):
                continue
            yield a, b


def assigned(code):
    """What a name is given: `flower.colors = model.petals`."""
    for m in re.finditer(r"(?<=[\w\])]) = ", code):
        depth, end = 0, len(code)
        for i in range(m.end(), len(code)):
            if depth == 0 and (code[i] in CLOSE or code[i] in ",;" or code[i] == "{" and re.match(r"\s*(if|guard|\} else if)\b", code) or code.startswith(" else", i)):
                end = i
                break
            depth += (code[i] in OPEN) - (code[i] in CLOSE)
        a, b = trimmed(code, m.end(), end)
        if a < b and depth == 0 and not re.match(r"nil$|State\(|try|await|if |switch |\.|\{", code[a:b]) and not code[a:b].endswith("{") and not re.search(r"\bcase\b", code[:m.start()]):
            yield a, b


def numbers(code):
    for m in re.finditer(r"(?<= [+\-] )\d+(?![\w.x*])|(?<=\.\.\.)\d+(?![\w.])|(?<=\.\.<)\d+(?![\w.])|(?<= [<>] )\d+(?![\w.])|(?<=[<>]= )\d+(?![\w.])", code):
        if not re.search(r"space\.size|\bside\b|\bwidth\b|\bheight\b|\bLayout\b|\.position\(|p\.add", code):
            yield m.start(), m.end()


def statement(code, before, after):
    text = code.strip()
    a = len(code) - len(code.lstrip())
    if not text or KEYWORDS.match(text) or before.rstrip().endswith((",", "(", "=", "?", ":", "+", "&&", "||")) or after.strip().startswith((".", "?", ":", "+", "&&", "||", "else")):
        return
    if text.endswith((",", "{", "(")) or not re.match(r"[A-Za-z_(]", text) or any(text.count(o) != text.count(c) for o, c in zip(OPEN, CLOSE)):
        return
    if ";" in text or re.match(r"\w+:", text) or not re.search(r"[)}]$| [+-]?= |^\w+$", text):
        return
    yield a, a + len(text)


def small_statements(code):
    """`other = false; picked = today` inside one line."""
    for m in re.finditer(r"\{ ", code):
        end = closing(code, m.start())
        if end is None:
            continue
        begin = m.end()
        named = re.match(r"(\[weak self\] )?(\w+(, \w+)*|_, \w+) in ", code[begin:end])
        if named:
            begin += named.end()
        for a, b in split(code, begin, end, ";"):
            a, b = trimmed(code, a, b)
            text = code[a:b]
            if re.match(r"(\$0\.|[a-z]\w*(\.|\())?[\w.]*( [+-]?= |\()", text) and not KEYWORDS.match(text) and " ? " not in re.sub(r"\(.*\)", "", text):
                if re.search(r" [+-]?= ", text) or re.match(r"(model|dismiss|unlocked?|skip|lock|picked|edit|change|saved|finish\w*|afterLength|set\w*|show\w*|update\w*)\b[\w.]*\(", text):
                    yield a, b


def one_liners(code):
    """The end of each Text(...) with everything that is set on it."""
    for m in re.finditer(r"\bText\(", code):
        end = closing(code, m.end() - 1)
        while end is not None:
            more = re.match(r"\.[a-zA-Z]\w*\(", code[end + 1:])
            if not more:
                break
            end = closing(code, end + more.end())
        if end is not None:
            yield end + 1, end + 1


def last_modifier(site):
    """A Text whose looks go on in the next lines ends after the last one of them."""
    rows = [mask(r) for r in (ROOT / site["file"]).read_text().splitlines()]
    line, place = site["line"], site["a"]
    if rows[line][place:].strip():
        return line, place
    while line + 1 < len(rows) and rows[line + 1].strip().startswith(".") and all(rows[line + 1].count(o) == rows[line + 1].count(c) for o, c in zip(OPEN, CLOSE)):
        line += 1
        place = len(rows[line].rstrip())
    return line, place


KINDS = [("condition", conditions), ("choice", ternaries), ("value", arguments), ("value", assigned), ("number", numbers), ("step", small_statements), ("one line", one_liners)]


def sites():
    found = []
    files = sorted((ROOT / "App").rglob("*.swift")) + [ROOT / "Shared" / n for n in ("Flower.swift", "Store.swift", "WidgetFaces.swift")]
    for file in files:
        if file.name in SKIP:
            continue
        rows = file.read_text().splitlines()
        codes = [mask(r) for r in rows]
        testing = False
        for number, code in enumerate(codes):
            if code.strip().startswith("#if DEBUG"):
                testing = True
            if code.strip().startswith(("#endif", "#else")):
                testing = False
                continue
            if testing or not code.strip() or "#available" in code or re.match(r"\s*(@?\w+ )*(static let|typealias|import|case [\w, ()]*$|@Environment|@State|@Entry|enum |struct )", code):
                continue
            declared = re.match(r"\s*(@\w+ |private\(set\) |\w+ )*(func |init\(|var \w+: )", code)
            if declared:
                # Only what is done in it, not its own name and values.
                body = code.find(" {")
                if body < 0 or code.rstrip().endswith("{"):
                    continue
                code = " " * body + code[body:]
            # The lines around it, without comments and without empty ones.
            around = next((c for c in reversed(codes[:number]) if c.strip()), ""), next((c for c in codes[number + 1:] if c.strip()), "")
            returns = r"\s*(@?\w+ )*(func .*-> |var \w+: )(?!some View)[^{]*\{"
            spans = {}
            for kind, finder in KINDS:
                for a, b in finder(code):
                    spans.setdefault((a, b), kind)
            for a, b in statement(code, *around):
                spans[a, b] = "line"
            # An answer can't be left out, and neither can the first value of something.
            answers = declared and re.match(returns, codes[number]) and ";" not in code or re.match(returns + "$", around[0]) and around[1].strip() == "}"
            spans = {(a, b): kind for (a, b), kind in spans.items() if kind not in ("line", "step") or not (answers or re.match(r"(self\.|_)\w+ = ", code[a:b]) and "init(" in codes[number] + around[0] or re.match(r"_|self\.(\w+) = \1$", code[a:b]))}
            # Two spans that only partly overlap can't both be wrapped.
            for (a, b), kind in sorted(spans.items(), key=lambda s: (s[0][0], -s[0][1])):
                if not any(c < a < d < b for c, d in spans):
                    found.append(dict(file=str(file.relative_to(ROOT)), line=number, a=a, b=b, kind=kind, text=rows[number][a:b] if a < b else rows[number].strip()))
    for site in found:
        if site["kind"] == "one line":
            site["line"], site["a"] = last_modifier(site)
            site["b"] = site["a"]
    known = unfit()
    found = [s for s in found if key(s) not in known]
    for number, site in enumerate(found):
        site["n"] = number
    return found


def key(site):
    """A break without its line number, so it is known again after the file changed elsewhere."""
    return " :: ".join((site["file"], site["kind"], site["text"], (ROOT / site["file"]).read_text().splitlines()[site["line"]].strip()))


def unfit():
    """Breaks that Swift doesn't accept, from an earlier run. Finding them takes half an hour, so they are kept."""
    file = HERE / "unfit.txt"
    return set(file.read_text().splitlines()) if file.exists() else set()


def leave_out(found, drop):
    """Goes on without these, and writes them down for next time."""
    with open(OUT / "unfit.txt", "a") as file:
        file.writelines(key(s) + "\n" for s in found if s["n"] in drop)
    return [s for s in found if s["n"] not in drop]


def hand(site):
    """Which of the `brk` functions fits. Swift needs far less time when it doesn't have to find out the kind by itself."""
    words = mask(site["text"])
    if site["kind"] in ("condition", "choice") or re.fullmatch(r"true|false|!\S+", words) or re.search(r" (==|!=|&&|\|\||<=?|>=?) ", words) and "(" not in words and "??" not in words:
        return "brkBool"
    if re.fullmatch(r"Theme\.\w+|Color\([^()]*\)", words):
        return "brkColor"
    whole = re.match(r"(Words\.(short|medium|long|full|dated|weekday|month|shortMonth|monthAndYear|atStart|range|days|quiet)|say|digits)\(", words)
    if whole and closing(words, whole.end() - 1) == len(words) - 1:
        return "brkString"
    return "brk"


def write(found):
    """Puts every site that is still in use into the copy."""
    by_file = {}
    for site in found:
        by_file.setdefault(site["file"], {}).setdefault(site["line"], []).append(site)
    for file in {s["file"] for s in found} | {str(p.relative_to(COPY)) for p in (COPY / "App").rglob("*.swift")}:
        source = ROOT / file
        if not source.exists():
            continue
        rows = source.read_text().splitlines()
        for line, here in by_file.get(file, {}).items():
            pieces = []
            for s in here:
                size = s["b"] - s["a"]
                if s["kind"] == "one line":
                    pieces.append((s["a"], -1, 0, f".brkLimit({s['n']})"))
                    continue
                start, end = (f"if brkBool({s['n']}, true) {{ ", " }") if s["kind"] in ("line", "step") else (f"{hand(s)}({s['n']}, ", ")")
                pieces += [(s["a"], 2, -size, start), (s["b"], 0, size, end)]
            row = rows[line]
            for place, _, _, words in sorted(pieces, reverse=True):
                row = row[:place] + words + row[place:]
            rows[line] = row
        (COPY / file).write_text("\n".join(rows) + "\n")


def prepare():
    shutil.rmtree(COPY, ignore_errors=True)
    shutil.copytree(ROOT, COPY, ignore=shutil.ignore_patterns(".git", "out", "dd", "pictures", ".build"))
    shutil.copy(HERE / "Break.swift", COPY / "Shared/Break.swift")
    shutil.copy(HERE / "BreakTests.swift", COPY / "Tests/BreakTests.swift")


def complaints(log):
    return {(m[1], int(m[2]) - 1, int(m[3]) - 1, m[4]) for m in re.finditer(r"^/.*?broken/(\S+?\.swift):(\d+):(\d+): error: (.*)", log, re.M)}


def culprits(errors, found, attempt):
    """The breaks that these errors are about."""
    drop = set()
    # One wrong kind of value makes Swift complain about everything around it, so those go first, and what is too much for it last.
    direct = {e for e in errors if "conform to 'Breakable'" in e[3]}
    clear = {e for e in errors if "reasonable time" not in e[3]}
    for file, line, column, why in direct or clear or errors:
        here = [s for s in found if s["file"] == file and s["line"] == line]
        if "missing return" in why or "without initializing" in why:
            # Something was left out that has to be there: the nearest step before this place.
            steps = [s for s in found if s["file"] == file and s["kind"] in ("line", "step") and line - 12 <= s["line"] <= line]
            drop |= {s["n"] for s in steps if s["line"] == max(t["line"] for t in steps)}
        elif here and "reasonable time" not in why:
            # The one Swift points at, or the ones around that place, or all of the line once pointing didn't help.
            row = (COPY / file).read_text().splitlines()[line]
            starts = {s["n"]: m.start() for s in here if (m := re.search(rf"\.?brk\w*\({s['n']}\b", row))}
            exact = [n for n, at in starts.items() if at == column]
            near = [s["n"] for s in here if starts.get(s["n"], -99) - 16 <= column <= starts.get(s["n"], -99) + 24 + s["b"] - s["a"]]
            drop |= set((exact or near) if attempt < 15 and (exact or near) else [s["n"] for s in here])
        else:
            # Too much for Swift in one go, or it can't say where. Take out part of what is in the same function, the unclear kinds first.
            rows = (ROOT / file).read_text().splitlines()
            first = next((i for i in range(line, -1, -1) if re.match(r"    (@\w+ |\w+ )*(var|func|init)\b.*\{$", rows[i])), 0)
            last = next((i for i in range(line + 1, len(rows)) if rows[i].startswith("    }") and len(rows[i]) == 5), len(rows))
            inside = [s for s in found if s["file"] == file and first <= s["line"] <= last]
            unclear = [s for s in inside if hand(s) == "brk" and s["kind"] not in ("line", "step", "one line")]
            drop |= {s["n"] for s in (unclear[attempt % 2::2] or unclear or inside[attempt % 3::3] or inside)}
    return drop


def compiling(found):
    """Leaves out the breaks that Swift doesn't accept, until the rest builds."""
    sdk = subprocess.run(["xcrun", "--sdk", "iphonesimulator", "--show-sdk-path"], capture_output=True, text=True).stdout.strip()
    start = time.time()
    for attempt in range(40):
        began = time.time()
        write(found)
        if time.time() - start > 35 * 60:
            sys.exit("Building takes too long. The next run goes on with out/unfit.txt in scripts/break_app.")
        files = [str(p) for d in ("App", "Shared") for p in sorted((COPY / d).rglob("*.swift"))]
        done = subprocess.run(["xcrun", "swiftc", "-typecheck", "-sdk", sdk, "-target", "arm64-apple-ios18.0-simulator", "-swift-version", "5", "-D", "DEBUG", "-module-name", "Cyclamen",
                               "-continue-building-after-errors", "-Xfrontend", "-solver-expression-time-threshold=8", "-j", "4", *files], capture_output=True, text=True)
        errors = complaints(done.stderr)
        if not errors:
            if done.returncode:
                print(done.stderr[-3000:])
                sys.exit("The copy does not build, and no line says why.")
            return found
        drop = culprits(errors, found, attempt)
        if not drop:
            print(*sorted(errors)[:20], sep="\n")
            sys.exit("Errors that no break explains.")
        print(f"Try {attempt + 1}, {time.time() - began:.0f} s: {len(errors)} errors, {len(drop)} breaks left out", *[f"  {e[0]}:{e[1] + 1} {e[3][:110]}" for e in sorted(errors)[:4]], sep="\n", flush=True)
        found = leave_out(found, drop)
    sys.exit("It still does not build.")


def describe(s):
    return f"{s['n']:4} {s['file']}:{s['line'] + 1} [{s['kind']}] {s['text'][:150]}"


def unseen():
    """Breaks that change nothing anyone could see: file, kind and the words of the line, then why."""
    file = HERE / "unseen.txt"
    return {tuple(row.split(" :: ")[:3]) for row in file.read_text().splitlines() if " :: " in row} if file.exists() else set()


DEEP = {"AppModel.swift": ["AppTests"], "Store.swift": ["AppTests"], "Reminder.swift": ["AppTests"], "Unlock.swift": ["UnlockTests"]}


def slowly(found, xcodebuild):
    """One start of the app for each break."""
    began, slipped, left = time.time(), [], []
    for s in found:
        if time.time() - began > 55 * 60:
            left.append(s)
            continue
        (OUT / "deep.log").unlink(missing_ok=True)
        how = xcodebuild("deep.log", "test-without-building", *[f"-only-testing:CyclamenTests/{t}" for t in DEEP[Path(s["file"]).name]], number=s["n"])
        # Xcode's own number when a test failed or the app stopped.
        print(describe(s), "\n        ", "slipped" if how == 0 else f"noticed: {how}", flush=True)
        if how == 0:
            slipped.append(s)
    known = unseen()
    slipped = [s for s in slipped if (s["file"], s["kind"], s["text"]) not in known]
    (OUT / "slipped-deep.txt").write_text("\n".join(["Slipped through:", *map(describe, slipped), "", "No time left for:", *map(describe, left)]))
    print(f"{len(slipped)} of {len(found)} slipped through, {len(left)} not tried yet")
    return 1 if slipped or left else 0


def main():
    found = sites()
    deep = sys.argv[1:2] == ["deep"]
    if sys.argv[1:] in ([], ["list"]):
        for s in found:
            print(describe(s))
        return
    part, of = map(int, (sys.argv[2] if len(sys.argv) > 2 else "1/1").split("/"))
    device = sys.argv[3]
    OUT.mkdir(exist_ok=True)
    prepare()
    if deep:
        found = [s for s in found if Path(s["file"]).name in DEEP]
    found = compiling(found)
    print(f"{len(found)} breaks in the copy", flush=True)
    work = OUT / "breaks"
    work.mkdir(exist_ok=True)

    def xcodebuild(log, *words, quiet=None, number=None):
        """Runs until it is done, or until `quiet` seconds pass without anything new in results.txt. With a break switched on it stops at the first test that fails."""
        with open(OUT / log, "a") as file:
            process = subprocess.Popen(["xcodebuild", *words, "-project", str(COPY / "Cyclamen.xcodeproj"), "-scheme", "Cyclamen", "-derivedDataPath", "/tmp/broken-dd", "-destination", f"id={device}", "CODE_SIGN_IDENTITY=-"],
                                       stdout=file, stderr=subprocess.STDOUT, env={**os.environ, "TEST_RUNNER_BREAK_OUT": str(work), **({} if number is None else {"TEST_RUNNER_BREAK": str(number)})})
            last, size = time.time(), 0
            while process.poll() is None:
                time.sleep(2)
                if number is not None:
                    failed = re.search(r"Test Case '-\[\w+\.(\w+ \w+)\]' failed", (OUT / log).read_text(errors="replace"))
                    if failed or time.time() - last > 700:
                        process.kill()
                        process.wait()
                        subprocess.run(["xcrun", "simctl", "terminate", device, "app.cyclamen.ios"], capture_output=True)
                        return failed[1] if failed else "it never ended"
                    continue
                results = work / "results.txt"
                new = results.stat().st_size if results.exists() else 0
                if new != size:
                    last, size = time.time(), new
                if quiet and time.time() - last > quiet:
                    subprocess.run(["xcrun", "simctl", "terminate", device, "app.cyclamen.ios"], capture_output=True)
                    process.kill()
                    process.wait()
                    return "quiet"
            return process.returncode

    for attempt in range(12):
        (OUT / "breaks-build.log").unlink(missing_ok=True)
        if not xcodebuild("breaks-build.log", "build-for-testing"):
            break
        # Some mistakes only show up in a whole build.
        errors = complaints((OUT / "breaks-build.log").read_text(errors="replace"))
        print(*sorted(errors)[:20], sep="\n", flush=True)
        drop = culprits(errors, found, attempt)
        if not drop:
            sys.exit("The copy did not build.")
        found = leave_out(found, drop)
        write(found)
    else:
        sys.exit("The copy did not build.")
    names = {s["n"]: s for s in found}
    if deep:
        sys.exit(slowly(found[part - 1::of], xcodebuild))
    print("Built. First without a break.", flush=True)
    code = xcodebuild("breaks-first.log", "test-without-building", "-only-testing:CyclamenTests/BreakTests/testFirstWithoutABreak")
    print(*[r for r in (OUT / "breaks-first.log").read_text(errors="replace").splitlines() if r.startswith("walk ") or "error:" in r], sep="\n", flush=True)
    if code:
        sys.exit("The walks failed without any break.")
    seen = {n for ns in json.loads((work / "seen.json").read_text()).values() for n in ns}
    todo = [n for n in sorted(names) if n in seen][part - 1::of]
    results, began = {}, time.time()
    (work / "results.txt").write_text("")
    while todo and time.time() - BEGAN < 66 * 60:
        (work / "todo.json").write_text(json.dumps(todo))
        xcodebuild("breaks-each.log", "test-without-building", "-only-testing:CyclamenTests/BreakTests/testEachBreak", quiet=150)
        rows = (work / "results.txt").read_text().splitlines()
        started = [int(r.split()[1]) for r in rows if r.startswith("start")]
        for r in rows:
            if r.startswith("done"):
                _, n, how = r.split(" ", 2)
                results[int(n)] = how
        if started and started[-1] not in results:
            results[started[-1]] = "noticed: the app stopped"
        before, todo = len(todo), [n for n in todo if n not in results]
        if len(todo) == before:
            print("Nothing new came out of the last run.")
            break
    known = unseen()
    slipped = [n for n, how in results.items() if how.startswith("slipped") and (names[n]["file"], names[n]["kind"], names[n]["text"]) not in known]
    never = [n for n in sorted(names) if n not in seen and (names[n]["file"], names[n]["kind"], names[n]["text"]) not in known]
    (OUT / "breaks-results.txt").write_text("\n".join(f"{describe(names[n])}\n        {how}" for n, how in sorted(results.items())))
    (OUT / "slipped.txt").write_text("\n".join(["Slipped through:", *[describe(names[n]) for n in sorted(slipped)], "", "No walk comes past:", *[describe(names[n]) for n in never], "", "No time left for:", *[describe(names[n]) for n in todo]]))
    print(f"{len(results)} tried in {(time.time() - began) / 60:.0f} minutes, {len(slipped)} slipped through, {len(never)} never reached, {len(todo)} not tried yet")
    for picture in work.glob("*.png"):
        picture.unlink()
    sys.exit(1 if slipped or never or todo else 0)


if __name__ == "__main__":
    main()
