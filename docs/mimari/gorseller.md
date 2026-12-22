# Görseller: low-poly modeller, 2B bina resimleri, arazi çizimleri

> CLAUDE.md'den taşındı (2026-12-13; bağlamı küçültmek için). Metin aynen; bölüm numaraları korunur.
> Bu konudaki kararlar burada güncellenir; CLAUDE.md'deki dizin satırı gerekirse düzeltilir.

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

### 4.37 2B bina resimleri denemesi (Görkem'in isteği, 2026-12-10; Merkez Konak ve Depo)
- **Geri alındı (Görkem, 2026-12-16): köy binaları yeniden kodla low-poly 3B (§4.62).** Aşağıdaki 2B kod
  (`SpriteBuildingModel`, `assets/buildings/<medeniyet>_hd/`, araçlar) duruyor ama hiçbir bina kuralı kullanmıyor.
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
  çevreleyen halka olduğu için 3B `wall_model` kalır; Roma binaları 3B idi, 2026-12-13'ten beri onlar da 2B: §4.35 sonu). Hepsi temiz çizimle (köylüsüz, bayraksız,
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

### Haritada yürüyen ordular yeniden (Görkem, 2026-12-15: "haritada ilerleyen orduları daha iyi hale getir")

- Hazır CC0 paketlere bakıldı (Kenney Mini Arena: bir iki Romalı asker; Quaternius Animated Knight: tek Avrupa
  şövalyesi, at yok); dört medeniyete ve birlik türlerine uymadığı için kodla: `scripts/world/models/army_model.gd`
  (`ArmyModel`). Sancak kökün arkasında (`MapView._make_marker`), bölük önünde: öndeki sırada atlılar (dörtnala
  koşan at, süvari, mızrak), arkada piyadeler (bacaklar, kemer, kollar, medeniyetin başlığı ve kalkanı, mızrak), en
  arkada kuşatma (koçbaşı: tekerlekli tahta gövde, üçgen çatı, kütük; mancınık: çerçeve ve kol). Başlıklar: Osmanlı
  beyaz börk, Roma tunç miğfer ve kızıl sorguç, Viking sivri miğfer, Japon jingasa, eşkıya kahverengi başlık;
  kalkanlar: Osmanlı yuvarlak, Roma dikdörtgen kızıl, Viking iki renkli yuvarlak, Japon ve eşkıya yok. Giysi
  medeniyetin rengi (`civilizations.json › color`), eşkıyada toprak rengi. Figür sayısı birlik sayısının log2'si (en
  çok 10, türler oranla, kuşatma en çok 2); birlikleri bilinmeyen ordu (gelen oyuncu saldırısı, gizli ortak saldırı)
  piyadeyle. Kahraman önde, altın renkli ve pelerinli; binek takılıysa atın üstünde (`ArmyModel.add_hero`).
  Yürürken bacaklar sallanır, gövdeler zıplar, tekerlekler döner (`ArmyModel.animate`, `MapView._place_marker`);
  altında yumuşak yuvarlak gölge. Beylik orduları beyliğin medeniyetinde (beylikler varsayılan medeniyetin kılığında).
  Pencerede dört medeniyet yan yana ve haritada denetlendi.

### 4.62 Binalar yeniden low-poly 3B; gece ışıkları (Görkem'in kararı, 2026-12-16; ayrı dalda uygulandı)
- **Karar (Görkem):** Gemini PNG bina çizimleri (§4.37) gece güzel görünmüyor, gün ışığı döngüsünde (§4.53) ışıkla
  uyuşmuyor, boyutları birbirini tutmuyor. Dört medeniyetin bütün köy binaları kodla kurulan low-poly, düz renkli 3B
  modellere döndü; PNG'ler yalnızca referans. **Seçim panelinin ve Genel Bakış'ın bina resmi (`params.image`) kalır**;
  `visuals.json`'daki `sprite`, `anchor`, `smoke`, `spin`, `water_mask` alanları silindi. Sur zaten 3B (`wall_model`).
  Test `test_game_db.gd › test_visual_lookup`: hiçbir kural `sprite_building_model` kullanmaz, her sahne var.
