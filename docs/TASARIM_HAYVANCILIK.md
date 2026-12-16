# Hayvancılık — Tasarım (1. sürüm §4.60, 2. sürüm §0 / §4.61; ikisi de uygulandı, 2026-12-16)

2026-12-16. Görkem'in kararları: **çekirdek kapsam** (mera, yayla göçü ve sürü baskınları ikinci aşamada),
**atlı birlik at ister**, koyun ve sığır **Çarşı'da altına satılır + üretim bonusu verir + kuşatma makineleri öküz
ister**, sayılar **üst çubukta tek "Sürü" simgesi** (ipucunda döküm). Görkem sayıları onayladı ("sayılar uygun");
hepsi `data/livestock.json`'da, değiştirmek için kod gerekmez. Uygulamada değişen: Ağıl'ın arsası surun dışında (§2),
açlıkta önce hayvanlar ölür (§5, öneri olduğu gibi).

## 0. İkinci sürüm: süt, kesim, Tabakhane, Aşhane, öküzle tarla (Görkem onayladı ve uygulandı, 2026-12-16 gece; `docs/mimari/hayvancilik.md` §4.61)

Görkem'in yeni isteği: koyun tahıl tüketsin, süt üretsin (süt altına satılır); derisinden zırh, miğfer, kalkan
yapılsın; etinden yemek yapılsın, yemek kahramanın canını iyileştirsin; öküzler koçbaşı, mancınık ve tarla
geliştirmek için gereksin; at aynı kalsın; kışın üretim düşsün. Seçimleri: **deri ve et kesimle**, **tarla
yükseltmesi öküz harcar**, zanaat **yeni bina Tabakhane**, yemek **yeni bina Aşhane, çantada yemek**. Aşağıdaki
sayılar öneri; onaylanınca `data/livestock.json` ve `buildings.json`'a girer.

**Birinci sürümden kaldırılanlar ve kalanlar:** koyunun tüketim indirimi ve sığırın tahıl bonusu kalkar. Doğum,
kapasite, mevsimli doğum, açlıkta önce hayvanlar, atlıya at, koçbaşı 2 / mancınık 4 öküz, canlı hayvan satışı ve
yağmada %15 aynı kalır. "Sığır"ın oyundaki adı **Öküz** olur (kimlik `sigir` değişmez, kayıt bozulmaz).

### 0.1 Koyun: tahıl yer, süt verir
- Koyun yıl boyu saatte **0,2 tahıl** yer (× hız). Öküz ve at eskisi gibi yalnızca kışın yer (0,3 / 0,5).
- Her koyun saatte **0,1 süt** verir (× hız × mevsim). **Ürün mevsim çarpanı:** ilkbahar ×1,2, yaz ×1, sonbahar ×0,8,
  **kış ×0,4** ("kışın üretimler düşsün"; doğum da kışın ×0,3, eskisi gibi).
- Süt köyde birikir; **ürün kapasitesi** Ağıl'ın seviyesine göre (süt, deri, et için ayrı ayrı aynı tablo):
  `[50, 100, 150, 220, 300, 400, 500, 650, 800, 1000, 1200]` (seviye 0–10; 0 = Ağıl yokken). Aşan süt kaybolur.
- Süt Çarşı'da satılır: **10 süt = 1 altın** (10'luk partiler, vergisiz). Ölçü: 100 koyunlu köy yazın saatte 10 süt
  = saatte 1 altın; altın damarı 4.

### 0.2 Kesim: deri ve et
- Ağıl panelinde "Koyun kes": seçilen sayıda koyun anında kesilir, her koyun **1 deri + 2 et** verir (ürün
  kapasitesine kadar; aşan kaybolur, panel önceden uyarır). Kesim için Ağıl 1 gerekir.
- Sürüyü büyütmek mi (süt, doğum) yoksa kesmek mi (deri, et): asıl karar bu.

