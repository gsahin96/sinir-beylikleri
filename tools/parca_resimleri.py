"""Gemini'nin tam karşıdan çizdiği hareketli bina parçalarını (değirmen kanadı, su çarkı) oyuna hazırlar (oyuna dahil
değil). Girdi art/gemini/parca_<medeniyet>_<bina>_<parça>.png (düz magenta zemin, göbek resmin ortasında); çıktı
assets/buildings/<medeniyet>_hd/parca_<bina>_<parça>.png: magenta silinir, kenar pembeliği arındırılır, göbek ortada
kalacak biçimde kare kırpılır, en fazla 1024 px.

  python tools/parca_resimleri.py            # tümü
  python tools/parca_resimleri.py osm_degirmen_kanat
"""
import gemini_yol
import os
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "art", "gemini")
OUT = os.path.join(ROOT, "assets", "buildings")
CIV_DIRS = {"osm": "osmanli"}
MAX_SIDE = 1024


def key_magenta(im):
    """Magentaya yakın pikseller saydam; geçiş bölgesinde kısmi saydamlık ve pembelik arındırma."""
    out = im.convert("RGBA")
    px = out.load()
    w, h = out.size
    for y in range(h):
        for x in range(w):
            r, g, b, _ = px[x, y]
            # Magenta: kırmızı ve mavi yüksek, yeşil düşük.
            m = min(r, b) - g
            if m > 120:
                px[x, y] = (0, 0, 0, 0)
            elif m > 40:
                alpha = int(255 * (120 - m) / 80)
                g2 = max(g, min(r, b) - 40)
                px[x, y] = (min(r, g2 + 30), g2, min(b, g2 + 30), alpha)
    return out


def convert(name):
    path = next((gemini_yol.path("parca_%s.%s" % (name, e)) for e in ("png", "jpg", "jpeg")
                 if os.path.exists(gemini_yol.path("parca_%s.%s" % (name, e)))), None)
    if path is None:
        print("%s: art/gemini/parca_%s.* yok" % (name, name))
        return
    civ, rest = name.split("_", 1)
    civ = CIV_DIRS.get(civ, civ)
    im = key_magenta(Image.open(path))
    w, h = im.size
    cx, cy = w / 2.0, h / 2.0
    box = im.getbbox()
    half = max(cx - box[0], box[2] - cx, cy - box[1], box[3] - cy) + 4
    part = im.crop((int(cx - half), int(cy - half), int(cx + half), int(cy + half)))
    part.thumbnail((MAX_SIDE, MAX_SIDE), Image.LANCZOS)
    os.makedirs(os.path.join(OUT, civ + "_hd"), exist_ok=True)
    target = os.path.join(OUT, civ + "_hd", "parca_%s.png" % rest)
    part.save(target, optimize=True)
    print("%s -> %s %s" % (name, os.path.relpath(target, ROOT), part.size))


def main():
    names = sys.argv[1:] or sorted({os.path.splitext(f)[0][6:] for f in gemini_yol.names() if f.startswith("parca_")})
    for name in names:
        convert(name)


if __name__ == "__main__":
    main()
