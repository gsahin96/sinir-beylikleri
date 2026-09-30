# Teknik tasarım: birden çok köy + fetih (oyun planı adım 1)

Durum: **öneri** (2026-09-30). Onur'un onayı bekleniyor; işaretli kararlar (❓) ona sorulur.
Denge sayıları öneridir, `data/`'ya taşınır.

## 1. Bugünkü durum (neden büyük iş)

- `GameStateData` tek köy varsayar: kaynaklar, alanlar, binalar, kuyruklar, birlikler, vali, açlık doğrudan
  durumda (~300 kullanım: çekirdek + arayüz + testler).
- Harita köyü (0,0) sayar: yol süresi `World.distance(x, y)` köyden, seferler köye döner, baskınlar ve rakip
  orduları "köye" gelir, harita karesi "0,0" = köy.

## 2. Yapı: köy durumu + oyuncu durumu

Yeni sınıf **`VillageState`** (`scripts/core/village_state.gd`); `GameStateData.villages: Array[VillageState]`,
her köyün kalıcı kimliği (`id`) ve harita konumu (`x, y`). Arayüzde **etkin köy** (`GameState.active_village`)
vardır; çekirdek hiçbir zaman "etkin köy"e bakmaz, köyü açıkça parametre alır.

| Köye ait (`VillageState`) | Oyuncuya / dünyaya ait (`GameStateData`) |
|---|---|
| ad, konum (x, y), başkent mi | hız, zaman, tohum, kimlik sayacı |
| kaynaklar, açlık sayacı | kahraman (bir tane; bulunduğu köy `hero_village`) |
| alan seviyeleri, bina seviyeleri | birlik donanım seviyeleri (Silahhane araştırması; ❓ bkz. §7) |
| inşaat kuyruğu (1 arazi + 1 köy) | maceralar, raporlar, görevler, işaretler |
| köydeki birlikler, eğitim siparişleri | harita yerleri (obalar, vahalar, rakipler) |
| vali atandı mı + sıra | baskın ve rakip saldırısı zamanlayıcıları |
| sadakat (fetih için), ZP birikimi (adım 2) | yoldaki seferler (her biri çıkış köyünü bilir) |
| ilhak ettiği vahalar, tabi ettiği beylikler | sıralama/unvan bilgileri (adım 3–4) |

Çekirdek imzaları: köye ait kurallar `(db, s, v)` alır — ör. `Economy.production_per_hour(db, s, v)`,
`Construction.start_building(db, s, v, id, now)`, `Training.train(db, s, v, unit, n, now)`.
`Simulation.advance` her köyün olaylarını (inşaat bitişi, eğitim, vali, açlık) tek zaman çizgisinde işler;
biriktirme her köy için ayrı yapılır.

## 3. Harita ve seferler

- Köylerin konumu var; oyuncunun ilk köyü (0,0), yenileri boş karelerde. Harita karesinde oyuncu köyü
  `site_kind "home"` (başkent) / `"village"`.
- **Sefer = çıkış köyü + hedef.** `Expedition.from_village` (köy kimliği); yol süresi iki kare arası
  mesafeden; dönüş çıkış köyüne; seferdeki birliklerin tüketimi çıkış köyünden düşer.
- **Yeni sefer türü: Takviye** — birlikleri başka bir kendi köyüne kalıcı taşır (savunma, fetih hazırlığı).
  Kahraman da takviyeyle köy değiştirir.
- Eşkıya baskınları: tek zamanlayıcı; her baskın oyuncunun **rastgele bir köyüne** (nüfusla ağırlıklı).
  Rakip orduları: **en yakın** köye yürür.
- Vaha ilhakı ve tabi etme: **zaferi kazanan (seferin çıktığı) köye** bağlanır; hak o köyün Konak'ından,
  bonus/haraç o köye.

## 4. Yeni köy kurma

- ❓ **Yöntem (öneri): "Göçer" birimi.** Konak 10 olan köyde eğitilir (pahalı, yavaş); boş bir kareye
  (göl, yer, macera yok) gönderilen Göçer oraya **yeni köy** kurar (seviye 0 araziler, Konak 1, başlangıç
  kaynağı küçük). Travian'daki yerleşimci gibi.
