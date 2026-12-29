#!/usr/bin/env python3
"""Keeps the pictures of a "record" run in pictures/, after someone has looked at them.

    python3 scripts/keep_pictures.py <folder with the pictures of the run>

Colors are rounded a little, which nobody can see and PictureTests allows. That makes the folder a quarter of the size.
"""
import shutil
import sys
from pathlib import Path

from PIL import Image

run, kept = Path(sys.argv[1]), Path(__file__).resolve().parent.parent / "pictures"
shutil.rmtree(kept, ignore_errors=True)
kept.mkdir()
for file in sorted(run.glob("*.png")):
    Image.open(file).convert("RGB").point(lambda v: min(255, (v + 4) // 8 * 8)).save(kept / f"{file.stem}.webp", lossless=True, quality=60, exact=True)
shutil.copy(run / "words.json", kept)
print(f"{len(list(kept.glob('*.webp')))} pictures, {sum(f.stat().st_size for f in kept.iterdir()) / 1e6:.0f} MB")
