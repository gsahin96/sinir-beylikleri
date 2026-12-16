# Vikingler ve Feodal Japonya

> CLAUDE.md'den taşındı (2026-12-13; bağlamı küçültmek için). Metin aynen; bölüm numaraları korunur.
> Bu konudaki kararlar burada güncellenir; CLAUDE.md'deki dizin satırı gerekirse düzeltilir.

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
- **(2026-12-16: Viking ve Japon binaları köyde artık kodla low-poly 3B, `viking_<bina>_model` / `japon_<bina>_model`;
  aşağıdaki 2B bina kuralları ve ölçek ayarları tarihçe; §4.61.)**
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
- **Tenshu (Merkez Konak) büyütüldü (Görkem'in geri bildirimi "çok küçük", 2026-12-13):** çizimde kale, hendek ve
  geniş toprak zeminle birlikte arsanın tamamına sığdırılmıştı (anchor genişliği 1096 = resmin eni): köyde 4,2 m
  yükseklik, ~11 m² ile kendi köyündeki Depo, Ambar ve Jinja'dan küçüktü (Osmanlı/Viking Konak'ı aşama 3'te
  6,2–6,4 m, 20–24 m²). Yeniden kesilmedi; yalnızca `visuals.json › japon:konak` anchor genişliği: aşama 1 **845**
  (iç taş platformun eni: kale arsayı tam dolduruyor, ×1,3), aşama 2 **783** (×1,4), aşama 3 **731** (×1,5; Osmanlı
  Konak'ı aşama 3 kadar). Hendek halkası arsadan taşar, meydana düşer; komşu binalara değmez. Tek çizim olduğu için
  büyüme ölçekle verildi. Tıklama kutusu `_top`'tan kendiliğinden uzar.
- Kayıt sürümü değişmedi; veri parmak izi değişti. Testler `tests/test_japan.gd`; dört medeniyet bekleyen testler
  güncellendi (598 test).
- **Eksik aşamaların 1. grubu (2026-12-13 akşam; `GEMINI_PROMPTLARI` §15.3):** Gosho (Saray), Terakoya (Medrese), Dojo
  (Kışla), Umaya (Ahır), Kawara-gama (Kiremithane) üç ayrı aşamalı: eski tek çizim aşama 2, yeni çizimler aşama 1 ve
  3 (`art/gemini/bina_japon_<bina>_<1|3>.jpeg`). Tenshu (Konak): aşama 1 tek katlı konut (yedek çizim), aşama 2 yeni
  iki katlı kale kulesi (ikisi tam arsa, ölçeksiz), aşama 3 büyük kale (geçici ölçek 731 kaldı). Kalan 10 bina hâlâ
  tek çizim (2. grup bekleniyor). `anchor`'lar ölçüldü; oyunun kamerasıyla `tools/model_onizle.gd` ile çizildi.
- **Tenshu yeniden büyütüldü (Görkem: "merkez binası hâlâ küçük", 2026-12-13 gece):** köy seviye 2 / 5 / 10'da
  çizilip Osmanlı köyüyle karşılaştırıldı; Konak kendi köyündeki tek çizimli Depo, Ambar ve Jinja'dan küçük
  kalıyordu. `visuals.json › japon:konak` anchor genişliği: aşama 1 **822** (×1,33; yedek konut), aşama 2 **880**
  (×1,25; yeni kule), aşama 3 **609** (731'den ×1,2; kale). Yükseklik ~3,6 / 4,9 / 5,7 m (Osmanlı 2,7 / 4,0 / 5,7).
  Aşama 3'te kale meydanın kenarına biraz taşar, yollara ve binalara binmez. Ölçüm: medeniyetler arası tablo (resmin
  tepesi ile arsa ortası arası, m) — Japon Saray, Medrese, Kışla ve Ahır'ın yeni aşama 3'leri aşama 2'den alçak
  (Gemini geniş ama alçak çizdi); ölçekle büyütülmedi (avlu duvarları yollara taşardı), Saray ve Medrese için
  `GEMINI_PROMPTLARI` §15.3'e isteğe bağlı yeniden çizim eklendi, 2. grup istemleri "daha yüksek" diye sıkılaştırıldı.
  Tek çizimli Japon binaları (Depo, Ambar, Jinja…) erken seviyede büyük: aşama 2 çizimi seviye 1'den görünüyor; 2. grup
  gelince düzelir.
- **Eksik aşamaların 2. grubu (2026-12-13 gece):** Depo, Ambar, Pazar, Sığınak, Değirmen, Hızarhane, Dökümhane, Hamam,
  Silahhane ve Jinja'nın aşama 1 ve 3'ü (20 resim, düz gri zemin: `bina_resimleri.py --stage --shadow --cool`, ölçüler
  belgedeki kurala göre). Artık bütün Japon binaları üç aşamalı (Konak'ın aşama 1'i yedek çizim). Gemini aşama 3'leri
  çoğunlukla arsayı dolduran alçak yapı toplulukları olarak çizdi (ör. Jinja 4,6 → 2,2 m); köy seviye 2 / 5 / 10'da
  çizildi, büyüme okunuyor, ölçeklenmedi. Değirmen'in aşama 1'inde su çarkı yok, aşama 3'ünde çark durağan.
- **İnsan ölçeğiyle yeniden ölçüldü, Japon binaları büyütüldü (Görkem: "Japon binaları küçük duruyor",
  2026-12-13 gece):** `tools/model_onizle.gd -- <varlık> <png> insan=1` her aşamanın önüne 1,75 m'lik ölçü insanı koyar;
  dört medeniyetin 16 binası × 3 aşaması çizildi. Bulgular: Osmanlı kapıları insan boyunda (doğru); Viking biraz
  kısa, kabul edilebilir; Roma çizimlerindeki küçük insanlar ölçü insanının yarısı ama kapı ve sütunlar makul
  (değiştirilmedi); **Japon** yeni aşamalarda (1 ve 3) bir kat ~1,4 m, kapılar insanın yarısı; eski aşama 2'ler biraz
  daha iyi. Tam insan ölçeği 1,6–2 kat isterdi (arsa 4 m → 6–8 m, komşulara biner); orta yol: Japon binalarının
  anchor genişliği aşama 1 ve 3'te ÷1,4, aşama 2'de ÷1,15, Konak'ta ayrıca ÷1,15 (822/880/609 → 715/765/530). Arsalar
  arsadan taşar (en çok ~0,8 m), köy seviye 2 / 5 / 10'da çizildi: komşulara binmiyor, Konak en belirgin. Daha
  fazlası için Gemini'den daha az ama daha büyük yapılı yeniden çizim ya da arsaları büyütmek gerekir (Görkem'e
  soruldu).
