# Sınır Beylikleri: Proje Rehberi

Bu dosya her Claude oturumunun başında okunur. Proje kararlarının, oyun tasarımının ve çalışma kurallarının tek kaynağı budur. Önemli bir karar değiştiğinde bu dosya da güncellenir.

**Bağlamı küçük tutmak için (2026-12-13):** bu dosya çekirdektir; uygulanmış sistemlerin ayrıntısı (§4.9–§4.49) `docs/mimari/` altındadır ve bu dosyanın parçası sayılır. Bir konuda çalışmadan önce §4.9'daki dizinden o konunun dosyasını oku.

## 1. Proje özeti

- **Oyun:** Travian tarzı, gerçek zamanlı (zamanlayıcıya dayalı) köy kurma ve strateji oyunu. Adı ve görselleri özgündür; Travian'ın adı, görselleri veya birebir verileri kullanılmaz.
- **Tema:** Anadolu beylikleri / erken Osmanlı. İleride mimari bu temaya kayacak (konak, kervansaray, bedesten, cami, hamam vb.).
- **Geliştirici:** Görkem. Oyun tasarımı ve test Onur'da, kodun büyük kısmını Claude yazar.
- **Referans prototip:** `reference/sinir-beylikleri-web-prototip.html`. Tek dosyalık web sürümü; tüm oyun kuralları ve sayılar orada çalışır halde. Taşıma sırasında davranış bu dosyayla karşılaştırılır. Kod kopyalanmaz, kurallar Godot'ya uygun şekilde yeniden yazılır.

## 2. Çalışma anlaşmaları (Claude için)

