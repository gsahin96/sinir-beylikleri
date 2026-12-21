# Ordu, harita, seferler, baskınlar, pazar

> CLAUDE.md'den taşındı (2026-12-13; bağlamı küçültmek için). Metin aynen; bölüm numaraları korunur.
> Bu konudaki kararlar burada güncellenir; CLAUDE.md'deki dizin satırı gerekirse düzeltilir.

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
- **Savaş gücünün dökümü (Görkem'in isteği, 2026-12-14: "saldırı ve savunma gücü nereden geliyor, Sur, kahraman ve
  hükümdar etkisi anlaşılsın"):** `core/BattlePower`; savaş raporlarında `power` = `{"attack": taraf, "defense": taraf}`,
  taraf `{"total", "lines": [{key, gain, value?, id?, level?, ids?, share?, civ?, walled?}]}`, satırların `gain` toplamı
  savaşın gücü (`reconcile`: açıklanamayan fark varsa `other` satırı; testlerde hiç çıkmaz). Saldırı: askerlerin çıplak
  gücü → birlik çarpanları (donanım `Research.stat_factor`, Medrese `ResearchTree.unit_factors`, İbadethane
  `CivEffects.ATTACK`, ordudaki hükümdar `RulersDef.ATTACK`, medeniyet) → ordu çarpanları (kahramanın saldırı puanı,
  surlu hedefe hükümdar) → kahramanın kendi saldırısı. Savunma: sabit (köyün kendisi, Sur/Murus…, rakibin suru) →
  askerler (`Combat.fight` artık `cavalry_share` döndürür; sahipsiz obada/vahada çarpan yok) → donanım, Medrese →
  kahramanın savunması → oranlı bonuslar (Sur, Roma güçlü sur, Medrese › Nöbet, İbadethane, hükümdar, kahramanın
  savunma puanı; ara toplama uygulanır). Kaynaklar: `Raids.defend` (köy; saldıran tarafı `attacker["power"]` ile
  verilir, yoksa yalın), `Pvp.arrive`, `Expeditions` (oba, vaha, beylik), `Raids._intercept`, `JointAttacks` (grupların
  satırları `merge`; kampa saldırı). Keşiflerde yok. Rapor ekranı (`reports_page._add_power`): en altta "Saldırı gücü X · Savunma
  gücü Y (ayrıntı için üstüne gel)"; her birinin üstüne gelince döküm ipucu olarak açılır (`PowerLabel`,
  `UiText.power_tooltip`: kalem adı `UiText.power_line_label`, medeniyete göre bina adı, oranı, katkısı, toplam; Görkem,
  2026-12-14: "saatlik üretimin üstüne gelince görünmesi gibi"; önce iki sütun açıktı). Eski raporlarda düz satır. Kayıt sürümü değişmedi (rapor alanı). Testler `tests/test_battle_power.gd`.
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

### Haritada ordu bilgisi ve yerin raporları (Görkem, 2026-12-15)

- **Yürüyen ordu / kahraman işaretine tıklama:** işaretlerin çarpışma şekli yok; `MapView._on_camera_clicked`
  tıklanan noktaya ekranda en yakın işareti (38 px içinde; kendi seferleri, beylik ordusu, gelen oyuncu saldırısı,
  ortak saldırı, eşkıya baskını) seçer ve yanında 8 sn kalan bir kart açar: sefer türü, hedef ve koordinat, nereden,
  birlikler, kahraman (seviye, can, taşıma), hükümdar, ganimet, varışa kalan. Oyuncu saldırısının birlikleri
  bilinmez. İşaret yoksa tıklama eskisi gibi kareyi seçer.
- **Yerin son raporları:** oba, vaha, damar veya başka oyuncu köyü seçilince seçim panelinde "Raporlar" satırı ve o
  kareye ait son 4 rapor (keşif, yağma, savunma; maceralar hariç), zafer yeşil / başarısız kırmızı, ne kadar önce;
  tıklayınca Raporlar sayfası o raporla açılır (`EventBus.report_requested`). `SelectionPanel._add_tile_reports`.