### 0.3 Öküz: tarla yükseltmesi
- Yalnızca **Tarla** (tahıl alanı) yükseltmesi, kaynakların yanında öküz harcar. Hedef seviye 1–4: **1 öküz**,
  5–7: **2**, 8–10: **3** (bir tarlanın 0→10'u 19 öküz, altı tarla 114). Maliyet çipinde öküz çipi; öküz yoksa düğme
  kapalı, nedeni yazar. İptalde öküz geri gelir.
- Başlangıç sürüsü 4 öküz + köy otlağı (saatte 0,2 × mevsim × hız): ilk tarlalar hemen yükselir, sonrası Ağıl ister.
- Vali ve otomatik geliştirme öküz yoksa tarlayı bekletir (öbür arazilere geçer).

### 0.4 Tabakhane: deriden zırh, miğfer, kalkan
- **Bina** `tabakhane` "Tabakhane" (Roma *Coriaria*, Viking *Sútarahús*, Japon *Kawaya*): 300/220/180/120, 450 sn,
  Merkez Konak 5 + Ağıl 3, en fazla 10. Geçici low-poly model, sur dışında Ağıl'ın yanında.
- Kahramanın zırh, miğfer ve kalkanından o derecenin eşyası yapılır (verideki eşyalar: Deri zırh / Keçe külah /
  Hasır kalkan … Pullu zırh / Sorguçlu miğfer / Tunç kalkan). Derece kilidi binanın seviyesiyle: **Genel 1, Sıradan 4,
  Nadir 7, Seçkin 10**.
- Tarif (derece Genel / Sıradan / Nadir / Seçkin): **deri 4 / 10 / 25 / 60**, her kaynaktan **100 / 300 / 800 /
  2.000**, **altın 0 / 5 / 20 / 60**, süre **1 / 3 / 8 / 20 oyun saati** (÷ hız; her seviye −%3). Aynı anda bir iş;
  başlarken çantada boş yer olmalı, iptalde bedel geri gelir. Eşya + basma ve birleştirme kurallarına aynen girer.

### 0.5 Aşhane: etten yemek, kahramanın canı
- **Bina** `ashane` "Aşhane" (Roma *Culina*, Viking *Eldhús*, Japon *Daidokoro*): 150/180/100/120, 300 sn,
  Merkez Konak 3 + Ağıl 1, en fazla 10.
- Yemekler (çantada derece gibi yığılır, yer tutar): **Çorba** (Aşhane 1): 2 et + 40 tahıl, 30 dk → **+20 can**;
  **Kebap** (Aşhane 5): 5 et + 100 tahıl, 1 sa → **+50 can**; **Ziyafet** (Aşhane 10): 10 et + 250 tahıl, 2 sa → **can
  tam**. Süre ÷ hız, her seviye −%4; aynı anda bir iş, başlarken çantada yer olmalı.
- Kahraman canlıyken Kahraman sayfasında "Ye" ile yer (köyde, yolda ya da macerada); can en çok 100.

### 0.6 Arayüz, kayıt
- Üst çubuktaki Sürü ipucunda süt / deri / et ve kapasite; Ağıl panelinde "Koyun kes"; Çarşı'nın Sürü sat bölümünde
  süt satırı; Tabakhane ve Aşhane panellerinde tarif kartları (Silahhane'nin araştırma satırları gibi), sağ panelde
  süren iş; Nasıl Oynanır güncellenir. Simgeler (süt, deri, et, öküz, yemekler) Claude'un SVG'si.
- Kayıt v55: köyde ürün stoku ve iki iş (zanaat, aşçılık), kahramanın çantasında yemek yığınları. Eski kayıtlarda boş.
- Görevler: Tabakhane 1/3/5/8/10, Aşhane 1/3/5/8/10 (ödüller Ağıl'ınkiler gibi), "İlk deri eşyan", "İlk yemek".

## 1. Neden bu biçim

Tur 30 oyun günü = tam bir yıl (`victory.json › round_days`, `seasons.json › year_days`). Doğum yalnızca ilkbaharda
olsaydı turda tek bir doğum dönemi olurdu ve sürü oyunu etkilemezdi. Bu yüzden hayvanlar **kaynak gibi saatlik doğar**
(bina seviyesine göre tablo × hız), **mevsim çarpanıyla**: taylar, kuzular, buzağılar çoğunlukla ilkbaharda doğar,
kışın neredeyse hiç doğmaz. Böylece mevsim hissedilir, ama denge kaynak üretimi kadar kolay ayarlanır.

## 2. Hayvanlar ve barınaklar

| Hayvan | Barınak | Ne işe yarar |
|---|---|---|
| Koyun | Ağıl | Nüfusun tahıl tüketimini azaltır (süt, peynir); Çarşı'da satılır |
| Sığır | Ağıl | Tahıl üretimini artırır (çift süren öküz); koçbaşı ve mancınık öküz ister; satılır |
| At | Ahır (var olan bina) | Her atlı birlik eğitilirken 1 at harcar; satılır |

- **Sürü köyündür** (her köyün kendi sürüsü, `Village.herd`); başkent ve yeni kurulan köy **10 koyun, 4 sığırla**
  başlar. Fethedilen köyün sürüsü alana geçer. At yalnızca Ahır'ı olan köyde durur.
- **Ağıl** (yeni bina, en çok seviye 10): Konak 2 ister; taban maliyet 120/150/60/80, taban süre 240 sn (diğer
  binalar gibi ×1,5 ve ×1,45 artar). Medeniyet adları: **Ağıl** (Osmanlı), **Ovile** (Roma), **Fjós** (Viking),
  **Bokujō** (Feodal Japonya).
- Ağıl olmadan da küçük bir **köy otlağı** vardır (seviye 0 satırı): sürü azdır ama yok olmaz.

## 3. Doğum ve kapasite (saatte, hız ×1; mevsim çarpanı ayrıca)

| Seviye | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Koyun doğumu (Ağıl) | 0,5 | 1 | 1,5 | 2 | 2,5 | 3 | 3,5 | 4 | 5 | 6 | 7 |
| Koyun kapasitesi | 20 | 40 | 60 | 90 | 120 | 160 | 200 | 250 | 300 | 360 | 420 |
| Sığır doğumu (Ağıl) | 0,2 | 0,4 | 0,6 | 0,8 | 1 | 1,2 | 1,4 | 1,7 | 2 | 2,4 | 2,8 |
| Sığır kapasitesi | 8 | 15 | 25 | 35 | 45 | 60 | 75 | 90 | 110 | 130 | 150 |
| At doğumu (Ahır) | 0 | 0,6 | 0,8 | 1 | 1,3 | 1,6 | 2 | 2,4 | 2,9 | 3,4 | 4 |
| At kapasitesi | 0 | 20 | 30 | 45 | 60 | 80 | 100 | 130 | 160 | 200 | 250 |

- **Mevsim çarpanı (doğum):** ilkbahar ×2, yaz ×1, sonbahar ×0,7, kış ×0,3 (yıl ortalaması 1).
- Kapasiteyi aşan doğum kaybolur (depo gibi).
- Karşılaştırma: Ahır 1'de bir Akıncı ×1'de 2.300 sn'de (saatte ~1,6), Ahır 10'da saatte ~4 eğitilir. At doğumu bunun
  aşağı yukarı %40–100'ü: atlı ordu atı biriktirerek kurulur, sürekli basılamaz.

## 4. Faydalar

- **Koyun:** her 10 koyun köyün **nüfus tahıl tüketimini −%1** azaltır, en çok −%10 (100 koyun).
- **Sığır:** her 10 sığır köyün **tahıl üretimini +%1** artırır, en çok +%10 (100 sığır).
- **At:** atlı birlik (Akıncı, Eques, Hirdman, Kiba-musha) eğitim sırasına girerken 1 at harcanır; iptalde geri gelir.
  At yoksa düğme kapalı, nedeni yazar ("At yok: Ahır'da at yetişir").
- **Öküz:** koçbaşı 2, mancınık 4 sığır harcar (iptalde geri gelir).
- **Çarşı'da satış** (Pazar 1, Çarşı'nın yanında "Sürü sat"): onluk partilerle, **10 koyun = 4 altın, 10 sığır = 12,
  10 at = 25**. Ölçü: Ağıl 10'da doğan her şeyi satmak saatte ~6 altın verir, bir altın damarı 4 (`gold.json`).
  Satış piyasaya yapılır (ilan değil), vergi yok.

## 5. Kış yemi ve açlık

- **Yalnızca kışın** hayvanlar tahıl yer (öteki mevsimlerde otlar): saatte koyun 0,1, sığır 0,3, at 0,5 tahıl × hız.
  Örnek: 400 koyun + 150 sığır + 250 at kışın saatte 210 tahıl (bir tarla 10. seviyede 400 üretir).
- Tahıl 0'ın altına düşünce açık önce hayvanları öldürür: her 20 birim açıkta bir hayvan (önce koyun, sonra sığır,
  sonra at), hayvan kalmayınca birliklerin açlığı (60 birim) eskisi gibi.
- Üst çubukta tahıl ipucunda "Kış yemi: −N/sa" satırı.

## 6. Yağma

- Saldıran **kazanırsa** hedef köyün her hayvan türünden **%15**'ini (aşağı yuvarlanır) sürüp götürür; taşıma
  kapasitesini harcamaz, dönen orduyla gelir ve evde kapasiteye sığdığı kadar kalır. Sığınak hayvan saklamaz.
- Eşkıya baskını kazanırsa aynı oranda hayvan çalınır (raporda görünür).
- Obalar, vahalar ve beyliklerin sürüsü yok (ikinci aşamada beylik sürüsü düşünülebilir).
- Raporlarda "Sürülen hayvanlar" satırı.

## 7. Arayüz

- **Üst çubuk:** altının yanında tek "Sürü" simgesi ve seçili köyün toplam hayvanı; ipucunda koyun/sığır/at,
  kapasite, saatlik doğum ve şu anki mevsim çarpanı.
- **Ağıl paneli:** koyun ve sığır sayısı, kapasite çubukları, doğum hızı, verdiği bonuslar, kış yemi.
- **Ahır paneli:** at sayısı, kapasite, doğum; mevcut atlı eğitimi bilgisi.
- **Eğitim kartları:** atlı ve kuşatma birliklerinin maliyet çiplerinde at/sığır çipi (yetmiyorsa kırmızı).
- **Çarşı:** "Sürü sat" bölümü (tür, parti sayısı, gelecek altın).
- Simgeler (koyun, sığır, at, sürü) Claude'un SVG'si; **Ağıl çizimi Gemini'den** (dört medeniyet; istemler
  `docs/GEMINI_PROMPTLARI.md`'ye eklenir). Çizim gelene kadar Ağıl'da geçici görünüş (Japon binalarındaki gibi).
- Nasıl Oynanır'a "HAYVANCILIK" bölümü (sayılar veriden).

## 8. Kod ve kayıt (uygulama planı)

1. **Veri:** `data/livestock.json` (yukarıdaki tablolar, çarpanlar, faydalar, fiyatlar, yağma oranı, başlangıç
   sürüsü) → `LivestockDef`; `buildings.json`'a `agil`; `units.json`'a `animal_cost` (`{"at": 1}`, `{"sigir": 2}`);
   `civilizations.json`'a Ağıl adları; `DataCheck` doğrulaması.
2. **Çekirdek:** `scripts/core/livestock.gd` (saf): doğum (`advance` içinde, köy başına, mevsim çarpanlı), kapasite,
   kış yemi ve açlık (`Economy`'deki açlığın önüne), faydalar (`Economy` tahıl üretimi/tüketimi), satış, yağma payı.
   `Training`'de hayvan maliyeti (sıraya girerken düş, iptalde iade). `Expeditions`/`Raids`/`Pvp` zaferinde sürü payı.
   Fetihte sürü geçer.
3. **Kayıt v54:** `Village.herd {koyun, sigir, at}` (float); göç: var olan köylere başlangıç sürüsü.
4. **Komutlar:** `sell_animals(village, kind, batches)` (tek oyunculu ve sunucu, `Commands`); çevrimiçi görüntüde
   başkasının sürüsü yalnızca keşifle görünür.
5. **YZ oyuncular** (§4.46): atlı eğitmeden önce at bekler; Ağıl'ı bina sırasına ekler.
6. **Arayüz** (yukarıdaki §7), **testler** (`tests/test_livestock.gd`: doğum ve mevsim, kapasite, kış yemi ve
   açlık sırası, bonus üst sınırları, at/öküz maliyeti ve iade, satış, yağma payı, göç), **tempo ölçümü**
   (`tools/tempo_sim.gd`'ye at kısıtı; atlı sayısının ne kadar düştüğü Görkem'e raporlanır).

## 9. İkinci aşama (oynanıp beğenilirse)

Mera kareleri ve ilhakı (sürü doğumu +%), yayla göçü (yazın sürüyü yaylaya gönderme: hızlı çoğalma, savunmasız),
kurt ve eşkıya sürü baskınları, kervanla hayvan taşıma, gezgin tüccardan hayvan alma, beyliklerin sürüsü.

## 10. Görkem'e açık sorular

- Sayılar (§3–§6) uygun mu? Özellikle at doğumu (atlı ordunun hızını belirler) ve satış fiyatları (altın akışı).
- Açlıkta önce hayvanların ölmesi uygun mu, yoksa birliklerle aynı anda mı?
- Çevrimiçi sürümde (v0.8.2) kayıt zaten uyumsuz; hayvancılık bir sonraki sürüme mi girsin, yoksa önce mevcut
  değişiklikler mi yayınlansın?
