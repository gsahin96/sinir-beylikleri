"""Oyun içi arayüz dokuları (Görkem'in isteği, 2026-12-13; oyuna dahil değil).

Örnek: art/gemini/oyun içi görsel örnek.jpeg (2720×1530; Görkem'in Gemini'ye yeniden çizdirdiği oyun ekranı).
Oyunda 1920 genişliğe göre ölçeklenir (SCALE). Çıktılar assets/ui/ altında:

Örnekten kesilenler:
  - panel.png: tahta çerçeveli, köşeleri pirinç parşömen panel (dokuz parça; sağ panelin sol üst köşesi, yazısız
    kenar dilimleri; sağ köşeler aynalanır, çünkü örnekte sağ üstte kapatma düğmesi var).
  - ust_cubuk.png: üst çubuk (üstte süslü şerit, altında tahta); yatayda süsün bir periyodu, döşenir.
Çizilenler (örnekten ölçülen renklerle, 4 kat büyük çizilip küçültülür):
  - kutu.png / kutu_koyu.png: ince kahverengi kenarlı parşömen kutu (kaynak kutuları, kartlar, giriş alanları).
  - sekme.png / sekme_acik.png / sekme_secili.png: sekme ve seçenek düğmeleri (seçili: kırmızı, altın kenar).
  - tomar.png / tomar_acik.png / tomar_secili.png: kurulum seçenekleri için iki ucu kıvrık parşömen tomarı (Görkem'in
    örneği; seçili kırmızı).
  - dugme.png / dugme_acik.png / dugme_basili.png: tahta çerçeveli parşömen düğme (Ayarlar, Hız gibi).
  - dugme_vurgu.png / _acik / _basili: aynı çerçevede kırmızı yüz, içte altın çizgi ("Ödülü al" gibi öne çıkan
    eylemler; Görkem 2026-12-13: parşömen düğmeler arasında sönük kalıyordu).

Kullanım: python tools/oyun_ici_arayuz.py
"""
import gemini_yol
from pathlib import Path

from PIL import Image, ImageDraw, ImageStat

ROOT = Path(__file__).resolve().parent.parent
REF = Path(gemini_yol.path("oyun içi görsel örnek.jpeg"))
UI = ROOT / "assets" / "ui"
SCALE = 1920 / 2720
SS = 4   # çizimde süper örnekleme

# Panel (örnekte sağ paneldeki rehber kartı): dış sol üst köşe, köşe boyu, yazısız dilimler.
PANEL_CORNER = (2182, 178)
C = 44
PANEL_TOP = (2560, 178, 2600, 178 + C)
PANEL_LEFT = (2182, 230, 2182 + C, 250)
PANEL_CENTER = (2560, 250, 2630, 290)
# Köşe parçasında "REHBER" yazısının ilk harfinin düştüğü bölge (köşeye göre); üst kenar diliminin aynı yerdeki
# parşömeniyle örtülür (çerçeveden aynı uzaklıkta olduğu için tonu tutar).
LETTER = (30, 34)
PARCHMENT_INSET = 14   # bundan içerideki parşömen pikselleri tek tona çekilir (çerçeve dışarıda kalır)
# Üst çubuk: süslü şerit ve temiz tahta sütunu.
STRIP = (0, 0, 2720, 36)
WOOD = (2698, 36, 2716, 168)

# Örnekten ölçülen renkler.
PARCHMENT = (236, 222, 195)
PARCHMENT_DARK = (222, 201, 160)
INK_BORDER = (110, 84, 52)
SOFT_BORDER = (180, 157, 125)
RED = (152, 52, 36)
RED_DARK = (112, 34, 24)
GOLD = (205, 160, 82)
GOLD_DARK = (92, 58, 18)
WOOD_FRAME = (92, 62, 40)


def _scaled(img):
    return img.resize((max(1, round(img.width * SCALE)), max(1, round(img.height * SCALE))), Image.LANCZOS)


