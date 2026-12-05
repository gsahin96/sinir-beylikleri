"""Dağıtım zip'ini hazırlar (oyuna dahil değil).

Önce dışa aktar:
  godot --headless --path . --export-release "Windows Desktop" build/windows/SinirBeylikleri.exe
Sonra:
  python tools/paketle.py 0.3.0
Çıktı: build/SinirBeylikleri_v0.3.0.zip (sürüm zorunlu; başındaki "v" yazılmasa da olur) — içinde SinirBeylikleri/ klasörü: exe, konsol exe, pck ve dist/ altındaki
dosyalar (OKUBENI.txt, .bat). Metin dosyaları Windows için CRLF satır sonuyla yazılır.
"""
import os
import re
import sys
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BUILD = os.path.join(ROOT, "build", "windows")
DIST = os.path.join(ROOT, "dist")
VERSION_RE = re.compile(r"^\d+\.\d+\.\d+$")
GAME_FILES = ["SinirBeylikleri.exe", "SinirBeylikleri.console.exe", "SinirBeylikleri.pck"]


def main() -> int:
    version = sys.argv[1].strip().lstrip("vV") if len(sys.argv) > 1 else ""
    if not VERSION_RE.match(version):
        print("Kullanım: python tools/paketle.py <sürüm>   (ör. 0.3.0)")
        return 1
    out = os.path.join(ROOT, "build", "SinirBeylikleri_v%s.zip" % version)
    missing = [f for f in GAME_FILES if not os.path.isfile(os.path.join(BUILD, f))]
    if missing:
        print("Eksik (önce dışa aktar):", ", ".join(missing))
        return 1
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
        for name in GAME_FILES:
            z.write(os.path.join(BUILD, name), "SinirBeylikleri/" + name)
        for name in sorted(os.listdir(DIST)):
            path = os.path.join(DIST, name)
            if not os.path.isfile(path):
                continue
            with open(path, "rb") as f:
                data = f.read()
            if name.lower().endswith((".txt", ".bat")):
                data = data.replace(b"\r\n", b"\n").replace(b"\n", b"\r\n")
            z.writestr("SinirBeylikleri/" + name, data)
    print(out, os.path.getsize(out))
    return 0


if __name__ == "__main__":
    sys.exit(main())
