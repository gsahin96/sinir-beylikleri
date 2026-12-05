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
3. **Önce oynanış, sonra grafik:** Başta greybox'tı. Onur'un isteğiyle (2026-09-29) Godot içinde kodla kurulan **low-poly, düz renkli** modellere geçildi (§4.19); köy yaşamı eklendi (§4.20). Yeni görsel/sanat işine yine Onur istemeden başlama; istenirse aynı stil ve kalıpla devam et. **Onur'un kararı (2026-09-30): animasyon/görsel işler oyunun bitmesini geciktirdiği için iptal; köy yaşamı kapatıldı (`visuals.json › village_life.params.enabled: false`, kod duruyor). Öncelik oyunu baştan sona bitirmek, sonra arkadaşlarla çok oyunculu deneme.**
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
- Köy içi bina arsası: 4 × 4 m. Köy alanı 48 × 36 m (üretim binalarıyla 40 × 30'dan büyütüldü; sur elipsi 21 × 14,5 m).
- Kaynak alanları: altıgen, köşeden köşeye 4 m (pointy-top), iki halka (6 + 12 = 18 alan), merkezde köy altıgeni.
- Dünya haritası: 15 × 15 kare, her kare 4 × 4 m; oyuncu köyü (0,0) merkezde, koordinatlar −7..7.

### 4.5 Zaman ve simülasyon
- Tüm zamanlar **Unix zaman damgası** (saniye, float) olarak tutulur: `Time.get_unix_time_from_system()`.
- Simülasyon kare hızından bağımsızdır. `GameClock` belirli aralıklarla (ör. 4 kez/sn) `advance(now)` çağırır.
- **Çevrimdışı ilerleme:** Oyun açıldığında kayıttaki `last` zamanından şimdiye kadar geçen süre hesaplanır (üretim, inşaat, eğitim, seferler, baskınlar).
- **Oyun hızı** çarpanı (×1, ×10, ×25, ×100; varsayılan ×25) üretime, inşaat/eğitim/yolculuk sürelerine ve NPC büyümesine uygulanır. Baskın aralığı da oyun saatidir (tempo turu, 2026-12-05; önceden gerçek dakika); en az aralık, uyarı ve aç/kapa süreleri gerçek zamandır.

### 4.6 Kayıt
- `user://save.json`, içinde `version` alanı. Sürüm değişince eski kayıtlar bir **göç (migration) fonksiyonu** ile güncellenir, silinmez.
- Otomatik kayıt: her 3 saniyede bir, ayrıca kapanışta (`NOTIFICATION_WM_CLOSE_REQUEST`).
- Harita üretimi için kayıtta `seed` tutulur; arazi tipleri seed'den yeniden hesaplanır, obalar/vahalar ise kayıtta saklanır.

### 4.7 Önerilen klasör yapısı
```
project.godot
CLAUDE.md
reference/            web prototipi (sadece referans, oyuna dahil değil)
data/                 JSON veri dosyaları (buildings, fields, units, quests, balance, visuals, world, raids, hero, rivals, victory)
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
tools/                geliştirme araçları (oyuna dahil değil): tempo_sim.gd (tempo ölçümü, §4.26), net_smoke.gd (ağ denemesi)
```
Autoload'lar: `EventBus` (sinyaller), `GameData` (JSON yükleme/doğrulama), `GameState` (tek durum nesnesi + komutlar), `GameClock` (zaman ve advance), `SaveSystem`.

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
- Kayıt biçimi değişirse: `SaveCodec.CURRENT_VERSION` artırılır ve `_migrate_step`'e bir dal eklenir.

### 4.11 3B görünümler (uygulandı)
- **`EntityView`** (`scripts/world/entity_view.gd`): tüm varlık görünümlerinin temeli. visuals.json'a göre sahneleri yerleştirir, `apply_visual` ile günceller, tıklamayla seçer, Space/Esc'yi işler. Alt sınıflar `_selection_kind, _entity_ids, _entity_position, _visual_entity, _entity_level, _entity_info, _request_upgrade, _build_static, _on_entity_clicked` uygular.
- **Sekme geçişi:** İki tür sekme var. (1) 3B görünümler (`Main._views`: `fields`, `village`, `map`): her birinin kendi `IsoCamera`'sı var (kaydırma/yakınlık konumunu hatırlar); etkin olmayan `visible = false` + `PROCESS_MODE_DISABLED` (çarpışma kutuları fizikten çıkar). (2) Arayüz sayfaları (`Main.PAGE_TABS`: `army`, `reports`, `quests`, `settings` — `settings` sekme değil, üst çubuktaki Ayarlar düğmesiyle açılır): son 3B görünüm arkada görünür kalır ama `EntityView.set_paused(true)` ile girdiye kapanır, `PageBackdrop` karartır ve boş alan tıklamalarını keser. `main.gd` `EventBus.view_requested` ile geçer (`""` = son 3B görünüme dön), `view_changed` yayınlar; geçişte seçim kaldırılır. Sayfalar Esc/× ile kapanır. Açılış görünümü `fields` (prototip gibi).
- **Araziler** (`fields_view.gd/tscn`): kimlikler alan sırası (`"0".."17"`), yerleşim `data/fields_layout.json` + `HexLayout` (sivri tepeli, prototipteki halka sırası). Ortadaki köy altıgeni köyün minyatürüdür (`village_hex_model`, §4.19) ve tıklanınca Köy'e geçer (`VillageHex` düğümünde `entity_id = "village"`). Model: `<tür>_field_model` (§4.19; eski yer tutucu `field_hex.tscn`).
- **Köy** (`village_view.gd/tscn`): zemin, yollar, binalar. Konumlar `data/village_layout.json`'dan (her binanın arsası; Sur'un arsası surun merkezi).
- **Harita** (`map_view.gd/tscn`): 15×15 kare, kimlik `"x,y"`, dünyada `(x × kare, 0, y × kare)`. Tüm kareler tek görsel varlık `map_tile` (visuals.json; low-poly `map_tile_model`, §4.19; eski yer tutucu `placeholders/map_tile.tscn`). Yoldaki seferler ilerleyen sancaklar (kodda çizilir, seçilemez). `GameDb.VIEW_ENTITY_IDS` visuals.json'daki bina/arazi dışı varlıkları listeler.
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
- "Kaç birlik?" alanları (SpinBox) yazarken kısayolları yutar; `IsoCamera` dünyaya tıklanınca `gui_release_focus()` çağırır.