### 4.66 Yürüyüş modülü: yol süresi ve taşıma tek yerde (Görkem'in onayı, 2026-12-18; uygulandı)
- **Nereden:** `/improve-codebase-architecture` taramasının 3. adayı; `/grill-me` ile kararlar: yedi yolculuğun hepsi tek
  modülden geçer, **sayılar aynı kalır**, taşıma da modüle girer, modül ayrı dosya.
- **`core/March`** (`scripts/core/march.gd`): `seconds(ax, ay, bx, by, speed)` her yolcunun ortak kısmı (nehirli yol
  uzaklığı ÷ hız × 3600 ÷ oyun hızı × mevsim); `slowest_speed`; `army_speed(troops, with_hero, rulers)` (oyuncu ordusu:
  en yavaş birlik, kahraman, `march_bonus` = Yol bilgisi + hükümdar + medeniyet, kahraman katılırsa `hero_bonus` =
  ayakkabı); `army_seconds` (bağlam köyünden); `army_carry(troops, with_hero)` (birlikler + kahraman, × taşıma çarpanı,
  kahraman katılırsa çanta). `Expeditions.travel_time / slowest_speed / march_bonus / hero_march_bonus` kalktı.
- **Yolcular ve hızları:** seferler, ortak saldırı (`JointAttacks._travel`), desteklerin dönüşü, valinin yağması, bot,
  seçim paneli ve gönderme penceresi `army_speed`; kervan `Caravans.speed` (Yol bilgisi + Ulak); eşkıya baskını
  `raids.json › march_speed`; beylik ordusu ve gözcüsü `slowest_speed` (bonus yok).
- **Bilerek korunan farklar** (Görkem sonra karar verecek): kervan medeniyet hızını almaz; beylik orduları ve gözcüleri
  hiçbir hız bonusu almaz (Viking beyliği Viking yürüyüş bonusunu almaz); eşkıya baskını sabit hızla yürür; uyarı
  süreleri en az `min_warning_seconds` / `attack_min_warning_seconds`.
- **Doğrulama:** yedi yolculuğun süresi üç oyun hızında, ilkbahar ve kışta değişiklikten önce ve sonra 9 ondalığa kadar
  aynı (geçici anlık görüntü aracı, silindi). Görünür tek değişiklik: gönderme penceresinin "Taşıma" önizlemesi artık
  kahramanı ve çantayı sayıyor (eskiden yalnızca birlikler × taşıma çarpanı). Testler `tests/test_march.gd` (önizleme ≈
  gerçek ganimet: ganimet kaynaklara orantılı bölünüp aşağı yuvarlandığından kaynak sayısı kadar eksik olabilir).

### 4.67 Çarpışma modülü: bir ordunun saldırısı tek yerde (Görkem'in onayı, 2026-12-18; uygulandı)
- **Nereden:** `/improve-codebase-architecture` taramasının 1. adayı; `/grill-me` ile kararlar: iki adım (saldıran taraf,
  savaş sonrası), savunan taraf (`Raids.defend`) dışarıda, **sonuçlar ve raporlar aynı kalır**, kamp saldırısına Hamam
  iyileştirmesi (ayrı değişiklik), modül ayrı dosya.
- **`core/Engagement`** (`scripts/core/engagement.gd`):
  - `attacker_side(troops, with_hero, walled_target)`: saldıran tarafın savaşa girdiği hali, bağlam oyuncusu ve ordusu
    (Rulers.begin_army çağıranda) gözünden: `factors` (Research.factors), `multiplier` (1 + kahraman katılırsa saldırı
    bonusu + surlu hedefse Fatih/Traianus bonusu), `hero_attack`, `carry` (taşıma çarpanı, kahraman katılırsa çanta),
    `hero_carry`, `power` (BattlePower.attack_side). Surlu hedef: oyuncu köyü ve rakip beylik; oba, vaha, takım kampı ve
    yoldaki baskın ordusu surusuz.
  - `settle(report, o)`: saldıranın savaş sonrası: kazandıysa Hamam iyileştirmesi + görev sayacı (oran verilmezse
    bağlamdan; ortak saldırıda grubun önceden hesaplanan oranı, çünkü Marcus Aurelius orduya bağlı), kahramanın deneyimi ve
    canı (ya da turlu savaşta önceden hesaplanan `hero_report`), `Rulers.after_battle`, raporun ortak alanları (win, sent,
    lost, healed, defenders, defender_losses, loot, carry_factor ≠ 1 ise, attack, defense, power, points). Dönen
    `{healed, hero_alive}`.
  - `returning(survivors, healed, conquered)`: eve dönenler (fetihte Reisler köyde kalır).