- **§15.4 A grubu insan ölçeğinde yeniden çizildi (2026-12-13 gece):** Konak, Depo, Ambar, Kışla, Pazar, Medrese,
  Jinja ve Saray üç aşama (24 Gemini resmi, 2048², düz gri zemin; Pazar'da 13. resim aşama 3, 14. aşama 2). Eski
  çizimler `art/gemini/japonya/binalar/_eski/` (araçlar bakmaz; `bina_resimleri.py`'deki eski Konak takma adı
  kaldırıldı). Ölçü insanıyla Osmanlı'yla aynı ölçekte; anchor'lar ölçeksiz, yalnızca Konak ×1,15 (aşama 3 ~5,7 m,
  Osmanlı Konak'ı kadar). B grubu (Sığınak, Değirmen, Hızarhane, Kiremithane, Dökümhane, Hamam, Ahır, Silahhane) eski
  çizim ve geçici ×1,4 / ×1,15 büyütmeyle; yeni çizimleri gelince büyütme kalkar.
- **§15.4 B grubunun ilk üçü (2026-12-13 gece):** Sığınak, Değirmen ve Hızarhane üç aşama yeni çizimle
  (`bina_resimleri.py [--hd] --stage --shadow --cool japon_<bina>_<n>`; eskiler `_eski/`). Anchor'lar ölçeksiz (A grubu
  kuralı: x = alt satırın ortası, y = en sol sütunun en üst opak pikseli, w = 2 × (x − sol); A grubunun değerlerini
  aynen verdi); ölçü insanıyla Depo'yla aynı ölçekte. Değirmen'in su çarkı çizimde durağan (dönen parça yok).
  Kiremithane, Dökümhane, Hamam, Ahır ve Silahhane hâlâ eski çizim + geçici büyütme.
  Değirmen ve Hızarhane `--holes` ile kesilir (açık sundurmaların içinde arka planın açık grisi kalıyordu; Görkem
  "Değirmen'in bazı kısımları beyaz kalmış"), anchor'lar değişmedi.
