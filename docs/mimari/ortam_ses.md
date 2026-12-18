# Köy yaşamı, ses ve ortam efektleri

> CLAUDE.md'den taşındı (2026-12-13; bağlamı küçültmek için). Metin aynen; bölüm numaraları korunur.
> Bu konudaki kararlar burada güncellenir; CLAUDE.md'deki dizin satırı gerekirse düzeltilir.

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

### 4.29 Ses (uygulandı, 2026-12-06)
- **Kararlar (Görkem):** hazır **CC0** sesler (OpenGameArt, Kenney); ilk aşamada arayüz sesleri, oyun olayları, arka plan müziği ve ortam sesleri. Kaynaklar ve lisanslar `assets/audio/KAYNAKLAR.md` (her dosya; lisans sayfada doğrulandı). Dosyalar `assets/audio/{music,ambience,sfx}/`; WAV'lar Godot'nun QOA sıkıştırmasıyla içe aktarılır; müzik ve ortam sesleri `.import`'ta döngülü (`loop=true`, WAV'da `edit/loop_mode=2`).
- Veri `data/audio.json` → `AudioDef` (`GameDb.audio`): `volumes` (varsayılan seviyeler 0–1: master, music, effects, ambience), `music` (görünüm → çalma listesi, `fade_sec`), `ambience` (görünüm → dosya + `volume_db`), `sounds` (kimlik → `files` (biri rastgele) + `volume_db`). Kimlikler `AudioDef.SOUND_IDS` (kod bunları çalar; eksik veya bilinmeyen kimlik ve bulunamayan dosya hata). Yollar `ResourceLoader.exists` ile doğrulanır (dışa aktarılmış oyunda ham dosya değil içe aktarılmış kaynak bulunur).
- `Sound` autoload (`scripts/autoload/sound.gd`): sunucu ve headless'ta kapalı (`enabled`). Ses yolları `Music`, `Effects`, `Ambience` (çalışırken kurulur). Olay sesleri `EventBus.sound_requested(id)` ile (GameState'teki bildirimlerin yanında: inşaat başladı/bitti, eğitim, sefer, keşif, takas, ödül, unvan, kahraman seviyesi/ölümü, yaklaşan ordu davulu, tur sonu), baskın uyarısı başlarken borazan (`RaidBanner`), rehberdeki görev tamamlanınca çan (`GuideCard`), her `error` bildiriminde hata sesi, dünyada seçimde `select`, sayfa açılış/kapanış. Her `BaseButton` tıklaması kendiliğinden `click` çalar (`node_added`; istemeyen düğmeye `no_click_sound` meta). Aynı ses 0,08 sn'den sık çalmaz; 8 efekt sesi aynı anda. Müzik görünüme göre (Araziler/Köy/Harita; sayfalar müziği değiştirmez), iki çalar arasında yumuşak geçiş, her girişte listedeki sıradaki parça; ortam sesi görünüme göre.
- Oyuncunun ayarları kayıttan ayrı: `user://settings.cfg [audio]` (dört seviye + `muted`). Ayarlar sayfasında "Ses": dört kaydırıcı, "Sesi kapat", "Sesleri dinle" (her olay sesini tek tek çalar; adlar `UiText.sound_name`).
- Boyut: oyun paketi 1 MB → 28,8 MB (en büyükleri `music/exploration.mp3` 9,4 MB ve `ambience/wind.ogg` 8,2 MB). Seçimler dinlenmeden dosya adı/süreye göre yapıldı; beğenilmeyen ses `data/audio.json`'dan değiştirilir. `tests/test_game_db.gd › test_audio_data_is_validated`.
- **Medeniyet sesleri (Görkem'in isteği, arkadaşlarla deneme geri bildirimi; 2026-12-13):** "Japon köyünde Kışla'ya
  tıklayınca Japon askerler bağırsın". **Kararlar (Görkem):** dört medeniyet; olaylar askerî bina tıklama, eğitim
  bitişi, sefer çıkışı, diğer binalar (Konak/Pazar, İbadethane); binalarda insan sesi, seferde çalgı.
  - Veri: `audio.json › sounds`'ta `"<medeniyet>:<kimlik>"` anahtarı (ör. `"japon:march"`; `visuals.json`'daki `roma:`
    öneki gibi); `AudioDef.sound_for(civ, id)` varsa onu, yoksa ortak kimliği verir; `Sound.play(id)` oyuncunun
    medeniyetine (`GameState.data.civilization`) göre çözer. Yeni ortak kimlikler `select_military`, `select_civic`,
    `select_worship` (ortak dosyaları eski `select.ogg`, yani medeniyet sesi yoksa eski davranış). `building_select`:
    bina → seçim sesi (Kışla/Ahır/Saray askerî, Konak/Pazar çalgı, Cami İbadethane); yalnızca inşa edilmiş binada,
    yoksa `select`. **2026-12-15 (Görkem: "ana müzikle üst üste geliyor"): binalar sessiz, listede yalnızca Kışla
    (asker narası) kaldı; listede olmayan bina hiç ses çalmaz** (arazi ve harita karesi seçimi `select` çalar). Ayarlar › Sesleri dinle medeniyet seslerini de listeler (`Sound.play_key`, "Japon · …").
  - Dosyalar `assets/audio/sfx/civ/<medeniyet>_<tür>.ogg` (23 dosya, 1 MB; Freesound CC0, kaynaklar
    `KAYNAKLAR.md`): Freesound'un girişsiz yüksek kaliteli OGG önizlemesi indirildi, uzunlar kesildi, tepe −1 dBFS
    (soundfile ile; kesim noktaları `KAYNAKLAR.md`'de). Osmanlı: genel ordu narası, davul, saz, ney; Roma: gladyatör
    narası, boru/trompet, lir, el çanı; Viking: savaş çığlığı, inek boynuzu (prillarhorn), Demir Çağı liri, şaman
    davulu; Japon: kabuki seslenmesi + katana çekme, "yatta!", horagai (deniz kabuğu borusu), şamisen, Daitokuji
    tapınak çanı. **Eksikler:** CC0 gerçek Japonca kiai / "ei ei oh", Osmanlı'ya özgü nara ve zurna, gerçek Roma
    cornu kaydı bulunamadı (yerlerine yukarıdakiler). Seçimler dinlenmeden zarf ölçümüyle yapıldı; beğenilmeyen ses
    `audio.json`'dan değiştirilir. Test `test_game_db.gd › test_civ_sounds_override_shared_ones`.

### 4.36 Ortam efektleri (Görkem'in isteği, 2026-12-10; uygulandı)
- **Kararlar (Görkem):** "şehir çok statik": bacalardan duman, hafif rüzgâr, uçuşan yapraklar; yalnızca **Köy ve
  Araziler** (harita sade, 51×51 performansı için); Ayarlar'dan kapatılabilir. **Yapraklar beğenilmedi (Görkem,
  2026-12-10): `leaves.enabled: false`** (kod duruyor); duman beğenildi.
