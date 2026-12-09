# Medeniyetler: Osmanlı ve Roma (tasarım, 2026-12-08)

Görkem'in isteği: yeni oyun kurulumunda medeniyet seçimi. Şimdilik Osmanlı (mevcut) ve **Klasik Roma**.

## Kararlar (Görkem, 2026-12-08)

1. **İlk adım: görünüş ve adlar.** Kurallar ve sayılar her medeniyette aynı. Medeniyete özgü olanlar bina adları,
   bina modelleri, birlik adları, portreler ve tam boy çizimler. Farklı birlik değerleri ve medeniyet bonusları
   sonraki adım (sayılar o zaman birlikte belirlenir).
2. **Klasik Roma** (lejyonerler, forum, sütunlu tapınaklar; kırmızı-altın).
3. **Portreler ve tam boy çizimler Gemini'den PNG.** Stil tutsun diye Osmanlı portre ve çizimleri de aynı
   promptlarla yeniden yaptırılır. Küçük simgeleri (64 px) Claude SVG olarak yazar. Bina görselleri yalnızca
   **referans**: oyundaki binalar yine kodla kurulan low-poly 3B modellerdir (§4.19 kalıbı).
4. **Rakipler karışık:** haritadaki yapay zekâ rakiplerinin bir kısmı beylik, bir kısmı Roma şehri.
5. **Çevrimiçide** her oyuncu kendi medeniyetini seçer (katılırken); kurucu yalnızca kendininkini seçer.
6. **Çizim tarzı: düz vektör** (Görkem'in örneklerinden, 2026-12-08): koyu konturlu, düz renkli, tek gölge tonlu,
   sade yüzlü, gerçekçi oranlı "kostüm figürü" çizimi. Gerçekçi boya ve 3B render seçilmedi (küçük boyutta
   okunmaz, 50 resimde tutarlılık zor, low-poly dünyayla zıtlaşır). İnternetteki örnekler yalnızca tarz tarifi
   için kullanıldı; Gemini'ye yüklenmez, oyuna girmez. Ateşli silah yok (dönem).

Promptlar: `docs/GEMINI_PROMPTLARI.md`.

## Roma binaları (öneri; adlar Görkem'in onayını bekliyor)

Binanın işi, kimliği (`konak`, `depo` …) ve sayıları aynı; yalnızca görünen ad ve model değişir.

| Kimlik | Osmanlı | Roma | Aşama 1 → 2 → 3 |
|---|---|---|---|
| konak | Merkez Konak | Forum | küçük villa → bazilikalı forum → tapınaklı, sütunlu forum |
| depo | Depo | Horreum | ahşap sundurma → taş ambar → kemerli iki katlı ambar |
| ambar | Tahıl Ambarı | Granarium | ayaklar üstünde ahşap ambar → payandalı taş ambar → havalandırmalı büyük ambar |
| kisla | Kışla | Castra | çadırlı kamp → ahşap kazıklı kamp → taş surlu kale |
| sur | Sur | Murus | toprak sırt + kazık çit → kare kuleli taş sur → yuvarlak kuleli yüksek sur, kemerli kapı |
| pazar | Pazar | Macellum | tezgâhlar → sütunlu avlu → ortası kubbeli çarşı |
| siginak | Sığınak | Cryptoporticus | kapaklı mahzen → taş girişli mahzen → kemerli yeraltı galerisi |
| degirmen | Değirmen | Pistrinum | eşekle dönen değirmen taşı → fırınlı değirmen → su değirmeni |
| hizarhane | Hızarhane | Serraria | elle hızar → su çarklı hızar (Hierapolis) → büyük atölye |
| kiremithane | Kiremithane | Figlina | kil fırını → kurutma sundurması → iki fırın |
| dokumhane | Dökümhane | Fabrica | ocak ve örs → taş atölye → yüksek fırın |
| hamam | Hamam | Thermae | küçük hamam → kubbeli hamam → büyük hamam, havuzlu avlu |
| ahir | Ahır | Stabulum | açık ahır → çitli padok → taş ahır |
| silahhane | Silahhane | Armamentarium | atölye → kalkanlı taş cephanelik → kuleli cephanelik |
| elcilik | Elçilik | Curia | küçük meclis → sütunlu cephe → sancaklı büyük meclis |
| medrese | Medrese | Bibliotheca | okuma salonu → iki katlı kütüphane → heykelli anıtsal cephe (Celsus) |

## Roma birlikleri (öneri)

| Kimlik | Osmanlı | Roma | Görünüş |
|---|---|---|---|
| mizrakci | Mızrakçı | Triarius | tunç miğfer, zincir zırh, büyük oval kalkan, uzun mızrak (savunmacı) |
| gozcu | Gözcü | Explorator | hafif deri giysi, kısa pelerin, eli alnında, sırtta yay |
| kilic | Kılıç Ustası | Legionarius | lorica segmentata, kırmızı sorguçlu miğfer, kırmızı dikdörtgen kalkan, gladius |
| akinci | Akıncı | Eques | zincir zırh, oval kalkan, mızrak, kahverengi at |
| gocer | Göçer | Colonus | tunik ve pelerin, bohçalı asa, kır sakal |
| subasi | Subaşı | Legatus | kas zırhı, kırmızı paludamentum pelerini, koltuğunun altında sorguçlu miğfer |
| hero | Bey (kahraman) | Tribunus (varsayılan ad) | genç komutan, sorguçlu miğfer, kırmızı pelerin |

Not: "Mızrakçı"nın karşılığı olarak önce Hastatus düşünüldü; Mızrakçı savunmacı mızraklı birlik olduğu için
tarihsel olarak Triarius daha uygun.

## Açık konular (uygulamadan önce)

- **Kahramanın katmanlı çizimi** (teçhizata göre değişen `hero_*` katmanları) Gemini'yle hizalı katman olarak
  üretilemez. Öneri: kahraman sekmesindeki katmanlı çizim Claude'un SVG'si olarak kalır; Roma için ayrı katman
  seti (`tools/kahraman_figur.py`). Yeni PNG stiliyle uyumu denemeden sonra konuşulur.
- Haritada Roma köyü ve Roma rakip şehirleri, Araziler'in ortasındaki köy minyatürü, köy çevresi süsleri: Roma için
  ayrı model gerekir (referans görseli promptlarda var).
- Görev, rehber ve Nasıl Oynanır metinlerinde bina/birlik adları veriden gelmeli (şu an bazı metinlerde adlar
  sabit olabilir; uygulamada taranacak).
- Kayıt: oyuncuya `civilization` alanı (yeni kayıt sürümü, eski kayıtlar Osmanlı).

## Medeniyet farkları (Görkem'in kararları, 2026-12-08)

- **Kimlik:** Osmanlı = akın ve yayılma (hızlı atlı, ganimet, çabuk köy kurma); Roma = düzen ve savunma (ağır
  piyade, sur, yollar).
- **Osmanlı sayıları aynı kalır** (bugünkü denge, görevler ve tempo ölçümleri bozulmaz); Roma ona göre dengelenir.
- **Bonuslar:** Osmanlı "Akın geleneği": yağmada taşıma +%15, Göçer %25 daha kısa sürede eğitilir. Roma "Güçlü
  sur": Sur'un savunma bonusu seviye başına %5 yerine %7; "Mühendislik": inşaat süresi −%10 (araziler ve
  binalar; Görkem, ölçümden sonra: zayıf yağma gelirini dengeler).
