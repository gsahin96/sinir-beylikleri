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
6. **Çizim tarzı: düz vektör** (Görkem'in örneklerinden, 2026-12-08): koyu konturlu, düz renkli, tek gölge tonlu,
   sade yüzlü, gerçekçi oranlı "kostüm figürü" çizimi. Gerçekçi boya ve 3B render seçilmedi (küçük boyutta
   okunmaz, 50 resimde tutarlılık zor, low-poly dünyayla zıtlaşır). İnternetteki örnekler yalnızca tarz tarifi
   için kullanıldı; Gemini'ye yüklenmez, oyuna girmez. Ateşli silah yok (dönem).
5. **Çevrimiçide** her oyuncu kendi medeniyetini seçer (katılırken); kurucu yalnızca kendininkini seçer.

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
