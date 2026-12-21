# Vali

> CLAUDE.md'den taşındı (2026-12-13; bağlamı küçültmek için). Metin aynen; bölüm numaraları korunur.
> Bu konudaki kararlar burada güncellenir; CLAUDE.md'deki dizin satırı gerekirse düzeltilir.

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
- **Çevrimiçinde ilk köyde otomatik geliştirme yok (Görkem, 2026-12-15):** `AutoBuild.allowed(s)`: çevrimiçi
  oyunda insan oyuncunun başkentinde (oyuna başladığı ilk köy) kapalı; yeni köylerde ve yapay zekâ oyuncularda açık,
  tek oyunculuda her yerde. `is_active` bunu da ister (eski kayıtta açık kalmış olsa bile çalışmaz); komut
  `set_auto_develop` açarken `not_allowed`; Konak panelinde kutu gizli, açıklama yazar. Test
  `test_auto_build.gd › test_online_capital_has_no_auto_develop`.

### Odak eğitimi gelirle orantılı, oyun hızından bağımsız (Görkem, 2026-12-21: "YZ'ler çok yavaş gelişiyor")
- **Teşhis:** Görkem'in çevrimiçi ×200 dünyasının kopyası headless ilerletildi (geçici araç). YZ'ler 4. günden beri
  büyümüyordu (Murad'ın arazi toplamı 3,8. günde 31, 14,6.'da 37). Baskınları, beylik saldırılarını, YZ saldırılarını
  kapatmak hiçbir şey değiştirmedi; odağı Ekonomi yapınca 3 günde 37 → 54. Saldırı ve Savunma odakları gelirin
  tamamını askere veriyordu.
- **Kök nedenler (`AutoTrain`):** (1) `share_limit` bütçeyi `production_per_hour` ile hesaplıyordu; bu gerçek saat
  başınadır (hız dahil), sipariş ise her oyun saatinde: bütçe oyun hızı kadar büyüktü (×200'de gelirin 80 katı). Artık
  ÷ hız (oyun saati başına). (2) Zayıf köyde her siparişin en az 1 birliği gelir payını aşıyordu (2. seviye arazilerle
  saatte 72 kereste, Mızrakçı 95): her oyun saatinde gelirden pahalı birlik. Artık `next_batch_time` en az
  `unit_hours` (bir birliğin bedelinin train_share × oyun saati gelirinde biriktiği süre) bekler; "en az 1" kalır
  (0'a izin vermek eğitimi "vakti geldi" durumunda kilitliyor, simülasyon aynı anı sonsuz işliyordu).
- **Sonuç (aynı dünya, 8 oyun günü):** YZ nüfusları ~45 → 107–146, baskınsız 137–144 (baskınlar artık asıl fren
  değil). ×1'de davranış aynı. Testler `test_auto_train.gd › test_focus_training_budget_follows_income_at_any_speed`,
  `test_focus_village_grows_fields_at_high_speed`.
