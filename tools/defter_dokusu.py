"""Defter görünümü dokuları (Görkem'in isteği, 2026-12-16; örnek art/gemini/kitap_tasarim_fikri.jpeg; oyuna dahil değil).

Ordu ve öteki sayfalar masadaki açık bir defter gibi görünsün diye:
  - defter.png: açık defter (deri kapak, pirinç köşeler, sayfa kenarları, iki krem sayfa, ortada sırt gölgesi); dokuz
    parça olarak gerilir (kenar payları DEFTER_MARGIN).
  - masa.jpg: koyu ceviz masa (tahta tahtalar, damar, kenarlarda karartma); sayfa açıkken arkada.
Kodla çizilir (numpy + PIL); Gemini'den temiz bir masa ve defter çizimi gelince onun yerine kesilebilir.

Kullanım: python tools/defter_dokusu.py
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
UI = ROOT / "assets" / "ui"
RNG = np.random.default_rng(1453)

# Defter: boyut ve dokuz parça payları (sol, üst, sağ, alt); içerik payları ui_skin.gd'de.
W, H = 1240, 860
COVER = 26          # deri kapağın görünen kalınlığı
STACK = 14          # sayfa kenarı katmanları
DEFTER_MARGIN = (64, 56, 64, 64)


def noise(h, w, scale, amount):
    """Yumuşak gürültü: küçük rastgele dizi büyütülüp bulanıklaştırılır."""
    small = RNG.random((max(1, h // scale), max(1, w // scale)))
    img = Image.fromarray((small * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
    return (np.asarray(img, dtype=np.float32) / 255.0 - 0.5) * amount


def defter():
    img = np.zeros((H, W, 4), dtype=np.float32)
    yy, xx = np.mgrid[0:H, 0:W]
    # Deri kapak: koyu kahverengi, gürültü ve kenara doğru kararma.
    leather = np.array([62, 36, 22], dtype=np.float32)
    grain = noise(H, W, 3, 26) + noise(H, W, 40, 30)
    edge = np.minimum(np.minimum(xx, W - 1 - xx), np.minimum(yy, H - 1 - yy)).astype(np.float32)
    shade = np.clip(edge / 18.0, 0.0, 1.0) * 0.35 + 0.65
    for c in range(3):
        img[..., c] = (leather[c] + grain) * shade
    img[..., 3] = 255
    # Yuvarlak köşeler (saydam).
    r = 18
    for cy, cx in [(r, r), (r, W - 1 - r), (H - 1 - r, r), (H - 1 - r, W - 1 - r)]:
        corner = ((yy < r) if cy == r else (yy > H - 1 - r)) & ((xx < r) if cx == r else (xx > W - 1 - r))
        out = corner & (((yy - cy) ** 2 + (xx - cx) ** 2) > r * r)
        img[out, 3] = 0
    # Sayfa kenarları (katman katman krem çizgiler, alta ve yanlara).
    page_color = np.array([239, 227, 198], dtype=np.float32)
    for k in range(STACK, 0, -1):
        tone = page_color * (0.78 + 0.22 * (STACK - k) / STACK) - (6 if k % 2 else 0)
        x0, y0, x1, y1 = COVER - 4 + k // 3, COVER + k // 4, W - COVER + 4 - k // 3, H - COVER + k
        img[y0:y1, x0:x1, :3] = tone
    # İki sayfa: krem, kâğıt gürültüsü, dış kenara doğru hafif sararma, ortada sırt gölgesi.
    x0, y0, x1, y1 = COVER + 6, COVER + 2, W - COVER - 6, H - COVER - STACK // 2
    ph, pw = y1 - y0, x1 - x0
    paper = noise(ph, pw, 2, 9) + noise(ph, pw, 60, 8)
    px = np.arange(pw, dtype=np.float32)[None, :]
    py = np.arange(ph, dtype=np.float32)[:, None]
    mid = pw / 2.0
    spine = np.exp(-((px - mid) / 34.0) ** 2) * 0.32 + np.exp(-((px - mid) / 110.0) ** 2) * 0.10
    outer = np.clip(1.0 - np.minimum(px, pw - 1 - px) / 70.0, 0.0, 1.0) * 0.07
    vert = np.clip(1.0 - np.minimum(py, ph - 1 - py) / 40.0, 0.0, 1.0) * 0.05
    dark = 1.0 - spine - outer - vert
    yellow = np.array([0.0, 6.0, 22.0], dtype=np.float32)
    for c in range(3):
        img[y0:y1, x0:x1, c] = (page_color[c] + paper - yellow[c] * (outer + vert) * 6.0) * dark
    # Sırt çizgisi.
    sx = int(x0 + mid)
    img[y0:y1, sx - 1:sx + 1, :3] *= 0.6
    out = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).convert("RGBA")
    d = ImageDraw.Draw(out)
    # Kapakta dikiş çizgisi ve pirinç köşe levhaları.
    stitch = (150, 110, 70, 200)
    for i in range(14, W - 14, 12):
        d.line([(i, 9), (i + 6, 9)], fill=stitch, width=2)
        d.line([(i, H - 10), (i + 6, H - 10)], fill=stitch, width=2)
    for i in range(14, H - 14, 12):
        d.line([(9, i), (9, i + 6)], fill=stitch, width=2)
        d.line([(W - 10, i), (W - 10, i + 6)], fill=stitch, width=2)
    brass, brass_dark = (196, 156, 82, 255), (120, 88, 40, 255)
    for cx, cy, sx_, sy_ in [(0, 0, 1, 1), (W, 0, -1, 1), (0, H, 1, -1), (W, H, -1, -1)]:
        pts = [(cx, cy), (cx + sx_ * 46, cy), (cx, cy + sy_ * 46)]
        d.polygon(pts, fill=brass, outline=brass_dark)
        d.ellipse([cx + sx_ * 12 - 3, cy + sy_ * 12 - 3, cx + sx_ * 12 + 3, cy + sy_ * 12 + 3], fill=brass_dark)
    out.save(UI / "defter.png")
    print("defter.png", out.size, "payları", DEFTER_MARGIN)


def masa():
    w, h = 1920, 1080
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    base = np.array([74, 47, 29], dtype=np.float32)
    plank_h = 150
    plank = (yy // plank_h).astype(int)
    img = np.zeros((h, w, 3), dtype=np.float32)
    tone = 1.0 + (RNG.random(plank.max() + 1) - 0.5) * 0.18
    grain = noise(h, w * 1, 1, 0)  # yer tutucu
    # Damar: tahta boyunca uzanan, gürültüyle bükülmüş çizgiler.
    warp = noise(h, w, 90, 60)
    stripes = np.sin((yy + warp) * 0.55 + plank * 1.7) * 0.5 + 0.5
    fine = noise(h, w, 2, 0.35)
    knots = noise(h, w, 160, 1.0)
    for c in range(3):
        img[..., c] = base[c] * tone[plank] * (0.82 + 0.18 * stripes + fine + knots * 0.15)
    seam = (yy % plank_h) < 3
    img[seam] *= 0.45
    # Kenarlarda karartma (mum ışığı ortada).
    cx, cy = w * 0.45, h * 0.5
    dist = np.sqrt(((xx - cx) / w) ** 2 + ((yy - cy) / h) ** 2)
    img *= np.clip(1.15 - dist * 1.1, 0.35, 1.0)[..., None]
    out = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.6))
    out.save(UI / "masa.jpg", quality=88)
    print("masa.jpg", out.size)


if __name__ == "__main__":
    defter()
    masa()
