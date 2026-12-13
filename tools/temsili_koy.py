"""Medeniyetlerin temsili köy çizimleri (Gemini; Görkem, 2026-12-13): medeniyet seçim kartındaki şehir önizlemesi
(civilizations.json › preview) ve Nasıl Oynanır'ın ilk sayfası.

Girdi art/gemini/: sehir_osm.jpg (Osmanlı), roma_temsili_köy.jpeg, viking_temsili_köy.jpeg, japonya_temsili_köy.jpeg
(2720×1530, açık gri zemin üstünde izometrik köy). Zemin kenarlardan taşma dolgusuyla saydam yapılır (çizimin
içindeki açık renkli duvarlar delinmez), çizim saydam olmayan kısmına göre kırpılır ve en fazla MAX_WIDTH genişliğe
küçültülür. Çıktı assets/ui/sehir_<kimlik>.png (saydam; parşömen ve koyu kartta kutu gibi durmaz).

  python tools/temsili_koy.py
"""
import gemini_yol
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "art" / "gemini"
OUT = ROOT / "assets" / "ui"
SOURCES = {
    "osmanli": "sehir_osm.jpg",
    "roma": "roma_temsili_köy.jpeg",
    "viking": "viking_temsili_köy.jpeg",
    "japon": "japonya_temsili_köy.jpeg",
}
THRESH = 22          # zemin rengine bu kadar yakın pikseller (taşma dolgusu) saydam
PAD = 16
MAX_WIDTH = 1400
MARK = (255, 0, 255)


def process(path: Path) -> Image.Image:
    rgb = Image.open(path).convert("RGB")
    work = rgb.copy()
    w, h = work.size
    # Kenarın her yerinden (bazı çizimlerde kenarda ince açık çerçeve var: dolgu her parçaya ulaşsın).
    edge = [(x, y) for x in range(0, w, 40) for y in (0, 3, h - 4, h - 1)]
    edge += [(x, y) for y in range(0, h, 40) for x in (0, 3, w - 4, w - 1)]
    for xy in edge:
        if work.getpixel(xy) != MARK:
            ImageDraw.floodfill(work, xy, MARK, thresh=THRESH)
    alpha = Image.new("L", (w, h), 255)
    pixels = work.load()
    a = alpha.load()
    for y in range(h):
        for x in range(w):
            if pixels[x, y] == MARK:
                a[x, y] = 0
    alpha = alpha.filter(ImageFilter.GaussianBlur(1.2))
    out = rgb.copy()
    out.putalpha(alpha)
    box = alpha.point(lambda v: 255 if v > 24 else 0).getbbox()
    if box:
        box = (max(0, box[0] - PAD), max(0, box[1] - PAD), min(w, box[2] + PAD), min(h, box[3] + PAD))
        out = out.crop(box)
    if out.width > MAX_WIDTH:
        out = out.resize((MAX_WIDTH, round(out.height * MAX_WIDTH / out.width)), Image.LANCZOS)
    return out


def main() -> None:
    for civ, name in SOURCES.items():
        path = Path(gemini_yol.path(name))
        if not path.exists():
            print("yok:", path)
            continue
        image = process(path)
        target = OUT / f"sehir_{civ}.png"
        image.save(target, optimize=True)
        print(f"assets/ui/sehir_{civ}.png {image.width}x{image.height}")


if __name__ == "__main__":
    main()
