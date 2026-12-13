"""Gemini medeniyet seçim ekranı tasarımlarını oyundaki arka plana çevirir (oyuna dahil değil; §4.41).

Girdi: art/gemini/<medeniyet>_medeniyet_seçim_sayfası.jpeg (2720×1530, ekranın tamamı: solda kahraman ve şehir,
sağda bilgi kartı, altta dört medeniyet düğmesi). Resimdeki kartın ve düğmelerin yazıları gerçek veriyle uyuşmaz;
oyunda kart ve sancaklar veriden çizilir. Bu yüzden o iki bölge bulanıklaştırılıp koyulaştırılır (oyundakiler tam
üstüne gelir, küçük kaymada okunur yazı görünmez). Roma resminin üstündeki pencere başlık çubuğu kesilir.

Temiz arka plan (Görkem, 2026-12-13): art/gemini/<medeniyet>_arkaplan.jpeg varsa o kullanılır: aynı çizim, ama kart,
düğmeler ve yazılar yok. Bulanıklaştırma ve kırpma gerekmez, yalnızca küçültülür; başlık oyunda çizilir.

Çıktı: assets/ui/secim_<kimlik>.jpg, 1920×1080.

  python tools/secim_resimleri.py                     # tümü, art/gemini'den
  python tools/secim_resimleri.py --src <klasör>      # ham resimler başka yerdeyse (ör. ana kopyanın art/gemini'si)
"""
import gemini_yol
import os
import sys

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "ui")
SIZE = (1920, 1080)
DESIGN = (2720, 1530)

# Dosya adı öneki → medeniyet kimliği; üstten kesilecek piksel (pencere başlık çubuğu).
CIVS = {
    "osmanlı": ("osmanli", 0),
    "roma": ("roma", 34),
    "viking": ("viking", 0),
    "japonya": ("japon", 0),
}

# Bulanıklaştırılacak bölgeler, tasarım boyutunun (2720×1530) kesri olarak: sol, üst, sağ, alt.
# Oyundaki kart (civ_select_screen.gd › CARD_RECT) ve sancak sırası bu bölgelerin içinde durur.
REGIONS = [
    (0.600, 0.040, 1.000, 0.985),   # bilgi kartı (dördünün birleşimi; 2026-12-13'ten beri daha uzun)
    (0.000, 0.795, 0.700, 1.000),   # alttaki dört medeniyet düğmesi ve sol alttaki oyun sancakları
]
BLUR = 22
DARKEN = 0.5
FEATHER = 28


def process(path: str, crop_top: int, clean: bool = False) -> Image.Image:
    img = Image.open(path).convert("RGB")
    if clean:
        return img.resize(SIZE, Image.LANCZOS)
    if crop_top > 0:
        img = img.crop((0, crop_top, img.width, img.height))
    img = img.resize(DESIGN, Image.LANCZOS)
    blurred = ImageEnhance.Brightness(img.filter(ImageFilter.GaussianBlur(BLUR))).enhance(DARKEN)
    mask = Image.new("L", DESIGN, 0)
    draw = ImageDraw.Draw(mask)
    for left, top, right, bottom in REGIONS:
        box = (int(left * DESIGN[0]), int(top * DESIGN[1]), int(right * DESIGN[0]), int(bottom * DESIGN[1]))
        draw.rounded_rectangle(box, radius=40, fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(FEATHER))
    img = Image.composite(blurred, img, mask)
    return img.resize(SIZE, Image.LANCZOS)


def main() -> None:
    src = sys.argv[sys.argv.index("--src") + 1] if "--src" in sys.argv else ""
    find = (lambda name: os.path.join(src, name)) if src else gemini_yol.path
    os.makedirs(OUT, exist_ok=True)
    for prefix, (civ, crop_top) in CIVS.items():
        path = find("%s_arkaplan.jpeg" % prefix)
        clean = os.path.exists(path)
        if not clean:
            path = find("%s_medeniyet_seçim_sayfası.jpeg" % prefix)
        if not os.path.exists(path):
            print("yok:", path)
            continue
        out = os.path.join(OUT, "secim_%s.jpg" % civ)
        process(path, crop_top, clean).save(out, quality=90, optimize=True)
        print(out, os.path.getsize(out) // 1024, "KB")


if __name__ == "__main__":
    main()
