#!/usr/bin/env python3
"""Puts the next waiting flower color into the app, once for each monthly update.

Afterwards raise the version, run the tests, and draw more colors while at least two are still waiting.
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LATER, WORDS, SWIFT = ROOT / "later/petal-colors.json", ROOT / "translations/words.json", ROOT / "Shared/Core/PetalColor.swift"


def save(file, data):
    file.write_text(json.dumps(data, ensure_ascii=False, indent=1))


waiting = json.loads(LATER.read_text())
new = waiting.pop(0)
code, words = SWIFT.read_text(), json.loads(WORDS.read_text())
cases = next(line for line in code.splitlines() if line.startswith("    case cyclamen"))
code = code.replace(cases, f"{cases}, {new['name']}")
code = code.replace("]\n        }\n", f"]\n        case .{new['name']}: [{', '.join(new['hexes'])}]\n        }}\n", 1)
words["app"][new["name"].capitalize()] = new["words"]
words["app"] = dict(sorted(words["app"].items()))
SWIFT.write_text(code)
save(LATER, waiting)
save(WORDS, words)
print(f"Added {new['name']}. {len(waiting)} still waiting.")
