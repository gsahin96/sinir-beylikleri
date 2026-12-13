"""Gemini medeniyet amblemlerini oyun içi simgelere çevirir (oyuna dahil değil).

Girdi: art/gemini/amblem_<osm|roma|viking|japon>.(png|jpg) — düz magenta (#FF00FF) zeminli kare.
Çıktı: assets/icons/civ_<medeniyet kimliği>.png — 256 × 256 saydam, amblem ortada (visuals.json › icons `civ_<kimlik>`).

  python tools/amblem_resimleri.py
"""
import gemini_yol
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from figur_resimleri import key_magenta  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "art", "gemini")
OUT = os.path.join(ROOT, "assets", "icons")
SIZE = 256
MARGIN = 6
CIVS = {"osm": "osmanli", "roma": "roma", "viking": "viking", "japon": "japon"}


def convert(short, path):
    im = key_magenta(Image.open(path))
    im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox())
    inner = SIZE - 2 * MARGIN
    scale = min(inner / im.width, inner / im.height)
    im = im.resize((max(1, round(im.width * scale)), max(1, round(im.height * scale))), Image.LANCZOS)
    canvas = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    canvas.alpha_composite(im, ((SIZE - im.width) // 2, (SIZE - im.height) // 2))
    target = os.path.join(OUT, "civ_%s.png" % CIVS[short])
    canvas.save(target, optimize=True)
    print("%s -> %s" % (os.path.basename(path), os.path.relpath(target, ROOT)))


def main():
    for f in sorted(gemini_yol.names()):
        if not f.startswith("amblem_") or not f.lower().endswith((".png", ".jpg", ".jpeg")):
            continue
        short = f[len("amblem_"):].rsplit(".", 1)[0]
        if short in CIVS:
            convert(short, gemini_yol.path(f))


if __name__ == "__main__":
    main()
