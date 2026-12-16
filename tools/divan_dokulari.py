"""Divan masası dokuları (Görkem'in isteği, 2026-12-16; örnek art/gemini/kitap_tasarim_fikri_raporlar.jpeg; oyuna dahil
değil). Raporlar sayfası beyin divan masası gibi: rapor türleri tahta bölmeler, raporlar etiketli tomarlar, okunan
rapor masada açılmış tomar. Gemini'den temiz nesne çizimleri gelene kadar kodla çizilir (GEMINI_PROMPTLARI §22).

Çıktılar assets/ui/ altında:
  - bolme_bos.png, bolme_az.png, bolme_cok.png: önden bakılan tahta bölme kutusu (boş, birkaç tomar, dolu); altta
    yazı için açık renk levha.
  - tomar_muhurlu.png, tomar_okunmus.png: masadaki yatay tomar (okunmamış: kırmızı mum mühürlü kurdele; okunmuş: mühürsüz;
    kurdele solda, sağında yazı için yer).
  - tomar_sayfa.png: açılmış tomar (dokuz parça; solda ve sağda tahta merdane, pirinç topuzlar).

Kullanım: python tools/divan_dokulari.py
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
UI = ROOT / "assets" / "ui"
SS = 3   # süper örnekleme
RNG = np.random.default_rng(1299)

WOOD = (112, 72, 42)
WOOD_DARK = (64, 38, 22)
WOOD_LIGHT = (156, 110, 68)
PAPER = (238, 226, 196)
PAPER_SHADE = (196, 178, 140)
BRASS = (198, 158, 84)
BRASS_DARK = (122, 90, 42)
WAX = (150, 28, 26)
RIBBONS = [(150, 34, 30), (46, 86, 130), (70, 110, 60), (170, 130, 50)]


def grain(img, amount=14, scale=2):
    """Ahşap/kâğıt dokusu: yatay gürültü çizgileri."""
    w, h = img.size
    small = RNG.random((max(1, h // scale), max(1, w // (scale * 12))))
    n = Image.fromarray((small * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
    arr = np.asarray(img).astype(np.float32)
    noise = (np.asarray(n, dtype=np.float32) / 255.0 - 0.5) * amount
    arr[..., :3] += noise[..., None]
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))


def scroll_roll(d, x0, y0, x1, y1, ribbon=None, seal=False, ribbon_at=0.5):
    """Yatay sarılı tomar: krem silindir (üstten ışık), uçlarda koyu kenar ve topuz; kurdele `ribbon_at` oranında."""
    h = y1 - y0
    for i in range(h):
        t = i / max(h - 1, 1)
        shade = 0.72 + 0.4 * (1.0 - abs(t - 0.35) * 1.6)
        col = tuple(int(min(255, c * shade)) for c in PAPER)
        d.line([(x0, y0 + i), (x1, y0 + i)], fill=col)
    d.ellipse([x0 - h * 0.22, y0, x0 + h * 0.22, y1], fill=PAPER_SHADE, outline=WOOD_DARK, width=SS)
    d.ellipse([x1 - h * 0.22, y0, x1 + h * 0.22, y1], fill=PAPER, outline=WOOD_DARK, width=SS)
    d.ellipse([x1 - h * 0.09, y0 + h * 0.3, x1 + h * 0.09, y1 - h * 0.3], fill=PAPER_SHADE)
    if ribbon is not None:
        cx = int(x0 + (x1 - x0) * ribbon_at)
        d.rectangle([cx - h * 0.18, y0 - 1, cx + h * 0.18, y1 + 1], fill=ribbon)
        if seal:
            r = h * 0.42
            d.ellipse([cx - r, (y0 + y1) / 2 - r, cx + r, (y0 + y1) / 2 + r], fill=WAX, outline=(96, 16, 14), width=SS)
            r2 = r * 0.55
            d.ellipse([cx - r2, (y0 + y1) / 2 - r2, cx + r2, (y0 + y1) / 2 + r2], outline=(190, 70, 60), width=SS)


def compartment(name, fill):
    """Önden bakılan tahta bölme kutusu (380 × 300): arka duvar, 4 × 2 göz, tomarlar, altta levha."""
    W, H = 380 * SS, 300 * SS
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Gövde: arka (koyu) ve çerçeve.
    d.rounded_rectangle([10 * SS, 20 * SS, W - 10 * SS, H - 10 * SS], radius=10 * SS, fill=WOOD, outline=WOOD_DARK,
                        width=4 * SS)
    inner = [26 * SS, 34 * SS, W - 26 * SS, H - 90 * SS]
    d.rectangle(inner, fill=(46, 28, 18))
    cols, rows = 4, 2
    cw = (inner[2] - inner[0]) / cols
    rh = (inner[3] - inner[1]) / rows
    slots = [(c, r) for r in range(rows) for c in range(cols)]
    filled = {"bos": 0, "az": 3, "cok": 8}[fill]
    order = [5, 2, 6, 1, 4, 7, 0, 3]
    for k in order[:filled]:
        c, r = slots[k]
        x0 = inner[0] + c * cw + 8 * SS
        y0 = inner[1] + r * rh + rh * 0.3
        # Göze konmuş tomar: önden görülen yuvarlak uç + kurdele.
        rr = min(cw, rh) * 0.34
        cx, cy = inner[0] + (c + 0.5) * cw, inner[1] + (r + 0.55) * rh
        d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=PAPER, outline=WOOD_DARK, width=2 * SS)
        d.ellipse([cx - rr * 0.45, cy - rr * 0.45, cx + rr * 0.45, cy + rr * 0.45], fill=PAPER_SHADE)
        ribbon = RIBBONS[k % len(RIBBONS)]
        d.arc([cx - rr * 1.05, cy - rr * 1.05, cx + rr * 1.05, cy + rr * 1.05], 200, 340, fill=ribbon, width=4 * SS)
    # Gözlerin bölmeleri.
    for c in range(1, cols):
        x = inner[0] + c * cw
        d.rectangle([x - 4 * SS, inner[1], x + 4 * SS, inner[3]], fill=WOOD_LIGHT, outline=WOOD_DARK, width=SS)
    y = inner[1] + rh
    d.rectangle([inner[0], y - 4 * SS, inner[2], y + 4 * SS], fill=WOOD_LIGHT, outline=WOOD_DARK, width=SS)
    if filled >= 8:   # dolu: üstüne taşan tomarlar
        scroll_roll(d, 70 * SS, 8 * SS, 230 * SS, 34 * SS, RIBBONS[0], False)
        scroll_roll(d, 190 * SS, 2 * SS, 330 * SS, 26 * SS, RIBBONS[1], False)
    # Ön kenar ve levha (yazı buraya).
    d.rectangle([14 * SS, H - 92 * SS, W - 14 * SS, H - 14 * SS], fill=WOOD, outline=WOOD_DARK, width=3 * SS)
    d.rounded_rectangle([70 * SS, H - 80 * SS, W - 70 * SS, H - 26 * SS], radius=8 * SS, fill=(222, 204, 166),
                        outline=WOOD_DARK, width=3 * SS)
    for px in (82, W // SS - 82):
        d.ellipse([px * SS - 4 * SS, (H // SS - 53) * SS - 4 * SS, px * SS + 4 * SS, (H // SS - 53) * SS + 4 * SS],
                  fill=BRASS, outline=BRASS_DARK, width=SS)
    img = grain(img, 10)
    img = img.resize((W // SS, H // SS), Image.LANCZOS)
    img.save(UI / name)


def scroll_item(name, seal):
    """Masadaki yatay tomar (440 × 96): gölge, silindir, kurdele, isteğe bağlı mühür."""
    W, H = 440 * SS, 96 * SS
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle([30 * SS, 40 * SS, W - 18 * SS, H - 8 * SS], radius=20 * SS,
                                             fill=(0, 0, 0, 110))
    img.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(8 * SS)))
    d = ImageDraw.Draw(img)
    scroll_roll(d, 34 * SS, 18 * SS, W - 34 * SS, H - 22 * SS, RIBBONS[0] if seal else (120, 96, 64), seal, 0.09)
    img = grain(img, 8)
    img.resize((W // SS, H // SS), Image.LANCZOS).save(UI / name)


def sheet():
    """Açılmış tomar (900 × 640; dokuz parça payları sol/sağ 74, üst/alt 34): parşömen, iki yanda merdane."""
    W, H = 900 * SS, 640 * SS
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rod = 46 * SS
    # Parşömen: hafif sararmış, kenarlara doğru koyulaşan.
    paper = np.zeros((H, W, 4), dtype=np.float32)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    left, right = rod * 0.9, W - rod * 0.9
    top, bottom = 22 * SS, H - 22 * SS
    inside = (xx > left) & (xx < right) & (yy > top) & (yy < bottom)
    dx = np.minimum(xx - left, right - xx)
    curl = np.clip(1.0 - dx / (60 * SS), 0, 1)
    edge = np.clip(1.0 - np.minimum(yy - top, bottom - yy) / (40 * SS), 0, 1)
    shade = 1.0 - curl * 0.28 - edge * 0.08
    noise = RNG.random((H // (8 * SS) + 1, W // (8 * SS) + 1))
    n = np.asarray(Image.fromarray((noise * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC),
                   dtype=np.float32) / 255.0
    for c in range(3):
        paper[..., c] = (PAPER[c] - 6 + n * 9) * shade
    paper[..., 3] = np.where(inside, 255, 0)
    img = Image.fromarray(np.clip(paper, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(img)
    # Merdaneler: dikey silindir (yandan ışık), uçlarda pirinç topuz.
    for x0 in (0, W - rod):
        for i in range(rod):
            t = i / (rod - 1)
            s = 0.55 + 0.6 * (1.0 - abs(t - 0.4) * 1.5)
            col = tuple(int(min(255, c * s)) for c in WOOD)
            d.line([(x0 + i, 18 * SS), (x0 + i, H - 18 * SS)], fill=col)
        d.ellipse([x0 - 4 * SS, 0, x0 + rod + 4 * SS, 30 * SS], fill=BRASS, outline=BRASS_DARK, width=2 * SS)
        d.ellipse([x0 - 4 * SS, H - 30 * SS, x0 + rod + 4 * SS, H], fill=BRASS, outline=BRASS_DARK, width=2 * SS)
    img = grain(img, 6)
    img.resize((W // SS, H // SS), Image.LANCZOS).save(UI / "tomar_sayfa.png")


if __name__ == "__main__":
    for kind in ("bos", "az", "cok"):
        compartment("bolme_%s.png" % kind, kind)
    scroll_item("tomar_muhurlu.png", True)
    scroll_item("tomar_okunmus.png", False)
    sheet()
    print("divan dokuları yazıldı:", UI)
