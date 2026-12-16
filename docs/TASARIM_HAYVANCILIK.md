# Hayvancılık — Tasarım (uygulandı, 2026-12-16; ayrıntı `docs/mimari/hayvancilik.md` §4.60)

2026-12-16. Görkem'in kararları: **çekirdek kapsam** (mera, yayla göçü ve sürü baskınları ikinci aşamada),
**atlı birlik at ister**, koyun ve sığır **Çarşı'da altına satılır + üretim bonusu verir + kuşatma makineleri öküz
ister**, sayılar **üst çubukta tek "Sürü" simgesi** (ipucunda döküm). Görkem sayıları onayladı ("sayılar uygun");
hepsi `data/livestock.json`'da, değiştirmek için kod gerekmez. Uygulamada değişen: Ağıl'ın arsası surun dışında (§2),
açlıkta önce hayvanlar ölür (§5, öneri olduğu gibi).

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