### 4.14 Harita, seferler ve raporlar (uygulandı)
- `data/world.json` → `WorldDef` + `SiteRulesDef` (camps/oases): yarıçap, arazi türleri ve gürültü eşikleri, oba/vaha sayısı, seviye formülü, birlikler (`base + per_level·seviye + rastgele(0..random−1)`, `min_level/max_level`), ganimet başlangıç/büyüme/üst sınır, yeniden dolma, vaha bonusu, `max_reports`. Savaş kayıp üssü `balance.json › combat_loss_exponent`. Vaha ilhak hakkı bina etkisi `annex_levels_per_slot` (Konak: 3).
- `core/SeededRandom`: prototipin mulberry32 / hash2 / değer gürültüsü, JavaScript 32 bit aritmetiği birebir. `World.terrain` ve `World.generate_sites` prototiple aynı çıktıyı verir; `tests/fixtures/prototype_world.js` (Node) prototip kodunu çalıştırıp `prototype_world.json` üretir, `test_world.gd` karşılaştırır. Kurallar değişirse fixture da yeniden üretilmeli.
- `MapSite` (oba/vaha: seviye, birlikler, ganimet, `respawn_at`, `intel`, `annexed`), `World` (büyüme `update_site`, `schedule_respawn`, ilhak, `production_bonus`), `Combat` (savaş, kayıplar, ganimet, taşıma), `Expedition` + `Expeditions` (gönderme, yol süresi, varış: keşif/yağma, dönüş, raporlar).
- Arazi kayıtta tutulmaz, `map_seed`'den hesaplanır; yerler, seferler, raporlar, işaretler (`flags.scouted`, `flags.camp_won` — Faz 5 görevleri için) ve `next_id` kayıttadır (kayıt v3; v2'den göçte yerler tohumdan üretilir).
- Sefer varışları `Simulation` olayıdır (`EVENT_EXPEDITION`); seferdeki birlikler tüketime, ilhaklı vahalar üretime dahildir.
- Komutlar: `GameState.request_send(type, x, y, troops)`, `request_annex(x, y)`, `request_mark_reports_read()`. Sinyaller: `moves_changed`, `sites_changed`, `reports_changed`.
- Arayüz: harita karesi seçilince seçim paneli (yer, son keşif bilgisi, ilhak, `SendTroops`), sağ panelde Yoldaki seferler, Raporlar sayfası (`reports_page.gd`: liste + ayrıntı; açılınca okundu sayılır, sekmede okunmamış rozeti). Rapor türü `defense` (baskın) Faz 5 için hazır.
- Arayüz durumu değiştirmez: panel yer bilgisini yalnızca okur (`World.update_site` yalnızca çekirdek/komutlarda).

