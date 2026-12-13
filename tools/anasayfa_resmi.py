"""Anasayfa arka planı (Görkem'in isteği, 2026-12-13): art/gemini/anasayfa_arka_plan.jpeg (taş salon, harita masası;
Görkem'in boş olarak verdiği resim) 1920×1080'e boyutlandırılıp assets/ui/anasayfa.jpg'ye yazılır. Menü sol üstte,
resmin üstünde (TitleScreen).

Kullanım: python tools/anasayfa_resmi.py [kaynak]
"""
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "art" / "gemini" / "anasayfa_arka_plan.jpeg"
TARGET = ROOT / "assets" / "ui" / "anasayfa.jpg"
SIZE = (1920, 1080)


def main() -> None:
    source = Path(sys.argv[1]) if len(sys.argv) > 1 else SOURCE
    image = Image.open(source).convert("RGB").resize(SIZE, Image.LANCZOS)
    TARGET.parent.mkdir(parents=True, exist_ok=True)
    image.save(TARGET, quality=90)
    print(f"{TARGET.relative_to(ROOT)} yazildi ({SIZE[0]}x{SIZE[1]})")


if __name__ == "__main__":
    main()