- `scripts/world/ambience.gd` (`Ambience`, yalnızca görsel): veri `visuals.json › ambience.params` (`wind_direction`,
  `wind_strength`, `sway`, `flag`, `smoke`, `leaves`; görsel varlık `ambience`, `GameDb.VIEW_ENTITY_IDS`, sahne
  `scenes/views/ambience.tscn`). `EntityView` görünüm kurulurken `Ambience.configure` çağırır; Köy ve Araziler
  `_add_ambience(alan, zemin)` ile görünümün üstünde rüzgârla sürüklenen yaprakları kurar (GPUParticles3D, kameraya
  dönük eşkenar dörtgen, renkler veriden). Rüzgâr küresel gölgelendirici değişkeni `wind` (project.godot
  `[shader_globals]`; x, y yön, z güç, 0 = kapalı).
- **Duman:** `BuildingModel._smoke(at, strength)` → `Ambience.smoke` (low-poly bulutlar yükselir, rüzgârla kayar,
  büyüyüp solar; grup `ambient_smoke`). `BuildingModel._chimney` ve `OttomanModel._capped_chimney` bacaları tüter;
  ocak, fırın, külhan, kamp ateşi `_smoke` ile. Harita kareleri tütmez (`_smoking = false`).
- **Rüzgâr:** `Scenery` tek meshi `assets/shaders/wind_sway.gdshader` ile (köşe rengi; zeminden yükseldikçe ağaç ve
  otlar eğilip salınır, zemin/tarla/yol kıpırdamaz; `params.wind: false` → durağan, harita çevresi böyle). Bayraklar
  `BuildingModel._flag`/`_cloth` ve Sur'da `WallModel._add_cloth` ile bölünmüş bez + `flag_wave.gdshader` (direkteki
  kenar sabit; `hanging` asılı sancak); seçim ışıması gölgelendirici parametresiyle. Harita kareleri parçaları tek
  meshte birleştirdiği için düz bayrak (`_waving_flags = false`).