- ❓ **Köy hakkı:** adım 3'te unvanlara bağlanacak. O zamana kadar geçici kural: toplam köy sayısı ≤
  1 + taban(tüm köylerin Konak seviyeleri toplamı / 10).

## 5. Fetih

- **Fetih birimi "Subaşı"** (Konak 10 köyde eğitilir; yavaş, pahalı, zayıf). Yağma zaferinde hayatta kalan
  her Subaşı hedefin **sadakatini** 20–30 düşürür (rastgele). Sadakat 0'a inerse köy saldırana geçer:
  içindeki birlikler ölmüş, bina/arazi seviyeleri korunur (❓ Travian gibi birkaç seviye düşebilir),
  **içinde biriken ZP ile birlikte** (adım 2).
- Sadakat 100'e kadar kendiliğinden toparlanır (öneri: oyun saatinde +1, Konak seviyesiyle hızlanır).
- **Rakip beyliği fethetmek:** rakibin "hafif model" durumundan bir köy şablonuyla gerçek köy kurulur
  (ör. seviye S rakip → araziler ve Konak/Sur/Depo S civarı). Tabi etme ikinci yol olarak kalır.
- ❓ **Başkent fethedilebilir mi?** Öneri: **hayır** (oyuncu oyundan düşmesin; ZP bölge merkezlerinde
  birikir, başkent bölge merkezi olmaz). Çok oyunculuda da geçerli.
- Rakip beylikler (yapay zekâ) oyuncunun köyünü fethetmez (hafif model); çok oyunculuda oyuncular birbirini
  fethedebilir.

## 6. Arayüz

- Üst çubukta **köy seçici** (ad + koordinat + küçük durum; tıklayınca liste). Kısayol: PageUp/PageDown.
- Araziler / Köy görünümü, seçim paneli, sağ panel **etkin köyü** gösterir. Harita: kendi köylerin mavi;
  kendi köyüne tıklayınca "Bu köye geç".
- Sefer gönderme etkin köyden; Takviye için hedef kendi köyün.
- Kısa "Köylerim" özeti (her köyün kaynak doluluğu, kuyrukları, saldırı uyarısı) sağ panelde.

## 7. Açık kararlar (❓)

1. Yeni köy: Göçer birimi mi (öneri), başka bir yol mu (ör. Konak'tan "Köy kur" komutu, bedel + süre)?
2. Fethedilen köyün binaları korunsun mu (öneri: korunur, Konak ve Sur 1 seviye düşer)?
3. Başkent fethedilemesin mi (öneri: evet)?
4. Kaynak aktarımı (Pazar'dan kendi köylerine kervan) bu adımda mı, sonra mı (öneri: bu adımın sonunda)?
5. Silahhane donanımı oyuncuya mı (öneri: oyuncuya — her köyde ayrı araştırma zahmetli), köye mi?

## 8. Uygulama adımları (her biri çalışır halde, ayrı commit)

1. **Çekirdek ayrımı:** `VillageState`, çekirdek fonksiyonları köy parametresiyle, `Simulation` tüm köyler,
   kayıt **v12** (mevcut durum → tek köy, başkent (0,0); uyarısız göç Onur'un kaydında denenir). Arayüz tek
   köyle aynı çalışır. Testler köy parametresine taşınır. (En büyük adım.)
2. **Konumlu seferler:** çıkış köyü, iki kare arası yol süresi, dönüş, tüketim; Takviye; baskın ve rakip
   ordularının hedef köyü; vaha/tabi bağlantısı köye.
3. **Yeni köy + arayüz:** Göçer, köy kurma, köy hakkı; köy seçici, etkin köy, haritada kendi köyler.
4. **Fetih:** Subaşı, sadakat, köy devri, rakip → köy şablonu.
5. (Onaylanırsa) **Kervan:** kendi köyler arası kaynak aktarımı.
