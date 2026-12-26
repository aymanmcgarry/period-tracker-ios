#!/usr/bin/env python3
"""Fails while anything the App Store needs is missing or still a placeholder."""
import json
import re
import sys
from pathlib import Path

links = (Path(__file__).resolve().parent.parent / "App" / "Links.swift").read_text()
needed = {"contact address": r'contactAddress = "[^"@]+@[^"@]+\.[^"@]+"', "privacy page": r'privacyPage = URL\(string: "https://', "terms": r'terms = URL\(string: "https://'}
root = Path(__file__).resolve().parent.parent
if 'MARKETING_VERSION": "1.0"' in (root / "scripts/make_project.py").read_text() and (root / "Shared/Localizable.xcstrings").exists():
    sys.exit("Version 1.0 is English only. Run python3 scripts/words.py off.")
if 'MARKETING_VERSION": "1.0"' in (root / "scripts/make_project.py").read_text() and any("Alexandria" in p.read_text() for p in (root / "Config").glob("*.plist")):
    sys.exit("Version 1.0 has no Arabic. Run python3 scripts/words.py off.")
waiting = len(json.loads((root / "later/petal-colors.json").read_text()))
if waiting < 2:
    sys.exit(f"Only {waiting} flower colors are waiting for the next monthly updates. Draw more first.")
missing = [name for name, pattern in needed.items() if not re.search(pattern, links)]
if missing or "PLACEHOLDER" in links:
    sys.exit("Not ready for the App Store. Check App/Links.swift: " + ", ".join(missing or ["placeholder left"]))
print(f"Contact address, privacy page and terms are set, and {waiting} flower colors are waiting for the next updates.")
