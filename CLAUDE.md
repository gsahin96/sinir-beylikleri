# Sınır Beylikleri: Proje Rehberi

Bu dosya her Claude oturumunun başında okunur. Proje kararlarının, oyun tasarımının ve çalışma kurallarının tek kaynağı budur. Önemli bir karar değiştiğinde bu dosya da güncellenir.

## 1. Proje özeti

- **Oyun:** Travian tarzı, gerçek zamanlı (zamanlayıcıya dayalı) köy kurma ve strateji oyunu. Adı ve görselleri özgündür; Travian'ın adı, görselleri veya birebir verileri kullanılmaz.
- **Tema:** Anadolu beylikleri / erken Osmanlı. İleride mimari bu temaya kayacak (konak, kervansaray, bedesten, cami, hamam vb.).
- **Geliştirici:** Görkem. Oyun tasarımı ve test Onur'da, kodun büyük kısmını Claude yazar.
- **Referans prototip:** `reference/sinir-beylikleri-web-prototip.html`. Tek dosyalık web sürümü; tüm oyun kuralları ve sayılar orada çalışır halde. Taşıma sırasında davranış bu dosyayla karşılaştırılır. Kod kopyalanmaz, kurallar Godot'ya uygun şekilde yeniden yazılır.

## 2. Çalışma anlaşmaları (Claude için)

1. **Dil:** Onur'la Türkçe konuş. Kod içi isimler İngilizce, oyuncuya görünen metinler Türkçe.
2. **Effort uyarısı:** Onur varsayılan olarak Medium effort kullanır. Bir görev zorluysa (mimari değişiklik, birbirine bağlı sistemler, çok dosyalı taşıma, inatçı hata, sunucu/çok oyunculu tasarım), işe başlamadan önce **"Bu görev için High effort önerilir"** diye kısa bir uyarı ver ve devam edip etmeyeceğini sor. Hangi ayarda olduğunu göremezsin; uyarı işin türüne göre verilir. Basit işlerde uyarı verme.
3. **Önce oynanış, sonra grafik:** Başta greybox'tı. Onur'un isteğiyle (2026-09-29) Godot içinde kodla kurulan **low-poly, düz renkli** modellere geçildi (§4.19); köy yaşamı eklendi (§4.20). Yeni görsel/sanat işine yine Onur istemeden başlama; istenirse aynı stil ve kalıpla devam et. **Onur'un kararı (2026-09-30): animasyon/görsel işler oyunun bitmesini geciktirdiği için iptal; köy yaşamı kapatıldı (`visuals.json › village_life.params.enabled: false`, kod duruyor). Öncelik oyunu baştan sona bitirmek, sonra arkadaşlarla çok oyunculu deneme.** **Görsel geliştirmeye geri dönüldü (2026-12-05, Görkem); hazır asset paketi kullanılmayacak: tüm modeller kodla kurulan low-poly, düz renkli (§4.19 kalıbı).** **Ses için hazır CC0 sesler kullanılır (Görkem, 2026-12-06; §4.29); her indirmeden önce dosya, kaynak ve boyut için onay alınır.** **Medeniyetler (Görkem, 2026-12-08; `docs/TASARIM_MEDENIYET.md`): Osmanlı + Klasik Roma, önce yalnızca görünüş ve adlar. Portreler, tam boy çizimler ve amblemler Görkem'in Gemini'ye yaptırdığı PNG'ler (Osmanlı'nınkiler de yeniden; promptlar `docs/GEMINI_PROMPTLARI.md`, ham dosyalar `art/gemini/`, Godot görmez); binalar yine kodla low-poly, Gemini bina resimleri yalnızca referans; küçük simgeler Claude'un SVG'si.** **Osmanlı köy binaları artık Gemini çiziminin kendisi (2B, Görkem 2026-12-10/11; §4.37); Sur ve Roma binaları kodla 3B.** **Köy şehre benzetildi, Cami eklendi (Görkem, 2026-12-11; §4.38).** **Üçüncü medeniyet Vikingler (Görkem, 2026-12-11; §4.42).** **Dördüncü medeniyet Feodal Japonya (Görkem, 2026-12-11; §4.43; main'de), binaların ve karakterlerin görselleri şimdilik geçici; Görkem'in örnek samuray resmi filigranlı stok görsel: oyunda ve Gemini'de kullanılmaz, yalnızca sözle tarif edilir.**
4. **Küçük adımlar:** Her adım çalışır halde bitsin. Adım sonunda neyin değiştiğini ve Onur'un Godot'da neyi test etmesi gerektiğini kısaca yaz.
5. **Git:** Her anlamlı adımdan sonra açıklayıcı bir commit at (Onur aksini söylemedikçe). Commit mesajları Türkçe olabilir.
6. **Emin olmadığın tasarım kararlarında** tahmin etme; seçenekleri sun ve Onur'a sor. Denge sayılarını kendi başına değiştirme, öner.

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
- Köy içi bina arsası: 4 × 4 m. Köy alanı 56 × 42 m, sur elipsi 24 × 17 m (Görkem'in kararı, 2026-12-11: 21 × 14,5'lik sur önündeki Ahır, Hamam ve Dökümhane'nin 2B çizimlerini örtüyordu; ölçüldü, büyüyünce hiçbir duvar arsa örtmüyor; önceden 48 × 36, ondan önce 40 × 30).
- Kaynak alanları: altıgen, köşeden köşeye 4 m (pointy-top), iki halka (6 + 12 = 18 alan), merkezde köy altıgeni.
- Dünya haritası: her kare 4 × 4 m; boyut yeni oyunda seçilir (tek oyunculu 15×15 / 25×25 / 51×51, çevrimiçi 25×25 / 51×51; §4.34); tek oyunculuda oyuncu köyü (0,0) merkezde, 15×15'te koordinatlar −7..7.

### 4.5 Zaman ve simülasyon
- Tüm zamanlar **Unix zaman damgası** (saniye, float) olarak tutulur: `Time.get_unix_time_from_system()`.
- Simülasyon kare hızından bağımsızdır. `GameClock` belirli aralıklarla (ör. 4 kez/sn) `advance(now)` çağırır.
- **Çevrimdışı ilerleme:** Oyun açıldığında kayıttaki `last` zamanından şimdiye kadar geçen süre hesaplanır (üretim, inşaat, eğitim, seferler, baskınlar).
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
data/                 JSON veri dosyaları (buildings, fields, units, quests, balance, visuals, world, raids, hero, rivals, victory, titles, audio, teams, bots, research_tree, civilizations, rulers)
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
tools/                geliştirme araçları (oyuna dahil değil): arazi_sablonu.gd (Gemini arazi resimleri için altıgen şablon, GEMINI_PROMPTLARI §14), arazi_resimleri.py (Gemini arazi çizimlerini keser ve ölçer, §4.44), bina_resimleri.py ve parca_resimleri.py (Gemini bina çizimleri ve dönen parçalar, §4.37), su_maskesi.py (çizimlerdeki suyun maskesi, §4.36), tempo_sim.gd (tempo ölçümü, §4.26), net_smoke.gd, net_pvp_smoke.gd ve net_team_smoke.gd (ağ denemeleri), svg_onizle.gd (portre önizleme), kahraman_katman.py (kahramanın teçhizat katmanları, Gemini'den), quest_difficulty.gd + quest_order.gd (rehber sırası, §4.27), figur_uret.py (Genel Bakış'ın tam boy birlik çizimlerini üretir), paketle.py (dağıtım zip'i)
```
Autoload'lar: `EventBus` (sinyaller), `GameData` (JSON yükleme/doğrulama), `GameState` (tek durum nesnesi + komutlar), `GameClock` (zaman ve advance), `SaveSystem`, `Sound` (ses, §4.29).

### 4.8 Doğrulama
- Değişiklikten sonra mümkünse betik hatalarını kontrol et: `godot --headless --path . --quit`. Godot 4.7.2 yolu (klasör içinde, çıktı veren console sürümü): `C:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`. Yeni dosya eklendikten sonra önce `--headless --path . --import` çalıştır.
- Çekirdek kurallar (savaş, üretim, maliyet) için `tests/` altında headless çalışan küçük testler yaz.
- Testler: `tests/test_*.gd` dosyaları `TestCase`'ten türer, `test_` ile başlayan her metot bir testtir. Çalıştırma: `godot --headless --path . -s res://tests/run_tests.gd` (başarısızlıkta çıkış kodu 1).

### 4.9 Veri katmanı (uygulandı)
- `scripts/core/data/`: `GameDb` tüm JSON'ları okur, doğrular ve tipli tanımlara (`ResourceDef`, `FieldsDef`, `FieldTypeDef`, `BuildingDef`, `BalanceDef`, `VisualsDef`) çevirir. `DataCheck` hata mesajlarını `dosya › yol: açıklama` biçiminde toplar.
- `GameData` autoload'u yalnızca `GameData.db` (bir `GameDb`) sunar; veri hatalıysa ana sahne oyunu başlatmaz, hataları ekranda listeler.
- `_` ile başlayan anahtarlar açıklamadır, yok sayılır. Bilinmeyen anahtar hatadır (yazım hatası yakalamak için).
- Bina etkileri kimliğe göre değil etki anahtarına göre toplanır (ör. `construction_time_factor` taşıyan tüm binalar). Kodda bina kimliği sabit yazılmaz; `db.buildings_with_effect(...)` kullanılır.
- Birlik, NPC, harita ve görev verileri kendi fazlarında `data/`'ya eklenecek.

### 4.10 Durum, simülasyon ve kayıt (uygulandı)
- `scripts/core/`: `GameStateData` (tüm durum), `ConstructionJob`, `Economy` (kapasite, üretim, nüfus, tüketim), `Construction` (maliyet, süre, gereksinim, kuyruk), `Simulation` (`advance`), `SaveCodec` (kayıt biçimi + göç). Hepsi saf, `db: GameDb` ve `s: GameStateData` parametresi alır.
- Komutlar sonuç kodu döndürür (`Construction.RESULT_OK` / `FAIL_*`); Türkçe metin `scripts/ui/ui_text.gd` (`UiText`) içinde üretilir.
- `Simulation.advance` olay adımlıdır: araya giren inşaat bitişlerinde üretim/kapasite o anda değişir. Canlı oyun ve çevrimdışı ilerleme aynı fonksiyonu kullanır.
- Açılış sırası `main.gd`'de: veri → `SaveSystem.load_state` → `GameState.boot` (çevrimdışı ilerleme) → `GameClock.start` → `SaveSystem.start_autosave`.
- Kayıt: `user://save.json` (Windows: `%APPDATA%\Godot\app_userdata\Sınır Beylikleri\`). Önce `.tmp`'ye yazılıp yerine konur. Okunamayan kayıt silinmez, `save.corrupt-<zaman>.json` olarak kenara alınır. `SaveCodec` hoşgörülüdür: eksik alanları varsayılanla doldurur, uyarı yazar.
- **Kayıtlı oyunlar (Görkem'in isteği, 2026-12-10):** şu anki oyun `save.json`, diğerleri `save.old-<zaman>.json`
  ("Yeni oyun" ve oyunlar arası geçiş şu anki oyunu `SaveSystem.archive_current` ile böyle kaldırır; hiç oynanmamış,
  kendiliğinden kurulmuş oyun — `GameState.is_fresh()` — saklanmadan silinir). **Oynanmayan oyun dondurulur**
  (Görkem'in kararı): kaldırılırken dosyaya `archived_at` (gerçek an) yazılır; açılınca (`SaveSystem.load_state`)
  aradaki süre kaydın saat kaymasından düşülür: `GameStateData.clock_offset` (kayıtta `clock_offset`) →
  `GameClock.offset`, kaydederken geri yazılır; `archived_at`'i olmayan eski yedeklerde dosyanın değiştirilme anı.
  Oyun kapalıyken çevrimdışı ilerleme eskisi gibi işler. `SaveSystem.list_games` (önce şu anki, sonra en son
  oynanan; özet ham kayıttan, eski biçimler dahil), `activate`, `delete_saved_game` (çöp kutusuna), `root` (testler
  ayrı alt klasör kullanır: `tests/test_saved_games.gd`). Komutlar `GameState.request_open_saved_game(file)`,
  `request_delete_saved_game(file)`. Açılış ekranında "Kayıtlı oyunlar" (köy, medeniyet, köy sayısı, turun günü,
  hız, harita, son oynanış; "Aç" / iki tıklamalı "Sil"; daha yeni sürümün kaydı açılmaz). Kayıt sürümü değişmedi
  (v38 henüz yayınlanmadı; `clock_offset` eksikse 0).
- Kayıt biçimi değişirse: `SaveCodec.CURRENT_VERSION` artırılır ve `_migrate_step`'e bir dal eklenir.

### 4.11 3B görünümler (uygulandı)
- **`EntityView`** (`scripts/world/entity_view.gd`): tüm varlık görünümlerinin temeli. visuals.json'a göre sahneleri yerleştirir, `apply_visual` ile günceller, tıklamayla seçer, Space/Esc'yi işler. Alt sınıflar `_selection_kind, _entity_ids, _entity_position, _visual_entity, _entity_level, _entity_info, _request_upgrade, _build_static, _on_entity_clicked` uygular.
- **Sekme geçişi:** İki tür sekme var. (1) 3B görünümler (`Main._views`: `fields`, `village`, `map`): her birinin kendi `IsoCamera`'sı var (kaydırma/yakınlık konumunu hatırlar); etkin olmayan `visible = false` + `PROCESS_MODE_DISABLED` (çarpışma kutuları fizikten çıkar). (2) Arayüz sayfaları (`Main.PAGE_TABS`: `army`, `reports`, `quests`, `settings` — `settings` sekme değil, üst çubuktaki Ayarlar düğmesiyle açılır): son 3B görünüm arkada görünür kalır ama `EntityView.set_paused(true)` ile girdiye kapanır, `PageBackdrop` karartır ve boş alan tıklamalarını keser. `main.gd` `EventBus.view_requested` ile geçer (`""` = son 3B görünüme dön), `view_changed` yayınlar; geçişte seçim kaldırılır. Sayfalar Esc/× ile kapanır. Açılış görünümü `fields` (prototip gibi).
- **Araziler** (`fields_view.gd/tscn`): kimlikler alan sırası (`"0".."17"`), yerleşim `data/fields_layout.json` + `HexLayout` (sivri tepeli, prototipteki halka sırası). Ortadaki köy altıgeni köyün minyatürüdür (`village_hex_model`, §4.19) ve tıklanınca Köy'e geçer (`VillageHex` düğümünde `entity_id = "village"`). Model: `<tür>_field_model` (§4.19; eski yer tutucu `field_hex.tscn`).
- **Köy** (`village_view.gd/tscn`): zemin, yollar, binalar. Konumlar `data/village_layout.json`'dan (her binanın arsası; Sur'un arsası surun merkezi).
  **Mahalleli yerleşim ve bağlı yollar (Görkem'in isteği, 2026-12-11):** binalar sur içinde bir halka üzerinde
  (elips 18,9 × 12,3, eşit yay aralığıyla) üç mahallede: askerî kapının solunda (Ahır, Kışla, Hamam; Silahhane iç
  sokakta −9,0), geliştirme arkada (Saray, Medrese, Cami; Elçilik'in arsası 2026-12-12'den beri boş), ekonomi sağda ve kapının sağında (Değirmen,
  Kiremithane, Hızarhane, Dökümhane, Ambar, Sığınak, Pazar; Depo iç sokakta 9,0). Yollar: kapı yolu, meydanı çevreleyen
  orta halka (12,6 × 8,2), meydandan halkaya üç çapraz sokak, iç binalara doğu-batı caddesi, halkadan her binaya kısa
  sokak (önceden tüm yollar Konak'tan çıkıyordu). Kapalı köy yaşamı (`village_life`, §4.20) yolları Konak'tan çıkan
  diye varsayıyordu; yeniden açılırsa elden geçirilmeli.
- **Harita** (`map_view.gd/tscn`): (boyut)² kare (§4.34; düz kareler MultiMesh, yer kareleri düğüm), kimlik `"x,y"`, dünyada `(x × kare, 0, y × kare)`. Tüm kareler tek görsel varlık `map_tile` (visuals.json; low-poly `map_tile_model`, §4.19; eski yer tutucu `placeholders/map_tile.tscn`). Yoldaki seferler ilerleyen sancaklar (kodda çizilir, seçilemez); sancağın arkasında gittiği yöne bakıp yürüyen low-poly bölük (Görkem'in isteği, 2026-12-06; `map_view._add_army`, asker sayısı = sınırla(yuvarla(log2(birlik + 1)), 1, 9), gövde sancak renginin koyusu; zemine `terrain_heights`'e göre oturur, yürürken sallanır). `GameDb.VIEW_ENTITY_IDS` visuals.json'daki bina/arazi dışı varlıkları listeler.
- **Görsel sözleşme:** Her bina sahnesi `apply_visual(info: Dictionary)` uygular. `info`: `id, name, level, max_level, params, selected, under_construction, target_level`. Seçilebilmek için sahnede bir `CollisionObject3D` bulunur. `params` `visuals.json`'dan gelir (ör. `color`, sur için `radius_x/radius_z/segments/towers`). Seviye farklı bir sahne gerektirirse görünüm sahneyi kendisi değiştirir.
- Yer tutucular: `scenes/placeholders/building_block.tscn` (arsa + blok + etiket + inşaat hayaleti), `wall_ring.tscn` (elips sur + kuleler), `field_hex.tscn`; artık yalnızca `default` kuralı/geri dönüş. Modeller §4.19.
- `scripts/world/iso_camera.gd` (`IsoCamera`): ortografik −30°/45°, sürükleyince zemin imleçle kayar, tekerlek imlece doğru yakınlaştırır, touchpad hareketleri desteklenir, hedef zemin sınırında tutulur. Tıklama `clicked` sinyaliyle görünüme gider; fizik ışını `_physics_process` içinde atılır.
- Seçim: `EventBus.selection_changed(kind, id)`; kind `building` (id bina kimliği), `field` (id alan sırası) veya `tile` (id `"x,y"`). Input Map: `upgrade_selected` (Space), `clear_selection` (Esc). Dünya girdileri `_unhandled_input`'ta işlenir (arayüz önce yakalar).
- Görsel kontrol için Movie Maker kullanılabilir: `godot --path . --windowed --write-movie <klasör>/f.png --fixed-fps 10 --quit-after 12` (kısa süre bir pencere açar; görüntü ortadan 1920×1080 kırpıldığı için kenarlar kesik görünebilir, bu gerçek pencerede olmaz).

### 4.13 Ordu ve eğitim (uygulandı)
- `data/units.json`: `player_units` (eğitilebilir) + `npc_units` (Faz 4: eşkıya, hayvanlar). `UnitDef`; `db.unit_ids` oyuncu, `db.npc_unit_ids` NPC, `db.units` hepsi.
- `core/Training` + `TrainingBatch`: kilit = `requires` (bina seviyeleri; ilk bina eğitim binası), süre = `train_time_sec × (eğitim binasının training_time_factor)^(seviye−1) ÷ hız`, her eğitim binası için ayrı sıralı kuyruk (§4.16), birer birer teslim. Eğitim iptali yok (prototipte de yok).
- Birlik teslimleri `Simulation` olayıdır (`EVENT_UNIT_TRAINED`, `EVENT_TRAINING_FINISHED`); tüketim her teslimde değişir.
- Tüketim = (nüfus + `Economy.army_upkeep`) × hız. Ordu tüketimi köydeki ve seferdeki birlikleri ve yaşıyorsa kahramanı sayar; atlılar Ahır indirimiyle (`Economy.unit_upkeep`).
- Kayıt v2: `troops`, `training_queue`; `SaveCodec._migrate_step(1)` eski kayıtlara boş ordu ekler.
- Sinyaller: `troops_changed`, `training_changed`. Komut: `GameState.request_train(unit_id, count)`.
- **Eğitim arayüzü (Onur'un kararı):** eğitim, eğitim binası (Kışla) seçilince seçim panelindeki "BİRLİK EĞİT" bölümünden yapılır: her birlik bir `TrainingRow` (köydeki/eğitimdeki adet, maliyet, birim süresi, adet alanı, "En fazla", "Eğit"; kilitliyse gereksinim). Hangi binanın eğittiği veriden çıkar: `Training.units_trained_at(db, building_id)` (birliğin `requires`'ında geçen bina), `Training.training_building(db, unit_id)`.
- **Ordu sekmesi** yalnızca arayüz sayfasıdır (`army_page.gd`, `hud.tscn` › `ArmyPage`): her birlik için `UnitCard` (özellikler, köyde/kilitli, eğitimdeki adet, "Kışlada eğit" → Köy'e geçip eğitim binasını seçer) + ordu özeti. 3B ordu sahnesi denendi ve kaldırıldı.
- **Köy emri: sürekli üretim (Görkem'in isteği, 2026-12-06):** köy başına tek tür (`VillageState.auto_train`, "" = yok; Göçer/Subaşı/NPC olamaz: `AutoTrain.is_orderable`). Eğitim satırında "Sürekli üret (köy emri)" kutusu (`TrainingRow`; komut `set_auto_train`, `GameState.request_set_auto_train`), sağ panelde "Köy emri: sürekli X". Kural `core/AutoTrain`: birimin eğitim binasının sırası boşken kaynak yettiği kadar sipariş; valinin sıradaki işleri (her yuvanın `Governor.head`'i) için gereken kaynak ayrılır (`reserve`), net tahıl yeni birliklerle sıfırın altına inmez (`crop_limit`). Olay adımlı: `next_action_time` (sıra doluysa INF, sipariş verilebiliyorsa hemen, kaynak bekliyorsa yeteceği an, tahıl/kilit varsa INF), olay `Simulation.EVENT_AUTO_TRAIN` (köy olayı); kayan nokta payı `AFFORD_EPSILON`, sipariş verilemezse o anda yeniden denenmez (`auto_train_hold`, kayda yazılmaz). Kayıt **v28** (köyde `auto_train`; geçersiz emir okumada atılır). Testler `tests/test_auto_train.gd`.
- **Köy emrinin eşiği (Görkem'in isteği, 2026-12-11):** "Hemen / %25 / %50 / %75" (`balance.auto_train_thresholds`,
  `VillageState.auto_train_threshold`, kayıtta köyde `auto_train_threshold`; komut `set_auto_train_threshold
  {percent}`): her kaynağın depo kapasitesinin bu oranı köyde kalır, yalnızca üstü askere harcanır
  (`AutoTrain.reserve`; valinin odağının siparişlerinde uygulanmaz). Eğitim satırında emir açıkken "Eşik:" düğmeleri,
  sağ panelde "kaynaklar %50 üstündeyken". Test `test_auto_train.gd › test_threshold_keeps_share_of_capacity`.
  **Düzeltme (Görkem'in hatası, 2026-12-11):** eşik seçiliyken otomatik geliştirmede valinin kendi seçtiği iş (hep kaynak
  beklediği için) eşiğin üstünü de ayırıyordu, %25'te hiç asker çıkmıyordu; artık eşik varken yalnızca oyuncunun sıraya
  eklediği işler ayrılır ("Hemen"de eski kural). Test `test_threshold_ignores_auto_develop_jobs`.
- "Kaç birlik?" alanları (SpinBox) yazarken kısayolları yutar; `IsoCamera` dünyaya tıklanınca `gui_release_focus()` çağırır.

### 4.14 Harita, seferler ve raporlar (uygulandı)
- `data/world.json` → `WorldDef` + `SiteRulesDef` (camps/oases): yarıçap, arazi türleri ve gürültü eşikleri, oba/vaha sayısı, seviye formülü, birlikler (`base + per_level·seviye + rastgele(0..random−1)`, `min_level/max_level`), ganimet başlangıç/büyüme/üst sınır, yeniden dolma, vaha bonusu, `max_reports`. Savaş kayıp üssü `balance.json › combat_loss_exponent`. Vaha ilhak hakkı bina etkisi `annex_levels_per_slot` (Konak: 3).
- `core/SeededRandom`: prototipin mulberry32 / hash2 / değer gürültüsü, JavaScript 32 bit aritmetiği birebir. `World.terrain` ve `World.generate_sites` prototiple aynı çıktıyı verir; `tests/fixtures/prototype_world.js` (Node) prototip kodunu çalıştırıp `prototype_world.json` üretir, `test_world.gd` karşılaştırır. Kurallar değişirse fixture da yeniden üretilmeli.
- `MapSite` (oba/vaha: seviye, birlikler, ganimet, `respawn_at`, `intel`, `annexed`), `World` (büyüme `update_site`, `schedule_respawn`, ilhak, `production_bonus`), `Combat` (savaş, kayıplar, ganimet, taşıma), `Expedition` + `Expeditions` (gönderme, yol süresi, varış: keşif/yağma, dönüş, raporlar).
- Arazi kayıtta tutulmaz, `map_seed`'den hesaplanır; yerler, seferler, raporlar, işaretler (`flags.scouted`, `flags.camp_won` — Faz 5 görevleri için) ve `next_id` kayıttadır (kayıt v3; v2'den göçte yerler tohumdan üretilir).
- Sefer varışları `Simulation` olayıdır (`EVENT_EXPEDITION`); seferdeki birlikler tüketime, ilhaklı vahalar üretime dahildir.
- Komutlar: `GameState.request_send(type, x, y, troops)`, `request_annex(x, y)`, `request_mark_reports_read()`. Sinyaller: `moves_changed`, `sites_changed`, `reports_changed`.
- Arayüz: harita karesi seçilince seçim paneli (yer, son keşif bilgisi, ilhak, `SendTroops`), sağ panelde Yoldaki seferler, Raporlar sayfası (`reports_page.gd`: liste + ayrıntı; açılınca okundu sayılır, sekmede okunmamış rozeti; üstte kategoriler Tümü / Keşif / Kahraman (maceralar ve kahramanın katıldığı savaşlar) / Saldırı / Savunma (baskın, saldırı, isyan), her birinde sayı ve yeni sayısı — `ReportsPage.categories_of`, Görkem'in isteği 2026-12-07). Rapor türü `defense` (baskın) Faz 5 için hazır.
- Arayüz durumu değiştirmez: panel yer bilgisini yalnızca okur (`World.update_site` yalnızca çekirdek/komutlarda).
- **Rapor düzeni (Görkem'in isteği, 2026-12-06; Travian raporlarına benzer tablo, görseller özgün):** ayrıntı üstte Konu / Gönderildi (tarih + saat, `UiText.date_time`) / Sonuç tablosu, sonra her taraf için `ReportSide` (`scripts/ui/widgets/report_side.gd`): kırmızı "Saldıran" / yeşil "Savunan" etiketi + "Ad · köyü: X" (veya yerin adı ve koordinatı), birliklerin küçük silah/işaret simgeleri sütun başlığı (`assets/icons/unit_<kimlik>.svg`, kahraman `unit_hero`; visuals.json › icons; NPC'ler dahil; simgesi olmayan birlikte adı; kahraman katıldıysa sonda kahraman sütunu), satırlar Askerler / Kayıplar / İyileşen, sıfırlar soluk; altında iki sütunlu satırlar: Kahraman, Ganimet/Çalınan/Kaynaklar/Ödül (çipler + "toplam / sağ kalanların taşıma kapasitesi"), Fetih, Tabiiyet, Sadakat, Puan; en altta güç satırı. Oyuncu birlikleriyle savaşan tarafta tüm oyuncu birlikleri (sıfırlar dahil), oba/vaha/eşkıya tarafında yalnızca bulunan NPC birlikleri; maceralarda yalnızca kahraman. Tema varyasyonları `ReportTable, ReportCell, ReportHeadCell, AttackerBadge, DefenderBadge, BadgeLabel, ZeroLabel`. Raporlara eklenen alanlar (kayıt sürümü değişmedi, eskilerde yok): `own_village_name` (keşif/yağma/macera, çıkış köyü; `Expeditions.add_report`), `attacker_village_name` (oyuncu saldırısında savunanın raporu).
- **Rapordan haritaya (Görkem'in isteği, 2026-12-11):** raporda saldıran obanın / hedefin başlığı bağlantıdır
  ("… › haritada göster", `ReportSide.set_header(..., tile_id)`): haritayı açar, kareyi seçer; harita görünümü
  arayüzden istenen seçimde kamerayı o kareye götürür (`MapView._on_selection_requested`, rehberin "Göster"i de).

### 4.15 Baskınlar, açlık, pazar, görevler, ayarlar (uygulandı)
- `data/raids.json` → `RaidsDef`; `core/Raids`. Aralıklar OYUN saatidir (`first_after_hours`, `interval_hours` + rastgele `interval_random_hours`, ÷ hız; `Raids.first_delay`, `Raids.interval`); `min_gap_minutes`, en kısa uyarı ve aç/kapa gerçek dakika/saniye. Saldıranlar `adet = taban(base + per_raid·min(baskın_sayısı, max_raid_count) + nüfus/population_divisor)`, `min_raid`'den itibaren. Savunma: köydeki birlikler, sabit = `village_base_defense` + Σ `defense.flat_per_level`·seviye, bonus = 1 + Σ `defense.bonus_per_level`·seviye; çalınabilir = kaynak − Σ `hide_by_level` (Sığınak). Aralıktaki rastgelelik kayıtta saklanan tohumlu üreteçle (`raid_rng`). Çevrimdışı dönüşte en fazla bir baskın (sonraki en az `min_gap_minutes` sonra). Baskınlar `Simulation` olayıdır (`EVENT_RAID`); savunma raporu `REPORT_DEFENSE`.
- **Baskın kaynağı (Görkem'in isteği, 2026-12-06):** baskın haritadaki gerçek bir eşkıya obasından gelir: `Raids.source(db, s, t)` = hedef köye en yakın, askerleri olan (veya yeniden dolma anı gelmiş) oba. Uyarı şeridinde "(oba x|y)", haritada eşkıya sancağı o obadan köye yürür, savunma raporu obanın konumunu taşır (`defend(..., camp)`; başlık "Eşkıya baskını (x|y): köyün", saldıran tarafı "Eşkıyalar · oba (x|y)"). Askerli oba yoksa uyarı çıkmaz, `resolve` boş sözlük döner ve baskın bir aralık sonraya ertelenir (sayı artmaz): obaları temizlemek baskınları durdurur. Kayıt değişmedi.
- **Yürüyen baskın ordusu ve yolda karşılaşma (Görkem'in isteği, 2026-12-10; ×200'de eşkıyalar 90 gerçek saniyede
  yürüyordu, oba temizlenince baskın başka obadan geliyormuş gibi sürüyordu):** `raid_next` varış anıdır; ordu
  `Raids.departure_time` = varış − `march_seconds` (uzaklık ÷ `march_speed` 7 kare/sa × 3600 ÷ hız, en az
  `min_warning_seconds` 15 gerçek sn; eski `warning_seconds` kaldırıldı) anında en yakın askerli obadan yola çıkar
  (`_depart`): `PlayerState.raid_march` (`Expedition.TYPE_BANDIT_RAID`; x/y oba, `target_id` hedef köy, troops
  saldıranlar; `moves`'ta değil). Kalkış geçmişte kaldıysa (ilk baskın, yeniden açma, ×1'de uzun yürüyüş) şimdi çıkar ve
  daha geç varır. Oba, köy ve saldıranlar sabittir: oba sonradan temizlense de aynı ordu gelir (`resolve` yürüyüşü
  kullanır). Uyarı = yürüyüşün tamamı (`warning_active`). **Yolda karşılaşma** (Görkem'in fikri): hedef köyden aynı
  obaya giden yağma seferi (`Expedition.TYPE_ATTACK`) ile ordu aynı yolun iki ucundan yürür; ilerlemelerinin toplamı 1
  olduğu an (`Raids.meeting_time`, `next_intercept`) savaşırlar (`_intercept`: yağma kuralları, sur yok, donanım ve
  kahraman). Oyuncu kazanırsa baskın biter (püskürtülmüş sayılır, sayaç ve sonraki baskın `_schedule_next`), sağ
  kalanlar (+ Hamam iyileşenleri) obaya devam eder; kaybederse sefer düşer, eşkıyalar kalanlarla köye yürür. Rapor
  `REPORT_ATTACK` + `intercept` ("Yolda çarpışma: Eşkıya baskın birliği (x|y)"). Simülasyonda tek olay kaynağı
  `Raids.next_event_time`/`tick`: varış `EVENT_RAID`, kalkış ve çarpışma `EVENT_RAID_MARCH` (`departed`,
  `intercepted` + `over`). Baskınlar kapatılınca yoldaki ordu döner; yeniden açılınca sonraki baskın olağan aralık
  kadar sonra (`Raids.set_enabled`, oyun saati; önceden en erken 5 gerçek dakika ve kapalıyken 10 gerçek dakika itilen
  zamanlayıcı yüzünden hızlı oyunda baskın uzun süre gelmiyordu; `raids.json › reenable_delay_minutes` kaldırıldı). Arayüz: şerit, harita sancağı (`progress`), sağ
  panelde "YAKLAŞAN ORDULAR › Eşkıyalar (x|y) → köy", Sur panelinde "Yolda: … sonra varır". Kayıt **v38**
  (`raid.march`). Testler `test_raids.gd` sonu; eski testler varışı `TestCase.raid_arrival` ile bekler.
- **Baskın ordusu obadan çıkar (Görkem'in kararı, 2026-12-11):** ordu saldıran formülü kadar ama birim birim en
  fazla obadaki askerler kadar (`Raids.take_from_camp`; önceden obadan bağımsızdı: 15 askerli obadan 61 eşkıya
  geliyordu); çıkanlar obadan eksilir, varışta sağ kalanlar obaya döner (`return_to_camp`, obanın tam gücünü aşmaz),
  baskınlar kapatılınca yoldaki ordu obasına katılır. Obayı temizlemek ondan gelen baskınları gerçekten zayıflatır.
  Test `test_raids.gd › test_raid_army_comes_from_camp_troops`.
- Açlık: `Economy.accumulate` tüketilen kaynak eksiye düşerse açığı `starvation`'a ekler; her `balance.starvation_deficit_per_desertion` birimde köydeki birim başına en çok tüketen birlikten biri köyü terk eder (`EVENT_DESERTION`).
- **Pazar enflasyonu (Görkem'in isteği, 2026-12-08):** `trade_rate.inflation` {per_amount 500, step 0,04,
  min_factor 0,5, half_life_hours 6}: oyuncunun bir kaynaktan aldığı miktar o kaynağın alım baskısına eklenir
  (`PlayerState.market_pressure`: kaynak → {value, time}; kayıt **v34**), alınan miktar × oran × `Market.price_factor`
  (= en az 0,5, 1 − 0,04 × baskı / 500); baskı her 6 oyun saatinde yarıya iner (tembel hesap). TradeBox'ta etkin oran ve
  "Çok alındığı için pahalı: Tahıl −%16 (zamanla düzelir)". Testler `test_market_quests.gd` sonu.
- `core/Market`: oran `trade_rate` etkisinden; Pazar seçilince seçim panelinde `TradeBox` (depoya sığmayacaksa uyarır). Tek tıkla takas (Görkem, 2026-12-06): `trade_rate.quick_amount` 500 (`Market.quick_amount`); TradeBox'ta her kaynak için "500 X" düğmesi, seçili "Al" kaynağına hemen takas eder.
- `data/quests.json` → `QuestDef` (koşul türleri: `field_level` any/all, `building_level`, `unit_total` köy+sefer, `flag`, `annexed`); `core/Quests`. Görevler sayfası (`quests_page.gd`), sekmede alınabilir ödül rozeti.
- Ayarlar sayfası (`settings_page.gd`): köy adı (`balance.village_name_max_length`), hız, baskın aç/kapa, **test araçları** (`balance.test_tools` true iken: "Tüm hammaddeleri doldur" → `GameState.request_fill_resources` / `Economy.fill_to_capacity`, her kaynak depo kapasitesine; oyun başkalarına verilirken `test_tools` false yapılmalı), onaylı "Yeni oyun" (`GameState.request_new_game`: eski kayıt `save.old-<zaman>.json` olarak kenara alınır).
- Baskın arayüzü: `RaidBanner` (üstte kırmızı şerit, uyarı süresince geri sayım), haritada köye yaklaşan eşkıya sancağı (`move_colors.raid`), Sur panelinde "Sonraki baskın".
- Kayıt v4: `raid` (enabled/next/count/rng), `starvation`, `quests_claimed`. v3'ten göçte baskın zamanlayıcısı şimdiden `first_after_minutes` sonra kurulur.
- Komutlar: `request_trade`, `request_claim_quest`, `request_rename`, `request_set_raids_enabled`, `request_new_game`. Sinyaller: `raid_changed`, `quests_changed`, `village_renamed`.
- Testlerde `TestCase.new_state()` baskınları kapalı kurar (uzun ilerletmelerde araya baskın girmesin); baskın testleri açıkça açar.

### 4.16 Temalı binalar (yol haritası 6, tamamlandı)
- Plan (Onur onayladı): Adım 1 üretim binaları ✅ → Adım 2 Hamam ✅ → Adım 3 Ahır ✅ → Adım 4 Silahhane ✅ (4a çekirdek, 4b arayüz).
- **Üretim binaları** (Değirmen, Hızarhane, Kiremithane, Dökümhane): etki `production_bonus: {resource, per_level}`; `Economy.production_bonus` vaha bonusu ile **toplar** (çarpmaz): üretim = tablo × hız × (1 + vaha + bina).
- **Arazi gereksinimi:** binada isteğe bağlı `requires_fields: {arazi_türü: seviye}` = o türden **en az bir** alan bu seviyede. `Construction.unmet_field_requirements`, `highest_field_level`. `GameDb` artık arazileri binalardan önce okur; tür köyde yoksa veya seviye alan üst sınırını aşarsa hata.
- Kayıt değişmedi: `SaveCodec` yeni binaları seviye 0 ile doldurur.
- **Hamam:** (Görkem 2026-12-06: kural aynı kalsın, yalnızca görünürlük: Hamam panelinde "Nasıl çalışır" ve "Şimdiye kadar N asker iyileşti" (sayaç `counters.healed`, `Quests.COUNTER_HEALED`), bildirim eki "· Hamam: N asker iyileşti".) etki `heal_per_level` (0,03). `Combat.heal_ratio` = Σ değer × seviye (en fazla 1), `Combat.healed` = kayıp × oran, en yakın tam sayı (kayıplar gibi). Yalnızca oyuncunun kazandığı savaşta: yağma zaferinde iyileşenler sağ kalanlarla döner ama **ganimet taşımaz** (ganimet sağ kalanlardan hesaplanır); baskın püskürtülünce köyde kalır. Rapora `healed` alanı eklendi (raporun `lost`/`defender_losses` alanı savaşta düşenlerdir); Raporlar sayfasında "İyileşen" sütunu, bildirimde "· N asker iyileşti". Kayıt sürümü değişmedi (eski raporlarda alan yok, `.get` ile okunur).
- **Ahır:** Kışla 5 ister; Akıncı `requires: {ahir: 1}` → Ahır'da eğitilir. Etkiler: `training_time_factor` 0,9 ve yeni `cavalry_upkeep_reduction` 0,03 (`Economy.unit_upkeep`: atlı tüketimi × (1 − Σ değer × seviye), en az 0; ordu tüketimi artık `float`, arayüzde `UiText.decimal`).
- **Eğitim, binaya özel (Onur'un kararı):** `Training.time_factor(db, s, unit_id)` yalnızca birliğin eğitildiği binanın çarpanını kullanır (Kışla Akıncıyı hızlandırmaz). Her eğitim binasının **kendi paralel sırası** var: siparişler yine tek dizide (`s.training_queue`), bir binanın sırası o binadaki siparişlerin dizideki sırası. `queue_for`, `is_active`, `next_batch`; `next_delivery_time(db, s)` ve `deliver_next(db, s)` en erken etkin siparişi işler. Kayıt biçimi değişmedi. Sağ panelde her siparişte bina adı; her binanın etkin siparişinde ilerleme çubuğu.
- **Silahhane (Onur'un kararları):** birlik başına tek donanım seviyesi (saldırı + iki savunma birlikte), %2/seviye, en fazla 10; seviye ≤ Silahhane seviyesi; aynı anda tek araştırma (inşaat/eğitimle paralel), iptalde tam iade; her savaşta geçerli (yağmada saldırı, baskında savunma; Gözcü dahil). Kurallar binanın `unit_upgrades` etkisinde (`per_level, max_level, cost_multiplier 3, cost_growth 1,3, time_multiplier 2, time_growth 1,3`; en fazla bir binada). Maliyet = birlik maliyeti × 3 × 1,3^seviye (5'e yuvarlanır), süre = eğitim süresi × 2 × 1,3^seviye ÷ hız (Konak çarpanı yok).
- Kod: `core/Research` + `ResearchJob`; `GameStateData.unit_levels` (tüm oyuncu birimleri) ve `research` (tek iş veya null). `Combat.fight(..., attacker_factors, defender_factors)` birim başına güç çarpanı alır; `Expeditions.arrive` ve `Raids.resolve` `Research.factors` verir (NPC'ler 1). Olay `Simulation.EVENT_RESEARCH_FINISHED`; komutlar `GameState.request_research(unit_id)`, `request_cancel_research()`; sinyal `research_changed`. Kayıt **v5** (`unit_levels`, `research`); v4'ten göçte seviyeler 0, geçersiz araştırmanın bedeli iade edilir.
- Arayüz: araştırma binası (`unit_upgrades`) seçilince seçim panelinde "BİRLİK GÜÇLENDİR": her oyuncu birliği için `ResearchRow` (donanım seviyesi ve bonus, maliyet, süre, "Seviye N'e güçlendir", kapalıysa nedeni; araştırılan birlikte "Araştırılıyor", başka biri araştırılırken satır kısalır). Sağ panelde "ARAŞTIRMA" (bina inşa edildiyse): `QueueCard` artık genel zamanlı iş kartı (`show_job` inşaat, `show_research` araştırma, `set_texts`). Ordu sayfasında `UnitCard` saldırı/savunmayı donanımlı gösterir (yeşil) + "Donanım" satırı.

### 4.17 Vali (uygulandı)
- **İlke (Onur):** oyun p2w olmayacak; hiçbir şey parayla hızlandırılamaz. Vali, oyuncu yokken (uyurken) köyü onun belirlediği sırayla geliştirir.
- **Kurallar (Onur'un kararları):** vali **ücretsiz**, oyunun başından Merkez Konak panelinden atanır ("Vali ata" / "Valiyi görevden al"; görevden alınca sıra silinir). Hem **köy hem arazi** yuvasını yönetir, her yuvanın ayrı sırası vardır. ~~Katı sıra~~ (2026-12-11'den beri tek havuz, en ucuz yapılabilen; aşağıda). Sıra uzunluğu yuva başına `2 + taban(Konak / 2)` (Konak 1'de 2, 10'da 7). Kaynak ayrılmaz; bedel iş başlarken ödenir. En yüksek seviyeye ulaşmış iş sıradan düşer.
- Veri: Konak'ın etkisi `governor_plan: {base: 2, levels_per_slot: 2}` (en fazla bir binada; valinin atandığı binayı da belirler).
- Kod: `core/Governor` + `PlanItem` (yuva + bina kimliği veya alan sırası; hedef seviye saklanmaz, `Governor.target_level` sıradaki konumdan hesaplar). `GameStateData.governor` + `plan`. Sıraya ekleme `check_add`: gereksinimler sıra bitince ulaşılacak seviyelere göre (`projected_level`, `projected_unmet`), ör. Konak 3 sıradaysa Kışla eklenebilir; arazi sırası bina gereksinimini de karşılayabilir.
- Simülasyon: `Governor.next_action_time` — boş yuvanın sıra başı hemen başlayabiliyorsa `s.last`, kaynak bekliyorsa `net_per_hour`'dan yeteceği an (`seconds_until_affordable`), yoksa INF. Olay `Simulation.EVENT_GOVERNOR` (`Governor.act`: `started` / `dropped`). Çevrimdışı ilerlemede de işler tam o anda başlar. Kayan nokta payı `AFFORD_EPSILON` (0,01).
- **Tek havuz, en ucuz yapılabilen (Görkem'in kararları, 2026-12-11; katı sıranın yerini aldı):** sıraya artık
  araştırma ağacı (`Governor.SLOT_TREE`), Silahhane donanımı (`SLOT_RESEARCH`), ibadethane güçlendirmesi
  (`SLOT_BLESSING`) de girer (`PlanItem.slot/target`; `PlanItem.for_target`; her yuvanın sınırı `plan_limit`).
  **Asker eğitimi sıraya girmez** (Görkem'in kararı, 2026-12-11; bir süre `SLOT_TRAIN` ile giriyordu, kaldırıldı:
  `train` komutu kaynak yetmezse yalnızca hata verir; eski kayıttaki eğitim işleri okurken atılır, `PlanItem.count`
  alanı kaldı ama kullanılmıyor; test `test_plan_queue.gd › test_old_training_items_are_dropped`). `Governor.candidates`: her yuvada her
  hedefin ilk işi (aynı binanın/düğümün seviyeleri sırayla), arazi/köy sırası boşsa otomatik geliştirmenin işi.
  `Governor.act`: tüm yuvaların adaylarından şu an başlayabilenlerin en az hammadde isteyeni (`total_cost`) başlar,
  kalan kaynakla yine en ucuzu… (bir act'te en fazla `MAX_STARTS_PER_ACT`); kaynak bekleyen iş diğerlerini durdurmaz;
  `next_action_time` en erken yapılabilir an. `Governor.head(slot)` = yuvanın en ucuz başlayabilen (yoksa en ucuz)
  adayı. Sürekli üretim (`AutoTrain.reserve`) sıradaki en
  ucuz işe yer bırakır (eşik varken yalnızca oyuncunun eklediği işler); kervanlar (`Caravans.needs`) kaynak bekleyen en
  ucuz işin eksiğini getirir. Komutlar `research_tree`, `research`, `research_blessing` başlayamazsa (meşgul,
  kademe/bina seviyesi, kapasite, kaynak) ve vali atandıysa sıraya ekler (`Commands._or_queue`
  → `queued`, `item`, `target_level`; `GameState._plan_queued`). Arayüz: araştırma ağacı, Silahhane satırı,
  ibadethane kutusunda "Sıraya ekle → seviye N" ve "valinin sırasında n seviye";
  sağ panelde her sıranın altında işler (durum başlığın altında; aynı hedefin sonraki seviyeleri "sırada"). Kayıtta
  yeni alan `target` (eski kayıtlar aynen okunur, kayıt sürümü değişmedi). Testler `tests/test_plan_queue.gd`,
  `test_governor.gd › test_waiting_item_does_not_block_others`.
- Komut: `GameState.request_upgrade_field/building` önce hemen başlatmayı dener; başlayamazsa (kuyruk dolu, kaynak/kapasite/gereksinim) ve vali varsa sıraya ekler (Space de aynı yolu kullanır). `request_appoint_governor`, `request_dismiss_governor`, `request_remove_plan_item(slot, index)`; sinyal `governor_changed`. "Sen yokken" özetinde valinin başlattığı inşaatlar.
- Arayüz: seçim panelinde sıraya ekleme kipinde düğme "Sıraya ekle → seviye N · Space", maliyet/süre o seviyeden (`Construction.building_cost_at/field_cost_at/…_time_at`), "Valinin sırasında: N iş (→ seviye M)". Sağ panelde her inşaat kartının altında "Vali sırası n / N" ve işler (sıra başının durumu: inşaat bitince / kaynak bekleniyor · ~süre / kapasite / gereksinim; × ile çıkar).
- Kayıt **v6**: `governor: {appointed, plan}`; v5'ten göçte vali yok.
- **"Sen yokken neler oldu?" (Görkem'in isteği, 2026-12-11):** oyun açılınca çevrimdışı geçen süre en az 1 dakikaysa
  vali olanları pencerede anlatır (`AwaySummaryWindow`, `scripts/ui/away_summary_window.gd`, HUD'da açılış ekranının
  altında: açılış ekranı kapanınca görünür; Esc / Tamam kapatır). Çekirdek `core/AwaySummary` (saf): `snapshot` (ilerleme
  öncesi köylerin bina/arazi seviyeleri, kahraman seviyesi, unvan, son rapor kimliği), `build` (karşılaştırma + olaylar:
  bina seviyeleri "a → b", arazi türü başına yükselen alan sayısı, eğitilen/terk eden askerler, donanım, ağaç,
  güçlendirme, hükümdar, yeni köy, unvan, kahraman seviyesi, yeni raporlar savunma/sefer/keşif/macera, valinin başlattığı
  inşaatlar), `is_empty` (hiçbir şey olmadıysa yalnızca kısa bildirim). Metin `UiText.away_summary_sections` (İnşaat,
  Ordu ve seferler, Araştırma, Kahraman ve yükseliş). `GameState.away_summary` + `EventBus.away_summary_ready`.
  Portre `visuals.json › portraits "vali"` / `"vali_<medeniyet>"` (`VisualsDef.GOVERNOR_PORTRAIT`,
  `Portraits.governor_id`); Gemini §16 portreleri (`assets/portraits/vali*.png`, elinde defter tutan kâhya). Testler
  `tests/test_away_summary.gd`.
- **Otomatik geliştirme (Görkem'in isteği, 2026-12-06: "yeni köyü baştan geliştirmek sıkıcı"):** her köyde seçmeli; vali atanınca Konak panelinde "Otomatik geliştir" kutusu (`VillageState.auto_develop`, komut `set_auto_develop`, `GameState.request_set_auto_develop`; vali görevden alınınca kapanır). Oyuncunun sırası hep önce gelir; yuvanın sırası boşken `Governor.head` → `AutoBuild.pick` işi seçer (sıraya yazılmaz, her seferinde yeniden hesaplanır; `Governor.act` sonucunda `auto: true`, bildirim yok). Kurallar `tools/tempo_sim.gd`'deki ölçülmüş açgözlü oyuncuyla aynı, sayılar `governor_plan.auto` (buildings.json): arazide en düşük seviye (eşitlikte en ucuz), net tahıl saatte `crop_margin_per_hour` 3 × hızın altındaysa tarlalar `crop_field_priority` 2 seviye önde; köyde başlayabilecek veya kaynak bekleyen **tüm binalar** (askeri ve Sur dahil, en yüksek seviyeye kadar) arasında ağırlıklı maliyeti en düşük olan: inşaatı hızlandıran bina × `konak_weight` 0,5, depolama × `storage_weight` 0,6, bir kaynak `storage_full_ratio` 0,9'a dolduysa veya seçilen arazi depoya sığmıyorsa × `storage_urgent_weight` 0,2. Asker eğitmez. **Rehberi izler (Görkem'in isteği, 2026-12-07):** önce `AutoBuild.guide_job`: görevler rehber
  sırasıyla taranır, ödülü alınmamış ve tamamlanmamış ilk görevin bu yuvaya düşen işi seçilir (`quest_needs`: bina/
  arazi hedefleri; birlik görevleri eğitim binasının gereksinimini, takas Pazar'ı, donanım Silahhane'yi, ağaç
  Medrese'yi, vaha/tabiiyet hakkı Konak seviyesini, köy kurma Göçer'in, bölge Subaşı'nın binalarını ister;
  `_plan_need`: eksik gereksinim önce (bina → köy yuvası, arazi → arazi yuvası), bedel depoya sığmıyorsa o kaynağın
  deposu; "en az bir alan" hedefinde en yüksek, "hepsi"nde en düşük alan). Görev o yuvaya iş çıkarmıyorsa sıradakine
  bakılır. Açgözlü kurala dönülen durumlar: tahıl darken arazi yuvası; bir kaynak deposu tamamen dolduysa veya
  rehberin işi kaynak bekliyorken %90 dolduysa köy yuvası; rehberde iş kalmayınca. Durum kontrolleri inşaat kuyruğuna
  bakmaz (`_building_status`, `_field_status`; önceden yuva doluyken sağ panelde "iş kalmadı" görünüyordu). Ölçüm
  (×1, 10 oyun günü, ödüller alınarak): rehber sırasıyla ilerler, Zaim 4. gün, Konak 8 6,5. gün. Sağ panelde sıra
  boşken "Otomatik: X → N · durum".
- **Valinin odağı (Görkem'in isteği, 2026-12-07; `docs/TASARIM_VALI_ODAK.md`):** Konak panelinde "VALİNİN ODAĞI":
  Rehber / Ekonomi / Savunma / Saldırı (`VillageState.auto_focus`, "" = veri varsayılanı **Ekonomi**; komut
  `set_auto_focus`, `GameState.request_set_auto_focus`; kayıt **v33**, köyün `governor` kaydında `focus`). Kurallar
  `governor_plan.auto.focus` (buildings.json): `modes` (her biri `buildings` öncelik listesi, `train` birimleri,
  `crop_lead`, `raid`), `storage_ratio` 0,8, `army_crop_share` 0,5, `train_share` 0,4, `train_batch_hours` 1,
  `raid_radius` 6, `raid_power_ratio` 2, `raid_keep_share` 0,25, `raid_max_active` 2 (`GameDb._check_focus` kimlikleri
  doğrular). **İnşaat** `AutoBuild.focus_job`: arazi yuvası en düşük arazi; köy yuvası önce dolmak üzere olan kaynağın
  deposu, sonra listedeki ilk bina (Konak dışındakiler köyün Konak seviyesine kadar; gereksinim eksikse önce o,
  `_plan_need`), sonra açgözlü kural; Rehber modu `guide_job`. Ekonomi: Değirmen, Hızarhane, Kiremithane, Dökümhane,
  Konak; Savunma: Sur, Sığınak, Kışla, Konak; Saldırı: Kışla, Ahır, Silahhane, Hamam, Konak. **Eğitim**
  `AutoTrain.orders`: oyuncunun köy emri yoksa odağın `train` listesinden her eğitim binasında ilk açılmış birim
  (Savunma Mızrakçı; Saldırı Kılıç (kilitliyse Mızrakçı) + Akıncı). Odak siparişi her eğitim binasında
  `train_batch_hours` oyun saatinde bir (`VillageState.auto_train_last`), en fazla saatlik gelirin `train_share`'i
  (`share_limit`, en az 1), ordu tahıl tüketimi tarla tahılının `army_crop_share`'ini geçmez (`army_limit`); vakti
  gelen sipariş için valinin kendi seçtiği işler (oyuncunun sırası değil) bir birliklik yer bırakır
  (`AutoTrain.due_batch_cost`, `Governor.effective_cost`; öneride "inşaata ayrılana dokunmadan" yazıyordu, bu durumda
  asker hiç çıkmadığı için değiştirildi). **Yağma** `core/AutoRaid` (Saldırı): `raid_radius` içindeki oba ve vahalar
  (beylik/oyuncu değil; ilhaklı, tabi, dolmamış ve yolda vali yağması olan atlanır), en kötü savunma
  (`worst_defense`: verideki en çok asker), saldırısı savunmasından yüksek birimlerin `raid_keep_share` düşülmüş
  payından %10 adımlarla 2 kat saldırıya yeten en küçük ordu (`army_for`), ganimet ÷ yol süresi en iyi hedef; köyden en
  fazla `raid_max_active` gidiş. Olay `Simulation.EVENT_AUTO_RAID` (köy olayı; `auto_raid_hold` aynı anda tekrar
  denemez); seferde `Expedition.auto` (dönüşe de geçer, kayıtta `auto`). Arayüz: sağ panel "Ekonomi: X → N",
  "Vali yağmaya gönderdi: Eşkıya Obası (x|y)" bildirimi. Ölçüm (×1, 10 oyun günü): Rehber üretim 292/292/223/334,
  Ekonomi 480/560/400/840, Savunma aynı ekonomi + 42 Mızrakçı, Saldırı 298/264/264/430 + 86 Mızrakçı, 16 Kılıç, 14
  kazanılan yağma. Testler `test_auto_build.gd`, `test_auto_train.gd` sonu, `tests/test_auto_raid.gd`. Kayıt **v26** (köyün `governor` kaydında `auto`). Testler `tests/test_auto_build.gd`.

### 4.18 Kahraman (uygulandı)
- **Kararlar (Onur):** oyunun başından köyde, ücretsiz kahraman ("Bey", ad değiştirilebilir). Savaşta **güçlü birlik + ordu bonusu**: kendi saldırı/savunması (piyade; Silahhane donanımı uygulanmaz), katıldığı seferde ordunun saldırısına, köydeyken köy savunma bonusuna yüzde. **Can + diriltme:** tarafının kayıp oranı kadar can kaybı, tarafı tamamen yenilirse veya can 0'da ölür; Merkez Konak'tan bedelli/süreli diriltme, seviye ve puanlar korunur. **Puan dağıtımı:** deneyim öldürülen düşmanlardan, her seviye 4 puan (güç, saldırı bonusu, savunma bonusu, üretim). **Maceralar** olacak (Adım 2). **Baskın savunması oyuncunun seçimi, varsayılan kapalı** (kapalıyken kahraman baskında saklanır; aksi halde birliksiz yeni oyuncunun kahramanı ilk baskında ölürdü). **Tüketim 4/sa × hız en baştan.**
- Veri `data/hero.json` → `HeroDef` (tüm sayılar; puan anahtarları `HeroDef.POINT_KEYS` sabit). Değerler: saldırı/savunma 60, hız 8, tüketim 4, taşıma 0, can 100, iyileşme 5/sa × hız, deneyim = Σ öldürülen × (saldırı + piyade savunması) / 4, seviye L→L+1 için 60 × L (seviye 1 başlar, en fazla 30; Görkem 2026-12-06: önceden /10 ve 100 × L, 10. seviye ≈ 150 macera → ≈ 28), puan başına güç +15, bonuslar +%1; diriltme 150 × (seviye + 1) her kaynak, 1800 sn × (1 + 0,1 × seviye) ÷ hız.
- Kod: `core/Hero` (seviye toplam deneyimden hesaplanır; `after_battle` deneyim + can + rapor özeti). Durum `GameStateData.hero_*` (ad, xp, puanlar, can, ölü, diriltme başlangıç/bitiş/bedel, `hero_defends`); seferde `Expedition.hero`. `Combat.fight(..., attacker_multiplier, attacker_hero_attack, defender_hero_defense)` ve sonuçta `attacker_ratio/defender_ratio`. `Expeditions.send/check_send/travel_time(..., with_hero)`; kahraman tek başına gidebilir, keşfe gidemez (`FAIL_SCOUT_ONLY`), köyde değilse `FAIL_HERO_UNAVAILABLE`. `Raids.resolve` kahramanı `Hero.defends_raid` ise katar. Raporlarda `hero` alanı. İyileşme `Simulation._accumulate`'te; olay `EVENT_HERO_REVIVED`. Tüketim `Economy.army_upkeep`, üretim bonusu `Economy.production_bonus`.
- Komutlar: `request_send(..., with_hero)`, `request_hero_point(key)`, `request_revive_hero()`, `request_rename_hero(name)`, `request_set_hero_defends(bool)`; sinyal `hero_changed`; seviye atlama ve ölüm bildirimleri.
- Kayıt **v7**: `hero {name, xp, points, health, dead, revive_start, revive_end, revive_cost, defends}`, seferlerde `hero`; v6'dan göçte kahraman köyde, tam can. Tutarsız kahraman seferi (ölüyken veya birden çok) okumada düzeltilir.
- Testlerde `TestCase.new_state()` kahramanı **ölü** kurar (eski testlerin tüketim/savunma sayıları değişmesin); kahraman testleri `with_hero(s)` kullanır.
- **Maceralar (uygulandı):** kurallar `hero.json › adventures` → `AdventuresDef` (**ilk macera oyunun başında** (`first_after_hours` 0, `Adventures.first_delay_sec`) köye en fazla `first_max_distance` 3 kare uzakta (`Adventures.FIRST_FLAG` işareti; Görkem'in isteği 2026-12-06), sonra her 3 oyun saatinde bir (2026-12-06'da 8'den), en fazla 5 aktif (3'ten), en fazla 3, 24 oyun saati sonra kaybolur; `terrains`: çayır/orman/tepe; can kaybı 5 + rastgele(0–15) + 2 × uzaklık; sağ kalırsa deneyim 50 + 15 × uzaklık (2026-12-06'da 15 + 5'ten) ve rastgele bir kaynaktan taban(100 + 40 × uzaklık), dönüşte depoya; ölürse ödül/deneyim yok). Kod `core/Adventures` + `Adventure`; durum `s.adventures`, `adventure_next` (0 = kapalı, yalnızca testlerde), `adventure_rng` (tohumlu, `GameStateData.adventure_seed`). Sefer türü `Expedition.TYPE_ADVENTURE` (yalnızca kahraman, `target_id` macera kimliği; macera varmadan kaybolduysa kahraman geri döner). Olay `Simulation.EVENT_ADVENTURE` (`spawned` / `expired`); rapor türü `Expeditions.REPORT_ADVENTURE` ("Macera" / "Kahraman düştü", ödül). Sinyal `adventures_changed`; yeni macera bildirimi. Kayıt **v8** (`adventures {list, next, rng}`, seferlerde `target_id`); v7'den göçte ilk macera şimdiden bir aralık sonra. Testlerde `new_state()` maceraları kapalı kurar.
- **Kahraman sekmesi ve envanter (Görkem'in isteği, 2026-12-07; `docs/TASARIM_ENVANTER.md`):** veri
  `hero.json › items` → `HeroItemsDef` (`db.hero.items`): `find_chance` 0,3, `bag_size` 12, `tiers` (nadirlik
  **Genel / Sıradan / Nadir / Seçkin**, ad ve çerçeve rengi beyaz / yeşil / mavi / mor (Görkem'in isteği,
  2026-12-08; sayılar onaylandı); bozdurma `sell` 50/100/300/800 her kaynak), `merge_count` 3, `tier_by_distance` (≤3 kare
  55/35/9/1, ≤5 35/40/20/5, ötesi 20/40/28/12), `slots` (weapon, shield, armor, helmet, mount), `list` 20 eşya (her
  yuva × nadirlik bir eşya; Genel: Kama, Hasır kalkan, Deri zırh, Keçe külah, Katır; eski "Keçe zırh" artık
  "Demir zırh" (kimlik `kece_zirh` kaldı); etkiler `attack_pct`/`defense_pct` (kahramanın kendi değerinin — taban + güç puanları — yüzdesi;
  Görkem'in kararı 2026-12-07, düz +15…+70 güç puanlarının yanında görünmüyordu): Silah saldırı %5/10/20/35, Kalkan
  savunma %5/10/20/30, Zırh savunma %6/12/25/40, Miğfer savunma %3/5/10/20, Binek hız +2/3/6/10; düz `attack`/`defense` (kullanılmıyor),
  `speed` kare/sa, `adventure_damage` oran, `regen` oran; her yuva ve
  derecede en az bir eşya olmalı). Kod `core/HeroItems` (saf): `bonus`, `equip` (çantadan; yuvadaki eşya çantada
  aynı yere), `unequip`, `sell` (bağlam köyüne), `roll` (oyuncunun ayrı eşya üreteci `hero_item_rng`: macera
  sonuçları değişmez; çanta doluysa `kept: false`, ama bulunan eşya bir birleştirmeyi tamamlıyorsa alınır),
  **birleştirme** `merge` (aynı eşyadan 3 tane (çanta + takılı) → bir üst nadirlikteki aynı yuva eşyası; önce
  çantadakiler harcanır, takılı olan harcandıysa sonuç takılır; zincirleme; Seçkin birleşmez; `roll` sonucunda
  `merged [{from, to}]`, kayıt okumada da uygulanır), takma/çıkarma kahraman seferde değilken (`FAIL_AWAY`), ölüyken
  olur, takılı eşya ölümde kalır. Etkiler: `Hero.attack/defense` = `base_attack/base_defense` × (1 + yüzde) + düz, yeni `Hero.speed` (seferde ve
  `Expeditions.travel_time`'da), `Adventures.resolve` (can kaybı × (1 − zırh), sağ dönüşte `roll`, raporda
  `item {item, kept}`), `Hero.regenerate` (× (1 + miğfer)). Oyuncuda `hero_items`, `hero_equipped`,
  `hero_item_rng` (kayıtta `hero.items/equipped/item_rng`). Kayıt **v31** (okumada bilinmeyen eşya atılır, yanlış
  yuvadaki çantaya döner, çanta sınırı). Komutlar `equip_item {index}`, `unequip_item {slot}`, `sell_item {index}`;
  `GameState.request_equip_item/unequip_item/sell_item`. Arayüz: **Kahraman sekmesi** (`scripts/ui/hero_page.gd`,
  `HeroPage.PAGE_ID "hero"`, sekme 5 — Raporlar 6, Görevler 7, İstatistikler 8; Input Map `tab_8`; sekme simgesi
  `tab_hero`, rozet dağıtılmamış puan): `HeroCard` Ordu sayfasından buraya taşındı (Ordu sayfasında bağlantı),
  TEÇHİZAT (beş `ItemTile`, `scripts/ui/widgets/item_tile.gd`: yuva simgesi, nadirlik renginde çerçeve (Genel'in
  beyazı açık zeminde gri), renkli adlı ipucu, boş yuva soluk), ÇANTA n/12 (6 × 2), ayrıntı (ad nadirlik renginde
  koyu konturlu, "Nadirlik: X · yuva · n / 3 → üst eşya", etkiler `UiText.item_effects_text`, takılıyla
  karşılaştırma, Tak / Çıkar / Bozdur). Simgeler `assets/icons/item_<yuva>.svg` (kılıç, kalkan, pullu zırh, sivri
  miğfer, eyerli at başı; `importer="keep"`; visuals.json › icons). Bildirim ve macera raporunda "Bulunan eşya: X
  (nadirlik)" / "Çanta dolu: X bırakıldı" / "3 X birleşti → Y (nadirlik)" (`UiText.item_found_text`,
  renkli ad `UiText.item_bbcode`). Sağ paneldeki köy ordusunda kahraman satırı
  (simge, ad, can / seferde / ölü). Nasıl Oynanır'da "KAHRAMAN VE TEÇHİZAT". Testler `tests/test_hero_items.gd`.
- **Silah daha sık (Görkem'in isteği, 2026-12-11):** bulunan eşyanın yuvası `hero.json › items.slots[].weight`
  ağırlığıyla seçilir (`HeroItems._pick_slot`; silah 3, diğerleri 1 → bulunanların ~%43'ü silah, maceraların ~%13'ü).
- **Vaha kahramanla ilhak edilir (Görkem'in kararı, 2026-12-11):** kahramanın katıldığı yağma seferi vahaya varınca
  savaştan sonra vahada hayvan kalmamışsa ve kahraman sağsa, ilhak hakkı varsa vaha çıkış köyüne ilhak edilir
  (`Expeditions.arrive` → `World.annex`; raporda `annex: "annexed"` ya da hata kodu, Raporlar'da "İlhak" satırı).
  Vaha panelindeki "Vahayı ilhak et" düğmesi kaldırıldı, yerine nasıl yapılacağı yazar (komut `annex` duruyor).
  Test `test_expeditions.gd › test_hero_annexes_cleared_oasis`.
- **Kahramanın görünümü (Görkem'in isteği, 2026-12-07):** Kahraman sekmesinde tam boy çizim `HeroFigure`
  (`scripts/ui/widgets/hero_figure.gd`): **Gemini katmanları (2026-12-10; önceki SVG katmanları ve
  `tools/kahraman_figur*.py` kaldırıldı)** `assets/figures/hero_<medeniyet>/` › `body.png` (teçhizatsız taban) ve
  `<armor|weapon|helmet|shield>_<d>.png` (yalnızca eşya; hepsi 600 × 900 aynı tuval) üst üste: body → armor → weapon →
  helmet → shield (d = nadirlik 0–3), boş yuvanın katmanı yok; medeniyetin klasörü yoksa varsayılanınki
  (`HeroFigure.layer_dir`). Binek resmi `assets/figures/hero_mounts/mount_<d>.png` (1000 × 900, ayak çizgisi
  tabanla aynı: alttan 57 px). Sayfada (Görkem'in isteği, 2026-12-10): çizim solda kart ve teçhizatın boyunca
  uzun sütun (`HeroPage.FIGURE_HEIGHT` 620), katmanlar boş kenarları kırpılarak (`HeroFigure.FIGURE_REGION`, tüm
  katmanların ortak dolu alanı; `AtlasTexture`) çizilir; binek ayrı kutuda (`MountPicture`,
  `scripts/ui/widgets/mount_picture.gd`: sağ sütunda eşya ayrıntısının altında, solda atın resmi, sağda ad, nadirlik,
  etki; binek takılı değilse gizli; kahramanın arkasında duran at doğal görünmüyordu). Kart portresi 84 px
  (`HeroCard.PORTRAIT_SIZE`). Üretim: Gemini'de taban figür, sonra her eşya **taban resmin düzenlenmesiyle**
  (yalnızca eşya eklenir; ölçüldü: kayma 0 px, eşya dışında fark ~1), `tools/kahraman_katman.py` eşyayı taban ile
  farktan keser (eşik, açma/kapama, boşluk doldurma, kenar yumuşatma, magenta silme + 1 px aşındırma; binekte pembe
  arındırma). Promptlar `docs/GEMINI_PROMPTLARI.md` §6–§7, ham dosyalar `art/gemini/kahraman_<osm|roma>_*`,
  `binek_<d>`. Haritada kahramanlı seferde bölüğün önünde altın renkli
  kahraman (`map_view._add_hero`); binek takılıysa bineğin renginde low-poly atın üstünde (`visuals.json ›
  map_tile.params.hero_color`, `hero_mount_colors`); kahraman tek başınaysa yalnız o. Kahraman kartında değerler
  toplam ("Saldırı 486"); fare üstüne gelince ipucu (`RichTooltipLabel`, renkli): "360 + 126 Ejder kılıcı bonusu"
  (eşyalar yeşil) ve "360 = taban 60 + güç puanları 300" (Görkem'in isteği 2026-12-08; önceden "180 +60") ve "Teçhizat: macerada can kaybı −%20, iyileşme +%70".
- **Ordu hızı:** sefer en yavaş birimin (ve kahramanın) hızıyla yürür (`Expeditions.slowest_speed`); `SendTroops`
  bilgi satırında "En yavaş: X (N kare/sa)".
- **Macera sırası (Görkem'in isteği, 2026-12-07):** kahraman seferdeyken veya ölüyken macera karesinde "Bey dönünce
  yolla (sıraya ekle)" / "Sıradan çıkar" (`Adventures.enqueue/dequeue`, en fazla `max_active`; gidilen macera
  girmez). Kahraman köyüne dönünce (ölüyse dirilince) sıradaki maceradan sağ çıkacak kadar canı varsa (en kötü can
  kaybı zırhla + 1, `Adventures.safe_health`) hemen, yoksa iyileşeceği an (`Hero.regen_per_second`) kendiliğinden
  yola çıkar: `Adventures.queue_dispatch_time` → `next_event_time(db, s)`, `tick` → `_dispatch` (kahramanın köyünden
  `Expeditions.send`; sonuç `dispatched`, gönderilemeyen düşer); kaybolan macera sıradan düşer. Oyuncuda
  `adventure_queue` (kayıtta `adventures.queue`). Kayıt **v32**. Komutlar `queue_adventure`, `unqueue_adventure`;
  `GameState.request_queue_adventure/unqueue_adventure`, "yola çıktı" bildirimi. Sağ panelde kahraman satırında
  "sırada N macera". Testler `test_adventures.gd` sonu.
- **Arayüz (eski, Ordu sayfası):** Ordu sayfasının üstünde `HeroCard` (ad düzenlenir, durum, seviye + deneyim çubuğu, can çubuğu, değerler, puan dağıtma "+", "Baskınlarda köyü savunsun", ölüyken diriltme bedeli/süresi/düğmesi; `simulation_advanced` ile canlı). Diriltme buradan yapılır (Merkez Konak'tan değil). `SendTroops`'ta "… katılsın (kahraman)" (kahraman köydeyse; birlik yokken de tek başına gönderilebilir). Haritada macera karesi `site_kind "adventure"` (sandık + bayrak, `visuals.json › map_tile.params.adventure_color`, `move_colors.adventure`); seçilince seçim panelinde kaybolma, yol süresi, can kaybı aralığı, kazanç ve "… maceraya gönder". Raporlarda "KAHRAMAN" satırı (`UiText.hero_report_line`). Sağ panelde macera seferleri ve kahraman ipucu. İşaret kutuları `GhostButton` varyasyonuyla (aksi halde temanın mavi düğme stilini alır).

### 4.19 Stil: low-poly modeller (uygulandı: tüm köy binaları)
- **Kararlar (Onur):** ilk gerçek model Merkez Konak; Godot içinde Claude tarafından, basit parçalardan; **low-poly, düz renk** (doku yok); **3 aşama**.
- Sahne `scenes/models/konak_model.tscn` + `scripts/world/models/konak_model.gd`: geometri kodla kurulur (kutular + kırma çatı `ArrayMesh`); aşamalar: 1 küçük ev (taş temel, badanalı tek kat, köşe dikmeleri, kırma çatı, baca), 2 iki katlı konak (taş zemin kat, öne/yana çıkmalı üst kat, kiriş kuşağı), 3 cumbalı büyük konak (İznik mavisi kuşak, ahşap payandalı cumba ana çatının saçağı altında, iki baca). Kapı/pencereler kameranın gördüğü +x ve +z yüzlerinde. İnşaat sürerken ahşap iskele; seçimde tüm malzemelere hafif sarı ışıma; etiket ve çarpışma kutusu yer tutucuyla aynı sözleşmede.
- `visuals.json › konak`: `min_level` 0 / 4 / 8 → `params.stage` 1 / 2 / 3 (eşikler buradan değişir). Renkler betikte `colors` (dışa açık); `params.colors` ile geçersiz kılınabilir.
- **Ortak temel `BuildingModel`** (`scripts/world/models/building_model.gd`): sözleşme (arsa, seçim ışıması, iskele, etiket, çarpışma), palet (`colors`: plot, stone, stone_dark, plaster, timber, roof, roof_dark, trim, glass, door, lead, flag, awning, goods) ve parçalar (`_box`, `_cylinder`, `_cone`, `_dome`, `_arch`, `_window`, `_door`, `_timber_frame`, `_flag`, `_merlons`, `_roof`). Alt sınıf yalnızca `_build_stage(stage, y)` yazar ve `_top`'u ayarlar. Sahneler `scenes/models/<bina>_model.tscn` (Plot, Model, Scaffold, Label, Body/Shape).
- **Kışla** (`kisla_model`): 1 bayraklı ahşap çatkılı koğuş + talim kütükleri, 2 kemerli kapılı taş avlu + taş koğuş, 3 mazgallı avlu + iki katlı koğuş + köşe kulesi + kapı üstünde bayrak.
- **Pazar** (`pazar_model`): 1 tenteli açık tezgâhlar, 2 kemerli tek kubbeli arasta, 3 dört kurşun kubbeli bedesten + tenteler.
- **Surun ayrıntıları ve kapı bayrakları (Görkem'in isteği, 2026-12-11):** taş surda koyu kaide, korniş, dış yüzde mazgal
  delikleri (`_wall_details`, dış yön `_outward`); kulelerde kaide, korniş, mazgal delikleri, aşama 3 külahlarında altın
  alem (`_finial`), ahşap kulelerde merdiven; kapıda demir kuşaklı kanatlar, taş çerçeve ve kilit taşı, mazgallar, aşama
  3'te makikuli sırası, fenerler (`_lantern`), yol döşemesi; çit aşamasında iç kuşak (`_rail`). Viking: çitte seyrek
  boyalı kalkanlar (`_add_shield_facing`), kuşak, kapıda meşaleler ve tahta döşeme. Japon: mahya, taş temelde derzler,
  kapıda taş fenerler (tōrō) ve demir kuşaklar. **Kapılardaki bayraklar ve asılı sancaklar medeniyetin bayrağı**
  (`civilizations.json › flag`; stil = medeniyet kimliği, boşsa varsayılan) aşama 1'den itibaren (`_pole_flag`;
  `flag_wave.gdshader`'a `use_texture`/`flag_texture`, asılı sancakta yatay bayrak 90° döner; `Ambience.flag_material(...,
  texture)`; doku `Ambience.flag_texture(db, civ)`, harita sancakları da bunu kullanır).
- **Sur** (`wall_model`, halka; `BuildingModel`'den türemez): 0 kesikli temel, 1 ahşap kazık çit + ahşap gözetleme kuleleri + ahşap kapı, 2 mazgallı taş sur + kare burçlar, 3 yüksek mazgallı sur + konik külahlı yuvarlak burçlar + bayraklı kapı. Kapı köy yolunun geçtiği +z tarafında (`GATE_HALF`); kapı yanına kule konmaz. İnşaatta yarı saydam hayalet. Her duvar parçası tıklanabilir.
- **Diğer binalar** (hepsi `BuildingModel`): Depo (sundurma → kemerli taş ambar → vinçli uzun depo), Tahıl Ambarı (direkler üstünde serender → büyük serender → taş ambar + serender), Sığınak (ahşap kapaklı höyük → taş girişli → kemerli, bacalı, bayraklı), Değirmen (dönen kanatlı yel değirmeni, aşama 3'te un ambarı), Hızarhane (sundurmada hızar → tahta yığınları → dönen su çarkı ve kanal), Kiremithane (kubbeli kil fırını → kurutma sundurması → iki fırın + baca), Dökümhane (bacalı ocak + örs → korlu kemerli dökümhane → yüksek fırın kulesi), Hamam (tek kubbe → büyük + küçük kubbeler → camekânlı giriş), Ahır (açık ahır + at → çitli padok, iki at → taş ahır, samanlık, üç at), Silahhane (ocaklı atölye + askı → kalkanlı taş atölye → kuleli cephanelik).
- `BuildingModel` ekleri: dönen parçalar (`_spinner`, `_sails`, `_water_wheel`; `_process` döndürür), `_horse`, `_log_pile`, `_crates`, `_mound`; palete earth, grass, hay, brick, iron, water, horse, ember.
- **Araziler** (`FieldModel` ← `BuildingModel`; `scripts/world/models/<tür>_field_model.gd`, `scenes/models/<tür>_field_model.tscn`): altıgen taban ve altıgen tıklama alanı (tüm tabanı kaplayan alçak levha `CLICK_LOW_HEIGHT` + ortada modelin tam yüksekliğinde çekirdek `CLICK_CORE_RATIO`, Body altında `CoreShape`; tek yüksek prizma öndeki alanın havadaki boş kısmıyla arkadakine yapılan tıklamayı yutuyordu; harita kareleri de aynı), "Ad · seviye" etiketi, **seviye 0'da da model** (işlenmemiş arazi); yerleşim alan kimliğinden tohumlu (`_rand`, `_spot`). Aşamalar 0 / 1 / 2 / 3 ← seviye 0 / 1 / 4 / 8. Ormanlık (seyrek ağaç → kütükler → oduncu kulübesi → kamp, hızar sehpası), Kil Ocağı (toprak lekeleri → kazı çukuru, kürek → büyük çukur, el arabası, raf → basamaklı ocak, kulübe), Demir Madeni (kayalık → ahşap çerçeveli maden ağzı → raylar, araba, cevher → iki ağız, kulübe), Tarla (filizler → sürülmüş küçük tarla → altın başak sıraları, korkuluk → dolu tarla, saman yığınları, ambar).
- **Araziler Gemini çizimlerine göre yeniden (Görkem'in isteği, 2026-12-12; 2B çizim yerine kodla; Görkem beğendi):** `FieldModel`
  kalın katmanlı blok (`BLOCK_HEIGHT` 0,85 m: üstte arazinin rengi, sarkan çimen saçağı, toprak / koyu toprak / taş
  bantları, yanlara gömülü faset taşlar; renkler türün `side_*` paletinden, varsayılanlar `FieldModel.BLOCK_COLORS`),
  parçalar kurulunca tek meshte birleşir (`_bake_model`, köşe rengi; hareketli parçalar kalır; Araziler'de çizim çağrısı
  ~1.840 → ~306), etiket arazinin ortasında alçakta (`_label_low`). Harita kareleri ikisini de kapatır (kendi
  birleştirmesi var). Ormanlık: sık karışık orman → açıklıkta testere tezgâhı → kütük ev, yol, kütük yığınları →
  kerestelik (sundurma, vinç, tahta istifleri, araba). Tarla: çiçekli çayır → çitli sürülmüş tarla → yollarla ayrılmış
  dört başak parseli + korkuluk → üç parsel + saman damlı ambar, saman yığınları. Kil: çimen lekeli kızıl toprak →
  basamaklı çukur (`_raised_ring`: ortası delik yükseltilmiş zemin + iç basamak halkaları), raflar, merdivenler →
  kiremit sundurmaları, fırın, tuğla istifleri. Demir: faset kayalık tepe → maden ağzı, ray, araba → iki ağız, iskele →
  kuyu kulesi, ev, kesişen raylar, cevher yığınları. Ortak parçalar `FieldModel`'de (`_pine`, `_broadleaf`, `_bush`,
  `_tuft`, `_path`, `_log`, `_log_stack`, `_cabin`, `_sawhorse`, `_plank_stack`, `_crag`, `_blob`, `_hex_spot`).
- **Köy altıgeni** (`village_hex_model`, `FieldModel`'den; görsel varlık `village_hex`, `GameDb.VIEW_ENTITY_IDS`): İznik mavisi kenar, çayır, kapıya (+z) ve yanlara toprak yol; ortada Merkez Konak minyatürü (aşaması Konak modelinin aşaması), çevresinde evler (sayı = sınırla(`houses_min` + inşa edilmiş bina / `buildings_per_house`, `houses_min`, `houses_max`)) ve ağaçlar; Sur inşa edildiyse aşamasına göre minyatür sur (ahşap çit + ahşap kuleler / mazgallı taş + kare burçlar / yüksek sur + konik külahlı yuvarlak burçlar). `fields_view._update_village_hex` durumu okuyup `apply_visual`'a `konak_stage`, `wall_stage`, `buildings_built` ekler (binalar etkiden bulunur: `construction_time_factor`, `defense`); bina seviyesi değişince ve köy adı değişince güncellenir. Etiket "Köy adı / Köye gir", minyatürün hemen üstünde.
- **Harita kareleri** (`map_tile_model`, `FieldModel`'den ama kare taban; sözleşme ve `info` alanları yer tutucuyla aynı: `terrain, tile_size, site_kind, site_level, site_color, annexed, label`): arazi levhası (`terrain_colors/terrain_heights`) + süs: çayırda ot, çiçek, çalı, ara sıra ağaç; ormanda sık ağaç ve kütük; tepede arazi renginin koyusu höyükler ve kayalar; gölde saz ve nilüfer. Yer varsa süs ortadan kaçınır. Köy: taş sur halkası, Konak, evler, mavi bayrak (`home_color`). Oba: seviye + 1 çadır (`camp_color`), ateş, bayrak; seviye 3+ ahşap çit ve gözcü kulesi. Vaha: seviyeyle büyüyen gölet, hurmalar, kaynak renginde (`site_color`) yığın; ilhaklıysa kulübe + `annexed_color` bayrak. Macera: sandık (`adventure_color`), altınlar, bayrak, meşale. **Performans:** kare parçaları tek `ArrayMesh`'te birleşir (`_merge_model`: renkler köşe renginde, tek malzeme `vertex`, seçim ışıması onda); tüm harita ekrandayken çizim çağrısı 8175 → 1215, ~200 fps (yer tutucu ~300). Bu kalıp başka kalabalık görünümlerde de kullanılabilir.
- **Görünüm çevreleri (Görkem'in isteği, 2026-12-05):** `Scenery` (`scripts/world/scenery.gd`, `scenes/views/scenery.tscn`; görsel varlıklar `fields_scenery`, `village_scenery`, `GameDb.VIEW_ENTITY_IDS`): verilen zemin çokgenine tohumlu orman (iğne yapraklı + yaprak döken ağaç, çalı, kaya), ağaç konmayan yerlere ot öbekleri/çiçekler, isteğe bağlı ekin tarlaları; yoğunluk değer gürültüsüyle kümelenir, kenara doğru artar; dolu alanlar çağıranın `occupied(p) -> uzaklık` fonksiyonundan (Araziler: altıgenler; Köy: sur elipsi — savunma etkili binanın `radius_x/z` görsel ayarı — ve yollar). Köyde `_farm_plots`: surun çevresinde sura teğet tarlalar. Tek mesh (köşe rengi, elle düz normaller, dışa bakan sarım; tek çizim çağrısı). Ayarlar `visuals.json › fields_scenery / village_scenery .params`; zemin payları `fields_layout.json › ground_margin` 11, `village_layout.json › ground.surroundings` 14 (kapı yolu zeminin kenarına uzatıldı). **Uzak katman (Görkem'in isteği: kenarlar siyah kalmasın; araziler dış dünyaya, köy topraklarına açılsın):** `params.far` (üst ayarlara eklenir, `Scenery.far_params`) varsa zemin `half_size` m'ye kadar tek düzlem (eski kenarlıklı ada yok) ve oyun zemininin dışına ikinci bir `Scenery` ("Wilds"): sade ağaçlar (`simple_trees`), tarım kuşağı (`farm_belt`), açık halka (`open_ring`: kuşakta ağaç az). Yollar `params.roads` (üst katman çizer, `draw_roads: false` uzakta yalnızca kaçınır): Araziler'de dış halkadan ormana iki yol, Köy'de kapı yolu ufka. Köy iç katmanı seyrek (`density_edge` 0): köy tarlalara açılır. Harita da (`map_scenery`, `map_view._build_scenery`): harita kenarından `outer_margin` m'ye kadar çayır zemin ve orman, uzak tarla açıklıkları; mod değişince (`_rebuild_static_if_resized`) eski katman `Scenery.dispose()` ile güvenle kaldırılır. Uzak katmanlar `points_per_frame` ile kareler arasına yayılarak üretilir (eşzamansız `build`; açılış 9,3 → 7,7 sn); mesh doğrudan dizilerle kurulur (SurfaceTool yerine). Ölçüm: 72–75 fps; katman başına üretim 30–700 ms.
- **Birlik ve kahraman portreleri (Görkem'in isteği, 2026-12-05; tarz: kalın konturlu, düz renkli çizgi film illüstrasyonu):** `assets/portraits/<birim>.svg` + `kahraman.svg`, elle yazılmış SVG (256×256 viewBox, yuvarlatılmış çerçeve, arka plan gökyüzü + tepe; kontur `#2A1B12`, ortak palet). Yollar `visuals.json › portraits` (birlik kimliği veya `hero`; `VisualsDef.portraits`, `GameDb` birlik kimliklerini doğrular). `scripts/ui/portraits.gd` (`Portraits.texture/rect`): SVG istenen piksel boyutunda çizilir (keskin) ve önbelleğe alınır; dışa aktarmada `assets/portraits/*.svg` pakete girer (`export_presets.cfg › include_filter`; **her `.svg.import` dosyası `importer="keep"` olmalı**, yoksa Godot SVG'yi dokuya çevirir, ham dosya pakete girmez ve exe veri doğrulamasında durur; yeni SVG eklenince bunu ayarla). Sağ paneldeki köydeki ordu ve `SendTroops` satırlarında `unit_<id>` simgesi (`Icons.unit_rect`) ve birliğin adı (Görkem'in isteği 2026-12-10; önceden yalnızca simge ve sayı). Birlik adları tıklanabilir bağlantı (`LinkButton`, temada yeşil): Kışla/Ahır eğitim satırı (`TrainingRow`) ve Ordu sayfası kartı Genel Bakış'ta o birliği açar. Bina panelinde gereksinim karşılanmıyorsa "Gereksinimler" satırı (`UiText.building_requirement_lines`: ✓ yeşil / ✗ kırmızı, şu anki seviye; `Construction.requirements_met`). Kullanım: Ordu sayfası `UnitCard` (112 px, solda), `HeroCard` (136 px), eğitim satırı `TrainingRow` (44 px, adın yanında). Ordu sayfası artık kaydırılır (`SCROLL_HEIGHT` 740). Önizleme aracı `tools/svg_onizle.gd` (SVG → PNG sayfası). **NPC portreleri** (2026-12-06, Görkem'in isteği): `eskiya` (yemeni, yüz bezi, yatağan), `okcu` (kukuleta, yay, okluk), `kurt`, `domuz`, `ayi` (baş portreleri); arka planda koyu orman tepeleri. Şimdilik kullanılmıyor (raporlar simge kullanır; genel bakış sayfasında kullanılabilir).
- **Arayüz simgeleri (Görkem'in isteği, 2026-12-05):** `assets/icons/*.svg` (64×64, portrelerle aynı tarz): wood/clay/iron/crop, population, time, vp, settings, build, tab_fields/village/map/army/reports/quests/stats. Yollar `visuals.json › icons` (`VisualsDef.icons`); `scripts/ui/icons.gd` (`Icons.texture/rect`, simgesi yoksa kaynak renginde kare). Kullanım: üst çubuk kaynak kartları (`ResourceDisplay`), maliyet çipleri (`CostChips`; inşaat, eğitim, takas, raporlar), sağ panel bölüm başlıkları (`side_panel.HEADING_ICONS`) ve üretim satırları, sekmeler (`tab_strip.TAB_ICONS`), üst çubukta ZP, Ayarlar ve nüfus. `Portraits.load_texture` ortak SVG yükleyici (ölçek `viewBox`'tan). Önizleme aracı da `viewBox`'u okur. **Birlik simgeleri** (2026-12-06, Görkem'in isteği; Travian raporlarındaki gibi silah simgesi): `unit_mizrakci` mızrak, `unit_gozcu` göz, `unit_kilic` pala, `unit_akinci` at başı, `unit_gocer` çadır, `unit_subasi` sancak, `unit_hero` tüylü miğfer, `unit_eskiya` hançer, `unit_okcu` yay ve ok, `unit_kurt` kurt başı, `unit_domuz` dişli domuz başı, `unit_ayi` pençe izi. Dışa aktarmada `assets/icons/*.svg` pakete girer.
- **Genel Bakış: tüm medeniyetler, hükümdarlar ve kahraman (Görkem'in isteği, 2026-12-11):** ana sayfada ve
  medeniyete bağlı grup sayfalarında medeniyet seçici (`OverviewPage._civ`, amblemli düğmeler; sayfa dışarıdan açılınca
  oyuncunun medeniyeti): oyuncu birlikleri, bina adları ve aşama resimleri, eğittiği birlikler, hükümdarlar ve kahraman
  seçilen medeniyetten (sayfa doldurulurken `db.set_display_civ(_civ)`, sonra oyuncununkine döner). Başka medeniyetin
  birliğinde oyuncunun geliştirmeleri gösterilmez (temel değerler + "o medeniyetle oynayınca eğitilir"). Yeni bölüm
  "HÜKÜMDARLAR VE KAHRAMAN": `KIND_RULER` sayfası (portre, açıklama, güçlendirmeler, bedel, süre, Saray gereksinimi,
  "bu hükümdar sende"), `KIND_HERO` sayfası (kimlik medeniyet; değerler, seviye ve puanlar, teçhizat ve maceralar, en
  iyi teçhizatlı tam boy `HeroFigure.show_kit`, kendi medeniyetinde şu anki durum + "Kahraman sekmesini aç"). Saray
  sayfasında yetiştirdiği hükümdarlar, ibadethane sayfasında güçlendirmeleri (en yüksek seviyede).
- **Genel Bakış sayfası (Görkem'in isteği, 2026-12-06; Travian'ın oyun içi yardımı gibi, görseller özgün):** `scripts/ui/overview_page.gd` (`PAGE_ID "overview"`, `PAGE_TABS` içinde, `hud.tscn › OverviewPage`). Ana sayfa → grup listesi → kayıt; altta « / Genel bakış / » (aynı grupta önceki/sonraki). Gruplar veriden: birlikler Beylik askerleri (`trainable`), Eşkıyalar ve Doğa (NPC'de yeni isteğe bağlı `animal` alanı; NPC'lere `description` da eklendi), binalar etkiden: Altyapı (`construction_time_factor`, önce bakılır), Kaynak ve üretim (`storage`, `production_bonus`), Askerî (eğittiği birlik veya `unit_upgrades/defense/heal_per_level/cavalry_upkeep_reduction/training_time_factor`), kalanı Altyapı. Birlik kaydı: başlıkta `unit_<id>` simgesi ve ad, rapor tablosu stillerinde değer tablosu (saldırı `stat_attack`, piyade/atlı savunması `stat_def_inf/stat_def_cav`, eğitilebilirse dört kaynak maliyeti), hız `stat_speed`, taşıma `stat_carry`, tüketim, eğitim süresi (şu anki hızla), açıklama, **oyuncunun
  geliştirmeleri (Görkem'in isteği, 2026-12-07):** oyuncu birliğinde değerler "10 +1,3" (artış yeşil, ipucunda
  kaynağı: Silahhane donanımı seviyesi ve Medrese yüzdesi; `Research.battle_factor`, ağaç `unit_factors`), hız
  (Yol bilgisi; grup listesinde ve değer tablosunda her birliğin hızı, Görkem'in isteği 2026-12-08), taşıma (Heybe), tüketim (Erzak, atlıda Ahır; yüzde), eğitim süresi (bina + Talimhane) aynı biçimde;
  altında "Silahhane · donanım n / 10" (köye geçip Silahhane'yi seçer) ve "Medrese · araştırma ağacı" düğmeleri, gereksinimler (bina bağlantıları, bu köyde karşılandı mı), NPC'de nerede karşılaşıldığı; sağda tam boy çizim. Bina kaydı: seviye 1 maliyeti ve süresi (bu köyün Konak'ıyla), en yüksek seviye, bu köydeki seviye, açıklama, seviye 1 ve en yüksek seviye etkileri (`UiText.building_effects`), eğittiği birlikler, gereksinimler (bina, arazi, unvan). Başlıkta simgenin solunda "‹ Geri": sayfa içi geçmişte önceki kayda, geçmiş boşsa sayfanın açıldığı görünüme ve o andaki seçime döner (ör. Kışla eğitim satırından açıldıysa köy + Kışla seçili). Açılış: Ayarlar › Yardım "Genel bakış", Nasıl Oynanır başlığındaki düğme, Ordu sayfasında birlik kartının "Ayrıntı" bağlantısı; `EventBus.overview_requested(kind, id)` (`""` ana sayfa, `unit`, `building`). Bağlantılar `LinkButton` (temada turkuaz). **Tam boy çizimler** `assets/figures/<birlik>.svg` (200×300, saydam, ölçeğe göre; `tools/figur_uret.py` ortak gövde kalıbıyla üretir; `importer="keep"`; `visuals.json › figures`, `VisualsDef.figures`, birlik kimliği veya `hero` doğrulanır; dışa aktarma `include_filter`'da `assets/figures/*.svg`): Mızrakçı (sivri miğfer, zincir yakalık, kırmızı kaftan, sarmal kalkan, mızrak), Gözcü (keçe börk, yeşil kaftan, eli alnında, sırtta yay), Kılıç Ustası (sarıklı miğfer, pullu zırh, mavi kaftan, kalkık pala), Akıncı (kalpaklı, turuncu kaftanlı, yaylı süvari, doru at), Göçer (keçe külah, yün pelerin, bohçalı asa, kır sakal), Subaşı (beyaz kavuk, kürk yakalı mor kaftan, omzunda gürz), Eşkıya, Eşkıya Okçusu, Kurt, Yaban Domuzu (yan görünüş), Ayı (ayakta). Kahraman kaydı henüz yok. `tests/test_game_db.gd`: her birliğin simgesi ve çizimi var.
- `visuals.json`: tüm binalar model kullanır; seviye 0/4/8 → stage 1/2/3, en fazla seviye 5 olan üretim binalarında 0/2/4. Yer tutucular (`building_block.tscn`, `wall_ring.tscn`) yalnızca `default` kuralı ve geri dönüş için duruyor.

### 4.20 Köy yaşamı (uygulandı; yalnızca görsel; ŞU AN KAPALI: `enabled: false`)
- **İstek (Onur):** köy canlı görünsün: yürüyen köylüler, surda nöbet tutan askerler.
- `scripts/world/village_life.gd` + `scenes/views/village_life.tscn`; köy görünümü `visuals.json › village_life` sahnesini `_build_static` sonunda ekler. Oyun durumunu yalnızca okur, değiştirmez; kayıt yok.
- **Köylüler:** sayı = sınırla(villagers_base + nüfus / population_per_villager, min, max). Konak'tan (0,0) çıkan yollarda yürür (`village_layout.json › roads`; baştan `road_start_offset`, binaya giden yollarda sondan `road_end_offset` kırpılır), yolun sonunda binaya "girer" (kısa süre görünmez) ve döner; Konak'ın çevresinden dolanarak başka yola geçer. Kapı yolunun sonu köyün dışıdır (gelen giden köylüler).
- **Nöbetçiler:** sayı = min(köydeki toplam birlik, guards_max); Sur (savunma etkili bina) inşa edilmemişse yok. Sur çevresi (kapı hariç, `gate_gap_radians`) eşit bölümlere ayrılır, her nöbetçi kendi bölümünde ileri geri yürür; yükseklik `WallModel.STAGE_SHAPES`'ten (aşama 1 ahşap çitte zeminde, çitin iç tarafında). Kırmızı giysi, beyaz börk, mızrak.
- Figürler low-poly: bacaklar kalçadan, kollar omuzdan (ten renkli eller) ters sallanır, gövde seker; nöbetçinin sağ eli mızrağı tutar. Parçalar figürün `parts` metasında.
- **Davranış (Onur'un isteği, 2. tur):** yürüyüş yavaş (köylü 0,55, nöbetçi 0,3 m/sn). Yolda `chat_distance`'tan yakınlaşan iki köylü `chat_spacing` arayla karşılıklı durup `chat_min–chat_max` sn el kol hareketleriyle (kol kalkar, baş sallanır) sohbet eder; sonra yeni hız alır, yarı olasılıkla geri döner, `chat_cooldown` sn yeni sohbete girmez. Arada `idle_chance` olasılıkla tek başına durup etrafına bakar. Nöbetçi bölüm ucunda `guard_pause` sn durup surun dışına bakar.
- **Animasyon düzeltmeleri (görsel temizlik turu 1):** figürler hedef konuma/yöne yumuşakça yaklaşır (`follow_rate`, `turn_rate`; köşede, Konak çevresine geçerken, sohbete girip çıkarken sıçrama yok); yol köşelerinde normal `corner_blend` boyunca harmanlanır; Konak çevresindeki yay eski yolun şerit noktasından yeni yolunkine gider. Binaya girerken son `fade_distance` metrede solar, çıkarken belirir; yeni/eksilen köylüler `fade_time` sn'de belirir/kaybolur (`GeometryInstance3D.transparency`, meshler `parts.meshes`'te). Kaçınma (`_avoid`): önündeki aynı yöne yürüyene yetişen arkasında kalır (`follow_gap`), duran/karşıdan gelen/çok yavaş olanın yanından geçer (`avoid_look`, `avoid_clearance`, `road_half_width`, `sidestep_rate`); Konak çevresinde yarıçap yönünde. Sohbet aralığı 0,8 m, ikisi yerlerine süzülür. Nöbetçi bölümleri kule ve kapı arasındaki boş yaylara dağıtılır (`WallModel.tower_angles/tower_radius`, `guard_tower_clearance`, `guard_min_arc`), yürüyüş hızı elips üzerinde sabit. Ölçümle doğrulandı (120 sn): kule içi 7155 → 0 kare, üst üste binme 3303 → 186, en büyük sıçrama 0,76 → 0,13 m.
- **Yerinde yaşam (3. tur, Onur'un isteği: "sürekli yürüyen insanlar canlı hissettirmiyor"):** (1) banklarda oturup sohbet eden gruplar (`bench_groups`: iki karşılıklı bank; konuşan sırayla değişir, el kol hareketi yapar, dinleyenler ona döner ve başını sallar, arada grup güler); yerler yollardan/arsalardan uzak boş noktalardan seçildi. (2) Yük taşıyanlar (`_carriers`, `_refresh_carriers`): rotalar bina etkilerinden — üretim binası (`production_bonus`) ve köy kapısı (işlenen arazilerin ürünü, `gate_carries_field_resources`) → o kaynağı saklayan depo (`storage`); yalnızca inşa edilmiş binalar; yük `carry_props` (omuzda kütük/çuval, önde kerpiç/demir), dönüşte eli boş; sayı nüfusla (`population_per_carrier`, `carriers_max`). (3) Pazar (`trade_rate` etkili bina inşa edildiyse): aşamaya göre tezgâhların önünde tüccarlar (`market_merchants`; el sallar, yakın müşteriye döner, konuşur); Pazar yolunun sonuna gelen köylü boş müşteri yeri (`market_customers`) varsa `market_path` ara noktalarından tezgâha yürür, bakınır, ürüne uzanır, elinde bohçayla döner; köylüler Pazar yolunu `market_weight` kat daha sık seçer. Yolların bittiği bina `_road_plot`'ta. Ölçüm (180 sn, Onur'un kaydı): 4 taşıyıcı (kapıdan Depo/Ambar'a), 13 oturan köylü, 3 tüccar.
- Tüm sayılar/hızlar/süreler/renkler `visuals.json › village_life.params`.
- Yerleşim: kapıya giden yol artık Sığınak höyüğünün yanından kıvrılır (`[[0,0],[0,6.6],[2.7,7.4],[2.7,10.6],[0,11.4],[0,18]]`).

### 4.21 Rakip beylikler (Adım 1–3 uygulandı)
- **Kararlar (Onur, 2026-09-30):** hafif model (seviyeyle büyüyen güç; tam köy simülasyonu yok); Adım 2'de uyarılı saldırılar (baskın gibi şerit + haritada yaklaşan ordu, Ayarlar'dan kapatılabilir); Adım 3'te savunması kırılan rakip **tabi olur ve haraç öder**; diplomasi şimdilik yok. Adım 1 sayıları Onur onayladı.
- Veri `data/rivals.json` → `RivalsDef` (sayı 3, köye ≥ 4 ve birbirine ≥ 4 kare, adlar/renkler, başlangıç seviyesi uzaklıktan 1–3, seviye S→S+1: 18 × 1,3^S oyun saati (tempo 2. turu; önceden 12; büyüme 2026-12-06'da 1,5'ten 1,3'e, Görkem: seviye 10 ~31. gün), en fazla 10; birlikler oyuncu birimleri: Mızrakçı 10 + 6·S, Kılıç 4·S (S ≥ 2), Akıncı 2·S (S ≥ 4); toparlanma 8 oyun saati doğrusal; sur sabit 12·S, çarpan 1 + 0,04·S; ganimet 400·S başlangıç, 25·S/sa, üst sınır 1000·S).
- Rakip `s.sites` içinde `MapSite.KIND_RIVAL` (ek alanlar `name, color, next_level_at, regen`); keşif/yağma/rapor obalardaki akışla. Üretim `Rivals.generate` ayrı tohumlu üreteçle (`map_seed + seed_offset`), obalardan/vahalardan sonra ve onlara dokunmadan (prototip harita testi aynı kalır); `Rivals.ensure` rakip yoksa ekler (yeni oyun; v9 öncesi kayıtta okumada).
- `core/Rivals`: `update` (World.update_site rakipte buna gider: seviye atlamaları kendi anlarında, aralarda ganimet ve toparlanma o anki seviyeyle), `base_troops` (`World.troops_for`, ortak birlik tablosu fonksiyonu), `defense` (Vector2: x sabit, y çarpan; `Expeditions.arrive` rakipte uygular), `level_up_seconds`, `next_event_time`, `tick`. Rakip yenilince yeniden dolma zamanlayıcısı kurulmaz (toparlanır).
- Seviye atlama `Simulation.EVENT_RIVAL` (`site`, `level`); GameState `sites_changed` + "X güçlendi: seviye N" bildirimi. Raporlarda `site_name` (UiText.report_site_name onu kullanır).
- Kayıt **v9**; `_fix_rival` seviyeyi sınırlar, tam gücü veriden yeniden hesaplar, fazla birliği kırpar, eksik zamanlayıcıyı kurar; adsız rakip atılır. Onur'un kaydı kopyada uyarısız taşındı (16 yer korundu, 3 rakip eklendi).
- Arayüz: seçim panelinde `_fill_rival` (güç, sur, "… sonra seviye N"), harita etiketi "Ad / Sv N", raporlarda ve yan panelde rakibin adı, seviye atlama bildirimi. Harita karesi `map_tile_model._rival` (`site_kind "rival"`, `site_color` = beyliğin rengi): 1–3 ahşap çit + ahşap kuleler, 4+ mazgallı taş sur + külahlı burçlar, burç sayısı ve evler seviyeyle artar, 5+ kubbeli cami ve minare, 8+ iki katlı konak; burçlarda beyliğin renginde bayraklar.
- Testlerde `TestCase.new_state()` rakipleri çıkarır; rakip testleri `with_rivals(s)` veya elle kurulmuş yer kullanır (`tests/test_rivals.gd`, `tests/test_rival_attacks.gd`).
- **Adım 2 saldırılar (uygulandı; sayılar Onur onayladı, varsayılan açık):** `rivals.json › attacks` (seviye 3+, ilk deneme 48 + rastgele(0–24) oyun saati sonra, aralık 36 + rastgele(0–24) oyun saati ÷ hız, ordu her türün %50'si, yürüyüş oyuncu seferleriyle aynı formül ve en az 60 sn, aynı anda en fazla 1 ordu yolda, bir saldırı sonuçlanınca **tüm** rakiplerin sıradaki denemesi en az 3 gerçek dakika sonra → çevrimdışı en fazla bir saldırı). Rakipte `next_attack_at`; yoldaki ordular `s.rival_attacks` (`Expedition.TYPE_RIVAL_ATTACK`, x/y = rakip), `s.rival_attacks_enabled`, `s.rival_rng`. `Rivals.attack_tick` (önce varışlar, sonra denemeler; `_try_launch`, `_arrive`), `march_seconds`, `army_for`, `marching_troops` (yoldakiler toparlanmada var sayılır), `set_attacks_enabled` (kapatınca yoldaki ordular geri çekilir). Savunma ortak `Raids.defend(db, s, t, attacking, site)` (eşkıya baskını da bunu kullanır): köydeki birlikler, Sur, kahraman, Hamam, Sığınak; rapor `REPORT_DEFENSE` + `site_name` ("X saldırısı: köyün"). Rakip kazanırsa çaldığı kendi ganimetine eklenir; sağ kalanlar döner. Olay `Simulation.EVENT_RIVAL_ATTACK` (`launched` / `arrived`; aynı anda düşerse seviye atlama önce). Komut `GameState.request_set_rival_attacks_enabled`; bildirimler ("X'nin ordusu köyüne yürüyor!", püskürtüldü / yağmaladı; `UiText.with_genitive`). Kayıt **v10** (`rival_attacks {enabled, armies, rng}`, yerlerde `next_attack_at`; v9'dan göçte açık, ilk deneme şimdiden first_after sonra). Arayüz: `RaidBanner` rakip ordusunu yürüyüş boyunca gösterir ("X'nin ordusu geliyor! · süre · birlikler · köydeki savunma"; eşkıya uyarısıyla birlikte iki satır), yan panelde "YAKLAŞAN ORDULAR" (geri sayım), haritada rakipten köye yürüyen beyliğin renginde sancak (`map_view._rival_markers`), rakip panelinde canlı "Saldırı" satırı (yolda / sıradaki deneme / seviye yetmiyor / kapalı), Ayarlar'da "Rakip saldırıları" (Açık/Kapalı).
- **Adım 3 tabi etme + haraç (uygulandı; Onur'un kararları: zaferde kendiliğinden, güç kuralıyla isyan, haraç 8 × seviye):** hak Konak'ın `vassal_levels_per_slot: 3` etkisinden (`Rivals.vassal_slots`, vaha haklarından ayrı). `Expeditions.arrive`: rakibe yağma zaferinde (savunanlar sıfır) `Rivals.subjugate` → raporda `vassal: "vassal" | "no_slot"`. Tabi beylik (`MapSite.vassal`, `rebellion_check_at`, `rebellion_warned`): seviyesi donar, büyüme/saldırı olayları atlanır, yoldaki ordusu geri çekilir, hedef olamaz (`Expeditions.FAIL_VASSAL`, varan sefer geri döner); haraç `Rivals.tribute_per_hour` (her kaynaktan `tribute_per_level_hour × seviye × hız`) `Economy.production_per_hour`'a eklenir. İsyan: `rivals.json › vassals` (her 72 oyun saatinde kontrol; `Rivals.player_power` (köy + seferler, donanım dahil) < `site_power` × `rebellion_power_ratio` ise `_resume` ile yeniden rakip + `REPORT_REBELLION`; 12 oyun saati önce o an zayıfsa `unrest`). Olay `Simulation.EVENT_VASSAL` (`unrest` / `rebelled`). `Rivals.release` + `GameState.request_release_vassal(x, y)`. Kayıt **v11**. Arayüz: rakip panelinde tabiiyet hakkı ("n / m hak"); tabi beylikte haraç, canlı isyan satırı ("Kontrol ~… sonra: ordunun gücü A, beyliğin B → isyan eder / sadık kalır", zayıfsa kırmızı), "Serbest bırak" düğmesi; haritada tabi beyliğin kulelerinde oyuncunun mavi bayrağı (`info.annexed` = tabi), etiket "Ad / Tabi · Sv N"; sağ panel Üretim'de "Haraç · N tabi beylik"; raporlarda tabi oldu / hak yok notu, savunma raporunda "SALDIRAN: <BEYLİK>", isyan raporu. **Rakip beylikler (Adım 1–3) tamamlandı.**

### 4.22 Birden çok köy (adım 1 uygulandı: çekirdek ayrımı)
- Tasarım `docs/TASARIM_COKLU_KOY.md` (Onur onayladı). Köye ait durum `VillageState` (`id, name, x, y, capital`, kaynaklar, alanlar, binalar, inşaat kuyruğu, birlikler, eğitim, vali + sıra, açlık); `GameStateData.villages` + **bağlam köyü** `village`: `village_name, resources, field_levels, building_levels, queue, troops, training_queue, governor, plan, starvation` bağlam köyüne yönlenen özelliklerdir. Bağlamı yalnızca `Simulation` ve komut katmanı (`GameState`) değiştirir (`s.use_village(v)` öncekini döndürür; `capital()`, `village_by_id()`, `in_capital()`). Birden çok köyü ilgilendiren kurallar `s.villages` üzerinde döner.
- `Simulation.advance`: köy olayları (inşaat, eğitim, vali) tüm köylerde, eski öncelik sırasıyla, o köyün bağlamında; olaylarda `village` (kimlik); biriktirme ve açlık köy başına; küresel olaylar başkent bağlamında; çağıranın bağlamı geri konur.
- Adım 2'ye kadar başkente bağlı: seferler (tüketim), kahraman (tüketim, üretim bonusu), ilhaklı vahaların bonusu, haraç (`Economy` `s.in_capital()` ile).
- Kayıt **v12**: köye ait alanlar `villages` listesinde (`village_name` → köyde `name`); `SaveCodec.VILLAGE_KEYS` eski → yeni ad; v11'den göçte tek başkent köy (0,0). Okumada her köy yeni köy varsayılanlarıyla kurulur, eski çözümleme blokları o köyün bağlamında çalışır (`_decode_villages`, `_decode_village`); yinelenen kimlik/kare atılır, tam olarak bir başkent olur, hiç köy yoksa başlangıç köyü. Onur'un kaydı kopyada uyarısız taşındı (tüm değerler korundu).
- Testler: eski sürüm göç testleri `TestCase.flatten_villages(d)` ile gerçek eski biçimi kurar (sürüm < 12); güncel kayıtta köy alanları `d["villages"][0]`. `tests/test_villages.gd`.
- **Adım 2 konumlu seferler (uygulandı):** `Expedition.from_village` (çıkış köyü; yol süresi `World.village_distance`, dönüş ve ganimet o köye, seferin tüketimi o köyden); `Expeditions.arrive` çıkış köyünün bağlamında (Takviye'de hedef köy) çalışır ve bağlamı geri koyar. **Takviye** (`Expedition.TYPE_REINFORCE`, hedef başka bir kendi köy, `FAIL_NOT_OWN_VILLAGE`): birlikler ve isteğe bağlı kahraman kalıcı taşınır (sonuç `reinforced`). Kahraman `s.hero_village`'da (`Hero.is_home` = bu köyde ve seferde değil; `belongs_here`: tüketim ve üretim bonusu o köye; diriltme bedeli ödenen köyde). Baskın hedefi `s.raid_target` (zamanlanırken nüfusla ağırlıklı, `Raids._pick_target`; `Raids.target`, `attackers` hedefin nüfusuyla; raporda `village`, `village_name`). Rakip ordusu **en yakın köye** (`Rivals.target_village`, `Expedition.target_id`; yürüyüş o köye). İlhaklı vaha ve tabi beylik **kazanan köye** bağlı (`MapSite.owner_village`, `World.owner_id`): bonus/haraç o köye, haklar o köyün Konak'ından (`annexed_count`/`vassal_count` bağlam köyü; `annexed_total`/`vassal_total` tümü). Görevler: bina/arazi koşulu herhangi bir köyde, birlikler tüm köylerden. Silahhane sınırı en iyi köyden. Çekirdek yardımcılar bir olayı belirli bir köyde çözerken bağlamı geçici değiştirip geri koyabilir. Kayıt **v13** (`from`, `hero.village`, `raid.target`, yerde `owner`, rakip ordusunda `target_id`; eksikler başkente bağlanır). Arayüz: sancaklar çıkış köyünden/hedef köye, uyarı şeridinde hedef köy (birden çok köy varsa), mesafeler etkin köyden, Takviye bildirimi. `tests/test_positional.gd`.
- **Adım 3 yeni köy — çekirdek (uygulandı; sayılar Onur onayladı):** Göçer (`units.json › gocer`, `settler: true`; Konak 8'de eğitilir (tempo 2. turu; önceden 10) — gereksinimdeki bina; her kaynaktan 1.500, 3 sa, hız 5, sav 20/20, tahıl 1; donanım yok). Köy hakkı (adım 3'te unvana taşındı, §4.24; önceden Konak etkisi `village_slots`) → `Villages.slots`; yoldaki göçler hakkı kullanır (`pending`). Göç seferi `Expedition.TYPE_SETTLE` (tek Göçer, kahramansız; `FAIL_SETTLER_ONLY`; kare boş olmalı: harita içi, engelli arazi değil, yer/macera/köy yok — `Villages.is_free_tile`, `FAIL_TILE_OCCUPIED`, `FAIL_NO_SLOT`); varışta kare hâlâ uygunsa `Villages.found` (yeni oyun gibi, "Yeni Köy N"; sonuç `founded`), değilse Göçer döner. Etkin köy `s.active_village` (kayıtta; açılışta bağlam). EventBus `villages_changed`, `active_village_changed`. Kayıt **v14**. `tests/test_settlers.gd`.
- **Adım 3 arayüz (uygulandı):** `GameState.request_switch_village(id)` / `request_cycle_village(±1)` etkin köyü değiştirir (`active_village`, bağlam) ve `state_loaded` yayınlar (tüm görünümler/paneller etkin köyle yeniden kurulur) + `active_village_changed`. Üst çubukta birden çok köy varsa köy adı yerine köy seçici ("Ad (x|y) ★" başkent), PageUp/PageDown. Harita karesi: boş ve uygun karede "Köy kur (Göçer gönder)" (köy hakkı n/m, yol süresi; Göçer yoksa/hak yoksa/kare doluysa nedeni), kendi başka köyünde "Bu köye geç" + `SendTroops.set_reinforce(true)` ("Takviye gönder"; Göçer yalnızca takviyeyle gönderilir), etkin köyde "Köye git". Harita `villages_changed` ile yenilenir. Uçtan uca denendi: Göçer gönder → köy kurulur → PageDown ile geç → eski köyde takviye kipi.
- **Adım 4 fetih (uygulandı; sayılar Onur onayladı, 2026-12-04):** Subaşı (`units.json › subasi`, `conqueror: true`; Konak 10 + Kışla 5 — Konak'ta eğitilir; her kaynaktan 1.800/1.600/1.400/1.800, 4 sa, hız 4, saldırı 40, sav 50/40, tahıl 4; donanım yok — `UnitDef.upgradable()`). Kurallar `rivals.json › conquest` → `RivalsDef` (`loyalty_max` 100, düşüş 20–30, `loyalty_regen_per_hour` 1 × hız, köy şablonu `village_field_ratio` 1 ve `village_buildings` {Konak, Sur, Depo, Ambar 1; Kışla 0,5} → seviye tavan(oran × S), sonra `level_loss` {Konak 1, Sur 1}, başlangıç seviyesinin altına inmez). Rakipte `MapSite.loyalty` (`Rivals._grow` toparlar; arayüz `Rivals.loyalty_at` ile canlı okur). **Yalnızca rakip beylikler fethedilir** (oyuncu köylerinde sadakat yok; çok oyunculuda eklenecek). `Expeditions.arrive`: orduda Subaşı olan yağma zaferinde (savunanlar sıfır) tabi etme yok, `Rivals.reduce_loyalty` (hayatta kalan Subaşı başına, `rival_rng` ile); 0'da köy hakkı varsa `Rivals.conquer` (yer kalkar, yoldaki ordusu dağılır, aynı karede `Villages.add_village`, ad = beyliğin adı, kaynak = kalan ganimet depoya sığdığı kadar, birlik yok; seferin Subaşı'ları harcanır, diğer sağ kalanlar döner; sonuç `conquered`), hak yoksa sadakat 1 (`no_slot`). Raporda `conquest {before, after, result, village}`. **Köy hakkı:** `Villages.used` = köyler + yoldaki göçler + `Rivals.pending_conquests` (Subaşı'lı saldırıların rakip hedefleri; aynı hedefe dalgalar tek hak); Subaşı'lı saldırı ancak hak varken gönderilir (`Villages.FAIL_NO_SLOT`). `Training.units_trained_at` artık yalnızca ilk gereksinim binasını sayar. Kayıt **v15** (rakipte `loyalty`; eksikse tam). Arayüz: rakip panelinde "Sadakat" (canlı) ve "Fetih: köy hakkı n/m", raporda fetih notu (`UiText.conquest_note`), bildirimler ("Zafer! X: sadakat A → B", "Fetih! X artık senin köyün"), Silahhane panelinde donanımsız birimler yok. `tests/test_conquest.gd`. **Birden çok köy + fetih (oyun planı adım 1) tamamlandı.**
- **Fetih köy hakkı istemez (Görkem'in kararı, 2026-12-10; yukarıdaki köy hakkı kuralının yerini alır):** hakkı
  Göçerle dolduran oyuncu fetih yapamıyor, bölgesiz de Sancakbeyi olamıyordu (kısır döngü; köy bırakma yok). Artık
  `Villages.used` = fetihle alınmamış köyler (başkent dahil) + yoldaki göçler; köy hakkı yalnızca Göçerle köy
  kurmayı sınırlar. `VillageState.conquered` (kayıtta `conquered`; `Rivals.conquer` ve `Pvp.conquer` işaretler;
  işaretten önceki kayıtlarda bölge merkezindeki başkent olmayan köy fethedilmiş sayılır — Göçer oraya köy kuramaz).
  Subaşı'lı saldırı hak denetimi yok (`Rivals.has_conquest_slot`, `pending_conquests` kaldırıldı), sadakat 0'da her
  zaman fetih (`no_slot` yalnızca eski raporlarda). Rakip panelinde "Fetih: … köy hakkı gerekmez"; Nasıl Oynanır
  güncellendi. Kayıt sürümü değişmedi (v38 yayınlanmadı). Testler `test_conquest.gd`, `test_pvp.gd`.

### 4.23 Bölgeler ve Zafer Puanı (oyun planı adım 2; uygulandı)
- **Kararlar (Onur, 2026-12-04):** bölge merkezleri rakip beylikler; her kare en yakın merkezin bölgesi; rakip sayısı **6** (`rivals.json › count`); bölgenin günlük ZP'si = beyliğin **başlangıç seviyesi** (1–3; uzaktaki güçlü beylik daha değerli); ZP merkezde birikir, fethedince birikmiş ZP de geçer; **tabi beylik kendi adına biriktirmeye devam eder** (oyuncuya ZP vermez); başkent ve Göçer köyleri ZP vermez; rakipler birbirinin bölgesini almaz; tur **30 oyun günü**, bitince ZP donar, en çok ZP kazanır, oyun serbest devam eder.
- Veri `data/victory.json` → `VictoryDef` (`round_days`, `vp_per_day_per_level`). Kod `core/Region` (id, merkez x/y, ad, `vp_per_day`, `vp`) + `core/Victory`: `ensure_regions` (bölgesi olmayan beyliğe bölge; eski kayıtta o anki seviye başlangıç aralığına sınırlanır), `region_at` (en yakın merkez), `region_with_center`, `holder` (merkezdeki oyuncu köyü / beylik / null), `player_vp`, `village_vp`, `player_vp_per_day`, `days_left`, `end_time`, `accumulate` (tur bitimini aşmaz), `standings`, `finish`, `player_won`. ZP bölgede durduğu için fetihte ayrıca devir kodu yok.
- Tur oyun günüyle sayılır (`s.round_elapsed_days`; hız değişse de doğru). Bitiş `Simulation.EVENT_ROUND_END` (`standings`); `s.round_over`, `s.round_result`. Birikim `Simulation._accumulate` içinde.
- `Rivals.generate(..., existing)` eksikleri tamamlayabilir; `Rivals.top_up` yalnızca kayıt göçünde (v16 öncesi 3 rakipli kayıtlara 3 rakip eklenir; fethedilenler geri gelmesin diye başka yerde çağrılmaz).
- Kayıt **v16** (`regions`, `round {elapsed_days, over, result}`); göçte eksik rakipler + bölgeler, tur şimdi başlar; merkezinde kimse olmayan bölge atılır.
- Testlerde `new_state()` bölgesiz ve **tur kapalı** (`round_over`) kurar; `with_rivals` bölgeleri de kurar; `tests/test_victory.gd`.
- Arayüz: üst çubukta "ZP N · X gün" düğmesi (`top_bar._refresh_vp`) → **Zafer Puanı sayfası** (`standings_page.gd`, `PAGE_TABS` içinde `standings`; sıralama: sıra, beylik, ZP, günde, bölge; tur bitince sonuç ve kendiliğinden açılır, EventBus `round_ended`). Haritada bölge sınırları (`map_view._rebuild_regions`: komşusu başka bölgede olan kare kenarına, merkezi tutanın renginde şerit; tek mesh, `visuals.json › map_tile.params.region_border_width/lift`). Kare panelinde "Bölge: X bölgesi · merkezi …" veya merkezde "Zafer Puanı N biriken · günde +M".

### 4.24 Unvanlar ve kilitler (oyun planı adım 3; uygulandı)
- **Kararlar (Onur, 2026-12-04):** Sipahi → Zaim → Alaybeyi → Sancakbeyi → Beylerbeyi ("Subaşı" fetih birimi olduğu için unvan değil); ölçüt **tüm köylerin toplam nüfusu**, son ikisinde ayrıca **tutulan bölge** sayısı; **kazanılan unvan düşmez**; köy hakkı unvandan (Konak'ın `village_slots` etkisi kaldırıldı); şimdilik kilitlenen yalnızca **Subaşı (Alaybeyi)**, binalar kilitlenmedi; eski kayıtta unvan o anki durumdan hesaplanır, fazla köy silinmez.
- Veri `data/titles.json` → `TitlesDef` (`titles[{id, name, min_population, min_regions, village_slots}]`, sıra = rütbe; ilk unvanın şartları 0, şartlar ve hak azalmaz). Değerler: 0 / 100 / 200 / 350 + 1 bölge / 600 + 3 bölge; köy hakkı 1 / 2 / 3 / 5 / 6 (Sancakbeyi 2026-12-06'da 4'ten 5'e: Göçer köyü kuran oyuncu da 3 bölge tutup Beylerbeyi olabilsin). Tek köyün en yüksek nüfusu 291 olduğundan Sancakbeyi birden çok köy ister.
- Kilit: binalarda ve birimlerde isteğe bağlı `requires_title` (`GameDb._check_title` doğrular). `Training.missing_title` (`is_unlocked` bunu da sayar), `Construction.missing_title` (`check_building_upgrade` → `FAIL_REQUIREMENTS`).
- Kod `core/Titles`: `total_population` (tüm köyler, bağlam geri konur), `regions_held`, `qualifies`, `earned_rank`, `update` (yalnızca yükselir; terfide yeni sıra, yoksa −1), `current`, `next`, `has`, `village_slots`, `title_name`. `Villages.slots` = `Titles.village_slots`. Terfi `Simulation.EVENT_TITLE` (`rank`; her olaydan sonra denetlenir).
- Kayıt **v17** (`title_rank`); okumada kayıttaki (sınırlanmış) ile hak edilenin büyüğü.
- Arayüz: üst çubuk düğmesi "Unvan · ZP N · X gün"; Zafer Puanı sayfasında "UNVANLAR" (sıradakine ilerleme: nüfus/bölge; tablo: unvan, şart, köy hakkı, açtıkları — veriden; alınanlar ✓ yeşil, şu anki vurgulu); kilit nedenlerinde unvan (`UiText.unit_lock_text`, bina gereksinim metni); terfi bildirimi ("Yeni unvan: X! Köy hakkın N oldu"), EventBus `title_changed`.
- Testler: `tests/test_titles.gd`; köy hakkı testleri `s.title_rank` ile kurar.

### 4.25 Sıralama ve rekabet (oyun planı adım 4; uygulandı)
- **Kararlar (Onur, 2026-12-04):** dört sıralama — ZP, nüfus, saldırı, savunma; oyuncu + haritadaki rakip beylikler (tabi olanlar dahil). Savaş puanı = Σ öldürülen × (saldırı + piyade savunması) / 10 (kahraman deneyimiyle aynı formül; `victory.json › battle_points_divisor`). Oyuncu eşkıya ve hayvanlarla savaştan da puan alır (yağmada öldürdüğünden saldırı, baskın/rakip saldırısında öldürdüğünden savunma); beylik yalnızca oyuncuyla savaşınca (oyuncuya saldırırken saldırı, saldırısını püskürtürken savunma). Beylik nüfusu = fethedilince dönüşeceği köy şablonunun nüfusu (`Rivals.template_population`; seviye 3 → 68, 10 → 225). Eski kayıtlarda puanlar 0.
- Kod: `Victory.battle_points`, `standings(db, s, sort_key)` (satırlarda `vp, vp_per_day, regions, population, attack, defense`), `sort_standings`, `player_rank`, `RANK_KEYS`; `finish(db, s)`. Puanlar `Expeditions.arrive` (oyuncu `s.attack_points`, rakip `site.defense_points`) ve `Raids.defend` (oyuncu `s.defense_points`, rakip `site.attack_points`) içinde birikir; raporda `points {attack|defense}`. `Rivals.template_levels` köy şablonunu verir (`conquer` da kullanır).
- Kayıt **v18** (`battle_points {attack, defense}`, yerlerde `attack_points/defense_points`).
- Arayüz: Zafer Puanı sayfasının adı **Sıralama** (`standings_page.gd`, 980 px): kategori düğmeleri (ZP / Nüfus / Saldırı / Savunma, tablo seçilene göre dizilir), "Yerin: ZP'de n., nüfusta n., …", tablo (sıra, beylik, ZP, günde, nüfus, saldırı, savunma, bölge); tur bitince kazanan yine ZP'ye göre. Raporlarda güç satırının sonunda "+N saldırı/savunma puanı". `tests/test_rankings.gd`.

### 4.26 Tempo ve denge turu (oyun planı adım 5; 1. tur uygulandı)
- **Hedef (Onur):** tur ×1'de ~1 ay (30 oyun günü; ×10'da ~3 gerçek gün); turun ilk yarısı köy kurmak, ikinci yarısı yayılma ve fetih.
- **1. tur kararları (Onur, 2026-12-05):** arazi üretimi ×2; Depo/Ambar seviye 9/10 kapasitesi 12.000 / 16.000; baskın aralıkları oyun saati (×25'te eskisiyle aynı); baskın büyümesi `max_raid_count` 10 ile sınırlı. Kod: `Raids.first_delay/interval`; zamanlayıcısı olmayan eski kayıtta ilk baskın kayıttaki hızla. Kayıt biçimi değişmedi.
- **Ölçüm aracı** `tools/tempo_sim.gd` (`godot --headless --path . -s res://tools/tempo_sim.gd -- [gün] [hız] [tohum]`): gerçek çekirdekle açgözlü yapay oyuncu (arazi: en düşük seviye, tahıl açığında tarla; köy: ağırlıklı en ucuz, Konak ×0,5, depolama öncelikli; görev ödülleri; Göçer açılınca köy kurar; ordu/yağma/vaha/macera yok, baskın ve rakip saldırısı kapalı → kötümser alt sınır). Kilometre taşlarını oyun günüyle yazar; sonuç hızdan ve haritadan bağımsız.
- **Ölçüm (1. turdan sonra, oyun günü):** Zaim 8,0 · başkent araziler 5'te 9,5 · Alaybeyi 18,5 · Konak 10 20,4 · 2. ve 3. köy ~20,7 · nüfus 350 24,1 · başkent araziler 10'da 27,5 · nüfus 600 35. Önceki sayılarla (Python kaba ölçüm): Zaim ~51, Konak 10 ~70, araziler 10 ~94.
- **2. tur kararları (Onur, 2026-12-05):** rakip seviye atlama `level_up_hours` 12 → 18; Göçer Konak 10 → 8 (Zaim'in 2. köy hakkı boşta kalmasın). Subaşı Konak 10 + Alaybeyi'de kaldı.
- **Ölçüm (2. turdan sonra):** Zaim 8,0 · 2. köy 16,0 · Alaybeyi 16,6 · 3. köy 16,8 · Konak 10 20,6 · nüfus 350 21,5 · başkent araziler 10'da 27,6 · nüfus 600 30,5. Rakipler: başlangıç 1–3 → gün 5'te 4–5, gün 10'da 5–6, gün 15–20'de 6, gün 25–30'da 7, gün 35'te 8.
- Sonra: ordu/fetih/ZP yarışını ölçmek için tempo aracına ordu kuran yapay oyuncu (bekliyor).

### 4.27 Bitmiş oyun hissi (oyun planı adım 6; uygulandı)
- **Kararlar (Onur, 2026-12-05):** açılış ekranı var; görevler oyunun sonuna kadar uzar (q11–q17); rehber kartı sağ panelin üstünde; Nasıl Oynanır sayfası; tur sonu penceresi; **test araçları Onur denemeyi bitirince kapatılacak** (`balance.test_tools: false`, arkadaşlara vermeden önce).
- **Görevler:** yeni koşul türleri `title` (unvan), `villages` (köy sayısı), `regions` (tutulan bölge). q11 Zaim 1.000 · q12 Konak 8 1.200 · q13 ikinci köy 1.500 · q14 Alaybeyi 1.500 · q15 Subaşı 2.000 · q16 ilk fetih (1 bölge) 3.000 · q17 Sancakbeyi 3.000 (her kaynaktan). `Quests.current` (ödülü alınmamış ilk görev), `Quests.number`. **Ara görevler (Görkem onayladı, 2026-12-06):** toplam 42 görev; q18–q42 mevcutların arasına yerleşir (dosyadaki sıra = rehber sırası; kimlikler kayıtta `quests_claimed`, değiştirilmez): Ambar, Sığınak, Vali, tüm Ormanlık/Kil Ocağı/Demir Madeni 2, 3 Gözcü, ilk macera, baskın püskürtme, Pazar, ilk takas, 10 Kılıç Ustası, Hamam, kahraman 5, Değirmen, Ahır, 5 Akıncı, Silahhane, donanım 1, tabi beylik, Depo 8, 2 vaha, 3 köy, 3 bölge, Beylerbeyi (ödüller 150 → 5.000). Yeni koşul türleri `governor` (herhangi bir köyde vali), `hero_level`, `research_level` (herhangi bir birliğin donanımı), `vassals` (`Quests.own_vassals`: kendi köylerine bağlı tabi beylik); yeni işaretler `raid_repelled` (`Raids.resolve`, eşkıya baskını kazanıldı), `traded` (`Market.trade`), `adventure_done` (`Adventures`, macera sonuçlandı). **Bina görevleri (Görkem'in kuralı, 2026-12-06):** her bina ilk kurulduğunda ve 3. seviyede görev ödülü verir (q43–q58 eksikleri tamamladı; toplam 58 görev; aşamalı sabit ödül: Sur 200, üretim binaları kurulum 700, seviye 3: Sığınak 250, Depo/Ambar 300, Kışla/Pazar 400, Hamam 700, Ahır/Silahhane 900, üretim binaları 1.000). Yeni bina eklenince bu iki görev de eklenmeli; `test_every_building_has_build_and_level3_quests` yakalar. Macera görevi (q25) yalnızca haritadaki macera karelerini sayar (vaha/oba saldırısı değil); rehberin "Göster"i haritada ilk macerayı seçer. **Görev kategorileri (Görkem'in isteği, 2026-12-06):** `quests.json › categories` (İnşaat, Ekonomi, Askerî, Kahraman, Yükseliş) ve her görevde `category` (`QuestDef.category`, `GameDb.quest_category_ids/names`; bina/vali → İnşaat, arazi/takas/vaha → Ekonomi, birlik/keşif/oba/baskın/donanım/tabi → Askerî, kahraman → Kahraman, unvan/köy/bölge → Yükseliş). **Kahraman görevleri (Görkem onayladı, 2026-12-06):** q59 Beyin adı (`hero_named`) 100, q60 İlk puan (`hero_points` 1) 200, q61 Beyle ganimet (işaret `hero_camp_won`: kahramanın katıldığı seferde oba yağmalandı) 400, q62 Maceracı (`adventures` 5: sağ dönülen macera, sayaç `PlayerState.counters["adventures"]`, kayıtta `counters`, eksikse 0; kayıt sürümü değişmedi) 600, q63 Usta bey (seviye 10) 1.500, q64 Efsanevi bey (seviye 15) 3.000. **Ekonomi görevleri (Görkem onayladı, 2026-12-06):** q65 tüm Tarlalar 2 (250), q66–q69 bir Ormanlık/Kil Ocağı/Demir Madeni/Tarla 5 (600; ilgili üretim binasının görevinden hemen önce), q70 Tüccar 10 takas (`trades`, sayaç `Market.COUNTER`) 800, q71 Toprak beyi (`fields_all` 5: bir köyün 18 arazisinin hepsi) 1.500, q72 Üçüncü vaha (3 ilhak) 2.500. **Görev zincirleri (Görkem'in isteği, 2026-12-06):** aynı binanın/birliğin/arazi türü+kipin/sayacın/unvanın görevleri zincirdir (`Quests.chain_key`, eşik `chain_threshold`); bir adım, zincirdeki daha düşük eşikli adımların hepsinin ödülü alınınca görünür (`Quests.is_available`; Görevler sayfası gizler, rehber ve rozet saymaz, `check_claim` → `FAIL_LOCKED`). Her binaya seviye 5 görevi eklendi (q73–q86; Sığınak/Depo/Ambar 500, Sur/Kışla/Pazar 700, Konak 800, Hamam 1.000, Ahır/Silahhane 1.200, üretim binaları 1.500): zincir kurulum → 3 → 5 (Depo'da → 8). Toplam 86 görev; `test_every_building_has_build_and_level3_quests` seviye 5'i de ister. **Genişletilmiş zincirler (Görkem onayladı, 2026-12-06):** q87–q148 (62 görev, hepsi listede Beylerbeyi'nden önce; rehber ana yolu önce gösterir, Görevler sayfasında açıldıkları an görünür): birlik sayıları (Mızrakçı 10/15/25/50/100, Gözcü 5/10/20, Kılıç 20/30/50/100, Akıncı 10/20/40/75, Subaşı 3; ödül = 0,6 × birliğin ortalama maliyeti × adet), sayaçlar (yeni koşul `counter` + `QuestDef.KNOWN_COUNTERS`; `camps_won` 3/10/25, `scouts` 5/15, `raids_repelled` 3/10; `Quests.count`), donanım 3/5/10, tabi 2/3, arazi türleri 8 ve 10, tüm araziler 8/10, takas 25/50, en yüksek seviyesi 10 olan binalara 8 ve 10 (ödül = 0,6 × o seviyenin ortalama maliyeti), kahraman 20, macera 10/25. İşaret görevleri sayaç zincirinin ilk adımıdır (`Quests.FLAG_COUNTERS`: ilk oba → 3 oba …). Zincirde ödül azalmaz (her adım en az öncekinin 1,25 katı; test eder). **Kahraman ve Yükseliş zincirleri (Görkem onayladı, 2026-12-06):** kahraman seviye 2/3/4 (150/250/400; ilk macera görevinin arkasında), puan dağıt 5/10/20, kahramanla oba yağma 5/15 (sayaç `hero_camps`; `hero_camp_won` işareti ilk adım), nüfus 50/150/250/400/500/800 (yeni koşul `population`: tüm köylerin toplamı), köy 4/5/6, bölge 2/4/5, Zafer Puanı 10/50/100 (yeni koşul `vp`). Toplam 171 görev. Görevler sayfasında sekmeler (Tümü + kategoriler, "alınan/toplam" ve alınabilir ödül sayısı ●); rehber kartında kategori adı. Rehber sırası değişmedi. Rehber kartının "Göster"i yeni türlerde ilgili binayı (etkiden: `governor_plan`, `unit_upgrades`, `trade_rate`, `defense`) veya Ordu sayfasını açar. Görevler sayfası kaydırılır ve "Rehberi göster/gizle" düğmesi var.
- **Araştırma sekmesi (Görkem'in isteği, 2026-12-11):** yeni kategori `arastirma` "Araştırma"; donanım görevleri
  (q36, q111–q113) ve İlk araştırma (q178) buraya taşındı; yeni görevler q193–q198 araştırma ağacı toplamı 3 / 6 / 10 /
  20 / 35 / 60 (800 → 5.500), q199–q203 ibadethane güçlendirmesi (yeni koşul `blessing_level`: bir köyde bir
  güçlendirme bu seviyede, ibadethanenin seviyesiyle sınırlı) 1 / 3 / 5 / 8 / 10 (700 → 4.000), q204–q207 güçlendirme
  toplamı (yeni koşul `blessing_total`, `Quests.blessing_total`: tüm köyler) 4 / 12 / 24 / 40 (900 → 6.000). Ödüller
  Claude'un önerisi (zincir kuralına uygun; Görkem değiştirebilir). Rehber "Göster"i ibadethaneyi seçer; vali ve zorluk
  aracı yeni koşulları bilir (`AutoBuild`, `tools/quest_difficulty.gd › _blessings`). Toplam 207 görev; Elçilik'in 5 görevi (q172–q176) 2026-12-12'de kalktı: 202.
- **Rehber en kolaydan en zora (Görkem'in isteği, 2026-12-07; önceki elle düzenlemenin yerini aldı):** sıra
  `tools/quest_difficulty.gd`'nin tahmini oyun gününe göre (görevi yeni oyundan karşılamak için en az kaynak:
  hedef + gereksinim zinciri, unvan nüfusu için en ucuz seviyeler, gerekirse yeni köyler, ordular (hedefi 2 kat güçle
  yenen en ucuz birlik), araştırma/takas bedelleri; tempo ölçümünün nüfus kilometre taşlarıyla güne çevrilir; süre
  kapıları: macera ~4,5 sa (ilki yürüyüş kadar), baskın aralığı, ZP günde 2; köy/bölge görevi hakkı veren unvandan
  önce bitemez). `tools/quest_order.gd` (`-- --sorted` gösterir, `-- --write` quests.json'ı dizer; metin aynen
  korunur) sıralar ve gereksinim/zincir kısıtlarını korur. `test_guide_is_sorted_by_difficulty` denetler: **yeni görev
  ekleyince `--write` çalıştır.** İlk görevler: Beyin adı, İlk puan, Vali, Saklı hazine, İlk macera, …; Bereketli
  tarlalar 19., Zaim 140., en sonda Zafer Puanı 100. Kimlikler değişmedi.
- **Rehber sırası denetimi (Görkem'in isteği, 2026-12-06):** rehber ödülü alınmamış ilk görevde takıldığı için sıra gelişmeye uygun olmalı. Düzeltilenler (kimlikler aynı, yalnızca sıra): İlk puan (q60) en başa, Bey 3–4 (q150–151) Tecrübeli bey'in önüne, Merkez Konak 5 (q79) Hamam ve üretim binalarından önce, Kışla 5 (q77) Ahır'dan önce, Tüccar (q70) Pazar 5'ten sonra, Elçilik 5 (q174) Elçilik 3'ün arkasına, Usta/Efsanevi bey (q63–64) kahraman zincirinin sonuna, Merkez Konak 10 (q128) Subaşı'dan önce, Üçüncü vaha (q72) Konak 10'un arkasına. `test_guide_order_respects_requirements` bina/birlik görevlerinin bina ve arazi gereksinimlerinin listede daha önce karşılandığını denetler (yeni görev eklerken sıraya dikkat).
- **Rehber kartı** (`guide_card.gd`, `hud.tscn › Right/GuideCard`): "REHBER · GÖREV n / N", başlık, açıklama; "Göster" koşula göre ekrana geçer ve seçer (arazi: o türün en düşük alanı; bina: binası; birlik: eğitim binası; unvan: Sıralama; diğerleri: harita); tamamlanınca "Ödülü al (+N her kaynak)"; × gizler (`GameState.request_set_guide_hidden`, EventBus `guide_changed`).
- **Açılış ekranı** (`title_screen.gd`, HUD'un son çocuğu, karartma rengi sahnede): kayıt özeti (köy, unvan, turun günü, ZP), "Devam et" (ilk açılışta "Başla"), "Kayıtlı oyunlar" (§4.10), "Nasıl oynanır", "Yeni oyun" (şu anki oyunu kayıtlı oyunlara kaldırır); açıkken klavye kısayolları dünyaya geçmez; oyun gerçek zamanlı olduğu için zaman akar.
- **Nasıl Oynanır** (`help_page.gd`, `PAGE_TABS` içinde `help`): kaynaklar ve araziler, köy ve binalar, ordu ve harita, rakip beylikler, köyler ve unvanlar, Zafer Puanı ve tur, kısayollar; sayılar veriden (rakip sayısı, tur günü, unvan adları, Göçer/Subaşı şartları). Açılış ekranından ve Ayarlar › Yardım'dan; ilk yeni oyunda bir kez kendiliğinden (`GameStateData.help_seen`, `GameState.request_mark_help_seen`).
- **Tur sonu penceresi** (`round_end_window.gd`, EventBus `round_ended` ile; artık Sıralama sayfası kendiliğinden açılmıyor): "Kazandın!" / "X kazandı", "N beylik arasında n. oldun · ZP", özet (unvan, köy, nüfus, bölge, saldırı/savunma puanı); "Sıralamaya bak", "Oynamaya devam et", onaylı "Yeni tur başlat".
  **Yeniden (Görkem'in isteği, 2026-12-11; valinin "Sen yokken" penceresi gibi):** solda kazanan medeniyetin amblemi
  (`UiText.winner_civ`), "Kazanan medeniyet: X" (`UiText.standings_row_civ`: oyuncu medeniyeti, rakipte "Roma (Roma
  şehri)", ittifakta üyelerin medeniyetleri), bölümler `UiText.round_summary_sections`: Sonuç (kazanan, yerin, ilk
  beş), Turun özeti (süre, hız, harita, bölge, oyuncu ve rakip sayıları, baskınların bittiği), Senin turun (unvan,
  köy, nüfus, bölge, puanlar, kahraman, tamamlanan görev). Sıralama satırlarında oyuncunun da `civ`'i (eski
  kayıtlarda oyuncunun kendisinden). **Tur bitince eşkıya baskınları ve rakip saldırıları sona erer**
  (`Victory.end_hostilities`: her oyuncunun baskınları ve rakip saldırıları kapanır, yoldaki ordular döner; Ayarlar'da
  iki düğme tur bitince kilitli). Test `test_victory.gd › test_round_end_stops_hostilities`.
- Kayıt **v19** (`guide {hidden, help_seen}`; v18'den göçte rehber görünür, yardım görülmüş sayılır).

### 4.28 Çok oyunculu (oyun planı adım 7; tasarım `docs/TASARIM_COK_OYUNCULU.md`)
- **Adım 1 durum ayrımı (uygulandı, 2026-12-05):** oyuncuya ait durum `PlayerState`'te (`scripts/core/player_state.gd`): köyler ve bağlam köyü, etkin köy, donanım/araştırma, kahraman (`hero_*`), maceralar, **kendi seferleri** (`moves`), raporlar, işaretler, eşkıya baskını zamanlayıcısı (`raid_*`), alınmış görevler, unvan, savaş puanları, rehber (`guide_hidden`, `help_seen`); ayrıca `id`, `name`. `GameStateData.players` + **bağlam oyuncu** `player`; bu alanlar (ve `villages`/`village`) bağlam oyuncusuna yönlenen vekillerdir → çekirdek ve arayüz kodu değişmedi (çoklu köydeki bağlam köyü yöntemi, §4.22). Dünyaya ait olanlar `GameStateData`'da doğrudan: harita tohumu, hız, `last`, yerler, bölgeler, tur, rakip orduları, `rival_attacks_enabled`, `next_id`.
- Bağlamı yalnızca `Simulation`, komut katmanı ve bir olayı belirli oyuncuda çözen çekirdek yardımcılar değiştirip geri koyar (`s.use_player(p)` öncekini döndürür; oyuncunun bağlam köyü kendi üzerinde saklanır). Yardımcılar: `GameStateData.add_player(db, s, x, y, now)` (yeni oyuncu varsayılanları, kimlik en büyük + 1), `player_by_id`, `all_villages`, `owner_of(v)`, `any_village_by_id`, `any_village_at` (kare doluluğu, bölge sahibi), `next_village_id` (**köy kimlikleri dünyada tekil**). `village_at` yalnızca bağlam oyuncusunun köyleri.
- `Simulation.advance`: köy olayları tüm oyuncuların tüm köylerinde (o oyuncu + köy bağlamında), oyuncu olayları (sefer varışı, baskın, araştırma, diriliş, macera) oyuncu bağlamında (köy: başkent), dünya olayları (rakip seviye/saldırı, tabiiyet, tur) dünyada; terfi her oyuncu için; olaylarda `player`. Biriktirme her oyuncunun her köyünde; kahraman iyileşmesi oyuncu başına. Çağıranın bağlam oyuncusu ve her oyuncunun bağlam köyü geri konur.
- Dünya kuralları tüm oyuncularla: `Villages.is_free_tile` (`any_village_at`), `Rivals.target_village` (tüm köylerin en yakını) ve `_arrive` hedef köyün oyuncusuna geçer (sonuçta `player`), `Rivals.vassal_tick` isyanı beyliğin sahibinin bağlamında çözer (`Rivals.owner_player`), `World.owner_id` köyü tüm oyuncularda arar, `Victory.holder` her oyuncunun köyü, `is_player_held` bağlam oyuncusu, `standings` her oyuncu için satır (`player_id`), `player_rank(rows, key, player_id)`, `is_own_row`, `player_won`.
- Kayıt **v20**: oyuncuya ait alanlar `players` listesinde (`SaveCodec.PLAYER_KEYS`); v19'dan göçte tek oyuncu (kimlik 1). Okuma: oyuncular önce (`_decode_player`: köy kimlikleri ve kareleri oyuncular arasında tekil), sonra yerler (`_decode_sites`), rakip orduları (`_decode_rival_attacks`), kimlik sayacı (`_fix_next_id`), bölgeler, her oyuncunun unvanı.
- Testler: `tests/test_players.gd` (iki oyunculu dünya); eski sürüm göç testleri `TestCase.flatten_players(d)` (sürüm < 20; `flatten_villages` de çağırır); güncel kayıtta oyuncu alanları `d["players"][0]`.
- **Adım 2 komut katmanı (uygulandı, 2026-12-05):** `scripts/core/commands.gd` (`Commands`, saf): `execute(db, s, player_id, command, args, now, allow_admin)` → `{"ok", "code", …komuta özel alanlar}`. Komutlar ve argüman türleri `Commands.SPECS` (26 komut: upgrade_field/building, cancel_construction, train, research, cancel_research, send, annex, release_vassal, trade, claim_quest, rename_village, hero_point, revive_hero, set_hero_defends, rename_hero, appoint/dismiss_governor, remove_plan_item, set_raids_enabled, switch_village, mark_reports_read, set_guide_hidden, mark_help_seen; yönetici `ADMIN`: set_speed, set_rival_attacks_enabled, fill_resources). Argümanlar doğrulanır (JSON'dan gelen tam değerli ondalıklar tam sayı sayılır); isteğe bağlı `village` (oyuncunun kendi köyü) komutu o köyde çalıştırır; oyuncu ve köy bağlamı sonra geri konur (`switch_village` hariç: kalıcı). Durum çağrıdan önce ilerletilmiş olmalı. İnşaat komutu başlayamazsa ve vali atandıysa sıraya ekler (`queued`, `item`, `target_level`; olmazsa `code`, `plan_code`, `slot`). `release_vassal` yalnızca beyliğin bağlı olduğu oyuncu.
- `GameState.request_*` artık `_command(name, args)` → `advance(now)` + `Commands.execute(..., data.player.id, ..., true)`; sinyaller ve Türkçe bildirimler `GameState`'te kaldı (`_construction_result`). `request_new_game` yerel oyuna özgü (komut değil). `tests/test_commands.gd`.
- **Adım 3 sunucu çekirdeği (uygulandı, 2026-12-05):** kullanım `docs/SUNUCU.md`. Sunucu `scenes/server.tscn` (`godot --headless --path . res://scenes/server.tscn -- --port 7777 --speed 2 --invite N --data <klasör>`), `scripts/server/`: `ServerMain` (TCPServer + WebSocketPeer, 0,25 sn'de bir tick, 10 sn'de bir `world.json`, saatlik yedek son 48, `accounts.json`), `ServerCore` (ağdan bağımsız, test edilebilir: `handle_message`, `tick`, `on_disconnect`; protokol `PROTOCOL` 1: hello → welcome + view, cmd → result + view, error + kapanış; ilk kayıt dünyayı kurar (`create_new`, hız `--speed`), sonrakiler `spawn_tile`; olayın `player`ı veya dünya olayı herkesi "kirletir"; en geç `VIEW_INTERVAL_SEC` 5 sn'de bir görüntü; aynı oyuncunun eski bağlantısı kapanır; ağdan yönetici komutu yok), `ServerAccounts` (davet kodları, ad 2–20, şifre ≥ 4, tuzlu SHA-256), `ViewBuilder` (oyuncuya özel görüntü: kendisi ilk ve tam; diğer oyuncular yalnızca ad + köylerin kimlik/ad/konum/başkent/seviyeleri), `ServerStorage` (güvenli JSON yazma, dünya okuma/yazma, yedek). Giriş kontrolü: protokol, kayıt sürümü ve **veri parmak izi** (`GameDb.fingerprint`, `load_from_dir`'de veri dosyalarının md5'i).
- İstemci: `scripts/net/net_client.gd` (`NetClient`, WebSocket, 16 MB tampon). `GameState.online`: `connect_online(url, ad, şifre, davet)`, `leave_online()` (yerel kayda döner); görüntü `SaveCodec.decode` ile durum olur (ilkinde `state_loaded`, sonrakilerde yalnızca değişen bölümlerin sinyalleri: köyler kaynaklar hariç, seferler, raporlar, kahraman, araştırma, görevler, baskın, unvan, rehber, harita imzası (tür/seviye/ilhak/tabi/sahip/ad), rakip orduları, diğer oyuncular, hız, tur sonu). Komutlar yerelde de uygulanır (anında tepki, yönetici yok) ve etkin köyle sunucuya gider; sunucu reddederse uyarı. Yerel tahmin sürer (`Simulation`), başka oyuncuların olayları gösterilmez (`_handle_event` olayın `player`ına bakar). `GameClock.offset` (sunucu − yerel saat), `SaveSystem` çevrimiçide yazmaz, `request_new_game` çevrimiçide kapalı. EventBus `net_status(state, detail)`. Açılış ekranında "Çevrimiçi oyna" formu (adres ve ad `user://client.cfg`'de; şifre saklanmaz), bağlantı koparsa ekran açılır, "Tek oyunculuya dön"; hata metinleri `UiText.net_error`. `balance.game_speed.options` artık ×2'yi içerir.
- Araçlar: `tools/net_smoke.gd` (çalışan sunucuya iki istemciyle uçtan uca ağ denemesi). Testler `tests/test_server.gd`.
- **Adım 4 oyuncular arası kurallar** — alt adımlar (Onur onayladı, 2026-12-05): 4a büyük harita + doğma halkası ✅ → 4b haritada diğer oyuncular ✅ → 4c oyuncu keşfi/yağması + başlangıç koruması ✅ → 4d sadakat + başkent dışı fetih ✅ → 4e uçtan uca deneme + belgeler ✅. **Adım 4 tamamlandı.** **Kararlar (Onur):** 25×25'te 28 oba, 16 vaha (aynı yoğunluk); fethedilen oyuncu köyünde inşaat/eğitim kuyrukları ve vali sırası iadesiz silinir, o köyden çıkmış seferler ve oradaki kahraman kaybedenin başkentine döner; başlangıç koruması yağma/fetih gönderince biter, keşif bozmaz ve korumalıya keşif gönderilebilir.
- **4a büyük harita (uygulandı):** dünya kipi `GameStateData.mode` (`MODE_SINGLE` / `MODE_MULTIPLAYER`, `is_multiplayer()`; kayıt **v21**, v20'den göçte tek oyunculu). Veri `world.json › multiplayer` (`radius` 12, `spawn_ring_radius` 9, `spawn_order` [0,3,1,4,2,5] = en fazla 6 oyuncu, `camps` 28, `oases` 16) ve `victory.json › multiplayer_region_vp` (bölge merkezinin (0,0)'a uzaklığı ≤ 4 → günde 3, ≤ 8 → 2, ötesi 1; `VictoryDef.mp_region_vp`). `World.radius/radius_for`, `in_bounds(db, s, x, y)` (artık durum alır), `spawn_slots` (halkada eşit açılı, ideale en yakın çayır karesi; tohumdan, kayıtta yok), `site_centers` (tek oyunculuda (0,0), çok oyunculuda doğma yerleri), `nearest_distance`, `spawn_tile` (spawn_order sırasıyla ilk boş yer; bir başkentin en yakın yeri dolu sayılır; karesi doluysa yanındaki boş kare; yer yoksa `World.NO_TILE`). Obalar/vahalar (`generate_sites(..., mode)`) ve beylikler (`Rivals.generate(db, s, …)`) en az uzaklık ve seviyeyi en yakın doğma yerinden alır; tek oyunculu harita prototiple birebir kaldı. `GameStateData.create_new(db, now, seed, mode)`: çok oyunculuda ilk oyuncu ilk doğma yerinde. Sunucu ilk kayıtta çok oyunculu dünya kurar; dolu dünyada kayıt `ServerCore.FAIL_WORLD_FULL` (`UiText.net_error`). Adım 3'te kurulmuş sunucu dünyaları tek oyunculu kipte (15×15) kalır; yeni deneme için sunucunun `world.json`'ı silinmeli. Kare doluluğu tüm oyuncuların maceralarını sayar (`Adventures.any_at`). Harita görünümü yarıçapı dünyadan alır, kip değişince zemini yeniden kurar, durum yüklenince kamerayı etkin köye ortalar. `tests/test_mp_world.gd`.
- **4b haritada diğer oyuncular (uygulandı):** başka oyuncunun köyü harita karesinde `site_kind "player"` (köy modeli, bayrak o oyuncunun renginde; etiket "Köy / Oyuncu"). Renkler görsel: `visuals.json › map_tile.params.player_colors` (oyuncu kimliğine göre sırayla; kendi köylerin hep `home_color`), `scripts/ui/player_colors.gd` (`PlayerColors.of`, `display_name`: adsızsa başkentin adı). Bölge sınırı merkezi tutan oyuncunun renginde. Seçim panelinde `_fill_other_village`: oyuncu, nüfus (`Economy.village_population`, bağlamsız), köy sayısı; işlem yok (4c). Çevrimiçide diğer oyuncular değişince `villages_changed` haritayı yeniler.
- **4c oyuncu keşfi/yağması + başlangıç koruması (uygulandı):** `core/Pvp`. Hedef `Pvp.target_village` (başka oyuncunun köyü); `Expeditions.check_send` ortak birlik denetimi `_check_troops` + `Pvp.check_target` (korumalıya yağma `Pvp.FAIL_PROTECTED`, keşif serbest); `send` sonrası `Pvp.on_sent` (korumalı oyuncu başka oyuncuya yağma gönderirse koruma biter). Varış `Pvp.arrive` (saldıranın bağlamı): keşif savunanın bağlamında okunur (köydeki birlikler, Sığınak'ın üstündeki kaynaklar `stash`, `hidden`, savunma binaları `buildings`, `hero_defends`; savunana rapor yok; `flags.scouted`); yağma `Raids.defend(..., attacker)` ile savunanın bağlamında (saldıranın donanımı `factors`, kahraman `multiplier`/`hero_attack`; dönüşte `fight`), saldırana Hamam iyileşmesi, kahraman deneyimi, saldırı puanı; iki rapor (`site_kind "player"`, saldırana `site_name` "Köy · Oyuncu", savunana `site_name` saldıranın adı + `village_name`); sonuç `{"kind": "defended", "player": savunan}` (Simulation olayın oyuncusunu sonuçtan alır). `Expeditions.send_back` artık açık. İstemci kopyası `GameStateData.remote` (kayda yazılmaz; `_apply_view` kurar): oyuncuya varış yerelde çözülmez, sonucu görüntü getirir; `GameState._notify_new_player_reports` görüntüdeki yeni oyuncu raporlarını bildirir (iki taraf). Koruma `PlayerState.protected_until` (`world.json › multiplayer.protection_days` 3 oyun günü, katılınca; tek oyunculuda yok), görüntüde herkese açık; `Rivals.target_village(s, site, t)` korumalı oyuncuları atlar (herkes korumadaysa saldırı yok). Kayıt **v22**. Arayüz: başka oyuncunun köyünde koruma süresi, son keşif (`_fill_player_intel`), `SendTroops`; kendi köyünde koruma süresi; korumayı bitiren saldırıda uyarı (`EventBus.protection_changed`). `tests/test_pvp.gd`.
- **4d oyuncu köyü fethi (uygulandı):** sadakat `VillageState.loyalty` + `loyalty_time` (kurallar beyliklerle aynı: `rivals.json › conquest`; `Pvp.loyalty_at` tembel toparlanma). `Pvp.check_target`: Subaşı'lı saldırı başkente gönderilemez (`Pvp.FAIL_CAPITAL`), boş köy hakkı ister (`Rivals.pending_conquests` artık oyuncu köylerini de sayar). `Pvp.arrive`: Subaşı'lı yağma zaferinde `_reduce_loyalty` (her sağ Subaşı `Rivals.roll_loyalty_drop`); 0'da hak varsa `Pvp.conquer`: köy saldırana geçer (kimlik aynı; ilhaklı vaha ve tabi beylik köyle gider), birlikler/inşaat ve eğitim kuyrukları/vali sırası iadesiz silinir, `Rivals.apply_level_loss` (Konak, Sur 1), sadakat tam; kaybedenin o köyden çıkmış seferleri, kahramanı, baskın hedefi ve etkin köyü başkentine; Subaşılar dönmez. Hak yoksa sadakat 1 (`no_slot`). İki raporda `conquest {before, after, result, village}` (`UiText.conquest_note` savunma raporunda da); sonuçlar `conquered` (saldıran) ve `village_lost` (kaybeden). Kayıt **v23**. Arayüz: başka oyuncunun köyünde "Başkent fethedilemez" veya son saldırıdaki sadakat; kendi köyünde düşük sadakat; bildirimler görüntüden (`_notify_player_report`, köy sayısı değişse de).
- **4e uçtan uca deneme (uygulandı):** `tools/net_pvp_smoke.gd` (`prepare <klasör>`: ×100 hızlı iki oyunculu deneme dünyası + hesaplar; `run <url>`: gerçek sunucuda iki istemciyle keşif → Subaşı'lı yağma → fetih; iki tarafın raporu ve köy sayıları denetlenir) geçti; `tools/net_smoke.gd` yeni çok oyunculu dünyayla geçti. Nasıl Oynanır'a "ÇOK OYUNCULU" bölümü (sayılar veriden). `docs/SUNUCU.md` §4–§6. Yaklaşan saldırı uyarısı sonradan eklendi (aşağıda).
- **Adım 5 yayına alma (başladı, 2026-12-05; Onur yokken "izin isteme" dedi):** oyunun kendisi sunucudur: `main.gd` kullanıcı argümanlarında `--server` görürse (`Main.SERVER_FLAG`) kayda dokunmadan `scenes/server.tscn`'e geçer (`<oyun> --headless -- --server …`). Dışa aktarma ön ayarı `export_presets.cfg` › "Windows Desktop" (include `data/*.json`; exclude tests, tools, docs, reference, CLAUDE.md; konsol sarmalayıcısı; çıktı `build/windows/`). Şablonlar Onur'un onayıyla indirildi ve kuruldu (4.7.2, resmi sürüm, SHA-512 doğrulandı); `--export-release "Windows Desktop"` ile `build/windows/` (exe + konsol sürümü `debug/export_console_wrapper=2` + pck) üretildi: exe sunucu kipinde net_pvp_smoke'u geçti, istemci olarak açılış ekranına kadar açıldı. Dağıtım zip'i `build/SinirBeylikleri_v<sürüm>.zip` (`tools/paketle.py <sürüm>`; `dist/` klasörüyle; `build/` git'te değil). Sunucu yönetimi: `--players` (liste), `--reset-password AD --new-password ŞİFRE` (`ServerAccounts.set_password`). Çevrimiçide Ayarlar'da hız ve rakip saldırıları kapalı, test araçları gizli. Kılavuz `docs/SUNUCU.md` (yapılacaklar listesi, dışa aktarma, exe'den sunucu, Tailscale adım adım, yedekten dönme, sıfırlama). Kalan (Onur): `test_tools: false` → yeniden dışa aktar → Tailscale ile arkadaşlarla deneme.
- **Yaklaşan oyuncu saldırısı uyarısı (Onur onayladı, 2026-12-05):** `Pvp.incoming(s)` bağlam oyuncusunun köylerine yürüyen başka oyuncuların **yağma** seferleri (keşif, birlikler ve kahraman gizli; `{id, attacker, player_id, from_x/y, x/y, village_name, start_time, end_time}`); sunucu `ViewBuilder.build` görüntüye `incoming` ekler (dünya kaydına yazılmaz), istemci `GameStateData.incoming_view`'a okur (`s.remote` iken `Pvp.incoming` onu döndürür). Sunucu başarılı `send` komutundan sonra herkesin görüntüsünü yollar (savunan hemen görür). Arayüz: `RaidBanner` satırı ("Ali'nin ordusu X köyüne geliyor! · süre · Köydeki savunma"), yan panel "YAKLAŞAN ORDULAR", haritada saldıranın renginde sancak (`map_view._incoming_markers`), yeni saldırıda bildirim (`GameState._notify_new_incoming`, sinyal `raid_changed`). Ayrıca `Rivals.armies_against(s)`: şerit ve yan panel yalnızca kendi köylerine yürüyen beylik ordularını gösterir (önceden çok oyunculuda başkalarına yürüyenler de "köyüne geliyor" görünüyordu); haritada beylik ordusu gerçek hedef köye yürür.
- **Dağıtım klasörü `dist/` (2026-12-05):** zip'e giren oyuncu dosyaları: `OKUBENI.txt` (ayrıntılı kılavuz; arkadaşlar Görkem yokken kendi sunucularını açabilsin), `Sunucu_Baslat.bat`, `Sunucu_Sifre_Sifirla.bat` (CRLF, `.gitattributes`); paketleme `python tools/paketle.py <sürüm>` → `build/SinirBeylikleri_v<sürüm>.zip` (Görkem'in isteği, v0.2.0'dan sonra; önceki sürümlerde `SinirBeylikleri-windows.zip`); dışa aktarmadan hariç. Bu turda düzeltilenler: istemci adresi tamamlar (`TitleScreen.normalize_url`: "100.1.2.3" → "ws://100.1.2.3:7777"); sunucu yeni hesap açılınca hemen kaydeder (önceden 10 sn'lik otomatik kayda kadar kapanırsa hesap ve ilk dünya kayboluyordu); `GameStateData.create_new(..., p_speed)`: sunucu dünyayı kendi hızıyla kurar (önceden ilk oyuncunun koruması, zamanlayıcıları ve beylik büyümesi varsayılan ×25 hızla hesaplanıyordu). Bat dosyaları zip'ten çıkarılmış exe ile denendi (davet, iki istemci, şifre sıfırlama).
- **İstatistikler sekmesi (Görkem'in isteği, 2026-12-05):** Sıralama sayfası (`standings_page.gd`, `PAGE_ID "standings"`) artık 7. sekme "İstatistikler" (`tab_strip.TABS`, kısayol `tab_7`; üst çubuk düğmesi ve tur sonu da açar). Alt sekmeler: Oyuncular (ZP/nüfus/saldırı/savunma sıralaması + unvan, köy sayısı, bölge), Köyler (tüm oyuncu köyleri ve beylik merkezleri, nüfusa göre ilk 40), Kahramanlar (portre, ad, oyuncu, seviye `Hero.level_for_xp`, deneyim), Unvanlar (tablo + oyuncuların unvanları), Genel (dünya özeti). Açıkken en sık 1 sn'de bir yenilenir; içerik kaydırılır. Sunucu görüntüsünde başka oyuncuların `title_rank` ve kahraman adı/deneyimi artık herkese açık (`ViewBuilder.public_player`).
- Test çalıştırıcı (`tests/run_tests.gd`) artık yüklenemeyen test dosyasını ve çalışırken hata yazan testi (`Logger` ile sayılır) başarısız sayar; önceden ikisi de sessizce geçiyordu.

### 4.29 Ses (uygulandı, 2026-12-06)
- **Kararlar (Görkem):** hazır **CC0** sesler (OpenGameArt, Kenney); ilk aşamada arayüz sesleri, oyun olayları, arka plan müziği ve ortam sesleri. Kaynaklar ve lisanslar `assets/audio/KAYNAKLAR.md` (her dosya; lisans sayfada doğrulandı). Dosyalar `assets/audio/{music,ambience,sfx}/`; WAV'lar Godot'nun QOA sıkıştırmasıyla içe aktarılır; müzik ve ortam sesleri `.import`'ta döngülü (`loop=true`, WAV'da `edit/loop_mode=2`).
- Veri `data/audio.json` → `AudioDef` (`GameDb.audio`): `volumes` (varsayılan seviyeler 0–1: master, music, effects, ambience), `music` (görünüm → çalma listesi, `fade_sec`), `ambience` (görünüm → dosya + `volume_db`), `sounds` (kimlik → `files` (biri rastgele) + `volume_db`). Kimlikler `AudioDef.SOUND_IDS` (kod bunları çalar; eksik veya bilinmeyen kimlik ve bulunamayan dosya hata). Yollar `ResourceLoader.exists` ile doğrulanır (dışa aktarılmış oyunda ham dosya değil içe aktarılmış kaynak bulunur).
- `Sound` autoload (`scripts/autoload/sound.gd`): sunucu ve headless'ta kapalı (`enabled`). Ses yolları `Music`, `Effects`, `Ambience` (çalışırken kurulur). Olay sesleri `EventBus.sound_requested(id)` ile (GameState'teki bildirimlerin yanında: inşaat başladı/bitti, eğitim, sefer, keşif, zafer/yenilgi, fetih, ilhak, takas, ödül, unvan, kahraman seviyesi/ölümü, yaklaşan ordu davulu, tur sonu), baskın uyarısı başlarken borazan (`RaidBanner`), rehberdeki görev tamamlanınca çan (`GuideCard`), her `error` bildiriminde hata sesi, dünyada seçimde `select`, sayfa açılış/kapanış. Her `BaseButton` tıklaması kendiliğinden `click` çalar (`node_added`; istemeyen düğmeye `no_click_sound` meta). Aynı ses 0,08 sn'den sık çalmaz; 8 efekt sesi aynı anda. Müzik görünüme göre (Araziler/Köy/Harita; sayfalar müziği değiştirmez), iki çalar arasında yumuşak geçiş, her girişte listedeki sıradaki parça; ortam sesi görünüme göre.
- Oyuncunun ayarları kayıttan ayrı: `user://settings.cfg [audio]` (dört seviye + `muted`). Ayarlar sayfasında "Ses": dört kaydırıcı, "Sesi kapat", "Sesleri dinle" (her olay sesini tek tek çalar; adlar `UiText.sound_name`).
- Boyut: oyun paketi 1 MB → 28,8 MB (en büyükleri `music/exploration.mp3` 9,4 MB ve `ambience/wind.ogg` 8,2 MB). Seçimler dinlenmeden dosya adı/süreye göre yapıldı; beğenilmeyen ses `data/audio.json`'dan değiştirilir. `tests/test_game_db.gd › test_audio_data_is_validated`.

### 4.30 Elçilik ve ittifaklar (Görkem'in isteği, 2026-12-06; tasarım `docs/TASARIM_ITTIFAK.md`)
- **Değişti (Görkem'in kararı, 2026-12-12; §4.45):** Elçilik binası ve ittifak kurma/davet/ayrılma/çıkarma kaldırıldı;
  ittifakların yerini kurulumda seçilen **sabit takımlar** aldı. Destek birlikleri, saldırı yasağı, rapor kopyası ve
  takımın birlikte kazanması aynen duruyor (kod adları hâlâ `Alliance`/`Alliances`). Aşağıdaki adımlar tarihçedir.
- **Adım 1 Elçilik binası (uygulandı):** `buildings.json › elcilik` (§5.4), arsa `[11, -9]` + yol `[5,-10] → [11,-9]`, model `elcilik_model` (`BuildingModel`, aşama 1 konuk evi + iki sancak, 2 iki katlı elçilik + avlu duvarı + üç sancak, 3 kubbeli elçilik + kemerli revak + yan kanat + sancak sırası + çeşme; sancak renkleri `BANNER_COLORS`), visuals 0/4/8. **Tabiiyet hakkı Konak'tan Elçilik'e taşındı** (`vassal_levels_per_slot` artık Elçilik'te; eski kayıtta fazla tabi beylik silinmez, yalnızca yenisi alınamaz). Yeni etki `alliance: {join_level, found_level}` (en fazla bir binada; `BuildingDef`, `UiText.building_effects`). "Hak yok" metinleri veriden (`UiText.vassal_slot_hint`). Görevler q172 kurulum 400, q173 seviye 3 500 (Tabi beylik görevinden önce), q174 seviye 5 700, q175 seviye 8 1.350, q176 seviye 10 3.050 (toplam 176). Genel Bakış'ta Altyapı grubunda. Kayıt sürümü değişmedi.
- **Adım 2 ittifak çekirdeği + arayüz (uygulandı):** veri `data/alliances.json` → `AlliancesDef` (`max_members` 3, `leave_cooldown_days` 1 oyun günü, `name_max_length` 24, `tag_max_length` 4, `max_invites` 5). Dünyada `GameStateData.alliances: Array[Alliance]` (`id` (`take_id`), `name, tag, founder, members` (katılma sırasıyla; **üyeliğin tek kaynağı**), `invites`, `created`); oyuncuda `alliance_cooldown_until`. `core/Alliances` (saf; `actor` = komutu veren oyuncu): `of, by_id, are_allied, invitations_for, building` (alliance etkili bina), `join_level/found_level, embassy_level` (oyuncunun köylerindeki en yüksek), `check_free` (çok oyunculu, ittifaksız, bekleme bitmiş, Elçilik yeterli), `check_found/found` (ad/kısaltma boş değil, uzunluk, büyük/küçük harf duyarsız tekil), `invite/cancel_invite` (kurucu), `check_accept/accept` (davet, yer; tüm davetleri silinir; **yeni müttefikler arasındaki yoldaki keşif/yağma seferleri bulundukları yerden döner**: `Expeditions.turn_back`), `decline`, `kick` (kurucu), `leave` (kurucu ayrılırsa en eski üye kurucu; son üye ayrılınca dağılır; bekleme süresi). Saldırı yasağı: `Pvp.check_target` → `Pvp.FAIL_ALLIED` (keşif dahil); yoldayken müttefik olunduysa varışta savaşmadan döner (`Expeditions._arrive`, `bounced`). Komutlar `found_alliance, invite_to_alliance, cancel_alliance_invite, accept_alliance, decline_alliance, kick_from_alliance, leave_alliance`; `Commands.AFFECTS_OTHERS` (sunucu bunlardan ve `send`'den sonra herkese görüntü yollar). `ViewBuilder`: ittifaklar herkese açık, bekleyen davetleri yalnızca davet edilen ve üyeler görür; başka oyuncunun bekleme süresi görüntüde. Kayıt **v24** (`alliances`; tek oyunculu dünyada okunmaz; geçersiz üye/kurucu/davet düzeltilir). İstemci: `GameState.request_*` (yukarıdaki komutlar), EventBus `alliances_changed`, görüntüde değişince bildirim (yeni davet, çıkarıldın, yeni üye; `_notify_alliance_changes`). Arayüz: Elçilik seçilince `AllianceBox` (`scripts/ui/widgets/alliance_box.gd`: ittifak yokken davetler Katıl/Reddet + kurma formu; üyeyken üyeler ★ kurucu, kurucuya Çıkar, davet seçici, bekleyen davetler Geri al, iki tıklamalı "İttifaktan ayrıl"; tek oyunculuda bilgi), hata metinleri `UiText.alliance_failure`, kısaltma `UiText.alliance_tag`; harita: müttefik köyleri `visuals.json › map_tile.params.ally_color` (yeşil; `PlayerColors.of`, bölge sınırı ve sancaklar da), etikette "[KAY]"; başka oyuncu köyü panelinde "İttifak" ve müttefikse "İlişki: Müttefikin" (sefer gönderme yok). `player_colors`'taki yeşil turuncuyla değişti. Nasıl Oynanır'da "İTTİFAKLAR". Testler `tests/test_alliances.gd`, `test_server.gd › test_alliance_commands_reach_everyone`; `tools/net_pvp_smoke.gd` gerçek sunucuda geçti.
- **Adım 3 destek birlikleri (uygulandı):** sefer türü `Expedition.TYPE_SUPPORT` (hedef müttefikin köyü; kahraman, Göçer ve Subaşı gönderilemez: `Support.is_supportable`; kodlar `Support.FAIL_NOT_ALLY / FAIL_UNIT`). Varışta hâlâ müttefikse birlikler ev sahibi köyün `VillageState.support: Array[SupportGroup]` listesine girer (`owner` oyuncu, `from_village` çıkış köyü, `troops`; aynı sahip+köy birleşir), değilse döner (`bounced`). `core/Support`: `check_send, arrive, add, find, abroad(s, owner, from)` (oyuncunun başka köylerdeki destekleri), `send_home` (dönüş seferi sahibinin listesine, yol süresi ev sahibinden çıkış köyüne), `recall` (bağlam: sahibinin çıkış köyü; komut `recall_support {host_village}`), `send_back` (bağlam: ev sahibi köy; komut `send_back_support {from_village}`), `separate` (ittifaktan ayrılınca/çıkarılınca iki yöndeki destekler; `Alliances._remove_member`), `send_all_home` (köy fethedilince; `Pvp.conquer` ayrıca o köyden çıkmış destekleri kaybedenin başkentine bağlar), `defender_factors` (donanım çarpanı adet ağırlıklı ortalama; destekte sahibinin donanımı), `part_losses` (Combat.fight kuralıyla bölüm kaybı), `share_report`. **Savunma** `Raids.defend`: köydekiler + destekler birlikte savaşır; kayıplar bölüm bölüm; Hamam ev sahibinin; savunma puanı birlik sayısı payına göre sahiplere; hepsi düşen grup listeden çıkar; raporda `support: [{owner, owner_name, from_village, troops, losses, healed, points}]`; çağıranlar (`Raids.resolve`, `Rivals._arrive`, `Pvp.arrive`) rapor bitince `Support.share_report` ile destek sahiplerine kopya yazar (`support_copy`, `host_name`, kendi puanı). **Tüketim** `Economy.army_upkeep`: destekler çıkış köyünden; açlıkta köyde birlik yoksa o köyün desteklerinden biri terk eder (`_desert_from_support`). Kayıt **v25** (köyde `support`; okumada `_fix_support`: geçersiz sahip/birim atılır, çıkış köyü yoksa sahibinin başkenti, müttefik olmayanın desteği anında çıkış köyüne konur). Görüntü: başka oyuncunun köyünde yalnızca bakan oyuncunun destekleri (`ViewBuilder._with_own_support`; istemci tüketimi ve geri çağırmayı bilir). Sunucu bir olaydan sonra olayın oyuncusunun müttefiklerine de görüntü yollar. İstemci: `GameState._command` verilen `village`'ı korur; `request_recall_support(host, from)`, `request_send_back_support(host, from)`; "Destek birlikleri X köyüne ulaştı", görüntüdeki destek raporu kopyası bildirimi (`_notify_support_report`). Arayüz: müttefik köy panelinde `SendTroops.set_support(true)` ("Destek gönder") ve "Desteğin" satırı; sağ panel "DESTEK BİRLİKLERİ" (Geri yolla) ve "MÜTTEFİKLERDEKİ BİRLİKLERİM" (Geri çağır), köyde birlik yokken de ordu tüketimi; yoldaki seferlerde hedef köyün adı; raporda her destek için yeşil "Destek" tarafı, kopyada başlık "…: desteğin, X köyünde", savunan ev sahibi, puan bakanın destek satırında. Testler `tests/test_support.gd`, `test_server.gd › test_support_reaches_host_view`.
- **Adım 4 ZP takımları + İttifaklar sekmesi + ittifak raporları (uygulandı):** `Victory.team_standings(db, s, sort_key, rows)`: her ittifak tek satır (`kind` `HOLDER_ALLIANCE`, `alliance_id`, ad "Ad [KISA]", `members`, ZP/günlük ZP/bölge/nüfus/saldırı/savunma toplamları), ittifaksız oyuncular ve beylikler kendi satırlarıyla; `is_own_team`, `team_rank`, `winner_row` (takım sonucu varsa ondan, yoksa bireysel). `finish` bireysel `round_result`'a ek olarak `s.round_teams` saklar (kayıtta `round.teams`; eski kayıtlarda yok, kayıt sürümü değişmedi); **`player_won` takım sonucuna bakar: kazanan ittifakın tüm üyeleri kazanır.** `sort_standings` eşitlikte oyuncu/ittifak beylikten önde. Müttefik raporları: `Alliances.share_report` (Pvp.arrive'da, `Support.share_report`'tan sonra) oyuncu saldırısına karşı savunma raporunun kopyasını diğer üyelere yazar (`ally_copy`, `host_name`, puansız; destek kopyası alan ikinci kez almaz); başlık "…: müttefikin X, Y köyü", savunan taraf ev sahibinin adıyla; istemci bildirimi `_notify_ally_report`. Arayüz: İstatistikler'de **İttifaklar** alt sekmesi (`_fill_alliances`: sıralama düğmeleri ortak `_sort_buttons`, "İttifakının yeri", tablo: takım, üyeler, nüfus, ZP, günde, saldırı, savunma, bölge; tek oyunculuda bilgi), Oyuncular tablosunda ad yanında "[KAY]", tur sonu durumu ve penceresi "Kazandınız! (Ad [KISA])" / "İttifakın …, N takım arasında n. oldu · ittifak X ZP, sen Y ZP", tur sonu bildirimi kazanan takımla. Nasıl Oynanır › İTTİFAKLAR güncellendi. Testler `tests/test_alliance_victory.gd`.
- **Adım 5 uçtan uca deneme + belgeler (uygulandı):** `tools/net_alliance_smoke.gd` (`prepare <klasör>`: ×100 hızlı üç oyunculu dünya, Ali'nin "Komşu" ve Veli'nin "Karakol" köyleri Onur'un yanında; `run <url>`: ittifak kur → davet → kabul → müttefike keşif `allied` ile reddedilir → destek → Veli'nin saldırısı destekle püskürtülür, Onur'a destek kopyası → geri çağırma, birlikler eve döner) gerçek sunucuda geçti; `net_pvp_smoke` de geçiyor. `docs/SUNUCU.md` §5–§7, `dist/OKUBENI.txt` (çok oyunculu bölümüne ittifak ve destek). **Elçilik ve ittifaklar (adım 1–5) tamamlandı.** Sonraki sürümde herkes ve sunucu yeni sürüme geçmeli (kayıt v25, veri değişti).

### 4.31 Kasaba: bitişik köyler (Görkem'in isteği, 2026-12-06; uygulandı)
- **Kararlar (Görkem):** aynı oyuncunun **8 yönde** bitişik karelerdeki köyleri tek kasabadır (zincirleme; müttefikler birleşmez, onlar için destek var). Kasabadaki bir köye saldırılınca (eşkıya, beylik, oyuncu) **tüm kasabanın askerleri** ve oradaki müttefik destekleri birlikte savunur; ganimet yalnızca saldırılan köyden. **En yüksek Sur herkesi korur** (yan köyde Sur gerekmez; otomatik vali kasabada daha yüksek Sur varsa Sur kurmaz). Görüntü: **haritada tek surlu kasaba**; köy ekranı her köy için ayrı.
- Kod `core/Towns`: `members` (BFS, |dx|,|dy| ≤ 1), `others`, `neighbor_directions`, `defense_levels` (kasabadaki savunma binalarının en yüksek seviyeleri), `wall_from_elsewhere`, `wall_village`. `Raids.village_defense` kasabanın seviyelerini kullanır; `Raids.defend` diğer köylerin askerlerini ve tüm kasabadaki destekleri katar (kayıplar bölüm bölüm `Support.part_losses`, Hamam saldırılan köyünki, savunma puanında kasaba askerleri oyuncunun payı), raporda `town: [{village, village_name, troops, losses, healed}]` (Raporlar'da yeşil "Kasaba" tarafı). `Hero.defends_raid`: kahraman kasabanın herhangi bir köyündeyse savunur. Keşif raporu kasabanın askerlerini ve Sur'unu gösterir. Kayıt değişmedi (kasaba konumlardan hesaplanır).
- Harita: `map_view._town_dirs` → `info.town` ("dx,dy" listesi; model anahtarına dahil, köy kurulunca komşular yeniden çizilir); `map_tile_model._town`: kare kenarında kare sur, bitişik kenarlarda sur yok (komşu kenarı da kasabaysa duvar kare kenarına uzar ve birleşir), dış köşelerde külahlı kule, +z kenarında kapı, komşulara toprak yol, Konak + 6 ev; kasaba karesinde arazi süsü yok. Sur panelinde "Kasaba: N bitişik köy … X köyünün Sur'u (seviye N) bu köyü de korur". Nasıl Oynanır'da "KASABA". Testler `tests/test_towns.gd`. Savunma raporu saldırılan köyün adını taşır
  (`Raids.defend` → `village`, `village_name`; rakip saldırısı raporlarında eksikti: Bey saldırılan köydeyken askerler
  komşu köydeyse savunan tarafta yalnızca Bey görünüyor, askerler "Kasaba" tarafında — doğru, ama hangi köyün
  savunulduğu yazmıyordu; Görkem'in sorusu, 2026-12-11).

### 4.32 Kervanlar: köyler arası otomatik hammadde (Görkem'in isteği, 2026-12-06; uygulandı)
- **Kararlar (Görkem):** kervanla, yol süresiyle; gönderen deposunun yarısını kendine ayırır; alıcı = valisi kaynak bekleyen köy (eksik kalan miktar, deposuna sığdığı kadar; yolda kervanı varsa istemez).
- Veri: Pazar'ın etkisi `caravan: {capacity_per_level 500, speed 12 (kare/sa), reserve_ratio 0.5, check_interval_hours 0.5}` (en fazla bir binada). Köyde `auto_supply` (Pazar panelinde "Diğer köylere otomatik hammadde yolla", birden çok köy varken; komut `set_auto_supply`, Pazar gerekir; açılınca ilk denetim hemen), oyuncuda `caravan_check_at`.
- **Yedek oranı (Görkem, 2026-12-06):** gönderen köy Pazar panelinde "Köyde bırak %50 / %25 / %10" seçer (`caravan.reserve_options`, `VillageState.supply_reserve` (−1 = `reserve_ratio`), `Caravans.reserve_of/reserve_options`, komut `set_supply_reserve {percent}`; kayıt **v29**).
- Kod `core/Caravans`: `is_supplier, capacity` (capacity_per_level × Pazar seviyesi), `next_check_time` (gönderen yoksa INF), `en_route`, `needs` (Governor.head + head_status FAIL_RESOURCES → eksik; arazi yuvası önce), `spare` (depo × reserve_ratio üstü), `tick` (her kaynak bekleyen köye en yakın gönderenden bir kervan; yük kapasiteyle orantılı kırpılır; sonraki denetim check_interval_hours oyun saati sonra), `travel_time` (uzaklık ÷ speed × 3600 ÷ hız), `arrive` (yük alıcının deposuna, sığmayan kaybolur; alıcı artık oyuncunun değilse gönderen köye). Sefer türü `Expedition.TYPE_CARAVAN` (`loot` yük, `target_id` alıcı, `from_village` gönderen; dönüşü yok; birliksiz olduğu için kayıt okumada yükü varsa tutulur). Olay `Simulation.EVENT_CARAVAN` (oyuncu olayı); varış `Expeditions._arrive` → `caravan_arrived`. Kayıt **v27**. Arayüz: sağ panelde "Kervan → Köy · miktar" (ipucunda yük, `UiText.resources_text`), vali sırası durumunda "kervan yolda · ~süre", haritada `move_colors.caravan`. Nasıl Oynanır'da "KERVANLAR VE OTOMATİK GELİŞTİRME". Testler `tests/test_caravans.gd`.
- **Elle gönderim (Görkem'in isteği, 2026-12-11):** Pazar panelinde "HAMMADDE GÖNDER" (`CaravanSendBox`: kendi diğer
  köyün, her kaynak için simgeli miktar, kapasite ve yol süresi) → `Caravans.send` (komut `send_caravan {target,
  amounts}`, `GameState.request_send_caravan`). Kervan kapasitesi köyün yoldaki tüm kervanlarıyla paylaşılır
  (`in_transit`, `free_capacity`; otomatik gönderim de buna uyar), kervan varınca boşalır. Takas kutusunda kaynak
  adlarının yanında simgeleri. Test `test_caravans.gd › test_manual_send_shares_capacity`.

### 4.33 Medrese ve araştırma ağacı (Görkem'in isteği, 2026-12-07; uygulandı; tasarım `docs/TASARIM_MEDRESE.md`)
- **Kararlar (Görkem):** strateji oyunlarındaki geliştirme ağaçlarından esinli ama görsel, ad ve sayılar özgün; yeni bina Medrese; düğümler kaynak + süreyle; dallar Ekonomi / Askerî / Lojistik; Silahhane donanımı ayrı kalır (birliğe özel), ağacın yüzdeleri ona **eklenir**; sıfırlama yok. Sayılar ve 19 düğüm onaylandı.
- Veri `data/research_tree.json` → `ResearchTreeDef` + `TreeNodeDef` (`GameDb.research_tree`): `cost_growth` 1,3, `time_growth` 1,25, `tiers` (bedel her kaynaktan 300 / 700 / 1.500; süre 1.200 / 2.400 / 4.800 sn), `branches`, `nodes` (`name, description, branch, tier, max_level, requires {düğüm: seviye}, effects [{type, resource?, per_level}]`). Etki türleri `ResearchTreeDef.EFFECT_TYPES` (production, construction_time, storage, caravan_capacity, caravan_speed, attack, defense, training_time, upkeep, carry, cavalry_attack, infantry_defense, march_speed, hide, village_defense, revive_time, hero_regen); azaltanlar `REDUCING_TYPES` (toplamı %100'e ulaşamaz). Gereksinim daha düşük kademeden olmalı (döngü olamaz). Medrese'nin etkisi `research_tree: {tier_levels [1,4,7], time_reduction_per_level 0.04}` (en fazla bir binada; kademe sayısı tutmalı).
- Kod `core/ResearchTree` (saf, bağlam oyuncusu) + `TreeJob`: ağaç **oyuncuya ait** (`PlayerState.tree_levels` yalnızca araştırılmışlar, `tree_job`; `GameStateData` vekilleri). Medrese seviyesi = oyuncunun köylerindeki en yüksek (`building_level`). `is_tier_open`, `unmet`, `is_unlocked`, `cost/cost_at` (kademe bedeli × 1,3^seviye, 5'e yuvarlanır; en pahalısı 15.905 ≤ 16.000), `time` (kademe süresi × 1,25^seviye × (1 − 0,04 × Medrese) ÷ hız), `check` (`FAIL_INVALID/BUSY/MAX_LEVEL/TIER/REQUIREMENTS/CAPACITY/RESOURCES`), `start` (bedel bağlam köyünden), `cancel` (tam iade), `complete`; tek iş, Silahhane'yle paralel. Olay `Simulation.EVENT_TREE_FINISHED` (oyuncu olayı). Komutlar `research_tree {node_id}`, `cancel_tree_research`. Kayıt **v30** (oyuncuda `tree {levels, job}`; okumada bilinmeyen düğüm atılır, seviye sınırlanır, geçersiz işin bedeli iade edilir).
- Etkiler `ResearchTree.bonus(db, s, type, resource)` (Σ per_level × seviye), `factor` (1 + toplam), `reduction` (1 − toplam), `unit_factors` (Vector2 saldırı/savunma; atlıya Akın, piyadeye Kale muhafızı) ile kendi yerlerinde: `Economy.production_bonus` (vaha + bina + kahramanla toplanır), `Economy.capacity` (× , yuvarlanır), `Economy.unit_upkeep` (yalnızca oyuncu birimleri; kahraman hariç), `Construction.build_time_factor` (araziler ve binalar), `Training.unit_time`, `Research.battle_factor/factors(..., attacking)` (= donanım + ağaç − 1; saldırıda Hücum/Akın, savunmada Siper/Kale muhafızı; destek birlikleri sahibinin ağacıyla), `Combat.carry_capacity(db, troops, factor)` + `Combat.carry_factor` (yağma, oyuncu baskını `attacker["carry"]`; raporda `carry_factor`, Raporlar sayfası kapasiteyi onunla yazar), `Expeditions.travel_time` (gidiş = dönüş), `Raids.hidden_per_resource`, `Raids.village_defense` (bonusa eklenir; köyün sahibi), `Hero.revive_time`, `Hero.regenerate`, `Caravans.capacity(db, s, v)`, `Caravans.travel_time` (Yol bilgisi + Ulak). Beylik/NPC birlikleri etkilenmez.
- Bina: `buildings.json › medrese` (260/240/180/120, 450 sn, Konak 4 + Kışla 1), arsa `[0, -11]` + Konak'tan yol, model `medrese_model` (`BuildingModel`: 1 kubbeli dershane + avlu duvarı + havuz, 2 iki kubbeli dershane + kurşun damlı revak + şadırvan, 3 büyük kubbe + kubbeli revak + minare + çeşme), visuals 0/4/8. Görevler q177 Medrese 600, q178 İlk araştırma 600 (yeni koşul `tree_total`: tüm düğüm seviyelerinin toplamı; zincir anahtarı `tree_total`; rehber "Göster" Medrese'yi seçer), q179 Medrese 3 750, q180 Medrese 5 1.000, q181 Medrese 8 2.050, q182 Medrese 10 4.600 (toplam 182 görev). Genel Bakış'ta Altyapı grubunda; bina etkisi metni "Araştırma ağacı: n / 3 kademe açık", "Araştırma süresi −%N".
- Arayüz: **Araştırma ağacı sayfası** `scripts/ui/tree_page.gd` (`TreePage`, `PAGE_ID "tree"`, `Main.PAGE_TABS`, `hud.tscn › TreePage`, 1100 px): üç dal sütunu, kademe çipleri ("Kademe 3 · Medrese 7 gerekir" turuncu), düğüm kartları `TreeNodeCard` (`scripts/ui/widgets/tree_node_card.gd`: ad, seviye/kilitli/araştırılıyor, çubuk, kısa etki; kilitliyse opak gri), bağ çizgileri `TreePage.LinkedColumns._draw` (kartların arkasında; kaynağın altından kartlar arasındaki şeride, şeritte hedef satırın üstüne, karşılandıysa yeşil). Altta ayrıntı: açıklama, şimdi / sonraki / en yüksek etki (`UiText.tree_effect_lines`, `UiText.percent`), gereksinimler (✓/✗), bedel (bu köyden), süre, "Araştır → seviye N" veya neden (`UiText.tree_failure`), süren araştırma ilerlemesi + İptal. Açılış: Medrese seçilince seçim panelinde "ARAŞTIRMA AĞACI" özeti + "Araştırma ağacını aç"; sağ panel ARAŞTIRMA'da Medrese kartı (`QueueCard.show_tree`; tıklayınca ağaç). EventBus `tree_changed`; bildirimler (başladı, "Medrese: X seviye N oldu", iptal); çevrimiçi görüntüde `tree` değişince sinyal. Nasıl Oynanır'da "MEDRESE VE ARAŞTIRMA AĞACI". Testler `tests/test_research_tree.gd`.

### 4.34 Oyun kurulumu ve harita boyutları (Görkem'in isteği, 2026-12-08; uygulandı; `docs/TASARIM_OYUN_KURULUMU.md`)
- **Harita boyutları** `world.json › map_sizes` → `MapSizeDef` (`scripts/core/data/map_size_def.gd`; `db.world.map_sizes`,
  `size_def`, `sizes_for(mode)`, `default_size(mode)`, `size_rules`): 15×15 (10 oba, 6 vaha, 6 beylik; yalnızca tek
  oyunculu), 25×25 (28 / 16 / 6; çevrimiçide halka 9, en fazla 6 oyuncu), 51×51 (116 / 66 / 24; halka 19, en fazla 12
  oyuncu; `spawn_order` 12 yer). Eski `world.radius`, `camps/oases.count`, `multiplayer.radius/spawn_*/camps/oases`
  ve `rivals.json › count` kaldırıldı (sayılar boyutta). Beylik adları ve renkleri 24'e çıktı (18 yeni ad); ad havuzu
  boyutun beylik sayısı kadar (küçük haritada hep ilk 6 ad; eski haritalar değişmez). Çevrimiçi bölge ZP bantları
  yarıçapa oranla (`victory.json › multiplayer_region_vp.bands[].max_distance_ratio` 0,34 / 0,67: 25×25'te 4 / 8
  kare, 51×51'de 8,5 / 16,75; `mp_region_vp(uzaklık, yarıçap)`).
- Durum: dünyada `map_size` (kenar; `World.radius` = (boyut − 1) / 2, `World.size_rules`). `GameStateData.create_new(db,
  now, seed, mode, speed, size)` (geçersiz boyut kipin varsayılanı). `generate_sites`, `site_centers`, `spawn_slots`
  boyut kurallarını alır. Kayıt **v35** (göçte tek oyunculu 15, çevrimiçi 25; veride olmayan tek sayı boyut da açılır).
- **Yeni oyun kurulum ekranı** (`GameSetupForm`, `scripts/ui/widgets/game_setup_form.gd`): oyun modu (şimdilik yalnızca
  Zafer Puanı), hız düğmeleri (`balance.game_speed.options`; altında tahmini tur süresi `UiText.long_duration`),
  harita düğmeleri (altında kare, oba, vaha, beylik ve çevrimiçide en fazla oyuncu). Açılış ekranında "Yeni oyun" ve
  ilk açılıştaki "Başla" açar; Ayarlar'daki "Yeni oyuna başla" ve tur sonu "Yeni tur başlat" `EventBus.new_game_setup_requested`
  ile açar. `GameState.request_new_game(options)` → `boot(null, now, options)`. Hız sonra Ayarlar'dan değişebilir.
- **Çevrimiçi oyun kur** (`HostPanel`, `scripts/ui/widgets/host_panel.gd`; açılış ekranı › Çevrimiçi oyna › "Oyun kur
  (sunucu ol)"): ayarlar (`GameSetupForm` çevrimiçi kipte; hız varsayılanı `balance.game_speed.multiplayer_default` 2),
  ad, şifre, arkadaş sayısı, port; `user://server`'daki sunucu dünyalarının listesi (Görkem'in isteği, 2026-12-10: `ServerSettings.list_worlds`:
  şu anki `world.json` ve "Yeni dünya kur" ile kenara alınan `world.old-<zaman>.json` + `accounts.old-<zaman>.json`;
  saatlik yedekler listelenmez; her satırda oyuncu sayısı ve adları, turun günü, hız, harita, kayıt tarihi; eski
  dünyada "Aç" (`activate_world`: şu anki kenara alınır, seçilen şu anki olur), her birinde iki tıklamalı "Sil"
  (`delete_world`, çöp kutusuna); bağlantı noktasında sunucu çalışıyorsa ikisi de engellenir; testler
  `tests/test_server_worlds.gd`) ve "Devam ettir" /
  "Yeni dünya kur". Port boşsa oyun kendi exe'sini (dışa aktarılmışta `.console.exe`) `--headless -- --server --port
  --speed --map --players --invite N [--new-world]` ile `OS.create_process(..., true)` ayrı konsol penceresinde açar
  (oyun kapansa da çalışır), port açılınca davet kodlarını `accounts.json`'dan okur, kurucuyu (hesabı yoksa bir kodla)
  bağlar; sonra kalan kodlar ve adresler (`HostPanel.host_addresses`: Tailscale 100.64–127 önce) "Kopyala"
  düğmeleriyle. Port doluysa yalnızca bağlanır. Kurucunun adresi ve adı `client.cfg`'ye yazılır.
- **Sunucu:** `--map 25|51`, `--new-world` (`ServerSettings.retire_world`: `world.json` ve `accounts.json` →
  `*.old-<zaman>.json`); ayarlar `settings.json` (`ServerSettings.resolve/load_file/save_file`; komut satırı saklananı
  geçer; dünya kurulduysa etkisiz); `ServerCore.new(..., speed, map_size)`. Hazır satırında boyut.
- **Harita performansı:** düz kareler (yer/köy/macera taşımayan, seçili olmayan) arazi × 6 çeşit başına bir
  `MultiMeshInstance3D` (çeşit ve 4 yön karenin kimliğinden; çeşidin meshi bir kez `map_tile_model` ile kurulur,
  `MapView._variant_mesh`, statik önbellek); yer kareleri ve seçili kare eskisi gibi düğüm (düz örneği gizlenir),
  kameraya yakından kare başına 8 ms bütçeyle kurulur (`_pending_details`). Düz karelere tıklama haritayı kaplayan
  zemin gövdesinden (`GROUND_META`, `EntityView._entity_id_at`). Ölçüm 51×51: açılış ~1 dk → 0,3 sn (yer kareleri
  ~7 sn içinde dolar), 0,3 → ~170 fps, çizim çağrısı 26.847 → ~720; 15×15 de hızlandı.
- Testler `test_mp_world.gd` sonu, `test_server.gd` sonu.

### 4.35 Medeniyetler: Osmanlı ve Roma (Görkem'in isteği, 2026-12-08; adım 1–3 uygulandı; `docs/TASARIM_MEDENIYET.md`)
- **Kararlar (Görkem):** Osmanlı = akın ve yayılma, Roma = düzen ve savunma; Osmanlı'nın sayıları aynı kalır.
  Bonuslar: Osmanlı yağmada taşıma +%15, Göçer eğitimi −%25; Roma Sur'un savunma bonusu seviye başına +%2 (%5 → %7),
  inşaat süresi −%10. Roma birlikleri Triarius / Explorator / Legionarius / Eques / Colonus / Legatus (sayılar
  tasarım belgesinde; ölçüm: Roma savunması ~%25 güçlü, Osmanlı yağması ~1,8 kat verimli).
- Veri `data/civilizations.json` → `CivilizationsDef` (`db.civilizations`: `ids`, `default_id` osmanli, `names`,
  `descriptions`, `bonus(civ, type)`; bonus türleri `BONUS_TYPES`). Birimlerde isteğe bağlı `civ` (yoksa varsayılan)
  ve `role` (varsayılan medeniyetteki karşılığı; yoksa kendi kimliği). `GameDb` her medeniyette her rolden tam bir,
  aynı türde (keşif/göçer/fetih/atlı) birim ister. `db.unit_ids` TÜM medeniyetlerin birimleri (savaş, kayıt,
  raporlar kimlikle çalışır); oyuncunun eğitebildikleri `db.units_of(civ)` / `Civilizations.units(db, s)`;
  `db.unit_for_role`, `db.unit_role`.
- Kod `core/Civilizations` (saf, bağlam oyuncusu): `units`, `unit_for_role`, `bonus`, `role_count`, `name_of`.
  Oyuncuda `civilization` (`PlayerState`, `GameStateData` vekili; `create_new(..., civ)`, `add_player(..., civ)`,
  `GameState.boot` seçeneği `civ`). Kayıt **v36** (eski oyuncular Osmanlı; bilinmeyen medeniyet uyarıyla varsayılan).
- Kurallar: `Training.check_train`, `Research.check`, `AutoTrain.set_order/orders` yalnızca oyuncunun medeniyetinin
  birimleri; `Training.units_trained_at(db, bina, civ)`; görevler birimi **rolüyle** sayar (`Quests.unit_total(db, s,
  rol)`: Roma'da "mizrakci" Triarius'u sayar); valinin odak `train` listeleri rol yazar. Bonuslar:
  `Combat.carry_factor` (raid_carry), `Training.unit_time` (settler_training_time), `Raids.village_defense`
  (wall_bonus_per_level, köyün sahibinin), `Construction.build_time_factor` (construction_time).
- Testlerde `real_db()` medeniyet bonuslarını kapatır (eski testlerin sayıları değişmesin); medeniyet testleri
  `civ_db()` kullanır (`tests/test_civilizations.gd`). `tools/quest_difficulty.gd` varsayılan medeniyetle ölçer.
- Arayüz: listeler oyuncunun medeniyetine göre süzülür (Ordu kartları, eğitim ve donanım satırları, Genel Bakış
  ("Roma askerleri"), rapor sütunları birliklerin medeniyetinden). Roma birimlerinin simge/portre/çizimi geçici
  olarak Osmanlı karşılığınınki (`visuals.json`).
- **Adım 2 seçim ve adlar:** `CivPicker` (`scripts/ui/widgets/civ_picker.gd`: medeniyet düğmeleri + tanıtım +
  bonuslar `UiText.civ_bonuses_text`) kurulum ekranında (`GameSetupForm` "MEDENİYET", `options().civ`), çevrimiçi
  oyun kurmada (kurucunun) ve katılma formunda (davet kodu yazılınca; `client.cfg` › online.civ). Sunucuya hello'da
  `civ` (yalnızca yeni hesapta; `ServerCore._new_player(now, civ)`), görüntüde başkalarının medeniyeti açık.
  Görünen adlar `civilizations.json`: `building_names` (Roma: Forum, Horreum, Granarium, Castra, Murus, Macellum,
  Cryptoporticus, Pistrinum, Serraria, Figlina, Fabrica, Thermae, Stabulum, Armamentarium, Bibliotheca),
  `hero_name` (Tribunus; yeni oyunda), `text_replacements` ([eski, yeni], tam sözcük, ekli biçimler önce).
  `GameDb.set_display_civ(civ)` bina adlarını değiştirir (yalnızca görüntü; `GameState` her `state_loaded`'da ve
  boot'ta çağırır; sunucu çağırmaz), `building_name_for(civ, id)`. Görev başlık/açıklamaları ve Nasıl Oynanır
  `GameState.civ_text` (= `Civilizations.text`) ile; kesme işaretli ekli biçimler ("Pazar'dan") listede yoksa
  değişmez. Nasıl Oynanır'da "MEDENİYETLER". Kalan adımlar: (3) Roma rakipleri → (4) Gemini görselleri → (5) Roma
  bina modelleri.
- **Bina adları ortak (Görkem'in kararı, 2026-12-11; aşağıdaki building_names görüntü kuralının yerini alır):** özel
  adlarla binanın ne olduğu anlaşılmıyordu. Her medeniyette ortak ad (Kışla, Ahır, Pazar…; Osmanlı'ya özgü iki ad da
  ortaklaştı: `saray` "Saray", `cami` "İbadethane"); `building_names` artık özel ad (Osmanlı'da Topkapı Sarayı ve Cami
  da) ve yalnızca seçim panelinin ve Genel Bakış'ın başlığında parantez içinde: "Kışla (Castra)"
  (`GameDb.building_title_for`, `building_special_name`; `building_name_for` ortak adı verir, `set_display_civ` yalnızca
  unvan adlarını değiştirir). Görev ve yardım metinlerinde bina adları değişmez (`text_replacements`'tan bina girdileri
  silindi; birim, unvan ve ibadethane tasvirleri duruyor). Test `test_civilizations.gd › test_building_names_are_shared`.
- **Adım 3 Roma rakipleri (Görkem, 2026-12-09: yarısı Roma, gerçek şehir adları):** `rivals.json › civ_pattern`
  [osmanli, roma] (i. rakip `Rivals.civ_at(db, i)`), `civ_names.roma` 24 antik Anadolu şehri (Nicaea, Ancyra,
  Ephesus, Pergamum, Sardis…); `GameDb` her medeniyetin ad havuzunun yettiğini denetler. Rakipte `MapSite.civ` (""
  = beylik); `Rivals.base_troops(db, seviye, civ)`: `troops`'taki birimler rol, medeniyetin birimlerine çevrilir (Roma
  şehri Triarius/Legionarius/Eques ile savunur ve saldırır). Eski dünyaların rakipleri beylik kalır. Kayıt **v37**
  (yerde `civ`; bilinmeyen medeniyet beylik sayılır). Harita karesi `map_tile_model._roman_city` (`info.site_civ`):
  krem taş sur, kırmızı kuşaklı kiremit külahlı kuleler, villa (8+ sütunlu bazilika), 5+ tapınak, kiremit çatılı
  evler. Seçim panelinde "Medeniyet" satırı, Nasıl Oynanır'da "yarısı beylik, yarısı Roma şehri". `_gable`,
  `_tri_mesh`, `_column`, `_colonnade`, `_steps` artık `BuildingModel`'de (harita kareleri de kullanır).
  `tools/model_onizle.gd` `info.anahtar=değer` ve "a|b|c" çeşitleriyle harita karesi de çizer.
- **Roma binaları (Görkem, 2026-12-09: Gemini bina çizimleri beğenildi; "3B model + arayüzde resim"):** ham çizimler
  `art/gemini/bina_roma_<bina>.png` (depoda değil), `tools/bina_resimleri.py` üç aşamaya böler, zemini saydam yapar →
  `assets/buildings/roma/<bina>_<aşama>.png`. `visuals.json`'da medeniyete özgü kurallar `"roma:<bina>"` anahtarıyla
  (`VisualsDef.parse(..., civ_ids)`, `entity_for(civ, id)`, `images_for`); `params.image` aşamanın resmi. Köy
  görünümü `_visual_entity` ile oyuncunun medeniyetinin modelini seçer (yoksa Osmanlı modeli). Arayüz: seçim panelinde
  binanın şu anki aşamasının resmi (inşa edilmediyse ilk aşama, soluk), Genel Bakış'ta "GÖRÜNÜM" (üç aşama,
  "Seviye N+"); `BuildingImages.texture` önbellekli. 3B: `RomanModel` (`scripts/world/models/roman_model.gd`, Roma
  paleti ve `_gable` alınlıklı beşik çatı, `_column/_colonnade`, `_steps`, `_statue`, `_banner`, `_tent`, `_amphora`,
  `_cypress`, `_paving`, `_pyramid`, `_crenel_wall`, `_bricks`, `_ingots`, `_sacks`, `_cart`); **Forum** (`forum_model`:
  avlulu villa → sütunlu bazilika + kanat + heykel → kaide üstünde tapınak, yan revaklar, sancaklar), **Horreum**
  (`horreum_model`: açık sundurma → kemerli taş ambar → iki katlı kemerli tuğla depo + vinç), **Granarium**
  (`granarium_model`: taş ayaklı ahşap ambar → payandalı taş ambar → kaide üstünde büyük ambar + arabalar),
  **Castra** (`castra_model`: çadırlı kamp → kazık çitli kamp + kapı kulesi → köşe kuleli mazgallı taş kale + koğuşlar),
  **Murus** (`wall_model` + `params.style: "roma"` ve Roma renkleri: aşama 1 toprak sırt üstünde çit, aşama 3 kulelerde ve
  surda kırmızı kuşak, kapıda sancaklar). Kalan 11 Roma binasının Gemini çizimleri geldi (2026-12-09, JPEG; araç
  `.jpg` de okur ve birbirine değen aşamaları en seyrek sütundan böler) ve hepsinin 3B modeli yazıldı (aynı gün):
  **Macellum** (`macellum_model`: çizgili tenteli tezgâhlar → kanatlarla çevrili avlu → dışı sütunlu avlu + kubbeli
  tholos ve çeşme), **Cryptoporticus** (`cryptoporticus_model`: kapaklı höyük → taş duvarlı höyük, kemerli kapı →
  taş kaide, havalandırmalar, tapınakçık), **Pistrinum** (`pistrinum_model`: eşekli kum saati değirmen → fırın evi
  + ekmek fırını → su çarklı değirmen evi), **Serraria** (`serraria_model`: hızar sehpaları → çarklı çerçeve hızar
  → taş-ahşap atölye, vinç), **Figlina** (`figlina_model`: kubbeli fırın → tuğla fırın + kurutma rafları → iki
  fırın, yüksek baca), **Fabrica** (`fabrica_model`: açık ocak → korlu demirci evi → fırın kulesi), **Thermae**
  (`thermae_model`: küçük hamam → kubbeli sıcaklık + revak → üç kubbe, sütunlu avlu ve havuz), **Stabulum**
  (`stabulum_model`: açık ahır → padok, iki at → iki katlı taş ahır, üç at, kuyu), **Armamentarium**
  (`armamentarium_model`: sundurma, raflar → kalkanlı taş cephanelik → mazgallı avlu + kule), **Curia**
  (`curia_model`: küçük salon → revaklı mermer meclis → altı sütunlu meclis, renkli sancaklar, çeşme),
  **Bibliotheca** (`bibliotheca_model`: okuma salonu → iki katı sütunlu kütüphane → Celsus cephesi). Ortak
  parçalar `RomanModel`'de (`_house`, `_shed`, `_stall`, `_kiln`, `_chimney`, `_anvil`, `_spear_rack`, `_scutum`,
  `_fountain`, `_fence`, `_hay_pile`, `_planks`, `_portico`, `_ring_wings`, `_water_wheel_z` (+z yüzüne paralel
  çark), `_channel`, `_barrel`). Böylece 16 Roma binasının hepsi kendi 3B modelini kullanır.
- **Medeniyet amblemleri (Gemini, 2026-12-09):** `tools/amblem_resimleri.py` (`art/gemini/amblem_<osm|roma>`, magenta
  silinir) → `assets/icons/civ_<medeniyet>.png` (256 px), `visuals.json › icons` `civ_<kimlik>`. `CivPicker`
  düğmelerinde 28 px (küçültülmüş kopya, `_small`), tanıtımın solunda 72 px.
- **Tam boy birlik çizimleri Gemini'den (2026-12-09):** Osmanlı 6 + Roma 6 oyuncu birliği PNG
  (`assets/figures/<kimlik>.png`, 600×900 saydam tuval, ayaklar altta); `tools/figur_resimleri.py` ham
  `art/gemini/figur_<osm|roma>_<rol>.(png|jpg)` dosyalarının magenta zeminini siler, kırpar ve yerleştirir
  (`hero_roma.png` alındı, henüz kullanılmıyor). Eski Osmanlı birlik SVG çizimleri silindi; NPC çizimleri hâlâ SVG.
  **Portreler de Gemini'den:** `tools/portre_resimleri.py` → `assets/portraits/<kimlik>.png` (512 × 512, yuvarlak
  köşe ve koyu kontur eski SVG'lerle aynı); Osmanlı 6 + kahraman (`hero`), Roma 6 + `hero_roma`. Medeniyetin
  kahraman portresi `"hero_<medeniyet>"` anahtarıyla (`VisualsDef` izin verir; `Portraits.hero_id(db, civ)`; kahraman
  kartı ve İstatistikler › Kahramanlar oyuncunun medeniyetine göre). `Portraits.rect` mipmap'li süzgeçle çizer. Eski
  birlik ve kahraman SVG portreleri silindi. **NPC'ler de (2026-12-09):** eşkıya, okçu, kurt, domuz, ayı portre ve
  tam boy çizimleri Gemini PNG (araçlar `figur_<npc>` / `portre_<npc>` adlarını da çevirir); eski NPC SVG'leri
  silindi. Oyuncu ve NPC çizimlerinin hepsi artık Gemini'nin; SVG kalanlar simgeler ve kahramanın katmanlı çizimi.
  Büyük PNG'ler mipmap'li içe aktarılır, Genel Bakış ve bina resimleri `TEXTURE_FILTER_LINEAR_WITH_MIPMAPS` ile
  çizilir. Genel Bakış ana sayfasındaki çizimler oyuncunun medeniyetinden (rol). Görsel durumu (✅/☑️/⏳)
  `docs/GEMINI_PROMPTLARI.md` › DURUM; yeni görsel gelince orası güncellenir.
- **Roma tamamlama turu (2026-12-09):** Roma birlik simgeleri `assets/icons/unit_<roma kimliği>.svg` (oval kalkan,
  göz ve ok, scutum + gladius, tunç alınlıklı at, saban, kartallı sancak; kahraman simgesi ortak). Roma kahramanının
  katmanlı çizimi (zırhlar deri / halka / şeritli / kaslı göğüslük, kılıçlar pugio / gladius / spatha / altın spatha,
  miğferler pileus / Montefortino / Gal / sorguçlu subay, kalkanlar parma / oval / scutum / kartallı scutum; binek
  ortak) artık Gemini katmanları (`assets/figures/hero_roma/`, §4.18). `tools/tempo_sim.gd` 4. argüman medeniyet
  (göçer oyuncunun medeniyetinden; ölçüm ×1, 25 gün: Roma Zaim 4,6 / 2.–3. köy 11,2–11,6 / Konak 10 14,5 / nüfus 600
  24,3; Osmanlı 5,1 / 11,2–11,7 / 14,9 / 24,3). Testler: vali Roma'da Triarius/Legionarius/Eques eğitir, Legionarius'la
  yağmalar. Metinler: belirli rakipte `UiText.rival_kind(civ)` ("beylik" / "Roma şehri"), genel açıklamalarda
  "rakip"; Sıralama satırında rakibin `civ`'i; bildirimler (`toast_area`) de `GameState.civ_text`'ten geçer;
  `text_replacements`'a kesme işaretli biçimler eklendi; "Bey'in" yerine "kahramanın".
- **Roma unvanları ve köy adları (Görkem, 2026-12-09; kahraman eşyalarının adları ortak kaldı):**
  `civilizations.json › roma.title_names` (Decurio → Centurio → Primus Pilus → Praefectus → Proconsul; kurallar aynı)
  ve `village_names` (26 Roma dönemi Anadolu kasabası: Apollonia, Aphrodisias, Pessinus…). `GameDb.set_display_civ`
  unvan adlarını da değiştirir; başka oyuncunun unvanı `db.title_name_for(civ, rank)` (İstatistikler). İlk köy
  `Civilizations.start_village_name` (tohum + oyuncu kimliğiyle listeden; Osmanlı'da balance.json'daki ad), Colonus'un
  kurduğu köy `Civilizations.new_village_name` (dünyada kullanılmayan ilk ad, bitince "Colonia N"; Osmanlı'da
  "Yeni Köy N"). Görev metinlerinde unvan adları `text_replacements`'tan.
- **Roma köyü haritada ve Araziler'de (Görkem, 2026-12-09):** `BuildingModel.ROMAN_SKIN` + `_apply_roman_skin(on)`
  (taş krem, sıva aşı boyası, kiremit çatı; kapalıyken modelin kendi renkleri). Harita karesi: `info.site_civ`
  (kendi köyün `s.civilization`, başka oyuncunun `owner.civilization`); `map_tile_model._village_center` Roma'da sütunlu
  forum ve beşik çatılı evler (tek köy ve kasaba). Köy minyatürü: `fields_view` info'ya `civ` ekler;
  `village_hex_model._mini_forum` (villa / sütunlu bazilika / altın kuşaklı tapınak), beşik çatılı evler, krem sur ve
  kırmızı kuşaklı kuleler, altıgen kenarı Roma kırmızısı. Önizleme aracı `tools/model_onizle.gd` (pencere açar; üç aşamayı oyunun
  kamerasıyla PNG'ye çizer). Not: Godot'da ön yüz saat yönünde dolanır; `_gable` ve `_hip_roof_mesh` buna göre
  (kırma çatı 2026-12-10'a kadar ters dolanıyordu, Osmanlı çatıları olduğundan koyu görünüyordu).
- **Osmanlı binaları Gemini çizimlerine göre yenilendi (Görkem, 2026-12-10):** ortak temel `OttomanModel`
  (`scripts/world/models/ottoman_model.gd`, `BuildingModel`'den): çizimlerin paleti (açık kumtaşı arsa, sıcak kesme
  taş, badanalı sıva, kiremit, kurşuni kubbe, İznik mavisi) ve Osmanlı parçaları (başlıklı tüten baca
  `_capped_chimney`, `_stone_door`, `_arch_window`, `_half_timber`, çıkma payandaları `_brackets`, `_wall_run`,
  `_drum_dome`, hamam kubbesi `_skylight_dome`, `_stone_kiln`, `_well`, `_bench`, `_ladder`, `_railing`,
  `_frustum`). 15 bina modeli bu temelden, aşamaları `art/gemini/bina_osm_<bina>.jpg`'deki üç aşamaya göre (ör.
  Konak: çatkılı ev → çıkmalı iki katlı konak + cumba → üç katlı konak, çini kuşak, avlu, kuyu, servi, bayrak; Kışla:
  koğuş + hedefler → avlu + gözetleme kulesi → mazgallı kale; Medrese: kubbeli dershane → revak + şadırvan → hücreli
  avlu + taç kapı + minare). Sur (`wall_model`) Osmanlı renkleri visuals.json'dan (kurşuni külahlar), aşama 1'de kazık
  çit artık her medeniyette toprak sırtın üstünde. Roma'daki genel parçalar (fıçı, çuval, araba, fırın, örs, çit,
  çeşme, servi, tuğla, külçe, sundurma, tezgâh, su çarkı, kanal…) `BuildingModel`'e taşındı; Osmanlı modelleri de
  kullanır.

### 4.36 Ortam efektleri (Görkem'in isteği, 2026-12-10; uygulandı)
- **Kararlar (Görkem):** "şehir çok statik": bacalardan duman, hafif rüzgâr, uçuşan yapraklar; yalnızca **Köy ve
  Araziler** (harita sade, 51×51 performansı için); Ayarlar'dan kapatılabilir. **Yapraklar beğenilmedi (Görkem,
  2026-12-10): `leaves.enabled: false`** (kod duruyor); duman beğenildi.
- `scripts/world/ambience.gd` (`Ambience`, yalnızca görsel): veri `visuals.json › ambience.params` (`wind_direction`,
  `wind_strength`, `sway`, `flag`, `smoke`, `leaves`; görsel varlık `ambience`, `GameDb.VIEW_ENTITY_IDS`, sahne
  `scenes/views/ambience.tscn`). `EntityView` görünüm kurulurken `Ambience.configure` çağırır; Köy ve Araziler
  `_add_ambience(alan, zemin)` ile görünümün üstünde rüzgârla sürüklenen yaprakları kurar (GPUParticles3D, kameraya
  dönük eşkenar dörtgen, renkler veriden). Rüzgâr küresel gölgelendirici değişkeni `wind` (project.godot
  `[shader_globals]`; x, y yön, z güç, 0 = kapalı).
- **Duman:** `BuildingModel._smoke(at, strength)` → `Ambience.smoke` (low-poly bulutlar yükselir, rüzgârla kayar,
  büyüyüp solar; grup `ambient_smoke`). `BuildingModel._chimney` ve `OttomanModel._capped_chimney` bacaları tüter;
  ocak, fırın, külhan, kamp ateşi `_smoke` ile. Harita kareleri tütmez (`_smoking = false`).
- **Rüzgâr:** `Scenery` tek meshi `assets/shaders/wind_sway.gdshader` ile (köşe rengi; zeminden yükseldikçe ağaç ve
  otlar eğilip salınır, zemin/tarla/yol kıpırdamaz; `params.wind: false` → durağan, harita çevresi böyle). Bayraklar
  `BuildingModel._flag`/`_cloth` ve Sur'da `WallModel._add_cloth` ile bölünmüş bez + `flag_wave.gdshader` (direkteki
  kenar sabit; `hanging` asılı sancak); seçim ışıması gölgelendirici parametresiyle. Harita kareleri parçaları tek
  meshte birleştirdiği için düz bayrak (`_waving_flags = false`).
- **Hareketli su (Görkem onayladı, 2026-12-11):** `assets/shaders/water.gdshader` (`Ambience.water_material`;
  ayarlar `visuals.json › ambience.params.water`: scale, speed, sparkle, ripple): kayan iki katman dalga ve parıltı,
  yalnızca yukarı bakan yüzlerde. Modellerde (`BuildingModel._swap_water`: kurulumdan sonra "water" malzemeli parçalar;
  Roma havuz/kanal/çeşme, Osmanlı 3B parçalar) ve haritada: göl karesinin levhası (`MapTileModel._apply_water_plot`) ve
  birleşik meshte köşe rengi suyun rengine yakın yüzler (vaha göleti; `use_vertex_color`, `water_a/b`); harita
  kareleri `_animated_water = false`. 2B çizimlerde: `params.water_mask` (`tools/su_maskesi.py`: suyu yalnızca verilen
  bölgede renginden tanır, çünkü kurşun kubbeler ve İznik çinileri de mavi; şimdilik yalnızca Hızarhane 3'ün kanalı) →
  `SpriteBuildingModel._add_water`: çizimin önünde maske dokulu billboard dörtgen
  (`assets/shaders/sprite_water.gdshader`, akış yönü `water_flow`; `render_priority` 1, çünkü çizim de saydam
  geçişte; `Sprite3D` özel malzemeyi kullanmadığı için `QuadMesh`). Efektler kapalıyken (küresel `wind.z` 0) desen durur.
- **Akan nehir (yalnızca görsel; Görkem onayladı, 2026-12-11):** `Scenery` `params.river` (Köy ve Araziler'in uzak
  katmanında, `visuals.json › village_scenery / fields_scenery .params.far.river`): orta çizgi `TownStreets.smooth`
  ile yumuşar; toprak kıyılar (köşe renkli ana mesh, `river_bank`), su ayrı mesh (UV.x akış boyunca, UV.y enine
  metre; `water.gdshader` `uv_flow` kipi, `flow_speed`), yolların kestiği yerlerde taş köprü (`_bridges`: ayaklar,
  tabliye, korkuluk, rampalar; renkler `bridge`, `bridge_dark`). Ağaçlar ve tarlalar nehirden yollar gibi kaçar
  (`_road_distance`). Haritada nehir yok (oyun kuralı olur; Görkem'e sorulacak).
- **Ayar:** Ayarlar › Görüntü › "Ortam efektleri" (`Ambience.is_enabled/set_enabled`; `user://settings.cfg [display]
  ambient_effects`, varsayılan açık). Kapatınca rüzgâr gücü 0, duman ve yapraklar gizlenir; EventBus
  `ambient_effects_changed`. Kayıt değişmedi.

### 4.37 2B bina resimleri denemesi (Görkem'in isteği, 2026-12-10; Merkez Konak ve Depo)
- **Soru (Görkem):** Gemini PNG çizimleri doğrudan kullanılsa çok durağan mı görünür? 3B modelleri Gemini'ye
  yaptırma denemesi ayrıca: `docs/GEMINI_3B_DENEME.md` (glTF `.glb` şartnamesi; oyundaki modeller dosya değil, kodla
  kurulur).
- `SpriteBuildingModel` (`scripts/world/models/sprite_building_model.gd`, sahne `sprite_building_model.tscn`;
  `BuildingModel`'den): kamera sabit ve çizimler aynı açıyla (−30°/45°) çizildiği için çizim kameraya dönük düz levha
  (Sprite3D billboard, gölgesiz, mipmap'li) olarak doğru görünür. Çizimin arsası oyunun arsasının yerini alır:
  `params.anchor` [x, y, w] = resimde arsanın üst yüzünün ortası ve köşeden köşeye genişliği (piksel; ölçek
  4·√2 m / w); levha kameraya doğru, alt ucu zeminin üstüne çıkacak kadar kaydırılır (yoksa arsanın önü zeminin ve
  yolların altında kalıp kesiliyordu). `params.smoke` baca ağızları (piksel) → duman. Seviye 0'da resim yok, oyunun
  arsası görünür. Seçimde resim sarıya çalar; iskele, etiket, tıklama kutusu `BuildingModel`'deki gibi.
- Büyük kesimler `python tools/bina_resimleri.py --hd osm_<bina>` → `assets/buildings/osmanli_hd/` (en fazla 1100 px;
  arayüz resimleri 420 px kalır; mipmap'li içe aktarılır). Şimdilik yalnızca Osmanlı Konak ve Depo kuralları 2B
  (`visuals.json`); geri dönmek için kuralın `scene`'i eski `<bina>_model.tscn` yapılır. Bilinen eksikler: çizimlerdeki
  küçük insanlar resme işli, bazı çizimlerde sağa düşen gri gölge kalıntısı var.
- **Karar (Görkem, 2026-12-10): 2B yolu.** Gemini'nin 3B denemesi (`.glb`) teknik olarak doğru ama kodla kurulan
  modellerin benzeri çıktı, beğenilmedi. Çizimde donuk kalacak şeyler Gemini düzenlemesiyle silinir (köylüler,
  bayraklar, değirmen kanatları, su çarkı; `docs/GEMINI_PROMPTLARI.md` §9, `bina_osm_<bina>_temiz`), oyun bunları ayrı
  katman ekler: bayrak yerine dalgalanan bez, kanat/çark için Gemini'nin tam karşıdan çizdiği parça resmi
  (`parca_osm_*`) parçanın gerçek düzlemine konup döndürülür.
- **Uygulandı (2026-12-11): Sur dışındaki 15 Osmanlı binasının hepsi 2B** (`visuals.json`, varsayılan kurallar; Sur köyü
  çevreleyen halka olduğu için 3B `wall_model` kalır; Roma binaları 3B). Hepsi temiz çizimle (köylüsüz, bayraksız,
  kanatsız/çarksız; `art/gemini/bina_osm_<bina>_temiz.(png|jpg)`; Gemini düzenlemeyi değil yeniden çizimi verdi, biçim
  aynı; ilk dördü 2026-12-11 sabah, kalan 11'i ve Sur'unki öğleden sonra). Yeni çizim gelince
  `python tools/bina_resimleri.py --hd osm_<bina>` + `osm_<bina>` (araç `_temiz`'i kendiliğinden alır) ve `anchor`
  yeniden ölçülür: x = en alt satırın (arsanın ön ucu) ortası, y = en soldaki sütunun en üst opak pikseli (arsanın sol
  köşesi), w = 2 × (x − en sol sütun); bu kural eski elle ölçülen değerleri ±1 px veriyor. `bina_resimleri.py` aşamanın altındaki ayrık şeyi atar (Gemini'nin "STAGE 1" yazısı).
  **Dönen parçalar:** `params.spin` (§4.37 başı): `tools/parca_resimleri.py` (`art/gemini/parca_osm_<bina>_<parça>.png`,
  magenta silinir, göbek ortada kare) → `assets/buildings/osmanli_hd/parca_degirmen_kanat.png`,
  `parca_hizarhane_cark.png`; `SpriteBuildingModel._add_spinner`: Sprite3D (billboard değil) milin yüzüne paralel
  düzlemde (Değirmen +z, Hızarhane 3 +x), göbeği resimdeki mil ucunda, binanın levhasının önünde, `_spinner` ile döner.
  Duman noktaları (`smoke`) Konak, Kiremithane 1–3, Dökümhane 1–3, Hamam 1–2, Silahhane 1'de (temiz çizimlerde
  bacası olan aşamalar; ızgaralı önizlemeden okundu). Arsa ölçüleri (`anchor`) her aşamada çizimden ölçüldü (sol köşe, alt uç).

### 4.38 Şehir görünümü ve Cami (Görkem'in isteği, 2026-12-11; uygulandı)
- **Şehir görünümü** (örnek Gemini'nin şehir çizimi `art/gemini/sehir_osm.jpg`; Görkem "köyü şehre benzet" dedi):
  `TownStreets` (`scripts/world/town_streets.gd`, sahne `scenes/views/town_streets.tscn`; görsel varlık `village_town`,
  `GameDb.VIEW_ENTITY_IDS`; medeniyete özgü `roma:village_town`): sur elipsinin içinde sıkıştırılmış toprak zemin
  (`assets/shaders/packed_earth.gdshader`: iki renk + çimen lekeleri), `village_layout.json › roads` Arnavut kaldırımı
  (`assets/shaders/cobble.gdshader`: dünya konumundan Voronoi taşları, harç, kenar koyuluğu; Roma'da iri bazalt) ve
  kenar taşı, yollar Chaikin köşe kesmesiyle kıvrılır (`TownStreets.smooth`, `smooth_iterations`; yollara kıvrım
  noktaları eklendi), Konak'ın çevresinde taş meydan (`plaza`), sur içinde servi ve ağaçlar (ikinci bir `Scenery`;
  yeni `cypress_share` / `Scenery._cypress`; arsalardan, öndeki (+x, +z) tarafta `plot_front_margin` kadar daha uzak:
  2B çizimin önünü örtmesin). `village_view._build_town` kurar (ayar yoksa veya `enabled: false` ise eski düz
  yollar). Sayılar ve renkler `visuals.json › village_town.params`. Önizleme: tüm binaları en yüksek aşamada
  arsalarına koyup oyunun kamerasıyla çizen geçici SceneTree betiği (oyun kaydına dokunmaz). **Mahalle evleri**
  (2026-12-11; Gemini `art/gemini/ev_osm_1/2`, üçer ev, `python tools/bina_resimleri.py --hd osm_ev1 osm_ev2` →
  `assets/buildings/osmanli_hd/ev{1,2}_{1..3}.png`): `village_town.params.houses` (`TownStreets._house_spots`:
  tohumlu ızgarada arsalardan, sokaklardan, meydandan, surdan — önündeki sura `wall_front_margin` — uzak boş yerler,
  merkezden dışa sıralı; `_build_houses`: `SpriteBuildingModel` gibi kameraya dönük levha; ağaçlar ev yerlerinden
  kaçar). Görünen sayı nüfusla (`TownStreets.house_count`: base + nüfus / population_per_house, en fazla max);
  `village_view._refresh_houses` bina/arazi seviyesi değişince günceller. Roma'da ev yok (`roma:village_town`'da
  `houses` yok).
- **Cami** (Roma'da **Templum**; kimlik `cami`): iki medeniyette aynı kurallar, ad ve görünüş medeniyete göre
  (`civilizations.json › roma.building_names`, görev metinleri için `text_replacements`). Sayılar (Görkem onayladı):
  300/320/220/180, 500 sn, Konak 5, en fazla 10. **Güçlendirmeler (Görkem'in seçimi, 2026-12-11; hepsi seviye
  başına, sayılar seviye 10'da):** **Silahhane gibi araştırılır (Görkem'in kararları, 2026-12-11):** `core/Blessings`
  + `BlessingJob`: seviyeler köy başına (`VillageState.blessing_levels`, kayıtta köyde `blessings: {levels, job}`,
  **kayıt v41**; v40'tan göçte hepsi ibadethanenin o anki seviyesinde başlar), seviye ≤ köyün ibadethane seviyesi (en
  fazla 10), köyde aynı anda tek araştırma (`blessing_job`), iptalde tam iade; bedel = ibadethanenin taban bedeli ×
  `blessings.cost_multiplier` 2 × `cost_growth` 1,3^seviye, süre = 500 sn × 2 × 1,3^seviye ÷ hız (`buildings.json ›
  cami.effects.blessings`). Etki girdisinin isteğe bağlı `blessing` kimliği birden çok etkiyi tek güçlendirmede toplar
  (Osmanlı Sadakat = toparlanma + düşüş, Roma Tanrıların lütfu = diriltme + iyileşme); adlar `UiText.BLESSING_NAMES`.
  Olay `Simulation.EVENT_BLESSING_FINISHED` (köy olayı), komutlar `research_blessing {blessing}`, `cancel_blessing`,
  EventBus `blessings_changed`. Arayüz: ibadethane seçilince `BlessingBox` (seviye, şu anki ve sonraki etki, bedel,
  süre, düğme/neden, süren araştırma + İptal), sağ panel ARAŞTIRMA'da köyün güçlendirme kartı. Fetihte süren araştırma
  iadesiz silinir. Testler `tests/test_blessings.gd` (`TestCase.bless` yardımcısı). Bina etkisi
  `civ_effects: {medeniyet: [{type, per_level, blessing?}]}` (`BuildingDef`,
  türler ve kurallar `core/CivEffects`: `in_village(db, civ, v, tür)` köyün sahibinin medeniyetine göre Σ değer ×
  seviye, `village` bağlam köyü, `best` oyuncunun en iyi köyü, azaltanlar %100'e ulaşamaz; medeniyetler `GameDb`
  doğrular). Osmanlı Cami: Gazâ ruhu `attack` +%10 (bu köyden çıkan seferlerde; `Research.battle_factor` saldırıda,
  bağlam köyü = çıkış köyü; Genel Bakış ipucunda ayrı satır), İmaret `population_upkeep` −%20 (nüfusun tahıl tüketimi,
  `Economy.upkeep_per_hour`), Asker toplama `infantry_training_time` −%20 (atlı/göçer/fetih birimi olmayanlar,
  `Training.unit_time`), Sadakat `loyalty_regen` +%100 ve `loyalty_drop` −%30 (`Pvp.loyalty_at`, `Pvp._reduce_loyalty`;
  yalnızca çevrimiçi). Roma Templum: Kutsal koruma `village_defense` +%10 (`Raids.village_defense` bonusuna, saldırılan
  köy), Şifa `heal` +%10 (`Combat.heal_ratio`, savaşın çözüldüğü köy), Tanrıların lütfu `hero_revive` −%30 (diriltme
  süresi ve bedeli) ve `hero_regen` +%30 (oyuncunun en yüksek seviyeli Templum'u; `Hero.civ_revive_factor`,
  `civ_regen_factor`), Pax Romana `production` +%5 tüm kaynaklar (`Economy.production_bonus`). Arayüz metinleri
  `UiText.civ_effect_text` (`building_effects` görüntü medeniyetine göre: `GameDb.display_civ`). Testler
  `tests/test_civ_effects.gd`. Arsa `[-17, -6]` (köyün arka sol köşesi, Depo'dan
  yol). Geçici 3B modeller `cami_model` (`OttomanModel`: mescit + ahşap minare → tek kubbeli cami, üç kubbeli revak,
  minare, şadırvan → yarım kubbeli büyük cami, revaklı avlu, iki minare) ve `templum_model` (`RomanModel`: sunaklı
  tapınakçık → önü dört sütunlu tapınak → dört yanı sütunlu tapınak, heykeller); Gemini çizimi gelince 2B olur
  (GEMINI_PROMPTLARI §11). Görevler q183–q187 (kurulum 600, 3: 750, 5: 1.000, 8: 2.600, 10: 5.900; rehber sırasına
  dizildi; toplam 187 görev). Kayıt sürümü değişmedi (yeni bina okumada 0). Veri parmak izi değişti: çevrimiçi
  oyunda sunucu ve herkes yeni sürüme geçmeli.

### 4.39 Saray, seçkin askerler ve hükümdarlar (Görkem'in isteği ve seçimleri, 2026-12-11; uygulandı)
- **Saray** (kimlik `saray`; Osmanlı'da Topkapı Sarayı, Roma'da Palatium — `civilizations.json › roma.building_names`):
  400/400/380/300, 900 sn, Konak 10, en fazla 10. **Yalnızca başkentte** (yeni bina alanı `capital_only`;
  `Construction.FAIL_CAPITAL_ONLY`, vali sırası ve otomatik geliştirme de bilir). Etkisi `ruler: {unlock_level: 5}`
  (en fazla bir binada). Arsa `[17, -6]` (köyün sağ arka köşesi, Ambar'dan yol). Geçici 3B modeller `saray_model`
  (`OttomanModel`: Bâbüsselâm kapısı → Divan + Adalet Kulesi → mutfak bacaları, revaklar) ve `palatium_model`. Görevler
  q188–q192 (900 / 1.200 / 1.500 / 3.800 / 8.550; toplam 192).
- **Seçkin birlikler** (yeni rol `yeniceri`): **Yeniçeri** (Osmanlı; 70/60/45, hız 6, taşıma 40, tahıl 2,
  400/300/450/150, 3.000 sn) ve **Praetorianus** (Roma; 55/80/60, hız 5, 380/380/420/150); gereksinim Saray 1 +
  Silahhane 5, Sarayda eğitilir (ilk gereksinim binası), donanım uygulanır. Görseller geçici (Kılıç Ustası /
  Legionarius portre ve çizimi; simgeler `unit_yeniceri.svg` börk, `unit_praetorianus.svg` mor scutum).
- **Hükümdarlar** (`data/rulers.json` → `RulersDef`; `GameDb.rulers`): Osmanlı Osman Gazi (üretim +%8, Göçer eğitimi
  −%25), Fatih (fetih biriminin düşürdüğü sadakat +%30, surlu hedefe saldırı +%15), Yavuz (saldırı +%12, ordu hızı
  +%15), Kanuni (savunma +%12, tahıl tüketimi −%10); Roma Caesar (= Yavuz), Augustus (üretim +%8, inşaat −%10),
  Traianus (= Fatih), Marcus Aurelius (savunma +%12, iyileşme +%10). Bedel her kaynaktan 4.000, 24 oyun saati.
  **Pasif:** başkentte oturur, savaşa girmez, ölmez. **Hepsine sahip olunur (Görkem'in kararı, 2026-12-11):** birer
  birer yetiştirilir (aynı anda tek eğitim, iptalde tam iade), her yetiştirilen kalır ve etkileri toplanır
  (`PlayerState.rulers` listesi, kayıtta `ruler: {owned, job}`, **kayıt v41**; v40'taki `id` okumada listeye girer).
  Önceden tek hükümdar vardı, yenisi eskisinin yerini alırdı. Kod `core/Rulers` (saf; `check/start/cancel/complete/next_time`,
  `bonus`/`reduction` bağlam oyuncusunun hükümdarı; bedel ve iade başkentten) + `RulerJob`. Oyuncuda `ruler`,
  `ruler_job` (kayıtta `ruler: {id, job}`; **kayıt v39**; okumada başka medeniyetin/bilinmeyen hükümdarı atılır).
  Olay `Simulation.EVENT_RULER` (oyuncu olayı). Etkiler: `Economy.production_bonus`, `Economy.upkeep_per_hour`,
  `Training.unit_time` (göçer), `Rivals.reduce_loyalty` ve `Pvp._reduce_loyalty`, `Expeditions.arrive` (rakibe) ve
  `Pvp.arrive` (oyuncu köyüne) saldıran çarpanı, `Research.battle_factor` (saldırı), `Expeditions.travel_time`,
  `Raids.village_defense`, `Construction.build_time_factor`, `Combat.heal_ratio`. Komutlar `train_ruler {ruler_id}`,
  `cancel_ruler`; `GameState.request_train_ruler/cancel_ruler`, EventBus `ruler_changed`, "Yeni hükümdar" bildirimi.
  Arayüz: başkentte Saray seçilince `RulerBox` (`scripts/ui/widgets/ruler_box.gd`: şu anki hükümdar, süren eğitim +
  İptal, her hükümdar için açıklama, etkiler (`UiText.ruler_effects_text`), bedel, "Yetiştir"/neden
  (`UiText.ruler_failure`); her hükümdarın Gemini portresiyle — `visuals.json › portraits` "hukumdar_<kimlik>",
  `Portraits.ruler_id`, `VisualsDef.RULER_PORTRAIT_PREFIX`; `tools/portre_resimleri.py` `portre_hukumdar_*`'ı da işler);
  sağ panelde "HÜKÜMDAR" bölümü (portreli) (Görkem'in isteği; başkentte Saray, hükümdar veya eğitim
  varsa: ad, etkiler alt alta, süren eğitim `QueueCard.show_ruler` geri sayım + İptal); Nasıl Oynanır'da "SARAY VE
  HÜKÜMDAR". Testler `tests/test_rulers.gd`. Gemini §12 geldi
  (2026-12-11): Osmanlı Sarayı ve Cami köyde 2B (`sprite_building_model`), Palatium ve Templum 3B model + arayüz resmi
  (`assets/buildings/roma/{saray,cami}_*.png`; kesimlerde komşu aşamadan taşan parçalar elle silindi), Yeniçeri ve
  Praetorianus portre ve tam boy çizimleri kendi resimleri.

### 4.40 Haritada nehirler (Görkem'in kararları, 2026-12-11; uygulandı)
- **Kararlar:** karelerden akan nehir (yeni arazi türü `river` "Nehir"; nehre köy, oba, vaha, macera kurulmaz —
  `sites.blocked_terrain`), köprüsüz her geçiş +1,5 kare yol, hazır köprüler (ordu dolanmak daha kısaysa köprüden
  geçer), kural herkese (oyuncu seferleri, maceralar, rakip orduları, eşkıya baskınları, kervanlar).
- Veri `world.json › rivers` (`WorldDef.river_*`): `count_by_size` (15: 1, 25: 1, 51: 2), `meander` 0,35,
  `edge_margin` 2, `bridges_min/max` 2–4, `crossing_penalty_tiles` 1,5, `seed_offset`.
- `core/Rivers` (saf): `generate` (dünya kurulurken bir kez; her nehir bir kenardan karşı kenara 4-komşulu kareler
  zinciri, kendi tohumuyla; ikinci nehir öbür yönde; köylerin, yerlerin, maceraların ve çok oyunculuda doğma
  yerlerinin üstünden geçmez — önü kapalıysa önceki sütunda yana kayıp dolanır; yolundaki göl kareleri de nehir olur ve çıkmaz kollar atılır
  (`_tidy`: ilk kareden son kareye en kısa yol; Görkem'in isteği, 2026-12-11: nehrin üstünde göl, köprülü çıkmaz kol
  gereksizdi; eski kayıtlarda okurken de uygulanır, atılan koldaki köprü nehrin en yakın karesine taşınır); köprüler
  nehir boyunca eşit aralıklı), `set_rivers` (dizinler `river_tiles`, `bridge_tiles`, yol önbelleği `route_cache`;
  kayda yazılmaz), `is_river/is_bridge`, `connections` (kanal yönleri: nehir komşusu, harita kenarı; yandaki göle kol açılmaz),
  `crossings` (düz yol üzerindeki karelerde nehir dizileri; dizide köprü varsa cezasız), `travel_distance`
  (düz + ceza ya da tek köprüden dolanma, hangisi kısaysa), `route` ([başlangıç, (köprü), varış]). Prototip harita
  testi değişmez (`World.terrain` ve `generate_sites` aynı; nehir `World.tile_terrain`). `World.travel_distance` →
  `Expeditions.travel_time`, `Raids.march_seconds`, `Rivals.march_seconds`, `Caravans.travel_time`.
- Kayıt **v40**: dünyada `rivers: [{tiles, bridges}]`; eski kayıtta okurken mevcut köylerin ve yerlerin üstünden
  geçmeyecek biçimde üretilir (hiçbir şey silinmez). Testlerde `new_state()` nehirsiz kurar; `tests/test_rivers.gd`.
- Harita: nehir kareleri ayrıntılı düğüm (`map_view._is_plain`), `info.river` yönleri + `info.bridge`;
  `map_tile_model._river`: kıyı + kanal (su rengi köşe renginden tanınıp dalgalanır, §4.36), sazlar, köprü karesinde
  akışa dik taş köprü (etiket "Köprü"). Sancaklar köprüden dolanan yolu izler (`map_view._march_path` →
  `Rivers.route`). Seçim panelinde nehir/köprü açıklaması; Nasıl Oynanır › ORDU VE HARİTA.
- **Akan su ve göller (Görkem'in isteği, 2026-12-11):** nehir karesinde suyun geldiği kenardan ortaya ve ortadan
  gittiği kenara iki şerit (`map_tile_model._flow_water`; birleşik meshe girmez, `NO_MERGE_META`; tüm karelerde ortak
  malzeme, `water.gdshader` `uv_flow` kipi, hız `map_tile.params.river_flow_speed`); yönler ve sıra
  `Rivers.flow(db, s, x, y)` → `info.river_up/river_down/river_order` (UV.x = sıra × kare boyu: desen kareden kareye
  sürer; sıradaki kare göl ardındaysa göle, ilk/son karede harita kenarına bakar). **Hata düzeltmesi:** haritanın
  çevre çayır levhası (`map_scenery`, 0,24 m) haritanın altından değil üstünden geçiyordu ve göl karelerini (0,1 m)
  örtüyordu (sazlar dışarı çıkıyordu; nehir göllerde kopuk görünüyordu). Artık harita alanını dışarıda bırakan çerçeve +
  karelerin altında `map_floor_y` (0,08 m) zemin.
- **Medeniyet bayrakları (Görkem'in isteği ve örnekleri, 2026-12-11):** sefer sancakları büyüdü (`MapView.FLAG_SIZE`
  1,15 × 0,77 m, direk 2 m) ve bezi medeniyetin bayrağı: `assets/flags/<medeniyet>.svg` (Osmanlı yeşil zemin üç beyaz
  hilal, Roma altın zemin iki başlı siyah kartal, Vikingler kırık beyaz zemin çeyrek daire çerçevede kuzgun; özgün
  çizimler, `importer="keep"`, dışa aktarma `include_filter`'da), `civilizations.json › flag` (`CivilizationsDef.flags`).
  Kendi seferlerin (kervan hariç), Roma şehri / Viking yurdu orduları ve başka oyuncuların ordusu bayraklı, askerleri
  medeniyetin renginde; beylik orduları ve eşkıyalar düz renk (`MapView._make_marker(..., civ)`, `_flag_texture`).
- **Harita dışında süren nehir (Görkem'in isteği, 2026-12-11):** her nehrin girdiği ve çıktığı kenardan çevre
  katmanının sonuna kadar kıvrılan görsel uzantı (`map_view._river_extensions`; `map_scenery.params.river_extension`:
  genişlik, kıyı, renk ve akış haritanın nehir karesiyle aynı, `step` m adımda `meander` oranında kıvrılır; desen
  `along_start`/`along_end` ile kenardaki kareden sürer). `Scenery` artık `params.rivers` listesiyle birden çok nehir
  çizer. Nehirler değişince (başka dünya) çevre katmanı yeniden kurulur (`_built_river_sig`).

### 4.41 Başlangıç menüsü: medeniyet seçimi (Görkem'in isteği, 2026-12-11; uygulandı)
- Örnek: Görkem'in beğendiği bir strateji oyununun medeniyet seçim ekranı; düzen esinlendi, görseller ve renkler bu
  oyunun. `CivSelectScreen` (`scripts/ui/civ_select_screen.gd`, açılış ekranının çocuğu, tam ekran): solda
  medeniyetin kahramanı en iyi teçhizatıyla (`HeroFigure.show_kit`, nadirlik 3) ve arkasında medeniyetin renginde
  ışık; sağda kart (medeniyet renginde başlık: amblem, ad, "Kahramanın: Bey/Tribunus"; şehir önizlemesi; özel birim —
  rolü `yeniceri` olan birim: portre, ad, tanıtım; bonuslar; hükümdarlar; tanıtım; "Geri" / "ONAYLA"); altta her
  medeniyet için sancak (amblem + ad; seçili altın kenarlı ve parlak). Veri: `civilizations.json` yeni isteğe bağlı
  alanlar `color` (Osmanlı #9E2B25, Roma #5B2E7A) ve `preview` (Osmanlı `assets/ui/sehir_osmanli.jpg` — Gemini şehir
  çizimi, Roma Forum'un 3. aşaması); `CivilizationsDef.colors/previews`. Akış: "Yeni oyun" / "Başla" → medeniyet
  seçimi → "Onayla" → kurulum paneli (hız, harita; `GameSetupForm.setup(db, mod, civ)` medeniyeti adıyla ve "Değiştir"
  düğmesiyle gösterir). Çevrimiçi kurma ve katılma şimdilik eski `CivPicker`'ı kullanır. Yeni medeniyet eklenince
  `color` ve `preview` verilmeli (yoksa gri, önizlemesiz).

### 4.42 Vikingler: üçüncü medeniyet (Görkem'in isteği ve seçimleri, 2026-12-11; uygulandı)
- **Kararlar (Görkem; hepsi önerilen seçenek):** kimlik `viking`, ad "Vikingler" (akın ve deniz yolları: hızlı ve
  vurucu ordular, zayıf savunma). Bonuslar `civilizations.json › viking.bonuses`: **ordu yürüyüş hızı +%15**
  (`march_speed`, `Expeditions.march_bonus` = Medrese Yol bilgisi + hükümdar + medeniyet; tüm seferler) ve **saldırı
  +%5** (`attack`, `Research.battle_factor` saldırıda). İki yeni bonus türü `CivilizationsDef.BONUS_TYPES`'ta.
- **Birlikler** (`units.json`, `civ: viking`; saldırı / piyade sav. / atlı sav. · hız · taşıma): Karl (mizrakci)
  15/30/40 · 7 · 45; Njósnari (gozcu) 0/10/5 · 19; Berserker (kilic) 60/20/15 · 6 · 55; Hirdman (akinci, atlı)
  85/20/35 · 15 · 100; Bóndi (gocer); Goði (subasi) 35/45/35 · 5; Varang Muhafızı (yeniceri) 80/50/40 · 6 · 45.
  Maliyet ve süreler Osmanlı karşılığına yakın.
- **Adlar** (`civilizations.json`): binalar Langhus (Konak), Skemma, Kornhlada, Herskali, Virki (Sur), Kaupang,
  Jardhus, Kvern, Timburhus, Leirgerd, Smidja, Badstofa, Hesthus, Vapnhus, Runahus, **Hof** (Cami),
  **Konungshöll** (Saray); unvanlar Dreng → Hersir → Lendmann → Jarl → Konung; kahraman "Hövding"; köy adları gerçek
  İskandinav yerleşimleri (Ribe, Sigtuna, Uppsala…), bitince "Landnam N"; `text_replacements` Roma'nınkiyle aynı
  kalıpta. Yeni isteğe bağlı alanlar: `rival_kind` (rakiplerin adı: "beylik" / "Roma şehri" / "Viking yurdu";
  `Civilizations.rival_kind`, `rival_kinds_text`; `UiText.rival_kind(db, civ, capital)` artık db alır) ve
  `village_fallback` (Roma "Colonia", Viking "Landnam"; yoksa "Yeni Köy N").
- **Hof** (`buildings.json › cami.civ_effects.viking`; seviye 10'da): Odin'in öfkesi saldırı +%10 (`attack`), Freyr'in
  bereketi üretim +%5 (`production`), Valhalla diriltme −%30 (`hero_revive`), Eir'in şifası iyileşme +%10 (`heal`).
  Etki adları medeniyete göre `UiText.CIV_EFFECT_NAMES`.
- **Hükümdarlar** (`rulers.json`; mevcut etki türleri): Ragnar Lodbrok (saldırı +%12, ordu hızı +%15), Harald Hardrada
  (fetih sadakati +%30, surlu hedefe +%15), Kızıl Erik (üretim +%8, Bóndi −%25), Büyük Knut (savunma +%12, tüketim
  −%10). Konungshöll'de Varang Muhafızı eğitilir.
- **Rakipler:** `rivals.json › civ_pattern` [osmanli, roma, viking] (üçte biri Viking yurdu; yalnızca yeni dünyalar),
  `civ_names.viking` 12 gerçek Viking yerleşimi (Hedeby, Birka, Jorvik, Dyflin, Holmgard…). Viking yurdu Karl /
  Berserker / Hirdman ile savunur ve saldırır.
- **Görseller:** portreler, tam boy çizimler, Bey'in portresi (`hero_viking`), teçhizat katmanları
  (`assets/figures/hero_viking/`) ve amblem (`civ_viking.png`) Gemini'den (2026-12-11; §13, §13.1; `figur_viking_mizrakci`
  ham resminde magenta zeminin çevresinde beyaz çerçeve vardı, kesmeden önce kırpıldı). **Binalar** (Gemini §13.2,
  2026-12-11): 14 bina köyde 2B çizim (`viking:<bina>` kuralları, `sprite_building_model`; `assets/buildings/viking/`
  arayüz, `viking_hd/` köy; kaynak 1248 px olduğu için aşama başına ~375 px, Osmanlı'nınkilerden küçük; açık
  sundurmaların içindeki zemin cepleri `tools/bina_resimleri.py --holes` ile silindi, arsa ölçüleri en sol sütun / en
  alt satır kuralıyla, sapan dördünde (Ambar 2, Depo 2, Langhus 2, Runahus 2) arsa kalınlığı oranından). Thing,
  Hof ve Konungshöll de geldi (aynı gün, 2496 px'lik iki kat çözünürlük; ~760 px kesim): 17 Viking binasının hepsi
  köyde 2B; birlik simgeleri SVG (`assets/icons/unit_<kimlik>.svg`;
  `importer="keep"`). Dört Viking hükümdarının portresi de Gemini'den (`hukumdar_<kimlik>`, §4.39). Başlangıç menüsü rengi `#1F3A5C`,
  önizleme Langhus'un 3. aşaması. **Şehir görünümü medeniyete göre yeniden kurulur** (`village_view._on_state_loaded`:
  görünüm kayıt yüklenmeden kurulduğu için Roma'nın bazaltı ve Vikinglerin tahta sokakları önceden hiç görünmüyordu). Harita: `map_tile_model._viking_city` (kazık çit, 4+ toprak sırt, gözcü
  kuleleri, ejder başlı uzun ev, çimen damlı evler, 5+ katlı ahşap Hof, 8+ ikinci salon), oyuncu köyünde uzun evler
  (`_village_center`, `_longhouse`); Araziler'deki köy minyatüründe `village_hex_model._mini_langhus`. Medeniyet
  paletleri `BuildingModel.CIV_SKINS` + `_apply_civ_skin(civ)` (Roma, Viking). Gemini promptları §13 (birlikler,
  Bey portresi, amblem, hükümdarlar), §13.1 (Bey'in taban figürü + 16 eşya), §13.2 (17 Viking binası, baştan temiz:
  insansız, bayraksız, dönen parçasız; gelince köyde 2B, `viking:<bina>` kuralları). Resim araçları `viking_<rol>`
  adlarını tanır (`CIV_UNITS`).
- **Viking suru** (`visuals.json › viking:sur`, `wall_model` `style: "viking"`; Görkem'in isteği, 2026-12-11): aşama 1
  ortak (toprak sırt + kazık çit); aşama 2 iki basamaklı toprak sur üstünde kazık çit, ahşap nöbet kuleleri (dört
  yüzlü ahşap çatı, `_add_pyramid`), ahşap kapı evi; aşama 3 tabanı taş kaplı, sırtı çimenli yüksek toprak sur, ejder
  başlı kuleler, kapı evinde boyalı kalkanlar (`_add_shield`) ve sancak (`VIKING_SHAPES`). Araziler minyatüründe ve
  haritadaki Viking köyünde de taş halka yerine kazık çit.
- **Viking sokakları** (`visuals.json › viking:village_town`): Hedeby'deki gibi tahta döşeli sokaklar ve meydan
  (`assets/shaders/planks.gdshader`; `params.planks` varsa `TownStreets` taş yerine tahta kullanır), ahşap kenar,
  koyu toprak ve bol çimen, sur içinde çam ve yaprak döken ağaçlar (servi yok). Tahtalar yola enine dizilsin diye
  sokak şeridinin UV'si metre cinsinden (x yol boyunca, y enine; meydanda dünya x, z); şerit köşelerde gönyeli tek
  parça (eskiden köşelerde daire) ve her yol bir öncekinden 2 mm, meydan hepsinden yukarıda (`STREET_STEP`), yoksa
  üst üste binen tahtalar titreşiyordu. Osmanlı ve Roma'nın taş sokakları aynı görünür. **Görkem'in kararı
  (2026-12-11): tahta köyü fazla kahverengi yapıyordu;** artık çimenle çevrili gri-mavi düz taş (`cobble`, iri hücre,
  yosun yeşili derz), taş kenar, açık toprak ve daha çok çimen. Tahta döşeme kodu duruyor (`params.planks`).
- Kayıt sürümü değişmedi (medeniyet zaten kayıtta; bilinmeyen medeniyet varsayılana düşer). Veri parmak izi değişti.
  Testler `tests/test_vikings.gd`; iki medeniyet bekleyen testler üçe göre güncellendi.

### 4.43 Feodal Japonya: dördüncü medeniyet (Görkem'in isteği ve seçimleri, 2026-12-11; adım 1–4 uygulandı; ayrı dalda başladı, Görkem'in isteğiyle main'e birleşti)
- **Kararlar (Görkem; önerilen seçenekler):** kimlik `japon`, ad "Feodal Japonya" (Buşido: disiplinli seçkin piyade).
  Bonuslar `civilizations.json › japon.bonuses`: **piyade eğitimi −%15** (yeni tür `infantry_training_time`, azaltan;
  atlı, göçer ve fetih birimi dışındakiler; `Training.unit_time`) ve **kazanılan savaşta iyileşme +%10** (yeni tür `heal`;
  `Combat.heal_ratio`). İki tür `CivilizationsDef.BONUS_TYPES`'ta, metinleri `UiText.civ_bonuses_text`.
- **Birlikler** (`units.json`, `civ: japon`; saldırı / piyade sav. / atlı sav. · hız · taşıma): Ashigaru (mizrakci)
  10/35/45 · 7 · 40, 800 sn; Shinobi (gozcu) 0/12/8 · 17, gözleme gücü 12; Samuray (kilic) 55/35/30 · 6 · 45;
  Kiba Musha (akinci, atlı) 80/30/45 · 14 · 80; Kaitakusha (gocer); Daikan (subasi); Hatamoto (yeniceri) 75/65/50 · 6.
  Sayılar öneri; Görkem dengeyi oyunda görüp değiştirebilir.
- **Adlar:** binalar Tenshu (Konak), Kura, Kome-gura, Dōjō (Kışla), Ishigaki (Sur), Ichiba, Kakushi-gura, Suisha,
  Kobiki-ba, Kawara-gama, Tatara, Sentō, Umaya, Bugu-gura, Terakoya (Medrese), **Jinja** (Cami),
  **Gosho** (Saray); unvanlar Gokenin → Jitō → Shugo → Daimyō → Shōgun; kahraman "Bushō"; köy adları tarihî Japon
  kasabaları (Nara, Kamakura, Sakai…), bitince "Shinden N"; rakipler "Japon klanı". `text_replacements` Viking
  listesinin aynı anahtarlarıyla (ekler Japon adlarının son ünlüsüne göre: Tenshu'yu, Kura'yı, Ishigaki'nin).
- **Jinja** (`buildings.json › cami.civ_effects.japon`; seviye 10'da): Hachiman'ın kudreti saldırı +%10, Inari'nin
  bereketi üretim +%5, Susanoo diriltme −%30, Yakushi'nin şifası iyileşme +%10 (`UiText.CIV_EFFECT_NAMES`,
  `BLESSING_NAMES`).
- **Hükümdarlar** (`rulers.json`): Takeda Shingen (saldırı +%12, ordu hızı +%15), Oda Nobunaga (fetih sadakati +%30,
  surlu hedefe +%15), Toyotomi Hideyoshi (üretim +%8, Kaitakusha −%25), Tokugawa Ieyasu (savunma +%12, tüketim −%10).
- **Rakipler:** `rivals.json › civ_pattern` [osmanli, roma, viking, japon] (dörtte biri Japon klanı; yalnızca yeni
  dünyalar), `civ_names.japon` 12 kale şehri (Edo, Kyōto, Ōsaka, Himeji…).
- **Görseller (geçici):** portre, tam boy çizim, birlik simgesi ve hükümdar portreleri Osmanlı karşılığınınki
  (`visuals.json`; simgeler adım 3'te kendi SVG'leri oldu), Bushō'nun portresi Osmanlı kahramanınınki, teçhizat katmanları varsayılan klasörden; binalar
  Osmanlı görünümü. Bayrak `assets/flags/japon.svg` (kırık beyaz zemin, üstte koyu
  kırmızı şerit, halka içinde tomoe arması; "yükselen güneş" bayrağından bilerek kaçınıldı), geçici amblem
  `assets/icons/civ_japon.svg` (ikisi de `importer="keep"`). Başlangıç menüsü rengi `#2E2A28`, önizleme yok.
- **Adım 2 harita ve minyatür:** ortak parçalar `BuildingModel`'de (`JAPAN_COLORS`, `_color` bunları da tanır; `_jp_roof`
  geniş saçaklı koyu kiremit kırma çatı, `_jp_keep` basamaklı ishigaki üstünde küçülen beyaz katlar ve altın süslü tenshu,
  `_jp_yagura` köşe kulesi, `_jp_wall` taş temel + beyaz duvar + kiremit başlık, `_torii`, `_pagoda`, `_machiya`) ve
  `JAPAN_SKIN` (`CIV_SKINS`). Harita karesi `map_tile_model._japanese_city` (klan): 1–3 toprak sırtta ahşap çit ve gözcü
  kuleleri, 4+ ishigaki sur, yagura kuleleri, çatılı kapı; tenshu katı seviye 1–2 bir, 3–5 iki, 6–8 üç, 9+ dört; 5+ torii
  ve kırmızı tapınak; 8+ beş katlı pagoda; machiya evleri; kulelerde klanın renginde sancak (klan karesinde de Japon
  paleti). Oyuncu köyü `_japanese_home` (taş sur, dört yagura) ve `_village_center` (iki katlı tenshu, machiya; kasabada da).
  Köy minyatürü `village_hex_model._mini_tenshu` (aşama kadar kat, 2+ torii), alt katı ahşap evler, sur aşama 2+ ishigaki
  ve yagura (aşama 1 ahşap çit), kenar koyu kırmızı. Önizleme `tools/model_onizle.gd -- map_tile … info.site_civ=japon`.
- **Adım 3 sur, sokaklar, simgeler:** `visuals.json › japon:sur` (`wall_model` `style: "japon"`, `JAPAN_SHAPES`): aşama 1
  ortak (toprak sırt + kazık çit); aşama 2 üç sıra daralan taş temel (ishigaki) üstünde koyu ahşap kuşaklı beyaz duvar ve
  koyu kiremit başlık, iki katlı yagura kuleleri (`BuildingModel._hip_roof_mesh` ile geniş saçaklı çatılar), kapı kulesi
  (yaguramon: iki yanda taş temel, üstte açıklığı aşan beyaz kapı evi, koyu ahşap kanatlar); aşama 3 yüksek temel, mazgal
  delikleri, üç katlı kuleler, iki katlı kapı kulesi ve iki yanda asılı sancaklar. `japon:village_town`: açık gri granit
  sokaklar ve meydan, açık toprak, sur içinde çamlar ve pembe çiçekli kiraz ağaçları (`leaf`/`leaf_light` pembe).
  Birlik simgeleri `assets/icons/unit_<kimlik>.svg` (yari ve jingasa, shuriken, katana, yay ve at başı, pirinç demeti ve
  hasır şapka, gunbai yelpazesi, kuwagata boynuzlu kabuto; `importer="keep"`).
- **Adım 4 Gemini prompt'ları:** `docs/GEMINI_PROMPTLARI.md` §15 (7 birlik portre + tam boy, Bushō portresi, amblem,
  4 hükümdar), §15.1 (Bushō'nun tabanı + 16 eşya; Japon savaşçısı elde kalkan taşımadığı için kalkan yuvasında sol elde
  komutan yelpazeleri: tessen, gunsen, gunbai), §15.2 (17 bina, baştan temiz; Sur kodla). Görkem'in örnek samurayı
  filigranlı stok görsel: Gemini'ye yüklenmez, Samuray satırına sözle yazıldı. Resim araçları `japon_<rol>`'ü tanır
  (`figur_resimleri.py`, `portre_resimleri.py`, `amblem_resimleri.py`, `kahraman_katman.py japon`; `bina_resimleri.py
  japon_<bina>` → `assets/buildings/japon(_hd)/`). `kahraman_katman.py` taban yokken boş klasör kurmaz.
- **Adım 5 çizimler (sürüyor):** ✅ yedi birliğin portre ve tam boy çizimi, Bushō'nun portresi (`hero_japon`), amblem
  (`civ_japon.png`; geçici SVG silindi) ve dört hükümdarın portresi Gemini'den (2026-12-11 gece). Kalan: Bushō'nun
  tabanı + 16 eşya (§15.1; o zamana kadar teçhizat katmanları varsayılan klasörden), 17 bina (`japon:<bina>` 2B
  kuralları), başlangıç menüsü önizlemesi `preview`. Resim araçları: `portre_resimleri.py` suluboya kenarındaki kâğıt
  beyazı şeridi kırpar (`trim_paper`; Viking portreleri de böylece düzeldi), `figur_resimleri.py` magenta zeminin
  dışındaki çerçeveyi atar (`crop_to_key`).
- **Adım 5 tamamlandı (2026-12-12):** Bushō'nun tabanı + 16 eşya (`assets/figures/hero_japon/`; zırh, miğfer, silah ve
  sol elde yelpaze katmanları üst üste kusursuz oturuyor) ve 16 bina köyde 2B (`japon:<bina>` kuralları,
  `sprite_building_model`; `assets/buildings/japon/` arayüz, `japon_hd/` köy; mipmap'li). Gemini binaları **tek
  aşama** çizdi: Görkem'in kararıyla her binanın üç aşamasında aynı çizim (eşikler Viking kurallarınınki). Eşleştirme
  (Görkem): çok katlı kale Merkez Konak (Tenshu), bahçeli konut (Elçilik/Yashiki istemiyle çizilmişti) Saray (Gosho);
  istemdeki tek katlı Konak çizimi kullanılmadı (`art/gemini/bina_japon_konak_tek_katli_yedek.png`). Zemin düz değil
  lekeli kâğıt dokusu olduğu için `tools/bina_resimleri.py --paper` (renk: renksiz, hafif sıcak, orta parlak; doku:
  düz — kalenin gri kiremitleri kâğıtla aynı renkte olduğu için yerel standart sapma; ikinci gevşek geçiş konturlardan
  uzak lekeleri siler; binaya bağlı olmayan adacıklar atılır) ve `--single` (tek aşama üçüne yazılır). Arsa ölçüsü
  arsanın sol ve sağ köşesinden (eşyalar arsadan taşabildiği için). Başlangıç menüsü önizlemesi `japon_hd/konak_3`.
  Bilinen: yüksek Japon suru (aşama 3) öndeki Pazar, Sığınak ve Ambar'ın alt kenarını biraz örtüyor; Değirmen'in su
  çarkı ve bazı binaların sancakları çizimde durağan.
- Kayıt sürümü değişmedi; veri parmak izi değişti. Testler `tests/test_japan.gd`; dört medeniyet bekleyen testler
  güncellendi (598 test).

### 4.44 Araziler Gemini çizimiyle (Görkem'in isteği, 2026-12-11; uygulandı)
- **Geri alındı (Görkem, 2026-12-11: "araziler çok kötü oldu"):** visuals.json yine low-poly `<tür>_field_model`
  kurallarını kullanıyor; aşağıdaki 2B kod ve `assets/fields/` duruyor ama kullanılmıyor.
- 16 arazi resmi (GEMINI_PROMPTLARI §14; dört tür × aşama 0–3, seviye 0/1/4/8) Araziler'de 2B çizim: `SpriteFieldModel`
  (`scripts/world/models/sprite_field_model.gd`, sahne `sprite_field_model.tscn`; `FieldModel`'den), levha
  `SpriteBuildingModel.make_drawing` ile (bina kalıbının ortak yardımcısı). Görkem "olduğu gibi dene" dedi: Gemini
  şablonun altıgenini tutmadı (bloklar kare/uzun altıgen, üst yüzleri bizimkinden dik açılı), bu yüzden blok altıgenin
  ekrandaki genişliğine (2·sin 75°·r) `fit` 0,88 oranında ölçeklenir, dikeyde `squash` 0,85 basıklaştırılır (öndeki blok
  arkadakini daha az örtsün), üst yüzün ortası altıgenin ortasına gelir. `params.anchor` [x, y, w]: x ve w
  `tools/arazi_resimleri.py`'nin ölçümü, y (üst yüz ortası) ızgaralı önizlemeden elle okundu (otomatik ölçüm ağaç ve
  dağlarda yanılıyordu); yeni resim gelince yeniden okunmalı. Tüm arazi çizimleri kameraya doğru aynı
  `DEPTH_SHIFT` 5 m kaydırılır (blokların kalın toprak yanları zeminin altında kesilmesin; farklı kaydırma yan yana
  arazilerin sırasını bozar), ortadaki köy altıgeni de aynı miktarda (`FieldsView._uses_sprite_fields`). Etiket arazinin
  ortasında (`LABEL_HEIGHT`; çizimin tepesinde arkadaki araziye aitmiş gibi duruyordu). Eski low-poly arazi modelleri
  duruyor (geri dönmek için visuals.json'da `<tür>_field_model.tscn`). Kesimler `assets/fields/<tür>_<aşama>.png`
  (mipmap'li). Oyunun ışığıyla ayrı pencerede çizilip kontrol edildi; oyunun içinde denenmedi.

### 4.45 Takım modları (Görkem'in isteği ve kararları, 2026-12-12; uygulandı; Elçilik ve ittifakların yerine)
- **Kararlar (Görkem):** Elçilik binası kaldırıldı; tabiiyet hakkı yeniden Merkez Konak'ta (her 3 seviyede 1,
  `vassal_levels_per_slot`); oyun kurulurken takım modu seçilir: **Herkes tek / 2'ye 2 / 3'e 3** (yalnızca çevrimiçi;
  tek oyunculu oyun hep herkes tek); oyuncu **katılırken takımını seçer**; aynı takımdakiler yakın yerlerden başlar.
- Veri `data/teams.json` → `TeamsDef` (`db.teams`; eski `alliances.json`/`AlliancesDef` kalktı): `modes` [{id, name,
  teams (0 = herkes tek), team_size}], `default` "ffa", `team_names` (Kızıl/Mavi/Yeşil/Sarı Takım), `team_tags`
  (KIZ/MAV/YEŞ/SAR), `team_spacing` 4 kare. Her mod 25×25 ve 51×51'e sığmalı (test eder).
- Durum: dünyada `team_mode` (`GameStateData.team_mode`, kayıtta `team_mode`); takımlar `s.alliances` (sıra = takım
  sırası; `Alliance` artık yalnızca `id, name, tag, members`). `GameStateData.create_new(..., p_team_mode, p_team)`:
  takımlı modda `Alliances.create_teams` takımları boş açar, ilk oyuncu seçtiği takıma girer. `core/Alliances` (eski
  ad, takım anlamında): `of, by_id, are_allied, mode, has_teams, capacity, create_teams, index_of, at_index,
  has_room, check_join_index, join` (`FAIL_NO_TEAMS/UNKNOWN_TEAM/FULL/IN_TEAM`), `first_open_index`, `choices` (katılma
  ekranı: üyelerin adları), `choices_for_mode` (dünya kurulmadan), `share_report` (değişmedi). Kurma, davet, ayrılma,
  çıkarma, bekleme süresi, `Support.separate` ve ittifak komutları kalktı (`Commands.AFFECTS_OTHERS` yalnızca `send`
  ve destek komutları).
- **Doğma yerleri** (`World`): `team_slots(db, seed, rules, takım sayısı, takım boyu)`: takım t'nin kümesi halkada
  2π·t/T açısında, üyeler halka boyunca `team_spacing` kare arayla (her yer ideal noktaya en yakın çayır); `slots_for`
  (takımlıda takımların yerleri art arda, herkes tekte eski halka), `player_slots(db, s)`; `site_centers` ve
  `generate_sites` takım modunu alır (obalar, vahalar, rakipler ve nehirler takım yerlerinden uzak); `spawn_tile(db,
  s, team)` takımlı modda yalnızca o takımın yerleri. Ölçüldü (test): 25×25 ve 51×51'de 2'ye 2 ve 3'e 3, üç tohum:
  takım arkadaşları en fazla ~11 kare, rakip takım her zaman daha uzak.
- **Sunucu:** `--teams ffa|2v2|3v3` (`ServerSettings` saklar, özet ve "Oyun kur" listesinde mod adı); `ServerCore`
  `team_mode`; yeni mesaj `{"t": "info"}` (giriş gerekmez) → `{"t": "info", team_mode, mode_name, teams [{index,
  name, tag, size, members}], players, max_players, world}`; hello'da `team` (takımın sırası; −1 → boş olan ilk takım;
  dolu/yanlış takım `ServerCore.FAIL_TEAM` "team_full"). Hata metni `UiText.net_error`.
- **Arayüz:** `GameSetupForm` çevrimiçi kipte "TAKIMLAR" (mod düğmeleri, açıklama) ve "TAKIMIN" (kurucunun takımı;
  `options()` `team_mode`, `team`; sinyal `team_mode_changed`); `HostPanel` sunucuyu `--teams` ile açar, takımlı modda
  arkadaş sayısı moddan (toplam − 1, değiştirilemez), kurucuyu seçtiği takımla bağlar; katılma formunda davet kodu
  yazılınca `TeamPicker` (`scripts/ui/widgets/team_picker.gd`: kısa bağlantıyla info sorar, takım düğmeleri "Kızıl
  Takım 1/2", dolu takım kapalı, "Yenile"); `GameState.connect_online(..., team)`. Elçilik paneli (`AllianceBox`)
  kalktı; başka oyuncunun köyünde "Takım" ve "İlişki: Takım arkadaşın"; İstatistikler › **Takımlar**; metinlerde
  "müttefik/ittifak" yerine "takım arkadaşı/takım"; Nasıl Oynanır › TAKIMLAR; sağ panel "TAKIM ARKADAŞLARINDAKİ
  BİRLİKLERİM".
- Kaldırılanlar: `elcilik` binası (5 görevi q172–q176, arsası, yolu, modeller `elcilik_model`/`curia_model`, tüm
  medeniyetlerin resimleri ve özel adları Curia/Thing/Yashiki), `alliance` bina etkisi, `UiText.alliance_failure`.
- Kayıt **v42** (dünyada `team_mode`; eksikse herkes tek). Eski kayıtta Elçilik seviyesi okumada uyarıyla atılır;
  eski ittifaklar (kurucu/davet/bekleme atılır) takım gibi kalır, mod herkes tek. Takımlı modda boş takımlar kalır,
  eksik takım açılır, fazla üye kırpılır. Veri parmak izi değişti.
- Testler `tests/test_teams.gd` (eski `test_alliances.gd`), `test_server.gd › test_team_mode_info_and_join`; diğer
  takım testleri `TestCase.make_team`. Ağ denemesi `tools/net_team_smoke.gd` (eski `net_alliance_smoke.gd`) gerçek
  sunucuda geçti.

### 4.46 Yapay zekâ oyuncular (Görkem'in isteği ve kararları, 2026-12-12; deneme için)
- **Kararlar (Görkem):** "Oyun kur" ekranında **yapay zekâ oyuncu sayısı**; **yalnızca test araçları açıkken**
  (`balance.test_tools`); vali kuralları + saldırı + takım arkadaşına destek.
- Veri `data/bots.json` → `BotsDef` (`db.bots`): `names` (+ `name_suffix` " (YZ)"), `focus_cycle` (i. yapay zekânın
  valisinin odağı: attack, defense, economy; `GameDb._check_bot_focus` doğrular), `check_hours` 2 (karar aralığı, oyun
  saati), `attack` {radius 40, power_ratio 1,5, keep_share 0,3, max_active 1}, `support` {radius 12, share 0,5}.
- Kod `core/Bots` (saf): `add_bots(db, s, count, now)` (çok oyunculu; takımlı modda boş yeri en çok olan takıma,
  medeniyetler sırayla tohumdan; başkentte vali + otomatik geliştirme + odak; oyuncuda `ai`, `bot_check_at`, kayıtta
  da, kayıt sürümü değişmedi), `next_time`, `tick` (bağlam: yapay zekâ; yeni köylere vali, `_support`: takım
  arkadaşının köyüne yürüyen oyuncu yağmasına yağmadan önce varabilen en yakın köyden savunma birliklerinin yarısı,
  hedef başına bir destek; `_attack`: rakip ve korumasız oyuncu köylerinden en yakını, saldırısı olan tüm savaş
  birlikleri (keep_share köyde), `estimate_defense` (köyün gerçek durumu: kasaba askerleri, destekler, Sur; kahraman
  sayılmaz) × power_ratio'ya yeten en küçük pay `AutoRaid.army_for(..., power_ratio)`), `estimate_defense`,
  `bot_count`. Simülasyonda oyuncu olayı `Simulation.EVENT_BOT` (sunucu bu olayda herkese görüntü yollar). Köyü
  geliştirme, eğitim ve oba/vaha yağması valinin kurallarıyla (AutoBuild, AutoTrain, AutoRaid).
- Sunucu `--bots N` (`ServerSettings`: 0 … toplam oyuncu − 1; dünya kurulurken `ServerCore._new_player` →
  `Bots.add_bots`). `HostPanel`: "Yapay zekâ oyuncu" satırı (test araçları açık ve yeni dünya), takımlı modda arkadaş
  sayısı = toplam − 1 − yapay zekâ; herkes tekte toplam haritanın sınırını aşamaz.
- Ölçüm (2'ye 2, ×1, sen boşta): yapay zekâlar köylerini geliştirir, saldırı odaklısı 5. günden sonra günde birkaç
  yağma yollar, takım arkadaşı destek yollar; 8 oyun günü 26 sn'de simüle edilir. Testler `tests/test_bots.gd`;
  `tools/net_smoke.gd` artık dünyada başka oyuncular varken de geçer. Gerçek sunucuda `--teams 2v2 --bots 2` denendi.
- **`balance.test_tools` v0.8.0 için false yapıldı (2026-12-12): sürümde YZ oyuncu eklenemez; denemek için geçici true.**
- Düzeltmeler (Görkem'in denemesi, 2026-12-12): yazılan sayı SpinBox'ta Enter'sız da geçerli
  (`update_on_text_changed`, başlatırken `apply()`; önceden "3" yazılıp başlatılınca 0 yapay zekâyla kuruluyordu);
  editörden çalışırken sunucu konsollu Godot'la (`*_console.exe`) açılır, önceden penceresiz arka planda çalışıyordu.
  Kayıtlı dünyaya devam ederken de yapay zekâ sayısı girilir: sunucu açılırken eksik yapay zekâlar eklenir
  (`ServerMain`, `--bots N`; önceden yalnızca yeni dünyada ekleniyordu, "Devam ettir"le yapay zekâsız kalınıyordu).

### 4.47 Haritada oyuncular ve sınırlar belirgin (Görkem'in isteği ve seçimleri, 2026-12-12)
- **Takım renkleri** (`PlayerColors.of`): sen `home_color` (mavi), takım arkadaşların `ally_color` (yeşil), takımlı
  dünyada rakip takım `enemy_color` (kırmızı, `visuals.json › map_tile.params`); herkes tekte diğerleri eskisi gibi
  `player_colors` listesinden. Bayrak, sınır, boyama ve sancaklar bu renkte.
- **Oyuncu köyü işareti** (`map_tile_model._player_marker`, `params.player_marker`): kendi ve başka oyuncu köylerinde
  zeminde takım renginde halka (kasabada yok) ve arka köşede yüksek direkte takım renginde sancak; etiket
  `label_scale` 1,2 kat büyük, kenarı takım renginde (`_style_label`).
- **Bölgeler** (`map_view._rebuild_regions`): kalın sınır (`region_border_width` 0,42; dış `region_border_edge` 0,1 m
  koyu), her karenin zemini merkezini tutanın renginde yarı saydam (`region_fill_alpha` 0,5; 0,16–0,3 neredeyse
  görünmüyordu). Aç/kapa `Ambience.regions_shown/set_regions_shown` (`user://settings.cfg [display] map_regions`),
  EventBus `map_regions_toggled`.
- **Harita kutusu** `MapBox` (`scripts/ui/widgets/map_box.gd`, `hud.tscn` sağ üstte, yalnızca Harita görünümünde):
  "Sınırlar" düğmesi ve çevrimiçi dünyada oyuncular listesi (sen, takım arkadaşların, rakipler; haritadaki renkte, takım
  kısaltması, ipucunda ilişki, medeniyet, köy sayısı, başkent); tıklayınca kamera başkente gider ve kare seçilir.
  Ayrı pencerede 2'ye 2 + 3 yapay zekâyla çizilip denetlendi.

### 4.48 Oyun öncesi lobi (Görkem'in isteği ve kararları, 2026-12-12; örnek bir MOBA oyununun özel oyun lobisi)
- **Kararlar (Görkem):** "Oyun kur" ile kurulan yeni dünya önce **lobi**: bağlanan herkes Takım 1 / Takım 2
  sütunlarında görünür (ya da "Herkes tek" listesi); her oyuncu kendi takımını ve medeniyetini seçer; **kurucu**
  (ilk giren) düzeni, hızı ve haritayı değiştirir, oyuncuları taşır, **YZ oyuncu ekler/çıkarır** (yalnızca test
  araçları açıkken; tek tür) ve **"Oyunu başlat"** der: dünya o anda kurulur, herkes aynı anda ve takım arkadaşlarının
  yanında başlar. Takımlar eşit olmak zorunda değil; başladıktan sonra gelen davetli boş yere katılır.
- Takım modu `teams` (`teams.json`, `team_size` 0 = haritanın en fazla oyuncusu ÷ takım sayısı: 25×25'te takım başına
  3, 51×51'de 6; `TeamsDef.layout`, `Alliances.mode` çözülmüş boyu verir). Eski `2v2`/`3v3` modları duruyor (sunucu
  `--teams`, testler).
- Sunucu: `ServerLobby` (`scripts/server/server_lobby.gd`, ağdan bağımsız: `join`, `leave` (kurucu kalır), `apply`
  (`set_team`, `set_civ`, `add_bot`, `remove`, `move`, `settings`; `FAIL_*`), `view` (kurucuya kullanılmamış davet
  kodları), `start` → dünya: önce kurucu `create_new`, sonra sırayla oyuncular ve `Bots.add_bot`). `ServerCore`:
  `enable_lobby()` (`ServerMain --lobby`; `HostPanel` yeni dünyada `--new-world --lobby` verir), dünya yokken hello →
  `_lobby_hello` (davetle hesap açılır, oyuncusu 0; ya da `ServerAccounts.verify`), mesaj `lobby_cmd` (kurucu
  `start` → `_start_lobby`: hesaplar oyuncularına bağlanır `set_player_id`, lobidekilere welcome + görüntü),
  `{"t": "lobby"}` herkese her değişiklikte, `lobby_error`; `on_disconnect` artık giden mesaj döndürür (lobiden çıkan).
  Oyuncusu olmayan hesap dünya kurulduktan sonra girerse boş yere katılır. `info` lobideyse `lobby: true`. Lobisiz
  sunucu (`Sunucu_Baslat.bat`) eskisi gibi ilk kayıtta dünyayı kurar.
- İstemci: `GameState.lobby_state`, `lobby_command(cmd, args)`, EventBus `lobby_changed`, `net_status` yeni durumlar
  `lobby` (açılış ekranı kapanır) ve `left` (lobiden ayrılınca açılış ekranı döner). `LobbyScreen`
  (`scripts/ui/lobby_screen.gd`, HUD'un son çocuğu): düzen/hız/harita (kurucu), iki takım sütunu (amblem, ad, ★
  kurucu, "(sen)", medeniyet seçici, kurucuya "→ Takım N" ve yapay zekâda "×"; boş yerler; "Bu takıma geç", "YZ
  oyuncu ekle"), kurucuya davet kodları ve bu bilgisayarın adresleri (kopyala), "Lobiden ayrıl", "OYUNU BAŞLAT".
  `HostPanel` yeni dünyada düzen/hız/harita/medeniyet sormaz (lobide), yapay zekâ satırı yalnızca "Devam ettir"de;
  katılma formundaki `TeamPicker` lobideyse "takımını lobide seçeceksin" der. Hata metinleri `UiText.lobby_error`.
- Testler `tests/test_lobby.gd`; ağ denemesi `tools/net_lobby_smoke.gd` (`-- ws://… KOD1 KOD2`, sunucu `--lobby
  --invite 2`). Lobi sunucu yeniden başlarsa kaybolur (hesaplar kalır, yeniden girenler lobiye döner).

### 4.12 Arayüz (uygulandı)
- **Theme:** `scenes/ui/main_theme.tres` (proje ayarı `gui/theme/custom`). İlk hali bir betikle üretildi; artık kaynak bu dosyadır, doğrudan (veya editörden) düzenlenir. Prototipin açık paleti. Renkler kodda değil temadadır; tür varyasyonları: `TopBar, CardPanel, ChipPanel, ToastPanel` (PanelContainer), `TitleLabel, ValueLabel, MutedLabel, EyebrowLabel, DangerLabel, SuccessLabel, WarningLabel, AccentLabel, ToastLabel` (Label), `GhostButton, TabButton` (Button); bildirim kenar renkleri `Toast/colors/{info,success,warning,error}`. Kaynak renkleri `resources.json`'dan gelir.
- **HUD:** `scenes/ui/hud.tscn`: `PageBackdrop` (`page_backdrop.gd`), `TopBar` (`top_bar.gd`), `RaidBanner` (`raid_banner.gd`), sekmeler (`tab_strip.gd`, 1–6, rozetler), `SelectionPanel` (`selection_panel.gd`), sayfalar `ArmyPage`, `ReportsPage`, `QuestsPage`, `SettingsPage`, `SidePanel` (`side_panel.gd`: inşaat, eğitim, yoldaki seferler, köydeki ordu, üretim), `Toasts` (`toast_area.gd`). Bileşenler `scripts/ui/widgets/`: `ResourceDisplay`, `CostChips`, `QueueCard`, `TrainingRow`, `UnitCard`, `SendTroops`, `TradeBox`, `ResearchRow`; `QueueCard` hem inşaat hem araştırma için. Tema varyasyonları ayrıca `DangerBanner`, `BannerLabel`.
- **Sık yenilenen sayfalardaki düğmeler basınca tetiklenir** (`ACTION_MODE_BUTTON_PRESS`): Kahraman sayfasının
  Tak/Çıkar/Bozdur düğmeleri ve kartın puan "+" / Dirilt düğmeleri (sayfa kaynaklar her değiştiğinde yenilenir; basma
  ile bırakma arasında yenilenince tıklama kayboluyordu); düğmeler yalnızca durum değişince gizlenip gösterilir.
- **Üretim dökümü (Görkem'in isteği, 2026-12-11):** üst çubuktaki kaynak kutusunun ipucu (`ResourceDisplay._make_custom_tooltip`,
  `UiText.production_tooltip`): araziler (sayı ve tür), ilhaklı vahalar, üretim binası, araştırma ağacı, Cami/Templum/Hof,
  hükümdar, kahraman (yüzdesiyle) ve haraç ayrı satırlarda, toplam; tüketilen kaynakta (tahıl) tüketim ve net. Veri
  `Economy.production_breakdown` (saf; `SOURCE_*` türleri, toplamı `production_per_hour`'la aynı; test eder).
- Sağ panel (`side_panel.gd`) ve seçim paneli içeriği `ScrollContainer`'da: panel ekranın altına kadar uzar, fazlası kaydırılır (`_fit_height`; sağ panel rehber kartı açılıp kapanınca da yeniden hesaplar).
- **Köy geçişi performansı (2026-12-06):** `EntityView` `state_loaded`'ı `_on_state_loaded` ile dinler (varsayılan tümüyle yeniden kurar); `MapView` aynı dünyada (tohum + kip imzası) haritayı yeniden kurmaz, yalnızca `_refresh_all` (225 karenin sıfırdan kurulması ~5 sn sürüyordu; köy geçişi ~0,3 sn).
- Boş alanları kaplayan tüm kaplar `mouse_filter = IGNORE`; yalnızca paneller tıklamayı yakalar, böylece dünya tıklamaları `_unhandled_input`'a ulaşır.
- HUD düğmeleri `focus_mode = NONE` (tıklanan düğme odak alıp Space'i yutmasın).
- Arayüz seçim değişikliğini `EventBus.selection_requested(kind, id)` ile ister; görünüm seçer ve `selection_changed` yayınlar.
- Türkçe büyük harf için `UiText.upper_tr` (`to_upper` "Keşif"i "KEŞIF" yapar).
- Türkçe metin yardımcıları `UiText`'te: sayı (`1.200`), süre, saat, `rate` (sıfırda işaretsiz), bina etkileri, engel nedenleri, sayı ekleri (`locative_suffix`: 3'te, `dative_suffix`: 2'ye), kelimeye bulunma eki (`with_locative`: Kışlada; isim tamlamalarında "n" kaynaştırmasını bilmez).
- `set_pressed_no_signal` düğme grubunu güncellemez; sekmeler `tab_strip.gd`'de tek tek ayarlanır.
- Sekme rozetleri: Raporlar okunmamış, Görevler alınabilir ödül (zincirde görünür olanlar), Ordu kahramanın dağıtılmamış puanı (`Hero.free_points`); sinyallerle ve en geç saniyede bir (`BADGE_INTERVAL_MS`) yenilenir.
- Seçim panelinin ana düğmesi (`İnşa et / Sıraya ekle / Gönder …`) `ACTION_MODE_BUTTON_PRESS`: basınca tetiklenir (panel sık yenilenip kayınca bırakınca tetiklenen tıklama kayboluyordu).
- **Tuzak:** `LineEdit.max_length`'i her yenilemede atama: metni yeniden yazar, imleci sıfırlar ve yazılanı bozar (kahraman adı yazılamıyordu); yalnızca değişince ata.
- Headless test ipucu: fare olayı denerken `get_viewport().push_input(event, true)` kullan (headless pencerenin ölçeği yanlış; `Input.parse_input_event` olayı iletmez).

## 5. Oyun tasarımı (prototipte çalışan kurallar)

Aşağıdaki sayılar prototiple aynıdır ve `data/` dosyalarına taşınacaktır. "Hız" = oyun hızı çarpanı.

### 5.1 Kaynaklar
- Dört kaynak: **Kereste (wood), Kil (clay), Demir (iron), Tahıl (crop)**.
- Başlangıç: her kaynaktan 750.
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

### 5.3 Nüfus ve tahıl tüketimi
- Nüfus = tüm alan seviyeleri + tüm bina seviyeleri toplamı.
- Saatlik tahıl tüketimi = (nüfus + ordu tüketimi) × hız. Net tahıl = tahıl üretimi − tüketim.
- **Açlık:** Tahıl 0'ın altına düşerse eksik miktar bir sayaçta birikir; her 60 birim açıkta köydeki en çok tahıl tüketen birlikten biri köyü terk eder.

### 5.4 Binalar (prototip binaları en fazla seviye 10)
Maliyet = taban × 1.5^mevcut_seviye (5'e yuvarlanır). Süre = taban_süre × 1.45^mevcut_seviye × 0.92^(Konak seviyesi) ÷ hız.

| Kimlik | Ad | Taban maliyet (ker/kil/dem/tah) | Taban süre | Gereksinim | Etki |
|---|---|---|---|---|---|
| konak | Merkez Konak | 70/40/60/20 | 260 sn | — (seviye 1 başlar) | İnşaat süresi × 0.92^seviye; her 3 seviyede 1 vaha ilhak ve 1 tabiiyet hakkı |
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
| cami | Cami (Roma'da Templum) | 300/320/220/180 | 500 sn | Konak 5 | Medeniyete göre (§4.38): Osmanlı bu köyden saldırı +%1, nüfus tüketimi −%2, piyade eğitimi −%2, sadakat toparlanması +%10 ve düşüşü −%3; Roma köy savunması +%1, iyileşme +%1, kahraman diriltme −%3 ve iyileşme +%3, üretim +%0,5 (hepsi seviye başına) |

Sonraki binalar prototipte yok (yol haritası 6, Onur'un onayladığı sayılar; Elçilik (2026-12-06) 2026-12-12'de kaldırıldı; Medrese Görkem'in, 2026-12-07; Cami Görkem'in, 2026-12-11).

- **İnşaat kuyruğu:** Aynı anda 1 arazi + 1 köy inşaatı (paralel). İptal edilince kaynakların tamamı iade edilir.

### 5.5 Birlikler
| Kimlik | Ad | Saldırı | Sav. piyade | Sav. atlı | Hız (kare/sa) | Taşıma | Tahıl/sa | Maliyet (ker/kil/dem/tah) | Süre | Kışla |
|---|---|---|---|---|---|---|---|---|---|---|
| mizrakci | Mızrakçı | 10 | 35 | 50 | 7 | 40 | 1 | 95/75/40/40 | 900 sn | 1 |
| gozcu | Gözcü (keşifçi) | 0 | 10 | 5 | 18 | 0 | 1 | 150/110/40/30 | 800 sn | 2 |
| kilic | Kılıç Ustası | 45 | 30 | 25 | 6 | 50 | 1 | 100/110/140/40 | 1300 sn | 3 |
| akinci | Akıncı (atlı) | 90 | 25 | 40 | 15 | 90 | 2 | 300/260/340/90 | 2300 sn | — (Ahır 1; prototipte Kışla 5) |
| gocer | Göçer (yeni köy) | 0 | 20 | 20 | 5 | 0 | 1 | 1500/1500/1500/1500 | 10800 sn | — (Konak 8) |
| subasi | Subaşı (fetih) | 40 | 50 | 40 | 4 | 0 | 4 | 1800/1600/1400/1800 | 14400 sn | — (Konak 10 + Kışla 5) |
| yeniceri | Yeniçeri (seçkin; Roma'da Praetorianus 55/80/60, hız 5; Vikinglerde Varang Muhafızı 80/50/40) | 70 | 60 | 45 | 6 | 40 | 2 | 400/300/450/150 | 3000 sn | — (Saray 1 + Silahhane 5) |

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
- **10 Eşkıya Obası:** Köye uzaklık ≥ 2, göl üzerinde değil. Seviye = sınırla(yuvarla(uzaklık/2.4 + rastgele·0.8), 1, 4). Birlikler: eşkıya 4 + 5·seviye + (0–3); seviye ≥ 3 ise okçu 3·seviye + (0–2). Başlangıç ganimeti her kaynaktan 260·seviye. Ganimet saatte seviye × 18 × hız artar, üst sınır 700·seviye.
- **6 Vaha:** Rastgele bir kaynak türü, seviye 1–3. Savunanlar: Sv1 kurt 5–8; Sv2 kurt 6 + domuz 4–6; Sv3 domuz 6 + ayı 3–4. Kendi kaynağından ganimet 400·seviye; saatte seviye × 30 × hız artar, üst sınır 900·seviye.
- Savunanları sıfırlanan oba/vaha, 6 saat ÷ hız sonra tam güçle yeniden dolar.
- **Yolculuk süresi** = uzaklık (Öklid) ÷ en yavaş birliğin hızı × 3600 ÷ hız (saniye). Dönüş aynı süre.
- **Keşif:** Yalnızca gözcülerden oluşan sefer. Hedefteki birlikleri ve ganimeti rapor eder. Hedefte gözcü varsa
  gözcüler savaş formülüyle karşılaşır (Görkem'in isteği, 2026-12-11; `core/Scouting`, `units.json › scout_power`
  10): gözleme gücü A > D ise keşif başarılı, saldıran gözcülerin (D/A)^1,5'i ve savunan gözcülerin hepsi düşer;
  değilse keşif başarısız, saldıran gözcülerin hepsi ve savunanların (A/D)^1,5'i düşer. Oyuncu köyünde kasabanın ve
  köydeki desteklerin gözcüleri savunur; savunana "X keşfi: köyün" raporu gider (`scout: true`). Gözcüsü olmayan hedef
  (obalar, vahalar) eskisi gibi kayıpsız görülür. **Rakiplerin gözcüleri (Görkem onayladı, 2026-12-11):**
  `rivals.json › troops`'a gözcü 2 + 2 × seviye (seviye 1'de 4, 3'te 8, 10'da 22; Roma Explorator, Viking Njósnari);
  keşfe karşı korurlar ve savunmaya katılırlar, saldırı ordusuna katılmazlar (`Rivals.army_for`). Testler `test_pvp.gd › test_scouts_duel_like_battle`,
  `test_scout_fails_against_stronger_watch`.
- **Nehirler** (§4.40): köprüsüz her geçiş yola +1,5 kare ekler; ordular daha kısaysa köprüden dolanır; nehre köy
  kurulmaz.
- **Yağma:** Savaş sonrası hayatta kalanların taşıma kapasitesi kadar ganimet, hedefteki kaynaklardan orantılı alınır.
- **Vaha ilhakı:** Vahanın savunanları sıfırsa, kahraman (Bey) oraya gidince ilhak edilir (Görkem'in kararı, 2026-12-11; tıklamayla ilhak kaldırıldı). İlhak hakkı = taban(Konak seviyesi / 3). İlhak edilen vaha kendi kaynağının üretimine +%25 verir ve bir daha dolmaz.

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
- **Sekmeler:** Araziler, Köy, Harita, Ordu, Kahraman, Raporlar, Görevler, İstatistikler (+ Ayarlar).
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

**`docs/OYUN_PLANI.md`** (yeni oturumda HANDOFF'tan sonra okunur): oyun modu **Zafer Puanı** (bölgeler, bölge merkezinin sahibi günlük ZP toplar, ZP köyde birikir, köyü alan ZP'yi alır, tur sonunda en çok ZP kazanır); tur ×1'de ~1 ay, arkadaşlarla ×2 sunucuda ~2 hafta; zevk unsurları unvanlar + kilitler ve sıralama; önce tek oyunculu oyun biter, sonra sürekli açık sunucuda çok oyunculu deneme. Sıra: (1) birden çok köy + fetih → (2) bölgeler + ZP → (3) unvanlar → (4) sıralama → (5) tempo/denge → (6) bitmiş oyun hissi → (7) çok oyunculu sunucu.

## 8. Şu anki durum

- Web prototipi tamamlandı ve Onur tarafından beğenildi.
- Godot 4.7.2 kuruldu, proje oluşturuldu, git deposu açıldı (`main` dalı).
- **Faz 1 tamamlandı.** Adımlar:
  1. ✅ İskelet: klasör yapısı, `project.godot` ayarları, boş autoload'lar, `main.tscn`
  2. ✅ Veri: `data/*.json` + `GameData` yükleme/doğrulama + test çalıştırıcı
  3. ✅ Durum ve zaman: `GameState`, `GameClock`, çevrimdışı ilerleme, `SaveSystem`, headless testler
  4. ✅ Köy ekranı: izometrik kamera, arsalar, yer tutucu bloklar, seçim
  5. ✅ Arayüz ve inşaat: üst çubuk, sekmeler, seçim paneli, inşaat kuyruğu, bildirimler, `Theme`
- **Faz 2 tamamlandı:** EntityView + görünüm geçişi, Araziler görünümü (18 altıgen alan), seçim panelinde alanlar (üretim şimdi/sonra), sağ panelde üretim özeti. Kararlar (Onur): ayrı 3B görünüm, her görünüm kendi kamerası, seçim solda + özet sağda.
- **Faz 3 tamamlandı:** birlik verisi, eğitim kuralları ve kuyruğu, ordu tüketimi, kayıt v2 + göç, Kışla panelinden eğitim, Ordu sayfası (birlik kartları), sağ panelde eğitim kuyruğu ve köydeki ordu. Kararlar (Onur, son hali): Ordu sekmesi yalnızca arayüz paneli (3B sahne denendi, beğenilmedi, kaldırıldı); eğitim Kışla seçilince panelden, her birlik bir satır; Ordu sayfasında birlik kartları + özet; açlık Faz 5'te.
- **Faz 4 tamamlandı:** dünya çekirdeği (prototiple birebir harita üretimi), savaş, seferler (keşif, yağma, dönüş, ganimet), vaha ilhakı ve bonusu, kayıt v3 + göç, 3B harita, sefer gönderme, yoldaki seferler, Raporlar sayfası. Kararlar (Onur): 3B kare ızgara; seferler haritada işaret + sağ panel; Raporlar sayfa sekmesi; sefer gönderme seçim panelinden.
- **Faz 5 tamamlandı — prototipin birebir karşılığı hazır:** eşkıya baskınları (gerçek zamanlı, uyarı şeridi, haritada eşkıya sancağı, savunma raporu, sığınak), açlık, pazar takası (Pazar panelinde), görevler (sayfa + rozet, koşullar veriden), ayarlar (köy adı, hız, baskın aç/kapa, onaylı yeni oyun), kayıt v4 + göç. Kararlar (Onur): Görevler sayfa sekmesi + rozet; Ayarlar üst çubuktan sayfa; takas Pazar seçilince panelden; baskın için şerit + haritada eşkıyalar.
- **Devir notu:** `docs/HANDOFF.md` (mimari özeti, öğrenilen tuzaklar, açık konuların planı). Yeni oturumda CLAUDE.md'den sonra okunur.
- **Yol haritası 6 — temalı binalar seçildi (Onur).** Adım 1 ✅ üretim binaları (Değirmen, Hızarhane, Kiremithane, Dökümhane) + arazi gereksinimi. Adım 2 ✅ Hamam (iyileşme). Adım 3 ✅ Ahır (paralel eğitim, atlı tüketimi). Adım 4 ✅ Silahhane (donanım araştırması, kayıt v5). Ayrıntı §4.16.
- **Vali tamamlandı (Onur'un isteği, p2w karşıtı):** ücretsiz vali, köy + arazi sıraları, katı sıra, kaynak yetince otomatik başlatma (çevrimdışı dahil), kayıt v6. Ayrıntı §4.17.
- **Kahraman tamamlandı (yol haritası 6, Onur seçti):** çekirdek (kayıt v7), maceralar (kayıt v8), arayüz. Ayrıntı §4.18.
- **Stil (Onur'un isteği):** önce Merkez Konak denendi, beğenildi; ardından tüm köy binaları low-poly model, 3 aşama, ortak temel `BuildingModel`. Ayrıntı §4.19. Araziler de low-poly (4 aşama, §4.19), ortadaki köy altıgeni köyün minyatürü; harita kareleri de low-poly.
- **Köy yaşamı (Onur'un isteği):** yürüyen köylüler (nüfusa göre) ve surda nöbetçiler (köydeki birliklere göre). Ayrıntı §4.20.
- **Test aracı:** Ayarlar › "Tüm hammaddeleri doldur" (`balance.test_tools`; 2026-12-05 arkadaşlara dağıtım için false yapıldı, kendi denemen için geçici true).
- **Sıradaki iş (Onur seçti, 2026-09-30): görsel temizlik turu** — (1) ✅ animasyon hataları (köy yaşamı, §4.20; Onur'un Godot'da gördüğü başka hata varsa eklenecek), (2) ✅ Araziler'in ortasındaki köy altıgenine low-poly minyatür köy (§4.19), (3) ✅ harita karelerine low-poly stil (§4.19), (4) ✅ küçük arayüz pürüzleri (Ayarlar'da baskın düğmesi `GhostButton` + "Açık/Kapalı" yazısı duruma göre; harita etiketleri iki satır "Ad / Sv N", biraz küçük; arazi/harita tıklama alanı levha + çekirdek; Sur panelinde "Sonraki baskın" canlı geri sayım). **Görsel temizlik turu tamamlandı.**
- **Rakip beylikler (Onur seçti, 2026-09-30):** Adım 1 (haritada var olur, büyür; keşif/yağma) ✅ çekirdek (kayıt v9) + arayüz (§4.21) → Adım 2 uyarılı saldırılar ✅ (kayıt v10) → Adım 3 tabi etme + haraç ✅ (kayıt v11). Rakip beylikler tamamlandı.
- **Köy yaşamı 3. tur ✅** (oturanlar, yük taşıyanlar, pazar; §4.20). Ardından Onur animasyon işini iptal etti; köy yaşamı veriden kapatıldı.
- **Birden çok köy, adım 1 ✅ çekirdek ayrımı (kayıt v12), adım 2 ✅ konumlu seferler + Takviye (kayıt v13), adım 3 ✅ Göçer, köy kurma, köy seçici (kayıt v14), adım 4 ✅ fetih: Subaşı + sadakat, rakip beylik köye dönüşür (kayıt v15; §4.22).** Oyun planı adım 1 tamamlandı.
- **Oyun planı adım 2 ✅ bölgeler + Zafer Puanı** (kayıt v16; §4.23).
- **Oyun planı adım 3 ✅ unvanlar ve kilitler** (kayıt v17; §4.24).
- **Oyun planı adım 4 ✅ sıralama ve rekabet** (kayıt v18; §4.25).
- **Oyun planı adım 5 tempo/denge: 1. tur ✅** (üretim ×2, depo tavanı, baskınlar oyun saatiyle ve sınırlı; ölçüm aracı `tools/tempo_sim.gd`) **ve 2. tur ✅** (rakip büyümesi 18 sa, Göçer Konak 8; §4.26). 
- **Oyun planı adım 6 ✅ bitmiş oyun hissi** (kayıt v19; §4.27): görevler q11–q17, rehber kartı, açılış ekranı, Nasıl Oynanır, tur sonu penceresi. Test araçları Onur denemeyi bitirince kapatılacak. Test araçları Onur denemeyi bitirince kapatılacak.
- **Oyun planı adım 7 — çok oyunculu sunucu: tasarım onaylandı** (`docs/TASARIM_COK_OYUNCULU.md`, 2026-12-05): yetkili Godot headless sunucu + WebSocket, istemci aynı oyun (çevrimiçi kip, yerel tahmin), dünya/oyuncu ayrımı (bağlam oyuncu, `PlayerState`), 2–6 oyuncu + 6 yapay zekâ beyliği, 25×25 harita, davet kodu ile giriş, keşif/yağma/başkent dışı fetih, başlangıç koruması 3 oyun günü, ×2 hız; ilk deneme Onur'un bilgisayarı + Tailscale. Adım 1 ✅ durum ayrımı (kayıt v20), adım 2 ✅ komut katmanı, adım 3 ✅ sunucu çekirdeği + istemci çevrimiçi kipi (§4.28; kullanım `docs/SUNUCU.md`). Adım 4 oyuncular arası kurallar sürüyor: 4a ✅ büyük harita + doğma halkası (kayıt v21), 4b ✅ haritada diğer oyuncular, 4c ✅ oyuncu keşfi/yağması + başlangıç koruması (kayıt v22), 4d ✅ sadakat + başkent dışı fetih (kayıt v23), 4e ✅ uçtan uca deneme — adım 4 tamamlandı. Adım 5 yayına alma: hazırlık ✅ (`--server`, dışa aktarma ön ayarı, sunucu yönetimi, SUNUCU.md); Windows exe üretildi ve denendi; kalan `test_tools: false` + yeniden dışa aktarma + arkadaşlarla deneme (Onur).
- Oyun planı §7.1, adım 1 — birden çok köy + fetih. Tasarım onaylandı: `docs/TASARIM_COKLU_KOY.md` (Göçer ile yeni köy, Subaşı + sadakat ile fetih, fethedilen köyde Konak ve Sur 1 düşer, başkent fethedilemez, kervan sonra, donanım oyuncuya ait; 4 uygulama adımı, ilki çekirdek ayrımı + kayıt v12). Tempo/denge planın 5. adımı. Eski not — **denge turu, öncelik tempo (Onur, 2026-09-30).** Hedef: ×1 hızda köyün büyük ölçüde tamamlanması (binalar ve araziler üst seviyelere yakın, rakipler tabi edilebilir) **~1 ay**; Onur gerçek oyunda **×10** oynamayı düşünüyor. Analizde bulunan kesin sorunlar: Silahhane 8'de, Hamam ve Ahır 9'da takılıyor (tek kaynak maliyeti en büyük depo kapasitesi 11.800'ü aşıyor); eşkıya baskınları sınırsız büyüyor (her baskın +3 eşkıya). Onur'un kaydında: tüm kaynaklar depoda dolu, 18 alanın 11'i seviye 0 (fark etmemiş), ordu 10 Mızrakçı. Sayılar Onur'a önerilecek, kendiliğinden değiştirilmeyecek.
- **Elçilik ve ittifaklar tamamlandı (Görkem'in isteği, 2026-12-06; §4.30, `docs/TASARIM_ITTIFAK.md`):** Elçilik binası (tabiiyet hakkı Konak'tan taşındı), ittifak kurma/davet/ayrılma, müttefike sefer yasağı, destek birlikleri, ittifakın birlikte kazanması, İttifaklar sekmesi, müttefik raporları (kayıt v24–v25). Kalan: yeni sürüm (dışa aktar + `tools/paketle.py`) ve arkadaşlarla gerçek deneme.
- **Elçilik kaldırıldı, takım modları geldi (Görkem'in isteği, 2026-12-12; §4.45):** çevrimiçi oyunda Herkes tek / 2'ye 2 / 3'e 3, oyuncu katılırken takımını seçer, takım arkadaşları yan yana başlar; tabiiyet hakkı Konak'ta; kayıt v42. 607 test ve ağ denemesi geçti; oyunun içinde gözle denenmedi (yalnızca kurulum formu ayrı pencerede çizildi). Push edilmedi.
- **Yapay zekâ oyuncular (Görkem'in isteği, 2026-12-12; §4.46):** "Oyun kur" ekranında, yalnızca test araçları açıkken; valinin kurallarıyla gelişir, rakip oyunculara saldırır, takım arkadaşına destek yollar. `test_tools` v0.8.0 için false.
- **Medrese ve araştırma ağacı tamamlandı (Görkem'in isteği, 2026-12-07; §4.33, `docs/TASARIM_MEDRESE.md`):** Medrese binası (low-poly 3 aşama, 6 görev), 19 düğümlü 3 dallı 3 kademeli ağaç, 17 etki türü oyun kurallarına bağlı, ağaç sayfası (kayıt v30). Kalan: Görkem'in oyunda denemesi, yeni sürüm.
- **Medeniyetler (Görkem'in isteği, 2026-12-08; §4.35):** adım 1 çekirdek ✅ (kayıt v36), adım 2 seçim ve adlar ✅, adım 3 Roma
  rakipleri ✅ (kayıt v37), Roma unvanları/köy adları/simgeleri/kahraman çizimi ✅, tüm Gemini görselleri ✅ (karakterler,
  amblemler, 16 Roma bina resmi), 16 Roma binasının 3B modeli ✅. **v0.5.0 olarak yayınlandı (2026-12-09,
  GitHub Release).** Kalan: Görkem'in ve arkadaşlarının oyunda denemesi.
- **v0.6.0 yayınlandı (2026-12-10, GitHub Release):** yürüyen eşkıya baskınları ve yolda karşılaşma, kahramanın
  Gemini teçhizat katmanları, kayıtlı oyunlar, fethin köy hakkı istememesi (kayıt v38). Osmanlı bina
  çizimleri geldi (2026-12-10, Gemini §8): `tools/bina_resimleri.py osm_<bina>` → `assets/buildings/osmanli/`
  (`osm` → `osmanli`), visuals.json'daki Osmanlı (varsayılan) kurallarında `params.image`; 16 binanın hepsinde
  aşama resmi. 16 Osmanlı binasının 3B modeli de çizimlere göre yenilendi (§4.19 sonu); köyde ortam efektleri
  (§4.36).
- **Başlangıç menüsü: tam ekran medeniyet seçimi (Görkem'in isteği, 2026-12-11; §4.41).** Push edilmedi.
- **Haritada kurallı nehirler (Görkem'in kararları, 2026-12-11; §4.40):** kayıt v40. Hareketli su ve Köy/Araziler
  çevresindeki görsel nehir de eklendi (§4.36). Push edilmedi.
- **Saray, seçkin askerler, hükümdarlar (Görkem'in isteği, 2026-12-11; §4.39):** kayıt v39; Gemini §12 bekleniyor.
  Push edilmedi.
- **Şehir görünümü ve Cami (Görkem'in isteği, 2026-12-11; §4.38):** kalan 11 Osmanlı binasının temiz çizimleri
  oyunda; köy şehre benzedi (taş sokaklar, meydan, sur içi toprak ve ağaçlar); Cami/Templum binası geçici 3B modelle.
  Cami/Templum güçlendirmeleri oyunda. Gemini §11–§12 geldi: Cami ve Saray köyde 2B, mahalle evleri nüfusla
  çoğalıyor, hükümdar portreleri oyunda. Push edilmedi.
- **v0.7.0 yayınlandı (2026-12-11 gece, GitHub Release; kayıt v41):** v0.6.0'dan beri her şey (dört medeniyet,
  İbadethane, Saray ve hükümdarlar, tek havuz vali sırası, nehirler, gözcü karşılaşması, Gemini Osmanlı köyü, şehir
  görünümü, sur ayrıntıları). Kalan: arkadaşlarla deneme; Japonya'nın binaları ve Bushō'nun teçhizatı (Gemini).
- **v0.8.0 yayınlandı (2026-12-12 akşam, GitHub Release; kayıt v42):** takımlar ve oyun öncesi lobi, haritada belirgin oyuncular ve bölgeler, Japonya'nın çizimleri, Gemini çizimlerine göre yeni araziler, çevrimiçi kasma düzeltmeleri. `test_tools` false (YZ oyuncu yalnızca test araçlarıyla). Kalan: arkadaşlarla deneme.
- **v0.8.1 yayınlandı (2026-12-13; kayıt v42, veri aynı):** v0.8.0'da temizlenmiş oba varıştan önce dolarken baskın sonsuz döngüye girip sunucuyu donduruyordu (`Raids.departure_time`/`tick`); bağlanma zaman aşımı 25 sn, oyunda sunucu sessizliği uyarısı 30 sn.
- **Feodal Japonya (Görkem'in isteği, 2026-12-11; §4.43):** ayrı dalda başladı, Görkem'in isteğiyle main'e birleşti (dal silindi); adım 1 (çekirdek, adlar, geçici görseller) ✅, adım 2 (harita karesi, köy minyatürü) ✅, adım 3 (sur, sokaklar, simgeler) ✅, adım 4 (Gemini §15 prompt'ları) ✅, adım 5 çizimler ✅ (2026-12-12: Bushō'nun teçhizatı ve 16 bina; binalar tek aşama, üç aşamada aynı çizim).
- **2026-12-11 gece (Görkem'in istekleri; özet `docs/HANDOFF.md` başında):** valinin "Sen yokken" penceresi, görevlerde
  Araştırma sekmesi, köy emri eşiği düzeltmesi, sağ panel taşması, **vali sırası tek havuz + araştırma/donanım/
  güçlendirme/asker sırası**, mahalleli köy yerleşimi ve bağlı yollar, tur bitince saldırıların kesilmesi ve yeni tur
  sonu penceresi. 608 test; oyunda gözle denenmedi. **7 commit push edilmedi (`1d41ec1`…); sıradaki sürüm v0.7.0.**
- **Vikingler (Görkem'in isteği, 2026-12-11; §4.42):** üçüncü medeniyet; birlikler, hükümdarlar, Hof, Viking
  yurtları, simgeler, harita karesi, Gemini karakterleri ve 17 binanın 2B çizimi oyunda. Ayrı dalda yapıldı,
  2026-12-11'de main'e birleştirildi. Push edilmedi.
- **2026-12-11 akşamı (Görkem'in istekleri; özet `docs/HANDOFF.md` başında):** göller ve akan nehir (harita), şehir
  görünümü medeniyete göre, üretim dökümü ipucu, ibadethane güçlendirmeleri araştırılır ve tüm hükümdarlar (**kayıt
  v41**), Genel Bakış'ta tüm medeniyetler + hükümdar/kahraman sayfaları, köy emri eşiği, baskın ordusu obadan, elle
  kervan, vaha kahramanla ilhak, medeniyet bayrakları, gözcü karşılaşması ve rakip gözcüleri, arazi için Gemini §14
  prompt'ları. 590 test; oyunda gözle denenmedi. **Push edilmedi (v0.6.0'dan beri 45 commit); sıradaki sürüm v0.7.0.**
- **Oyun kurulum ekranı tamamlandı (Görkem'in isteği, 2026-12-08; §4.34):** yeni oyunda mod/hız/harita (15/25/51),
  oyunun içinden çevrimiçi oyun kurma (sunucuyu başlatır, davet kodları ve adresler), 51×51 harita performansı
  (kayıt v35). **v0.4.0 olarak yayınlandı (2026-12-08, GitHub Release).** Kalan: Görkem'in oyunda denemesi.
- Mobil uyarlama şimdilik planda yok.
- Açık notlar:
  - Prototip fontları (Alegreya SC/Sans, IBM Plex Mono) eklenmedi; varsayılan font kullanılıyor.
