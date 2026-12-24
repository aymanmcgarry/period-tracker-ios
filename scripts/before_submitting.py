#!/usr/bin/env python3
"""Fails while anything the App Store needs is still a placeholder."""
import re
import sys
from pathlib import Path

links = (Path(__file__).resolve().parent.parent / "App" / "Links.swift").read_text()
missing = [name for name in ("contactAddress", "privacyPage") if re.search(rf"let {name}: \w+\? = nil", links)]
if missing:
    sys.exit("Not ready for the App Store. Still empty in App/Links.swift: " + ", ".join(missing))
print("Contact address and privacy page are set.")
