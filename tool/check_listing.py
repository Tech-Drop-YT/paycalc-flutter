"""Checks the character limits of the texts in play_store/LISTING.md.

    python tool/check_listing.py

Play counts characters (Unicode code points), so emoji count as one each.
"""
import pathlib
import re
import sys

LIMITS = {
    "App title": 30,
    "Short description": 80,
    "Full description": 4000,
    "Release notes": 500,
}

text = (pathlib.Path(__file__).resolve().parent.parent / "play_store" / "LISTING.md").read_text(encoding="utf-8")
ok = True
for heading, limit in LIMITS.items():
    m = re.search(r"^## " + re.escape(heading) + r".*?\n```\n(.*?)\n```", text, re.S | re.M)
    if not m:
        print(f"MISSING  {heading}")
        ok = False
        continue
    n = len(m.group(1))
    status = "OK " if n <= limit else "TOO LONG"
    ok &= n <= limit
    print(f"{status} {heading}: {n} / {limit}")
sys.exit(0 if ok else 1)