1. **Dil:** Onur'la Türkçe konuş. Kod içi isimler İngilizce, oyuncuya görünen metinler Türkçe.
2. **Effort:** Görkem her zaman High effort kullanır (2026-12-13); effort uyarısı verilmez, zor işlere doğrudan başlanır.
3. **Önce oynanış, sonra grafik:** Başta greybox'tı. Onur'un isteğiyle (2026-09-29) Godot içinde kodla kurulan **low-poly, düz renkli** modellere geçildi (§4.19); köy yaşamı eklendi (§4.20). Yeni görsel/sanat işine yine Onur istemeden başlama; istenirse aynı stil ve kalıpla devam et. **Onur'un kararı (2026-09-30): animasyon/görsel işler oyunun bitmesini geciktirdiği için iptal; köy yaşamı kapatıldı (`visuals.json › village_life.params.enabled: false`, kod duruyor). Öncelik oyunu baştan sona bitirmek, sonra arkadaşlarla çok oyunculu deneme.** **Görsel geliştirmeye geri dönüldü (2026-12-05, Görkem); hazır asset paketi kullanılmayacak: tüm modeller kodla kurulan low-poly, düz renkli (§4.19 kalıbı).** **Hazır CC0 Quaternius köylüleri denendi (Görkem, 2026-12-14; §4.54); ertesi gün "hiç güzel gözükmüyor": köy yaşamı yine kapalı (`enabled: false`), kod ve modeller duruyor.** **Ses için hazır CC0 sesler kullanılır (Görkem, 2026-12-06; §4.29); her indirmeden önce dosya, kaynak ve boyut için onay alınır.** **Medeniyetler (Görkem, 2026-12-08; `docs/TASARIM_MEDENIYET.md`): Osmanlı + Klasik Roma, önce yalnızca görünüş ve adlar. Portreler, tam boy çizimler ve amblemler Görkem'in Gemini'ye yaptırdığı PNG'ler (Osmanlı'nınkiler de yeniden; promptlar `docs/GEMINI_PROMPTLARI.md`, ham dosyalar `art/gemini/`, Godot görmez); binalar yine kodla low-poly, Gemini bina resimleri yalnızca referans; küçük simgeler Claude'un SVG'si.** **Osmanlı köy binaları Gemini çiziminin kendisi olmuştu (2B, Görkem 2026-12-10/11; §4.37), Roma, Viking ve Japon binaları da; Görkem 2026-12-16'da geri döndü: dört medeniyetin bütün köy binaları yeniden kodla low-poly 3B (PNG'ler yalnızca referans ve seçim panelinin resmi), gece pencere ve bina önü ışıkları (§4.62).** **Köy şehre benzetildi, Cami eklendi (Görkem, 2026-12-11; §4.38).** **Üçüncü medeniyet Vikingler (Görkem, 2026-12-11; §4.42).** **Dördüncü medeniyet Feodal Japonya (Görkem, 2026-12-11; §4.43; main'de), binaların ve karakterlerin görselleri şimdilik geçici; Görkem'in örnek samuray resmi filigranlı stok görsel: oyunda ve Gemini'de kullanılmaz, yalnızca sözle tarif edilir.** **Beylerin "canlı resim" animasyonu (nefes, silah salınımı, bayrak; 2026-12-13) Görkem beğenmedi, geri alındı (commit 0cdfb92); bey çizimleri durağan kalır.** **Yerine Gemini Omni videosu (Görkem, 2026-12-13 gece): bey ekranında kahraman teçhizatsızken `idle.ogv` oynar, eşya takılınca durağan çizim (`docs/mimari/kahraman.md` sonu).** **Yeni görsel yön (Görkem, 2026-12-18; önceki "kodla kurulan, düz renkli low-poly, hazır paket yok" kararlarının yerine): modeller kodla kurulmak zorunda değil, görsel kalite olarak en iyi yol seçilir; düz renkli low-poly değil gerçekçi görünüm istenir; hazır paketler (modeller, dokular) kullanılabilir. Her indirmeden önce dosya, kaynak, boyut ve lisans için onay alınır (seslerdeki gibi). İlk adım: Godot içinde ışık ve atmosfer (§4.69).** **Bütün çizimler ve 3B modeller Gemini ile (Görkem, 2026-12-18; Gemini Antigravity, ör. Merkez Konak §4.70): Görkem bitince haber verir, Claude denetleyip oyuna alır.**
4. **Küçük adımlar:** Her adım çalışır halde bitsin. Adım sonunda neyin değiştiğini ve Onur'un Godot'da neyi test etmesi gerektiğini kısaca yaz.
5. **Git:** Her anlamlı adımdan sonra açıklayıcı bir commit at (Onur aksini söylemedikçe). Commit mesajları Türkçe olabilir.
6. **Emin olmadığın tasarım kararlarında** tahmin etme; seçenekleri sun ve Onur'a sor. Denge sayılarını kendi başına değiştirme, öner.
7. **Sohbetler ve alt oturumlar (Görkem'in isteği, 2026-12-13; karar Claude'a bırakıldı):** her yeni konu yeni sohbette
   başlar; bir sohbet tek işi bitirir. Bağımsız işler alt oturumlara (start_session) dağıtılabilir:
   - **Görsel ve ses işleri** (Gemini resimlerini kesip `assets/`'e koymak, SVG simgeler, sesler, `scripts/world/models/`
     modelleri, `visuals.json` / `audio.json`): **kendi worktree'sinde** (`use_worktree: true`), kendi dalında.
   - **Yalnızca okuyan veya ölçen işler ve yalnızca belge işleri:** aynı klasörde olabilir (`use_worktree: false`), dokunduğu
     dosyalar başka bir oturumunkilerle çakışmıyorsa.
   - **Oyun kuralları** (`scripts/core/`, autoload'lar, `data/` denge sayıları, kayıt biçimi, sunucu): aynı anda tek oturum,
     ana dalda; bunlarda paralel yazar yok.
   - Bağlı adımlar ("önce çekirdek, sonra arayüz") ve birkaç dakikalık işler alt oturuma verilmez.
   - Worktree'de: önce `--headless --path . --import`; `user://` klasörü tüm kopyalarda ortak, `save.json`'u yedekle/geri
     koy kuralı geçerli; commit dalda, push yok. Dallar ana oturumda, Görkem'in onayıyla birleştirilir (çoğunlukla yalnızca
     `visuals.json` / `audio.json`'da küçük çakışma çıkar).
   - Alt oturumun özeti bitmiş sayılma ölçütünü yazar ("oyunda X görünsün, testler geçsin"); bitince ana oturum sonucu
     (diff, commit) kontrol eder.

## 3. Teknik kararlar

- **Motor:** Godot 4, en güncel kararlı sürüm, **standart sürüm (.NET değil)**. Dil: **GDScript**, statik tipli (`var x: int`, `func f() -> void`).
- **Hedef platform:** Önce **PC (Windows)**. Mobil ve diğer platformlar sonra. Kararlar mobili engellemesin (ör. arayüz ölçeklenebilir olsun, fareye bağımlı tek etkileşim olmasın), ama şimdilik PC'ye göre optimize et.
- **Çözünürlük:** Temel 1920×1080, `canvas_items` stretch modu, pencere yeniden boyutlandırılabilir.
- **Kontroller:** Fare ile sürükleyerek kaydırma, tekerlekle yakınlaştırma, tıklayarak seçme. Klavye kısayolları: 1–6 sekmeler, Esc paneli kapat, Space ile seçili binayı yükselt (sonradan netleşir).
- **Tek oyunculu ve yerel:** Şimdilik sunucu yok. Ancak oyun mantığı arayüzden ve sahneden bağımsız yazılmalı ki ileride sunucuya taşınabilsin.

## 4. Mimari kurallar

### 4.1 Mantık ile görüntü ayrıdır
- Oyun kuralları (`scripts/core/`) hiçbir düğüme (Node), sahneye veya arayüze bağımlı olmaz. Saf veri ve fonksiyonlardır; test edilebilir olmalıdır.
- Arayüz ve sahneler durumu **okur**, değişiklikleri **komut** olarak ister (ör. `GameState.request_upgrade_field(index)`). Arayüz asla durumu doğrudan değiştirmez.
- Durum değişince `EventBus` sinyalleri yayınlanır; arayüz bunları dinleyerek güncellenir.

### 4.2 Veri odaklı tasarım
- Bina, birlik, arazi, NPC, görev ve denge sayıları **`data/` altındaki JSON dosyalarında** durur. Kodda sabit sayı olmaz (formül çarpanları dahil).
- Onur bu dosyaları kod bilmeden düzenleyip dengeyi ayarlayabilmelidir. Her dosyanın başında kısa bir açıklama alanı (`"_aciklama"`) olabilir.
- Veriler açılışta yüklenir ve doğrulanır; eksik/hatalı alan varsa anlaşılır bir hata yazılır.

### 4.3 Görseller değiştirilebilir
- `data/visuals.json`: her varlık kimliği ve seviye aralığı için hangi sahnenin (`.tscn`) kullanılacağını söyler. Örnek: `"barracks": [{"min_level": 0, "scene": "res://scenes/placeholders/building_block.tscn"}]`.
- Tüm binalar ve araziler low-poly model sahneleri kullanır (`scenes/models/`, aşamalar `params.stage`; §4.19). Harita kareleri de (`map_tile_model.tscn`). Görsel değişince yalnızca bu dosya ve model sahneleri değişir, oyun kodu değişmez.

### 4.4 Sabit ölçek ve kamera (ileride gerçek modeller buna oturacak)
- 1 Godot birimi = 1 metre.
- **Kamera:** Ortografik, izometrik: X ekseni etrafında −30°, Y ekseni etrafında 45°. Yakınlaştırma = ortografik `size` değişimi. Kamera döndürme şimdilik yok.
- Köy içi bina arsası: 4 × 4 m (2026-12-16'dan beri binaya göre: Sığınak 2,8 … Konak ve Saray 6,5; §4.63). Köy alanı 66 × 58 m, sur elipsi 29 × 25 m (Görkem'in kararı, 2026-12-16: Ağıl, Tabakhane ve Aşhane surun içine alındı; önceden 56 × 42 / 24 × 17. Daha önce 2026-12-11: 21 × 14,5'lik sur önündeki Ahır, Hamam ve Dökümhane'nin 2B çizimlerini örtüyordu; ölçüldü, büyüyünce hiçbir duvar arsa örtmüyor; önceden 48 × 36, ondan önce 40 × 30).
- Kaynak alanları: altıgen, köşeden köşeye 4 m (pointy-top), iki halka (6 + 12 = 18 alan), merkezde köy altıgeni.
- Dünya haritası: her kare 4 × 4 m; boyut yeni oyunda seçilir (tek oyunculu 15×15 / 25×25 / 51×51, çevrimiçi 25×25 / 51×51; §4.34); tek oyunculuda oyuncu köyü (0,0) merkezde, 15×15'te koordinatlar −7..7.

### 4.5 Zaman ve simülasyon
- Tüm zamanlar **Unix zaman damgası** (saniye, float) olarak tutulur: `Time.get_unix_time_from_system()`.
- Simülasyon kare hızından bağımsızdır. `GameClock` belirli aralıklarla (ör. 4 kez/sn) `advance(now)` çağırır.
- **Çevrimdışı ilerleme:** Oyun açıldığında kayıttaki `last` zamanından şimdiye kadar geçen süre hesaplanır (üretim, inşaat, eğitim, seferler, baskınlar). **Tek oyunculuda oyun kapalıyken ve anasayfadayken zaman durur** (Görkem, 2026-12-15: "dün 14. günde kapatmıştım, bugün oyun bitmiş"): kapanışta kayda `closed_at`, anasayfada `GameClock.freeze`; çevrimiçi sunucuda zaman sürer (`docs/mimari/gorevler_rehber.md` §4.49 sonu).
- **Oyun hızı** çarpanı (×1, ×2, ×5, ×10, ×25, ×50, ×100, ×200; ×200 Görkem'in test isteği, 2026-12-06, ×5 ve ×50 2026-12-08; varsayılan ×25, çevrimiçi kurarken ×2; yeni oyunda kurulum ekranında seçilir) üretime, inşaat/eğitim/yolculuk sürelerine ve NPC büyümesine uygulanır. Baskın aralığı da oyun saatidir (tempo turu, 2026-12-05; önceden gerçek dakika); en az aralık, uyarı ve aç/kapa süreleri gerçek zamandır.

### 4.6 Kayıt
- `user://save.json`, içinde `version` alanı. Sürüm değişince eski kayıtlar bir **göç (migration) fonksiyonu** ile güncellenir, silinmez.
- Otomatik kayıt: her 3 saniyede bir, ayrıca kapanışta (`NOTIFICATION_WM_CLOSE_REQUEST`).
- Harita üretimi için kayıtta `seed` tutulur; arazi tipleri seed'den yeniden hesaplanır, obalar/vahalar ise kayıtta saklanır.

### 4.7 Önerilen klasör yapısı
```
project.godot
CLAUDE.md
reference/            web prototipi (sadece referans, oyuna dahil değil)
data/                 JSON veri dosyaları (buildings, fields, units, quests, balance, visuals, world, raids, hero, rivals, victory, titles, audio, teams, bots, research_tree, civilizations, rulers, seasons, gold, bazaar, livestock)
scripts/
  autoload/           EventBus, GameData, GameState, GameClock, SaveSystem
  core/               saf oyun kuralları: economy, construction, training, combat, world, raids, quests, market
  ui/                 panel ve bileşen betikleri
  world/              3B sahne betikleri: kamera, köy, araziler, harita, köy yaşamı
    models/           BuildingModel, FieldModel, WallModel ve alt sınıfları
scenes/
  main.tscn
  ui/                 HUD, paneller, raporlar, görevler, ayarlar
  views/              village_view, fields_view, map_view, village_life
  models/             low-poly bina ve arazi modelleri (<id>_model, <tür>_field_model, wall_model)
  placeholders/       yer tutucular (building_block/field_hex/wall_ring/map_tile; yalnızca geri dönüş)
tests/                basit mantık testleri (headless çalıştırılabilir)
.claude/skills/        proje becerileri (Görkem, 2026-12-18; mattpocock/skills'ten uyarlandı): /grill-me, /retro, /improve-codebase-architecture, hata bildiriminde diagnosing-bugs; README.md orada
tools/                geliştirme araçları (oyuna dahil değil): gemini_yol.py (art/gemini'deki klasörlü ham resimleri adıyla bulur; resim araçlarının ortak yardımcısı), anasayfa_resmi.py (anasayfanın taş salon arka planı, §4.49), arazi_sablonu.gd (Gemini arazi resimleri için altıgen şablon, GEMINI_PROMPTLARI §14), arazi_resimleri.py (Gemini arazi çizimlerini keser ve ölçer, §4.44), bina_resimleri.py ve parca_resimleri.py (Gemini bina çizimleri ve dönen parçalar, §4.37), su_maskesi.py (çizimlerdeki suyun maskesi, §4.36), tempo_sim.gd (tempo ölçümü, §4.26), net_smoke.gd, net_pvp_smoke.gd, net_team_smoke.gd ve net_joint_smoke.gd (ağ denemeleri), svg_onizle.gd (portre önizleme), kahraman_katman.py (kahramanın teçhizat katmanları, Gemini'den), quest_difficulty.gd + quest_order.gd (rehber sırası, §4.27), figur_uret.py (Genel Bakış'ın tam boy birlik çizimlerini üretir), secim_resimleri.py (Gemini medeniyet seçim ekranı resimlerini arka plana çevirir, §4.41), oyun_ici_arayuz.py (oyun içi tahta/parşömen arayüz dokuları, §4.12), kahraman_video.py ve video_cevir.py (Gemini Omni videolarını Godot'nun .ogv'sine çevirir; ffmpeg ister, §4.18 sonu), koylu_hazirla.py (hazır CC0 köylüleri art/hazir'deki zip'lerden assets/characters'a alır, §4.54), koy_onizle.tscn (köyün ekran görüntüsü: medeniyet, seviye, saat; §4.63), qa_sim.gd (çevrimiçi 3'e 3 + YZ dünyasını ağsız oynatıp tutarlılık, kayıt ve görüntü denetler; `cok_oyunculu.md` sonu), paketle.py (dağıtım zip'i)
```
Autoload'lar: `EventBus` (sinyaller), `GameData` (JSON yükleme/doğrulama), `GameState` (tek durum nesnesi + komutlar), `GameClock` (zaman ve advance), `SaveSystem`, `Sound` (ses, §4.29).

### 4.8 Doğrulama
- Değişiklikten sonra mümkünse betik hatalarını kontrol et: `godot --headless --path . --quit`. Godot 4.7.2 yolu (klasör içinde, çıktı veren console sürümü): `C:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`. Yeni dosya eklendikten sonra önce `--headless --path . --import` çalıştır.
- Çekirdek kurallar (savaş, üretim, maliyet) için `tests/` altında headless çalışan küçük testler yaz.
- Testler: `tests/test_*.gd` dosyaları `TestCase`'ten türer, `test_` ile başlayan her metot bir testtir. Çalıştırma: `godot --headless --path . -s res://tests/run_tests.gd` (başarısızlıkta çıkış kodu 1).

### 4.9–4.70 Ayrıntılı bölümler: `docs/mimari/` (dizin)
- **Kural:** §4.9–§4.48 (uygulanmış sistemlerin ayrıntısı) 2026-12-13'ten beri `docs/mimari/` altındaki dosyalarda; metin
  aynen taşındı, bölüm numaraları ve karar tarihleri korundu. Bu dosyalar CLAUDE.md'nin parçasıdır, kararların tek
  kaynağı yine bu ikisidir. **Bir konuda çalışmadan önce aşağıdaki dizinden o konunun dosyasını oku** (kod, kayıt biçimi,
  veri alanları, tuzaklar orada). Bir başka bölüme "§4.x" diye gönderme görürsen dizinden dosyasını bul.
- Yeni karar veya yeni sistem: ilgili `docs/mimari/` dosyasına yazılır (yeni bölüm numarasıyla, tarihli); bu dizine tek
  satır eklenir. Yeni konu hiçbir dosyaya uymuyorsa yeni dosya açılır. CLAUDE.md'nin bu çekirdeği kısa tutulur.
- §8'in eski, tam hali `docs/mimari/durum_gecmisi.md`; eski oturum günlükleri `docs/handoff_arsiv.md`.

| § | Konu | Dosya |
|---|---|---|
| 4.9 | Veri katmanı: `GameDb`, `DataCheck`, etki anahtarları | `docs/mimari/veri_durum_kayit.md` |
| 4.10 | Durum, simülasyon, kayıt, göç, kayıtlı oyunlar | `docs/mimari/veri_durum_kayit.md` |
| 4.11 | 3B görünümler: `EntityView`, sekme geçişi, Araziler/Köy/Harita, köy yerleşimi | `docs/mimari/gorunumler_arayuz.md` |
| 4.12 | Arayüz: Theme, HUD, paneller, arayüz tuzakları | `docs/mimari/gorunumler_arayuz.md` |
| 4.13 | Ordu ve eğitim, köy emri (sürekli üretim, eşik) | `docs/mimari/ordu_harita_baskin.md` |
| 4.14 | Harita, seferler, raporlar, rapor düzeni | `docs/mimari/ordu_harita_baskin.md` |
| 4.15 | Eşkıya baskınları, yürüyen baskın ordusu, açlık, pazar, görevler, ayarlar | `docs/mimari/ordu_harita_baskin.md` |
| 4.16 | Temalı binalar: üretim binaları, Hamam, Ahır, Silahhane | `docs/mimari/binalar_arastirma.md` |
| 4.17 | Vali: tek havuz sıra, otomatik geliştirme, odak, "Sen yokken" | `docs/mimari/vali.md` |
| 4.18 | Kahraman: maceralar, envanter, görünüm, macera sırası | `docs/mimari/kahraman.md` |
| 4.19 | Low-poly modeller, araziler, harita kareleri, portre/simge, Genel Bakış | `docs/mimari/gorseller.md` |
| 4.20 | Köy yaşamı (kapalı) | `docs/mimari/ortam_ses.md` |
| 4.21 | Rakip beylikler: büyüme, saldırılar, yenilgide savunma artışı (tabi etme 2026-12-21'de kalktı) | `docs/mimari/rakipler.md` |
| 4.22 | Birden çok köy, konumlu seferler, Göçer, fetih | `docs/mimari/koyler_fetih.md` |
| 4.23 | Bölgeler ve Zafer Puanı | `docs/mimari/zafer_unvan_tempo.md` |
| 4.24 | Unvanlar ve kilitler | `docs/mimari/zafer_unvan_tempo.md` |
| 4.25 | Sıralama ve rekabet | `docs/mimari/zafer_unvan_tempo.md` |
| 4.26 | Tempo ve denge turu, `tools/tempo_sim.gd` | `docs/mimari/zafer_unvan_tempo.md` |
| 4.27 | Görevler ve rehber sırası, açılış ekranı, Nasıl Oynanır, tur sonu | `docs/mimari/gorevler_rehber.md` |
| 4.28 | Çok oyunculu: `PlayerState`, komutlar, sunucu, PvP, yayın, dağıtım | `docs/mimari/cok_oyunculu.md` |
| 4.29 | Ses, medeniyet sesleri | `docs/mimari/ortam_ses.md` |
| 4.30 | Elçilik ve ittifaklar (tarihçe; yerini §4.45 aldı), destek birlikleri | `docs/mimari/takimlar_lobi.md` |
| 4.31 | Kasaba: bitişik köyler | `docs/mimari/koyler_fetih.md` |
| 4.32 | Kervanlar | `docs/mimari/koyler_fetih.md` |
| 4.33 | Medrese ve araştırma ağacı | `docs/mimari/binalar_arastirma.md` |
| 4.34 | Oyun kurulumu, harita boyutları, "Oyun kur", harita performansı | `docs/mimari/harita_kurulum.md` |
| 4.35 | Medeniyetler: Osmanlı ve Roma, bina adları, Gemini görselleri | `docs/mimari/medeniyetler.md` |
| 4.36 | Ortam efektleri: duman, rüzgâr, su, nehir | `docs/mimari/ortam_ses.md` |
| 4.37 | 2B bina resimleri (Osmanlı köyü), dönen parçalar | `docs/mimari/gorseller.md` |
| 4.38 | Şehir görünümü, mahalle evleri, Cami/İbadethane güçlendirmeleri | `docs/mimari/binalar_arastirma.md` |
| 4.39 | Saray, seçkin birlikler, hükümdarlar | `docs/mimari/binalar_arastirma.md` |
| 4.40 | Haritada nehirler, köprüler, medeniyet bayrakları | `docs/mimari/harita_kurulum.md` |
| 4.41 | Başlangıç menüsü: medeniyet seçimi | `docs/mimari/medeniyetler.md` |
| 4.42 | Vikingler | `docs/mimari/viking_japon.md` |
| 4.43 | Feodal Japonya | `docs/mimari/viking_japon.md` |
| 4.44 | Araziler Gemini çizimiyle (geri alındı) | `docs/mimari/gorseller.md` |
| 4.45 | Takım modları | `docs/mimari/takimlar_lobi.md` |
| 4.46 | Yapay zekâ oyuncular | `docs/mimari/takimlar_lobi.md` |
| 4.47 | Haritada oyuncular ve sınırlar belirgin | `docs/mimari/takimlar_lobi.md` |
| 4.48 | Oyun öncesi lobi | `docs/mimari/takimlar_lobi.md` |
| 4.49 | Anasayfa, oyundan anasayfaya dönüş, oyunu durdurma | `docs/mimari/gorevler_rehber.md` |
| 4.50 | Ortak saldırı (takımın kampta toplanan ordusu) | `docs/mimari/takimlar_lobi.md` |
| 4.51 | Kuşatma Atölyesi, koçbaşı ve mancınık | `docs/mimari/binalar_arastirma.md` |
| 4.52 | Olay canlandırmaları: uçan ödül simgeleri, akan sayılar, inşaat tozu, üretim sayıları, baskın halesi | `docs/mimari/ortam_ses.md` |
| 4.53 | Gün ışığı döngüsü, bulut gölgeleri, kuşlar, üst çubukta oyun saati | `docs/mimari/ortam_ses.md` |
| 4.54 | Hazır CC0 köylüler (Quaternius) ve şehir sokaklarında köy yaşamı | `docs/mimari/ortam_ses.md` |
| 4.55 | Mevsimler (üretim, yolculuk, görünüş), mevsime göre ezan, Roma çanı | `docs/mimari/ortam_ses.md` |
| 4.56 | + basma: parşömenler, eşya artıları, yanma, basma ekranı | `docs/mimari/kahraman.md` |
| 4.57 | Altın: hazine, altın damarları, ganimet, haraç, kese; seçkin birlik ve hükümdar bedeli | `docs/mimari/altin_pazar.md` |
| 4.58 | Çarşı: eşya ve parşömen alım satımı (altınla), vergi, gezgin tüccarlar | `docs/mimari/altin_pazar.md` |
| 4.59 | Turlu savaş: çevrimiçinde insan oyuncular arası savaşlar tur tur, destekler katılır, geri çekilme | `docs/mimari/cok_oyunculu.md` |
| 4.60 | Hayvancılık: Ağıl, koyun/sığır/at sürüsü, mevsimli doğum, kış yemi, atlıya at, öküz, satış, yağma | `docs/mimari/hayvancilik.md` |
| 4.61 | Hayvancılık 2. sürüm: süt, kesim (deri, et), öküzle tarla, Tabakhane (deri eşya), Aşhane (yemek, can) | `docs/mimari/hayvancilik.md` |
| 4.62 | Binalar yeniden low-poly 3B (dört medeniyet), gece ışıkları, `params.scale`, parça birleştirme | `docs/mimari/gorseller.md` |
| 4.63 | Köy: binalar sokağa dönük (arka yüzler aynalanır), binaya göre arsa boyutu ve yeni yerleşim, meydan ve sokak dekorları, Ağıl/Tabakhane/Aşhane ve Atölye medeniyete göre | `docs/mimari/gorseller.md` |
| 4.64 | Bölgeyi nüfus tutar (beylikler ve takımlar dahil), ZP köyde birikir, Reis'le geçer, mancınık Konak'ı yıkınca silinir | `docs/mimari/zafer_unvan_tempo.md` |
| 4.65 | Kahramanda çanta (ordunun taşıması), ayakkabı (kahramanlı ordunun hızı), canlandırma parşömeni (macera, Çarşı, Medrese) | `docs/mimari/kahraman.md` |
| 4.66 | Yürüyüş modülü (`core/March`): yol süresi ve ordunun taşıması tek yerde, yolcuya göre hız | `docs/mimari/ordu_harita_baskin.md` |
| 4.67 | Çarpışma modülü (`core/Engagement`): saldıran taraf ve savaş sonrası tek yerde; kamp saldırısında Hamam | `docs/mimari/ordu_harita_baskin.md` |
| 4.68 | Değer kaynakları: ordu hızı, taşıma, eğitim süresi, tüketim toplamı ve Genel Bakış açıklaması aynı satırlardan | `docs/mimari/ordu_harita_baskin.md` |
| 4.69 | Gerçekçi görsel yön (hazır paket serbest); ışık ve atmosfer: gökyüzü ortam ışığı, SSAO/SSIL, parlama, AgX, güneş sol üstten | `docs/mimari/gorseller.md` |
| 4.70 | Blender/Gemini .glb bina sarmalayıcısı (`GlbBuildingModel`), Osmanlı Merkez Konak 1–3 | `docs/mimari/gorseller.md` |
| 4.71 | Puan sıfırlama parşömeni (macera, Çarşı, Medrese; kayıt v59) | `docs/mimari/kahraman.md` |
| 4.72 | Yeni doğa (Köy surunun dışı): dokulu ağaçlar (CC BY, atıf zorunlu), mevsim rengi malzemede, zemin shader'ı, yol maskesi, MSAA ×4, `--bench` | `docs/mimari/gorseller.md` |

## 5. Oyun tasarımı (prototipte çalışan kurallar)

Aşağıdaki sayılar prototiple aynıdır ve `data/` dosyalarına taşınacaktır. "Hız" = oyun hızı çarpanı.

### 5.1 Kaynaklar
- Dört kaynak: **Kereste (wood), Kil (clay), Demir (iron), Tahıl (crop)**.
- Başlangıç: her kaynaktan 750.
- **Hayvanlar** (Görkem, 2026-12-16; §4.60–4.61): her köyün sürüsü (koyun, öküz, at; Ağıl ve Ahır'da doğar, mevsime
  bağlı). Koyun yıl boyu tahıl yer, süt verir (Çarşı'da altına), kesilince deri (Tabakhane: kahraman eşyası) ve et
  (Aşhane: kahramanın canı); tarla yükseltmesi ve kuşatma öküz, atlılar at ister; kışın üretim düşer; kazanan
  saldıran sürünün %15'ini götürür.
- **Altın** (Görkem, 2026-12-15; §4.57): beşinci, nadir kaynak; köyde değil oyuncunun hazinesinde (sınırsız, yağmalanmaz). Altın damarı ilhakı, oba/beylik ganimeti, haraç ve macera kesesiyle gelir; seçkin birlikler ve hükümdarlar ister.
- **Depo** kereste/kil/demir kapasitesini, **Tahıl Ambarı** tahıl kapasitesini belirler. Kapasite tablosu (seviye 0–10):
  `[800, 1200, 1700, 2300, 3100, 4000, 5000, 6300, 7800, 12000, 16000]` (tempo turu: son iki seviye 9.600 / 11.800'den; Hamam, Ahır ve Silahhane en üste çıkabilsin diye)
- Kapasiteyi aşan üretim kaybolur. Maliyeti kapasiteyi aşan bir şey inşa edilemez.

### 5.2 Kaynak alanları
- 18 alan. Sıra (iç halka 6, dış halka 12):
  `wood, crop, clay, crop, iron, crop, wood, clay, iron, crop, wood, clay, iron, crop, wood, clay, iron, crop` → 4 kereste, 4 kil, 4 demir, 6 tahıl.
- Adları: Ormanlık, Kil Ocağı, Demir Madeni, Tarla. Hepsi seviye 0'da başlar, en fazla seviye 10.
- Saatlik üretim (hız ×1), seviye 0–10: `[4, 10, 18, 30, 44, 66, 100, 140, 200, 290, 400]` (tempo turu: prototipin tablosu ×2). Gerçek üretim = tablo × hız × (1 + vaha bonusu).
- Yükseltme maliyeti = taban × 1.62^mevcut_seviye, 5'e yuvarlanır. Tabanlar:
  - Ormanlık: kereste 40, kil 100, demir 50, tahıl 60
  - Kil Ocağı: 80 / 40 / 80 / 50
  - Demir Madeni: 100 / 80 / 30 / 60
  - Tarla: 70 / 90 / 70 / 20
- Süre = 180 sn × 1.55^mevcut_seviye × 0.92^(Merkez Konak seviyesi) ÷ hız.
- **Mevsimler** (Görkem, 2026-12-15; §4.55): yıl 30 oyun günü, tur ilkbaharda başlar; yaz tahıl +%15, sonbahar kereste
  +%10, kış tahıl −%25 ve tüm yolculuklar ×1,25.

### 5.3 Nüfus ve tahıl tüketimi
- Nüfus = alan ve binaların seviyelerine göre nüfusu. **Seviyeyle artar** (Görkem, 2026-12-15): 1–3. seviyeler +1,
  4–6 +2, 7–9 +3, 10. +4 (`balance.json › population_per_level`; seviye 10'da bir alan/bina toplam 22, önceden 10).
  Maliyet çiplerinde "+N" nüfus görünür. Nüfusa bağlı eşikler tempo ölçümüyle büyütüldü: unvanlar Zaim 135, Alaybeyi
  330, Sancakbeyi 600, Beylerbeyi 1130 (100/200/350/600'den); nüfus görevleri 55/245/425/690/890/1600; eşkıya
  baskınında nüfus/18 (12'den). Ayrıntı `docs/mimari/zafer_unvan_tempo.md` sonu.
- Saatlik tahıl tüketimi = (nüfus + ordu tüketimi) × hız. Net tahıl = tahıl üretimi − tüketim.
- **Açlık:** Tahıl 0'ın altına düşerse eksik miktar bir sayaçta birikir; her 60 birim açıkta köydeki en çok tahıl tüketen birlikten biri köyü terk eder.

### 5.4 Binalar (prototip binaları en fazla seviye 10)
Maliyet = taban × 1.5^mevcut_seviye (5'e yuvarlanır). Süre = taban_süre × 1.45^mevcut_seviye × 0.92^(Konak seviyesi) ÷ hız.

| Kimlik | Ad | Taban maliyet (ker/kil/dem/tah) | Taban süre | Gereksinim | Etki |
|---|---|---|---|---|---|
| konak | Merkez Konak | 70/40/60/20 | 260 sn | — (seviye 1 başlar) | İnşaat süresi × 0.92^seviye; her 3 seviyede 1 vaha ilhak hakkı (tabiiyet hakkı 2026-12-21'de kalktı) |
| depo | Depo | 130/160/90/40 | 220 sn | — | Kapasite tablosu |
| ambar | Tahıl Ambarı | 80/100/70/20 | 200 sn | — | Tahıl kapasitesi |
| kisla | Kışla | 210/140/260/120 | 400 sn | Konak 3 | Eğitimi açar; süre × 0.9^(seviye−1) |
| sur | Sur | 70/90/170/70 | 300 sn | Konak 2 | Savunma × (1 + 0.05·seviye), sabit savunma 10 + 12·seviye |
| pazar | Pazar | 80/70/120/70 | 320 sn | Konak 3, Depo 1 | Takas oranı 0.6 + 0.04·seviye |
| siginak | Sığınak | 40/50/30/10 | 120 sn | — | Baskında kaynak başına gizlenen: `[0,120,200,300,420,560,720,900,1100,1320,1560]` |
| degirmen | Değirmen (en fazla 5) | 450/400/350/150 | 600 sn | Konak 5 + bir Tarla 5 | Tahıl üretimi +%5·seviye |
| hizarhane | Hızarhane (en fazla 5) | 420/480/320/180 | 600 sn | Konak 5 + bir Ormanlık 5 | Kereste üretimi +%5·seviye |
| kiremithane | Kiremithane (en fazla 5) | 380/420/360/180 | 600 sn | Konak 5 + bir Kil Ocağı 5 | Kil üretimi +%5·seviye |
| dokumhane | Dökümhane (en fazla 5) | 500/420/300/200 | 600 sn | Konak 5 + bir Demir Madeni 5 | Demir üretimi +%5·seviye |
| hamam | Hamam | 280/320/200/240 | 450 sn | Konak 4, Kışla 1 | Kazanılan savaşta düşenlerin %3·seviyesi iyileşir |
| ahir | Ahır | 350/300/400/150 | 500 sn | Kışla 5 | Akıncıyı eğitir; atlı eğitimi × 0.9^(seviye−1); atlı tahıl tüketimi −%3·seviye |
| silahhane | Silahhane | 320/280/410/160 (demir 2026-12-06'da 480'den: 9→10 depoya sığsın) | 550 sn | Konak 5, Kışla 3 | Birlik donanımı araştırması (seviye ≤ bina seviyesi), donanım başına +%2 saldırı/savunma |
| medrese | Medrese | 260/240/180/120 | 450 sn | Konak 4, Kışla 1 | Araştırma ağacı (§4.33): kademeler seviye 1 / 4 / 7'de açılır, araştırma süresi −%4·seviye |
| saray | Topkapı Sarayı (Roma'da Palatium) | 400/400/380/300 | 900 sn | Konak 10, yalnızca başkent | Yeniçeri / Praetorianus eğitir; 5. seviyeden hükümdar (§4.39) |
| atolye | Kuşatma Atölyesi (Tophane / Ballistarium / Vígsmiðja / Kōjō-sho) | 400/320/410/180 | 600 sn | Konak 5, Silahhane 3 | Koçbaşı (1) ve Mancınık (5) eğitir; eğitim × 0.9^(seviye−1) (§4.51) |
| agil | Ağıl (Roma Ovile, Viking Fjós, Japon Bokujō; surun dışında) | 120/150/60/80 | 240 sn | Konak 2 | Koyun ve öküz barınağı: doğum, kapasite ve ürün kapasitesi seviyeye göre; kesim (`livestock.json`, §4.60–4.61) |
| tabakhane | Tabakhane (surun dışında) | 300/220/180/120 | 450 sn | Konak 5, Ağıl 3 | Deriden kahraman zırhı/miğferi/kalkanı; dereceler 1/4/7/10'da, süre −%3·seviye (§4.61) |
| ashane | Aşhane (surun dışında) | 150/180/100/120 | 300 sn | Konak 3, Ağıl 1 | Etten yemek (Çorba 1, Kebap 5, Ziyafet 10; kahramanın canı), süre −%4·seviye (§4.61) |
| cami | Cami (Roma'da Templum) | 300/320/220/180 | 500 sn | Konak 5 | Medeniyete göre (§4.38): Osmanlı bu köyden saldırı +%1, nüfus tüketimi −%2, piyade eğitimi −%2, sadakat toparlanması +%10 ve düşüşü −%3; Roma köy savunması +%1, iyileşme +%1, kahraman diriltme −%3 ve iyileşme +%3, üretim +%2 (Görkem, 2026-12-18; önceden +%0,5; Viking ve Japonya da) (hepsi seviye başına) |

Sonraki binalar prototipte yok (yol haritası 6, Onur'un onayladığı sayılar; Elçilik (2026-12-06) 2026-12-12'de kaldırıldı; Medrese Görkem'in, 2026-12-07; Cami Görkem'in, 2026-12-11; Kuşatma Atölyesi Görkem'in, 2026-12-14; Ağıl, Tabakhane, Aşhane Görkem'in, 2026-12-16).

- **İnşaat kuyruğu:** Aynı anda 1 arazi + 1 köy inşaatı (paralel). İptal edilince kaynakların tamamı iade edilir.

### 5.5 Birlikler
| Kimlik | Ad | Saldırı | Sav. piyade | Sav. atlı | Hız (kare/sa) | Taşıma | Tahıl/sa | Maliyet (ker/kil/dem/tah) | Süre | Kışla |
|---|---|---|---|---|---|---|---|---|---|---|
| mizrakci | Mızrakçı | 10 | 35 | 50 | 7 | 40 | 1 | 95/75/40/40 | 900 sn | 1 |
| gozcu | Gözcü (keşifçi) | 0 | 10 | 5 | 18 | 0 | 1 | 150/110/40/30 | 800 sn | 2 |
| kilic | Kılıç Ustası | 45 | 30 | 25 | 6 | 50 | 1 | 100/110/140/40 | 1300 sn | 3 |
| akinci | Akıncı (atlı) | 90 | 25 | 40 | 15 | 90 | 2 | 300/260/340/90 | 2300 sn | — (Ahır 1; prototipte Kışla 5) |
| gocer | Göçmen (yeni köy; 2026-12-14'e kadar Göçer) | 0 | 20 | 20 | 5 | 0 | 1 | 1500/1500/1500/1500 | 10800 sn | — (Konak 8) |
| subasi | Reis (fetih; 2026-12-14'e kadar Subaşı) | 40 | 50 | 40 | 4 | 0 | 4 | 1800/1600/1400/1800 | 14400 sn | — (Konak 10 + Kışla 5) |
| yeniceri | Yeniçeri (seçkin; Roma'da Praetorianus 55/80/60, hız 5; Vikinglerde Varang Muhafızı 80/50/40) | 70 | 60 | 45 | 6 | 40 | 2 | 400/300/450/150 | 3000 sn | — (Saray 1 + Silahhane 5) |
| kocbasi | Koçbaşı (savaştan önce Suru yıkar, §4.51) | 50 | 25 | 60 | 4 | 0 | 3 | 800/400/350/90 | 3600 sn | — (Atölye 1) |
| mancinik | Mancınık (zaferden sonra bina vurur, §4.51) | 60 | 50 | 15 | 3 | 0 | 5 | 750/1000/600/90 | 7200 sn | — (Atölye 5) |

- **Hayvan bedeli** (§4.60): atlılar (Akıncı ve karşılıkları) 1 at, koçbaşı 2, mancınık 4 öküz (`units.json › animals`);
  Tarla yükseltmesi de öküz harcar (§4.61).
- Eğitim süresi (birim başına) = süre × 0.9^(eğitim binası seviyesi−1) ÷ hız. Her eğitim binasının kuyruğu sıralı işler, Kışla ve Ahır paralel; birlikler tek tek teslim edilir.
- Ordu tüketimi köydeki ve seferdeki tüm birlikleri kapsar.

**NPC birlikleri:** Eşkıya (25/20/15, taşıma 50), Eşkıya Okçusu (15/30/35, taşıma 40), Kurt (12/18/12), Yaban Domuzu (20/28/24), Ayı (35/55/45). Hayvanlar ganimet taşımaz.

### 5.6 Savaş formülü
- Saldırı gücü A = Σ(saldırı × adet). Atlı payı = atlıların saldırı gücü / A.
- Savunma gücü D = sabit + Σ adet × (sav_piyade × (1 − atlı payı) + sav_atlı × atlı payı); sonra D × bonus.
- A > D ise saldıran kazanır: saldıranın kayıp oranı = (D/A)^1.5, savunanın tamamı ölür.
- Aksi halde savunan kazanır: saldıranın tamamı ölür, savunanın kayıp oranı = (A/D)^1.5.
- Kayıplar adet × oran, en yakın tam sayıya yuvarlanır.

### 5.7 Dünya haritası
- 15 × 15, seed'e dayalı değer gürültüsüyle arazi: Çayır, Orman, Tepelik, Göl. Köy (0,0) her zaman çayır.
- **10 Eşkıya Obası:** Köye uzaklık ≥ 2, göl üzerinde değil. Seviye = sınırla(yuvarla(uzaklık/2.4 + rastgele·0.8), 1, 4). Birlikler: eşkıya 4 + 5·seviye + (0–3); seviye ≥ 3 ise okçu 3·seviye + (0–2). Başlangıç ganimeti her kaynaktan 260·seviye. Ganimet saatte seviye × 18 × hız artar, üst sınır 700·seviye. **Obalar zamanla güçlenir** (Görkem, 2026-12-14): her 3 oyun gününde bir seviye, en çok 7 (`docs/mimari/rakipler.md` sonu).
- **6 Vaha:** Rastgele bir kaynak türü, seviye 1–3. Savunanlar: Sv1 kurt 5–8; Sv2 kurt 6 + domuz 4–6; Sv3 domuz 6 + ayı 3–4. Kendi kaynağından ganimet 400·seviye; saatte seviye × 30 × hız artar, üst sınır 900·seviye.
- Savunanları sıfırlanan oba/vaha, 6 saat ÷ hız sonra tam güçle yeniden dolar.
- **Yolculuk süresi** = uzaklık (Öklid) ÷ en yavaş birliğin hızı × 3600 ÷ hız (saniye). Dönüş aynı süre. Hesap tek yerde: `core/March` (§4.66).
- **Keşif:** Yalnızca gözcülerden oluşan sefer. Hedefteki birlikleri ve ganimeti rapor eder. Hedefte gözcü varsa
  gözcüler karşılaşır (Görkem'in isteği, 2026-12-11; `core/Scouting`, `units.json › scout_power`
  10): gözleme gücü A > D ise keşif başarılı, saldıran gözcülerin (D/A)^1,5'i düşer; değilse keşif başarısız,
  saldıran gözcülerin hepsi düşer. **Savunan gözcüler hiç ölmez** (Görkem, arkadaş denemesi 2026-12-13; önceden
  savaştaki gibi onlar da kayıp veriyordu; `defender_ratio` hep 0). Oyuncu köyünde kasabanın ve
  köydeki desteklerin gözcüleri savunur; savunana "X keşfi: köyün" raporu gider (`scout: true`). Gözcüsü olmayan hedef
  (obalar, vahalar) eskisi gibi kayıpsız görülür. **Rakiplerin gözcüleri (Görkem onayladı, 2026-12-11):**
  `rivals.json › troops`'a gözcü 2 + 2 × seviye (seviye 1'de 4, 3'te 8, 10'da 22);
  keşfe karşı korurlar ve savunmaya katılırlar, saldırı ordusuna katılmazlar (`Rivals.army_for`). Testler `test_pvp.gd › test_scouts_duel_like_battle`,
  `test_scout_fails_against_stronger_watch`.
- **Nehirler** (§4.40): köprüsüz her geçiş yola +1,5 kare ekler; ordular daha kısaysa köprüden dolanır; nehre köy
  kurulmaz.
- **Yağma:** Savaş sonrası hayatta kalanların taşıma kapasitesi kadar ganimet, hedefteki kaynaklardan orantılı alınır.
- **Vaha ilhakı:** Vahanın savunanları sıfırsa, kahraman (Bey) oraya gidince ilhak edilir (Görkem'in kararı, 2026-12-11; tıklamayla ilhak kaldırıldı). İlhak hakkı = taban(Konak seviyesi / 3), bütün köylerin hakları ortak havuz (Görkem, 2026-12-18; önceden köy başına). İlhak edilen vaha kendi kaynağının üretimine +%25 verir ve bir daha dolmaz. **Vahalar ve altın damarları da zamanla güçlenir** (Görkem, 2026-12-15): her 3 oyun gününde bir seviye, en çok 6 (6. seviyede 15 domuz, 9–10 ayı); ilhaklı vaha büyümez; ayrıca hayvanlar her oyun günü %10 artar, sınırsız (Görkem, 2026-12-21). İlhaklı vaha ve damar serbest bırakılabilir (harita karesi, Beylik sekmesi; hayvanlar yeniden dolma süresi sonra döner) (`docs/mimari/rakipler.md` sonu).
- **Beylikler gelişir** (Görkem, 2026-12-16; `RivalGrowth`, `rivals.json › growth`): 4. seviyeden her 4 oyun gününde
  bir yakında köy kurar (en çok 3), 3. seviyeden yakındaki sahipsiz vahaları alır (bekçi bırakır, ordusu her vahayla
  +%10), 6. seviyeden zayıf bir beyliğin merkezini alır ya da oyuncunun tuttuğu merkezin sadakatini düşürüp köyü alır;
  köyleri ve aldıkları ana beyliğe sayılır (`docs/mimari/rakipler.md` sonu).

### 5.8 Eşkıya baskınları (oyuncu köyüne)
- Ayarlardan açılıp kapatılabilir. İlk baskın 5 oyun saati sonra; sonrakiler 3,2–5,6 oyun saati arayla (÷ hız; ×25'te prototipteki 12 dk ve 8–14 dk), en az 3 gerçek dakika sonra.
- Baskın ordusu obadan köye yürür (7 kare/sa ÷ hız, en az 15 gerçek sn); yürüyüş boyunca uyarı gösterilir.
  Yoldayken o obaya yağma seferi gönderilirse ordular yolda savaşır (§4.15).
- Saldıranlar: eşkıya = 3 + 3·min(baskın sayısı, 10) + taban(nüfus/12); baskın sayısı ≥ 2 ise okçu = taban(1.5·min(baskın sayısı, 10)).
- Savunma: köydeki birlikler, sabit 10 + 12·sur, bonus 1 + 0.05·sur.
- Eşkıyalar kazanırsa, sığınağın gizlediği miktarın üstündeki kaynaklardan taşıma kapasiteleri kadar çalarlar.

### 5.9 Pazar
- Bir kaynaktan X ver, başka bir kaynaktan taban(X × takas oranı) al.

### 5.10 Görevler (ödül: her kaynaktan belirtilen miktar, kapasiteyle sınırlı)
1. İlk kereste: bir Ormanlık seviye 1 → 100
2. Bereketli tarlalar: 6 tarlanın hepsi seviye 1 → 150
3. Depo inşa et → 150
4. Merkez Konak seviye 3 → 250
5. Kışla inşa et → 250
6. Toplam 5 Mızrakçı → 300
7. Keşif raporu al → 300
8. Bir eşkıya obasını yağmala (zafer) → 400
9. Sur seviye 3 → 500
10. Bir vaha ilhak et → 800

### 5.11 Raporlar
- Türler: Keşif, Yağma (zafer/yenilgi), Savunma (baskın), Macera (kahraman). En fazla 40 rapor, yeniler üstte, okunmamış sayısı sekmede rozet olarak görünür. Hamam iyileşmesi ("İyileşen" sütunu) ve kahraman satırı raporda görünür.
- İçerik: gönderilen/kaybedilen birlikler, savunan birlikler ve kayıpları, ganimet veya çalınan kaynak, saldırı ve savunma gücü.

## 6. Arayüz (PC greybox)

- **Üst çubuk:** Oyun adı + köy adı, 4 kaynak (değer / kapasite, doluluk çubuğu, saatlik net üretim; tahıl eksideyse kırmızı), nüfus, oyun hızı, ayarlar düğmesi.
- **Sekmeler:** Araziler, Köy, Harita, Ordu, Kahraman, Raporlar, Görevler, İstatistikler, Beylik (kısayol 1–9; + Ayarlar).
- **Sağ kenar paneli:** İnşaat kuyrukları (geri sayım + ilerleme çubuğu + iptal), kışla eğitim kuyruğu, yoldaki seferler, köydeki ordu.
- **Seçim paneli:** Seçilen alan, bina veya harita karesi için ayrıntı, maliyet (yetmeyen kaynak kırmızı), süre, işlem düğmesi ve düğmenin neden devre dışı olduğu.
- Baskın uyarısı: üstte kırmızı şerit + geri sayım.
- Bildirimler: altta kısa süreli mesajlar (inşaat bitti, zafer, yenilgi vb.).
- Renk kimliği (prototipten): lacivert/İznik mavisi `#1F4E9C` ana renk, turkuaz `#178A8A` ikincil; kaynak renkleri kereste `#3F7D4E`, kil `#B4643C`, demir `#687690`, tahıl `#C79E23`. Godot'da bir `Theme` kaynağında toplanır.

## 7. Yol haritası

1. **Faz 1: İskelet.** Proje, autoload'lar, JSON veri yükleme, durum, zaman, kayıt, üst çubuk, köy ekranı (yer tutucu bloklar), inşaat kuyruğu.
2. **Faz 2: Araziler.** Altıgen alanlar, yükseltme, üretim özeti.
3. **Faz 3: Ordu.** Kışla, eğitim kuyruğu, birlik kartları.
4. **Faz 4: Harita.** 15×15 harita, obalar, vahalar, keşif, yağma, dönüş, ilhak, raporlar.
5. **Faz 5: Baskınlar, pazar, görevler, ayarlar, açlık.** Bu fazın sonunda prototipin birebir karşılığı tamamlanmış olur.
6. **Sonrası (Onur ile karar verilir):** ✅ Anadolu/Osmanlı temalı yeni binalar, ✅ vali (Onur'un eklediği), ✅ kahraman sistemi (+ maceralar), ✅ stil (low-poly binalar + araziler), ✅ köy yaşamı. ✅ yapay zekâ rakip beylikler (§4.21). Kalanlar: birden fazla köy, mobil uyarlama, çok oyunculu sunucu, denge turu.

## 7.1 Oyun planı (Onur, 2026-09-30)

**`docs/OYUN_PLANI.md`** (yeni oturumda HANDOFF'tan sonra okunur): oyun modu **Zafer Puanı** (bölgeler, bölgede en yüksek nüfusa sahip olan günlük ZP toplar (2026-12-16, §4.64), ZP köyde birikir, köyü alan ZP'yi alır, tur sonunda en çok ZP kazanır); tur ×1'de ~1 ay, arkadaşlarla ×2 sunucuda ~2 hafta; zevk unsurları unvanlar + kilitler ve sıralama; önce tek oyunculu oyun biter, sonra sürekli açık sunucuda çok oyunculu deneme. Sıra: (1) birden çok köy + fetih → (2) bölgeler + ZP → (3) unvanlar → (4) sıralama → (5) tempo/denge → (6) bitmiş oyun hissi → (7) çok oyunculu sunucu.

## 8. Şu anki durum

Kısa özet (2026-12-13). Adım adım tam geçmiş: `docs/mimari/durum_gecmisi.md`; son oturumlar ve açık konular:
`docs/HANDOFF.md`.

- **Tamamlananlar:** Faz 1–5 (prototipin birebir karşılığı); yol haritası 6 (temalı binalar, vali, kahraman, low-poly
  stil, köy yaşamı — kapalı, rakip beylikler); oyun planı adım 1–7 (birden çok köy + fetih, bölgeler + ZP, unvanlar,
  sıralama, tempo, bitmiş oyun hissi, çok oyunculu sunucu). Sonrasında: ses, kasaba, kervanlar, Medrese ve araştırma
  ağacı, oyun kurulumu ve harita boyutları, dört medeniyet (Osmanlı, Roma, Vikingler, Feodal Japonya), Gemini çizimli
  Osmanlı/Viking/Japon köyleri, şehir görünümü, İbadethane, Saray ve hükümdarlar, nehirler, takım modları (Elçilik
  kaldırıldı), yapay zekâ oyuncular, oyun öncesi lobi.
- **Yayında:** v0.9.0 (2026-12-18 akşam, GitHub Release; kayıt v58; v0.8.2 ile uyumsuz). Aşağıdaki "main'de
  yayınlanmamış" maddesinin hepsi ve sur içi bahçeler v0.9.0'da. Önceki: v0.8.2 (2026-12-13 gece; kayıt v43).
  İçinde: hükümdar seferi, anasayfa/menüler, durdurma, tur bitince oyun biter, sunucu yetiştirmesi ve hız, girişte
  ad/şifre denetimi, tahta-parşömen köşeli arayüz, bey ekranında Omni videosu, dalgalanan bayraklar, Japon binaları üç
  aşamalı (A grubu + Sığınak/Değirmen/Hızarhane insan ölçeğinde). `balance.test_tools` false (YZ oyuncu ve "Tüm
  hammaddeleri doldur" yalnızca test araçlarıyla; denemek için geçici true).
- **v0.9.0'da gelenler (2026-12-14 – 2026-12-18; kayıt v58, v0.8.2 ile uyumsuz):** ortak saldırı (§4.50), savaş gücü
  dökümü, Kuşatma Atölyesi (§4.51), beyliklerin aklı ve gelişmesi (köy, vaha, bölge merkezi; §4.21 sonu), büyüyen obalar
  ve vahalar, mevsimler (§4.55), altın ve Çarşı (§4.57–4.58), + basma ve el ile birleştirme (§4.56), turlu savaş
  (§4.59), takım raporları, Beylik sekmesi, hava ve gün düzeni sesleri (§4.53, `ortam_ses.md` sonu), yeni yürüyen
  ordular, hayvancılık (Ağıl, sürü, atlıya at, süt, kesim, Tabakhane, Aşhane, öküzle tarla; §4.60–4.61), bölgeyi nüfus tutar ve ZP köyde (§4.64), zafer/yenilgi sesleri kaldırıldı, inşaat bitme sesi kapalı, kahramanda çanta, ayakkabı ve canlandırma parşömeni (§4.65); 2026-12-18: modüller (§4.66–4.68), denetim ve QA düzeltmeleri, keşif bilgisi oyuncuya göre, turlu savaşın süresi küçük taraftan, ışık/atmosfer ve CC0 yüzey dokuları (§4.69), Gemini'nin Merkez Konak .glb'si (§4.70). Kitap tasarımı denendi, geri alındı. Son sohbetin özeti
  `docs/HANDOFF.md` en üstte.
- **main'de yayınlanmamış (2026-12-18 – 2026-12-22; kayıt v63, v0.9.0 ile uyumsuz; 854 test):** ilhak hakları ortak
  havuz, koçbaşı önizlemesi, İbadethane üretimi %2, puan sıfırlama parşömeni (§4.71); çevrimiçi düzeltmeleri (Görkem'in
  3v3 + 5 YZ oyunu), taşıma hızın kareköküyle, vaha hayvanları günde %10, ilhak serbest bırakma, YZ zorluğu, yalnızca
  başkentte kurulan binalar, kasabada Sur 10, mancınık beylik seviyesini düşürür, **tabi etme kalktı**; QA denemesi
  (`tools/qa_sim.gd`, `cok_oyunculu.md` sonu): 15 hata ve sunucuyu donduran olay döngüsü; YZ Göçmenle köy kurar, takım
  arkadaşları aynı bölgede başlar, YZ kahramanı savunur ve altınsız dirilir, YZ'ye eşkıya baskını yok, beylik saldırı
  oranı 1,5. Son sohbetin özeti `docs/HANDOFF.md` en üstte.
- **main'de yayınlanmamış, görsel (2026-12-22):** Köy surunun dışında gerçekçi ağaçlar, zemin ve yol (§4.72). Araziler ve
  Harita low-poly kalır; Görkem'in kararı: şimdilik iki tarz birlikte, o istemeden diğer görünümlere geçilmez.
- **Sıradaki:** Görkem'in bu değişiklikleri oyunda denemesi (sunucu yeniden başlatılmalı, takımlı yeni dünya) ve sonraki sürüm (v0.10); Görkem'in Gemini (Antigravity) ile yaptığı yeni çizim ve modelleri denetleyip oyuna almak (§4.70 kalıbı); QA raporunun denge bulgularına karar; Görkem'in son değişiklikleri (özellikle çevrimiçi ve hayvancılık) denemesi; Ağıl'ın Gemini çizimleri
  (§21); hayvancılığın ikinci aşaması (mera, yayla göçü, sürü baskınları) oynandıktan sonra; sonraki sürüm; Japon B grubunun kalan çizimleri (Gemini §15.4); dekor (§18) ve zemin dokuları (§19) Gemini'den.
- Mobil uyarlama şimdilik planda yok.
- Açık notlar:
  - Prototip fontları (Alegreya SC/Sans, IBM Plex Mono) eklenmedi; varsayılan font kullanılıyor.
