#!/usr/bin/env python3
"""Fails while anything the App Store needs is missing or still a placeholder."""
import re
import sys
from pathlib import Path

links = (Path(__file__).resolve().parent.parent / "App" / "Links.swift").read_text()
needed = {"contact address": r'contactAddress = "[^"@]+@[^"@]+\.[^"@]+"', "privacy page": r'privacyPage = URL\(string: "https://', "terms": r'terms = URL\(string: "https://'}
missing = [name for name, pattern in needed.items() if not re.search(pattern, links)]
if missing or "PLACEHOLDER" in links:
    sys.exit("Not ready for the App Store. Check App/Links.swift: " + ", ".join(missing or ["placeholder left"]))
print("Contact address, privacy page and terms are set.")
