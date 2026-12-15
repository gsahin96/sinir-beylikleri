# Altın (ve sonra pazar)

> Bu konudaki kararlar burada; CLAUDE.md'deki dizin satırı bu dosyayı gösterir.

### 4.57 Altın (Görkem'in isteği ve sayıları, 2026-12-15)
- **Karar:** altın değerli, nadir bir kaynak; her yerde bulunmaz. Köy deposunda değil **oyuncunun hazinesinde**
  (`PlayerState.gold`, float; `GameStateData.gold`), sınırsız ve **yağmalanmaz** (Görkem "Hazine güvende" seçti). Yeni
  oyuncu `gold.json › start` (0) ile başlar. Kaynakların hepsi seçildi, sayılar önerilenler:
  - **Altın damarı:** kaynağı `Gold.ID` ("gold") olan vaha (`Gold.is_vein`; `MapSite.KIND_OASIS`, `resource "gold"`):
    savunanlar vaha tablosunun 3. seviyesi (6 domuz + 3–4 ayı), yeniden dolma, kahramanla ilhak (ilhak hakkı harcar)
    vaha kurallarının aynısı. Sayı `veins.count_by_size` 15 → 2, 25 → 4, 51 → 12; oyuncu köylerine ve doğma
    yerlerine en az 4 kare; tohumdan (`Gold.place_veins`: yeni dünyada `create_new` sonunda, nehirlerden sonra;
    v48 öncesi kayıtta okurken). Damarda altın birikir (60 başlar, saatte 3, en çok 200; yağmalanır); ilhaklı damar
    sahibinin hazinesine saatte 4 (× hız). Üretim bonusu vermez (`World.production_bonus` yalnızca kaynak kimlikleri).
  - **Ganimet:** obalarda (seviye × 5 başlar, × 0,5/sa, en çok × 25) ve rakip beyliklerde (× 10, × 1/sa, × 50) altın
    birikir (`Gold.start_stash`, `Gold.grow_site`; `World.update_site`, `Rivals._grow`). `Combat.take_loot` altını da
    aynı oranla alır (taşıma kapasitesinden yer tutar; yalnızca alındıysa ganimette `"gold"` anahtarı olur).
    Fethedilen beyliğin altını hazineye.
  - **Haraç:** tabi beylik saatte seviye × 0,3 altın (`Gold.income_per_hour`, oyuncunun köylerine bağlı olanlar).
  - **Macera kesesi:** sağ dönülen macerada %20 olasılıkla 10 + 4 × uzaklık altın (`Gold.roll_purse`, oyuncunun eşya
    üreteci `hero_item_rng`; macera sonuçları değişmez); ganimette `"gold"`, dönüşte hazineye.
  - **Akış:** ganimet ve iadeler `Economy.gain` üzerinden; `"gold"` anahtarı köy deposuna değil hazineye gider (tek
    özel durum). Saatlik gelir `Simulation._accumulate`'te her oyuncu için `Gold.accumulate`.
