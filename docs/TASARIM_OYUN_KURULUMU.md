# Tasarım: Oyun kurulum ekranı (yeni oyun ve çevrimiçi oyun)

Durum: **uygulandı** (Görkem onayladı, 2026-12-08; ayrıntı CLAUDE.md §4.34). Ek seçenekler (tur süresi, baskınlar, köy adı) sonraya.

## 1. İstek (Görkem)

- Yeni oyun başlatınca (tek kişilik) ve çevrimiçi oyun kurunca bir ekran açılsın; oyunun şartları oradan seçilsin.
- Oyun hızı: ×2, ×5, ×10, ×50, ×100, ×200.
- Harita: 25×25, 50×50.
- Oyun modu: şimdilik yalnızca Zafer Puanı (sonra başka modlar eklenecek).

## 2. Alınan kararlar (Görkem, 2026-12-08)

1. Çevrimiçi oyun **oyunun içinden** kurulur: ayarlar seçilir, oyun sunucu penceresini kendisi açar, kuranı bağlar,
   davet kodlarını ekranda gösterir. `Sunucu_Baslat.bat` da çalışmaya devam eder.
2. Harita boyutları: tek kişilikte **15×15 / 25×25 / 51×51**, çevrimiçide **25×25 / 51×51**. (50×50'nin ortasında
   kare olmadığı için 51×51; köy (0,0) merkezde kalır.)
3. Hızlar: **×1, ×2, ×5, ×10, ×25, ×50, ×100, ×200**; varsayılan tek kişilikte ×25, çevrimiçide ×2.
4. Tek kişilikte hız sonradan Ayarlar'dan değiştirilebilir (bugünkü gibi); çevrimiçide kilitli.

## 3. Harita boyutuna göre dünya (öneri; sayılar onay bekliyor)

Obalar, vahalar ve beylikler alanla yaklaşık orantılı artar. 15×15 ve çevrimiçi 25×25 bugünkü değerler.

| Harita | Yarıçap | Eşkıya obası | Vaha | Rakip beylik (= bölge) | Çevrimiçi: doğma halkası | Çevrimiçi: en fazla oyuncu |
|---|---|---|---|---|---|---|
| 15×15 | 7 | 10 | 6 | 6 | — (çevrimiçide yok) | — |
| 25×25 | 12 | 28 | 16 | 6 | 9 kare | 6 |
| 51×51 | 25 | 116 | 66 | 24 | 19 kare | 12 |

- Tek kişilik 25×25 de çevrimiçi 25×25 ile aynı sayıları kullanır (köy ortada).
- Oba seviyesi bugünkü gibi uzaklıktan (en fazla 4); büyük haritada uzaktaki obaların hepsi seviye 4 olur.
- Çevrimiçi bölgelerin günlük ZP'si bugün merkeze uzaklıkla (≤ 4 kare → 3, ≤ 8 → 2, ötesi 1). Öneri: eşikler
  yarıçapın oranı olsun (≤ yarıçapın 1/3'ü → 3, ≤ 2/3'ü → 2); 25×25'te bugünkü 4 / 8 aynen çıkar, 51×51'de 8 / 16.
- Tur süresi (30 oyun günü), başlangıç koruması (3 oyun günü) ve diğer kurallar değişmez.

## 4. Ekranlar

**Yeni oyun (tek kişilik).** Açılış ekranında "Yeni oyun"/"Başla" ve Ayarlar'daki "Yeni oyun" doğrudan başlatmak
yerine kurulum sayfasını açar:
- Oyun modu: Zafer Puanı (şimdilik tek seçenek; kısa açıklama: "30 oyun gününde en çok ZP toplayan kazanır").
- Hız: sekiz düğme, altında "×25'te tur ~29 saat sürer" gibi tahmini tur süresi.
- Harita: üç düğme, altında "51×51 · 116 oba, 66 vaha, 24 beylik".
- "Başla" (kayıtlı oyun varsa onaylı: eski kayıt bugünkü gibi `save.old-<zaman>.json` olarak kenara alınır),
  "Vazgeç".