def panel(ref):
    x0, y0 = PANEL_CORNER
    corner = ref.crop((x0, y0, x0 + C, y0 + C))
    top = ref.crop(PANEL_TOP)
    lx, ly = LETTER
    corner.paste(top.crop((0, ly, C - lx, C)), (lx, ly))
    left = ref.crop(PANEL_LEFT).resize((C, 40), Image.LANCZOS)
    center = ref.crop(PANEL_CENTER).resize((40, 40), Image.LANCZOS)
    size = C * 2 + 40
    out = Image.new("RGB", (size, size))
    flip_h, flip_v = Image.Transpose.FLIP_LEFT_RIGHT, Image.Transpose.FLIP_TOP_BOTTOM
    out.paste(corner, (0, 0))
    out.paste(corner.transpose(flip_h), (C + 40, 0))
    out.paste(corner.transpose(flip_v), (0, C + 40))
    out.paste(corner.transpose(flip_h).transpose(flip_v), (C + 40, C + 40))
    out.paste(top, (C, 0))
    out.paste(top.transpose(flip_v), (C, C + 40))
    out.paste(left, (0, C))
    out.paste(left.transpose(flip_h), (C + 40, C))
    out.paste(center, (C, C))
    # Örnekteki parşömen kenara doğru koyulaşıyor: dokuz parça gerilince köşe ve kenar parçaları arasında basamak
    # kalıyordu. Çerçevenin içindeki parşömen (açık ve mavisi yüksek pikseller; pirinç sarı, tahta koyu) tek tona
    # çekilir.
    fill = tuple(round(v) for v in ImageStat.Stat(center).mean[:3])
    px = out.load()
    for y in range(PARCHMENT_INSET, size - PARCHMENT_INSET):
        for x in range(PARCHMENT_INSET, size - PARCHMENT_INSET):
            r, g, b = px[x, y]
            if r > 180 and b > 135 and r - b < 70:
                px[x, y] = fill
    return _scaled(out)


def _period(strip):
    """Süslü şeridin yatay tekrar boyu (piksel): 80–260 arasında kendine en çok benzeyen kaydırma."""
    g = strip.convert("L")
    w, h = g.size
    px = g.load()
    best, best_p = None, 120
    for p in range(80, 261):
        diff = 0
        for y in range(4, h - 4, 3):
            for x in range(400, 1400, 7):
                diff += abs(px[x, y] - px[x + p, y])
        if best is None or diff < best:
            best, best_p = diff, p
    return best_p


def top_bar(ref):
    strip = ref.crop(STRIP)
    p = _period(strip)
    tile = strip.crop((600, 0, 600 + p, strip.height))
    wood = ref.crop(WOOD).resize((p, WOOD[3] - WOOD[1]), Image.LANCZOS)
    out = Image.new("RGB", (p, tile.height + wood.height))
    out.paste(tile, (0, 0))
    out.paste(wood, (0, tile.height))
    return _scaled(out), p


def _canvas(w, h):
    return Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))


def _down(img):
    return img.resize((img.width // SS, img.height // SS), Image.LANCZOS)


def _vertical_gradient(w, h, top, bottom):
    g = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(g)
    for y in range(h):
        t = y / max(1, h - 1)
        d.line([(0, y), (w, y)], fill=tuple(round(top[i] + (bottom[i] - top[i]) * t) for i in range(3)) + (255,))
    return g


def _rounded(w, h, radius, fill_top, fill_bottom, border, border_w, inner=None):
    """Dikey geçişli, kenarlı kutu; radius 0 köşeli (Görkem 2026-12-13: köşe yuvarlatması yok). 4 kat büyük çizilir."""
    img = _canvas(w, h)
    W, H, r, bw = w * SS, h * SS, radius * SS, round(border_w * SS)
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, W - 1, H - 1], r, fill=255)
    img.paste(Image.new("RGBA", (W, H), border + (255,)), (0, 0), mask)
    inner_mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(inner_mask).rounded_rectangle([bw, bw, W - 1 - bw, H - 1 - bw], max(0, r - bw), fill=255)
    img.paste(_vertical_gradient(W, H, fill_top, fill_bottom), (0, 0), inner_mask)
    if inner is not None:
        d = ImageDraw.Draw(img)
        o = bw + SS * 2
        d.rounded_rectangle([o, o, W - 1 - o, H - 1 - o], max(0, r - o), outline=inner + (150,), width=SS)
    return _down(img)


def tab(kind):
    if kind == "secili":
        return _rounded(48, 40, 0, (176, 66, 44), RED_DARK, GOLD_DARK, 1.2, inner=GOLD)
    top = (246, 236, 214) if kind == "acik" else PARCHMENT
    return _rounded(48, 40, 0, top, PARCHMENT_DARK, INK_BORDER, 1.6, inner=(250, 242, 222))


def box(dark=False):
    if dark:
        return _rounded(36, 36, 0, (226, 210, 176), (217, 199, 162), SOFT_BORDER, 1.2)
    return _rounded(36, 36, 0, (243, 232, 208), (229, 213, 180), (150, 120, 82), 1.4)


def framed_button(kind):
    """Tahta çerçeveli parşömen düğme (örnekte Hız ve Ayarlar)."""
    face = {"normal": (PARCHMENT, PARCHMENT_DARK), "acik": ((248, 238, 216), (232, 214, 178)),
            "basili": (PARCHMENT_DARK, (206, 184, 142)),
            "vurgu": ((176, 66, 44), RED_DARK), "vurgu_acik": ((198, 82, 56), (132, 42, 30)),
            "vurgu_basili": (RED_DARK, (90, 26, 18))}[kind]
    img = _canvas(48, 40)
    W, H = img.size
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, W - 1, H - 1], fill=WOOD_FRAME + (255,))
    d.rectangle([SS, SS, W - 1 - SS, H - 1 - SS], outline=(140, 100, 64, 255), width=SS)
    f = 4 * SS
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).rectangle([f, f, W - 1 - f, H - 1 - f], fill=255)
    img.paste(_vertical_gradient(W, H, face[0], face[1]), (0, 0), mask)
    if kind.startswith("vurgu"):
        o = f + SS * 2
        d.rectangle([o, o, W - 1 - o, H - 1 - o], outline=GOLD + (220,), width=SS)
    return _down(img)


