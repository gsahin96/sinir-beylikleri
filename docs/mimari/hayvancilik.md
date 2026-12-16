# Hayvancılık

> Bu konudaki kararlar burada; CLAUDE.md'deki dizin satırı bu dosyayı gösterir. Tasarım ve gerekçe:
> `docs/TASARIM_HAYVANCILIK.md`.

### 4.60 Hayvancılık: Ağıl, sürü, mevsimli doğum, kış yemi, atlıya at (Görkem'in isteği ve sayıları, 2026-12-16; uygulandı)
- **Kararlar:** çekirdek kapsam (mera, yayla göçü, sürü baskınları ikinci aşamada); atlı birlik at ister; koyun ve sığır
  Çarşı'da satılır + üretim bonusu + kuşatma makineleri öküz ister; üst çubukta tek "Sürü" simgesi. Sayılar tasarım
  belgesindeki öneriler, Görkem "sayılar uygun" dedi.
- **Veri** `data/livestock.json` → `LivestockDef` (`db.livestock`): hayvanlar (koyun, sığır, at) {name, color,
  description, births_per_hour, capacity (barınağın seviyesine göre; 0. eleman barınak yokken: köy otlağı), winter_feed,
  sell_gold_per_batch, start, bonus?}, `season_births` (ilkbahar ×2, yaz ×1, sonbahar ×0,7, kış ×0,3),
  `season_feed` (yalnızca kış ×1), `starvation_per_animal` 20, `starve_order` koyun → sığır → at, `sell_batch` 10,
  `sell_requires` {pazar: 1}, `loot_share` 0,15. Barınak bina etkisiyle: `herd: [hayvanlar]` (Ağıl koyun+sığır, Ahır
  at; `BuildingDef`, `GameDb._check_herd`: her hayvanın tek barınağı, tablo uzunluğu = binanın en yüksek seviyesi + 1).
  Birliklerde `units.json › animals` (`UnitDef.animals`): atlılar (Akıncı, Eques, Hirdman, Kiba Musha) 1 at, koçbaşılar
  2, mancınıklar 4 sığır. `GameDb` mevsimleri ve hayvancılığı birliklerden önce okur.