- **Kullananlar:** `Expeditions._arrive` (beylik, oba, vaha), `Pvp.arrive` (anlık), `Battles._combined_attacker` ve
  `_attacker_report` (turlu), `JointAttacks._resolve` (grup başına) ve `attack_camp`, `Raids._intercept` (yolda
  karşılama). Puan paylaşımı, fetih, vaha ilhakı, kamp tablosu ve savunan taraf yollarında kaldı.
- **Doğrulama:** test takımının ürettiği bütün raporlar (215; kahramanlı PvP, kahramanlı ortak saldırı, Hamam'lı kamp ve
  koçbaşılı beylik seferi için geçici senaryolarla) iki adımdan önce ve sonra birebir aynı (geçici kayıt kancası ve
  senaryolar silindi).
- **Davranış değişikliği (Görkem'in onayı):** takım kampına saldırıp kazananın Hamam'ı artık düşenlerinin bir kısmını
  iyileştirir ve iyileşenler eve döner (eskiden hiç iyileşmiyordu). Kamptakilere giden savunma kopyasından `healed`
  çıkarılır (saldıranın iyileşenleri savunanınki gibi görünmesin).
- **Bilerek korunan farklar** (Görkem sonra karar verecek):
  - Birden çok grubun gücünü birleştirmenin iki yöntemi var: turlu savaş (`Battles._combined_attacker`: birim çarpanları
    adet ağırlıklı, ordu çarpanı saldırı ağırlıklı) ve anlık ortak saldırı (`JointAttacks._resolve`: ordu çarpanı birim
    çarpanlarına katılır). Sonuçlar yakın, aynı değil.
  - ~~Seferde, PvP'de ve turlu savaşta rapordaki taşıma çarpanı kahramanın sonucundan sonra hesaplanır~~ — kalktı
    (2026-12-21, aşağıda "Raporda taşıma kapasitesi"): artık sonucundan önce, ganimetle aynı.
- Testler `tests/test_engagement.gd`.

### 4.68 Değer kaynakları: dört değerin toplamı ve açıklaması aynı satırlardan (Görkem'in onayı, 2026-12-18; uygulandı)
- **Nereden:** mimari tarama adayı 2. Görkem küçük seçeneği seçti: genel bir "değer modülü" yok; yalnızca ekranda
  açıklaması gösterilen dört değer. Sayılar aynı.
- **Kaynak satırları** (`{"key", "value"}`, etkisizler yok; `Combat.nonzero`): `March.bonus_parts` (tree, ruler, civ;
  `if_joined` ile sahip olunan hükümdar ve ayakkabı), `Combat.carry_parts` (tree, civ, bag), `Training.time_parts`
  (çarpanlar: building, settler_civ, settler_ruler, blessing, infantry_civ, tree), `Economy.upkeep_parts` (çarpanlar:
  stable, tree). `march_bonus`, `carry_factor`, `unit_time`, `unit_upkeep` bu satırlardan hesaplanır; Genel Bakış
  ipuçları `UiText.value_sources` ile aynı satırları yazar, kural ve açıklama ayrışamaz.
- **Düzelen kaymalar:** taşıma ipucu Osmanlı'nın +%15 yağma taşımasını "Medrese › Heybe" diye gösteriyordu (araştırma
  yokken bile); eğitim süresi ipucu sabit metindi (Cami, Buşido, Osman Gazi, medeniyetin Göçmen indirimi yoktu).
