#!/usr/bin/env python3
"""Draws the picture behind the icons in the dotPen install window.

Run: python3 scripts/dmg/background.py
Needs Google Chrome. Writes scripts/dmg/background.tiff, which holds the picture at
660 by 400 and a sharp copy at twice that for Retina screens. Finder draws the two
icons and their names over it, at the places scripts/dmg/settings.py sets.

The drag cue is the dotPen mark, the pen stroke that ends in a full stop, followed by
an arrow that points at Applications.
"""
import subprocess
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT = HERE / "background.tiff"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
W, H = 660, 400

INK = "oklch(20% 0.014 160)"
MUTED = "oklch(46% 0.012 160)"
PAPER = "oklch(98.8% 0.004 160)"
GREEN = "#008450"

PAGE = f"""<!doctype html><meta charset="utf-8"><style>
html, body {{ margin: 0; width: {W}px; height: {H}px; overflow: hidden; background: {PAPER}; }}
div {{ position: absolute; left: 0; right: 0; text-align: center;
       font-family: -apple-system, BlinkMacSystemFont, "SF Pro Display", sans-serif; }}
.say {{ top: 284px; font-weight: 650; font-size: 19px; letter-spacing: -0.01em; color: {INK}; }}
.promise {{ top: 320px; font-weight: 450; font-size: 13px; color: {MUTED}; }}
svg {{ position: absolute; left: 0; top: 0; }}
</style>
<svg width="{W}" height="{H}" viewBox="0 0 {W} {H}">
  <!-- The mark from brand/mark, scaled to a fifth with a thinner stroke. -->
  <g transform="translate(262 178) scale(0.2) translate(-232 -600)">
    <path d="M232 600c58-150 150-178 214-70s150 112 214-40" fill="none" stroke="{GREEN}" stroke-width="32" stroke-linecap="round"/>
    <circle cx="790" cy="430" r="42" fill="{GREEN}"/>
  </g>
  <path fill="none" stroke="{INK}" stroke-width="5" stroke-linecap="round" stroke-linejoin="round" d="M400 148l12 12-12 12"/>
</svg>
<div class="say">Drag dotPen to Applications</div>
<div class="promise">Your files and comments stay on your Mac.</div>
"""

with tempfile.TemporaryDirectory() as tmp:
    tmp = Path(tmp)
    page = tmp / "page.html"
    page.write_text(PAGE)
    shots = []
    for scale in (1, 2):
        shot = tmp / f"background@{scale}x.png"
        subprocess.run(
            [CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars",
             f"--window-size={W},{H}", f"--force-device-scale-factor={scale}",
             "--virtual-time-budget=2000", f"--screenshot={shot}", page.as_uri()],
            check=True, capture_output=True)
        shots.append(shot)
    subprocess.run(["tiffutil", "-cathidpicheck", *map(str, shots), "-out", str(OUT)], check=True)
print(OUT)
