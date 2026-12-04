# Teknik tasarım: birden çok köy + fetih (oyun planı adım 1)

Durum: **onaylandı** (Onur, 2026-09-30). Kararlar §7'de. Sayılar öneridir, uygulanırken Onur'a sunulur.
Denge sayıları öneridir, `data/`'ya taşınır.

## 1. Bugünkü durum (neden büyük iş)

- `GameStateData` tek köy varsayar: kaynaklar, alanlar, binalar, kuyruklar, birlikler, vali, açlık doğrudan
  durumda (~300 kullanım: çekirdek + arayüz + testler).
- Harita köyü (0,0) sayar: yol süresi `World.distance(x, y)` köyden, seferler köye döner, baskınlar ve rakip
  orduları "köye" gelir, harita karesi "0,0" = köy.

## 2. Yapı: köy durumu + oyuncu durumu

Yeni sınıf **`VillageState`** (`scripts/core/village_state.gd`); `GameStateData.villages: Array[VillageState]`,
her köyün kalıcı kimliği (`id`) ve harita konumu (`x, y`).

**Uygulamada seçilen yol (adım 1, 2026-09-30): "bağlam köyü".** Köyü her fonksiyona parametre olarak
geçirmek ~500 kullanımın ve 245 testin elle değiştirilmesi demekti (yüksek hata riski). Bunun yerine
`GameStateData.village` bağlam köyüdür; `s.resources`, `s.troops`, `s.building_levels` … bağlam köyüne yönlenen
özelliklerdir (çekirdek ve arayüz kodu değişmedi). **Bağlamı yalnızca `Simulation` (her köyün olayını o köyün
bağlamında işler, sonunda çağıranınkini geri koyar) ve komut katmanı (`GameState`, etkin köy) değiştirir**
(`s.use_village(v)` öncekini döndürür). Birden çok köyü ilgilendiren kurallar `s.villages` üzerinde açıkça döner
(ör. `Rivals.player_power`). Çok oyunculu sunucuda her istek köyünü söyleyip bağlamı kurar.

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

`Simulation.advance` her köyün olaylarını (inşaat bitişi, eğitim, vali, açlık) tek zaman çizgisinde ve
eski öncelik sırasıyla işler; biriktirme her köy için ayrı yapılır; köy olaylarında `village` (kimlik) alanı var.
Küresel olaylar (seferler, baskınlar, araştırma, kahraman, maceralar, rakipler) adım 2'ye kadar başkent
bağlamında; seferler, kahraman, ilhaklı vahalar ve haraç başkente bağlı (`s.in_capital()`).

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

## 7. Kararlar (Onur, 2026-09-30)

1. Yeni köy: **Göçer birimi** (§4).
2. Fethedilen köy: **binalar korunur, Konak ve Sur 1 seviye düşer.**
3. **Başkent fethedilemez.**
4. Köyler arası kaynak aktarımı (kervan): **sonra** (bu işte yok).
5. Silahhane donanımı: **oyuncuya ait** (varsayılan; Onur itiraz etmedi).

## 8. Uygulama adımları (her biri çalışır halde, ayrı commit)

1. ✅ **Çekirdek ayrımı** (2026-09-30): `VillageState`, bağlam köyü, `Simulation` tüm köyler,
   kayıt **v12** (mevcut durum → tek köy, başkent (0,0); uyarısız göç Onur'un kaydında denenir). Arayüz tek
   köyle aynı çalışır. Testler köy parametresine taşınır. (En büyük adım.)
2. ✅ **Konumlu seferler** (2026-09-30): çıkış köyü, iki kare arası yol süresi, dönüş, tüketim; Takviye; baskın ve rakip
   ordularının hedef köyü; vaha/tabi bağlantısı köye.
3. ✅ **Yeni köy + arayüz** (2026-09-30): Göçer, köy kurma, köy hakkı; köy seçici, etkin köy, haritada kendi köyler.
4. ✅ **Fetih** (2026-12-04, kayıt v15): Subaşı, rakipte sadakat, rakip → köy şablonu (Konak ve Sur 1 düşer), köy hakkı
   fetihte de geçerli, Subaşı'lı zaferde tabi etme yok, fetheden Subaşı'lar harcanır. Oyuncu köylerinde sadakat çok
   oyunculu adıma kaldı. Ayrıntı CLAUDE.md §4.22.
(Kervan bu işte yok; sonra değerlendirilecek.)
