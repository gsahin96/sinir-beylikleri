# Veri katmanı, durum, simülasyon ve kayıt

> CLAUDE.md'den taşındı (2026-12-13; bağlamı küçültmek için). Metin aynen; bölüm numaraları korunur.
> Bu konudaki kararlar burada güncellenir; CLAUDE.md'deki dizin satırı gerekirse düzeltilir.

### 4.9 Veri katmanı (uygulandı)
- `scripts/core/data/`: `GameDb` tüm JSON'ları okur, doğrular ve tipli tanımlara (`ResourceDef`, `FieldsDef`, `FieldTypeDef`, `BuildingDef`, `BalanceDef`, `VisualsDef`) çevirir. `DataCheck` hata mesajlarını `dosya › yol: açıklama` biçiminde toplar.
- `GameData` autoload'u yalnızca `GameData.db` (bir `GameDb`) sunar; veri hatalıysa ana sahne oyunu başlatmaz, hataları ekranda listeler.
- `_` ile başlayan anahtarlar açıklamadır, yok sayılır. Bilinmeyen anahtar hatadır (yazım hatası yakalamak için).
- Bina etkileri kimliğe göre değil etki anahtarına göre toplanır (ör. `construction_time_factor` taşıyan tüm binalar). Kodda bina kimliği sabit yazılmaz; `db.buildings_with_effect(...)` kullanılır.
- Birlik, NPC, harita ve görev verileri kendi fazlarında `data/`'ya eklenecek.

### 4.10 Durum, simülasyon ve kayıt (uygulandı)
- **Tek pencere yazar (Görkem, 2026-12-13 gece):** aynı oyun Kayıtlı Oyunlar'da üç kez görünüyordu; günlükler iki oyun
  penceresinin üst üste açık olduğunu gösterdi: yeni pencere açılışta kaydı kaldırıyor, eskisi 3 sn'lik otomatik
  kayıtla aynı oyunu `save.json`'a geri yazıyordu, her açılışta bir kopya daha. `SaveSystem` artık son yazdığı oyunun
  harita tohumunu tutar (`_owned_seed`); kayıt başkasınca kaldırılmış ya da başka oyunla değiştirilmişse yazmaz, bir kez
  uyarır ("Oyun başka bir pencerede açılmış…"). Kendi kaldırma/açma işlemleri (`archive_current`, `discard_current`,
  `activate`) ve `root` değişimi sahipliği sıfırlar. Test `test_saved_games.gd › test_other_window_takes_over_the_save`;
  iki gerçek pencereyle denendi (tek kopya). Ayrıca Kayıtlı Oyunlar'da son oynanış / son kayıt / son giriş kendi
  satırında (bilgi satırının sonundayken kesiliyordu).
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

### 2026-12-18: headless denetim oyuncunun kaydına dokunmaz
- **Hata (Görkem: "Roma oyununda ikinci köy, kapatıp açınca görünmüyordu; oyun hâlâ doğru kapanmıyor"):** kapanış
  değil. Oyun açıkken çalışan betik denetimi (`--headless --path . --quit`, §4.8) ana sahneyi açıyor, `main.gd` de
  açılış kuralıyla oynanmış oyunu kayıtlı oyunlara kaldırıyordu (`save.json` → `save.old-…`). Açık pencere
  `_may_write` ile "başka pencerede açılmış" deyip kaydetmeyi bırakıyor; o andan sonraki ilerleme kayboluyor,
  yeniden açılışta oyun Kayıtlı Oyunlar'da eski hâliyle duruyordu.
- **Düzeltme:** `main.gd` headless çalışmada (sunucu kipi ondan önce ayrılır) kaydı okumaz, kaldırmaz, otomatik
  kayıt başlatmaz. Birim testi için uygun bir dikiş yok (sahne açılışı); kırmızı/yeşil denetim ayrı `APPDATA` ile
  `--quit` çalıştırıp `save.json`'un yerinde kaldığına bakmaktı.
- **Kahraman (aynı gün):** çantalar bineğin yarısı kadar düz taşıma da verir (`carry` 30/60/100/150); yüzdesi
  (`army_carry_pct`) seferde kahramanınki dahil ordunun toplamına zaten uygulanıyordu.
