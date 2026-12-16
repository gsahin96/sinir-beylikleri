# Medeniyetler: Osmanlı ve Roma, başlangıç menüsü

> CLAUDE.md'den taşındı (2026-12-13; bağlamı küçültmek için). Metin aynen; bölüm numaraları korunur.
> Bu konudaki kararlar burada güncellenir; CLAUDE.md'deki dizin satırı gerekirse düzeltilir.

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
- **(2026-12-16: geri alındı, Roma binaları köyde yine aşağıdaki 3B modeller, `params.scale` ile büyütülmüş; §4.61.)**
- **Roma binaları da köyde 2B (Görkem'in geri bildirimi, 2026-12-13: "tüm medeniyetlerde PNG binalara geçtim ama Roma
  binaları PNG görselleri kullanmıyor"):** Sur dışındaki 16 Roma binası (`roma:<bina>` kuralları) Osmanlı/Viking/Japon
  gibi `sprite_building_model`; `assets/buildings/roma/` arayüz (420 px), `roma_hd/` köy (mipmap'li). Yeni çizim
  gelmedi: kaynak 2026-12-08/09/11'deki `art/gemini/bina_roma_*` (üç aşamalı; Konak, Depo, Ambar, Kışla 1248 px
  olduğu için ~370 px kesim, öbürleri 2496 px, ~650–990 px). Sur kodla 3B kalır (`wall_model`, `style: "roma"`);
  Elçilik çizimi kullanılmıyor. Eski 3B Roma modelleri (`forum_model` …) duruyor; geri dönmek için kuralın `scene`'i
  eski modele çevrilir. `tools/bina_resimleri.py`'ye üç seçenek: `--islands` (aşamada binaya bağlı olmayan adacıklar,
  ör. arsanın yanında duran insanlar, atılır), `--shadow` (zemine düşen nötr gri gölge de silinir; `--shadow=N`
  daha koyusunu), `--components` (aşamalar dikey kesimle değil bağlı parçalardan: arsaları yatayda üst üste taşan
  Cami); Saray'ın arsaları birbirinin arkasına girdiği için elle ölçülen kesim çizgileri (`CUTS`). Komut:
  `python tools/bina_resimleri.py [--hd] --islands --shadow roma_<bina>` (Cami'ye `--components`). Arsa ölçüsü
  (`anchor`) arsanın alt kenarından (yan yüzün alt kenarı iki doğru, ön köşede buluşur; köşeler doğrudan ayrıldığı yer,
  üst yüz = alt kenar − yan yüz kalınlığı): köşede kule/duvar duran (Kışla 3, Silahhane 3) ya da su arkı, araba
  taşan (Değirmen 3, Hızarhane 3, Medrese 3) çizimlerde en sol sütun kuralı yanılıyordu. Değirmen (arsanın altında
  insan) ve Saray (kesim çentiği) köşelerden ölçüldü. Cami ve Saray'ın arsası kare değil dikdörtgen çizilmiş, oyunun
  4 m'lik arsasına genişlikten oturur. Duman: Değirmen 2–3, Dökümhane 2–3, Kiremithane 1–3, Hamam 1–3. Oyunun
  kamerasıyla tek tek ve bütün köy olarak (tüm binalar en üst seviyede, Osmanlı köyüyle yan yana) çizilip kontrol
  edildi; oyunun içinde denenmedi. Bilinen eksikler: çizimlerde insanlar ve sancaklar işli (Osmanlı'daki gibi temiz
  çizim gelirse aynı komutla yeniden kesilir; Değirmen'in yanındaki insan arsanın ön yüzüne bindiği için silinmedi),
  Değirmen 3 ve Hızarhane 2–3'ün su çarkı durağan (Osmanlı'daki `spin` / `water_mask` eklenebilir), Roma köyünde
  mahalle evleri yok (önceden de yoktu).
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
- **Gemini seçim ekranı tasarımı (Görkem, 2026-12-13):** Görkem dört medeniyet için ekranın tamamını Gemini'ye
  çizdirdi (`art/gemini/<osmanlı|roma|viking|japonya>_medeniyet_seçim_sayfası.jpeg`, 2720 × 1530: solda kahraman ve
  şehri, üstte "SINIR BEYLİKLERİ" / "MEDENİYETİNİ SEÇ", sağda kart, altta dört düğme). Kararı: **resmin tamamı arka
  plan, kart ve sancaklar üstte, veriden** (resimdeki yazılar ve sayılar gerçek veriyle uyuşmuyor, ör. Yeniçeri
  36/34/30); **karttaki şehir resmi değişmedi** (`preview`). `tools/secim_resimleri.py` resimleri
  `assets/ui/secim_<kimlik>.jpg`'ye (1920 × 1080) çevirir: resimdeki kart ve düğmelerin bölgesi bulanıklaştırılıp
  koyulaştırılır (oyundakiler tam üstüne gelir; küçük kaymada okunur yazı görünmez), Roma resmindeki pencere başlık
  çubuğu kesilir. `CivSelectScreen` resmi bütünüyle gösterir (oran korunur; ekran 16:9 değilse kalan kenarları aynı
  resmin 64 × 36'ya küçültülmüş, bulanık ve koyu kopyası doldurur), kartı (`CARD_RECT`) ve sancak sırasını
  (`BANNER_CENTER`) resmin kesirleriyle yerleştirir; Godot'nun kendi başlığı ve `HeroFigure` yalnızca
  resmi olmayan medeniyette (eski görünüm). Kart koyu (medeniyet renginin çok koyusu), altın kenarlı; önizleme
  çerçevesi açık parşömen: `.jpg` önizleme çerçeveyi doldurur, saydam `.png` bina çizimi kesilmeden ortalanır.
  Yeni medeniyet eklenince seçim resmi de çizdirilmeli (yoksa eski görünüm). Çevrimiçi kurma ve katılma hâlâ
  `CivPicker`.
- **Temiz arka planlar (Görkem, 2026-12-13 akşam):** `art/gemini/<osmanlı|roma|viking|japonya>_arkaplan.jpeg` aynı
  çizimler, kart, düğme ve yazı olmadan. `tools/secim_resimleri.py` bunları tercih eder (yoksa eski tasarım resmi):
  bulanıklaştırma ve kırpma yok, yalnızca 1920 × 1080'e küçültülür. Başlık "MEDENİYETİNİ SEÇ" artık her zaman oyunda
  çizilir (`TITLE_POSITION`, altın, koyu kenarlı ve gölgeli: açık gökte de okunur), "Geri" onun altında
  (`BACK_POSITION` 0,026 / 0,115). "SINIR BEYLİKLERİ" üst başlığı yok. Ekran görüntüsüyle kontrol edildi.
- **Ortak birlik adları (Görkem, 2026-12-14):** Gözcü, Göçmen, Reis, Koçbaşı ve Mancınık adları dört medeniyette
  ortak. Osmanlı'da da Göçer'in adı Göçmen, Subaşı'nın adı Reis oldu. Birlik kimlikleri (`gocer`, `subasi`,
  `explorator`, `colonus`, `aries`…), sayıları ve çizimleri medeniyete göre ayrı kalır; yalnızca `units.json › name`
  ortak. Açıklamaların ilk cümlesi medeniyete özgü kalabilir. `civilizations.json › text_replacements`'tan bu beş adın
  satırları çıkarıldı; görev ve arayüz metinleri Göçmen/Reis diyor. Kayıt biçimi değişmedi (adlar veriden okunur).
