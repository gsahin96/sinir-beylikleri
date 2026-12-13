"""Gemini bina referanslarını oyun içi resimlere çevirir (oyuna dahil değil).

Girdi: art/gemini/bina_<medeniyet>_<bina>.png (veya .jpg; insanları silinmiş bina_<…>_temiz.* varsa o) — üç aşama soldan sağa yan yana, düz açık gri zemin.
Çıktı: assets/buildings/<medeniyet>/ (osm → osmanli) <bina>_<aşama>.png — her aşama ayrı, zemin saydam, kırpılmış, en fazla 420 px.

  python tools/bina_resimleri.py            # tümü
  python tools/bina_resimleri.py roma_sur   # yalnızca biri
  python tools/bina_resimleri.py --hd osm_konak   # köyde 2B resim için büyük kesim → assets/buildings/<medeniyet>_hd/
  python tools/bina_resimleri.py --hd osm_ev1     # mahalle evleri (art/gemini/ev_osm_1 → ev1_1..3)
  python tools/bina_resimleri.py --holes viking_hizarhane   # açık sundurmaların içinde kalan zemin ceplerini de sil
                                                            # (yalnızca nötr gri ceplere; Osmanlı'nın beyaz sıvası korunsun
                                                            # diye varsayılan değil)
  python tools/bina_resimleri.py --paper --single japon_depo   # --paper: düz değil lekeli kâğıt dokulu gri zemin
  python tools/bina_resimleri.py --single japon_depo   # resimde tek aşama var: üç aşamanın üçüne de o kesim yazılır
                                                       # (Japon binaları, 2026-12-12: Gemini üç aşamayı çizmedi)
  python tools/bina_resimleri.py --stage --shadow --cool japon_kisla_1   # --stage: resimde tek aşama, adın sonu hangisi olduğunu
                                                                # söyler (bina_japon_kisla_1 → kisla_1.png; §15.3);
                                                                # --cool: mavimsi gölgeyi de sil
  python tools/bina_resimleri.py --hd --islands roma_konak   # --islands: aşamada binaya bağlı olmayan adacıkları at
                                                             # (Roma çizimlerinde arsanın yanında duran insanlar, 2026-12-13)
  python tools/bina_resimleri.py --shadow roma_cami   # --shadow: zemine düşen nötr gri gölgeyi de sil
                                                    # (--shadow=120: daha koyu gölgeyi de; Saray'ın arsaları arası)
  python tools/bina_resimleri.py --components roma_cami   # --components: aşamaları dikey kesimle değil bağlı parçalardan
                                                          # ayır (arsaları yan yana taşan Cami ve Saray çizimleri)
"""
import gemini_yol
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
ALIASES = {"osm_ev1": "ev_osm_1", "osm_ev2": "ev_osm_2",
           # Tenshu'nun aşama 1'i: 2026-12-12'de kullanılmayan tek katlı konut çizimi (GEMINI_PROMPTLARI §15.3)
           "japon_konak_1": "bina_japon_konak_tek_katli_yedek"}   # dosya adındaki kısaltma → medeniyet kimliği (klasör)