- **Bina** `agil` "Ağıl" (Roma Ovile, Viking Fjós, Japon Bokujō; `civilizations.json › building_names`): 120/150/60/80,
  240 sn, Konak 2, en fazla 10, etkisi yalnızca `herd`. Arsa `[-23.0, 15.5]`: **surun dışında**, sol köşede, yolu yok
  (ilk deneme `[-16.5, 12.8]` şehir surunun burcuyla çakışıyordu). Görevler q213–q217 (Ağıl 1/3/5/8/10; ödüller
  Depo'nunkiler gibi 150/300/500/1.000/2.400; `quest_order.gd --write` ile dizildi; toplam 212 görev). Valinin
  Ekonomi odağı Ağıl'ı da kurar.
- **Kurallar** `core/Livestock` (saf, bağlam köyü):
  - Sürü köyündür: `VillageState.herd` (hayvan → float); `VillageState.create` başlangıç sürüsüyle (10 koyun, 4 sığır).
  - Doğum `Economy.accumulate` içinde (`village_rates`'e `"herd": Livestock.rates` eklendi): tablo × mevsim × hız,
    kapasiteye kadar; kapasitenin üstündeki sürü (ganimet, yıkılan bina) ölmez, büyümez. Mevsim değişimi olay değildir
    (üretimdeki mevsim bonusu gibi oran önbelleği bir sonraki olayda yenilenir).
  - Kış yemi `Economy.upkeep_per_hour`'a eklenir (`Livestock.feed_per_hour`, hız dahil). Koyun indirimi nüfus
    tüketimine (`upkeep_reduction`), sığır bonusu `Economy.production_bonus`'a (`SOURCE_HERD` döküm satırı).
  - Açlık: `Economy.accumulate`'te sayaç önce hayvanları öldürür (`Livestock.starve`), sonra birlikler eskisi gibi;
    `Simulation.EVENT_HERD_STARVED` {animals, village, player} (bildirim "Açlık! … öldü").
  - Eğitim: `Training.check_train` → `FAIL_ANIMALS`, `max_affordable` hayvanları sayar, `start` öder (eğitim iptal
    edilmediği için iade yok). Köy emri (`AutoTrain.count`) hayvanla sınırlı, `_next_time_for` hayvan doğumunu bekler
    (`Livestock.seconds_until`).
  - Yağma: `Raids.defend` kazanılan saldırıda `Livestock.steal` (her türden %15, aşağı yuvarlanır) sonucunu `stolen`'a
    hayvan anahtarlarıyla ekler: oyuncu saldırısı (Pvp), turlu savaş (Battles), ortak saldırı (JointAttacks) ve eşkıya
    baskını aynı yoldan. Ganimet eve dönünce `Economy.gain` hayvan anahtarlarını sürüye koyar (kapasiteye kadar).
    Obaların, vahaların, beyliklerin sürüsü yok.
  - Satış: komut `sell_animals {animal, batches}` → `Livestock.sell` (bağlam köyünün sürüsünden, oyuncunun bir köyünde
    Pazar 1; altın hazineye, vergi yok). `GameState.request_sell_animals`.
- **Kayıt v54:** köyde `"herd"`; eskilerde başlangıç sürüsü (`SaveCodec._decode_herd`); ganimet ve iadelerde hayvan
  anahtarları `_known_amounts`'ta kabul. Çevrimiçi görüntüde başkalarının sürüsü yok (`ViewBuilder.public_player`).
- **Arayüz:** üst çubukta altının solunda "Sürü" düğmesi (toplam; ipucu `UiText.herd_tooltip`; tıklayınca Ağıl); Ağıl
  ve Ahır panelinde "Sürü" (adet / kapasite, doğum ya da "dolu", mevsim çarpanı) ve "Kurallar", "Çarşı'da sat"
  düğmesi; bina etkilerinde "Koyun: en çok 160, saatte 3 doğar"; eğitim satırında ve `CostChips`'te hayvan çipleri
  (yetmezse kırmızı; neden `UiText.training_failure`); Çarşı'da "SÜRÜ SAT" bölümü (parti sayısı, "+N altın");
  raporlarda sürülen hayvanlar ganimet çiplerinde (taşıma toplamına girmez); tahıl ipucunda ve sağ panelde kış yemi ve
  koyun indirimi; Nasıl Oynanır'da "HAYVANCILIK" (`help_page._livestock_text`, sayılar veriden). Simgeler
  `assets/icons/koyun|sigir|at|herd.svg` (Claude'un SVG'si, `visuals.json › icons`).
- **Görsel:** geçici low-poly `agil_model` (`OttomanModel`; 1 çitli ağıl, saman, koyunlar; 2 ahşap barınak, yalak,
  inek; 3 taş ağıl-ahır, iki inek), her medeniyette aynı (`visuals.json › agil`, 0/4/8; 2026-12-16'dan beri Roma,
  Viking ve Japon'da kendi modelleri, Ağıl, Tabakhane ve Aşhane surun dışındaki dış yolun kenarında: `gorseller.md` §4.63). Gemini istemleri
  `docs/GEMINI_PROMPTLARI.md` §21. Dış manzaranın ağaçları ve tarlaları surun dışındaki arsalardan kaçar
  (`village_view._build_scenery`).
- **Testler** `tests/test_livestock.gd` (13); `TestCase.new_state()` sürüyü sıfırlar (eski testlerin tahıl ve yağma
  sayıları değişmesin), sürü açlığa ve tüketime giren eski testler kendi köylerinin sürüsünü sıfırlar. Ayrı APPDATA'yla
  köy (üç aşama), Ağıl ve Ahır paneli ve Çarşı ekran görüntüsüyle denetlendi. Çevrimiçi ağ denemeleri hayvancılıktan
  sonra çalıştırılmadı; tempo ölçümü (`tempo_sim`) ordu kurmadığı için at kısıtını ölçmez.
- **Görkem onayladı (2026-12-16):** Ağıl'ın surun dışındaki arsası, Ağıl görevlerinin ödülleri (150 / 300 / 500 / 1.000 /
  2.400) ve valinin Ekonomi odağının Ağıl'ı kurması.

### 4.61 Hayvancılık 2. sürüm: süt, kesim, öküzle tarla, Tabakhane, Aşhane (Görkem'in isteği ve sayıları, 2026-12-16 gece; uygulandı)
- **İstek:** koyun tahıl yesin ve süt versin (süt altına satılır), deriden zırh/miğfer/kalkan, etten kahramanın canını
  iyileştiren yemek, öküz koçbaşı/mancınık ve tarla için, at aynı, kışın üretim düşsün. Seçimler: kesimle deri ve et,
  tarla yükseltmesi öküz harcar, yeni bina Tabakhane, yeni bina Aşhane (çantada yemek). Sayılar
  `docs/TASARIM_HAYVANCILIK.md` §0 (Görkem "sayılar uygun"). §4.60'ın koyun indirimi ve sığır tahıl bonusu veriden
  kalktı (kod `bonus` alanını hâlâ okur). "Sığır"ın adı **Öküz** (kimlik `sigir`).
- **Veri** `livestock.json`: hayvanda `upkeep` (yıl boyu tahıl; koyun 0,2) ve `products` (koyun `sut` 0,1/sa);
  `season_products` (ilkbahar 1,2 / yaz 1 / sonbahar 0,8 / kış 0,4), `products` (süt satılır 10 = 1 altın; deri, et),
  `product_capacity` (Ağıl'a göre 50 … 1.200), `slaughter` (koyun → 1 deri + 2 et, Ağıl 1), `field_oxen` (Tarla, hedef
  seviye 1–4: 1, 5–7: 2, 8–10: 3 öküz), `crafting` (deri 4/10/25/60, her kaynaktan 100/300/800/2.000, altın 0/5/20/60,
  1/3/8/20 oyun saati), `foods` (Çorba 1: 2 et + 40 tahıl, 30 dk, +20; Kebap 5: 5 et + 100, 1 sa, +50; Ziyafet 10:
  10 et + 250, 2 sa, +100). Bina etkileri `crafting` {tier_levels [1,4,7,10], time_reduction_per_level 0,03} ve
  `cooking` {time_reduction_per_level 0,04} (`BuildingDef`; `GameDb._check_herd` tek Tabakhane/Aşhane, derece sayısı,
  yemek seviyesi; yuvalar hero.json'dan sonra).
- **Binalar** `tabakhane` (Roma Coriaria, Viking Sútarahús, Japon Kawaya): 300/220/180/120, 450 sn, Konak 5 + Ağıl 3;
  `ashane` (Culina, Eldhús, Daidokoro): 150/180/100/120, 300 sn, Konak 3 + Ağıl 1; ikisi de en fazla 10, surun dışında
  Ağıl'ın yanında (`[-17.0, 18.6]`, `[-25.0, 9.0]`), geçici low-poly `tabakhane_model` (gerili deriler, tabaklama
  küpleri) ve `ashane_model` (ocak, kazan, tüten baca). Görevler q218–q227 (1/3/5/8/10, Ağıl'ınkiler gibi), q228 "İlk
  deri eşyan" (300), q229 "İlk yemek" (200); sayaçlar `Quests.COUNTER_CRAFTED/COOKED`; toplam 224 görev. Tarla öküz
  istediğinden rehber tahmininde Nüfus 1600 69 → 76 gün, artık en sondaki görev o.
- **Kurallar:** `Livestock` (ürünler `VillageState.products`; doğumla birlikte `Economy.accumulate`'te; kesim; süt
  satışı `sell` hayvan ya da ürün; `field_oxen(_at)`; `seconds_until_animals`); `Construction.check_field_upgrade` →
  `FAIL_ANIMALS`, başlarken öküz ödenir ve `job.cost`'a yazılır (iptalde sürüye döner); `Governor` öküzü bekler,
  `AutoBuild._pick_field` öküzü yetmeyen tarlayı sona bırakır. `core/Workshop` + `WorkshopJob`: köy başına bir zanaat ve
  bir aşçılık işi (`VillageState.craft_job/cook_job`), başlarken çantada yer şart, bitince çanta doluysa `done` olarak
  bekler (`collect`), iptal tam iade; yemekler `PlayerState.hero_foods` (çantada tür başına bir yer; `HeroItems.bag_used`),
  `eat` kahraman canlıyken her yerde. `Simulation.EVENT_WORKSHOP`. Komutlar `slaughter`, `craft_item`, `cook_food`,
  `cancel_workshop`, `collect_workshop`, `eat_food`; `sell_animals` süt de satar.
- **Kayıt v55:** köyde `products` ve `workshop {craft, cook}`, kahramanda `foods`; eskilerde boş.
- **Arayüz:** Ağıl panelinde "ÜRÜNLER VE KESİM" (`SlaughterBox`), Tabakhane / Aşhane panelinde "ZANAAT" / "MUTFAK"
  (`WorkshopBox`: süren iş, İptal / Çantaya al, derece ya da yemek başına bedel çipleri ve düğme), Tarla panelinde öküz
  çipi, `CostChips` deri/et/süt çipleri, Kahraman çantasında yemek yığını (`ItemTile.show_food`) ve "Ye", Çarşı'da süt
  satırı, Sürü ipucunda ürünler, tahıl ipucunda "hayvanlar", Nasıl Oynanır güncel. Simgeler `sut`, `deri`, `et`,
  `food_corba|kebap|ziyafet` (Claude'un SVG'si). Ayrı APPDATA'yla köy, Ağıl/Tabakhane/Aşhane panelleri, kahraman
  çantası ve Çarşı ekran görüntüsüyle denetlendi; elle oynanmadı.
- **Testler** `test_livestock.gd` (18), `test_workshop.gd` (6); tarla yükselten eski testler `TestCase.with_oxen(s)`.