- **Osmanlı ve Roma:** eski modeller (2026-12-09/10, Gemini çizimlerine göre yazılmıştı: `konak_model` …,
  `forum_model` …) yeniden kullanılıyor; PNG'lerle yan yana çizilip karşılaştırıldı, biçim ve aşamalar tutuyor.
  Roma arsası kum rengi (`RomanModel` `plot`, Osmanlı ve Viking'le aynı).
- **Viking (16 bina, yeni):** `VikingModel` (`scripts/world/models/viking_model.gd`, `BuildingModel`'den yolla türer,
  class_name yok): palet çizimlerden (kum arsa, kahverengi tahta, koyu dikme, gri taş, çimen / saman / padavra dam,
  kırmızı-mavi-beyaz kalkan). Parçalar: `_hall` (taş temel + tahta duvar + derzler + köşe dikmeleri + dik beşik çatı),
  `_v_roof` (taşan saçak, kalın dam kenarı, alınlık derzleri, padavra/saman sıraları, mahya, samanda çapraz çubuklar,
  mahyanın üstünde çaprazlanan alınlık tahtaları, isteğe bağlı ejder başları), `_buttresses`, `_v_door`, `_window`
  (kepenkli), `_torch`, `_wall_lamp`, `_shield` / `_shield_row`, `_palisade`, `_wattle`, `_rune_stone`, `_longship`
  (`ribs_only`: yapımı süren iskelet), `_watch_tower`, `_clay_kiln`, `_forge`, `_tub`, `_stone_run`, `_weapon_rack`,
  `_lawn`. Binalar `viking_<bina>_model.gd` / `.tscn` (Langhus: çimen damlı ev → saman damlı uzun ev, payandalar,
  ejder başları → padavra damlı büyük salon, kalkan sırası, giriş kanadı, run taşı; Hof: kutsal alan → tapınak evi →
  kat kat damlı stave tapınak; ötekiler çizimlerin üç aşaması).
- **Feodal Japonya (16 bina, yeni; bir alt ajan yazdı, ana oturum denetledi):** `JapanModel`
  (`scripts/world/models/japan_model.gd`, yolla türer, class_name yok; `BuildingModel`'deki `_jp_*` harita/minyatür
  parçalarından ayrı): palet (kum arsa, gri ishigaki, beyaz sıva, koyu ahşap, mavi-gri kiremit, kırmızı, altın), parçalar
  `_irimoya` (kalkık köşeli kırma-beşik çatı, alınlık +z'de, kiremit sıraları), `_hip`, `_kirizuma`, `_walls` ("plaster"
  sıva + alt ahşap kuşak, "white" kale katı, "wood"), `_ishigaki`, `_window` (kafesli, "glass"), `_shoji` (kâğıdı "lamp":
  gece ışır), `_jdoor`, `_engawa`, `_toro` (taş fener), `_lantern` (asılı fener), `_noren`, `_bamboo_fence`,
  `_plaster_wall`, `_pine`, `_cherry`, `_rocks`, `_bales`, `_tub`, `_nobori`, `_rail`, `_jshed`, `_beam`. Binalar
  `japon_<bina>_model.gd` / `.tscn` (Tenshu: konut → iki katlı kule → ishigaki üstünde üç katlı kale; Jinja: torii'li
  türbe → büyük tapınak; ötekiler çizimlerin üç aşaması). İlk denemede kale dışı binaların üst katları da "white"
  (kale katı) biçimindeydi ve seviye 10'da köy bir Tenshu ormanına dönüyordu: Ahır, Değirmen, Dökümhane, Hamam,
  Hızarhane, Kiremithane ve Pazar'ın üst katları ahşap çatkılı sıva ("plaster" + dikmeler) yapıldı, Tenshu aşama 3
  `scale` [1,05, 1,05]. Bilinen: Kiremithane 3, Ahır 3, Saray 2'nin saçağı arsadan ~0,1 m taşar; Tenshu'nun karahafu
  ve Jinja'nın kōhai kıvrık çatıları düz beşik; Ahır'daki atlar tek renk; Japon binaları kat kat etek damı yüzünden
  birbirine benziyor (çizimlerde de öyle), istenirse aşama 3'ler çeşitlendirilir.
- **Ölçek:** 1 birim = 1 m, arsa 4 × 4 m, Osmanlı modellerinin "küçültülmüş" ölçeği (kat ~1,3–1,6 m, kapı ~1 m;
  köylüler 0,95 m). Yeni `params.scale` (`BuildingModel.apply_visual`; sayı ya da [genel, dikey çarpan]; model düğümü
  ölçeklenir, taban arsada kalır, etiket ve tıklama kutusu ölçekli tepeden): Roma modelleri öbürlerinden ~%35 alçaktı,
  bütün Roma kuralları [1,08, 1,2], Forum aşama 2 [1,1, 1,35], aşama 3 [1,12, 1,45], Palatium 3 [1,1, 1,4], Templum 3
  [1,05, 1,35]. Aşama 3 tepe yükseklikleri (m, etiket tepesi): Osmanlı Konak 5,6 / Saray 5,4 / Cami 5,0; Viking Langhus
  ~5,2 / Konungshöll ~4,6 / Hof 5,5; Japon Tenshu ~6,2 / Gosho 4,6 / Jinja 4,7 (Roma'nınkiler ölçekle Konak ~5,0, Saray ~4,5, Templum ~3,8); sıradan binalar 3–4,5, Sığınak 1,7–2,7.
  Ölçüm aracı (geçici, scratchpad): her kuralın modelini kurup `_top` ve taban genişliğini yazan SceneTree betiği.
- **Kiremit sıraları:** `BuildingModel._roof` ve `_gable` "roof" ile başlayan malzemeli damlarda saçağa paralel koyu
  sıralar (`_roof_courses`; Osmanlı ve Roma çizimlerindeki kiremit dizileri); `_roof_detail` (araziler ve harita
  kareleri kapatır). Viking damları kendi sıralarını çizer (`_v_roof`), Japon damları `_irimoya`'da.
- **Gece ışıkları:** `NightLights` (`scripts/world/models/night_lights.gd`; düğüm ilk kayıtta köke eklenir): "glass"
  (pencere camı) ve "lamp" (fener, meşale) malzemeleri gün batımından 0,75 saat önce yanmaya başlar, doğumdan sonra söner
  (`Seasons.day_time` sunrise/sunset, `SkyFx.hour_of_day`; gün döngüsü kapalıysa ya da anasayfadayken söner), ışıma
  `#FFB04A` × 5. Her bina modelinin görünen önünde (+x, +z köşesi, 1 m yukarıda) gölgesiz sıcak `OmniLight3D` (erim
  3,2 m, güç 5; gündüz görünmez) yollara ve önündeki zemine ışık havuzu düşürür (`BuildingModel._add_night_light`;
  araziler ve harita kareleri kapatır, `_night_light`). SkyFx görüntüyü gece mavisiyle çarptığı için güçler yüksek.
  Seçim ışıması ışıyan malzemelere uygulanmaz. GameState ve SkyFx'e adla erişilir (önizleme betiklerinde autoload yok);
  araçlar `NightLights.force = 1.0` ile geceyi zorlar.
- **Performans:** bina modelleri yüzlerce parçadan oluşuyordu (köyün tamamı seviye 10'da çizim çağrısı Osmanlı ~5.500,
  Viking ~9.000; 2B çizimlerle ~3.200). `BuildingModel._bake_static_parts`: kurulumdan sonra durağan parçalar (iç içe
  düğümlerdekiler dahil) tek köşe renkli meshte birleşir (FieldModel'in `_bake_meshes` ve `_vertex_color_material`'i
  `BuildingModel`'e taşındı); ışıyan cam ve fener, su, dalgalanan bez, duman ve dönen parçalar ayrı kalır. Sonuç: köy
  seviye 10'da Osmanlı ~2.100, Viking ~3.000 çizim çağrısı (Sur ve ağaçlar dahil). Seçim ışıması birleşik malzemede.
- **Denetim:** karşılaştırma aracı (scratchpad, geçici): her satır bir bina, sütunlar [PNG aşama n, model n], oyunun
  kamerası ve ölçeği, önde 1,75 m ölçü insanı, `night=1` gece. Köy görüntüleri `main.gd`'ye geçici satırlarla (yeni oyun,
  bütün binalar seviye 2 / 5 / 10, saat 12 ve 22; `APPDATA` geçici klasöre yönlendirilerek, kayda dokunmadan).
- **Bilinen:** Kuşatma Atölyesi ve Ağıl her medeniyette Osmanlı modeli (önceden de öyleydi; 2026-12-16'da medeniyete
  göre yapıldı, §4.63); şehrin mahalle evleri hâlâ 2B çizim (`TownStreets`, bu işin dışında).

- **Düzeltme (Görkem, 2026-12-16 gece: "haritalar bembeyaz"):** `MapTileModel._init` `super()` çağırmıyordu;
  FieldModel'in kapattığı bina birleştirmesi (`_bake_static`) harita karelerinde de çalışıyor, süsler beyaz malzemeli tek
  meshe dönüyor, karenin kendi `_merge_model`'i o beyazı alıyordu (ağaçlar, tepeler, otlar beyaz; yazın kar gibi).
  `super()` eklendi; `tools/model_onizle.gd -- map_tile … info.terrain=forest|meadow|hill` ile önce / sonra denetlendi.

### 4.63 Köy: binalar sokağa dönük, binaya göre arsa, meydan dekorları, hayvancılık binaları ve atölye medeniyete göre (Görkem'in isteği, 2026-12-16; ayrı dalda uygulandı)
- **İstek (Görkem):** modeller artık 3B, döndürülebilir; binalar birbirine ve sokağa baksın (örnek: stok bir izometrik
  liman köyü tanıtım resmi, yalnızca düzen ve hava için: evler sokaklara ve meydana dönük, sıkışık, aralarında fıçı,
  sandık); meydanda ve sokaklarda dekor; binalar aynı büyüklükte olmasın; Ağıl, Tabakhane, Aşhane medeniyete göre.
- **Arsa boyutu** (`village_layout.json › plot_sizes`, varsayılan `plot_size` 4): Konak ve Saray 6,5; İbadethane 5,5;
  Medrese, Kışla, Pazar, Ağıl 5; Ahır, Hamam, Atölye 4,5; Aşhane 3,5; Sığınak 2,8; ötekiler 4 m. `VillageLayoutDef`
  (`scripts/core/data/`; yalnızca yerleşim verisi) `plot_sizes`, `facing`, `facing_snap`, `plot_fit` alanlarını okur
  (isteğe bağlı; bilinmeyen bina ya da sayı olmayan değer hata); `size_of(id)`, `fit_of(id)`.
  **Modelin arsaya uyması** (`plot_fit`): modeller 4 m'lik arsaya göre kurulu; köyde taban arsa/4 kadar, yükseklik
  (arsa/4)^0,5 kadar (en az 0,85: küçük binaların kapısı insan boyundan çok inmesin) ölçeklenir, `params.scale`'le
  çarpılır. Konak ve Saray ~1,6 kat geniş, ~1,27 kat yüksek; Sığınak 0,7 geniş, 0,85 yüksek. Japon binalarının insan
  ölçeği öbür medeniyetlerle aynı kuralla korunur (kapılar Osmanlı'nınki kadar; büyük binalarda en çok ~%27 yüksek).
- **Yeni yerleşim** (arsalar büyüyünce çakışıyordu): Konak meydanın arkasında `[0, −1,2]` (önünde kapı yoluna açılan
  meydan), meydanın yarıçapı 6,2 (dört medeniyette); Silahhane ve Depo meydanın iki yanında (`[±8,8, 0]`, meydandan
  kısa sokak); halka yolun dışında 14 bina (kapının solundan: Ahır, Kışla, Hamam, Saray, Atölye, Medrese, İbadethane,
  Değirmen, Kiremithane, Hızarhane, Dökümhane, Ambar, Sığınak, Pazar), her birine halkadan kısa sokak; Ağıl,
  Tabakhane, Aşhane surun dışında kapının solunda, kapı yolundan ayrılan **dış yolun** kenarında (Ağıl `[−21,5, 16,6]`;
  Görkem'in onayladığı "surun dışında, sol köşede" yerine yakın). Yerleşim bir Python betiğiyle (scratchpad, geçici:
  halka boyunca açıya göre arsaları sırayla yerleştiren çözücü ve kuşbakışı çizim) bulundu.
- **Yön** (`VillagePlan`, `scripts/world/village_plan.gd`): modellerin ön yüzü +z (kapılar orada). Bina, arsasının
  dışındaki en yakın yol noktasına döner (kendi kısa sokağı halkaya ya da meydana çıktığı için binalar halka yola ve
  meydana bakar), açı `facing_snap` (90°) katına yuvarlanır; `facing` {bina: derece} elle (Konak 0, Depo 270, Silahhane
  90: üstünden yol geçen iç binalar). `EntityView._entity_rotation` (yeni; varsayılan 0) slotu y ekseninde döndürür;
  Sur dönmez. Etiket kameraya dönük kalır, tıklama kutusu ve gece ışığı (modelin +x/+z köşesinde) binayla döner, ışık
  böylece binanın önüne düşer. Sonuç: sol ve arka binalar ön yüzünü kameraya, sağ ve önde (kapı tarafındaki) binalar
  arkasını gösterir.
- **Arka yüzler çıplak kalmasın** (`BuildingModel._mirror_facade_parts`; `info.facing` 0 değilse, birleştirmeden
  önce): +x ve +z yüzündeki ince parçalar (o eksende ≤ 0,14 m: pencere çerçevesi ve camı, kapı, kemer, kepenk, dikme,
  derz, kalkan) yapıştıkları duvarın (eksenlere hizalı, her kenarı ≥ 0,45 m kutu; parça yüzün içinde) −x / −z yüzüne
  aynalanır; aynası bitişik başka bir duvarın içine düşüyorsa konmaz. Cam ve fener malzemesi aynı kaldığı için arka
  pencereler de gece yanar. Dört medeniyetin bütün modellerinde elle değişiklik gerekmedi.
- **Görünüm:** `VillageView._entity_info` modele `plot_size`, `plot_fit`, `facing` verir (Sur hariç);
  `BuildingModel.apply_visual` arsayı ve tıklama kutusunu yeniden kurar, ölçeği uygular; iskele ölçekli tepeden.
  Şehir görünümünün ağaçları (`TownStreets`, yeni `plot_sizes` ve `keep_clear`) ve dış manzaranın ağaç ve tarlaları
  (`_build_scenery`) arsaların döndürülmüş gerçek boyutundan ve dekorlardan kaçar.
- **Meydan ve sokak dekorları** (`visuals.json › village_town.params.decor` {enabled, scene, scale 1,4, items};
  medeniyete özgü `village_town`'da yalnızca `decor.scene`, öğe listesi ortak): 24 öğe (kuyu/çeşme, üç tezgâh,
  fıçılar, araba, sedir, altı fener, çitli bostan, kapı yolunda yalak, fıçı, sandık; binaların arasında fıçı, sandık,
  odun, saman; dış yolda iki saman arabası ve saman). Öğe: `type`, `at` [x, z], `rot` derece, `r` kapladığı yarıçap
  (ölçeksiz), isteğe bağlı `scale`, bostanda `size`. `BuildingModel.build_decor` her öğeyi kendi pivotunda kurar
  (`_decor_<tür>`; ortak biçimler `BuildingModel`'de), sonunda tek meshte birleştirir; fenerler gece yanar (`lamp` +
  küçük nokta ışığı). Medeniyetin dekor modeli kendi biçimlerini yazar: `osmanli_decor_model` (taş döşemeli çıkrıklı
  kuyu, çizgili İznik mavisi tenteli tezgâh, sedir, demir fener), `roma_decor_model` (heykelli mermer çeşme, amforalı
  keten tenteli tezgâh, amfora yığını, tunç mangal, mermer sıra, alçak taş duvarlı bostan), `viking_decor_model`
  (çimen damlı taş kuyu ve run taşı, deri ve kalkan tezgâhı, meşale, kütük sıra, örgü çit), `japon_decor_model` (damlı
  ido, kova ve taş fener, noren'li tezgâh, sake fıçıları ve pirinç balyaları, taş fener, kırmızı örtülü sıra, bambu çit).
  Kapatmak için `decor.enabled: false`.
- **Ağıl, Tabakhane, Aşhane medeniyete göre** (`visuals.json › roma:agil` … `japon:ashane`, 0/4/8; Roma ölçeği
  [1,08, 1,2]): Roma Ovile (kuru taş duvarlı ağıl → sıvalı ahır → iki kanatlı villa rustica, revak, servi), Coriaria
  (keten tente → sıvalı atölye ve taş tabaklama havuzları → sütunlu revaklı atölye), Culina (tuğla fırın → sokağa bakan
  mermer tezgâhlı thermopolium → revaklı sofralı büyük mutfak); Viking Fjós (örgü çitli ağıl → çimen damlı ahır → saman
  damlı uzun ahır, samanlık, run taşı), Sútarahús (çimen damlı sundurma → atölye → padavra damlı atölye ve kurutma
  iskelesi), Eldhús (açık ocak ve rüzgârlık → damdan tüten mutfak → kil fırın, çevirme şişi, uzun sofra); Japon Bokujō
  (bambu çitli ağıl → saman damlı tahta ahır → irimoya damlı çiftlik evi, saman sundurması), Kawaya (sundurma → noren'li
  tahta atölye → engawalı sıvalı atölye, taş fener), Daidokoro (kamado → dumanlıklı mutfak → engawalı büyük mutfak, iki
  kamado, sake fıçıları, asılı fenerler). Ortak parçalar `BuildingModel`'e taşındı: `_sheep`, `_cow`, `_water_trough`,
  `_hide_frame`, `_vat`, `_cauldron_hearth` (renkler `wool`, `wool_dark`, `hide`). Osmanlı'nınkiler (`agil_model` …)
  değişmedi.
- **Kuşatma Atölyesi medeniyete göre** (`roma:atolye`, `viking:atolye`, `japon:atolye`): Ballistarium (tente →
  kızıl kuşaklı sıvalı atölye, sancak → kızıl kuşaklı taş avlu, iki atölye, scutum), Vígsmiðja (çimen damlı sundurma →
  ocaklı tahta atölye → kazık çitli avlu, ejderli padavra damlı atölye, kalkanlar, meşaleler), Kōjō-sho (sundurma →
  noren'li tahta atölye, nobori → sıvalı alçak duvarlı avlu, irimoya, taş fener); koçbaşı ve mancınık `BuildingModel`'de
  (`_ram`, `_catapult`, `_wheel`).
- **Testler** `tests/test_village_layout.gd` (7): arsa boyutları ve uyma ölçeği; arsalar birbirine (0,3 m), yollara
  (kendi sokağı dışında, yol kenarından 0,15 m) ve sura (içtekiler surun 1 m içinde, dıştakiler 1 m dışında) taşmaz;
  yönler (İbadethane +z, Kışla −z, Hamam +x, Depo elle 270); dekorlar yollara (meydanın döşeli dairesi dışında),
  arsalara, binaların önüne (baktığı kenarın ortasında arsanın %40'ı genişliğinde, 1,2 m derinliğinde şerit) ve
  birbirine taşmaz; bilinmeyen arsa boyutu hata verir.
- **Denetim:** `tools/koy_onizle.tscn` (yeni geliştirme aracı): ana sahneyi kurar, verilen medeniyetle yeni oyun açar,
  bütün binaları verilen seviyeye çıkarır, saati ayarlar, arayüzü gizler, ekran görüntüsünü PNG yazar ve çıkar
  (`APPDATA` geçici klasöre yönlendirilerek, kayda dokunmadan; `main.gd`'ye geçici satır gerekmez). Dört medeniyet
  seviye 2 / 5 / 10'da yakından (dış binalar, atölye, meydan) ve seviye 10'da gündüz (12:00) ve gece (22:00) tam köy
  çekildi.
- **Bilinen / açık:** Konak ve Saray büyüyünce bazı medeniyetlerde çok baskın (Roma Forum'u `scale` [1,12, 1,45] ×
  uyma 1,27 ile ~7 m; Japon Tenshu ~8 m); istenirse `plot_fit.height_exponent` ya da kuralın `scale`'i düşürülür.
  Önde ve sağda arkasını gösteren binaların +x/+z'deki avlu süsleri (tezgâh, saman, hayvan) arkada kalıp görünmez.
  Kapalı köy yaşamı (`village_life`) yolları eski yerleşime göre; yeniden açılırsa elden geçirilmeli. Mahalle evleri
  (`houses.max` 0) eski 4 m'lik arsa varsayımını kullanmıyor, yeni `plot_sizes`'tan kaçar.
- **Sur genişledi, bütün binalar içeride (Görkem, 2026-12-16: "Ağıl ve diğer binaları içeriye al. Suru genişlet"):**
  sur elipsi 24 × 17 → **29 × 25 m** (dört medeniyetin 12 sur kuralı; `segments` 40 → 52, `towers` 10 → 14), köy alanı
  56 × 42 → **66 × 58 m** (`village_layout.json › ground`). Surun dışında yalnızca Ağıl, Tabakhane ve Aşhane vardı; artık
  surun içinde, kapının solunda: kapı yolundan ayrılan **sur boyu yolu** (`[0, 16,6]` → `[−20,5, 13,3]`), Ağıl yolun
  kuzeyinde Hamam'ın önünde `[−20,5, 9,3]`, Tabakhane `[−11,5, 18,6]` ve Aşhane `[−6, 19,6]` yolun güneyinde (üçü de
  yola döner). Konak, meydan, halka yol ve öteki binalar yerinde. Kapı yolu sura kadar uzadı (`[0,5, 40]`'tan), dış
  yol kalktı; dışarıdaki üç dekor içeri alındı, boş kalan sağ-ön ve arka kuşağa yedi dekor eklendi (31 öğe). Köy
  kamerası varsayılan yakınlık 30 → 40, en uzak 60 → 70 (`village_view.tscn`); kaydırma sınırları köy alanından
  hesaplanır. Ağaçlar, tarlalar ve uzak katman sur ölçüsünden ve köy alanından kendiliğinden yerleşir (mahalle evleri
  zaten kapalı, `houses.max` 0). Test `test_village_layout.gd › test_everything_inside_wall`: dört medeniyetin suru aynı
  ölçüde, her arsa ve her dekor sur duvarının 1 m içinde, köy alanı suru içine alır. Dört medeniyet seviye 2 ve 10'da
  gündüz çekildi.
- **Sur içinin boş kuşakları bostan ve meyve bahçesiyle doldu (Görkem, 2026-12-18; ev değil: 2026-12-15'te mahalle
  evleri kaldırılmıştı):** yeni dekor türü `orchard` (`BuildingModel._decor_orchard`: çimenli zemin, `size`'a göre
  sıra sıra `_fruit_tree`, yeni renk `fruit`; çiti medeniyetin `_decor_fence_run`'ı, böylece Roma taş duvar, Viking
  örgü, Japon bambu). Arka, sol-arka, sağ ve sağ-ön kuşağa 7 meyve bahçesi ve 6 bostan (44 öğe); yerler kuşbakışı bir
  çizimle (scratchpad, geçici) seçildi, `test_village_layout.gd` değişmeden geçiyor. Dört medeniyet seviye 10'da
  gündüz çekildi.

### Eşya ve hayvan simgeleri yeniden (Görkem, 2026-12-16)
- Görkem: "eşyaların simgeleri hiç güzel değil, özellikle kılıçlar; at simgeleri de güzel değil". Referans tarz
  `art/referans/simgeler/` (yalnızca tarz): koyu zeminde çapraz, parlak metal ağızlı, ince konturlu ve gölgeli silahlar;
  profilden, yularlı, farklı renkte at başları.
- Her eşyanın kendi simgesi: `assets/icons/item_<eşya kimliği>.svg` (artısız kimlik). `Icons.item_texture` önce onu,
  yoksa yuva simgesini (`item_<yuva>`) verir; `Icons.texture` visuals.json'da yazmayan kimliği `assets/icons/<kimlik>.svg`'de
  arar (visuals.json'a satır gerekmez). `ItemTile` eşyayı ve parşömeni koyu bir zeminde (`_well`) gösterir; boş yuva açık
  zeminde soluk kalır. Derece arttıkça eşya görkemlenir (Genel demir/deri/keçe → Seçkin altın, mücevher, ışıltı).
- Çizimler `tools/esya_simgeleri.py` ile üretilir (ortak degradeler: çelik, altın, tunç, deri; silahlar dik çizilip 45°
  döner); dosyalar elle düzenlenmez, betik değişip yeniden çalıştırılır. İçinde: 20 eşya, yuvalar (silah, kalkan, zırh,
  miğfer, binek, çanta `item_bag`, ayakkabı `item_boots`), çanta ve ayakkabı eşyaları (`bez_torba`, `deri_canta`,
  `sirma_heybe`, `ganimet_heybesi`; `carik`, `mest`, `cizme`, `akinci_cizmesi`; veride henüz yoklar), `item_scroll`,
  `item_revive_scroll`, sürü simgeleri `at`, `sigir`, `koyun` (at profilden baş, sığır ve koyun önden).
- Yeni SVG'nin `.import`'u `importer="keep"` olmalı (test_svgs_are_kept_as_files).

### 4.69 Gerçekçi görsel yön; ışık ve atmosfer (Görkem'in kararı, 2026-12-18)
- **Karar (Görkem):** modeller kodla kurulmak zorunda değil; görsel kalite olarak en iyi yol seçilir, düz renkli
  low-poly değil gerçekçi görünüm; hazır paketler (model, doku) kullanılabilir. Her indirmeden önce dosya, kaynak,
  boyut ve lisans için onay alınır. Bu, §4.19 ve §4.62'deki "kodla, düz renkli, hazır paket yok" kararlarının yerine
  geçer; mevcut modeller yenileri gelene kadar kalır.
- **İlk adım: ışık ve atmosfer** (`scenes/main.tscn` › `Environment_main` ve `Sun`; tek ortam, üç görünüm ortak):
  - Ortam ışığı sabit renk yerine gökyüzünden (`ProceduralSkyMaterial`: üstü mavi, ufku açık, altı toprak yeşili;
    `ambient_light_source` sky, enerji 0,9; yansıma da gökyüzünden). Arka plan yine düz renk (gökyüzü görünmez).
  - Ton eşleme AgX (önceden Filmic), pozlama 1,05; kontrast 1,06, doygunluk 1,1.
  - Ortam kapatması (SSAO: yarıçap 1,4 m, şiddet 2,6) ve dolaylı ışık (SSIL: yarıçap 3 m, şiddet 0,7): köşelerde,
    saçak altlarında, binaların dibinde yumuşak gölge.
  - Parlama (glow; eşik 1,1): gece pencereleri ve fenerler (§4.62, ışıma × 5) haleli.
  - **Güneş sol üstten:** önceden kameranın arkasından vuruyordu (`rotation` −50°, 30°), gölgeler binaların arkasına
    düşüp görünmüyordu; şimdi −42°, −72°: gölgeler ekranda sağa/öne düşer, binaların iki görünen yüzü farklı aydınlanır.
    Renk sıcak `(1, 0,94, 0,84)`, güç 1,7, yumuşak gölge (`light_angular_distance` 0,8, `shadow_blur` 1,2), iki parçalı
    gölge 200 m'ye (kamera 80 m uzakta; önceden 100 m'de uzak yarı gölgesizdi). Proje: gölge haritası 8192, yumuşak
    gölge kalitesi 3, MSAA ×8 (önceden ×4; 2026-12-22'de yine ×4, §4.72).
  - Gün döngüsü (§4.53, `SkyFx`) aynen üstüne biner (görüntü çarpımı); güneşin yönü yine değişmez.
- **Maliyet:** AMD RX 6700'de köy (seviye 10, 1080p) kare başına GPU 8,6 → 11,4 ms (SSIL ~0,5 ms). Zayıf ekran
  kartlarında ağır gelirse Ayarlar'a bir "gelişmiş ışık" seçeneği eklenebilir (henüz yok).
- **Önizleme:** `tools/koy_onizle.tscn` artık `--view fields|map` da alır (Araziler, Harita).

### 4.70 Blender .glb bina sarmalayıcısı ve Osmanlı Merkez Konak 1–3 (2026-12-18)
- **Genel sarmalayıcı** (`GlbBuildingModel`, `scripts/world/models/glb_building_model.gd`, `scenes/models/glb_building_model.tscn`):
  `BuildingModel` alt sınıfı; `_bake_static` ve `_mirror_facades` kapalıdır (`visuals.json › params.glb` ve `params.textures`).
  `Chimney_*` düğümlerine otomatik `Ambience.smoke` bağlar, `NightLight_*` konumuna `OmniLight3D` kurar, `SpinX_/Y_/Z_` düğümlerini
  döndürür, `WindowGlass` / `Glass` / `Lamp` malzemelerini `NightLights.register` ile gece ışığına verir ve diğer tüm yüzeylerde
  örneğe özel kopyalanmış `StandardMaterial3D` üstünde paylaşımlı doku + normal harita + seçim parıltısı çalıştırır. Mesh AABB'sinden
  `_top` hesaplanır; `plot_size`, `plot_fit`, `scale`, `facing` ve inşaat iskelesi `BuildingModel` ile aynı kalır.
- **Paylaşımlı doku ve üreticiler** (oyun paketine girmeyen geliştirme betikleri): `tools/blender/osmanli_dokular.py` ortak 11 PNG
  doku/normal haritasını `assets/models/osmanli/textures/` altına, `tools/blender/osmanli_konak.py` ise Blender 5.3 ile gömülü PNG
  taşımayan `assets/models/osmanli/konak_1..3.glb` dosyalarını üretir. `data/visuals.json` içinde şimdilik yalnızca Osmanlı `konak`
  (aşama 1–3) bu hatta geçirildi; eski `konak_model` yedeği durur.
- **Yüzey dokuları (2026-12-18, Görkem'in onayıyla; "1 numara"):** ambientCG'nin 13 CC0 dokusu (`assets/textures/KAYNAK.md`)
  `tools/doku_hazirla.py` ile 512 px'e küçültülüp yan yana dizilir (`surface_albedo.jpg`, `surface_normal.jpg`; Godot
  `2d_array_texture` olarak alır, `slices/horizontal` = 13). `assets/shaders/surface.gdshader` dokuyu dünyaya göre üç
  eksenden sarar (triplanar; model UV istemez) ve **ayrıntı** olarak uygular: dokunun rengi kendi ortalamasına (en
  küçük mip) bölünüp palet rengiyle çarpılır (ayrıntı en çok ×1,8). Renkler paletten kalır; kabartma (normal map)
  dünya normaline "UDN" karışımıyla. `SurfaceTextures` (`scripts/world/models/surface_textures.gd`): `LAYERS` sırası
  (aracınkiyle aynı), katman başına doku boyu (m) ve gücü, palet anahtarı → katman (`KEY_LAYER`; listede olmayan
  anahtar düz renk: kubbe kurşunu, bez, cam, fener…).
  - **Binalar:** birleşik mesh (`_bake_static_parts`) her parçanın katmanını UV.x'e yazar (`_bake_meshes(..., layers)`),
    malzeme `SurfaceTextures.material()` (seçim vurgusu `set_emission`). Arsa `_plot_material` da dokulu
    (`_plot_layer`: binalarda "sand"; araziler Ormanlık "ground", Tarla "grass", Kil Ocağı "sand", Demir Madeni
    "rock"; harita kareleri "grass": çimenli toprak açık zeminde lekeli duruyordu).
  - **Sur:** dokulu anahtarlar (taş, ahşap, çim) `fixed_layer` + `base_color`'lı ShaderMaterial, ötekiler düz renk.
  - **Araziler:** blok yan bantları ve birleşik parçalar dokulu (`FieldModel._texture_layers`).
  - **Zemin:** köy ve arazilerin çimen dilimi ile haritanın kenar bantları "ground" (`EntityView._add_slab(..., layer)`).
    Sur içinin toprağı (`packed_earth`) ve sokaklar (`cobble`) kendi gölgelendiricileri: dokunulmadı.
  - **Maliyet:** RX 6700, köy 11,4 → 11,7 ms; harita 9,5 ms. Dokular projede ~2,3 MB.
  - Değiştirmek: `tools/doku_hazirla.py`'de `LAYERS`'a ambientCG kimliği (zip `art/hazir/ambientcg/`'de), aynı sırayla
    `SurfaceTextures.LAYERS`, `slices/horizontal` güncellenir. Kiremit (RoofingTiles006) düz kare taş gibi; daha kıvrık
    bir kiremit (ör. RoofingTiles013A) denenebilir.
- **Denetim (2026-12-18, ana oturum):** üç aşama köyde gündüz ve gece çizilip kontrol edildi (pencereler gece yanıyor,
  duman, gölge, ölçek tutarlı). Düzeltildi: sarmalayıcı arsayı `_ready`'den önce bağladığı için arsanın doku katmanı
  kurulmuyordu ve genel paletin koyu arsa rengini (`#8A7F66`) alıyordu; artık `BuildingModel._attach_plot` ve
  `visuals.json` Konak kurallarında `"colors": {"plot": "#CDBB94"}` (Osmanlı arsası). Not: Konak kendi dokularını
  (`assets/models/osmanli/textures`, betikle üretilmiş) kullanır, öbür binalar ambientCG dokularını (§4.69); ikisi
  yan yana uyumlu görünüyor, ileride tek doku setinde birleştirilebilir.

### Binaların tıklama şekli modelin kendisi (Görkem, 2026-12-21: "Japon oynuyorum, Merkez Konak'tan dolayı Medrese'ye tıklayamıyorum")
- **Kök neden:** `BuildingModel._fit_shape` tıklama kutusunu arsanın tamamı × binanın tepe yüksekliği kuruyordu. İzometrik
  kamerada yüksek binanın (Japon kalesi) görünmez kutusu arkadaki binaların önüne düşüyor, ışın önce ona çarpıyordu.
- **Ölçüm** (geçici araç: köyü kurup her binanın kameraya dönük yüzeylerinden noktaları ekrana izdüşürür, oyunun
  tıklama ışınını atar): seviye 10 Japon köyünde Medrese'ye tıklamaların yalnızca %35'i Medrese'yi seçiyordu (%51
  Konak); Osmanlı Medrese %13, Viking Hamam %19 / Kiremithane %22, birçok binada %50–80.
- **Düzeltme:** alçak arsa levhası (`ground_height`; inşaatta iskele boyu) + modelin görünen meshlerinden
  `ConcavePolygonShape3D` (`Body/ModelShape`, `backface_collision`); model ya da dönüşümü değişmedikçe yeniden kurulmaz
  (`_model_shape_key`). Arazi ve harita kareleri kendi `_fit_shape`'lerini (levha + çekirdek) korur. Ölçüm sonrası
  Japon Medrese'si %89 (kalan, Konak'ın gerçek gövdesinin önünde durduğu yerler), dört medeniyette 3. ve 10. seviyede
  hiçbir bina gerilemedi; Sur'un çarpmayan noktaları önceki gibi (kendi kutuları). Test `test_game_db.gd ›
  test_building_click_shape_follows_model`.

### 4.72 Yeni doğa: dokulu ağaçlar, zemin, yumuşak yol (Görkem onayladı, 2026-12-22)

Görkem'in görsel yenileme brifi; plan `docs/superpowers/plans/2026-12-22-visual-overhaul.md` (yerelde). **Faz 1: yalnızca
Köy surunun dışı.** Araziler, Harita ve sur içi eskisi gibi; sonraki fazlara Görkem oyunda bakıp karar verir.
**Görkem'in kararı (2026-12-22): main'e alındı; şimdilik iki tarz yan yana kalır** (Köy surunun dışı gerçekçi, Araziler
ve Harita low-poly; ikisini de beğeniyor). Kararsız, arkadaşlarına gösterecek; Görkem istemeden Faz 2'ye geçilmez.

- **Açma/kapama:** `visuals.json › village_scenery.params.nature` {chunk, tree_height, bush_height, shadows, road_feather,
  mask_pixels}. Blok silinince kodla kurulan ağaçlar, düz zemin ve ekran boyamalı mevsim döner. `tree_near_height` [a, b]:
  sura, yola ve tarlaya d m uzaktaki ağaç en çok a + b·d m (arkasını örtmesin).
- **Ağaç seti** `assets/nature/` (`nature.glb`: conifer_a/b, broadleaf_a/b, bush_a; boy 1, taban 0; tek atlas). Kaynak
  Sketchfab, 99.Miles, **CC BY 4.0: atıf zorunlu** (`KAYNAK.md`, `dist/OKUBENI.txt`). Verilen `low_poly_assets.blend`'deki
  kaya, fidan ve öteki çalılar lisanslı modelde yok; kullanılmaz. Üretim `tools/blender/doga_disa_aktar.py`.
- **`NatureSet`:** `Scenery._place` ağaç ve çalıları buraya verir (yerleşim ve tohum aynı); tür ve 80 m'lik parça (`chunk`) başına
  bir MultiMesh. Kaya, ot, tarla, köprü eski köşe renkli mesh'te.
- **`nature_leaf.gdshader`:** normaller karta değil gövdeden dışa, tepede yukarı bakar (hep yukarı baksa
  `SkyFx` karı ağacı bütünüyle örtüyor, kışın orman kayboluyordu), ağaç gölge düşürür ama almaz (yoksa kartlar
  siyahlaşıyor). Yalnızca yaprak dökenler mevsimle boyanır; kabuk ve iğne yapraklılar kendi renginde.
- **Mevsim malzemede:** `SkyFx` küresel `season_leaf` / `season_ground`'u yazar (`sky.seasons[id].leaf / ground`); gök
  efektleri kapalıyken yaz rengi. Yeni doğanın görünümünde `SkyFx.screen_foliage` false (yeşiller ekranda boyanmaz;
  kar, gece tonu, bulut sürer). Bu yüzden sur içindeki eski ağaçlar ve dışarıdaki eski ot, çiçek ve yeşil tarlalar
  sonbaharda yeşil kalır (Faz 2).
  **Tuzak:** Godot 4.7 küresel `color` değişkenini `source_color` ile bile doğrusala çevirmiyor (ölçüldü); shader çevirir.
- **Zemin** `nature_ground.gdshader`: `SurfaceTextures` katmanları, altıgen örnekleme, geniş renk lekeleri. Toprak yol
  `GroundMask` maskesinden; ayrı saydam şerit olamaz (SkyFx saydamlardan önce çizilir, yol geceleri parlak kalırdı).
- **Kenar yumuşatma** bütün görünümlerde MSAA ×8 → ×4 (`project.godot`; bütçe için, Görkem kabul etti).
- **Ölçüm:** `tools/koy_onizle.tscn -- --bench 1 [--view fields|map] [--season sonbahar]`; bütçe kuralı: yeni medyan GPU ve
  CPU süresi aynı makinede ölçülen eskisini geçmez. Dönüşümlü ölçüm (eski/yeni sırayla,
  yaz, sv 10), eski → yeni ms: Köy GPU 6,1 → 5,9, CPU 1,9–2,1 → 1,6–1,9; Araziler 5,2 → 4,2, CPU 0,3 → 0,3; Harita
  6,1 → 4,9, CPU 0,45 → 0,45. CPU çalıştırmadan çalıştırmaya oynar, yalnızca art arda ölçülen çiftler karşılaştırılır.
  Parça 40 m iken Köy'ün CPU'su ~0,07 ms fazlaydı (çizim çağrıları), 80 m'ye çıkarıldı. Açılış süresi ve en uzun kare değişmedi. Testler `tests/test_nature.gd`.
