"""Gemini arazi çizimlerini Araziler görünümünün 2B resimlerine çevirir (oyuna dahil değil; GEMINI_PROMPTLARI §14).

Girdi: art/gemini/arazi_<orman|kil|demir|tarla>_<0-3>.(jpg|png) — düz macenta (#FF00FF) zeminde tek arazi bloğu.
Çıktı: assets/fields/<wood|clay|iron|crop>_<aşama>.png (saydam, en fazla MAX_SIDE piksel) ve her biri için
visuals.json'a yazılacak `anchor` [x, y, w]: bloğun üst yüzünün ortası ve bloğun genişliği (piksel). SpriteFieldModel
bloğu oyunun altıgeninin ekrandaki genişliğine ölçekler ve üst yüzün ortasını altıgenin ortasına koyar.

Ölçüm (Gemini şablonun altıgenini birebir tutmadığı için her resimde): genişlik = opak alanın genişliği; üst yüzün sol
köşesi = en soldaki sütunların en üst opak pikseli (yanlar dikey, kenarlar en solda); orta = sol köşenin biraz altı
(oyunun altıgeninde sol köşe ortanın genişliğin %6,7'si kadar üstünde). `--preview <png>` her resmin üstüne oyunun
altıgenini çizer (kontrol için).

  python tools/arazi_resimleri.py [--preview önizleme.png] [orman_0 kil_2 ...]
"""
import gemini_yol
import json
import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from figur_resimleri import crop_to_key, key_magenta  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "art", "gemini")
OUT = os.path.join(ROOT, "assets", "fields")
TYPES = {"orman": "wood", "kil": "clay", "demir": "iron", "tarla": "crop"}
MAX_SIDE = 900
ALPHA_MIN = 128
# Oyunun altıgeninde (sivri tepeli, köşesi +z) sol köşe, ekranda ortanın genişliğin bu oranı kadar üstünde.
LEFT_CORNER_RISE = 0.067
# Sol köşe için bakılan sütun şeridi (genişliğin oranı).
LEFT_BAND = 0.012


def measure(im):
    a = im.getchannel("A").point(lambda v: 255 if v >= ALPHA_MIN else 0)
    box = a.getbbox()
    left, top, right, bottom = box
    w = right - left
    px = a.load()
    tops = []
    for x in range(left, left + max(2, int(w * LEFT_BAND))):
        for y in range(top, bottom):
            if px[x, y]:
                tops.append(y)
                break
    tops.sort()
    y_left = tops[len(tops) // 2]
    return [round((left + right) / 2.0), round(y_left + LEFT_CORNER_RISE * w), w]


def hex_outline(anchor):
    """Oyunun altıgeninin üst yüzü, resmin pikselinde (önizleme için)."""
    import math
    cx, cy, w = anchor
    r = w / 1.9319   # ekrandaki genişlik = 2·sin 75°·r
    pts = []
    for k in range(6):
        a = math.radians(60 * k)
        x, z = r * math.sin(a), r * math.cos(a)
        sx = 0.7071 * (x - z)
        sy = -0.3536 * (x + z)
        pts.append((cx + sx, cy - sy))
    return pts


def main():
    args = sys.argv[1:]
    preview = None
    if "--preview" in args:
        i = args.index("--preview")
        preview = args[i + 1]
        del args[i:i + 2]
    os.makedirs(OUT, exist_ok=True)
    anchors = {}
    shots = []
    for f in sorted(gemini_yol.names()):
        if not f.startswith("arazi_") or not f.lower().endswith((".png", ".jpg", ".jpeg")):
            continue
        name = f[len("arazi_"):].rsplit(".", 1)[0]
        kind, _, stage = name.partition("_")
        if kind not in TYPES or args and name not in args:
            continue
        im = key_magenta(crop_to_key(Image.open(gemini_yol.path(f)).convert("RGB")))
        box = im.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox()
        pad = 8
        im = im.crop((max(0, box[0] - pad), max(0, box[1] - pad), min(im.width, box[2] + pad), min(im.height, box[3] + pad)))
        scale = min(1.0, MAX_SIDE / max(im.size))
        if scale < 1.0:
            im = im.resize((round(im.width * scale), round(im.height * scale)), Image.LANCZOS)
        anchor = measure(im)
        key = "%s_%s" % (TYPES[kind], stage)
        im.save(os.path.join(OUT, key + ".png"), optimize=True)
        anchors[key] = anchor
        shots.append((key, im, anchor))
        print("%s -> assets/fields/%s.png anchor %s" % (f, key, anchor))
    print(json.dumps(anchors))
    if preview and shots:
        cell = 300
        sheet = Image.new("RGB", (cell * 4, (cell + 16) * ((len(shots) + 3) // 4)), (90, 110, 80))
        d = ImageDraw.Draw(sheet)
        for i, (key, im, anchor) in enumerate(shots):
            view = im.copy()
            dv = ImageDraw.Draw(view)
            dv.polygon(hex_outline(anchor), outline=(255, 255, 0, 255), width=4)
            dv.ellipse((anchor[0] - 6, anchor[1] - 6, anchor[0] + 6, anchor[1] + 6), fill=(255, 0, 0, 255))
            view.thumbnail((cell, cell))
            x, y = (i % 4) * cell, (i // 4) * (cell + 16)
            sheet.paste(view, (x, y + 16), view)
            d.text((x + 4, y + 2), key, fill="white")
        sheet.save(preview)


if __name__ == "__main__":
    main()
