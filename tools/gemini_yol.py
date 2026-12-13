"""art/gemini'deki ham Gemini resimlerini adıyla bulur (oyuna dahil değil; resim araçlarının ortak yardımcısı).

2026-12-13'ten beri resimler medeniyete ve türe göre alt klasörlerde durur (Görkem'in isteği):
  art/gemini/<osmanli|roma|viking|japonya>/<binalar|kahraman|birlikler|hukumdarlar|secim_ekrani|video>/
  art/gemini/ortak/<arayuz|araziler|npc|binekler>/
  art/gemini/_adsiz/   adı verilmemiş ham Gemini çıktıları (araçlar bakmaz)
Araçlar dosyayı yalnızca adıyla ister; hangi alt klasörde olduğu önemli değil. Yeni gelen resim art/gemini'nin
köküne de bırakılabilir. "_" ile başlayan klasörlere bakılmaz (ham ve ara kopyalar; aynı adlı dosyalar karışmasın).
"""
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GEMINI = os.path.join(ROOT, "art", "gemini")
_index = None


def _build():
    index = {}
    for dirpath, dirnames, files in os.walk(GEMINI):
        dirnames[:] = sorted(d for d in dirnames if not d.startswith("_"))
        for f in sorted(files):
            index.setdefault(f, os.path.join(dirpath, f))
    return index


def path(name):
    """Dosyanın tam yolu (alt klasörlerde aranır); yoksa art/gemini/<ad> (os.path.exists ile denetlenebilir)."""
    global _index
    if _index is None:
        _index = _build()
    return _index.get(name, os.path.join(GEMINI, name))


def names():
    """Bütün resimlerin dosya adları (alt klasörler dahil, "_" klasörleri hariç)."""
    global _index
    if _index is None:
        _index = _build()
    return sorted(_index)
