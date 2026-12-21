# Bölgeler ve Zafer Puanı, unvanlar, sıralama, tempo

> CLAUDE.md'den taşındı (2026-12-13; bağlamı küçültmek için). Metin aynen; bölüm numaraları korunur.
> Bu konudaki kararlar burada güncellenir; CLAUDE.md'deki dizin satırı gerekirse düzeltilir.

### 4.23 Bölgeler ve Zafer Puanı (oyun planı adım 2; uygulandı)
- **2026-12-16'dan beri bölgeyi merkezin sahibi değil, bölgedeki nüfusu en yüksek taraf tutar ve ZP köylerde birikir: §4.64.** Aşağısı tarihçedir.
- **Kararlar (Onur, 2026-12-04):** bölge merkezleri rakip beylikler; her kare en yakın merkezin bölgesi; rakip sayısı **6** (`rivals.json › count`); bölgenin günlük ZP'si = beyliğin **başlangıç seviyesi** (1–3; uzaktaki güçlü beylik daha değerli); ZP merkezde birikir, fethedince birikmiş ZP de geçer; **tabi beylik kendi adına biriktirmeye devam eder** (oyuncuya ZP vermez); başkent ve Göçer köyleri ZP vermez; rakipler birbirinin bölgesini almaz; tur **30 oyun günü**, bitince ZP donar, en çok ZP kazanır; **oyun biter, dünya durur** (Görkem'in kararı, 2026-12-13; önceden "oyun serbest devam eder"di: `Victory.is_finished` = tur bitti ve sonucu var; `Simulation.advance` bitiş anından sonrasını işlemez, yalnızca saat ilerler; komutlar `Commands.FAIL_ROUND_OVER`; testlerin "tur kapalı" durumu (sonuçsuz `round_over`) bitmiş sayılmaz, kayıt okunurken sonuçsuz bitmiş tura sonuç doldurulmaz).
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

### Nüfus seviyeyle artar (Görkem'in isteği ve seçimi, 2026-12-15)
- "Geliştirmelerin kaç nüfus arttırdığını maliyet kısmında göster; her geliştirme 1 nüfus arttırmasın, zamanla
  artsın." Seçilen "orta": `balance.json › population_per_level` [1, 1, 1, 2, 2, 2, 3, 3, 3, 4] (seviyeye çıkınca
  kazanç; listeden yüksekte son değer). `BalanceDef.population_gain(seviye)` / `population_at(seviye)` (toplam).
  `Economy.village_population`, `Rivals.template_population`, `tools/quest_difficulty.gd`, nüfus uçuşu (EntityView)
  bunu kullanır. Seçim panelinin maliyet çiplerinde nüfus simgesiyle "+N" (`CostChips.show_cost(..., population)`).
- Eşikler "aynı oranda" (Görkem'in seçimi): `tools/tempo_sim.gd -- 40` eski ve yeni formülle; nüfus oranı 5. gün
  1,33, 10. 1,64, 15. 1,70, 20. 1,78, 25. 1,93, 30. 1,98. Her eşik eski oyunda ulaşıldığı günün oranıyla: unvanlar
  100→135 (5,2. gün), 200→330 (11,7), 350→600 (16,2), 600→1130 (23,6); nüfus görevleri 50→55, 150→245, 250→425,
  400→690, 500→890, 800→1600 (görev metinleri dahil); eşkıya baskınının bölen 12→18; şehir görünümünde ev başına nüfus
  10→17. Görev sırası yeniden yazıldı. Tahıl tüketimi nüfusla arttığı için bilerek ölçeklenmedi (daha çok tahıl).

### 4.64 Bölgeyi nüfus tutar, ZP köyde birikir (Görkem'in isteği ve kararları, 2026-12-16; uygulandı)
- **İstek:** "Bölge sahibi olmanın yolu, o bölgedeki en yüksek nüfus yoğunluğuna sahip olmak olsun. Bölgeyi ele geçiren
  günlük zafer puanlarını toplamaya başlar. Zafer puanları her köyün kendisinde birikir. Köylere tıkladığımızda kaç
  zafer puanı biriktirdiğini görelim. Mancınık ile o köyü tamamen yıkarsak zafer puanları silinir. Reis ile o köyü
  alırsak, zafer puanları ile bize geçer." Görkem'in seçimleri: beylikler de yarışır; ZP nüfusa göre paylaşılır; "tamamen
  yıkmak" = Konak 0; takımlarda takımın toplamı.
- **Kural (`core/Victory`):** bölgeler ve günlük ZP'leri aynı (merkez = beyliğin başlangıç karesi, kare en yakın merkezin
  bölgesi; tek oyunculuda `vp_per_day_per_level` × başlangıç seviyesi, çok oyunculuda bantlar). Bölgeyi bölgedeki nüfusu
  en yüksek **taraf** tutar: oyuncu (`"p<id>"`; bütün köyleri, başkent ve Göçmen köyleri dahil — eskiden ZP vermezlerdi),
  takım (`"a<id>"`; ittifak üyelerinin toplamı) ya da beylik ailesi (`"r<kare>"`; ana beylik, kurduğu köyler, aldığı
  beylikler, tabi olsa da; her yer `Rivals.template_population(level)` ile). Eşitlikte tutan bırakmaz (`Region.holder`
  kayıtta); nüfusu olmayan bölgeyi kimse tutmaz. Günlük ZP tutan tarafın o bölgedeki köylerine/yerlerine nüfusları
  oranında yazılır: `VillageState.vp`, `MapSite.vp`.
