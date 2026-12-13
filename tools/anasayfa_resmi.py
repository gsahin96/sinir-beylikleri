"""Anasayfa görselleri (Görkem'in isteği, 2026-12-13).

1. Arka plan: art/gemini/anasayfa_arka_plan.jpeg (taş salon, harita masası; Görkem'in boş olarak verdiği resim)
   1920×1080'e boyutlandırılır → assets/ui/anasayfa.jpg.
2. Stil, Görkem'in örneğinden (art/gemini/kayıtlı_oyunlar_menüsü_örnek_görsel.jpeg; 2801×1472):
   - assets/ui/parsomen_kart.png: tahta çerçeveli, köşeleri demirli parşömen kart. Örnekteki başlık, yazılar,
     çizgiler ve "Geri" düğmesi silinir (medyan süzgeciyle; köşe süsleri korunur); Godot'da
     StyleBoxTexture ile kenarlar korunarak gerilir (TitleScreen.CARD_TEXTURE_MARGIN).
   - assets/ui/tahta_dugme.png ve tahta_dugme_acik.png: menünün tahta düğmeleri (normal / üstüne gelince), yazısız:
     sol başlık + yazının olmadığı orta tahta + sağ başlık.

Kullanım: python tools/anasayfa_resmi.py
"""
import gemini_yol
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
GEMINI = ROOT / "art" / "gemini"
UI = ROOT / "assets" / "ui"
BACKGROUND = Path(gemini_yol.path("anasayfa_arka_plan.jpeg"))
SAMPLE = Path(gemini_yol.path("kayıtlı_oyunlar_menüsü_örnek_görsel.jpeg"))
SIZE = (1920, 1080)
# Örnekte kartın yeri (piksel) ve kart içindeki bölgeler (kartın kendi koordinatlarında).
PANEL = (598, 76, 1486, 852)
INTERIOR = (59, 59, 827, 731)          # iç ince çizginin içi (yazılar, çizgiler, arma, başlık)
CORNER = 95                            # iç köşe süsleri (korunur)
# Dokuz parça: yatayda köşe genişliği 0..165 ve dar temiz dilim 165..195 (başlığın solu, "Geri"nin solu);
# dikeyde üst 0..170, dilim 400..440 (iç kısım, medyanla temizlenmiş), alt 640..son.
SLICE_X = (154, 184)
SLICE_Y = (389, 429)
SLICE_Y_TOP = 159
SLICE_Y_BOTTOM = 629
# Menü düğmeleri (örnekte "Yeni Oyun" ve vurgulu "Kayıtlı Oyunlar").
PLANK = (65, 369, 549, 451)
PLANK_HI = (65, 451, 549, 532)
PLANK_CAP_LEFT = 30
PLANK_CAP_RIGHT = 44
PLANK_MIDDLE = {"normal": (200, 440), "hi": (290, 440)}   # yazının olmadığı orta tahta
SCALE = 0.7                            # örnek 2801 px genişlikte; oyunda 1080p'ye göre küçültülür


def _panel() -> Image.Image:
    sample = Image.open(SAMPLE).convert("RGB")
    panel = sample.crop(PANEL)
    x0, y0, x1, y1 = INTERIOR
    # Yazılar, çizgiler ve başlık: medyan süzgeci ince çizgileri siler, hafif bulanıklık izleri yumuşatır.
    interior = panel.crop(INTERIOR)
    for size in (15, 15, 9):
        interior = interior.filter(ImageFilter.MedianFilter(size))
    interior = interior.filter(ImageFilter.GaussianBlur(2))
    # Köşe süsleri korunur; geçişler yumuşak (maske).
    mask = Image.new("L", interior.size, 255)
    draw = ImageDraw.Draw(mask)
    w, h = interior.size
    for cx, cy in ((0, 0), (w - CORNER, 0), (0, h - CORNER), (w - CORNER, h - CORNER)):
        draw.rectangle((cx, cy, cx + CORNER, cy + CORNER), fill=0)
    mask = mask.filter(ImageFilter.GaussianBlur(8))
    panel.paste(interior, (x0, y0), mask)
    # Medyanın silemediği iri parçalar (başlığın büyük harfleri, "Geri"nin tahtası): hemen bitişiğindeki temiz
    # parşömenin aynalanmış kopyasıyla örtülür (sınırda süreklilik).
    # 3 × 3 dokuz parça: köşeler ve kenarlar örnekten, ortaları yalnızca temiz dar dilimden (SLICE_X / SLICE_Y).
    # Godot ortadaki dilimi gerer (StyleBoxTexture); başlığın ve "Geri"nin izleri dokuya hiç girmez.
    xs = [(0, SLICE_X[0]), SLICE_X, (panel.width - SLICE_X[0], panel.width)]
    ys = [(0, SLICE_Y_TOP), SLICE_Y, (SLICE_Y_BOTTOM, panel.height)]
    out = Image.new("RGB", (sum(b - a for a, b in xs), sum(b - a for a, b in ys)))
    oy = 0
    for ya, yb in ys:
        ox = 0
        for xa, xb in xs:
            out.paste(panel.crop((xa, ya, xb, yb)), (ox, oy))
            ox += xb - xa
        oy += yb - ya
    print("kart dokusu kenarları (ölçekli): sol/sağ %d, üst %d, alt %d" % (round(SLICE_X[0] * SCALE),
            round(SLICE_Y_TOP * SCALE), round((panel.height - SLICE_Y_BOTTOM) * SCALE)))
    return out


def _plank(box: tuple, middle: tuple) -> Image.Image:
    sample = Image.open(SAMPLE).convert("RGB")
    plank = sample.crop(box)
    w, h = plank.size
    left = plank.crop((0, 0, PLANK_CAP_LEFT, h))
    mid = plank.crop((middle[0], 0, middle[1], h))
    right = plank.crop((w - PLANK_CAP_RIGHT, 0, w, h))
    out = Image.new("RGB", (left.width + mid.width + right.width, h))
    out.paste(left, (0, 0))
    out.paste(mid, (left.width, 0))
    out.paste(right, (left.width + mid.width, 0))
    return out


def _save(image: Image.Image, name: str, scale: float = SCALE) -> None:
    size = (round(image.width * scale), round(image.height * scale))
    image.resize(size, Image.LANCZOS).save(UI / name)
    print(f"assets/ui/{name} ({size[0]}x{size[1]})")


def main() -> None:
    UI.mkdir(parents=True, exist_ok=True)
    Image.open(BACKGROUND).convert("RGB").resize(SIZE, Image.LANCZOS).save(UI / "anasayfa.jpg", quality=90)
    print("assets/ui/anasayfa.jpg (1920x1080)")
    _save(_panel(), "parsomen_kart.png")
    _save(_plank(PLANK, PLANK_MIDDLE["normal"]), "tahta_dugme.png")
    _save(_plank(PLANK_HI, PLANK_MIDDLE["hi"]), "tahta_dugme_acik.png")


if __name__ == "__main__":
    main()
