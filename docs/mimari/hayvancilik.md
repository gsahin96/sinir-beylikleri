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
  inek; 3 taş ağıl-ahır, iki inek), her medeniyette aynı (`visuals.json › agil`, 0/4/8). Gemini istemleri
  `docs/GEMINI_PROMPTLARI.md` §21. Dış manzaranın ağaçları ve tarlaları surun dışındaki arsalardan kaçar
  (`village_view._build_scenery`).
- **Testler** `tests/test_livestock.gd` (13); `TestCase.new_state()` sürüyü sıfırlar (eski testlerin tahıl ve yağma
  sayıları değişmesin), sürü açlığa ve tüketime giren eski testler kendi köylerinin sürüsünü sıfırlar. Ayrı APPDATA'yla
  köy (üç aşama), Ağıl ve Ahır paneli ve Çarşı ekran görüntüsüyle denetlendi. Çevrimiçi ağ denemeleri hayvancılıktan
  sonra çalıştırılmadı; tempo ölçümü (`tempo_sim`) ordu kurmadığı için at kısıtını ölçmez.
- **Görkem onayladı (2026-12-16):** Ağıl'ın surun dışındaki arsası, Ağıl görevlerinin ödülleri (150 / 300 / 500 / 1.000 /
  2.400) ve valinin Ekonomi odağının Ağıl'ı kurması.