- **Kod:** `Victory.tally` (bölge → taraf → nüfus ve üyeler), `refresh` (tutan, `Region.population`, `lead` = en kalabalık
  üye, `shares` = üye anahtarı `"v<köy>"`/`"s<kare>"` → pay; kayıtta değil), `accumulate` her simülasyon adımında
  refresh eder (tutanlar adımın başındaki nüfusla), `holder(s, region)` artık en kalabalık üyeyi döndürür (harita rengi),
  `side_of_village/site/player`, `side_name`, `player_share`, `member_vp_per_day`; `player_vp` = köylerin ZP'si;
  `standings` başında refresh eder. `Titles.regions_held` = payı olan bölge sayısı.
- **Fetih:** `Rivals.conquer` beyliğin ZP'sini köye, `RivalGrowth.take_village` köyün ZP'sini beyliğe aktarır; PvP fethinde
  köy nesnesi el değiştirir, ZP onunla gider. Beyliğin başka beyliği alması (`_annex_rival`) ZP'yi yerinde bırakır.
- **Mancınık:** `balance.json › siege.keep_levels` artık boş, `capital_keep_levels: {konak: 1}` (başkentte). Konak'ı 0'a
  inen köy yıkılmış sayılır (`Siege.RAZE_BUILDING`): `building_strike` sonucunda `razed`, `vp_lost`; köyün ZP'si silinir,
  köy sahibinde kalır, Konak yeniden kurulur. Raporda "· köy yıkıldı, N Zafer Puanı silindi". Mancınık beyliklere karşı
  yine etkisiz.
- **Kayıt v56:** bölgede `holder` (eski `vp` yok), köyde ve beylik yerinde `vp`; eski kayıtta bölgenin `vp`'si merkezdeki
  köye ya da beyliğe aktarılır (`Region.legacy_vp`, `SaveCodec._decode_victory`), okununca `Victory.refresh`.
- **Arayüz:** harita karesi panelinde köy ya da beylik varsa "Zafer Puanı: N biriken · günde +M" (ya da "bölgeyi
  tutmuyor"), her karede "Bölge: X bölgesi · günde N ZP · tutan: Y · nüfus P (seninki Q)". Kural metinleri (Nasıl Oynanır,
  yardım, sıralama sayfası, kurulum formu, üst çubuk ipucu, görev ve unvan açıklamaları, `victory.json`) yenilendi.
- **Testler:** `test_victory.gd` (nüfus tutar, eşitlik, nüfusa göre pay, takım toplamı, Konak yıkımı ZP siler, eski kayıt
  göçü), `test_rival_growth` (köyün ZP'si beyliğe geçer). 783 test.
- **Ölçüm (`tools/tempo_sim.gd -- 30 25 42`, geçici satırla; savaşmayan yapay oyuncu):** oyuncu kendi bölgesini yalnızca
  ilk ~2 gün tuttu (2,2 ZP), sonra beylikler hızla büyüyüp (5. günde seviye 6, 10. günde 8) bölgeye köy kurunca bölgedeki
  nüfusları (seviye 10 şablonu 491, köyleriyle 1.000'i aşar) geçilemedi; 30. günde nüfus 1.537, 0 bölge. Bölgeyi almak
  için beylik yerlerini fethetmek gerekiyor (fetih hem rakibin nüfusunu siler hem oyuncununkini ekler). Denge önerisi
  Görkem'e soruldu (ör. beylik nüfusuna çarpan); sayı değişmedi.

### Takım bölgesi ve çevrimiçi ZP görünümü (Görkem'in 3'e 3 + 5 YZ denemesi, 2026-12-21)
- **Bildirim:** "Köyüm ile takım arkadaşım Murad'ın (YZ) köyü aynı bölgede, buna rağmen bölge bizde değil; takımın
  nüfusu toplanmalı, ZP köyler arasında paylaşılmalı." **Kök neden:** takım toplamı zaten doğru (`Victory.tally`,
  §4.64). Sunucu dünyasında Kumamoto bölgesinde Kızıl Takım 81 (Görkem 36 + Murad 23 + Orhan 22; Orhan'ın köyü de bu
  bölgede), Kumamoto beyliği (seviye 4, köy şablonu) 112: bölgeyi beylik tutuyor. Köylerde biriken ~0,9 ZP takımın
  bölgeyi bir süre tuttuğunu gösteriyor. Kare panelinde takımın toplamı "(seninki 81)" yazıyordu: yanıltıcı.
- **Görkem'in kararları:** beylikler olduğu gibi tam nüfusla yarışır; takımın ZP'si köylere nüfusa göre bölünür (eşit
  pay değil). Kural değişmedi.
- **Düzeltmeler:** panelde takımdayken "(takımınınki N)" (`selection_panel._add_region_details`). Sunucu görüntüsü
  (`ViewBuilder.public_player`) başka oyuncuların köylerindeki ZP'yi (`vp`) ve savaş puanlarını (`battle_points`)
  siliyordu; istemci sıralamayı görüntüden hesapladığı için çevrimiçinde başkalarının ZP'si, saldırı ve savunma puanı
  0 görünüyordu (Sıralama, Takımlar, kare panelinde "biriken"). Artık herkese açık. Kayıt biçimi değişmedi. Test
  `test_server.gd › test_view_keeps_other_players_vp_and_battle_points`.
