# Rakip beylikler

> CLAUDE.md'den taşındı (2026-12-13; bağlamı küçültmek için). Metin aynen; bölüm numaraları korunur.
> Bu konudaki kararlar burada güncellenir; CLAUDE.md'deki dizin satırı gerekirse düzeltilir.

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
- **Akıl ve güç (Görkem'in isteği ve seçimleri, 2026-12-14: "obaları ve beylikleri daha zeki ve güçlü yap, gerçek
  oyuncuyu zorlasın; boşu boşuna saldırıyorlar; beyliklerin gözcüsü olsun, oyuncuları gözlesinler; daha hızlı
  gelişsinler"):** önceden beylik, saldırı vakti gelince ordusunun yarısını savunmaya bakmadan en yakın köye yolluyordu.
  - **`core/RivalMind`** (`Rivals._try_launch` kullanır): hedef = beyliği son `grudge_hours` (48) oyun saatinde keşfeden
    ya da ona saldıran oyuncunun en yakın köyü (`note_grudge`, `Expeditions._arrive` rakibe varan her keşif/yağmada;
    `MapSite.grudges`), yoksa en yakın köy. Hedef hakkında `intel_max_age_hours` (12) oyun saatinden yeni bilgi yoksa
    gözcülerinin `scout_share`'i (yarısı, en az 1) keşfe çıkar (`Expedition.TYPE_RIVAL_SCOUT`, `s.rival_scouts`; oyuncuya
    görünmez, uyarı yok): varınca köyün, kasabanın ve desteklerin gözcüleriyle `Scouting.duel` (savunan gözcüler ölmez);
    başarılıysa `read_village` (donanımlı piyade/atlı savunma toplamı, köyün sabit savunması ve çarpanı, Sur seviyesi ve
    seviye başı etkisi) `MapSite.scouted[köy]`'e yazılır. Oyuncuya her durumda `REPORT_DEFENSE` + `scout: true`
    ("X keşfi: köyün") ve bildirim; başarısızsa beylik bir saldırı aralığı bekler. Sağ kalan gözcüler beyliğe döner.
    Bilgi varsa `plan_army`: birliklerin `army_share` (0,8) kadarından onda birer adımla savunmayı `power_ratio` (1,3)
    katı güçle yenecek en küçük ordu (beyliğin birimlerinin çarpanı 1; atlı payına göre piyade/atlı savunma karışımı);
    yetmezse ve köyde Sur varsa koçbaşıların hepsi katılır (`Siege.levels_destroyed` ile yıkacağı seviyeler
    `expected_defense`'ten düşülür); yine yetmezse saldırmaz, bekler. Bilgi eskiyse (oyuncu sonradan güçlendiyse)
    beylik eski bilgiyle küçük ordu yollayıp yenilebilir: bilgi 12 saatte eskir, sonra yeniden keşfeder.
  - **Sayılar ("Belirgin")**: seviye S→S+1 12 × 1,25^S oyun saati (seviye 10'a ~16 oyun günü; önceden 18 × 1,3^S, ~31
    gün; tempo aracıyla ölçüldü: 5. gün sv 6, 10. gün sv 8, 15. gün sv ~10); birlikler ×1,5 (mızrakçı 15 + 9·S, kılıç
    6·S (S ≥ 2), akıncı 3·S (S ≥ 4), gözcü 2 + 2·S) + koçbaşı 2·S (S ≥ 6; medeniyetin koçbaşısı: Aries, Hrútr,
    Hajōtsui); toparlanma 6 oyun saati (8'den); saldırılar seviye 2'den (3'ten), aralık 24 + 0–12 oyun saati (36 + 0–24).
    Eski kayıtlarda beyliklerin tam gücü okumada yeni tablodan kurulur (`_fix_rival`).
  - Kayıt **v46** (yerde `scouted`, `grudges`; `rival_attacks.scouts`; sefer türü `rival_scout`). Gözcüler kapatmada,
    tabi etmede beyliğe döner; toparlanmada yolda sayılır (`marching_troops`). Arayüz: beylik panelinde "Keşif" (köyünü
    ne zaman keşfetti) ve "Kin" (ne kadar süre önce seni hedefler) satırları. Testler `tests/test_rival_attacks.gd`
    (keşif sonra saldırı, gözcüleri püskürtme, güçlü köyde bekleme, intikam, koçbaşı, oba büyümesi); test yardımcısı
    `TestCase.rival_knows`. Görev sırası yeni zorluklarla yeniden yazıldı (`tools/quest_order.gd --write`).
  - **Obalar zamanla güçlenir** (`world.json › camps.growth`: her 3 oyun gününde bir seviye, en çok 7; `World._grow_site` (2026-12-15'e kadar `_grow_camp`),
    zamanlayıcı obanın `next_level_at`'inde, ilk güncellemede kurulur): yeni seviyenin askerleri (rastgele payı olmadan)
    tam güce ve obadakilere eklenir (temizlenmiş oba yeniden dolunca tam güçle döner), ganimet sınırı seviyeyle büyür;
    okçu satırının üst seviyesi büyümeyle 7'ye çıktı. Eşkıya baskınları obadan çıktığı için onlar da güçlenir.

### Vahalar ve altın damarları da güçlenir (Görkem, 2026-12-15: "ele geçirmek çok kolay")

- `world.json › oases.growth` (3 oyun günü, en çok 6); obalarla aynı kural (`World._grow_site`: zamanlayıcı, yeni
  seviyenin askerleri hem `base_troops`'a hem o an yerdekilere eklenir; temizlenmiş yer yeniden dolarken tam güçle
  döner). 4–6. seviyenin fazladan askerleri `oases.troops`'un son altı satırı: domuz +3/+6/+9, ayı +2/+4/+6 (6.
  seviyede 15 domuz, 9–10 ayı; savunma 3. seviyenin ~2,6 katı). Altın damarları vaha kuralını kullanır (3'te başlar).
  Ganimet sınırı seviyeyle büyür. İlhaklı vaha büyümez (`update_site` ilhaklıda erken döner). Kayıt sürümü
  değişmedi (`next_level_at` zaten yerde). Test `test_rival_attacks.gd › test_oasis_and_vein_grow_every_few_days`.

### Beylikler oyuncuya ayak uydurur, sabırları tükenir; baskınlar yeniden (Görkem, 2026-12-15: "oyun hâlâ çok kolay, baskınlar durdu, beylikler sadece gözcü yolluyor")

- **Baskınların durması bir hataydı:** baskın ordusu obadan çıkıp yok olunca oba askersiz kalıyor, yeniden dolma
  zamanı kurulmuyordu (`World.schedule_respawn` yalnızca oyuncu saldırısından sonra çağrılıyordu); askerli oba
  bulamayan baskın sessizce erteleniyordu. Görkem'in çevrimiçi dünyasında 28 obanın hepsi boştu. Artık `Raids._depart`
  ve `resolve` obayı boşaltınca zamanlayıcıyı kurar, `return_to_camp` oba yeniden askerlenince iptal eder; açılışta
  askersiz ve zamanlayıcısız obalar hemen dolar (`SaveCodec._revive_dead_camps`). Test
  `test_rival_attacks.gd › test_camp_emptied_by_raid_refills`.
- **Çevrimiçinde baskınlar kapatılamaz:** `Raids.set_enabled` ve `set_raids_enabled` komutu çevrimiçinde kapatmayı
  reddeder; Ayarlar'daki düğme devre dışı; eski dünyalarda kapalıysa açılışta açılır. Test
  `test_raids_cannot_be_disabled_online`.
- **Ayak uydurma** (`rivals.json › attacks.pace`: `army_ratio` 0,8, `max_factor` 6): `Rivals.update_pace` her
  güncellemede beyliğin seviye tablosunun (gözcü ve kuşatma hariç) saldırı gücünü en yakın insan oyuncu köyünün
  beklenen savunmasıyla (`nearest_human_defense`: `RivalMind.read_village` + `expected_defense`, Sur dahil) karşılaştırır;
  çarpan `site.pace` (en az 1). Beylik `Rivals.full_troops` (seviye tablosu × pace) kadar dolar (`_grow` toparlanması,
  dönen askerlerin yeri). Tabi beylik değişmez. Kayıtta yerde `pace`.
- **Sabır** (`attacks.patience` 3): plan "savunma güçlü, bekle" derse `site.holds` artar; üçüncüde bir sonraki
  denemede bütün ordusuyla (`RivalMind.whole_army`: gözcü ve mancınık hariç, koçbaşları dahil) saldırır; saldırınca
  sıfırlanır. `power_ratio` 1,3 → 1,1. Kayıtta yerde `holds`.
- Görkem'in çevrimiçi dünyasında (ölçüldü): beyliklerin saldırı gücü 7.450–8.725, köyün beklenen savunması (Sur dahil)
  7.883; ayak uydurma şimdilik devrede değil (zaten %80'in üstünde), sabrı tükenen beylik neredeyse eşit güçle saldırır
  (Travian formülünde iki taraf da ağır kayıp verir). Test `test_rival_keeps_pace_and_loses_patience`.

### Beylikler gelişir: köy, vaha, bölge merkezi (Görkem'in isteği ve seçimleri, 2026-12-16: "beylikler hiç gelişmiyor")

- **`core/RivalGrowth`** (sayılar `rivals.json › growth`, `RivalsDef.growth`; boşsa kapalı). Ana (bağımsız) beylik
  (`MapSite.parent == ""`) her `check_days` (2) oyun gününde bir (`next_expand_at`, `Rivals.update` içinde
  `ensure_timers`) sırayla dener; ilk başaranı olur:
  1. **Bölge merkezi** (`try_conquer`, seviye 6+): 8 kare içindeki, bölge merkezi olan ana beyliği, ordusunun %80'i onun
     (askerleri + Sur) savunmasının 1,5 katını aşarsa anında alır: yenilen beyliğe `parent`, ad "Alan · Ad", bayrak ve
     medeniyet alanın; askerleri dağılır (toparlanır), yoldaki ordusu ve gözcüleri çekilir, vahaları alanın olur.
     **Oyuncunun tuttuğu merkez** (başkent değil, korumada değil, 8 kare içinde) beyliğin saldırı hedefi olur
     (`RivalMind.target_for` önce `center_target`); saldırı kazanılınca `strike_center` köyün sadakatini
     (`conquest.loyalty_drop`) düşürür, raporda fetih notu; sıfırda `take_village`: köy oyuncudan çıkar (seferler,
     kahraman, baskın hedefi, etkin köy başkente; destekler evine; köye bağlı ilhaklar başkente), aynı karede
     beyliğe bağlı yer kurulur (seviye köyün Konak'ı, askerleri saldırıdan sağ kalanlar, ganimeti köyün kaynakları).
  2. **Vaha** (`try_annex`, seviye 3+, her 3 seviyede bir vaha): 6 kare içindeki sahipsiz vahaya ordusunun %60'ı
     (hayvanların savunmasının 1,3 katı yetiyorsa) anında savaşır; kalanların %25'i bekçi (`troops`/`base_troops`;
     temizlenen vaha 6 saat ÷ hızda bekçileriyle dolar), vahada `rival_owner`. Her vaha beyliğin ordusunu +%10 büyütür
     (`update_pace` çarpanı). Vaha büyümez. Oyuncu bekçileri yenip kahramanıyla ilhak edince `World.annex`
     `rival_owner`'ı siler; beylik tabi olunca ya da fethedilince vahaları hayvanlarla serbest kalır (`release_oases`).
  3. **Köy** (`try_found`, seviye 4+, `next_found_at`: 4 oyun gününde bir, en çok 3): 3–5 kare ötede (oyuncu köylerine en
     az 3, başka yerlere en az 2 kare; nehirsiz, geçilebilir, macera yok) 1. seviyeden "Beylik · Köy" (ad
     `village_names` medeniyete göre). Köy büyür, saldırır, keşfeder; ilk saldırısı ana beyliğinkinden önce değil
     (çevrimdışı en çok bir saldırı kuralı).
- Bağlı yerler (`parent`) bölge kurmaz (`Victory.ensure_regions`); sıralamada yalnızca ana beyliğin satırı, köylerinin
  nüfusu ve puanları ona eklenir, tuttuğu merkezlerin ZP'si ona (`Victory.standings`, `RivalGrowth.root_of`). Ana
  beylik fethedilirse köyleri bağımsız beylik olur. Olay `Simulation.EVENT_RIVAL` + `news`/`text` (bildirim: "X yeni bir
  köy kurdu", "X, Y Vahası ele geçirdi", "X, Y beyliğini ele geçirdi; bölgesi artık onun").
- Arayüz: haritada beyliğin köyü "Köy / Beylik · Sv N", beyliğin vahası "X Vahası / Beylik · Sv N" (vaha rengi
  beyliğin); beylik panelinde "Toprakları: n köy · m vaha" ya da "Bağlı: X"; vaha panelinde "Sahibi". Fethedilen
  beylik köyünün adı köyün kendi adı.
- Kayıt **v53** (yerlerde `parent`, `next_expand_at`, `next_found_at`, vahada `rival_owner`). Testler
  `tests/test_rival_growth.gd`.
- **Keşif ailece (Görkem, 2026-12-16 gece: "bütün beyler bana çok fazla gözcü yolluyor"):** beyliklerin kurduğu köyler
  ve aldıkları merkezler (RivalGrowth) ayrı ayrı keşif yapıyor, bilgiyi paylaşmıyordu. `RivalMind.family` (ana beylik +
  bağlıları): `fresh_intel` ailenin en yeni bilgisini kullanır, `send_scouts` ailesinden biri aynı hedefe yoldaysa
  yollamaz. Ölçüm (tek oyunculu, ×25, 21 rakip yer, 20 oyun günü): keşif 197 → 103, saldırı 119 → 125. Kalanların
  çoğu bilginin 12 oyun saatinde eskimesinden (`attacks.intel_max_age_hours` 12 < saldırı aralığı 24–36): Görkem'e
  öneri olarak sunuldu. Test `test_rival_growth.gd › test_family_shares_scouting`.

### Vaha hayvanları her gün %10 artar; ilhak serbest bırakılabilir (Görkem, 2026-12-21: "altın damarlarını ve vahaları ilhak etmek çok kolay")
- **Seçimler:** hayvanlar seviyelerin üstüne her oyun günü %10 artar, sınırsız ve bileşik (10. günde ×2,6, 20.'de ×6,7,
  30.'da ×17; 6. seviye vaha 30. günde ~255 domuz, ~160 ayı); serbest bırakılan vahanın hayvanları temizlenmiş vaha gibi
  yeniden dolma süresi sonra tam güçle döner, büyümesi sürer, o arada isteyen ilhak edebilir.
- **Kod:** `world.json › oases.growth.troops_per_day` 0,1 (`SiteRulesDef.growth_troops_per_day`; obalarda yok).
  `MapSite.troop_growth` (çarpan, 1'den) ve `troop_growth_at` (sıradaki artış); `base_troops` seviye tablosunun sayıları
  olarak kalır, tam güç `World.full_troops` = yuvarla(taban × çarpan) (küçük sayılar da büyüsün diye çarpan: 3 ayı × 1,1
  yuvarlanınca kaybolmaz). `World._grow_troops` her günü işler, `_grow_site`'ın seviye eklemesi ve yeniden dolma
  tam güçle (`_add_growth`: temizlenmiş yer dolarken tam güçle döner). İlhaklı ve beyliğin vahası büyümez; ilhaklıyken
  geçen günler serbest bırakılınca işlenir. **Kayıt v60** (yerlerde iki alan; eskilerde 1 ve 0).
- **Serbest bırakma:** `World.check_release` / `release` (`FAIL_NOT_ANNEXED`: bağlam oyuncusunun köyüne bağlı değil),
  komut `release_oasis {x, y}`, `GameState.request_release_oasis`. Arayüz: ilhaklı kendi vahanda/damarında kare
  panelinde "Durum: İlhak edildi, X köyüne bağlı · hak n / m" ve "Serbest bırak (hak boşalır)"; Beylik sekmesinde her
  ilhaklı yerin satırında "Serbest bırak". Başka oyuncunun ilhaklı vahasında hangi köye bağlı olduğu yazar.
- Testler `test_rival_attacks.gd › test_oasis_animals_grow_ten_percent_a_day` (ve büyüme testi tablo sayılarıyla),
  `test_world.gd › test_release_annexed_oasis`.

### Beylik orduları oyuncu başına sınırlı (Görkem, 2026-12-21: "diğer beylikler düzgün çalışmıyor")
- `rivals.json › attacks.max_armies_marching` (1) dünya genelindeydi: 6 oyunculu çevrimiçi dünyada 19 beylik yerine aynı
  anda tek ordu düşüyor, varıştan sonra herkes 3 gerçek dakika bekliyordu; gözcüler sınırsız olduğu için beylikler
  neredeyse yalnızca keşif yolluyordu (YZ'lerin son raporlarında 47 keşfe 5 ordu; Demirtaş 14 keşif, 0 saldırı → saldırı
  puanı 0). Artık sınır hedefin sahibine göre (`Rivals._marching_to`): her oyuncuya aynı anda en çok bir beylik ordusu;
  tek oyunculuda aynı. `_try_launch` önce hedefi seçer, sonra o oyuncuya yürüyenlere bakar. Ölçüm (Görkem'in dünyası,
  4 oyun günü): çıkan beylik ordusu 5 → 9. Test `test_rival_attacks.gd › test_one_army_per_player_in_multiplayer`.

### Tabi etme kalktı; yenilen beylik savunma askeri büyütür (Görkem'in isteği ve seçimi, 2026-12-21)
- **İstek:** "Beylikleri tabi etme özelliğini kaldır. Saldırılardan çok zarar gören beylikler daha fazla savunma askeri
  üretsin." Seçim: her ağır yenilgide (oyuncu saldırısıyla savunanlar sıfırlanınca) +%25, en çok ×3, kalıcı.
- **Kalkanlar:** `Rivals.subjugate/release/vassal_slots/vassal_count/vassal_tick/tribute_per_hour/player_power/
  site_power/is_restless`, isyan olayı (`Simulation.EVENT_VASSAL`), haraç (üretim, altın, sağ panel, üst çubuk),
  `release_vassal` komutu, `Expeditions.FAIL_VASSAL`, Konak'ın `vassal_levels_per_slot` etkisi, `rivals.json › vassals`,
  `gold.json › rivals.tribute_per_level_hour`, görev koşulu `vassals` ve tabi beylik zinciri (q37, q114, q115; 221
  görev), `MapSite.vassal/rebellion_*`, tabiiyet arayüzü (rakip paneli, Beylik sekmesi, raporlar, harita etiketi,
  yardım, Nasıl Oynanır). Eski isyan raporları gösterilmeye devam eder (`REPORT_REBELLION`).
- **Savunma artışı:** `rivals.json › defense_growth {per_defeat 0.25, max_factor 3}` (`RivalsDef.defense_per_defeat/
  defense_max_factor`); `MapSite.defense_boost` (kayıtta); `Expeditions` zaferde savunanlar sıfırlanınca
  `Rivals.note_defeat`; `Rivals.full_troops` savunma birliklerini (`is_defensive`: piyade savunması saldırısından
  yüksek, Mızrakçı türü) × `defense_boost` doldurur (toparlanmayla). Rakip panelinde "Savunma: yenilgilerden sonra
  savunma askerleri ×N".
- **Kayıt v63:** eski kayıtta tabi olan beylik okunurken bağımsız (`SaveCodec._former_vassals` →
  `Rivals.resume_former_vassal`: büyüme ve saldırı zamanlayıcıları şimdiden), `defense_boost` eskilerde 1.
- Testler `test_rival_attacks.gd › test_defeated_rival_trains_more_defenders`, `test_old_vassal_becomes_independent`;
  `test_vassals.gd` silindi.

### Saldırı oranı 1,5; takım merkezleri (Görkem'in kararları, 2026-12-22)
- `attacks.power_ratio` 1,1 → 1,5 (QA denemesinde beylik saldırılarının üçte biri YZ köylerinde intihardı).
- Takımlı çok oyunculu dünyada ilk beylikler takım kümelerine yerleşir (`Rivals._team_anchors`, `_takes_member`):
  takım arkadaşları aynı bölgede başlar. Beylik başka beyliği alınca asker tablosu yeni medeniyete geçer.
- Kayıt okunurken beylik ordusu artık `Rivals.max_troops`'a kırpılır (önceden seviye tablosuna: büyümüş ordu her
  açılışta küçülüyordu).