- Savaş gücü dökümü (`BattlePower`) ayrı kaldı: `reconcile` farkı "diğer" satırında gösterir. Testler
  `tests/test_value_sources.gd` (toplamlar eski formüllerle aynı).

### Taşıma oyun hızıyla artar (Görkem, 2026-12-21: "askerlerin hareket hızı oyun hızı ile nasıl artıyorsa taşıma kapasitelerini de arttır")
- **Aynı gün değişti (Görkem: "taşıma kapasiteleri gerçekten çok fazla oldu, oyun hızının karekökü şeklinde"):** çarpan
  artık `Combat.speed_carry(s)` = √hız (×2'de ×1,41, ×25'te ×5, ×200'de ×14,1); aşağıdaki "tam oyun hızı" yerine her
  yerde bu (`carry_factor`, `Raids.defend` varsayılanı, `Caravans.capacity`, arayüz). Testler ×√25 ve ×√4, kervanda ×√9.
- Görkem'in seçimleri: tam oyun hızı kadar (×2'de ×2, ×200'de ×200; uyarıldı: ×200'de bir Akıncı 18.000 taşır, en
  büyük depo 16.000); oyuncu orduları ve kahraman, eşkıya ve beylik orduları, kervanlar.
- Kod: `Combat.carry_factor` × `s.speed` (oyuncu yağması, PvP, turlu savaş, ortak saldırı, önizleme `March.army_carry`,
  vali ve yapay zekâ; kahramanın taşıması bu çarpanla); `Raids.defend` saldıran sözlüğü taşıma vermezse (eşkıya
  baskını, beylik saldırısı) oyun hızı; `Caravans.capacity` × oyun hızı. `carry_parts` (Medrese, medeniyet, çanta)
  toplanabilir oranlar olarak kalır; Genel Bakış, birlik kartı, kahraman kartı ve haritadaki sefer bilgisi taşımayı
  oyun hızıyla gösterir. ×1'de hiçbir şey değişmez; kayıt biçimi aynı. Testler `test_march.gd ›
  test_carry_grows_with_game_speed`, `test_caravans.gd › test_caravan_capacity_grows_with_game_speed`.

### Raporda taşıma kapasitesi kahramanı sayar, üstüne gelince kırılım (Görkem, 2026-12-21)
- **Bildirim (ekran görüntüsüyle):** "19 samuray 1 kahraman, taşıma kapasitesi 983 yazıyor, taşıdıkları 2.417. Çanta
  sayesinde oluyorsa taşıma kapasitesinde öyle yazsın; 19 × 45 = 855, kahraman 1.250, diğer bonusları üstüne ekle ve
  üstüne geldiğimde bunlar yazsın." **Kök neden:** ganimet doğruydu ((855 + 1.250) × 1,15 Japon = 2.420; 4 × 599 + 21
  altın), rapordaki kapasite (`ReportsPage._capacity`) yalnızca sağ kalan askerleri sayıyordu; kahramanın taşıması
  rapora yazılmıyordu.
- **Düzeltme:** `Engagement.settle` rapora `hero_carry` (ganimetteki kahraman taşıması; ortak saldırıda grubun) ve
  `carry_parts` (Medrese, medeniyet, çanta; hesaplandığında boş da olsa) yazar; taşıma çarpanı kahramanın sonucundan
  önce hesaplanır (§4.67'deki korunan fark kalktı: kahraman savaşta ölünce de raporda çantası sayılır, ganimet de
  öyle alınmıştı). `Raids.defend` savunanın raporuna saldıranın `hero_carry`'sini yazar. Arayüz: kapasite = (sağ
  kalanlar + kahraman) × çarpan; üstüne gelince `ReportsPage.capacity_breakdown` ("19 Samuray × 45 = 855",
  "Kahraman 1.250", "Taban", "Artış: Japonya +%15, …", "× oyun hızı N", "Kapasite"). Eski raporlarda ve ortak
  saldırıda kaynaklar yoksa tek çarpan satırı. Kayıt biçimi aynı (rapora yeni alanlar). Test `test_march.gd ›
  test_preview_carry_equals_actual_loot` (rapordaki kapasite = önizleme, kayıttan okunan rapor da).
