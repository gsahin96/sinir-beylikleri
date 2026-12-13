"""Anasayfa arka planı (Görkem'in isteği, 2026-12-13): art/gemini/oyun_kurulumu_görünüm.jpeg'deki taş salon.

Resmin ortasında Gemini'nin çizdiği kurulum kartı var (yazılar oyunun verisiyle uyuşmaz); o bölge güçlüce
bulanıklaştırılıp koyulaştırılır, oyunun menü kartı onun yerine gelir. Çıktı assets/ui/anasayfa.jpg (1920×1080).
Gemini'den kartsız temiz bir salon resmi gelirse --clean ile bulanıklaştırmadan yalnızca boyutlandırılır.

Kullanım: python tools/anasayfa_resmi.py [kaynak] [--clean]
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageEnhance

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "art" / "gemini" / "oyun_kurulumu_görünüm.jpeg"
TARGET = ROOT / "assets" / "ui" / "anasayfa.jpg"
SIZE = (1920, 1080)
# Kartın kaynak resimdeki yeri (2720 × 1530 üzerinde oran olarak): sol, üst, sağ, alt.
CARD = (0.272, 0.035, 0.728, 0.975)
FEATHER = 60      # kenar yumuşatma (çıktı pikseli)
BLUR = 38         # bulanıklık yarıçapı (çıktı pikseli)
DARKEN = 0.45     # kart bölgesinin parlaklığı (1 = aynı)


def main() -> None:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    clean = "--clean" in sys.argv
    source = Path(args[0]) if args else SOURCE
    image = Image.open(source).convert("RGB").resize(SIZE, Image.LANCZOS)
    if not clean:
        w, h = SIZE
        box = (int(CARD[0] * w), int(CARD[1] * h), int(CARD[2] * w), int(CARD[3] * h))
        soft = image.filter(ImageFilter.GaussianBlur(BLUR))
        soft = ImageEnhance.Brightness(soft).enhance(DARKEN)
        mask = Image.new("L", SIZE, 0)
        ImageDraw.Draw(mask).rounded_rectangle(box, radius=FEATHER, fill=255)
        mask = mask.filter(ImageFilter.GaussianBlur(FEATHER // 2))
        image = Image.composite(soft, image, mask)
    TARGET.parent.mkdir(parents=True, exist_ok=True)
    image.save(TARGET, quality=88)
    print(f"{TARGET.relative_to(ROOT)} yazıldı ({SIZE[0]}×{SIZE[1]})")


if __name__ == "__main__":
    main()