def background(im):
    w, h = im.size
    corners = [im.getpixel(p) for p in [(1, 1), (w - 2, 1), (1, h - 2), (w - 2, h - 2)]]
    return tuple(sum(c[i] for c in corners) // 4 for i in range(3))


def diff(a, b):
    return max(abs(a[0] - b[0]), abs(a[1] - b[1]), abs(a[2] - b[2]))


SHADOW_CHROMA = 10   # --shadow: zemine düşen gölge nötr gri (renk kanalları farkı en fazla bu; kum ve taş sıcak)
SHADOW_DEPTH = 95    # zeminden en fazla bu kadar koyu (iki arsa arasındaki koyu gölge ~148)
# --cool: gölge hafif mavimsi (Japon binalarının aşama 1/3 çizimleri, 2026-12-13: düz açık gri zemin, gölge
# (154,159,165) gibi); mavi kırmızıdan az değilse renk farkı bu kadara kadar gölge sayılır (kum, ahşap, sıva sıcak).
COOL_CHROMA = 24
cool_shadow = False


def remove_background(im, bg, shadow=0):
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
        c = px[x, y][:3]
        d = diff(c, bg)
        chroma = max(c) - min(c)
        neutral = chroma <= SHADOW_CHROMA or (cool_shadow and chroma <= COOL_CHROMA and c[2] >= c[0] - 3)
        if shadow and d > TOLERANCE and neutral and min(c) >= min(bg) - shadow \
                and max(c) <= max(bg) + 2:
            d = 0   # gölge: tamamen saydam, dolgu içinden geçer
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


HOLE_TOLERANCE = 12   # --holes: zemine bu kadar yakın ve nötr gri (renk kanalları farkı ≤ HOLE_NEUTRAL) kapalı cepler
HOLE_NEUTRAL = 8
HOLE_MIN = 40         # bundan küçük cepler (tek tük gri benekler) kalır


def remove_holes(rgba, im, bg):
    """Kenara bağlı olmayan, zemin renginde (nötr gri) kapalı cepleri saydam yapar; kenarları yumuşak."""
    w, h = rgba.size
    px = im.load()
    a = rgba.getchannel("A")
    ap = a.load()
    def hole(x, y):
        c = px[x, y][:3]
        return ap[x, y] == 255 and diff(c, bg) <= HOLE_TOLERANCE and max(c) - min(c) <= HOLE_NEUTRAL
    seen = bytearray(w * h)
    for sy in range(h):
        for sx in range(w):
            if seen[sy * w + sx] or not hole(sx, sy):
                continue
            comp, queue = [], deque([(sx, sy)])
            seen[sy * w + sx] = 1
            while queue:
                x, y = queue.popleft()
                comp.append((x, y))
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < w and 0 <= ny < h and not seen[ny * w + nx] and hole(nx, ny):
                        seen[ny * w + nx] = 1
                        queue.append((nx, ny))
            if len(comp) < HOLE_MIN:
                continue
            for x, y in comp:
                ap[x, y] = 0
            for x, y in comp:   # cebin kenarındaki yarı zemin renkli pikseller yarı saydam
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < w and 0 <= ny < h and ap[nx, ny] == 255:
                        d = diff(px[nx, ny][:3], bg)
                        if d <= TOLERANCE + SOFT:
                            ap[nx, ny] = int(255 * max(d - TOLERANCE, 0) / SOFT)
    rgba.putalpha(a)
    return rgba


PAPER_SCALE = 1        # --paper: zemin maskesi bu kadar küçültülerek bulunur (2 ince konturları siliyor, sıvaya sızıyordu)
PAPER_MAX_CHROMA = 40  # zemin: renk kanalları arasındaki en büyük fark (kâğıt gri, arsa kumu sıcak sarı)
PAPER_MIN_WARM = 10    # zemin: kırmızı − mavi bu aralıkta (kâğıt hafif sıcak; gölgedeki sıva ve kiremit soğuk gri,
PAPER_MAX_WARM = 36    # kum ve ahşap çok daha sıcak)
PAPER_MIN_V = 95       # zemin parlaklığı (gölgede kalan koyu taş ve çatı ayrılsın)
PAPER_MAX_V = 200      # arsanın beyazımsı kenarı zemin değildir (sınır)
PAPER_FEATHER = 1.5    # kenar yumuşatma (piksel, tam çözünürlükte)
PAPER_STD_WINDOW = 9   # doku ölçütü: bu kenarlı karede parlaklığın standart sapması
PAPER_MAX_STD = 14.0
# İkinci geçiş: arsaya yapışık koyu kâğıt lekeleri. Daha gevşek renk/doku, ama yakınında mürekkep konturu (çok koyu
# piksel) olan yere girmez (binanın parçaları konturla çevrili, lekeler değil).
PAPER2_MIN_V = 70
PAPER2_MAX_STD = 24.0
PAPER2_INK_V = 70      # bundan koyu piksel kontur sayılır
PAPER2_INK_RADIUS = 5   # zemin düz kâğıt; kiremit, taş ve ahşap çizgili (kalenin gri kiremitleri kâğıtla aynı renkte)


def _local_std(v, k):
    """Her pikselin k × k komşuluğundaki parlaklık standart sapması (numpy, toplam tablosuyla)."""
    import numpy as np
    pad = k // 2
    x = np.pad(v.astype(np.float64), pad, mode="edge")

    def box(arr):
        c = np.pad(arr.cumsum(0).cumsum(1), ((1, 0), (1, 0)))
        return (c[k:, k:] - c[:-k, k:] - c[k:, :-k] + c[:-k, :-k]) / (k * k)

    mean = box(x)
    return np.sqrt(np.maximum(box(x * x) - mean * mean, 0.0))


def remove_paper(im):
    """Lekeli kâğıt dokulu zemin (Japon binaları, 2026-12-12): kenardan başlayıp zemine benzeyen pikselleri saydam
    yapar. Zemin tek renk olmadığı için ölçüt renk (renksiz, hafif sıcak, orta parlak) ve doku (düz; kiremit, taş ve
    ahşap çizgili): numpy ile kenardan yeniden yapılandırma."""
    import numpy as np
    from PIL import ImageFilter
    w, h = im.size
    small = im.resize((w // PAPER_SCALE, h // PAPER_SCALE), Image.BILINEAR)
    smooth = small.filter(ImageFilter.GaussianBlur(0.8))
    a = np.asarray(smooth, dtype=np.int16)
    r, b = a[..., 0], a[..., 2]
    v = a.sum(axis=2) // 3
    chroma = a.max(axis=2) - a.min(axis=2)
    std = _local_std(np.asarray(small.convert("L")), PAPER_STD_WINDOW)
    cand = (chroma <= PAPER_MAX_CHROMA) & (r - b >= PAPER_MIN_WARM) & (r - b <= PAPER_MAX_WARM) \
        & (v >= PAPER_MIN_V) & (v <= PAPER_MAX_V) & (std <= PAPER_MAX_STD)
    mask = np.zeros_like(cand)
    mask[0, :] = cand[0, :]
    mask[-1, :] = cand[-1, :]
    mask[:, 0] = cand[:, 0]
    mask[:, -1] = cand[:, -1]
    while True:
        grown = mask.copy()
        grown[1:, :] |= mask[:-1, :]
        grown[:-1, :] |= mask[1:, :]
        grown[:, 1:] |= mask[:, :-1]
        grown[:, :-1] |= mask[:, 1:]
        grown &= cand
        if (grown == mask).all():
            break
        mask = grown
    ink = np.asarray(smooth.convert("L")) < PAPER2_INK_V
    near_ink = ink.copy()
    for _ in range(PAPER2_INK_RADIUS):
        grown_ink = near_ink.copy()
        grown_ink[1:, :] |= near_ink[:-1, :]
        grown_ink[:-1, :] |= near_ink[1:, :]
        grown_ink[:, 1:] |= near_ink[:, :-1]
        grown_ink[:, :-1] |= near_ink[:, 1:]
        near_ink = grown_ink
    cand2 = (chroma <= PAPER_MAX_CHROMA) & (r - b >= 0) & (r - b <= PAPER_MAX_WARM) & (v >= PAPER2_MIN_V) \
        & (v <= PAPER_MAX_V) & (std <= PAPER2_MAX_STD) & ~near_ink
    while True:
        grown = mask.copy()
        grown[1:, :] |= mask[:-1, :]
        grown[:-1, :] |= mask[1:, :]
        grown[:, 1:] |= mask[:, :-1]
        grown[:, :-1] |= mask[:, 1:]
        grown &= cand | cand2
        if (grown == mask).all():
            break
        mask = grown
    # Kâğıttaki lekeler adacık olarak kalır: yalnızca resmin ortasındaki (binanın) parçaya bağlı olanlar tutulur
    # (yarı çözünürlükte yeniden yapılandırma).
    solid = ~mask
    half = solid[::2, ::2]
    keep = np.zeros_like(half)
    hh, hw = half.shape
    keep[hh // 2 - 20:hh // 2 + 20, hw // 2 - 20:hw // 2 + 20] = half[hh // 2 - 20:hh // 2 + 20, hw // 2 - 20:hw // 2 + 20]
    while True:
        grown = keep.copy()
        grown[1:, :] |= keep[:-1, :]
        grown[:-1, :] |= keep[1:, :]
        grown[:, 1:] |= keep[:, :-1]
        grown[:, :-1] |= keep[:, 1:]
        grown &= half
        if (grown == keep).all():
            break
        keep = grown
    keep_full = np.repeat(np.repeat(keep, 2, axis=0), 2, axis=1)[:solid.shape[0], :solid.shape[1]]
    keep_full = np.pad(keep_full, ((0, solid.shape[0] - keep_full.shape[0]), (0, solid.shape[1] - keep_full.shape[1])))
    mask = mask | ~keep_full
    alpha = Image.fromarray(np.where(mask, 0, 255).astype(np.uint8)).resize((w, h), Image.BILINEAR)
    alpha = alpha.filter(ImageFilter.GaussianBlur(PAPER_FEATHER))
    out = im.convert("RGBA")
    # Yarı saydam kenarda gri hale kalmasın diye çok düşük alfa sıfırlanır.
    out.putalpha(alpha.point(lambda x: 0 if x < 24 else x))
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


def largest_island(part):
    """--islands: aşamanın en büyük bağlı parçası (arsa ve bina) kalır; yanında ayrık duran şeyler (insanlar, kopuk duman)
    saydam olur. Yarı çözünürlükte bulunur, kenar yumuşaklığı kalsın diye bir piksel genişletilir."""
    w, h = part.size
    a = part.getchannel("A")
    hw, hh = (w + 1) // 2, (h + 1) // 2
    small = a.resize((hw, hh), Image.BOX).load()
    solid = bytearray(hw * hh)
    for y in range(hh):
        for x in range(hw):
            if small[x, y] > 40:
                solid[y * hw + x] = 1
    label = [0] * (hw * hh)
    best, best_size, current = 0, 0, 0
    for start in range(hw * hh):
        if not solid[start] or label[start]:
            continue
        current += 1
        label[start] = current
        size, queue = 0, deque([start])
        while queue:
            i = queue.popleft()
            size += 1
            x, y = i % hw, i // hw
            for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                j = ny * hw + nx
                if 0 <= nx < hw and 0 <= ny < hh and solid[j] and not label[j]:
                    label[j] = current
                    queue.append(j)
        if size > best_size:
            best, best_size = current, size
    keep = bytearray(hw * hh)
    for i in range(hw * hh):
        if label[i] == best:
            x, y = i % hw, i // hw
            for nx in (x - 1, x, x + 1):
                for ny in (y - 1, y, y + 1):
                    if 0 <= nx < hw and 0 <= ny < hh:
                        keep[ny * hw + nx] = 1
    ap = a.load()
    for y in range(h):
        row = (y // 2) * hw
        for x in range(w):
            if not keep[row + x // 2]:
                ap[x, y] = 0
    out = part.copy()
    out.putalpha(a)
    return out


def component_stages(rgba):
    """--components: en büyük üç bağlı parça (yarı çözünürlükte) soldan sağa aşamalar; her aşama yalnızca kendi
    parçasını taşır (arsaların dikey izdüşümü üst üste binse de). Dönen: [(x0, x1, maske)] (maske tam boy, L)."""
    w, h = rgba.size
    hw, hh = (w + 1) // 2, (h + 1) // 2
    small = rgba.getchannel("A").resize((hw, hh), Image.BOX).load()
    label = [0] * (hw * hh)
    comps, current = [], 0
    for start in range(hw * hh):
        if label[start] or small[start % hw, start // hw] <= 128:
            continue
        current += 1
        label[start] = current
        size, sx, queue = 0, 0, deque([start])
        while queue:
            i = queue.popleft()
            x, y = i % hw, i // hw
            size += 1
            sx += x
            for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if 0 <= nx < hw and 0 <= ny < hh:
                    j = ny * hw + nx
                    if not label[j] and small[nx, ny] > 128:
                        label[j] = current
                        queue.append(j)
        comps.append((size, sx / size, current))
    comps = sorted(sorted(comps, reverse=True)[:STAGES], key=lambda c: c[1])
    stages = []
    for _, _, lab in comps:
        mask = Image.new("L", (hw, hh), 0)
        mp = mask.load()
        for i in range(hw * hh):
            if label[i] == lab:
                x, y = i % hw, i // hw
                for nx in (x - 1, x, x + 1):
                    for ny in (y - 1, y, y + 1):
                        if 0 <= nx < hw and 0 <= ny < hh:
                            mp[nx, ny] = 255
        mask = mask.resize((hw * 2, hh * 2), Image.NEAREST).crop((0, 0, w, h))
        box = mask.getbbox()
        stages.append((box[0], box[2], mask))
    return stages


# Aşamaların arsaları çizimde birbirinin arkasına giriyorsa (bağlı parça olarak ayrılamıyorsa) elle ölçülen kesim
# çizgileri: her çizgi yukarıdan aşağı (y artan) noktalar, tam çözünürlüklü ham resmin pikselinde; çizginin solu önceki
# aşama. Roma Saray (2026-12-13): 2. aşamanın arsa köşesi 1.'nin çatısının, 3.'nün arsa köşesi 2.'nin revakının arkasında.
CUTS = {
    "roma_saray": [
        [(735, 0), (735, 982), (756, 998), (756, 1015), (905, 1110), (1000, 1664)],
        [(1340, 0), (1340, 795), (1550, 935), (1550, 1000), (1640, 1065), (1700, 1664)],
    ],
}


def cut_stages(rgba, lines):
    """CUTS çizgilerine göre aşama maskeleri: [(x0, x1, maske)] (component_stages gibi)."""
    w, h = rgba.size
    stages = []
    def line_x(line, y):
        for (xa, ya), (xb, yb) in zip(line, line[1:]):
            if ya <= y <= yb:
                return xa + (xb - xa) * (y - ya) / max(yb - ya, 1)
        return line[-1][0]
    for i in range(len(lines) + 1):
        mask = Image.new("L", (w, h), 0)
        mp = mask.load()
        for y in range(h):
            left = line_x(lines[i - 1], y) if i > 0 else -1
            right = line_x(lines[i], y) if i < len(lines) else w
            for x in range(max(int(left) + 1, 0), min(int(right) + 1, w)):
                mp[x, y] = 255
        from PIL import ImageChops
        box = ImageChops.multiply(rgba.getchannel("A"), mask).getbbox()
        stages.append((box[0], box[2], mask))
    return stages


def convert(name, hd=False, holes=False, single=False, paper=False, islands=False, shadow=0, components=False,
            stage_mode=False):
    # İnsanları silinmiş "_temiz" sürüm (Gemini düzenlemesi, GEMINI_PROMPTLARI §9) varsa o kullanılır.
    candidates = ["bina_%s%s.%s" % (name, suffix, ext) for suffix in ("_temiz", "") for ext in ("png", "jpg", "jpeg")]
    # Mahalle evleri (GEMINI_PROMPTLARI §11): ev_osm_1 → osm_ev1 (üç ev → ev1_1..3); aşamalar gibi kesilir.
    if name in ALIASES:
        candidates = ["%s.%s" % (ALIASES[name], ext) for ext in ("png", "jpg", "jpeg")]
    path = next((gemini_yol.path(c) for c in candidates if os.path.exists(gemini_yol.path(c))), None)
    if path is None:
        print("%s: art/gemini/bina_%s.png/.jpg yok" % (name, name))
        return
    civ, building = name.split("_", 1)
    civ = CIV_DIRS.get(civ, civ)
    # --stage: resimde tek aşama var ve adının sonu aşamayı söyler (japon_kisla_1 → kisla_1.png; GEMINI_PROMPTLARI §15.3)
    only_stage = 0
    if stage_mode:
        building, digit = building.rsplit("_", 1)
        only_stage = int(digit)
        single = True
    im = Image.open(path).convert("RGB")
    bg = background(im)
    rgba = remove_paper(im) if paper else remove_background(im, bg, shadow)
    if holes:
        rgba = remove_holes(rgba, im, bg)
    masks = None
    if name in CUTS or components:
        stages = cut_stages(rgba, CUTS[name]) if name in CUTS else component_stages(rgba)
        runs = [[x0, x1] for x0, x1, _ in stages]
        masks = [m for _, _, m in stages]
    else:
        runs = stage_columns(rgba) if not single else [[rgba.getbbox()[0], rgba.getbbox()[2]]] * STAGES
    if len(runs) != STAGES:
        print("%s: %d aşama bulundu (%d bekleniyordu), atlandı" % (name, len(runs), STAGES))
        return
    folder = civ + ("_hd" if hd else "")
    os.makedirs(os.path.join(OUT, folder), exist_ok=True)
    for stage, (x0, x1) in enumerate(runs, 1):
        if only_stage and stage != only_stage:
            continue
        source = rgba
        if masks is not None:
            source = rgba.copy()
            from PIL import ImageChops
            source.putalpha(ImageChops.multiply(rgba.getchannel("A"), masks[stage - 1]))
        part = source.crop((x0, 0, x1, rgba.size[1]))
        if islands:
            part = largest_island(part)
        part = main_rows(part.crop(part.getbbox()))
        side = HD_MAX_SIDE if hd else MAX_SIDE
        part.thumbnail((side, side), Image.LANCZOS)
        target = os.path.join(OUT, folder, "%s_%d.png" % (building, stage))
        part.save(target, optimize=True)
        print("%s -> %s %s" % (name, os.path.relpath(target, ROOT), part.size))


def main():
    args = [a for a in sys.argv[1:] if a not in ("--hd", "--holes", "--single", "--paper", "--islands", "--components",
                                                 "--stage", "--cool")
            and not a.startswith("--shadow")]
    shadow = 0
    for a in sys.argv[1:]:
        if a.startswith("--shadow"):
            shadow = int(a.split("=", 1)[1]) if "=" in a else SHADOW_DEPTH
    components = "--components" in sys.argv[1:]
    islands = "--islands" in sys.argv[1:]
    paper = "--paper" in sys.argv[1:]
    hd = "--hd" in sys.argv[1:]
    holes = "--holes" in sys.argv[1:]
    single = "--single" in sys.argv[1:]
    stage_mode = "--stage" in sys.argv[1:]
    global cool_shadow
    cool_shadow = "--cool" in sys.argv[1:]
    names = args or sorted({os.path.splitext(f)[0][5:].replace("_temiz", "") for f in gemini_yol.names()
                            if f.startswith("bina_") and os.path.splitext(f)[1] in (".png", ".jpg", ".jpeg")})
    for name in names:
        convert(name, hd, holes, single, paper, islands, shadow, components, stage_mode)


if __name__ == "__main__":
    main()
