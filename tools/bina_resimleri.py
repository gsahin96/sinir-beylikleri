"""Gemini bina referanslarını oyun içi resimlere çevirir (oyuna dahil değil).

Girdi: art/gemini/bina_<medeniyet>_<bina>.png (veya .jpg; insanları silinmiş bina_<…>_temiz.* varsa o) — üç aşama soldan sağa yan yana, düz açık gri zemin.
Çıktı: assets/buildings/<medeniyet>/ (osm → osmanli) <bina>_<aşama>.png — her aşama ayrı, zemin saydam, kırpılmış, en fazla 420 px.

  python tools/bina_resimleri.py            # tümü
  python tools/bina_resimleri.py roma_sur   # yalnızca biri
  python tools/bina_resimleri.py --hd osm_konak   # köyde 2B resim için büyük kesim → assets/buildings/<medeniyet>_hd/
  python tools/bina_resimleri.py --hd osm_ev1     # mahalle evleri (art/gemini/ev_osm_1 → ev1_1..3)
"""
import os
import sys
from collections import deque

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "art", "gemini")
OUT = os.path.join(ROOT, "assets", "buildings")
MAX_SIDE = 420
HD_MAX_SIDE = 1100  # --hd: köy görünümünde 2B bina resmi (yakınlaşınca bulanıklaşmasın)
TOLERANCE = 16      # zemin rengine bu kadar yakın pikseller zemin sayılır (kenardan doldurarak)
SOFT = 10           # bunun üstündeki farkta kenarlar yumuşak geçer
STAGES = 3
CIV_DIRS = {"osm": "osmanli"}
# Bina olmayan çizimler: araç adı → art/gemini dosya adı (uzantısız).
ALIASES = {"osm_ev1": "ev_osm_1", "osm_ev2": "ev_osm_2"}   # dosya adındaki kısaltma → medeniyet kimliği (klasör)


