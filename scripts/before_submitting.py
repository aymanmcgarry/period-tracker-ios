#!/usr/bin/env python3
"""Fails while anything the App Store needs is missing or still a placeholder."""
import re
import sys
from datetime import date
from pathlib import Path

links = (Path(__file__).resolve().parent.parent / "App" / "Links.swift").read_text()
needed = {"contact address": r'contactAddress = "[^"@]+@[^"@]+\.[^"@]+"', "privacy page": r'privacyPage = URL\(string: "https://', "terms": r'terms = URL\(string: "https://'}
colors = (Path(__file__).resolve().parent.parent / "Shared" / "Core" / "PetalColor.swift").read_text()
now = date.today().year * 12 + date.today().month
left = sum(int(y) * 12 + int(m) >= now for y, m in re.findall(r"Month\((\d{4}), (\d+)\)", colors))
if left < 6:
    sys.exit(f"Only {left} months of new flower colors are left. Add more to PetalColor.swift.")
root = Path(__file__).resolve().parent.parent
if 'MARKETING_VERSION": "1.0"' in (root / "scripts/make_project.py").read_text() and (root / "Shared/Localizable.xcstrings").exists():
    sys.exit("Version 1.0 is English only. Run python3 scripts/words.py off.")
missing = [name for name, pattern in needed.items() if not re.search(pattern, links)]
if missing or "PLACEHOLDER" in links:
    sys.exit("Not ready for the App Store. Check App/Links.swift: " + ", ".join(missing or ["placeholder left"]))
print(f"Contact address, privacy page and terms are set, and {left} months of new colors are inside.")