### 4.15 Baskınlar, açlık, pazar, görevler, ayarlar (uygulandı)
- `data/raids.json` → `RaidsDef`; `core/Raids`. Aralıklar OYUN saatidir (`first_after_hours`, `interval_hours` + rastgele `interval_random_hours`, ÷ hız; `Raids.first_delay`, `Raids.interval`); `min_gap_minutes`, uyarı ve aç/kapa gerçek dakika/saniye. Saldıranlar `adet = taban(base + per_raid·min(baskın_sayısı, max_raid_count) + nüfus/population_divisor)`, `min_raid`'den itibaren. Savunma: köydeki birlikler, sabit = `village_base_defense` + Σ `defense.flat_per_level`·seviye, bonus = 1 + Σ `defense.bonus_per_level`·seviye; çalınabilir = kaynak − Σ `hide_by_level` (Sığınak). Aralıktaki rastgelelik kayıtta saklanan tohumlu üreteçle (`raid_rng`). Çevrimdışı dönüşte en fazla bir baskın (sonraki en az `min_gap_minutes` sonra). Baskınlar `Simulation` olayıdır (`EVENT_RAID`); savunma raporu `REPORT_DEFENSE`.
- Açlık: `Economy.accumulate` tüketilen kaynak eksiye düşerse açığı `starvation`'a ekler; her `balance.starvation_deficit_per_desertion` birimde köydeki birim başına en çok tüketen birlikten biri köyü terk eder (`EVENT_DESERTION`).
- `core/Market`: oran `trade_rate` etkisinden; Pazar seçilince seçim panelinde `TradeBox` (depoya sığmayacaksa uyarır).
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
- **Hamam:** etki `heal_per_level` (0,03). `Combat.heal_ratio` = Σ değer × seviye (en fazla 1), `Combat.healed` = kayıp × oran, en yakın tam sayı (kayıplar gibi). Yalnızca oyuncunun kazandığı savaşta: yağma zaferinde iyileşenler sağ kalanlarla döner ama **ganimet taşımaz** (ganimet sağ kalanlardan hesaplanır); baskın püskürtülünce köyde kalır. Rapora `healed` alanı eklendi (raporun `lost`/`defender_losses` alanı savaşta düşenlerdir); Raporlar sayfasında "İyileşen" sütunu, bildirimde "· N asker iyileşti". Kayıt sürümü değişmedi (eski raporlarda alan yok, `.get` ile okunur).
- **Ahır:** Kışla 5 ister; Akıncı `requires: {ahir: 1}` → Ahır'da eğitilir. Etkiler: `training_time_factor` 0,9 ve yeni `cavalry_upkeep_reduction` 0,03 (`Economy.unit_upkeep`: atlı tüketimi × (1 − Σ değer × seviye), en az 0; ordu tüketimi artık `float`, arayüzde `UiText.decimal`).
- **Eğitim, binaya özel (Onur'un kararı):** `Training.time_factor(db, s, unit_id)` yalnızca birliğin eğitildiği binanın çarpanını kullanır (Kışla Akıncıyı hızlandırmaz). Her eğitim binasının **kendi paralel sırası** var: siparişler yine tek dizide (`s.training_queue`), bir binanın sırası o binadaki siparişlerin dizideki sırası. `queue_for`, `is_active`, `next_batch`; `next_delivery_time(db, s)` ve `deliver_next(db, s)` en erken etkin siparişi işler. Kayıt biçimi değişmedi. Sağ panelde her siparişte bina adı; her binanın etkin siparişinde ilerleme çubuğu.
- **Silahhane (Onur'un kararları):** birlik başına tek donanım seviyesi (saldırı + iki savunma birlikte), %2/seviye, en fazla 10; seviye ≤ Silahhane seviyesi; aynı anda tek araştırma (inşaat/eğitimle paralel), iptalde tam iade; her savaşta geçerli (yağmada saldırı, baskında savunma; Gözcü dahil). Kurallar binanın `unit_upgrades` etkisinde (`per_level, max_level, cost_multiplier 3, cost_growth 1,3, time_multiplier 2, time_growth 1,3`; en fazla bir binada). Maliyet = birlik maliyeti × 3 × 1,3^seviye (5'e yuvarlanır), süre = eğitim süresi × 2 × 1,3^seviye ÷ hız (Konak çarpanı yok).
- Kod: `core/Research` + `ResearchJob`; `GameStateData.unit_levels` (tüm oyuncu birimleri) ve `research` (tek iş veya null). `Combat.fight(..., attacker_factors, defender_factors)` birim başına güç çarpanı alır; `Expeditions.arrive` ve `Raids.resolve` `Research.factors` verir (NPC'ler 1). Olay `Simulation.EVENT_RESEARCH_FINISHED`; komutlar `GameState.request_research(unit_id)`, `request_cancel_research()`; sinyal `research_changed`. Kayıt **v5** (`unit_levels`, `research`); v4'ten göçte seviyeler 0, geçersiz araştırmanın bedeli iade edilir.
- Arayüz: araştırma binası (`unit_upgrades`) seçilince seçim panelinde "BİRLİK GÜÇLENDİR": her oyuncu birliği için `ResearchRow` (donanım seviyesi ve bonus, maliyet, süre, "Seviye N'e güçlendir", kapalıysa nedeni; araştırılan birlikte "Araştırılıyor", başka biri araştırılırken satır kısalır). Sağ panelde "ARAŞTIRMA" (bina inşa edildiyse): `QueueCard` artık genel zamanlı iş kartı (`show_job` inşaat, `show_research` araştırma, `set_texts`). Ordu sayfasında `UnitCard` saldırı/savunmayı donanımlı gösterir (yeşil) + "Donanım" satırı.

### 4.17 Vali (uygulandı)
- **İlke (Onur):** oyun p2w olmayacak; hiçbir şey parayla hızlandırılamaz. Vali, oyuncu yokken (uyurken) köyü onun belirlediği sırayla geliştirir.
- **Kurallar (Onur'un kararları):** vali **ücretsiz**, oyunun başından Merkez Konak panelinden atanır ("Vali ata" / "Valiyi görevden al"; görevden alınca sıra silinir). Hem **köy hem arazi** yuvasını yönetir, her yuvanın ayrı sırası vardır. **Katı sıra:** yalnızca sıra başı denenir; o bekliyorsa (kaynak, kapasite, gereksinim) arkası da bekler. Sıra uzunluğu yuva başına `2 + taban(Konak / 2)` (Konak 1'de 2, 10'da 7). Kaynak ayrılmaz; bedel iş başlarken ödenir. En yüksek seviyeye ulaşmış iş sıradan düşer.
- Veri: Konak'ın etkisi `governor_plan: {base: 2, levels_per_slot: 2}` (en fazla bir binada; valinin atandığı binayı da belirler).
- Kod: `core/Governor` + `PlanItem` (yuva + bina kimliği veya alan sırası; hedef seviye saklanmaz, `Governor.target_level` sıradaki konumdan hesaplar). `GameStateData.governor` + `plan`. Sıraya ekleme `check_add`: gereksinimler sıra bitince ulaşılacak seviyelere göre (`projected_level`, `projected_unmet`), ör. Konak 3 sıradaysa Kışla eklenebilir; arazi sırası bina gereksinimini de karşılayabilir.
- Simülasyon: `Governor.next_action_time` — boş yuvanın sıra başı hemen başlayabiliyorsa `s.last`, kaynak bekliyorsa `net_per_hour`'dan yeteceği an (`seconds_until_affordable`), yoksa INF. Olay `Simulation.EVENT_GOVERNOR` (`Governor.act`: `started` / `dropped`). Çevrimdışı ilerlemede de işler tam o anda başlar. Kayan nokta payı `AFFORD_EPSILON` (0,01).
- Komut: `GameState.request_upgrade_field/building` önce hemen başlatmayı dener; başlayamazsa (kuyruk dolu, kaynak/kapasite/gereksinim) ve vali varsa sıraya ekler (Space de aynı yolu kullanır). `request_appoint_governor`, `request_dismiss_governor`, `request_remove_plan_item(slot, index)`; sinyal `governor_changed`. "Sen yokken" özetinde valinin başlattığı inşaatlar.
- Arayüz: seçim panelinde sıraya ekleme kipinde düğme "Sıraya ekle → seviye N · Space", maliyet/süre o seviyeden (`Construction.building_cost_at/field_cost_at/…_time_at`), "Valinin sırasında: N iş (→ seviye M)". Sağ panelde her inşaat kartının altında "Vali sırası n / N" ve işler (sıra başının durumu: inşaat bitince / kaynak bekleniyor · ~süre / kapasite / gereksinim; × ile çıkar).
- Kayıt **v6**: `governor: {appointed, plan}`; v5'ten göçte vali yok.

### 4.18 Kahraman (uygulandı)
- **Kararlar (Onur):** oyunun başından köyde, ücretsiz kahraman ("Bey", ad değiştirilebilir). Savaşta **güçlü birlik + ordu bonusu**: kendi saldırı/savunması (piyade; Silahhane donanımı uygulanmaz), katıldığı seferde ordunun saldırısına, köydeyken köy savunma bonusuna yüzde. **Can + diriltme:** tarafının kayıp oranı kadar can kaybı, tarafı tamamen yenilirse veya can 0'da ölür; Merkez Konak'tan bedelli/süreli diriltme, seviye ve puanlar korunur. **Puan dağıtımı:** deneyim öldürülen düşmanlardan, her seviye 4 puan (güç, saldırı bonusu, savunma bonusu, üretim). **Maceralar** olacak (Adım 2). **Baskın savunması oyuncunun seçimi, varsayılan kapalı** (kapalıyken kahraman baskında saklanır; aksi halde birliksiz yeni oyuncunun kahramanı ilk baskında ölürdü). **Tüketim 4/sa × hız en baştan.**
- Veri `data/hero.json` → `HeroDef` (tüm sayılar; puan anahtarları `HeroDef.POINT_KEYS` sabit). Değerler: saldırı/savunma 60, hız 8, tüketim 4, taşıma 0, can 100, iyileşme 5/sa × hız, deneyim = Σ öldürülen × (saldırı + piyade savunması) / 10, seviye L→L+1 için 100 × L (seviye 1 başlar, en fazla 30), puan başına güç +15, bonuslar +%1; diriltme 150 × (seviye + 1) her kaynak, 1800 sn × (1 + 0,1 × seviye) ÷ hız.
- Kod: `core/Hero` (seviye toplam deneyimden hesaplanır; `after_battle` deneyim + can + rapor özeti). Durum `GameStateData.hero_*` (ad, xp, puanlar, can, ölü, diriltme başlangıç/bitiş/bedel, `hero_defends`); seferde `Expedition.hero`. `Combat.fight(..., attacker_multiplier, attacker_hero_attack, defender_hero_defense)` ve sonuçta `attacker_ratio/defender_ratio`. `Expeditions.send/check_send/travel_time(..., with_hero)`; kahraman tek başına gidebilir, keşfe gidemez (`FAIL_SCOUT_ONLY`), köyde değilse `FAIL_HERO_UNAVAILABLE`. `Raids.resolve` kahramanı `Hero.defends_raid` ise katar. Raporlarda `hero` alanı. İyileşme `Simulation._accumulate`'te; olay `EVENT_HERO_REVIVED`. Tüketim `Economy.army_upkeep`, üretim bonusu `Economy.production_bonus`.
- Komutlar: `request_send(..., with_hero)`, `request_hero_point(key)`, `request_revive_hero()`, `request_rename_hero(name)`, `request_set_hero_defends(bool)`; sinyal `hero_changed`; seviye atlama ve ölüm bildirimleri.
- Kayıt **v7**: `hero {name, xp, points, health, dead, revive_start, revive_end, revive_cost, defends}`, seferlerde `hero`; v6'dan göçte kahraman köyde, tam can. Tutarsız kahraman seferi (ölüyken veya birden çok) okumada düzeltilir.
- Testlerde `TestCase.new_state()` kahramanı **ölü** kurar (eski testlerin tüketim/savunma sayıları değişmesin); kahraman testleri `with_hero(s)` kullanır.
- **Maceralar (uygulandı):** kurallar `hero.json › adventures` → `AdventuresDef` (her 8 oyun saatinde bir, en fazla 3, 24 oyun saati sonra kaybolur; `terrains`: çayır/orman/tepe; can kaybı 5 + rastgele(0–15) + 2 × uzaklık; sağ kalırsa deneyim 15 + 5 × uzaklık ve rastgele bir kaynaktan taban(100 + 40 × uzaklık), dönüşte depoya; ölürse ödül/deneyim yok). Kod `core/Adventures` + `Adventure`; durum `s.adventures`, `adventure_next` (0 = kapalı, yalnızca testlerde), `adventure_rng` (tohumlu, `GameStateData.adventure_seed`). Sefer türü `Expedition.TYPE_ADVENTURE` (yalnızca kahraman, `target_id` macera kimliği; macera varmadan kaybolduysa kahraman geri döner). Olay `Simulation.EVENT_ADVENTURE` (`spawned` / `expired`); rapor türü `Expeditions.REPORT_ADVENTURE` ("Macera" / "Kahraman düştü", ödül). Sinyal `adventures_changed`; yeni macera bildirimi. Kayıt **v8** (`adventures {list, next, rng}`, seferlerde `target_id`); v7'den göçte ilk macera şimdiden bir aralık sonra. Testlerde `new_state()` maceraları kapalı kurar.
- **Arayüz:** Ordu sayfasının üstünde `HeroCard` (ad düzenlenir, durum, seviye + deneyim çubuğu, can çubuğu, değerler, puan dağıtma "+", "Baskınlarda köyü savunsun", ölüyken diriltme bedeli/süresi/düğmesi; `simulation_advanced` ile canlı). Diriltme buradan yapılır (Merkez Konak'tan değil). `SendTroops`'ta "… katılsın (kahraman)" (kahraman köydeyse; birlik yokken de tek başına gönderilebilir). Haritada macera karesi `site_kind "adventure"` (sandık + bayrak, `visuals.json › map_tile.params.adventure_color`, `move_colors.adventure`); seçilince seçim panelinde kaybolma, yol süresi, can kaybı aralığı, kazanç ve "… maceraya gönder". Raporlarda "KAHRAMAN" satırı (`UiText.hero_report_line`). Sağ panelde macera seferleri ve kahraman ipucu. İşaret kutuları `GhostButton` varyasyonuyla (aksi halde temanın mavi düğme stilini alır).

### 4.19 Stil: low-poly modeller (uygulandı: tüm köy binaları)
- **Kararlar (Onur):** ilk gerçek model Merkez Konak; Godot içinde Claude tarafından, basit parçalardan; **low-poly, düz renk** (doku yok); **3 aşama**.
- Sahne `scenes/models/konak_model.tscn` + `scripts/world/models/konak_model.gd`: geometri kodla kurulur (kutular + kırma çatı `ArrayMesh`); aşamalar: 1 küçük ev (taş temel, badanalı tek kat, köşe dikmeleri, kırma çatı, baca), 2 iki katlı konak (taş zemin kat, öne/yana çıkmalı üst kat, kiriş kuşağı), 3 cumbalı büyük konak (İznik mavisi kuşak, ahşap payandalı cumba ana çatının saçağı altında, iki baca). Kapı/pencereler kameranın gördüğü +x ve +z yüzlerinde. İnşaat sürerken ahşap iskele; seçimde tüm malzemelere hafif sarı ışıma; etiket ve çarpışma kutusu yer tutucuyla aynı sözleşmede.
- `visuals.json › konak`: `min_level` 0 / 4 / 8 → `params.stage` 1 / 2 / 3 (eşikler buradan değişir). Renkler betikte `colors` (dışa açık); `params.colors` ile geçersiz kılınabilir.
- **Ortak temel `BuildingModel`** (`scripts/world/models/building_model.gd`): sözleşme (arsa, seçim ışıması, iskele, etiket, çarpışma), palet (`colors`: plot, stone, stone_dark, plaster, timber, roof, roof_dark, trim, glass, door, lead, flag, awning, goods) ve parçalar (`_box`, `_cylinder`, `_cone`, `_dome`, `_arch`, `_window`, `_door`, `_timber_frame`, `_flag`, `_merlons`, `_roof`). Alt sınıf yalnızca `_build_stage(stage, y)` yazar ve `_top`'u ayarlar. Sahneler `scenes/models/<bina>_model.tscn` (Plot, Model, Scaffold, Label, Body/Shape).
- **Kışla** (`kisla_model`): 1 bayraklı ahşap çatkılı koğuş + talim kütükleri, 2 kemerli kapılı taş avlu + taş koğuş, 3 mazgallı avlu + iki katlı koğuş + köşe kulesi + kapı üstünde bayrak.
- **Pazar** (`pazar_model`): 1 tenteli açık tezgâhlar, 2 kemerli tek kubbeli arasta, 3 dört kurşun kubbeli bedesten + tenteler.
- **Sur** (`wall_model`, halka; `BuildingModel`'den türemez): 0 kesikli temel, 1 ahşap kazık çit + ahşap gözetleme kuleleri + ahşap kapı, 2 mazgallı taş sur + kare burçlar, 3 yüksek mazgallı sur + konik külahlı yuvarlak burçlar + bayraklı kapı. Kapı köy yolunun geçtiği +z tarafında (`GATE_HALF`); kapı yanına kule konmaz. İnşaatta yarı saydam hayalet. Her duvar parçası tıklanabilir.
- **Diğer binalar** (hepsi `BuildingModel`): Depo (sundurma → kemerli taş ambar → vinçli uzun depo), Tahıl Ambarı (direkler üstünde serender → büyük serender → taş ambar + serender), Sığınak (ahşap kapaklı höyük → taş girişli → kemerli, bacalı, bayraklı), Değirmen (dönen kanatlı yel değirmeni, aşama 3'te un ambarı), Hızarhane (sundurmada hızar → tahta yığınları → dönen su çarkı ve kanal), Kiremithane (kubbeli kil fırını → kurutma sundurması → iki fırın + baca), Dökümhane (bacalı ocak + örs → korlu kemerli dökümhane → yüksek fırın kulesi), Hamam (tek kubbe → büyük + küçük kubbeler → camekânlı giriş), Ahır (açık ahır + at → çitli padok, iki at → taş ahır, samanlık, üç at), Silahhane (ocaklı atölye + askı → kalkanlı taş atölye → kuleli cephanelik).
- `BuildingModel` ekleri: dönen parçalar (`_spinner`, `_sails`, `_water_wheel`; `_process` döndürür), `_horse`, `_log_pile`, `_crates`, `_mound`; palete earth, grass, hay, brick, iron, water, horse, ember.
- **Araziler** (`FieldModel` ← `BuildingModel`; `scripts/world/models/<tür>_field_model.gd`, `scenes/models/<tür>_field_model.tscn`): altıgen taban ve altıgen tıklama alanı (tüm tabanı kaplayan alçak levha `CLICK_LOW_HEIGHT` + ortada modelin tam yüksekliğinde çekirdek `CLICK_CORE_RATIO`, Body altında `CoreShape`; tek yüksek prizma öndeki alanın havadaki boş kısmıyla arkadakine yapılan tıklamayı yutuyordu; harita kareleri de aynı), "Ad · seviye" etiketi, **seviye 0'da da model** (işlenmemiş arazi); yerleşim alan kimliğinden tohumlu (`_rand`, `_spot`). Aşamalar 0 / 1 / 2 / 3 ← seviye 0 / 1 / 4 / 8. Ormanlık (seyrek ağaç → kütükler → oduncu kulübesi → kamp, hızar sehpası), Kil Ocağı (toprak lekeleri → kazı çukuru, kürek → büyük çukur, el arabası, raf → basamaklı ocak, kulübe), Demir Madeni (kayalık → ahşap çerçeveli maden ağzı → raylar, araba, cevher → iki ağız, kulübe), Tarla (filizler → sürülmüş küçük tarla → altın başak sıraları, korkuluk → dolu tarla, saman yığınları, ambar).
- **Köy altıgeni** (`village_hex_model`, `FieldModel`'den; görsel varlık `village_hex`, `GameDb.VIEW_ENTITY_IDS`): İznik mavisi kenar, çayır, kapıya (+z) ve yanlara toprak yol; ortada Merkez Konak minyatürü (aşaması Konak modelinin aşaması), çevresinde evler (sayı = sınırla(`houses_min` + inşa edilmiş bina / `buildings_per_house`, `houses_min`, `houses_max`)) ve ağaçlar; Sur inşa edildiyse aşamasına göre minyatür sur (ahşap çit + ahşap kuleler / mazgallı taş + kare burçlar / yüksek sur + konik külahlı yuvarlak burçlar). `fields_view._update_village_hex` durumu okuyup `apply_visual`'a `konak_stage`, `wall_stage`, `buildings_built` ekler (binalar etkiden bulunur: `construction_time_factor`, `defense`); bina seviyesi değişince ve köy adı değişince güncellenir. Etiket "Köy adı / Köye gir", minyatürün hemen üstünde.
- **Harita kareleri** (`map_tile_model`, `FieldModel`'den ama kare taban; sözleşme ve `info` alanları yer tutucuyla aynı: `terrain, tile_size, site_kind, site_level, site_color, annexed, label`): arazi levhası (`terrain_colors/terrain_heights`) + süs: çayırda ot, çiçek, çalı, ara sıra ağaç; ormanda sık ağaç ve kütük; tepede arazi renginin koyusu höyükler ve kayalar; gölde saz ve nilüfer. Yer varsa süs ortadan kaçınır. Köy: taş sur halkası, Konak, evler, mavi bayrak (`home_color`). Oba: seviye + 1 çadır (`camp_color`), ateş, bayrak; seviye 3+ ahşap çit ve gözcü kulesi. Vaha: seviyeyle büyüyen gölet, hurmalar, kaynak renginde (`site_color`) yığın; ilhaklıysa kulübe + `annexed_color` bayrak. Macera: sandık (`adventure_color`), altınlar, bayrak, meşale. **Performans:** kare parçaları tek `ArrayMesh`'te birleşir (`_merge_model`: renkler köşe renginde, tek malzeme `vertex`, seçim ışıması onda); tüm harita ekrandayken çizim çağrısı 8175 → 1215, ~200 fps (yer tutucu ~300). Bu kalıp başka kalabalık görünümlerde de kullanılabilir.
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
- Veri `data/rivals.json` → `RivalsDef` (sayı 3, köye ≥ 4 ve birbirine ≥ 4 kare, adlar/renkler, başlangıç seviyesi uzaklıktan 1–3, seviye S→S+1: 18 × 1,5^S oyun saati (tempo 2. turu; önceden 12), en fazla 10; birlikler oyuncu birimleri: Mızrakçı 10 + 6·S, Kılıç 4·S (S ≥ 2), Akıncı 2·S (S ≥ 4); toparlanma 8 oyun saati doğrusal; sur sabit 12·S, çarpan 1 + 0,04·S; ganimet 400·S başlangıç, 25·S/sa, üst sınır 1000·S).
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
- Veri `data/titles.json` → `TitlesDef` (`titles[{id, name, min_population, min_regions, village_slots}]`, sıra = rütbe; ilk unvanın şartları 0, şartlar ve hak azalmaz). Değerler: 0 / 100 / 200 / 350 + 1 bölge / 600 + 3 bölge; köy hakkı 1 / 2 / 3 / 4 / 6. Tek köyün en yüksek nüfusu 291 olduğundan Sancakbeyi birden çok köy ister.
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
- **Görevler:** yeni koşul türleri `title` (unvan), `villages` (köy sayısı), `regions` (tutulan bölge). q11 Zaim 1.000 · q12 Konak 8 1.200 · q13 ikinci köy 1.500 · q14 Alaybeyi 1.500 · q15 Subaşı 2.000 · q16 ilk fetih (1 bölge) 3.000 · q17 Sancakbeyi 3.000 (her kaynaktan). `Quests.current` (ödülü alınmamış ilk görev), `Quests.number`. Görevler sayfası kaydırılır ve "Rehberi göster/gizle" düğmesi var.
- **Rehber kartı** (`guide_card.gd`, `hud.tscn › Right/GuideCard`): "REHBER · GÖREV n / N", başlık, açıklama; "Göster" koşula göre ekrana geçer ve seçer (arazi: o türün en düşük alanı; bina: binası; birlik: eğitim binası; unvan: Sıralama; diğerleri: harita); tamamlanınca "Ödülü al (+N her kaynak)"; × gizler (`GameState.request_set_guide_hidden`, EventBus `guide_changed`).
- **Açılış ekranı** (`title_screen.gd`, HUD'un son çocuğu, karartma rengi sahnede): kayıt özeti (köy, unvan, turun günü, ZP), "Devam et" (ilk açılışta "Başla"), "Nasıl oynanır", onaylı "Yeni oyun"; açıkken klavye kısayolları dünyaya geçmez; oyun gerçek zamanlı olduğu için zaman akar.
- **Nasıl Oynanır** (`help_page.gd`, `PAGE_TABS` içinde `help`): kaynaklar ve araziler, köy ve binalar, ordu ve harita, rakip beylikler, köyler ve unvanlar, Zafer Puanı ve tur, kısayollar; sayılar veriden (rakip sayısı, tur günü, unvan adları, Göçer/Subaşı şartları). Açılış ekranından ve Ayarlar › Yardım'dan; ilk yeni oyunda bir kez kendiliğinden (`GameStateData.help_seen`, `GameState.request_mark_help_seen`).
- **Tur sonu penceresi** (`round_end_window.gd`, EventBus `round_ended` ile; artık Sıralama sayfası kendiliğinden açılmıyor): "Kazandın!" / "X kazandı", "N beylik arasında n. oldun · ZP", özet (unvan, köy, nüfus, bölge, saldırı/savunma puanı); "Sıralamaya bak", "Oynamaya devam et", onaylı "Yeni tur başlat".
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
- **Adım 4 oyuncular arası kurallar** — alt adımlar (Onur onayladı, 2026-12-05): 4a büyük harita + doğma halkası ✅ → 4b haritada diğer oyuncular → 4c oyuncu keşfi/yağması + başlangıç koruması → 4d sadakat + başkent dışı fetih → 4e uçtan uca deneme + belgeler. **Kararlar (Onur):** 25×25'te 28 oba, 16 vaha (aynı yoğunluk); fethedilen oyuncu köyünde inşaat/eğitim kuyrukları ve vali sırası iadesiz silinir, o köyden çıkmış seferler ve oradaki kahraman kaybedenin başkentine döner; başlangıç koruması yağma/fetih gönderince biter, keşif bozmaz ve korumalıya keşif gönderilebilir.
- **4a büyük harita (uygulandı):** dünya kipi `GameStateData.mode` (`MODE_SINGLE` / `MODE_MULTIPLAYER`, `is_multiplayer()`; kayıt **v21**, v20'den göçte tek oyunculu). Veri `world.json › multiplayer` (`radius` 12, `spawn_ring_radius` 9, `spawn_order` [0,3,1,4,2,5] = en fazla 6 oyuncu, `camps` 28, `oases` 16) ve `victory.json › multiplayer_region_vp` (bölge merkezinin (0,0)'a uzaklığı ≤ 4 → günde 3, ≤ 8 → 2, ötesi 1; `VictoryDef.mp_region_vp`). `World.radius/radius_for`, `in_bounds(db, s, x, y)` (artık durum alır), `spawn_slots` (halkada eşit açılı, ideale en yakın çayır karesi; tohumdan, kayıtta yok), `site_centers` (tek oyunculuda (0,0), çok oyunculuda doğma yerleri), `nearest_distance`, `spawn_tile` (spawn_order sırasıyla ilk boş yer; bir başkentin en yakın yeri dolu sayılır; karesi doluysa yanındaki boş kare; yer yoksa `World.NO_TILE`). Obalar/vahalar (`generate_sites(..., mode)`) ve beylikler (`Rivals.generate(db, s, …)`) en az uzaklık ve seviyeyi en yakın doğma yerinden alır; tek oyunculu harita prototiple birebir kaldı. `GameStateData.create_new(db, now, seed, mode)`: çok oyunculuda ilk oyuncu ilk doğma yerinde. Sunucu ilk kayıtta çok oyunculu dünya kurar; dolu dünyada kayıt `ServerCore.FAIL_WORLD_FULL` (`UiText.net_error`). Adım 3'te kurulmuş sunucu dünyaları tek oyunculu kipte (15×15) kalır; yeni deneme için sunucunun `world.json`'ı silinmeli. Kare doluluğu tüm oyuncuların maceralarını sayar (`Adventures.any_at`). Harita görünümü yarıçapı dünyadan alır, kip değişince zemini yeniden kurar, durum yüklenince kamerayı etkin köye ortalar. `tests/test_mp_world.gd`.
- Test çalıştırıcı (`tests/run_tests.gd`) artık yüklenemeyen test dosyasını ve çalışırken hata yazan testi (`Logger` ile sayılır) başarısız sayar; önceden ikisi de sessizce geçiyordu.

### 4.12 Arayüz (uygulandı)
- **Theme:** `scenes/ui/main_theme.tres` (proje ayarı `gui/theme/custom`). İlk hali bir betikle üretildi; artık kaynak bu dosyadır, doğrudan (veya editörden) düzenlenir. Prototipin açık paleti. Renkler kodda değil temadadır; tür varyasyonları: `TopBar, CardPanel, ChipPanel, ToastPanel` (PanelContainer), `TitleLabel, ValueLabel, MutedLabel, EyebrowLabel, DangerLabel, SuccessLabel, WarningLabel, AccentLabel, ToastLabel` (Label), `GhostButton, TabButton` (Button); bildirim kenar renkleri `Toast/colors/{info,success,warning,error}`. Kaynak renkleri `resources.json`'dan gelir.
- **HUD:** `scenes/ui/hud.tscn`: `PageBackdrop` (`page_backdrop.gd`), `TopBar` (`top_bar.gd`), `RaidBanner` (`raid_banner.gd`), sekmeler (`tab_strip.gd`, 1–6, rozetler), `SelectionPanel` (`selection_panel.gd`), sayfalar `ArmyPage`, `ReportsPage`, `QuestsPage`, `SettingsPage`, `SidePanel` (`side_panel.gd`: inşaat, eğitim, yoldaki seferler, köydeki ordu, üretim), `Toasts` (`toast_area.gd`). Bileşenler `scripts/ui/widgets/`: `ResourceDisplay`, `CostChips`, `QueueCard`, `TrainingRow`, `UnitCard`, `SendTroops`, `TradeBox`, `ResearchRow`; `QueueCard` hem inşaat hem araştırma için. Tema varyasyonları ayrıca `DangerBanner`, `BannerLabel`.
- Boş alanları kaplayan tüm kaplar `mouse_filter = IGNORE`; yalnızca paneller tıklamayı yakalar, böylece dünya tıklamaları `_unhandled_input`'a ulaşır.
- HUD düğmeleri `focus_mode = NONE` (tıklanan düğme odak alıp Space'i yutmasın).
- Arayüz seçim değişikliğini `EventBus.selection_requested(kind, id)` ile ister; görünüm seçer ve `selection_changed` yayınlar.
- Türkçe büyük harf için `UiText.upper_tr` (`to_upper` "Keşif"i "KEŞIF" yapar).
- Türkçe metin yardımcıları `UiText`'te: sayı (`1.200`), süre, saat, `rate` (sıfırda işaretsiz), bina etkileri, engel nedenleri, sayı ekleri (`locative_suffix`: 3'te, `dative_suffix`: 2'ye), kelimeye bulunma eki (`with_locative`: Kışlada; isim tamlamalarında "n" kaynaştırmasını bilmez).
- `set_pressed_no_signal` düğme grubunu güncellemez; sekmeler `tab_strip.gd`'de tek tek ayarlanır.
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
| konak | Merkez Konak | 70/40/60/20 | 260 sn | — (seviye 1 başlar) | İnşaat süresi × 0.92^seviye |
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
| silahhane | Silahhane | 320/280/480/160 | 550 sn | Konak 5, Kışla 3 | Birlik donanımı araştırması (seviye ≤ bina seviyesi), donanım başına +%2 saldırı/savunma |

Son yedi bina prototipte yok (yol haritası 6, Onur'un onayladığı sayılar).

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
- **Keşif:** Yalnızca gözcülerden oluşan sefer. Hedefteki birlikleri ve ganimeti rapor eder, kayıp yok.
- **Yağma:** Savaş sonrası hayatta kalanların taşıma kapasitesi kadar ganimet, hedefteki kaynaklardan orantılı alınır.
- **Vaha ilhakı:** Vahanın savunanları sıfırsa ilhak edilebilir. İlhak hakkı = taban(Konak seviyesi / 3). İlhak edilen vaha kendi kaynağının üretimine +%25 verir ve bir daha dolmaz.

### 5.8 Eşkıya baskınları (oyuncu köyüne)
- Ayarlardan açılıp kapatılabilir. İlk baskın 5 oyun saati sonra; sonrakiler 3,2–5,6 oyun saati arayla (÷ hız; ×25'te prototipteki 12 dk ve 8–14 dk), en az 3 gerçek dakika sonra.
- Baskından 90 saniye önce uyarı gösterilir.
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
- **Sekmeler:** Araziler, Köy, Harita, Ordu, Raporlar, Görevler (+ Ayarlar).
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
- **Test aracı:** Ayarlar › "Tüm hammaddeleri doldur" (`balance.test_tools`; dağıtımda false).
- **Sıradaki iş (Onur seçti, 2026-09-30): görsel temizlik turu** — (1) ✅ animasyon hataları (köy yaşamı, §4.20; Onur'un Godot'da gördüğü başka hata varsa eklenecek), (2) ✅ Araziler'in ortasındaki köy altıgenine low-poly minyatür köy (§4.19), (3) ✅ harita karelerine low-poly stil (§4.19), (4) ✅ küçük arayüz pürüzleri (Ayarlar'da baskın düğmesi `GhostButton` + "Açık/Kapalı" yazısı duruma göre; harita etiketleri iki satır "Ad / Sv N", biraz küçük; arazi/harita tıklama alanı levha + çekirdek; Sur panelinde "Sonraki baskın" canlı geri sayım). **Görsel temizlik turu tamamlandı.**
- **Rakip beylikler (Onur seçti, 2026-09-30):** Adım 1 (haritada var olur, büyür; keşif/yağma) ✅ çekirdek (kayıt v9) + arayüz (§4.21) → Adım 2 uyarılı saldırılar ✅ (kayıt v10) → Adım 3 tabi etme + haraç ✅ (kayıt v11). Rakip beylikler tamamlandı.
- **Köy yaşamı 3. tur ✅** (oturanlar, yük taşıyanlar, pazar; §4.20). Ardından Onur animasyon işini iptal etti; köy yaşamı veriden kapatıldı.
- **Birden çok köy, adım 1 ✅ çekirdek ayrımı (kayıt v12), adım 2 ✅ konumlu seferler + Takviye (kayıt v13), adım 3 ✅ Göçer, köy kurma, köy seçici (kayıt v14), adım 4 ✅ fetih: Subaşı + sadakat, rakip beylik köye dönüşür (kayıt v15; §4.22).** Oyun planı adım 1 tamamlandı.
- **Oyun planı adım 2 ✅ bölgeler + Zafer Puanı** (kayıt v16; §4.23).
- **Oyun planı adım 3 ✅ unvanlar ve kilitler** (kayıt v17; §4.24).
- **Oyun planı adım 4 ✅ sıralama ve rekabet** (kayıt v18; §4.25).
- **Oyun planı adım 5 tempo/denge: 1. tur ✅** (üretim ×2, depo tavanı, baskınlar oyun saatiyle ve sınırlı; ölçüm aracı `tools/tempo_sim.gd`) **ve 2. tur ✅** (rakip büyümesi 18 sa, Göçer Konak 8; §4.26). 
- **Oyun planı adım 6 ✅ bitmiş oyun hissi** (kayıt v19; §4.27): görevler q11–q17, rehber kartı, açılış ekranı, Nasıl Oynanır, tur sonu penceresi. Test araçları Onur denemeyi bitirince kapatılacak. Test araçları Onur denemeyi bitirince kapatılacak.
- **Oyun planı adım 7 — çok oyunculu sunucu: tasarım onaylandı** (`docs/TASARIM_COK_OYUNCULU.md`, 2026-12-05): yetkili Godot headless sunucu + WebSocket, istemci aynı oyun (çevrimiçi kip, yerel tahmin), dünya/oyuncu ayrımı (bağlam oyuncu, `PlayerState`), 2–6 oyuncu + 6 yapay zekâ beyliği, 25×25 harita, davet kodu ile giriş, keşif/yağma/başkent dışı fetih, başlangıç koruması 3 oyun günü, ×2 hız; ilk deneme Onur'un bilgisayarı + Tailscale. Adım 1 ✅ durum ayrımı (kayıt v20), adım 2 ✅ komut katmanı, adım 3 ✅ sunucu çekirdeği + istemci çevrimiçi kipi (§4.28; kullanım `docs/SUNUCU.md`). Adım 4 oyuncular arası kurallar sürüyor: 4a ✅ büyük harita + doğma halkası (kayıt v21); sıradaki 4b haritada diğer oyuncular.
- Oyun planı §7.1, adım 1 — birden çok köy + fetih. Tasarım onaylandı: `docs/TASARIM_COKLU_KOY.md` (Göçer ile yeni köy, Subaşı + sadakat ile fetih, fethedilen köyde Konak ve Sur 1 düşer, başkent fethedilemez, kervan sonra, donanım oyuncuya ait; 4 uygulama adımı, ilki çekirdek ayrımı + kayıt v12). Tempo/denge planın 5. adımı. Eski not — **denge turu, öncelik tempo (Onur, 2026-09-30).** Hedef: ×1 hızda köyün büyük ölçüde tamamlanması (binalar ve araziler üst seviyelere yakın, rakipler tabi edilebilir) **~1 ay**; Onur gerçek oyunda **×10** oynamayı düşünüyor. Analizde bulunan kesin sorunlar: Silahhane 8'de, Hamam ve Ahır 9'da takılıyor (tek kaynak maliyeti en büyük depo kapasitesi 11.800'ü aşıyor); eşkıya baskınları sınırsız büyüyor (her baskın +3 eşkıya). Onur'un kaydında: tüm kaynaklar depoda dolu, 18 alanın 11'i seviye 0 (fark etmemiş), ordu 10 Mızrakçı. Sayılar Onur'a önerilecek, kendiliğinden değiştirilmeyecek.
- Mobil uyarlama şimdilik planda yok.
- Açık notlar:
  - Prototip fontları (Alegreya SC/Sans, IBM Plex Mono) eklenmedi; varsayılan font kullanılıyor.