- **Roma birlikleri (onaylandı, ölçülerek ayarlanacak):**

| Kimlik | Ad (rol) | Sal. | Piy. sav. | Atl. sav. | Hız | Taşıma | Tahıl | Maliyet | Süre |
|---|---|---|---|---|---|---|---|---|---|
| triarius | Triarius (mizrakci) | 10 | 45 | 55 | 6 | 35 | 1 | 110/85/50/45 | 1000 |
| explorator | Explorator (gozcu) | 0 | 15 | 10 | 16 | 0 | 1 | 150/110/40/30 | 800 |
| legionarius | Legionarius (kilic) | 50 | 40 | 30 | 5 | 45 | 1 | 120/130/160/45 | 1500 |
| eques | Eques (akinci) | 80 | 30 | 45 | 13 | 70 | 2 | 320/280/360/100 | 2400 |
| colonus | Colonus (gocer) | Göçer ile aynı | | | | | | | |
| legatus | Legatus (subasi) | Subaşı ile aynı | | | | | | | |

### Ölçüm (öneri sayılarıyla, 2026-12-08; `Combat` formülüyle eşit bütçe)

- Kaynak başına (1.000 kaynakta): saldırı Kılıç 115 / Legionarius 110, Akıncı 91 / Eques 76; piyade savunması
  Mızrakçı 140 / Triarius 155.
