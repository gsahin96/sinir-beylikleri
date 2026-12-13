"""Kahramanın teçhizat katmanlarını ve bineklerini Gemini resimlerinden keser (oyuna dahil değil).

Girdi (art/gemini/): kahraman_<kısa>_taban.(png|jpg) — teçhizatsız taban figür, düz magenta zemin; ve
kahraman_<kısa>_<yuva>_<nadirlik>.(png|jpg) — AYNI resmin Gemini'de düzenlenip yalnızca o eşyanın eklendiği hali
(yuva: zirh, migfer, silah, kalkan; nadirlik 0–3). Gemini düzenlemede gerisine dokunmadığı için (ölçüldü: kayma 0,
eşya dışında fark ~1) eşya, taban ile farktan kesilir. Kısa adlar: osm (osmanli), roma, viking, japon.
Binekler: binek_<nadirlik>.(png|jpg) — yatay, magenta zemin, sağa bakan eyerli hayvan.

Çıktı: assets/figures/hero_<medeniyet>/body.png ve <katman>_<nadirlik>.png (600 × 900, hepsi aynı tuval: üst üste
konunca giydirilmiş kahraman; HeroFigure) ve assets/figures/hero_mounts/mount_<nadirlik>.png (1000 × 900, ayaklar
kahramanınkiyle aynı çizgide).

  python tools/kahraman_katman.py            # iki medeniyet + binekler
  python tools/kahraman_katman.py roma       # yalnızca biri (osm, roma, binek)
"""
import gemini_yol
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from figur_resimleri import key_magenta  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "art", "gemini")
OUT = os.path.join(ROOT, "assets", "figures")
CIVS = {"osm": "osmanli", "roma": "roma", "viking": "viking", "japon": "japon"}
SLOTS = {"zirh": "armor", "migfer": "helmet", "silah": "weapon", "kalkan": "shield"}
CANVAS_W = 600             # katman genişliği (yükseklik orantılı; tam boy figürlerle aynı 600 × 900)
MOUNT_CANVAS = (1000, 900)
MOUNT_BOX = (960, 700)     # bineğin sığacağı en büyük alan (kahramandan biraz alçak)
FOOT_MARGIN = 57           # tuvalin altından ayak çizgisi (900 px yükseklikte; Gemini tabanlarındaki gibi)
DIFF_HARD = 30             # bu farkın üstü kesin eşya
DIFF_SOFT = (12, 40)       # kenarda yumuşak geçiş aralığı
NOISE_PX = 5               # bundan küçük benekler atılır (açma)
CLOSE_PX = 9               # eşyanın içindeki küçük boşluklar kapatılır (kapama)
GROW_PX = 3                # maske kenarı bu kadar genişler (kenar yumuşatması için)


def _find(name):
    for ext in ("png", "jpg", "jpeg"):
        p = gemini_yol.path("%s.%s" % (name, ext))
        if os.path.exists(p):
            return p
    return None


def _fill_holes(mask):
    """Kenardan ulaşılamayan kapalı boşlukları doldurur (L kipinde 0/255 maske)."""
    w, h = mask.size
    padded = Image.new("L", (w + 2, h + 2), 0)
    padded.paste(mask, (1, 1))
    ImageDraw.floodfill(padded, (0, 0), 128)
    a = np.asarray(padded)[1:-1, 1:-1]
    return Image.fromarray(np.where(a == 128, 0, 255).astype(np.uint8))


def _keyed(rgb):
    """Magenta zemini siler; kenardaki pembe izi gidermek için saydamlık 1 piksel aşındırılır."""
    img = key_magenta(rgb)
    img.putalpha(img.getchannel("A").filter(ImageFilter.MinFilter(3)))
    return img


def _despill(img, lo=18, hi=70):
    """Yarı saydam kıl uçlarındaki (kuyruk, yele) hafif pembeyi giderir: min(R,B) − G, lo..hi arasında olan
    piksellerde R ve B G'ye çekilir, saydamlık azalır. Kırmızı/mavi eyer örtüsü etkilenmez (biri G'nin altında)."""
    a = np.asarray(img, dtype=np.float32)
    r, g, b, al = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
    m = np.minimum(r, b) - g
    t = np.clip((m - lo) / (hi - lo), 0.0, 1.0)
    a[..., 0] = r - (r - g) * t
    a[..., 2] = b - (b - g) * t
    a[..., 3] = al * (1.0 - 0.7 * t)
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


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
    layer = _keyed(item_rgb)
    alpha = np.minimum(alpha, np.asarray(layer.getchannel("A"), dtype=np.float32) / 255.0)
    layer.putalpha(Image.fromarray((alpha * 255).astype(np.uint8)))
    return layer


def _save(img, path, width=CANVAS_W):
    w, h = img.size
    img = img.resize((width, round(h * width / w)), Image.LANCZOS)
    img.save(path, optimize=True)
    print("->", os.path.relpath(path, ROOT), img.size)


def hero(short):
    civ = CIVS[short]
    out = os.path.join(OUT, "hero_%s" % civ)
    base_path = _find("kahraman_%s_taban" % short)
    if base_path is None:
        print("taban yok: art/gemini/kahraman_%s_taban.(png|jpg)" % short)
        return
    os.makedirs(out, exist_ok=True)   # taban yokken boş klasör kurma: oyun klasör varsa varsayılan katmanlara düşmez
    base = Image.open(base_path).convert("RGB")
    _save(_keyed(base), os.path.join(out, "body.png"))
    for slot, layer_name in SLOTS.items():
        for tier in range(4):
            p = _find("kahraman_%s_%s_%d" % (short, slot, tier))
            if p is None:
                print("eksik:", "kahraman_%s_%s_%d" % (short, slot, tier))
                continue
            item = Image.open(p).convert("RGB")
            if item.size != base.size:
                print("%s: boyut tabanla aynı değil (%s / %s), atlandı" % (os.path.basename(p), item.size, base.size))
                continue
            _save(item_layer(base, item), os.path.join(out, "%s_%d.png" % (layer_name, tier)))


def mounts():
    out = os.path.join(OUT, "hero_mounts")
    os.makedirs(out, exist_ok=True)
    for tier in range(4):
        p = _find("binek_%d" % tier)
        if p is None:
            print("eksik: binek_%d" % tier)
            continue
        im = _despill(_keyed(Image.open(p).convert("RGB")))
        im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox())
        scale = min(MOUNT_BOX[0] / im.width, MOUNT_BOX[1] / im.height)
        im = im.resize((round(im.width * scale), round(im.height * scale)), Image.LANCZOS)
        canvas = Image.new("RGBA", MOUNT_CANVAS, (0, 0, 0, 0))
        canvas.alpha_composite(im, ((MOUNT_CANVAS[0] - im.width) // 2, MOUNT_CANVAS[1] - FOOT_MARGIN - im.height))
        target = os.path.join(out, "mount_%d.png" % tier)
        canvas.save(target, optimize=True)
        print("->", os.path.relpath(target, ROOT), canvas.size)


def main():
    which = sys.argv[1:] or ["osm", "roma", "viking", "japon", "binek"]
    for w in which:
        if w in CIVS:
            hero(w)
        elif w == "binek":
            mounts()
        else:
            print("bilinmeyen:", w, "(osm, roma, viking, japon, binek)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
