# Sınır Beylikleri — Devir Notu (HANDOFF)

Son güncelleme: 2026-09-29 · Durum: **Faz 1–5 tamamlandı; yol haritası 6'dan temalı binalar tamamlandı** (Değirmen, Hızarhane, Kiremithane, Dökümhane, Hamam, Ahır, Silahhane).
Ardından **Vali** eklendi (p2w karşıtı otomatik inşaat sırası, kayıt v6; CLAUDE.md §4.17).
Ardından **Kahraman** eklendi (CLAUDE.md §4.18): çekirdek, maceralar ve arayüz tamamlandı. Ardından **stil**: tüm köy binaları low-poly modeller, 3 aşama, ortak temel `BuildingModel` (CLAUDE.md §4.19); araziler de modellendi (4 aşama); harita kareleri hâlâ yer tutucu. Köyde yürüyen köylüler ve surda nöbetçiler (§4.20). Sıradaki: Onur'un izlenimleri. Kararlar ve sayılar CLAUDE.md §4.16 ve §5.4'te.

> Bu dosya yeni bir oturuma hızlı başlangıç içindir. Kalıcı kurallar ve kararların tek kaynağı
> **`CLAUDE.md`**'dir (her oturumun başında okunur). Burası onu özetler, bağlamı ve açık konuların
> planını ekler. Çelişki olursa CLAUDE.md geçerlidir.

---

## 1. Hızlı başlangıç

| İş | Komut / yer |
|---|---|
| Godot (console) | `C:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe` (dikkat: `…win64.exe` bir **klasör**) |
| Yeni dosya sonrası içe aktarma | `godot --headless --path . --import` |
| Betik hatası kontrolü | `godot --headless --path . --quit` |
| Testler (205 test) | `godot --headless --path . -s res://tests/run_tests.gd` (başarısızlıkta çıkış kodu 1) |
| Görsel kontrol | `godot --path . --windowed --write-movie <klasör>/f.png --fixed-fps 10 --quit-after 10` (kısa bir pencere açar; kenarlar kırpılmış görünebilir) |
| Prototip harita verisi | `node tests/fixtures/prototype_world.js > tests/fixtures/prototype_world.json` |
| Onur'un kaydı | `%APPDATA%\Godot\app_userdata\Sınır Beylikleri\save.json` (Onur gerçekten oynuyor, **koru**) |
| Git | `main` dalı, her anlamlı adımda Türkçe commit, sonunda `Co-Authored-By` satırı |

Okuma sırası önerisi: `CLAUDE.md` → bu dosya → `scripts/autoload/game_state.gd` (komutlar ve olaylar) →
`scripts/core/simulation.gd` (zaman akışı) → ilgili sistemin `core/` dosyası.

---

## 2. Mimari

### 2.1 Katmanlar ve veri akışı

```
data/*.json ──► GameDb (core/data, doğrulanmış tipli tanımlar) ──► GameData.db (autoload)
                                                                        │
            ┌──────────── GameStateData (tek durum nesnesi, saf veri) ◄─┤
            │                     ▲                                     │
            │   core/ kuralları (saf static fonksiyonlar: db + s alır)  │
            │                     │                                     │
 GameClock ─┴─► GameState.advance(now) ─► Simulation.advance ─► olaylar ─► EventBus sinyalleri
 (0,25 sn)        GameState.request_*(…) ──► core komutu ──► sonuç kodu ─┘        │
                        ▲                                                         ▼
                 arayüz / 3B görünümler (yalnızca OKUR, komut İSTER) ◄──── dinler, yeniden çizer
                 SaveSystem ◄─► SaveCodec (kayıt biçimi + göç)
```

- **`scripts/core/`**: Node'a, sahneye ve arayüze bağlı değildir. Her kural `db: GameDb` ve `s: GameStateData`
  alan `static` fonksiyonlardır. İleride sunucuya taşınabilir, headless test edilir.
- **Komutlar** (`GameState.request_*`) önce `advance(now)` çağırır, sonra core komutunu uygular. Core komutu
  sonuç kodu döndürür (`RESULT_OK = ""` / `FAIL_*`). Türkçe metin yalnızca `scripts/ui/ui_text.gd` (`UiText`) içinde üretilir.