- **Harcama:** seçkin birlikler birim başına 5 altın (`units.json › gold`: Yeniçeri, Praetorianus, Varang Muhafızı,
  Hatamoto; `UnitDef.gold`; `Training.check_train` → `FAIL_GOLD`, `max_affordable` altını da sayar, `start` öder;
  eğitim iptal edilemediği için iade yok), hükümdar 300 altın (`rulers.json › gold_cost`; `Rulers.check` → `FAIL_GOLD`,
  `start` öder ve `RulerJob.cost["gold"]`'a yazar, iptalde `Economy.gain` hazineye iade eder).
- **Veri** `data/gold.json` → `GoldDef` (`db.gold`). **Kayıt v48:** oyuncuda `gold`; seferlerde ve yerlerde `"gold"`
  anahtarı (`SaveCodec._known_amounts` kabul eder); v47'den göçte hazine 0, damarlar okumada yerleşir.
- **Arayüz:** üst çubukta ZP düğmesinin solunda hazine (sikke simgesi `assets/icons/gold.svg`, `visuals.json ›
  icons.gold`; ipucunda saatlik gelir dökümü ve nereden bulunduğu). Haritada damar `MapTileModel._gold_vein` (koyu
  kayalık, tepelerinde altın kristalleri, önde altın yığını ve külçeler, maden ağzı; ilhaklıysa bayrak; `map_view`
  `info.gold_vein`), adı "Altın Damarı"; seçim panelinde "saatte N altın" (`UiText.oasis_gain_text`), son bilgide ve
  raporların ganimetinde altın çipi (`CostChips` maliyette `"gold"` varsa altın çipi; `available["gold"]` yetmezse
  kırmızı). Eğitim satırında ve Saray'ın hükümdar kartlarında altın bedeli; Genel Bakış'ta birlik tablosunda altın
  sütunu. Macera bildiriminde "+N altın kesesi". Nasıl Oynanır'da "ALTIN" bölümü (sayılar veriden).
- Testler `tests/test_gold.gd` (9); eski testlerde yer sayıları damarlarla (`db.gold.vein_count`), hükümdar ve seçkin
  birlik testlerinde `s.gold`. Pencerede ekran görüntüleriyle denetlendi (harita, Saray paneli).

### 4.58 Çarşı (Görkem'in isteği ve kararları, 2026-12-15; Albion Online'daki pazar gibi)
- **Kararlar:** kahraman eşyaları (+ artısıyla) ve Yükseltme Parşömenleri altınla alınıp satılır (kaynak takası
  Pazar binasında kalır); tek oyunculuda **gezgin tüccarlar** (çevrimiçinde de); satıştan **%5 vergi** (oyundan çıkar),
  ilan ücretsiz ve süresiz, satıcı istediği an geri çeker; şart **bir köyde Pazar 1**.
- **Veri** `data/bazaar.json` → `BazaarDef` (`db.bazaar`): `requires`, `tax`, `max_listings` 10, `min_price`/`max_price`,
  `values` (malın değeri: derece başına 8 / 20 / 60 / 180 altın × 1,35^artı; parşömen 12; **bu değerler Claude'un
  önerisi, Görkem onaylamadı: dengeye göre değişebilir**), `merchants` (her 6 oyun saatinde 2–4 mal, fiyat değer ×
  1,3, 48 oyun saati kalır, çarşıda en çok 12 tüccar ilanı; mal %30 parşömen, değilse derece 40/35/20/5, artı
  55/20/12/7/4/2 (+0..+5) ağırlığıyla, yuva eşya bulmadaki ağırlıkla; oyuncunun ilanı değer × 1,2'den ucuzsa tüccar
  2–12 oyun saati içinde alır).
- **Kod** `core/Bazaar` (saf): ilanlar dünyada `s.bazaar_listings` ({id, seller (0 = tüccar), good (eşya kimliği ya da
  `GOOD_SCROLL`), price, listed, expires (tüccar), buy_at (tüccarın alımı)}), `s.bazaar_next`, `s.bazaar_rng`
  (yeni oyunda tüccarlar hemen gelir). `is_open`, `value`, `merchant_price`, `merchant_limit`, `income`,
  `list_good` (çantadan çıkar; index < 0 parşömen), `cancel` (çantaya döner; çanta doluysa `FAIL_BAG_FULL`), `buy`
  (alanın altını gider, mal çantasına (birleşme denetlenir), satıcıya vergi düşülmüş bedel ve defterine kayıt
  `PlayerState.bazaar_log`, son 20), `next_event_time` / `tick` (tüccar gelişi, gidişi, alımı; istemcide `s.remote`
  hiç olay yok). Simülasyon olayı `Simulation.EVENT_BAZAAR` (satışta "player" satıcı; tüccar olaylarında yok),
  bu olaylar valiyi/önbellekleri silmez. Komutlar `bazaar_list {index, price}`, `bazaar_cancel {listing_id}`,
  `bazaar_buy {listing_id}`; `GameState.request_bazaar_*`; sinyal `bazaar_changed` (çevrimiçinde görüntüde `bazaar`
  veya defter değişince; defterdeki yeni satışlar bildirilir).
- **Kayıt v49:** dünyada `bazaar {listings, next, rng}`, oyuncuda `bazaar_log`; okumada geçersiz mal/satıcı atılır,
  kimlik sayacı ilanları da sayar; v48'den göçte tüccarlar hemen gelir. Testlerde `new_state()` tüccarları kapalı
  kurar (`bazaar_next` 0).
- **Arayüz** `BazaarPage` (`scripts/ui/bazaar_page.gd`, `PAGE_ID "bazaar"`, `main.gd › PAGE_TABS`, `hud.tscn`):
  solda satılık mallar (türe göre süzme, fiyata göre sıralı; satır: eşya kutusu, renkli ad, etki, satıcı ya da
  "Gezgin tüccar · X sonra gider", fiyat, "Satın al" (neden yapılamadığı ipucunda) / kendi ilanında "Geri çek"); sağda
  çanta ve parşömen, seçilen malın değeri ve tüccarın en çok vereceği, fiyat kutusu (değerle dolar), "Satışa koy ·
  satılınca +N altın", ilan sayısı, satış defteri. Açılış: Pazar binasının panelinde "Çarşı'yı aç" (Pazar yoksa
  kapalı), Kahraman sekmesinde çantanın yanında "Çarşı". Bildirimler: satış ("Çarşıda X satıldı: +N altın", sikke
  sesi), tüccar gelişi (Çarşı açıksa), alım. Testler `tests/test_bazaar.gd` (7). Pencerede ekran görüntüsüyle
  denetlendi.