- **Hareketli su (Görkem onayladı, 2026-12-11):** `assets/shaders/water.gdshader` (`Ambience.water_material`;
  ayarlar `visuals.json › ambience.params.water`: scale, speed, sparkle, ripple): kayan iki katman dalga ve parıltı,
  yalnızca yukarı bakan yüzlerde. Modellerde (`BuildingModel._swap_water`: kurulumdan sonra "water" malzemeli parçalar;
  Roma havuz/kanal/çeşme, Osmanlı 3B parçalar) ve haritada: göl karesinin levhası (`MapTileModel._apply_water_plot`) ve
  birleşik meshte köşe rengi suyun rengine yakın yüzler (vaha göleti; `use_vertex_color`, `water_a/b`); harita
  kareleri `_animated_water = false`. 2B çizimlerde: `params.water_mask` (`tools/su_maskesi.py`: suyu yalnızca verilen
  bölgede renginden tanır, çünkü kurşun kubbeler ve İznik çinileri de mavi; şimdilik yalnızca Hızarhane 3'ün kanalı) →
  `SpriteBuildingModel._add_water`: çizimin önünde maske dokulu billboard dörtgen
  (`assets/shaders/sprite_water.gdshader`, akış yönü `water_flow`; `render_priority` 1, çünkü çizim de saydam
  geçişte; `Sprite3D` özel malzemeyi kullanmadığı için `QuadMesh`). Efektler kapalıyken (küresel `wind.z` 0) desen durur.
- **Akan nehir (yalnızca görsel; Görkem onayladı, 2026-12-11):** `Scenery` `params.river` (Köy ve Araziler'in uzak
  katmanında, `visuals.json › village_scenery / fields_scenery .params.far.river`): orta çizgi `TownStreets.smooth`
  ile yumuşar; toprak kıyılar (köşe renkli ana mesh, `river_bank`), su ayrı mesh (UV.x akış boyunca, UV.y enine
  metre; `water.gdshader` `uv_flow` kipi, `flow_speed`), yolların kestiği yerlerde taş köprü (`_bridges`: ayaklar,
  tabliye, korkuluk, rampalar; renkler `bridge`, `bridge_dark`). Ağaçlar ve tarlalar nehirden yollar gibi kaçar
  (`_road_distance`). Haritada nehir yok (oyun kuralı olur; Görkem'e sorulacak).
- **Ayar:** Ayarlar › Görüntü › "Ortam efektleri" (`Ambience.is_enabled/set_enabled`; `user://settings.cfg [display]
  ambient_effects`, varsayılan açık). Kapatınca rüzgâr gücü 0, duman ve yapraklar gizlenir; EventBus
  `ambient_effects_changed`. Kayıt değişmedi.

### 4.52 Olay canlandırmaları (Görkem'in isteği, 2026-12-14: "oyunumuz çok statik gözüküyor" → "olaylar canlansın")
- **Kural:** yalnızca görsel; oyun durumuna dokunmaz, EventBus'ı dinler. Ayarlardaki "Ortam efektleri"nden bağımsız,
  hep açık. Sayılar betiklerin başındaki sabitlerde (kural değil, görünüş).
- **Görev ödülü** (Görkem'in eklediği): `GameState.request_claim_quest` ödülden önceki ve sonraki miktarın farkını
  `EventBus.resources_gained(gained)` ile yayar (depoya sığmayan kısım uçmaz). `scripts/ui/fx_layer.gd` (`FxLayer`,
  `Main._ready`'de, katman 20): her kaynaktan 5–12 simge (her 120 birime bir) fareden (tıklanan "Ödülü al") saçılır, bir
  an asılı kalır, yana kavisli yolla üst çubuktaki kaynak kutusunun simgesine uçar; tıklanan yerden "+1.200" yükselir.
- **Akan sayılar:** `ResourceDisplay` gösterdiği miktarı gerçeğine akıtır (her saniye farkın 6 katı; harcama da akar);
  uçuş sürerken artış bekler (`hold`), her simge varınca payı eklenir, simge büyüyüp küçülür, kutu bir an parlar
  (`arrive`). Köy değişince ve oyun yüklenince akmaz, hemen gösterilir.
- **İnşaat bitince:** `EntityView._refresh` görünür görünümde bir varlığın seviyesi artınca `EventFx.build_done`
  (`scripts/world/event_fx.gd`): bina 1,6 m yukarıdan iner, yere değince toz halkası ve altın kıvılcımlar çıkar, bir an
  basılıp toparlanır. Yeni aşamanın çizimi o karede yüklendiği için efekt iki kare sonra başlar. Parçacıklar derinlik
  sınamasız (2B çizimler arsayı örtüyor). Gizli görünüm açılırken biriken yenilemelerde oynamaz (`_quiet`).
- **Arazilerden üretim:** `FieldsView._process` her alanın üretimini biriktirir; en az 1 birim olunca ve 4–9 sn arayla
  alanın üstünden kaynak simgesi ve "+N" yükselir (`EventFx.float_gain`, Label3D + Sprite3D). Depo doluysa gösterilmez.
- **Baskın ve savaş:** köylerinden birine eşkıya, rakip ya da oyuncu ordusu yürürken (BaskınŞeridi'yle aynı koşullar)
  3B görünümün kenarlarında kızıl hale yavaşça atar (arayüzün altındaki katman 0, gölgelendirici). Savunma savaşı
  sonuçlanınca (`EventBus.defense_fought(won)`: eşkıya baskını, rakip saldırısı, oyuncu saldırısı ve fetih; keşif hariç)
  kamera sarsılır, ekran yenilgide kızıl, zaferde altın bir an parlar.
- **Nüfus** (Görkem'in eklediği, aynı gün): ekrandaki bir inşaat bitince `EntityView` `EventBus.population_gained(miktar,
  dünyadaki nokta)` yayar; bina yere oturunca (0,55 sn) binanın üstünden nüfus başına 4 simge saçılıp üst çubuktaki
  Nüfus simgesine uçar, "+1 nüfus" yükselir; sayı simgeler vardıkça artar (`TopBar.population_hold / arrive`).
- **Yapılmadı (önerildi):** eğitim bitince köy kapısından çıkan asker grubu; haritada figürlü ordular ve kervanlar.
- Kızıl hale saydamlığı 0,3–0,55 (ilk denemede 0,22–0,45 soluk, 0,35–0,7 ışık turunda baskınla birlikte fazla geldi).

### 4.53 Gün ışığı, bulut gölgeleri, kuşlar (Görkem'in seçimi, 2026-12-14: "Işık ve bulutlar")
- **`scripts/world/sky_fx.gd` (`SkyFx`):** her 3B görünümün kamerasına takılır (`EntityView._ready`, Köy, Araziler,
  Harita). Tam ekran dörtgen (`blend_mul`, en son çizilir: etiketler ve duman da kararır) iki iş yapar:
  - **Gün döngüsü:** oyun saati = `s.round_elapsed_days` × 24 + `sky.start_hour` (8; tur sabah başlar). Saat oyun
    günüyle ilerler (×25'te bir gün ≈ 58 gerçek dakika, ×200'de ≈ 7). `sky.day` [saat, renk] listesindeki tonlarla
    görüntü çarpılır: gece mavi `#8A95C2`, 06:00 soluk pembe, 07:30 sıcak sabah, 10–16 beyaz, 18:00 altın, 19:30 akşam
    turuncusu. 2B Gemini çizimleri gölgelendirilmediği (`shaded = false`) için ışık değil görüntü tonlanır; güneşin yönü
    değişmez (çizimler sabit ışıkla çizildi). Gece pencere ışıkları yok (her çizim için ayrı konum ister).
  - **Bulut gölgeleri:** derinlikten dünyadaki nokta bulunur, iki katman dikişsiz gürültü (`FastNoiseLite`, 256 px)
    rüzgâr yönünde gerçek zamanla kayar (`sky.clouds`: koyuluk 0,24, ölçek 0,016/m, eşik 0,5, yumuşaklık 0,22, hız
    1,1 m/sn); kamera kayınca gölgeler dünyada kalır. Gökyüzü (derinliği olmayan yer) gölgelenmez.
- **Kuşlar:** gündüz (06:30–19:30) 30–70 gerçek saniyede bir 4–8 kuşluk gevşek V sürüsü görünümün bir kenarından girip
  öbüründen çıkar (6 m yükseklik, kanatlar genişleyip daralarak çırpar); boyut ve hız kamera yakınlığıyla ölçeklenir.
  Kuş = iki üçgen kanat, ışıksız koyu renk (`sky.birds`).
- **Ayar:** Ayarlar › Görüntü › "Gün ve gece, bulut gölgeleri, kuşlar" (`SkyFx.set_enabled`; user://settings.cfg
  [display] sky, açık varsayılan). Üst çubukta hız seçiminin solunda oyun saati ("14:20"; kapalıyken gizli).

### 4.54 Hazır CC0 köylüler (Görkem'in isteği, 2026-12-14: "internetten hazır yürüyen köylüler bulup köye ekle")
- **Karar:** §2.3'teki "hazır asset paketi yok" kararına istisna; köy yaşamı (§4.20) yeniden açık
  (`visuals.json › village_life.params.enabled: true`, `kit: true`).
- **Kaynak:** Quaternius'un ücretsiz [Standard] paketleri, CC0: Modular Character Outfits – Fantasy (Peasant ve Ranger
  kıyafetleri), Universal Base Characters (gövde, saçlar), Universal Animation Library (45 animasyon). Ham zip'ler
  `art/hazir/quaternius/` (git'te yok, `.gitignore`); `tools/koylu_hazirla.py` gerekenleri `assets/characters/quaternius/`
  altına alır (dokular 1024/512 px'e küçültülür; kaynaklar `KAYNAK.md`). Ücretsiz pakette ayrı baş yok: tam gövdeden
  bağ pozunda baş ve boyun (y ≥ 1,5 m) ile kısa kollu kıyafette önkol ve eller (|x| ≥ 0,48 erkek, 0,70 kadın) üçgenleri
  bırakılır (`*_Head*.gltf`).
- **`scripts/world/character_kit.gd` (`CharacterKit`):** figür = kıyafet + baş (+ saç, sakal) glTF'leri, hepsi aynı
  iskelette (`Armature/Skeleton3D`); her parçanın AnimationPlayer'ı ortak kütüphaneyi (UAL1_Standard.glb; Godot "_Loop"
  ekini atar ve döngüye alır) aynı anda oynatır: yürürken `Walk` (oynatma hızı gerçek hıza uyar, ayak kaymaz), sohbette
  `Idle_Talking`, durunca `Idle`, bankta `Sitting_Idle` / konuşan `Sitting_Talking`, nöbetçi `Walk_Formal` (Ranger
  kıyafeti). Saç dokusu gri: saç ve kaş malzemeleri figür başına rastgele koyu renkle çarpılır. Eski low-poly figürün
  parçalarına karşılık görünmez yer tutucular (`Proxy`) vardır ki VillageLife'ın yük, bohça ve kol kodu aynen çalışsın.
- **Sokaklar:** VillageLife yolların Konak'tan (0, 0) başlamasını bekliyordu; şehir sokakları (§4.38) bir ağ.
  `VillageLife._network_roads`: sokak uçları başka sokağın ortasına değiyorsa orada bölünür, düğümler birleşir, meydanın
  kenarı Konak'a bağlanır; Konak'tan her bina sokağının ucuna ve kapıya en kısa yol (Dijkstra) eski "yol" olarak verilir.
- **Ölçü (Görkem: "çok büyük, baya küçült"):** boy 0,95 m (`kit_height`; ilk deneme 1,6), yürüme 0,6 m/sn, nöbetçi
  0,35, bank oturağı 0,24 m. Kadın oranı 0,45 (`kit_women`).
- **Bilinen:** tüm medeniyetlerde aynı orta çağ köylü kıyafeti; 3B model ile 2B çizimler yan yana; ~40 figürde deneme
  penceresinde kare hızı 91'den ~68'e indi (baş dosyaları tam gövdenin köşe verisini taşıyor; gerekirse küçültülür).
  Dosyalar 24 MB (animasyon glb'si 7,4 MB).
- **Gizlendi (Görkem, 2026-12-15: "köylüleri tekrar gizle, hiç güzel gözükmüyor"):** `village_life.params.enabled`
  yine false. `CharacterKit`, `_network_roads`, modeller (`assets/characters/quaternius/`) ve `kit` ayarları duruyor.

### 4.55 Mevsimler, ezan ve çan (Görkem'in isteği ve seçimleri, 2026-12-15)
- **Gün süresi:** zaten hızla orantılı: bir oyun günü 86.400 ÷ hız gerçek saniye (×1 24 saat, ×2 12, ×10 2,4,
  ×25 ≈ 58 dk); saat `s.round_elapsed_days`'ten (§4.53). Değişiklik gerekmedi.
- **Mevsimler (oyuna etkili; sayılar Görkem'in onayı):** `data/seasons.json`, `core/Seasons`, `SeasonsDef`. Yıl 30 oyun
  günü, tur ilkbaharda başlar, her mevsim 7,5 gün. İlkbahar etkisiz; yaz tahıl üretimi +%15; sonbahar kereste +%10; kış
  tahıl −%25 ve yolculuk süresi ×1,25 (ordu, eşkıya, beylik, gözcü, kervan, ortak saldırı; gönderildiği anki mevsim).
  Üretim `Economy.production_bonus`'a eklenir (tüm köyler), dökümde "Mevsim: Kış" satırı (eksi kırmızı). Kayıt biçimi
  değişmedi (mevsim gün sayısından). Mevsim değişince bildirim ("Kış geldi: tahıl −%25, ordular %25 yavaş",
  `EventBus.season_changed`); üst çubukta saatin önünde mevsim adı, ipucunda etkiler ve kalan gün. Testler
  `tests/test_seasons.gd`.
- **Gün saatleri:** `seasons.json › day`: yaz ve kış gündönümünde gün doğumu/batımı ve beş vakit (Türkiye saatiyle
  İstanbul: yazın imsak 03:27, akşam 20:39, yatsı 22:33; kışın imsak 06:39, akşam 17:39, yatsı 19:09); arası
  kosinüsle (`Seasons.day_time`). SkyFx gün tonu gün doğumu/batımına göre kayar (`_solar_hour`; tonlar 07:00 doğum,
  19:30 batım için yazılı).
- **Mevsim görünüşü:** SkyFx'in tam ekran dörtgeni artık ekranı okur (`hint_screen_texture`, saydamların ilki):
  yeşiller mevsim rengine döner (`visuals.json › sky.seasons`: ilkbahar taze, yaz sarımsı, sonbahar turuncu ve çimen
  az, kış soluk), kışın yukarı bakan yüzeylere (normal dokusu) gürültülü kar; geçişler `season_blend` (yılın %3'ü).
  Etiketler, duman, parçacıklar dörtgenden sonra çizilir (tonlanmaz). Ayar: "Gün ve gece, mevsim renkleri, …".
- **Ezan ve çan:** `audio.json › calls` (medeniyet → dosya, ses, en uzun süre, müziği kısma, vakitler). Osmanlı'da beş
  vakit ezan (mevsime göre kayan vakitler); kayıt AugustSandberg "Minaret" (Alanya, CC0, freesound önizleme OGG,
  1,5 MB; `assets/audio/KAYNAKLAR.md`), 45 sn'den uzunsa söner, çalarken müzik −14 dB. Roma'da el çanı 09:00 (pazar)
  ve 14:00 (hamamın sıcak suyu hazır; Klasik Roma'da kilise çanı yoktu), mevcut `sfx/bell.wav`. `Sound._check_calls`
  her adımda oyun saatinin bir vakti geçip geçmediğine bakar (bir oyun saatinden büyük sıçramada çalmaz), hangi
  görünümde olursa olsun. Vikingler ve Japonya'da yok.
- **Medeniyet müzikleri (Görkem, 2026-12-15: "ana müzik hep aynı; medeniyetlere özgü müzikler, sırayla çalsınlar"):**
  `audio.json › music.civ` (medeniyet → liste; `AudioDef.civ_music`): tanımlıysa görünümden bağımsız sırayla çalar,
  parça bitince (`finished`; müzik akışlarının döngüsü kapatılır, `Sound._no_loop`) sıradaki; görünüm değişince
  kesilmez; başka medeniyetin oyunu açılınca onun listesine geçer. Osmanlı: Hyoshi (Arap tarzı), Desert Loop, Shakkar;
  Roma: Greek Instruments, The Ancient Legend, Gladiator's Lament; Viking: Viking March + iki orta çağ parçası;
  Japonya: Jaoan, Oriental Somber, Asianoriental1. Hepsi CC0, OpenGameArt (`assets/audio/KAYNAKLAR.md`), 19,6 MB.
- **Mevsim geçişi (2026-12-15 düzeltme):** her mevsim tam haliyle başlar, son `season_blend` yıl payında sıradakine
  karışır (önceden sınırın iki yanına yayılıyordu; tur ilkbaharın ilk anında başladığı için açılışta yarı kış, karlı
  görünüyordu).
- **Anasayfanın müziği ve ezanın süresi (Görkem, 2026-12-15):** "Osmanlı oynadım, anasayfada ezan okunuyor":
  açılıştaki anasayfa artık anasayfaya dönüşle aynı yolu izler (`TitleScreen._on_first_load` → `home_requested`:
  saat durur, oyunun müziği/ortamı/vakit sesi duraklar). `Sound._at_home` iken başlayan oyun müziği ve ortam sesi
  duraklamış başlar, vakit sesi hiç çalmaz; anasayfa kendi müziğini döngüde çalar (`audio.json › music.home`:
  `market_day.mp3`, RandomMind CC0; Müzik kanalında, sönerek girer/çıkar), video sesiyle birlikte. Vakit sesleri oyun
  hızına göre kısalır: süre = dosya uzunluğu ÷ oyun hızı (×1'de 72 sn'lik ezanın tamamı, ×10'da 7,2 sn; ses
  hızlanmaz, sönerek kesilir), en az `calls.<medeniyet>.min_seconds` 2 sn (`max_seconds` kalktı;
  `Sound.call_seconds`). Testler `test_seasons.gd` sonu; açılışta oyun müziğinin duraklayıp anasayfa müziğinin
  çaldığı pencerede ölçüldü.

### Müzik kapalı, yeni uyarı sesleri (Görkem, 2026-12-15)

- Müzik kapalı (anasayfa ve oyun): `audio.json › music.enabled: false` (`AudioDef.music_enabled`; `Sound._switch_music`
  çalmaz); dosyalar duruyor. Listesi boş ses (`files: []`) sessizdir.
- Beğenilmeyen sesler değişti: inşaat/araştırma bitti `build_done` → `sfx/anvil.ogg` (örse üç çekiç vuruşu);
  eşkıya baskını `horn` ve köye yürüyen ordu `war_drums` → `sfx/war_horns.ogg` (savaş borularının ilk 5 sn'si).
  İkisi de OpenGameArt CC0, ses düzeyi −16 LUFS'e eşitlendi; kaynaklar `assets/audio/KAYNAKLAR.md`. Eski dosyalar
  duruyor.

- **Haritada seçim sessiz** (Görkem, 2026-12-15: "haritaya tıkladığımda çıkan sesler çok kötü"): `Sound._on_selection_changed`
  "tile" seçiminde çalmaz; yürüyen ordu kartı da ses çalmaz. Düğme tıklamaları ve bina sesleri değişmedi.

### Hava, kış, gece-gündüz sesleri ve yeni arayüz sesleri (Görkem, 2026-12-16)

- **Hava** (`scripts/world/weather.gd`, `Weather`; sayılar `visuals.json › ambience.params.sky.weather`): her oyun günü
  tohumdan (map_seed + gün) mevsime göre `chance` olasılıkla bir yağış penceresi (2–7 oyun saati, başı ve sonu
  yumuşar). Kışın kar, öteki mevsimlerde yağmur; yağmurun %45'i fırtına. `Weather.state(db, s)` her görünüme, sese ve
  makineye aynı havayı verir; oyun durumuna dokunmaz. SkyFx: yağarken ton `rain_tint`/`snow_tint` ile kararır,
  bulut gölgesi koyulaşır, kameranın önünde dünya uzayında düşen yağmur çizgileri (GPUParticles3D, dikey ilan
  tahtası) ya da kar taneleri (yuvarlak, türbülanslı); gece tonuyla boyanır. Şimşek: Sound fırtınada 7–22 gerçek sn
  arayla `Weather.strike()`, SkyFx `Weather.flash()` ile ekranı kısa iki çakışla aydınlatır, gök gürültüsü 0,3–1,6 sn
  sonra.
- **Kış:** kar örtüsü yukarı bakan yüzeyleri tamamen kaplar, yanlarda yer yer kar, her şey biraz ağarır (`sky.seasons.kis.snow`
  1,0). **Gece** biraz daha karanlık ve mavi (`sky.day`).
- **Sesler** (`audio.json › loops` yeni bölüm: rain, murmur; `sounds`: thunder, rooster, laugh; `AudioDef.LOOP_IDS`):
  yağmur döngüsü yağmurun şiddetiyle; köy görünümünde 09–18 arası uzaktan kalabalık mırıltısı (yağmurda söner),
  arada 25–60 sn'de bir kahkaha; gün doğarken (gün doğumu + 0,15 saat) köyde ve arazilerde horoz (iki kez); gece
  kuş ve sabah ortam sesleri 16 dB kısılır (harita rüzgârı değişmez). Anasayfada videonun sesi kapalı
  (`video.volume = 0`), yerine yağmur döngüsü ve 35–90 sn arayla gök gürültüsü (Görkem: "yıldırım sesi çok sık
  tekrar ediyor").
- **Arayüz sesleri yenilendi** (Görkem: "çoğu ses berbat"): sayfa açıldı/kapandı kitap, onay kilit, hata tahta vuruşu,
  inşaat başladı tahta çekiç (iki ses); hepsi CC0 (rubberduck). Kaynaklar `assets/audio/KAYNAKLAR.md`.
- **Harita sessiz, yağmurda kuşlar susar** (Görkem, 2026-12-16: "haritada garip bir korku müziği gibi ses var"; "yağmurda
  kuş sesleri gelmesin"): haritanın ortam sesi (rüzgâr kaydı `wind.ogg`) kaldırıldı (`audio.json › ambience.map.file`
  "" = sessiz; `AudioDef` boş dosyayı kabul eder, `Sound._switch_ambience` söndürür). Yağarken (yağmur ya da kar)
  araziler ve köydeki kuş/sabah sesi yağışın şiddetiyle −60 dB'e iner (`Sound.RAIN_BIRDS_DB`), yağış bitince geri gelir.

### Gün düzeni: gece, şafak, gündüz sesleri (Görkem, 2026-12-16: "gece kuşlar ötmesin; sesleri incele, mantığını kullan; her oyun hızında")

- Veri `audio.json › scape` (`AudioDef.scape`, `AudioDef.scape_window`), çalan `Sound._run_scape`. Her satır görünümleri,
  oyun saati penceresini ([sunrise | sunset | clock, saat]; mevsimle kayar, gece yarısını aşabilir), kenar sönmesini
  (`fade_hours`), yağışta susmayı (`dry`) ve kapalı mevsimleri (`seasons_off`) taşır; türü `ambience` (görünümün kuş
  sesi bu pencerede, dışında susar), `loop` (döngü) ya da `sound` (+ `interval` ara sıra, + `at` o saat geçerken).
- Düzen: kuşlar gün doğumundan 0,6 saat önce açılır, batımdan 0,4 saat sonra susar (gece kuş yok); gece cırcır
  böcekleri (kışın yok), akşam ve gece köyde uzaktan köpek, gece uzaktan kurt (haritada da); gün doğarken horoz (iki
  kez); 08:30–18:30 köyde kalabalık mırıltısı, 10–19 kahkaha; gündüz köyde ve arazilerde balta, köyde demir dövme (örs
  ve çekiç, yağmurda da: çatı altında), arazilerde koyun ve inek (kışın yok). Yağmur ve karda dry sesler susar.
- **Her hızda:** iş sesleri (balta, demir, kahkaha) gerçek saniye aralığıyla (her hızda aynı yoğunluk); seyrek sesler
  (kurt, köpek, koyun, inek) `every_hours` ile oyun saatine bağlı, gerçek saniye sınırı içinde. Ölçüldü (ilkbahar, bir
  oyun günü): ×1'de kurt 15 dk'da bir, köpek 10 dk'da bir, koyun 5 dk'da bir; ×25'te kurt ~4 dk, köpek ~2,5 dk; ×200'de
  kurt 40 sn, köpek 25 sn, koyun 15 sn'de bir. Pencereler oyun saatiyle aktığı için ×200'de bir gün 7,2 dk sürer.
- Önceki sabit kod (gece −16 dB, horoz, kalabalık, kahkaha) bu veriye taşındı. **Eşkıya yağması sessiz** (Görkem:
  "yağmalama sesi çok kötü"): yenilgi ezgisi ve hata sesi çalmaz (`Sound.skip_error_sound`).
- **Zafer ve yenilgi sesleri kaldırıldı** (Görkem, 2026-12-16: "Zafer ve yenilgi seslerini kaldır"): `victory`/`defeat`
  kimlikleri `audio.json`'dan, `AudioDef.SOUND_IDS`'ten, `assets/audio/sfx/`'ten (Kenney ezgileri) silindi; yağma, fetih,
  ilhak, savunma, kahraman/hükümdar ölümü ve + basmada yanma artık sessiz. Yenilgi bildirimleri `error` türünde olduğu
  için hata sesi de çalmasın diye `Sound.skip_error_sound` kurulur; + basmada başarı yine `fanfare`.
- **İnşaat bitme sesi şimdilik kapalı** (Görkem, 2026-12-16): `audio.json › build_done.files` boş (Sound "ses kapalı"
  sayar); geri açmak için `["res://assets/audio/sfx/anvil.ogg"]`.
- **Hata (2026-12-18, Görkem: "kil arazisi havada kaldı"):** `EventFx.build_done` yer konumunu o anki konumdan
  alıyordu; aynı varlık için düşüş (0,5 sn) sürerken ikinci bir bitiş gelince havadaki konumu yer sanıyor, arazi
  `SETTLE_DROP` (1,6 m) yukarıda kalıyordu. Artık yer konumu ilk çağrıda saklanır (`rest_position`, meta `fx_rest`),
  yeni çağrı süren canlandırmayı keser (`fx_tween`) ve beklerken gelen eskisini düşürür (`fx_token`). Test
  `test_event_fx.gd` (kareler testte beklenemediği için yalnızca yer konumu; kare kare deneme düzeltmeden önce 1,598 m,
  sonra 0,000 m).