- **Arayüz durumu asla doğrudan değiştirmez.** (Faz 4'te bir panelin `World.update_site` çağırması yakalanıp kaldırıldı.)
- **Olay adımlı simülasyon:** `Simulation.advance` araya giren en erken olaya (inşaat bitişi, birlik teslimi,
  sefer varışı, baskın) kadar kaynakları biriktirir, olayı uygular, devam eder. Canlı oyun ve çevrimdışı ilerleme
  aynı fonksiyondur. Açlıktan terk etmeler de olay olarak döner.

### 2.2 Autoload'lar (yükleme sırası)
`EventBus` (yalnızca sinyaller) · `GameData` (`db`) · `GameState` (`data` + `request_*` + olay→sinyal/bildirim) ·
`GameClock` (`now()`, düzenli `advance`) · `SaveSystem` (yükle/kaydet/kenara al, 3 sn otomatik, kapanışta kayıt).
Açılış sırası `scripts/main.gd` içinde: veri → kayıt → `GameState.boot` (çevrimdışı ilerleme + "sen yokken" özeti) → saat → otomatik kayıt.

### 2.3 Çekirdek sınıflar (`scripts/core/`)

| Dosya | Sorumluluk |
|---|---|
| `game_state_data.gd` | Tüm durum: kaynaklar, alan/bina seviyeleri, inşaat kuyruğu, birlikler, eğitim kuyruğu, harita yerleri, seferler, raporlar, işaretler, baskın zamanlayıcısı, açlık sayacı, alınan görevler, `next_id` |
| `economy.gd` | Kapasite, üretim (vaha bonusu dahil), nüfus, tüketim (nüfus + köy + sefer ordusu), biriktirme + açlık |
| `construction.gd`, `construction_job.gd` | Maliyet, süre, gereksinim, 1 arazi + 1 köy paralel kuyruk, iptal/iade |
| `training.gd`, `training_batch.gd` | Birlik kilidi, maliyet, süre (eğitim binasının çarpanı), her eğitim binası için paralel sıra (tek dizide), birer birer teslim, eğitim binası veriden |
| `world.gd`, `map_site.gd`, `seeded_random.gd` | Tohumdan arazi, oba/vaha üretimi (**prototiple birebir**), ganimet büyümesi, yeniden dolma, ilhak, bonus |
| `combat.gd` | Savaş formülü, kayıplar, orantılı ganimet, taşıma |
| `expeditions.gd`, `expedition.gd` | Sefer gönderme, yol süresi, keşif/yağma varışı, dönüş, raporlar |
| `research.gd`, `research_job.gd` | Silahhane donanım araştırması: maliyet, süre, sınır, tek iş, iptal, güç çarpanları |
| `governor.gd`, `plan_item.gd` | Vali: sıralar, öngörülen seviyeler, kaynak yetme anı, otomatik başlatma/düşürme |
| `hero.gd` (+ `data/hero_def.gd`) | Kahraman: seviye/deneyim/puanlar, savaş değerleri, can, ölüm, diriltme, savaş sonrası özet |
| `adventures.gd`, `adventure.gd` (+ `data/adventures_def.gd`) | Maceralar: çıkma/kaybolma (tohumlu), macera sonucu |
| `raids.gd` | Eşkıya baskınları (gerçek zaman), köy savunması, sığınak, savunma raporu |
| `market.gd`, `quests.gd` | Pazar takası; görev koşulları ve ödül |
| `simulation.gd` | Zamanı ilerleten tek yer, olay listesi döndürür |
| `save_codec.gd` | Kayıt biçimi (şu an **v8**), hoşgörülü okuma, sürüm göçü |
| `data/*.gd` | `GameDb` + `DataCheck` + tipli tanımlar (`*Def`) |

### 2.4 Veri dosyaları (`data/`)
`resources` · `fields` · `buildings` (etkiler anahtarla: `construction_time_factor, storage, training_time_factor, defense,
trade_rate, hide_by_level, annex_levels_per_slot, production_bonus, heal_per_level, cavalry_upkeep_reduction, unit_upgrades, governor_plan`; isteğe bağlı `requires_fields` arazi gereksinimi) · `balance` (başlangıç, hızlar, yuvarlama, tüketim kaynağı, kayıp üssü,
açlık eşiği, köy adı uzunluğu, zamanlama) · `units` (oyuncu + NPC) · `world` (harita, oba/vaha kuralları) · `raids` ·
`quests` · `visuals` (sahne + `params`) · `village_layout` · `fields_layout`.
Her dosyada `_aciklama` alanı var; bilinmeyen anahtar hata verir; hatalı veri oyunu açmaz, hataları ekranda listeler.

### 2.5 Görünümler ve arayüz
- **3B görünümler** (`scripts/world/`, hepsi `EntityView`'dan türer): `fields` (18 altıgen), `village` (binalar, sur),
  `map` (15×15, sefer ve eşkıya sancakları). Her birinin kendi `IsoCamera`'sı var. Görseller `visuals.json` üzerinden
  yer tutucu sahnelerden gelir (`building_block`, `wall_ring`, `field_hex`, `map_tile`); ortak sözleşme `apply_visual(info)`.
- **Sayfa sekmeleri** (`Main.PAGE_TABS`: `army`, `reports`, `quests`, `settings`): arkadaki 3B görünüm duraklatılır,
  `PageBackdrop` karartır. `EventBus.view_requested("")` son 3B görünüme döner.
- **HUD** (`scenes/ui/hud.tscn`): üst çubuk, baskın şeridi, sekmeler (rozetli), seçim paneli (bina/alan/kare; Kışla'da
  eğitim, Pazar'da takas, Sur'da sonraki baskın, karede sefer gönderme), sayfalar, sağ panel (inşaat, eğitim, seferler,
  ordu, üretim), bildirimler. Tema `scenes/ui/main_theme.tres` (artık elle düzenlenen kaynak).

---

## 3. Mimari kurallar (özet — ayrıntı CLAUDE.md §4)

1. Mantık ile görüntü ayrı; core saf ve test edilebilir.
2. Arayüz okur, `request_*` ile ister; değişiklikler `EventBus` ile yayılır.
3. **Kodda sabit denge sayısı yok** (formül çarpanları dahil); her şey `data/`'da. Bina/birlik kimliği kodda sabit yazılmaz:
   etkiler `db.buildings_with_effect(key)`, eğitim binası `Training.training_building/units_trained_at` ile bulunur.
4. Görseller `visuals.json` ile değiştirilebilir; gerçek model gelince yalnızca veri ve sahne değişir.
5. Sabit ölçek: 1 birim = 1 m; kamera ortografik −30°/45°.
6. Zamanlar Unix saniye; oyun hızı üretim/süre/NPC büyümesine uygulanır; **baskın aralığı gerçek zaman**.
7. Kayıt biçimi değişince `SaveCodec.CURRENT_VERSION` artar + `_migrate_step` dalı eklenir; eski kayıt silinmez.
8. GDScript statik tipli; oyuncu metinleri Türkçe, kod adları İngilizce.
9. Denge sayılarını Claude kendi başına değiştirmez, önerir. Emin olunmayan tasarım kararı Onur'a sorulur.

---

## 4. Tamamlanan fazlar ve Onur'un kararları

| Faz | İçerik | Onur'un kararları |
|---|---|---|
| 1 İskelet | Proje, autoload'lar, JSON + doğrulama, durum/zaman/kayıt, köy görünümü, HUD, Theme | — |
| 2 Araziler | `EntityView` + görünüm geçişi, 18 altıgen alan, üretim özeti | Ayrı 3B görünüm; her görünüm kendi kamerası; seçim solda, özet sağda |
| 3 Ordu | Birlik verisi, eğitim kuralları, ordu tüketimi, kayıt v2 | **3B ordu sahnesi denendi, beğenilmedi, kaldırıldı.** Ordu sekmesi yalnızca arayüz sayfası (birlik kartları); eğitim **Kışla seçilince panelden**, her birlik bir satır |
| 4 Harita | Prototiple birebir harita üretimi, savaş, keşif/yağma/dönüş, ilhak + bonus, raporlar, kayıt v3 | 3B kare ızgara; seferler haritada sancak + sağ panel; Raporlar sayfa sekmesi; gönderme seçim panelinden |
| 5 Kalanlar | Baskınlar, açlık, pazar, görevler, ayarlar, kayıt v4 | Görevler sayfa + rozet; Ayarlar üst çubuktan sayfa; takas Pazar panelinden; baskın için şerit + haritada eşkıya |

**Kayıt sürümleri:** v1 (Faz 1) → v2 ordu → v3 harita/sefer/rapor (yerler tohumdan üretilir) → v4 baskın/açlık/görev
(baskın zamanlayıcısı şimdiden 12 dk sonra kurulur). Onur'un kaydı her geçişte sorunsuz taşındı.

**Doğrulama güvenceleri:** 138 headless test. Harita üretimi 4 tohumda prototipin JavaScript koduyla (Node) birebir
karşılaştırılıyor. Her fazda gerçek girdi olaylarıyla uçtan uca akış ve Movie Maker görüntüsü kontrol edildi.

---

## 5. Çalışma yöntemi ve öğrenilen tuzaklar

- **Onur'un kaydını koru.** Kayda dokunabilecek her headless/Movie Maker çalıştırmasından önce `save.json`'ı oturumun
  scratchpad'ine kopyala, sonra geri koy ve hash karşılaştır. "Yeni oyun" testi `save.old-<zaman>.json` üretir; ancak
  yedekle aynı olduğu doğrulanırsa sil.
- **Geçici test kodu:** `scripts/main.gd`'ye `# GECICI` işaretli satırlar enjekte edilir (scratchpad'deki bir .py ile),
  test sonrası dosya **kendi yedeğinden** geri konur. `git checkout` kullanma; commit edilmemiş işi de siler (bir kez oldu).
- **Satır içi betiklerde ters eğik çizgi kayboluyor:** Bash heredoc içindeki Python'da `\` + satır sonu (GDScript satır devamı) tek satıra birleşti veya harf olarak `n` oldu (bir kez `save_codec.gd`'ye bile girmişti). Ters eğik çizgi içeren düzenlemeleri Write ile scratchpad'e yazılmış bir .py dosyasından yap (`chr(92)`).
- **Uzun satır içi Python** (Bash heredoc / PowerShell here-string) bu ortamda bozuluyor. Betiği scratchpad'e yaz,
  `python <yol>` ile çalıştır; bağımlı adımları `&&` ile zincirle (başarısız düzenleme commit'e gitmesin).
- **Headless girdi testi:** `get_viewport().push_input(event, true)` (headless pencere ölçeği yanlış; `Input.parse_input_event` iletmez).
  Fizik ışını tıklamadan sonra birkaç `physics_frame` bekler.
- **Godot/GDScript notları:** `Variant`'tan tür çıkarımı hata verir (`var x: float = d["k"]` yaz); tamsayı bölmesi uyarısı için
  `floori(a / 2.0)`; `set_pressed_no_signal` düğme grubunu güncellemez; `String.to_upper` Türkçe i'yi bilmez (`UiText.upper_tr`);
  JSON hata satırı sıfırdan sayılır (+1); düğmeler `focus_mode = NONE` (Space'i yutmasın); dünyaya tıklanınca
  `gui_release_focus()` (SpinBox kısayolları yutmasın).
- **Testlerde** `TestCase.new_state()` baskınları ve maceraları kapalı, kahramanı ölü kurar; baskın testleri baskını, kahraman testleri `with_hero(s)` ile kahramanı açar.
- Her adım sonunda Onur'a: ne değişti + Godot'da ne test etmeli (Türkçe, kısa). Zor işlerde önce "Bu görev için High effort önerilir".

---

## 6. Açık konular ve plan

### 6.1 Küçük açık konular (hazır, istenirse hemen yapılabilir)
| Konu | Durum / öneri |
|---|---|
| Prototip fontları (Alegreya SC/Sans, IBM Plex Mono) | Eklenmedi; indirme izin ister. Onur isterse `scenes/ui/main_theme.tres`'e font kaynağı olarak eklenir |
| Sur panelindeki "Sonraki baskın" | Yalnızca panel yenilenince güncellenir; `_refresh_live`'a taşınabilir |
| Ordu sayfası / seçim paneli kaydırma | İkisi de içerik kadar uzuyor. Silahhane paneli (4 birlik) ve kahraman kartlı Ordu sayfası 1080'e ancak sığıyor; birlik sayısı artarsa `ScrollContainer` gerekir |
| `UiText.with_locative` | İsim tamlamasında "n" kaynaştırmasını bilmez ("Tahıl Ambarıda"); yalnızca eğitim binası adında kullanılıyor |
| Harita etiketleri | Komşu karelerde üst üste binebiliyor; yakınlığa göre gizleme veya yalnızca seçili/yakın etiketler düşünülebilir |
| Test araçları | `balance.json › test_tools: true` Ayarlar'da "Tüm hammaddeleri doldur" gösterir; dağıtım öncesi false yapılmalı |
| Denge | Sayılar prototiple aynı. Onur oynadıkça gözlem toplanıp **öneri** olarak sunulmalı (kendiliğinden değiştirme) |

### 6.2 Yol haritası 6 — "Sonrası" (Onur seçecek; başlamadan önce öncelik ve kapsam sorulmalı)
Her seçenek için mevcut mimaride nereye oturduğu ve olası ilk adımlar:

1. **Kahraman sistemi** — `GameStateData.hero` + `core/hero.gd` (seviye, deneyim, can, ekipman?); seferlere katılım
   `Expeditions.send`/`Combat.fight`'a bonus olarak; veri `data/heroes.json`; kayıt v5. Sorulacaklar: kahraman öldürülebilir mi,
   deneyim kaynakları, macera (NPC olmayan görev) olacak mı?
2. **Birden fazla köy** — en büyük mimari değişiklik: köye ait alanlar (`resources, field_levels, building_levels, queue,
   troops, training_queue, raid…`) ayrı bir `VillageState`'e taşınır; `GameStateData.villages[]` + etkin köy; core
   fonksiyonları köy alır; sefer kaynağı köy; harita yerine "yeni köy kur" (Boş arazi metni zaten ipucu veriyor). Kayıt göçü:
   mevcut durum → tek köy. **High effort, önce tasarım oturumu.**
3. **Yapay zekâ rakip beylikler** — haritada yeni yer türü (`MapSite.kind = "rival"`), zamanla büyüyen durum
   (`World.update_site` benzeri), kendi baskınları (`Raids` genellemesi), diplomasi yok/var? Veri `data/rivals.json`.
4. **Anadolu/Osmanlı temalı yeni binalar** (kervansaray, bedesten, hamam, cami…) — veri odaklı olduğu için çoğu yalnızca
   `buildings.json` + yeni etki anahtarı (`BuildingDef.EFFECT_KEYS`) + `UiText.building_effects` metni + `village_layout`
   arsası + `visuals.json`. En düşük riskli genişleme; önce Onur'dan her binanın etkisi alınmalı.
5. **Stil denemesi (tek gerçek 3B model)** — ✅ Tüm köy binaları modellendi (§4.19); sırada istenirse araziler ve harita kareleri. Sözleşme: yeni `.tscn` `apply_visual(info)` uygular ve bir
   `CollisionObject3D` içerir, `visuals.json`'da ilgili varlık için `min_level` kuralı eklenir. Ölçek 1 m, arsa 4×4 m.
   Kod değişmez. (CLAUDE.md §2.3: Onur istemedikçe sanat işine geçilmez.)
6. **Mobil uyarlama** — `canvas_items` ölçekleme ve dokunma girişi (touchpad hareketleri, fareden bağımsız etkileşim) hazır;
   eksikler: büyük dokunma hedefleri, dar ekran yerleşimi (sağ/sol paneller çekmece olmalı), Space/1–6 kısayollarının dokunmatik karşılıkları.
7. **Çok oyunculu sunucu** — core zaten saf; `GameState.request_*` → ağ komutuna, `Simulation.advance` → sunucuda.
   Önce yetkili sunucu modeli, zaman/hile, kayıt yerine veritabanı kararları. **Tasarım oturumu gerekir, High effort.**

**Seçilen (2026-09-29):** 4 temalı binalar — Değirmen + 3 zanaat ocağı ✅, Hamam ✅, Ahır ✅, Silahhane ✅ (CLAUDE.md §4.16).

**İlk öneri:** Onur'a 6.2'den önceliğini ve oyundaki izlenimlerini (denge, eksik hissettiren yerler) sor.
Düşük riskli, oynanışı hemen zenginleştiren seçenekler 4 (temalı binalar) ve 1 (kahraman); mimariyi en çok etkileyen 2 ve 7.
