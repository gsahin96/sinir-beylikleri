"""Gemini Omni videosunu medeniyet seçim ekranının veya anasayfanın hareketli arka planına çevirir (oyuna dahil
değil; §4.41, §4.49).

Godot 4 yalnızca Ogg Theora (.ogv) oynatır; Omni MP4 (H.264 + ses) verir. Bu araç ffmpeg ile:
  - sesi atar (--sound verilirse Vorbis olarak tutar; döngüde ses de aynı çapraz geçişle),
  - ekranı kaplayacak biçimde 1920×1080'e ölçekler (oran farklıysa ortadan kırpar),
  - Theora'ya çevirir → assets/ui/secim_<kimlik>.ogv (anasayfa için assets/ui/anasayfa.ogv),
  - --loop S verilirse dikişsiz döngü: videonun ilk S saniyesi sonuna çapraz geçişle karışır (çıktı S saniye kısa;
    son kare ilk kareye birebir bağlanır).

  python tools/video_cevir.py <girdi.mp4> <medeniyet kimliği>        # ör. art/gemini/osmanli_hareket.mp4 osmanli
  python tools/video_cevir.py <girdi.mp4> <kimlik> --quality 8         # Theora kalitesi 0–10 (varsayılan 7)
  python tools/video_cevir.py <girdi.mp4> <kimlik> --ffmpeg <yol>      # ffmpeg PATH'te değilse
  python tools/video_cevir.py <girdi.mp4> anasayfa --loop 1 --sound     # anasayfa, 1 sn çapraz geçişli döngü, sesli

Kimlikler: osmanli, roma, viking, japon (civilizations.json) ve anasayfa.
"""
import os
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "ui")
WIDTH, HEIGHT = 1920, 1080
CIVS = ("osmanli", "roma", "viking", "japon")
HOME = "anasayfa"


def option(name, default):
    if name in sys.argv:
        return sys.argv[sys.argv.index(name) + 1]
    return default


def main():
    args = [a for i, a in enumerate(sys.argv[1:], 1)
            if not a.startswith("--") and not sys.argv[i - 1].startswith("--")]
    if len(args) != 2 or args[1] not in CIVS + (HOME,):
        print(__doc__)
        return 1
    src, civ = args
    ffmpeg = option("--ffmpeg", shutil.which("ffmpeg") or "")
    if not ffmpeg:
        print("ffmpeg bulunamadı (--ffmpeg <yol> ile verilebilir).")
        return 1
    quality = option("--quality", "7")
    target = os.path.join(OUT, HOME + ".ogv" if civ == HOME else "secim_%s.ogv" % civ)
    scale = "scale=%d:%d:force_original_aspect_ratio=increase:flags=lanczos,crop=%d:%d" % (WIDTH, HEIGHT, WIDTH, HEIGHT)
    loop = float(option("--loop", "0"))
    sound = "--sound" in sys.argv
    audio = ["-c:a", "libvorbis", "-q:a", "5"] if sound else ["-an"]
    if loop > 0.0:
        duration = probe_duration(ffmpeg, src)
        graph = ("[0:v]trim=start={f},setpts=PTS-STARTPTS[a];[0:v]trim=end={f},setpts=PTS-STARTPTS[b];"
                 "[a][b]xfade=transition=fade:duration={f}:offset={o:.4f},{s}[v]").format(
                     f=loop, o=duration - 2.0 * loop, s=scale)
        maps = ["-map", "[v]"]
        if sound:
            graph += (";[0:a]atrim=start={f},asetpts=PTS-STARTPTS[sa];[0:a]atrim=end={f},asetpts=PTS-STARTPTS[sb];"
                      "[sa][sb]acrossfade=d={f}[s]").format(f=loop)
            maps += ["-map", "[s]"]
        cmd = [ffmpeg, "-y", "-loglevel", "error", "-i", src, "-filter_complex", graph] + maps \
            + ["-c:v", "libtheora", "-q:v", quality] + audio + [target]
    else:
        cmd = [ffmpeg, "-y", "-loglevel", "error", "-i", src, "-vf", scale,
               "-c:v", "libtheora", "-q:v", quality] + audio + [target]
    subprocess.run(cmd, check=True)
    if civ == HOME:   # ilk kare: video başlayana kadar görünen durağan resim (aynı kadraj)
        still = os.path.join(OUT, HOME + "_video.jpg")
        subprocess.run([ffmpeg, "-y", "-loglevel", "error", "-i", target, "-frames:v", "1", "-q:v", "3", still],
                       check=True)
        print("ilk kare -> %s" % os.path.relpath(still, ROOT))
    print("%s -> %s (%d KB)" % (src, os.path.relpath(target, ROOT), os.path.getsize(target) // 1024))
    return 0


def probe_duration(ffmpeg, src):
    """Görüntü akışının süresi (sn; ffprobe ffmpeg'in yanında)."""
    probe = os.path.join(os.path.dirname(ffmpeg), "ffprobe" + (".exe" if ffmpeg.lower().endswith(".exe") else ""))
    if not os.path.exists(probe):
        probe = shutil.which("ffprobe") or "ffprobe"
    out = subprocess.run([probe, "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=duration",
                          "-of", "csv=p=0", src], check=True, capture_output=True, text=True).stdout
    return float(out.strip())


if __name__ == "__main__":
    sys.exit(main())
