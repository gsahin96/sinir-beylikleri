# Temalı binalar, Medrese, Cami ve şehir görünümü, Saray ve hükümdarlar, kuşatma

> CLAUDE.md'den taşındı (2026-12-13; bağlamı küçültmek için). Metin aynen; bölüm numaraları korunur.
> Bu konudaki kararlar burada güncellenir; CLAUDE.md'deki dizin satırı gerekirse düzeltilir.

### 4.16 Temalı binalar (yol haritası 6, tamamlandı)
- Plan (Onur onayladı): Adım 1 üretim binaları ✅ → Adım 2 Hamam ✅ → Adım 3 Ahır ✅ → Adım 4 Silahhane ✅ (4a çekirdek, 4b arayüz).
- **Üretim binaları** (Değirmen, Hızarhane, Kiremithane, Dökümhane): etki `production_bonus: {resource, per_level}`; `Economy.production_bonus` vaha bonusu ile **toplar** (çarpmaz): üretim = tablo × hız × (1 + vaha + bina).
- **Arazi gereksinimi:** binada isteğe bağlı `requires_fields: {arazi_türü: seviye}` = o türden **en az bir** alan bu seviyede. `Construction.unmet_field_requirements`, `highest_field_level`. `GameDb` artık arazileri binalardan önce okur; tür köyde yoksa veya seviye alan üst sınırını aşarsa hata.
- Kayıt değişmedi: `SaveCodec` yeni binaları seviye 0 ile doldurur.
- **Hamam:** (Görkem 2026-12-06: kural aynı kalsın, yalnızca görünürlük: Hamam panelinde "Nasıl çalışır" ve "Şimdiye kadar N asker iyileşti" (sayaç `counters.healed`, `Quests.COUNTER_HEALED`), bildirim eki "· Hamam: N asker iyileşti".) etki `heal_per_level` (0,03). `Combat.heal_ratio` = Σ değer × seviye (en fazla 1), `Combat.healed` = kayıp × oran, en yakın tam sayı (kayıplar gibi). Yalnızca oyuncunun kazandığı savaşta: yağma zaferinde iyileşenler sağ kalanlarla döner ama **ganimet taşımaz** (ganimet sağ kalanlardan hesaplanır); baskın püskürtülünce köyde kalır. Rapora `healed` alanı eklendi (raporun `lost`/`defender_losses` alanı savaşta düşenlerdir); Raporlar sayfasında "İyileşen" sütunu, bildirimde "· N asker iyileşti". Kayıt sürümü değişmedi (eski raporlarda alan yok, `.get` ile okunur).
- **Ahır:** Kışla 5 ister; Akıncı `requires: {ahir: 1}` → Ahır'da eğitilir. Etkiler: `training_time_factor` 0,9 ve yeni `cavalry_upkeep_reduction` 0,03 (`Economy.unit_upkeep`: atlı tüketimi × (1 − Σ değer × seviye), en az 0; ordu tüketimi artık `float`, arayüzde `UiText.decimal`).
- **Eğitim, binaya özel (Onur'un kararı):** `Training.time_factor(db, s, unit_id)` yalnızca birliğin eğitildiği binanın çarpanını kullanır (Kışla Akıncıyı hızlandırmaz). Her eğitim binasının **kendi paralel sırası** var: siparişler yine tek dizide (`s.training_queue`), bir binanın sırası o binadaki siparişlerin dizideki sırası. `queue_for`, `is_active`, `next_batch`; `next_delivery_time(db, s)` ve `deliver_next(db, s)` en erken etkin siparişi işler. Kayıt biçimi değişmedi. Sağ panelde her siparişte bina adı; her binanın etkin siparişinde ilerleme çubuğu.
- **Silahhane (Onur'un kararları):** birlik başına tek donanım seviyesi (saldırı + iki savunma birlikte), %2/seviye, en fazla 10; seviye ≤ Silahhane seviyesi; aynı anda tek araştırma (inşaat/eğitimle paralel), iptalde tam iade; her savaşta geçerli (yağmada saldırı, baskında savunma; Gözcü dahil). Kurallar binanın `unit_upgrades` etkisinde (`per_level, max_level, cost_multiplier 3, cost_growth 1,3, time_multiplier 2, time_growth 1,3`; en fazla bir binada). Maliyet = birlik maliyeti × 3 × 1,3^seviye (5'e yuvarlanır), süre = eğitim süresi × 2 × 1,3^seviye ÷ hız (Konak çarpanı yok).
- Kod: `core/Research` + `ResearchJob`; `GameStateData.unit_levels` (tüm oyuncu birimleri) ve `research` (tek iş veya null). `Combat.fight(..., attacker_factors, defender_factors)` birim başına güç çarpanı alır; `Expeditions.arrive` ve `Raids.resolve` `Research.factors` verir (NPC'ler 1). Olay `Simulation.EVENT_RESEARCH_FINISHED`; komutlar `GameState.request_research(unit_id)`, `request_cancel_research()`; sinyal `research_changed`. Kayıt **v5** (`unit_levels`, `research`); v4'ten göçte seviyeler 0, geçersiz araştırmanın bedeli iade edilir.
- Arayüz: araştırma binası (`unit_upgrades`) seçilince seçim panelinde "BİRLİK GÜÇLENDİR": her oyuncu birliği için `ResearchRow` (donanım seviyesi ve bonus, maliyet, süre, "Seviye N'e güçlendir", kapalıysa nedeni; araştırılan birlikte "Araştırılıyor", başka biri araştırılırken satır kısalır). Sağ panelde "ARAŞTIRMA" (bina inşa edildiyse): `QueueCard` artık genel zamanlı iş kartı (`show_job` inşaat, `show_research` araştırma, `set_texts`). Ordu sayfasında `UnitCard` saldırı/savunmayı donanımlı gösterir (yeşil) + "Donanım" satırı.

### 4.33 Medrese ve araştırma ağacı (Görkem'in isteği, 2026-12-07; uygulandı; tasarım `docs/TASARIM_MEDRESE.md`)
- **Kararlar (Görkem):** strateji oyunlarındaki geliştirme ağaçlarından esinli ama görsel, ad ve sayılar özgün; yeni bina Medrese; düğümler kaynak + süreyle; dallar Ekonomi / Askerî / Lojistik; Silahhane donanımı ayrı kalır (birliğe özel), ağacın yüzdeleri ona **eklenir**; sıfırlama yok. Sayılar ve 19 düğüm onaylandı.
- Veri `data/research_tree.json` → `ResearchTreeDef` + `TreeNodeDef` (`GameDb.research_tree`): `cost_growth` 1,3, `time_growth` 1,25, `tiers` (bedel her kaynaktan 300 / 700 / 1.500; süre 1.200 / 2.400 / 4.800 sn), `branches`, `nodes` (`name, description, branch, tier, max_level, requires {düğüm: seviye}, effects [{type, resource?, per_level}]`). Etki türleri `ResearchTreeDef.EFFECT_TYPES` (production, construction_time, storage, caravan_capacity, caravan_speed, attack, defense, training_time, upkeep, carry, cavalry_attack, infantry_defense, march_speed, hide, village_defense, revive_time, hero_regen); azaltanlar `REDUCING_TYPES` (toplamı %100'e ulaşamaz). Gereksinim daha düşük kademeden olmalı (döngü olamaz). Medrese'nin etkisi `research_tree: {tier_levels [1,4,7], time_reduction_per_level 0.04}` (en fazla bir binada; kademe sayısı tutmalı).
- Kod `core/ResearchTree` (saf, bağlam oyuncusu) + `TreeJob`: ağaç **oyuncuya ait** (`PlayerState.tree_levels` yalnızca araştırılmışlar, `tree_job`; `GameStateData` vekilleri). Medrese seviyesi = oyuncunun köylerindeki en yüksek (`building_level`). `is_tier_open`, `unmet`, `is_unlocked`, `cost/cost_at` (kademe bedeli × 1,3^seviye, 5'e yuvarlanır; en pahalısı 15.905 ≤ 16.000), `time` (kademe süresi × 1,25^seviye × (1 − 0,04 × Medrese) ÷ hız), `check` (`FAIL_INVALID/BUSY/MAX_LEVEL/TIER/REQUIREMENTS/CAPACITY/RESOURCES`), `start` (bedel bağlam köyünden), `cancel` (tam iade), `complete`; tek iş, Silahhane'yle paralel. Olay `Simulation.EVENT_TREE_FINISHED` (oyuncu olayı). Komutlar `research_tree {node_id}`, `cancel_tree_research`. Kayıt **v30** (oyuncuda `tree {levels, job}`; okumada bilinmeyen düğüm atılır, seviye sınırlanır, geçersiz işin bedeli iade edilir).
- Etkiler `ResearchTree.bonus(db, s, type, resource)` (Σ per_level × seviye), `factor` (1 + toplam), `reduction` (1 − toplam), `unit_factors` (Vector2 saldırı/savunma; atlıya Akın, piyadeye Kale muhafızı) ile kendi yerlerinde: `Economy.production_bonus` (vaha + bina + kahramanla toplanır), `Economy.capacity` (× , yuvarlanır), `Economy.unit_upkeep` (yalnızca oyuncu birimleri; kahraman hariç), `Construction.build_time_factor` (araziler ve binalar), `Training.unit_time`, `Research.battle_factor/factors(..., attacking)` (= donanım + ağaç − 1; saldırıda Hücum/Akın, savunmada Siper/Kale muhafızı; destek birlikleri sahibinin ağacıyla), `Combat.carry_capacity(db, troops, factor)` + `Combat.carry_factor` (yağma, oyuncu baskını `attacker["carry"]`; raporda `carry_factor`, Raporlar sayfası kapasiteyi onunla yazar), `Expeditions.travel_time` (gidiş = dönüş), `Raids.hidden_per_resource`, `Raids.village_defense` (bonusa eklenir; köyün sahibi), `Hero.revive_time`, `Hero.regenerate`, `Caravans.capacity(db, s, v)`, `Caravans.travel_time` (Yol bilgisi + Ulak). Beylik/NPC birlikleri etkilenmez.
- Bina: `buildings.json › medrese` (260/240/180/120, 450 sn, Konak 4 + Kışla 1), arsa `[0, -11]` + Konak'tan yol, model `medrese_model` (`BuildingModel`: 1 kubbeli dershane + avlu duvarı + havuz, 2 iki kubbeli dershane + kurşun damlı revak + şadırvan, 3 büyük kubbe + kubbeli revak + minare + çeşme), visuals 0/4/8. Görevler q177 Medrese 600, q178 İlk araştırma 600 (yeni koşul `tree_total`: tüm düğüm seviyelerinin toplamı; zincir anahtarı `tree_total`; rehber "Göster" Medrese'yi seçer), q179 Medrese 3 750, q180 Medrese 5 1.000, q181 Medrese 8 2.050, q182 Medrese 10 4.600 (toplam 182 görev). Genel Bakış'ta Altyapı grubunda; bina etkisi metni "Araştırma ağacı: n / 3 kademe açık", "Araştırma süresi −%N".
- Arayüz: **Araştırma ağacı sayfası** `scripts/ui/tree_page.gd` (`TreePage`, `PAGE_ID "tree"`, `Main.PAGE_TABS`, `hud.tscn › TreePage`, 1100 px): üç dal sütunu, kademe çipleri ("Kademe 3 · Medrese 7 gerekir" turuncu), düğüm kartları `TreeNodeCard` (`scripts/ui/widgets/tree_node_card.gd`: ad, seviye/kilitli/araştırılıyor, çubuk, kısa etki; kilitliyse opak gri), bağ çizgileri `TreePage.LinkedColumns._draw` (kartların arkasında; kaynağın altından kartlar arasındaki şeride, şeritte hedef satırın üstüne, karşılandıysa yeşil). Altta ayrıntı: açıklama, şimdi / sonraki / en yüksek etki (`UiText.tree_effect_lines`, `UiText.percent`), gereksinimler (✓/✗), bedel (bu köyden), süre, "Araştır → seviye N" veya neden (`UiText.tree_failure`), süren araştırma ilerlemesi + İptal. Açılış: Medrese seçilince seçim panelinde "ARAŞTIRMA AĞACI" özeti + "Araştırma ağacını aç"; sağ panel ARAŞTIRMA'da Medrese kartı (`QueueCard.show_tree`; tıklayınca ağaç). EventBus `tree_changed`; bildirimler (başladı, "Medrese: X seviye N oldu", iptal); çevrimiçi görüntüde `tree` değişince sinyal. Nasıl Oynanır'da "MEDRESE VE ARAŞTIRMA AĞACI". Testler `tests/test_research_tree.gd`.

### 4.38 Şehir görünümü ve Cami (Görkem'in isteği, 2026-12-11; uygulandı)
- **Şehir görünümü** (örnek Gemini'nin şehir çizimi `art/gemini/sehir_osm.jpg`; Görkem "köyü şehre benzet" dedi):
  `TownStreets` (`scripts/world/town_streets.gd`, sahne `scenes/views/town_streets.tscn`; görsel varlık `village_town`,
  `GameDb.VIEW_ENTITY_IDS`; medeniyete özgü `roma:village_town`): sur elipsinin içinde sıkıştırılmış toprak zemin
  (`assets/shaders/packed_earth.gdshader`: iki renk + çimen lekeleri), `village_layout.json › roads` Arnavut kaldırımı
  (`assets/shaders/cobble.gdshader`: dünya konumundan Voronoi taşları, harç, kenar koyuluğu; Roma'da iri bazalt) ve
  kenar taşı, yollar Chaikin köşe kesmesiyle kıvrılır (`TownStreets.smooth`, `smooth_iterations`; yollara kıvrım
  noktaları eklendi), Konak'ın çevresinde taş meydan (`plaza`), sur içinde servi ve ağaçlar (ikinci bir `Scenery`;
  yeni `cypress_share` / `Scenery._cypress`; arsalardan, öndeki (+x, +z) tarafta `plot_front_margin` kadar daha uzak:
  2B çizimin önünü örtmesin). `village_view._build_town` kurar (ayar yoksa veya `enabled: false` ise eski düz
  yollar). Sayılar ve renkler `visuals.json › village_town.params`. Önizleme: tüm binaları en yüksek aşamada
  arsalarına koyup oyunun kamerasıyla çizen geçici SceneTree betiği (oyun kaydına dokunmaz). **Mahalle evleri**
  (2026-12-11; Gemini `art/gemini/ev_osm_1/2`, üçer ev, `python tools/bina_resimleri.py --hd osm_ev1 osm_ev2` →
  `assets/buildings/osmanli_hd/ev{1,2}_{1..3}.png`): `village_town.params.houses` (`TownStreets._house_spots`:
  tohumlu ızgarada arsalardan, sokaklardan, meydandan, surdan — önündeki sura `wall_front_margin` — uzak boş yerler,
  merkezden dışa sıralı; `_build_houses`: `SpriteBuildingModel` gibi kameraya dönük levha; ağaçlar ev yerlerinden
  kaçar). Görünen sayı nüfusla (`TownStreets.house_count`: base + nüfus / population_per_house, en fazla max);
  `village_view._refresh_houses` bina/arazi seviyesi değişince günceller. Roma'da ev yok (`roma:village_town`'da
  `houses` yok).
- **Cami** (Roma'da **Templum**; kimlik `cami`): iki medeniyette aynı kurallar, ad ve görünüş medeniyete göre
  (`civilizations.json › roma.building_names`, görev metinleri için `text_replacements`). Sayılar (Görkem onayladı):
  300/320/220/180, 500 sn, Konak 5, en fazla 10. **Güçlendirmeler (Görkem'in seçimi, 2026-12-11; hepsi seviye
  başına, sayılar seviye 10'da):** **Silahhane gibi araştırılır (Görkem'in kararları, 2026-12-11):** `core/Blessings`
  + `BlessingJob`: seviyeler köy başına (`VillageState.blessing_levels`, kayıtta köyde `blessings: {levels, job}`,
  **kayıt v41**; v40'tan göçte hepsi ibadethanenin o anki seviyesinde başlar), seviye ≤ köyün ibadethane seviyesi (en
  fazla 10), köyde aynı anda tek araştırma (`blessing_job`), iptalde tam iade; bedel = ibadethanenin taban bedeli ×
  `blessings.cost_multiplier` 2 × `cost_growth` 1,3^seviye, süre = 500 sn × 2 × 1,3^seviye ÷ hız (`buildings.json ›
  cami.effects.blessings`). Etki girdisinin isteğe bağlı `blessing` kimliği birden çok etkiyi tek güçlendirmede toplar
  (Osmanlı Sadakat = toparlanma + düşüş, Roma Tanrıların lütfu = diriltme + iyileşme); adlar `UiText.BLESSING_NAMES`.
  Olay `Simulation.EVENT_BLESSING_FINISHED` (köy olayı), komutlar `research_blessing {blessing}`, `cancel_blessing`,
  EventBus `blessings_changed`. Arayüz: ibadethane seçilince `BlessingBox` (seviye, şu anki ve sonraki etki, bedel,
  süre, düğme/neden, süren araştırma + İptal), sağ panel ARAŞTIRMA'da köyün güçlendirme kartı. Fetihte süren araştırma
  iadesiz silinir. Testler `tests/test_blessings.gd` (`TestCase.bless` yardımcısı). Bina etkisi
  `civ_effects: {medeniyet: [{type, per_level, blessing?}]}` (`BuildingDef`,
  türler ve kurallar `core/CivEffects`: `in_village(db, civ, v, tür)` köyün sahibinin medeniyetine göre Σ değer ×
  seviye, `village` bağlam köyü, `best` oyuncunun en iyi köyü, azaltanlar %100'e ulaşamaz; medeniyetler `GameDb`
  doğrular). Osmanlı Cami: Gazâ ruhu `attack` +%10 (bu köyden çıkan seferlerde; `Research.battle_factor` saldırıda,
  bağlam köyü = çıkış köyü; Genel Bakış ipucunda ayrı satır), İmaret `population_upkeep` −%20 (nüfusun tahıl tüketimi,
  `Economy.upkeep_per_hour`), Asker toplama `infantry_training_time` −%20 (atlı/göçer/fetih birimi olmayanlar,
  `Training.unit_time`), Sadakat `loyalty_regen` +%100 ve `loyalty_drop` −%30 (`Pvp.loyalty_at`, `Pvp._reduce_loyalty`;
  yalnızca çevrimiçi). Roma Templum: Kutsal koruma `village_defense` +%10 (`Raids.village_defense` bonusuna, saldırılan
  köy), Şifa `heal` +%10 (`Combat.heal_ratio`, savaşın çözüldüğü köy), Tanrıların lütfu `hero_revive` −%30 (diriltme
  süresi ve bedeli) ve `hero_regen` +%30 (oyuncunun en yüksek seviyeli Templum'u; `Hero.civ_revive_factor`,
  `civ_regen_factor`), Pax Romana `production` +%5 tüm kaynaklar (`Economy.production_bonus`). Arayüz metinleri
  `UiText.civ_effect_text` (`building_effects` görüntü medeniyetine göre: `GameDb.display_civ`). Testler
  `tests/test_civ_effects.gd`. Arsa `[-17, -6]` (köyün arka sol köşesi, Depo'dan
  yol). Geçici 3B modeller `cami_model` (`OttomanModel`: mescit + ahşap minare → tek kubbeli cami, üç kubbeli revak,
  minare, şadırvan → yarım kubbeli büyük cami, revaklı avlu, iki minare) ve `templum_model` (`RomanModel`: sunaklı
  tapınakçık → önü dört sütunlu tapınak → dört yanı sütunlu tapınak, heykeller); Gemini çizimi gelince 2B olur
  (GEMINI_PROMPTLARI §11). Görevler q183–q187 (kurulum 600, 3: 750, 5: 1.000, 8: 2.600, 10: 5.900; rehber sırasına
  dizildi; toplam 187 görev). Kayıt sürümü değişmedi (yeni bina okumada 0). Veri parmak izi değişti: çevrimiçi
  oyunda sunucu ve herkes yeni sürüme geçmeli.

### 4.39 Saray, seçkin askerler ve hükümdarlar (Görkem'in isteği ve seçimleri, 2026-12-11; uygulandı)
- **Saray** (kimlik `saray`; Osmanlı'da Topkapı Sarayı, Roma'da Palatium — `civilizations.json › roma.building_names`):
  400/400/380/300, 900 sn, Konak 10, en fazla 10. **Yalnızca başkentte** (yeni bina alanı `capital_only`;
  `Construction.FAIL_CAPITAL_ONLY`, vali sırası ve otomatik geliştirme de bilir). Etkisi `ruler: {unlock_level: 5}`
  (en fazla bir binada). Arsa `[17, -6]` (köyün sağ arka köşesi, Ambar'dan yol). Geçici 3B modeller `saray_model`
  (`OttomanModel`: Bâbüsselâm kapısı → Divan + Adalet Kulesi → mutfak bacaları, revaklar) ve `palatium_model`. Görevler
  q188–q192 (900 / 1.200 / 1.500 / 3.800 / 8.550; toplam 192).
- **Seçkin birlikler** (yeni rol `yeniceri`): **Yeniçeri** (Osmanlı; 70/60/45, hız 6, taşıma 40, tahıl 2,
  400/300/450/150, 3.000 sn) ve **Praetorianus** (Roma; 55/80/60, hız 5, 380/380/420/150); gereksinim Saray 1 +
  Silahhane 5, Sarayda eğitilir (ilk gereksinim binası), donanım uygulanır. Görseller geçici (Kılıç Ustası /
  Legionarius portre ve çizimi; simgeler `unit_yeniceri.svg` börk, `unit_praetorianus.svg` mor scutum).
- **Hükümdarlar** (`data/rulers.json` → `RulersDef`; `GameDb.rulers`): Osmanlı Osman Gazi (üretim +%8, Göçer eğitimi
  −%25), Fatih (fetih biriminin düşürdüğü sadakat +%30, surlu hedefe saldırı +%15), Yavuz (saldırı +%12, ordu hızı
  +%15), Kanuni (savunma +%12, tahıl tüketimi −%10); Roma Caesar (= Yavuz), Augustus (üretim +%8, inşaat −%10),
  Traianus (= Fatih), Marcus Aurelius (savunma +%12, iyileşme +%10). Bedel her kaynaktan 4.000, 24 oyun saati.
  **Pasif:** başkentte oturur, savaşa girmez, ölmez. **Hepsine sahip olunur (Görkem'in kararı, 2026-12-11):** birer
  birer yetiştirilir (aynı anda tek eğitim, iptalde tam iade), her yetiştirilen kalır ve etkileri toplanır
  (`PlayerState.rulers` listesi, kayıtta `ruler: {owned, job}`, **kayıt v41**; v40'taki `id` okumada listeye girer).
  Önceden tek hükümdar vardı, yenisi eskisinin yerini alırdı. Kod `core/Rulers` (saf; `check/start/cancel/complete/next_time`,
  `bonus`/`reduction` bağlam oyuncusunun hükümdarı; bedel ve iade başkentten) + `RulerJob`. Oyuncuda `ruler`,
  `ruler_job` (kayıtta `ruler: {id, job}`; **kayıt v39**; okumada başka medeniyetin/bilinmeyen hükümdarı atılır).
  Olay `Simulation.EVENT_RULER` (oyuncu olayı). Etkiler: `Economy.production_bonus`, `Economy.upkeep_per_hour`,
  `Training.unit_time` (göçer), `Rivals.reduce_loyalty` ve `Pvp._reduce_loyalty`, `Expeditions.arrive` (rakibe) ve
  `Pvp.arrive` (oyuncu köyüne) saldıran çarpanı, `Research.battle_factor` (saldırı), `Expeditions.travel_time`,
  `Raids.village_defense`, `Construction.build_time_factor`, `Combat.heal_ratio`. Komutlar `train_ruler {ruler_id}`,
  `cancel_ruler`; `GameState.request_train_ruler/cancel_ruler`, EventBus `ruler_changed`, "Yeni hükümdar" bildirimi.
  Arayüz: başkentte Saray seçilince `RulerBox` (`scripts/ui/widgets/ruler_box.gd`: şu anki hükümdar, süren eğitim +
  İptal, her hükümdar için açıklama, etkiler (`UiText.ruler_effects_text`), bedel, "Yetiştir"/neden
  (`UiText.ruler_failure`); her hükümdarın Gemini portresiyle — `visuals.json › portraits` "hukumdar_<kimlik>",
  `Portraits.ruler_id`, `VisualsDef.RULER_PORTRAIT_PREFIX`; `tools/portre_resimleri.py` `portre_hukumdar_*`'ı da işler);
  sağ panelde "HÜKÜMDAR" bölümü (portreli) (Görkem'in isteği; başkentte Saray, hükümdar veya eğitim
  varsa: ad, etkiler alt alta, süren eğitim `QueueCard.show_ruler` geri sayım + İptal); Nasıl Oynanır'da "SARAY VE
  HÜKÜMDAR". Testler `tests/test_rulers.gd`. Gemini §12 geldi
  (2026-12-11): Osmanlı Sarayı ve Cami köyde 2B (`sprite_building_model`), Palatium ve Templum 3B model + arayüz resmi
  (`assets/buildings/roma/{saray,cami}_*.png`; kesimlerde komşu aşamadan taşan parçalar elle silindi), Yeniçeri ve
  Praetorianus portre ve tam boy çizimleri kendi resimleri.
- **Hükümdarlar orduyla yürür (Görkem'in isteği ve seçimleri, 2026-12-13; uygulandı; "pasif, savaşa girmez, ölmez"
  kuralının yerini aldı):** başkentten çıkan, en az bir savaşçı askeri olan yağma seferine katılır (gönderme
  penceresinde "… katılsın (hükümdar)"; keşfe, takviyeye, desteğe, yalnızca gözcülerle ya da yalnızca kahramanla
  gitmez; `Expeditions.FAIL_RULER_ARMY`, seferde veya düşmüşse `FAIL_RULER_UNAVAILABLE`). Seferde `Expedition.rulers`
  (kayıtta isteğe bağlı `"rulers"`, **kayıt v43**; okumada sahip olunmayan ya da iki seferde görünen atılır,
  `SaveCodec._fix_ruler_moves`), dönüşte orduyla döner (`send_back`/`turn_back` taşır). **Savaş etkileri yalnızca
  katıldığı orduda** (`RulersDef.ARMY_TYPES`: saldırı, ordu hızı, surlu hedef, fetih sadakati, iyileşme): `Rulers.bonus`
  bunları bağlamdaki ordudan alır (`GameStateData.army_rulers` / `army_player`, kayda yazılmaz; `Rulers.begin_army` /
  `end_army`: `Expeditions.arrive`, `travel_time(…, rulers)`, `Raids._intercept`); bağlam oyuncusu ordunun sahibi
  değilse (savunan tarafın hesabı, `use_player`) 0, sızmaz. Üretim, tahıl tüketimi, inşaat, Göçer süresi ve köy
  savunması sağ olduğu sürece her yerde (sahip olunanlardan). **Ölüm:** kendi gücü yok; savaştan sonra ordusunun hiçbir
  askeri sağ kalmazsa (kahraman sayılmaz) düşer: sahip olunanlardan çıkar (`Rulers.fall`, `Rulers.after_battle`; rakip
  beylik, oba, vaha, oyuncu köyü ve yolda eşkıya ordusu), raporda `"rulers": {joined, fallen}` ("HÜKÜMDAR" satırı,
  `UiText.rulers_report_line`), bildirim. Sarayda **ilk yetiştirmeyle aynı bedel ve süreyle** yeniden yetiştirilir.
  **Süre ve bedel:** 8 oyun saati / her kaynaktan 10.000 (24 saat / 4.000'den; `rulers.json`). Komut `send`'e isteğe
  bağlı `"rulers"` listesi (`Commands.execute`; eski araçlar göndermez). Arayüz: Saray kutusunda "· seferde", sağ panelde
  "(seferde)", etki metinleri "Katıldığı ordunun …" (`UiText.ruler_effect_text`, `ruler_army_effects_text`), Genel
  Bakış'ta "Hükümdar orduya katılırsa" (`Rulers.owned_bonus`). Valinin yağmaları ve yapay zekâ oyuncular hükümdar
  götürmez. Testler `test_rulers.gd` (5 yeni) ve `test_pvp.gd › test_ruler_falls_attacking_a_player_village`.

### 4.51 Kuşatma Atölyesi, koçbaşı ve mancınık (Görkem'in isteği ve kararları, 2026-12-14; uygulandı)
- **İstek:** "yeni bina ve binaya koçbaşı ve mancınık ekle." Görkem önerilen seçeneklerin hepsini seçti (adlar,
  koçbaşı savaştan önce, mancınık hedefi oyuncu seçer, rakipte sur geçici yıkılır, sayılar, Gemini istemi + geçici model);
  sonra çıkan iki veri sorununda da önerileri: Atölye demiri 460 → 410 (9→10 depoya sığsın), kuşatma birimlerinin
  donanım bedeli çarpanı 3 yerine 1,5 (`unit_upgrades.siege_cost_multiplier`), görev ödülleri 750 / 950 / 1.300 /
  3.400 / 7.500.
- **Bina** `atolye` "Kuşatma Atölyesi" (özel adlar `civilizations.json › building_names`: Osmanlı Tophane, Roma
  Ballistarium, Viking Vígsmiðja, Japon Kōjō-sho): 400/320/410/180, 600 sn, Konak 5 + Silahhane 3, en fazla 10, etkisi
  yalnızca `training_time_factor` 0,9 (Ahır kalıbı; birlikler `requires`'ının ilk binası olduğu için orada eğitilir).
  Arsa `[-18.4, -2.7]` (2026-12-12'de kaldırılan Elçilik'in boş kalan yeri; Hamam'ın arkası, askerî mahalle; halkadan
  kısa sokak `[[-12.3, -1.8], [-18.4, -2.7]]`, Dökümhane'ninkinin aynası). Görevler q208–q212 (kurulum, 3, 5, 8, 10;
  `quest_order.gd --write` ile dizildi; toplam 207 görev).
- **Birlikler** (dört medeniyette aynı sayılar, yalnızca ad; yeni roller `kocbasi`, `mancinik`; `units.json › siege`):
  **Koçbaşı** (Roma Aries, Viking Hrútr, Japon Hajōtsui; `siege: "wall"`): 50 / 25 / 60, hız 4, taşıma 0, tahıl 3,
  800/400/350/90, 3.600 sn, Atölye 1. **Mancınık** (Roma Onager, Viking Valslöngva, Japon Tōsekiki; `siege:
  "building"`): 60 / 50 / 15, hız 3, taşıma 0, tahıl 5, 750/1.000/600/90, 7.200 sn, Atölye 5. Piyade sayılır;
  Silahhane donanımı savaş gücüne uygulanır (yıkım sayısına değil). `UnitDef.siege` (`SIEGE_WALL`, `SIEGE_BUILDING`);
  `GameDb` rol denetimi kuşatma türünü de karşılaştırır; kuşatma birimi keşif/göçer/fetih/atlı olamaz.
- **Kurallar** `core/Siege` (saf; sayılar `balance.json › siege`: `units_base` 2, `units_per_level` 1, `keep_levels`
  {konak: 1}, `rival_repair_hours` 6): L → L−1 için 2 + L birim, birimler seviye seviye harcanır, artan bir sonraki
  seviyeye yetmezse boşa gider (`levels_destroyed`; Sur 10'u sıfırlamak 75 koçbaşı).
  - **Koçbaşı:** savaş başlamadan gönderilen koçbaşıların hepsi Suru döver (`wall_strike`), savaş düşmüş Surla yapılır,
    saldırı kaybedilse de yıkım kalır. Oyuncu köyünde kasabanın Surunu sağlayan köyün Suru (`Towns.wall_village`; raporda
    o köyün adı). `Raids.defend`'in başında: oyuncu köyüne saldırı (`Pvp.arrive`) ve ortak saldırı (`JointAttacks`)
    ikisi de buradan geçer; eşkıya ve rakip saldırılarında kuşatma birimi yok.
  - **Rakip beylik:** suru seviyesinden gelir; koçbaşı geçici yıkar (`rival_wall_strike`): `MapSite.wall_damage`
    (yıkık seviye) + `wall_damage_time`; her `rival_repair_hours` oyun saatinde (÷ hız) bir seviye onarılır
    (`rival_damage_at`, `rival_wall_level`; yeni yıkımda onarım o andan sayılır). `Rivals.defense(db, site,
    wall_level)`; `Expeditions` savaşı ve güç dökümü (`RIVAL_WALL` satırının `level`'ı) yıkık surla. Seçim panelinde
    "koçbaşıyla yıkık: seviye n / N, onarılıyor". Mancınık rakipte etkisiz; obada ve vahada kuşatmanın etkisi yok.
  - **Mancınık:** yalnızca kazanılan saldırıda, sağ kalanlarla (`building_strike`, `Raids.defend` içinde savaştan
    sonra): hedef `Expedition.siege_target` (gönderme penceresinde "Mancınık hedefi": Rastgele ya da bir bina; komut
    `send`'e isteğe bağlı `"siege_target"`, yalnızca mancınıklı yağmada tutulur); seçilmediyse ya da köyde kurulu
    değilse rastgele kurulu bir bina (`Rivals._roll`, dünyanın `rival_rng`'si). Sur hedef olamaz (`targetable`:
    `defense` etkili binalar hariç), `keep_levels` altına inilmez (Merkez Konak 1). Ortak saldırıda hedef rastgele.
  - Yıkılan binada süren inşaat yeni seviyeden sürer (`Siege.set_level`: işin `to_level`'ı yeni seviye + 1; ödenen bedel
    değişmez). Donanım, güçlendirme, araştırma seviyeleri ve eğitim sırası dokunulmaz.
  - Vali yağmaları (`AutoRaid.available`) ve YZ oyuncular (`Bots._attack_pool`) kuşatma birimi götürmez; köy emri
    (sürekli üretim) kuşatma birimi üretebilir.
- **Raporlar:** savaş raporunda `"siege": {"wall": {id, before, after, units, rival, village?, village_name?},
  "building": {id, before, after, units, target, random}}`; saldıranın raporuna savunanınkinden kopyalanır (ortak
  saldırıda her grubun raporuna). Rapor ekranında `UiText.siege_lines`: saldırıda "Koçbaşı · Sur 5 → 3 (13 Koçbaşı)",
  "Mancınık · Hamam vuruldu 4 → 3 (6 Mancınık)", rastgeleyse "· Saray kurulu değildi, rastgele", yetmediyse "… için N
  gerekir"; savunmada "Koçbaşı yıktı: Sur 5 → 3", "Mancınık vurdu: Hamam 4 → 3" (birim adları gönderilenlerin
  medeniyetinden). Güç dökümü (`BattlePower`) düşmüş Surun kalemlerini gösterir.
- **Kayıt v45** (`SaveCodec`): seferde isteğe bağlı `"siege_target"`, rakipte `"wall_damage": {levels, time}`; eskilerde
  yok (hedef rastgele, sur sağlam). v44 ile uyumsuz değil ama veri parmak izi değişti: çevrimiçide herkes yeni sürüme.
- **Görsel:** geçici low-poly `atolye_model` (`OttomanModel`; 1 açık sundurma, kütükler, yarım koçbaşı; 2 taş atölye,
  bacalı, çatılı koçbaşı, yedek tekerlek; 3 iki atölyeli avlu, mancınık, koçbaşı), her medeniyette aynı (`visuals.json ›
  atolye`, 0/4/8). Gemini istemleri `docs/GEMINI_PROMPTLARI.md` §20 (Osmanlı, Roma, Viking üç aşama tek resim; Japon üç
  ayrı resim insan ölçeğinde; isteğe bağlı makine portre ve tam boyları). Simge, portre ve tam boy çizim Claude'un SVG'si
  (`assets/icons/unit_kocbasi|mancinik.svg`, `assets/portraits/…`, `assets/figures/…`; `importer="keep"`; dört
  medeniyetin birimleri aynı dosyayı kullanır).
- Arayüz: Atölye seçilince "BİRLİK EĞİT"te iki satır (Ahır gibi), Nasıl Oynanır'da "KUŞATMA" (`help_page._siege_text`,
  sayılar veriden), `dist/OKUBENI.txt` ipuçlarında. Testler `tests/test_siege.gd` (19). Ayrı APPDATA'yla köy, gönderme
  penceresi ve rapor ekranı çizilip kontrol edildi; oyunda elle denenmedi.
- **Önizleme (Görkem, 2026-12-18):** gönderme penceresinde koçbaşı seçilince bilgi satırında "Koçbaşı: savaştan önce Sur
  5 → 3" (rakip beylikte sur bilinir; yetmezse kaç koçbaşı gerektiği; oyuncu köyünde yalnızca kural;
  `SendTroops._ram_preview`). Kural değişmedi: koçbaşı zaten savaştan önce vuruyordu.

- **2026-12-21:** İbadethane yalnızca başkentte ve güçlendirmeleri her köye işler (`koyler_fetih.md` sonu).

- **Mancınık beylikte (Görkem, 2026-12-21: "mancınık beylikte işe yaramadı"; seçimi "seviyesini düşürsün"):** kazanılan
  saldırıdan sonra sağ kalan mancınıklar beyliğin seviyesini oyuncu binalarındaki kuralla düşürür (L → L−1 için 2 + L),
  en az 1 (`Siege.rival_level_strike`, raporda `siege.building` kimliği `Siege.RIVAL_LEVEL`, "Beyliğin seviyesi 5 → 3");
  taban askerler yeni seviyeye iner, en üst seviyede durmuş büyüme yeniden başlar; fethedilen beylikte uygulanmaz.
  Gönderme penceresinde beylik hedefinde "Mancınık hedefi: Beyliğin seviyesi" ve önizleme ("kazanırsan 7 → 5" ya da
  kaç mancınık gerektiği). Koçbaşı değişmedi: oyuncu köyünde Sur kalıcı yıkılır (sahibi yeniden kurar), beylikte suru
  6 oyun saatinde bir seviye onarılır (Görkem "böyle kalsın"). Test `test_siege.gd › test_catapults_lower_rival_level`.
