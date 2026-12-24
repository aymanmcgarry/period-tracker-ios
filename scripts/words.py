#!/usr/bin/env python3
"""The app's sentences and their translations.

    python3 scripts/words.py check   fails when a sentence is missing, a value got lost, or a private place says too much
    python3 scripts/words.py on      puts every language into the app, for tests or for the update that adds the last five
    python3 scripts/words.py first   puts in only the first four
    python3 scripts/words.py off     takes them out again

The first App Store version is English only, so the files made by `on` stay out of git until the owner says go.
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
# The owner's order: the first four in the first update after four weeks, the other five in the next.
FIRST, NEXT = ["es-MX", "pt-BR", "ja", "de"], ["fr", "es", "it", "ko", "zh-Hant"]
LANGUAGES = FIRST + NEXT
WORDS = json.loads((ROOT / "translations/words.json").read_text())
MADE = {ROOT / "Shared/Localizable.xcstrings": WORDS["app"], ROOT / "App/InfoPlist.xcstrings": WORDS["permissions"]}
# Widgets and notifications sit where anyone can see them.
PUBLIC = ["Open the app", "Open to update", "1 day to go", "{0} days to go", "Today", "1 day over", "{0} days over", "Day {0}", "One day to go.",
          "Two days to go.", "Three days to go.", "{0} days to go.", "about {0}", "Day", "Your day and how many are left."]
TELLING = ["period", "regla", "menstr", "ciclo", "fértil", "fertil", "ovul", "perío", "生理", "月経", "周期", "妊娠", "排卵", "zyklus", "fruchtbar", "règle", "cycle", "fertile", "mestru", "생리", "월경", "주기", "가임", "經期", "月經", "週期", "孕"]
# File, font, color and setting names, never shown to anyone.
NOT_WORDS = re.compile(r"^(Logo$|Not a date$|\.pdf$|HankenGrotesk|EpilogueRoman|app\.|group\.|cyclamen:|https?:|mailto:|-|en$|en_US$|ja$|saved\.json|spare\.json|[MEdLy, ]+$|[a-z0-9]+(\.[a-z0-9]+)+$|[a-z]+$)")


def sentences():
    found = {}
    for folder in ("App", "Shared", "Widgets"):
        for file in sorted((ROOT / folder).rglob("*.swift")):
            if file.name in ("Demo.swift", "WidgetGallery.swift", "Links.swift", "Say.swift"):
                continue
            for number, line in enumerate(file.read_text().splitlines(), 1):
                line = re.sub(r"(^|\s)//.*", "", line)
                # Small captions such as "day" look like code names, so they are found by the Text around them.
                for text in re.findall(r'Text\("([a-z]+)"\)', line):
                    found.setdefault(text, f"{file.relative_to(ROOT)}:{number}")
                for text in re.findall(r'"((?:[^"\\]|\\.)*)"', line):
                    if text == "{0}." or "\\(" not in text and re.search(r"[A-Za-z]{2}", text) and not NOT_WORDS.match(text):
                        found.setdefault(text, f"{file.relative_to(ROOT)}:{number}")
    names = re.search(r"case (cyclamen[^\n]*)", (ROOT / "Shared/Core/PetalColor.swift").read_text())[1]
    for name in names.split(", "):
        found.setdefault(name.capitalize(), "PetalColor")
    return found


def check():
    wrong = [f"not translated: {where}: {text}" for text, where in sentences().items() if text not in WORDS["app"]]
    wrong += [f"no longer in the app: {text}" for text in WORDS["app"] if text not in sentences()]
    for group in ("app", "permissions"):
        for english, row in WORDS[group].items():
            for language in LANGUAGES:
                new = row.get(language, "")
                source = row.get("en", english)
                if not new:
                    wrong.append(f"{language} missing: {english}")
                elif sorted(re.findall(r"\{\d\}", source)) != sorted(re.findall(r"\{\d\}", new)):
                    wrong.append(f"{language} lost a value: {english} -> {new}")
                elif english in PUBLIC and any(word in new.lower() for word in TELLING):
                    wrong.append(f"{language} says too much in public: {new}")
    project = (ROOT / "scripts/make_project.py").read_text()
    wrong += [f"differs from make_project.py: {name}" for name, row in WORDS["permissions"].items() if row["en"] not in project]
    if wrong:
        sys.exit("\n".join(wrong))
    print(f"{len(WORDS['app'])} sentences in {', '.join(LANGUAGES)}")


def turn_on(languages):
    for file, rows in MADE.items():
        strings = {}
        for english, row in rows.items():
            values = {language: row[language] for language in languages} | {"en": row.get("en", english)}
            strings[english] = {"extractionState": "manual", "localizations": {k: {"stringUnit": {"state": "translated", "value": v}} for k, v in values.items()}}
        file.write_text(json.dumps({"sourceLanguage": "en", "strings": strings, "version": "1.0"}, ensure_ascii=False, indent=2, sort_keys=True))


if __name__ == "__main__":
    command = sys.argv[1] if len(sys.argv) > 1 else "check"
    if command in ("on", "first"):
        check()
        turn_on(LANGUAGES if command == "on" else FIRST)
    elif command == "off":
        for file in MADE:
            file.unlink(missing_ok=True)
    else:
        check()