- 60.000 kaynaklık saldırı, aynı bütçeli savunma + Sur 10: saldıranın yenmek için gereken güç katı (D/A).
  Osmanlı Kılıç → Osmanlı savunması 1,85; Roma Legionarius → Osmanlı 1,94; Osmanlı Kılıç → Roma (Sur %7) 2,32;
  Roma → Roma 2,43. **Roma savunması Osmanlı'dan ~%25 güçlü** (birlikten ~%11, Sur'dan ~%13); **Roma saldırısı
  ~%5 (piyade) / ~%17 (atlı) zayıf.**
- Yağma (10.000 kaynaklık ordu, 6 kare uzak oba, saatte taşınan ganimet): Akıncı 1.307 (bonusla), Kılıç 737,
  Eques 715, Legionarius 412. **Osmanlı yağması ~1,8 kat verimli.**

## Uygulama planı (teknik)

- Roma birlikleri **ayrı kimlikli** birimler (`units.json`'da `civ: "roma"`, `role: "<osmanlı karşılığı>"`): savaş,
  donanım, destek ve raporlar kimlikle çalıştığı için değişmez; eğitim listeleri oyuncunun medeniyetine göre
  süzülür. Görev koşulları, valinin odak listeleri ve rakip birlik tabloları **rol** üzerinden okunur.
- Veri `data/civilizations.json` (kimlik, ad, bonuslar, bina adları, görsel kuralları); oyuncuda `civilization`
  (kayıt v36, eski kayıtlar Osmanlı); yeni oyun ve çevrimiçi katılımda seçim; rakiplerde medeniyet.
- Adımlar: (1) ✅ çekirdek: veri, oyuncu medeniyeti, Roma birlikleri, bonuslar, rol eşlemesi, testler (CLAUDE.md
  §4.35) → (2) ✅ kurulum ekranı ve çevrimiçi seçim, adlar → (3) ✅ Roma rakipleri (yarısı Roma,
  gerçek şehir adları) → (4) Gemini görselleri → (5) Roma bina modelleri.

## Roma adları (Görkem'in kararları, 2026-12-09)

- **Unvanlar Roma adlarıyla:** Sipahi → Decurio, Zaim → Centurio, Alaybeyi → Primus Pilus, Sancakbeyi → Praefectus,
  Beylerbeyi → Proconsul (şartlar ve köy hakları aynı).
- **Kahraman eşyaları ortak** (adlar iki medeniyette aynı; Roma kahramanının çiziminde Roma biçimleriyle görünürler).
- **Köy adları:** Roma oyuncusunun ilk köyü ve Colonus'un kurduğu köyler Roma dönemi Anadolu kasabalarının adlarını
  alır (Apollonia, Aphrodisias, Pessinus, Tyana…; liste biterse "Colonia N"). Rakip Roma şehirleri büyük şehirlerin
  adlarını taşır (Nicaea, Ephesus…); listeler çakışmaz.
