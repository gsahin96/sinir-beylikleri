# Tasarım: Valinin odağı (Ekonomi / Savunma / Saldırı)

Durum: **uygulandı** (Görkem onayladı, 2026-12-07; açık sorular önerideki gibi). Bir fark: eğitim "valinin
sıradaki inşaatına ayrılan kaynağa dokunmadan" çalışınca hiç asker çıkmadı; bunun yerine her oyun saatinde bir sipariş,
gelirin en fazla %40'ı (`train_share`), vakti gelince valinin kendi seçtiği inşaatlar bir birliklik yer bırakır.
Ayrıntı CLAUDE.md §4.17 sonu.

## 1. İstek (Görkem)

- Vali hammadde üretimine daha çok önem versin, önce araziler gelişsin.
- Valide seçenek olsun:
  - **Ekonomi:** kaynakları araziler ile Değirmen/Hızarhane/Kiremithane/Dökümhane gibi üretim binalarına harcasın.
  - **Savunma:** Mızrakçı üretsin, Sur'u ve Sığınak'ı güçlendirsin.
  - **Saldırı:** Kışla'da Kılıç Ustası, Ahır'da Akıncı üretsin; obaları ve vahaları yağmalasın.

## 2. Kurallar (öneri)

### 2.1 Odak seçimi

- Konak panelinde "Otomatik geliştir" açıkken altında **odak** seçilir: **Rehber** (bugünkü davranış: rehber
  görevlerinin sırası), **Ekonomi**, **Savunma**, **Saldırı**. Köy başına ayrı; yeni köyde varsayılan **Ekonomi**.
- Her odakta oyuncunun kendi sırası yine önce gelir. Tahıl darken tarlalar ve depo taşarken depo kuralları
  (bugünkü güvenlik kuralları) her odakta geçerli.
- Rehber görevlerinin ödülü yine oyuncunun aldığı gibi alınır; vali yalnızca inşaatı ve (odağa göre) eğitimi ve
  yağmayı yapar.

### 2.2 İnşaat önceliği (her iki yuva; arazi yuvası her odakta araziyi yükseltir)

| Odak | Arazi yuvası | Köy yuvası (sırayla ilk yapılabilen) |
|---|---|---|
| Ekonomi | En düşük arazi (eşitlikte en ucuz) | Depo/Ambar (bir kaynağın deposu %80 dolunca veya sıradaki arazi sığmayınca) → üretim binaları (Konak 5 ve arazi 5 şartları açıldıkça; açmak için Konak) → Merkez Konak → kalanı en ucuz |
| Savunma | En düşük arazi, tarlalar 1 seviye önde | Sur → Sığınak → Kışla (Mızrakçı için ≥ 1; eğitim hızı için yükselir) → Depo/Ambar (gerekince) → Konak → kalanı en ucuz |
| Saldırı | En düşük arazi, tarlalar 1 seviye önde | Kışla (Kılıç için 3) → Ahır (Kışla 5'ten sonra) → Silahhane (donanım) → Hamam → Depo/Ambar (gerekince) → Konak → kalanı en ucuz |

"Kalanı en ucuz" bugünkü açgözlü kural. Bir binanın sırası gelince en yüksek seviyesine kadar değil, **köyün
Konak seviyesine kadar** yükseltilir (ör. Konak 5 iken Sur 5'e kadar), sonra listede sıradakine geçilir; böylece
tek binaya bütün kaynak gitmez.

### 2.3 Eğitim (Savunma ve Saldırı)

- Bugünkü **köy emri (sürekli üretim)** kuralları kullanılır: eğitim sırası boşken kaynak yettiği kadar, valinin
  sıradaki inşaatına ayrılan kaynağa dokunmadan, köyün net tahılını eksiye düşürmeden.
- **Savunma:** Kışla'da Mızrakçı.
- **Saldırı:** Kışla'da Kılıç Ustası (kilitliyse Mızrakçı), Ahır'da Akıncı (Ahır varsa); iki bina paralel.
- Oyuncu köy emrini elle seçtiyse o geçerli (vali dokunmaz).
- **Ordu üst sınırı:** ordunun tahıl tüketimi köyün tarlalarının brüt tahıl üretiminin **%50'sini** geçmez (ekonomi
  çökmesin). Bu sınıra gelince eğitim durur.

### 2.4 Otomatik yağma (yalnız Saldırı)

- Hedefler: köye en fazla **6 kare** uzaktaki **eşkıya obaları ve vahalar** (rakip beylikler ve oyuncular asla).
  İlhak edilmiş vaha ve yeni dolmamış (askeri sıfır) hedef atlanır.
- Kazanma tahmini için keşif gerekmez: hedefin seviyesinden **en kötü durum** savunması hesaplanır (verideki en çok
  asker). Vali, köydeki saldırı birliklerinden bu savunmanın **2 katı** saldırıyı yapan en küçük orduyu gönderir;
  yetmiyorsa o hedefi atlar.
- Köyde savunma için **Mızrakçılar** ve ordunun **%25'i** her zaman kalır; Gözcü, Göçer, Subaşı ve kahraman
  gönderilmez.
- Aynı anda köyden en fazla **2 vali yağması** yolda. Bir hedefe yolda vali yağması varken ikincisi gönderilmez.
- Sıra: ganimeti/uzaklığı en iyi olan (ganimet tahmini ÷ yol süresi). Seferler oyuncunun seferleri gibi rapor ve
  bildirim üretir (bildirim kısa: "Vali X'i yağmaladı: +N").

## 3. Ekran

- Konak panelinde "Otomatik geliştir" kutusunun altında dört düğmeli odak seçici (Rehber / Ekonomi / Savunma /
  Saldırı) ve odağın bir satırlık açıklaması.
- Sağ paneldeki "Otomatik: X → N" satırında odak adı; yoldaki seferlerde vali yağmaları "Vali · Yağma → Oba (x|y)".

## 4. Veri ve kod (öneri)

- `buildings.json › konak › governor_plan.auto` altında `focus` kuralları (bina öncelik listeleri etki
  anahtarlarıyla, ordu tüketim payı 0,5, yağma yarıçapı 6, güç oranı 2, köyde kalan pay 0,25, en çok 2 yağma).
- `VillageState.auto_focus` (rehber/economy/defense/attack); kayıt **v33**.
- `AutoBuild` odağa göre seçer; `AutoTrain` odakta birden çok bina için sipariş verir; yeni `AutoRaid` (saf): hedef
  seçimi, ordu hesabı, `Simulation` olayı. Testler: her odağın inşaat seçimi, eğitim, yağma hedefi ve güvenlik
  kuralları.

## 5. Uygulama adımları

1. Odak verisi + seçim + inşaat önceliği (Ekonomi/Savunma/Saldırı), kayıt v33, testler, Konak paneli.
2. Odakla eğitim (AutoTrain genişler), ordu üst sınırı.
3. Otomatik yağma (AutoRaid), yol/rapor/bildirim.
4. Belgeler, Nasıl Oynanır.

## 6. Açık sorular (Görkem)

1. "Rehber" seçeneği kalsın mı (bugünkü davranış), yoksa yalnız üç odak mı olsun? Yeni köyde varsayılan Ekonomi mi?
2. Ordu üst sınırı (%50 tahıl) ve köyde kalan pay (%25 + Mızrakçılar) uygun mu?
3. Otomatik yağma yalnız oba ve vahalara, 6 kare içinde olsun mu? Rakip beyliklere de saldırsın mı?