def scroll(kind):
    """İki ucu kıvrık parşömen tomarı (yatay; uçlarda dikey rulo)."""
    w, h = 64, 44
    roll = 11           # rulo genişliği (1×)
    img = _canvas(w, h)
    W, H, R = w * SS, h * SS, roll * SS
    if kind == "secili":
        body_top, body_bottom, edge, roll_light, roll_dark, line = (180, 66, 44), RED_DARK, GOLD_DARK, (214, 168, 92), \
            (120, 74, 28), GOLD
    else:
        lift = (8, 8, 10) if kind == "acik" else (0, 0, 0)
        body_top = tuple(min(255, PARCHMENT[i] + lift[i]) for i in range(3))
        body_bottom = tuple(min(255, PARCHMENT_DARK[i] + lift[i]) for i in range(3))
        edge, roll_light, roll_dark, line = INK_BORDER, (248, 238, 214), (176, 150, 108), None
    d = ImageDraw.Draw(img)
    # Gövde: rulolar arasında, üstten ve alttan biraz içeride.
    by0, by1 = round(H * 0.12), round(H * 0.88)
    body = Image.new("L", (W, H), 0)
    ImageDraw.Draw(body).rectangle([R // 2, by0, W - 1 - R // 2, by1], fill=255)
    d.rectangle([R // 2 - SS, by0 - SS, W - R // 2 + SS, by1 + SS], fill=edge + (255,))
    img.paste(_vertical_gradient(W, H, body_top, body_bottom), (0, 0), body)
    if line is not None:
        d.rectangle([R // 2 + SS * 2, by0 + SS * 2, W - 1 - R // 2 - SS * 2, by1 - SS * 2], outline=line + (200,),
                    width=SS)
    # Rulolar: tam yükseklikte, yuvarlak uçlu dikey silindir; ortası açık, kenarları koyu.
    for x0 in (0, W - R):
        cyl = Image.new("RGBA", (R, H), (0, 0, 0, 0))
        cd = ImageDraw.Draw(cyl)
        for x in range(R):
            t = abs((x + 0.5) / R - 0.4) / 0.6     # ışık soldan biraz içeride
            c = tuple(round(roll_light[i] + (roll_dark[i] - roll_light[i]) * min(1.0, t)) for i in range(3))
            cd.line([(x, 0), (x, H)], fill=c + (255,))
        m = Image.new("L", (R, H), 0)
        ImageDraw.Draw(m).rounded_rectangle([0, 0, R - 1, H - 1], R // 2, fill=255)
        outline = Image.new("RGBA", (R, H), (0, 0, 0, 0))
        ImageDraw.Draw(outline).rounded_rectangle([0, 0, R - 1, H - 1], R // 2, outline=edge + (255,), width=SS)
        cyl.alpha_composite(outline)
        img.paste(cyl, (x0, 0), m)
        # Rulonun iç kıvrımı: gövdeye bakan yanda ince koyu çizgi.
        xi = x0 + R - SS * 2 if x0 == 0 else x0 + SS
        d.line([(xi, H * 0.18), (xi, H * 0.82)], fill=roll_dark + (255,), width=SS)
    return _down(img)


def _save(img, name):
    path = UI / name
    img.save(path, optimize=True)
    print("yazıldı:", path.relative_to(ROOT), img.size)


def main():
    ref = Image.open(REF).convert("RGB")
    _save(panel(ref), "panel.png")
    bar, period = top_bar(ref)
    _save(bar, "ust_cubuk.png")
    print("süs periyodu (örnek pikseli):", period)
    for kind, suffix in (("normal", ""), ("acik", "_acik"), ("secili", "_secili")):
        _save(tab(kind), "sekme%s.png" % suffix)
        _save(scroll(kind), "tomar%s.png" % suffix)
    _save(box(), "kutu.png")
    _save(box(dark=True), "kutu_koyu.png")
    for kind, suffix in (("normal", ""), ("acik", "_acik"), ("basili", "_basili"), ("vurgu", "_vurgu"),
                         ("vurgu_acik", "_vurgu_acik"), ("vurgu_basili", "_vurgu_basili")):
        _save(framed_button(kind), "dugme%s.png" % suffix)


if __name__ == "__main__":
    main()