**Çevrimiçi oyun kur.** Açılış ekranının çevrimiçi bölümüne "Oyun kur (sunucu ol)" düğmesi:
- Aynı mod / hız / harita seçimleri (hızda ×1–×200; harita 25 / 51), ayrıca: adın ve şifren (sunucudaki hesabın),
  kaç arkadaş (davet kodu sayısı), bağlantı noktası (7777).
- Bu bilgisayarda kayıtlı bir sunucu dünyası varsa: "Kayıtlı dünya: N oyuncu, gün X · ×H · 25×25" ve iki seçenek:
  "Devam ettir" (ayarlar değişmez) / "Yeni dünya kur" (eskisi yedeklenir).
- "Sunucuyu başlat": oyun sunucuyu ayrı bir konsol penceresinde açar (bat'taki pencerenin aynısı; o pencere açık
  kaldıkça arkadaşlar bağlanabilir, oyun kapansa da çalışır), kuranı otomatik bağlar ve ekranda gösterir:
  - arkadaşlara verilecek davet kodları,
  - bu bilgisayarın adresleri (Tailscale adresi `100.x.x.x` öne çıkarılır), "Kopyala" düğmeleriyle.
- Sunucu zaten çalışıyorsa yalnızca bağlanılır.

## 5. Teknik plan

- **Veri:** `world.json › map_sizes` (boyut başına yarıçap, oba, vaha, beylik; çevrimiçi halka yarıçapı ve
  `spawn_order`), `balance.json › game_speed.options` sekiz hız, `multiplayer_region_vp` oranla.
- **Durum:** dünyada `map_radius` (artık kipten çıkarılmıyor; `World.radius` bunu okur). Kayıt **v35**; göçte tek
  kişilik 7, çevrimiçi 12. Tek kişilik 15×15 harita prototiple birebir kalır (test aynı).
- **Harita görünümü (en riskli kısım):** bugün 225 karenin kurulması ~5 sn; 51×51 (2.601 kare) aynı yolla ~1 dakika
  sürer ve uzaklaşınca çizim yükü çok artar. Kareler parça parça (ör. 8×8 kare) tek mesh'e birleştirilecek ve
  kurulum karelere yayılacak; hedef harita sekmesinin açılması birkaç saniye, uzaklaşınca akıcı.
- **Sunucu:** yeni argüman `--map 25|51` (ve `--mode vp`); dünya ilk kayıtta bu ayarlarla kurulur (ayarlar veri
  klasöründe saklanır). Oyun sunucuyu `OS.create_process` ile kendi exe'sinden konsol penceresiyle açar, davet
  kodlarını sunucunun veri klasöründen okur (şifre komut satırına yazılmaz).

## 6. Uygulama adımları

1. Veri + çekirdek: boyut tablosu, `map_radius`, boyuta göre üretim, hız listesi, kayıt v35, testler.
2. Yeni oyun kurulum sayfası (tek kişilik).
3. Harita görünümü 51×51 için performans.
4. Sunucu: `--map`, ayarların saklanması, 12 doğma yeri.
5. "Oyun kur (sunucu ol)" ekranı: sunucuyu başlatma, davet kodları, adresler, kayıtlı dünya.
6. Uçtan uca deneme (51×51 çevrimiçi), Nasıl Oynanır, OKUBENI, SUNUCU.md, CLAUDE.md.

## 7. Onay bekleyenler (Görkem)

1. Bölüm 3'teki sayılar (51×51: 116 oba, 66 vaha, 24 beylik, en fazla 12 oyuncu; ZP eşikleri yarıçapa oranla).
2. Kurulum ekranında başka seçenek olsun mu? (Ör. tur süresi, baskınlar/rakip saldırıları açık mı, köy adı.
   Öneri: şimdilik yalnızca mod, hız, harita; diğerleri sonra.)