def background(im):
    w, h = im.size
    corners = [im.getpixel(p) for p in [(1, 1), (w - 2, 1), (1, h - 2), (w - 2, h - 2)]]
    return tuple(sum(c[i] for c in corners) // 4 for i in range(3))


def diff(a, b):
    return max(abs(a[0] - b[0]), abs(a[1] - b[1]), abs(a[2] - b[2]))


def remove_background(im, bg):
    """Kenardan başlayıp zemine benzeyen pikselleri saydam yapar (iç boşluklar korunur)."""
    w, h = im.size
    px = im.load()
    alpha = Image.new("L", (w, h), 255)
    ap = alpha.load()
    seen = bytearray(w * h)
    queue = deque()
    for x in range(w):
        queue.append((x, 0))
        queue.append((x, h - 1))
    for y in range(h):
        queue.append((0, y))
        queue.append((w - 1, y))
    while queue:
        x, y = queue.popleft()
        i = y * w + x
        if seen[i]:
            continue
        seen[i] = 1
        d = diff(px[x, y][:3], bg)
        if d > TOLERANCE + SOFT:
            continue
        ap[x, y] = 0 if d <= TOLERANCE else int(255 * (d - TOLERANCE) / SOFT)
        if d > TOLERANCE:
            continue
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h and not seen[ny * w + nx]:
                queue.append((nx, ny))
    out = im.convert("RGBA")
    out.putalpha(alpha)
    return out


def stage_columns(rgba):
    """Saydam olmayan sütunların kümeleri: soldan sağa aşamalar."""
    w, h = rgba.size
    a = rgba.getchannel("A").load()
    filled = [any(a[x, y] > 40 for y in range(0, h, 2)) for x in range(w)]
    runs, start = [], None
    for x, f in enumerate(filled + [False]):
        if f and start is None:
            start = x
        elif not f and start is not None:
            if x - start > 20:
                runs.append([start, x])
            start = None
    # Aşamalar birbirine değiyorsa (gölge, zemin taşı): en geniş kümeyi ortasındaki en seyrek sütundan böl.
    while 0 < len(runs) < STAGES:
        i = max(range(len(runs)), key=lambda k: runs[k][1] - runs[k][0])
        x0, x1 = runs[i]
        lo, hi = x0 + (x1 - x0) // 4, x1 - (x1 - x0) // 4
        counts = [sum(1 for y in range(0, h, 2) if a[x, y] > 40) for x in range(lo, hi)]
        cut = lo + counts.index(min(counts))
        runs[i:i + 1] = [[x0, cut], [cut + 1, x1]]
    # Yakın kümeleri birleştir (aynı aşamanın parçaları), en büyük STAGES küme kalana kadar.
    while len(runs) > STAGES:
        gaps = [runs[i + 1][0] - runs[i][1] for i in range(len(runs) - 1)]
        i = gaps.index(min(gaps))
        runs[i] = [runs[i][0], runs[i + 1][1]]
        del runs[i + 1]
    return runs


def main_rows(part):
    """Aşamanın altındaki ayrık şeyleri (ör. Gemini'nin yazdığı "STAGE 1" yazısı) atar: dolu satırların boş satırlarla
    ayrılmış kümelerinden en çok dolu pikseli olanı kalır."""
    w, h = part.size
    a = part.getchannel("A").load()
    counts = [sum(1 for x in range(0, w, 2) if a[x, y] > 40) for y in range(h)]
    runs, start, gap = [], None, 0
    for y, c in enumerate(counts + [0] * 13):
        if c > 0:
            if start is None:
                start = y
            gap = 0
        elif start is not None:
            gap += 1
            if gap > 12:
                runs.append((start, y - gap + 1))
                start, gap = None, 0
    if len(runs) <= 1:
        return part
    best = max(runs, key=lambda r: sum(counts[r[0]:r[1]]))
    return part.crop((0, best[0], w, best[1]))


def convert(name, hd=False):
    # İnsanları silinmiş "_temiz" sürüm (Gemini düzenlemesi, GEMINI_PROMPTLARI §9) varsa o kullanılır.
    candidates = ["bina_%s%s.%s" % (name, suffix, ext) for suffix in ("_temiz", "") for ext in ("png", "jpg", "jpeg")]
    # Mahalle evleri (GEMINI_PROMPTLARI §11): ev_osm_1 → osm_ev1 (üç ev → ev1_1..3); aşamalar gibi kesilir.
    if name in ALIASES:
        candidates = ["%s.%s" % (ALIASES[name], ext) for ext in ("png", "jpg", "jpeg")]
    path = next((os.path.join(SRC, c) for c in candidates if os.path.exists(os.path.join(SRC, c))), None)
    if path is None:
        print("%s: art/gemini/bina_%s.png/.jpg yok" % (name, name))
        return
    civ, building = name.split("_", 1)
    civ = CIV_DIRS.get(civ, civ)
    im = Image.open(path).convert("RGB")
    rgba = remove_background(im, background(im))
    runs = stage_columns(rgba)
    if len(runs) != STAGES:
        print("%s: %d aşama bulundu (%d bekleniyordu), atlandı" % (name, len(runs), STAGES))
        return
    folder = civ + ("_hd" if hd else "")
    os.makedirs(os.path.join(OUT, folder), exist_ok=True)
    for stage, (x0, x1) in enumerate(runs, 1):
        part = rgba.crop((x0, 0, x1, rgba.size[1]))
        part = main_rows(part.crop(part.getbbox()))
        side = HD_MAX_SIDE if hd else MAX_SIDE
        part.thumbnail((side, side), Image.LANCZOS)
        target = os.path.join(OUT, folder, "%s_%d.png" % (building, stage))
        part.save(target, optimize=True)
        print("%s -> %s %s" % (name, os.path.relpath(target, ROOT), part.size))


def main():
    args = [a for a in sys.argv[1:] if a != "--hd"]
    hd = "--hd" in sys.argv[1:]
    names = args or sorted({os.path.splitext(f)[0][5:].replace("_temiz", "") for f in os.listdir(SRC)
                            if f.startswith("bina_") and os.path.splitext(f)[1] in (".png", ".jpg", ".jpeg")})
    for name in names:
        convert(name, hd)


if __name__ == "__main__":
    main()
