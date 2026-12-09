"""Kahramanın teçhizat katmanlarını Gemini resimlerinden keser (oyuna dahil değil).

Girdi (art/gemini/): kahraman_<medeniyet>_taban.(png|jpg) — teçhizatsız taban figür, düz magenta zemin; ve
kahraman_<medeniyet>_<yuva>_<nadirlik>.(png|jpg) — AYNI resmin Gemini'de düzenlenip yalnızca o eşyanın eklendiği hali
(yuva: zirh, migfer, silah, kalkan; nadirlik 0–3). Gemini düzenlemede gerisine dokunmadığı için (ölçüldü: kayma 0,
eşya dışında fark ~2) eşya, taban ile farktan kesilir.

Çıktı (varsayılan assets/figures/hero_<medeniyet>/): body.png (taban, zemin saydam) ve <katman>_<nadirlik>.png
(yalnızca eşya, saydam); hepsi aynı tuval, üst üste konunca giydirilmiş kahraman olur.

  python tools/kahraman_katman.py roma                 # art/gemini'deki tüm roma katmanları
  python tools/kahraman_katman.py roma <çıktı klasörü>
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from figur_resimleri import key_magenta  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "art", "gemini")
SLOTS = {"zirh": "armor", "migfer": "helmet", "silah": "weapon", "kalkan": "shield"}
CANVAS_W = 600             # çıktı genişliği (yükseklik orantılı; tam boy figürlerle aynı 600 px)
DIFF_HARD = 30             # bu farkın üstü kesin eşya
DIFF_SOFT = (12, 40)       # kenarda yumuşak geçiş aralığı
NOISE_PX = 5               # bundan küçük benekler atılır (açma)
CLOSE_PX = 9               # eşyanın içindeki küçük boşluklar kapatılır (kapama)
GROW_PX = 3                # maske kenarı bu kadar genişler (kenar yumuşatması için)


def _load(path):
    return Image.open(path).convert("RGB")


def _find(name):
    for ext in ("png", "jpg", "jpeg"):
        p = os.path.join(SRC, "%s.%s" % (name, ext))
        if os.path.exists(p):
            return p
    return None


def _fill_holes(mask):
    """Kenardan ulaşılamayan kapalı boşlukları doldurur (L kipinde 0/255 maske)."""
    m = mask.copy()
    w, h = m.size
    padded = Image.new("L", (w + 2, h + 2), 0)
    padded.paste(m, (1, 1))
    ImageDraw.floodfill(padded, (0, 0), 128)
    a = np.asarray(padded)[1:-1, 1:-1]
    return Image.fromarray(np.where(a == 128, 0, 255).astype(np.uint8))


def item_layer(base_rgb, item_rgb):
    """Eşya resmi ile taban arasındaki farktan eşyanın saydam katmanını üretir."""
    b = np.asarray(base_rgb, dtype=np.int16)
    i = np.asarray(item_rgb, dtype=np.int16)
    diff = np.abs(b - i).max(axis=2).astype(np.float32)
    hard = Image.fromarray(((diff > DIFF_HARD) * 255).astype(np.uint8))
    hard = hard.filter(ImageFilter.MinFilter(NOISE_PX)).filter(ImageFilter.MaxFilter(NOISE_PX))   # açma
    hard = hard.filter(ImageFilter.MaxFilter(CLOSE_PX)).filter(ImageFilter.MinFilter(CLOSE_PX))   # kapama
    hard = _fill_holes(hard)
    grown = np.asarray(hard.filter(ImageFilter.MaxFilter(GROW_PX * 2 + 1)), dtype=np.float32) / 255.0
    soft = np.clip((diff - DIFF_SOFT[0]) / (DIFF_SOFT[1] - DIFF_SOFT[0]), 0.0, 1.0)
    inside = np.asarray(hard, dtype=np.float32) / 255.0
    alpha = np.maximum(soft, inside) * grown
    layer = key_magenta(item_rgb)              # zemine taşan kenarlarda pembe sızıntıyı giderir
    key_alpha = np.asarray(layer.getchannel("A"), dtype=np.float32) / 255.0
    alpha = np.minimum(alpha, key_alpha)
    layer.putalpha(Image.fromarray((alpha * 255).astype(np.uint8)))
    return layer


def _save(img, path):
    w, h = img.size
    img = img.resize((CANVAS_W, round(h * CANVAS_W / w)), Image.LANCZOS)
    img.save(path, optimize=True)
    print("->", os.path.relpath(path, ROOT), img.size)


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        return 1
    civ = sys.argv[1]
    out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(ROOT, "assets", "figures", "hero_%s" % civ)
    os.makedirs(out, exist_ok=True)
    base_path = _find("kahraman_%s_taban" % civ)
    if base_path is None:
        print("taban yok: art/gemini/kahraman_%s_taban.(png|jpg)" % civ)
        return 1
    base = _load(base_path)
    _save(key_magenta(base), os.path.join(out, "body.png"))
    for slot, layer_name in SLOTS.items():
        for tier in range(4):
            p = _find("kahraman_%s_%s_%d" % (civ, slot, tier))
            if p is None:
                continue
            item = _load(p)
            if item.size != base.size:
                print("%s: boyut tabanla aynı değil (%s / %s), atlandı" % (os.path.basename(p), item.size, base.size))
                continue
            _save(item_layer(base, item), os.path.join(out, "%s_%d.png" % (layer_name, tier)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
