# Sınır Beylikleri — Oyun Planı

Onur'un kararları, 2026-09-30. Oyunu baştan sona bitirip arkadaşlarla çok oyunculu denemek için yol haritası.
Kalıcı kurallar CLAUDE.md'de; bu belge hedefi ve sırayı anlatır. Denge sayıları her adımda Onur'a önerilir.

## 1. Hedef

- **Önce tek oyunculu oyun baştan sona biter**, sonra **arkadaşlarla sürekli açık bir sunucuda** denenir.
  Gelen geri bildirim ve hatalarla yola devam edilir.
- **Görsel/animasyon işi yok** (oyunun bitmesini geciktiriyordu). Köy yaşamı kapalı (`village_life.enabled: false`).

## 2. Oyun modu: Zafer Puanı (ZP)

Travian'ın fetih sunucularındaki yapıya benzer.

- Harita **bölgelere** ayrılır. Her bölgenin bir **bölge merkezi** (sancak köyü) vardır.
- **Bölgeyi, bölgede en yüksek nüfusa sahip olan tutar** (Görkem, 2026-12-16; önceden bölge merkezinin sahibi; ayrıntı
  `docs/mimari/zafer_unvan_tempo.md` §4.64). Bölge her gün (oyun günü) ZP verir; ZP **tutanın o bölgedeki köylerinde birikir**.
  Merkeze yakın bölgeler daha değerli olabilir (ör. günde 3 / 2 / 1 ZP; sayılar önerilecek).
- **Köyü alan, içinde biriken tüm ZP'yi de alır.**
- **Tur sonunda en çok ZP'yi toplayan kazanır.** Oyuncunun ZP'si = sahip olduğu köylerde biriken ZP toplamı.
- Tek oyunculuda bölge merkezlerini başlangıçta **rakip beylikler** (yapay zekâ) tutar ve ZP biriktirir.
  Çok oyunculuda arkadaşlar da aynı haritada yarışır.
- Rakip beyliği yenince iki yol: **tabi et** (haraç; ZP yok, mevcut sistem) veya **fethet** (köy ve ZP senin olur).

## 3. Tempo

- **Tur ×1 hızda ~1 ay; arkadaşlarla sunucu ×2 hızda ~2 hafta.** Onur kendi başına ×10 oynamayı düşünüyor.
- Tüm eğriler (üretim, maliyet, süre, depo, birlik, rakip, baskın) bu hedefe göre en sonda, tüm sistemler
  yerindeyken ayarlanır.
- Bilinen kesin sorunlar (tempo adımında düzelecek): Silahhane 8'de, Hamam ve Ahır 9'da takılıyor (tek kaynak
  maliyeti en büyük depo kapasitesi 11.800'ü aşıyor); eşkıya baskınları sınırsız büyüyor.

## 4. Zevk unsurları (Onur seçti)

- **Unvanlar ve kilitler:** ilerledikçe unvan (ör. Sipahi → Subaşı → Bey → Beylerbeyi; nüfus/ZP eşikleri) ve her
  unvanla açılanlar (ikinci köy hakkı, fetih birimi, yeni binalar). Uzun vadeli hedef hissi.
- **Sıralama ve rekabet:** ZP (kazanma koşulu), nüfus, saldırı, savunma sıralamaları; rakip beylikler dahil,
  çok oyunculuda arkadaşlar.

## 5. Uygulama sırası

1. ✅ **Birden çok köy + fetih** (2026-12-04) (omurga; High effort, önce teknik tasarım Onur'la):
   köy başına durum (binalar, araziler, kaynaklar, kuyruklar, ordu), köyler arası geçiş, yeni köy kurma,
   köy fethi (fetih birimi + sadakat), hangi sistemlerin köye hangilerinin oyuncuya ait olduğu, kayıt göçü
   (mevcut durum → tek köy).
2. ✅ **Bölgeler + Zafer Puanı** (2026-12-04; CLAUDE.md §4.23: merkezler rakip beylikler, 6 bölge, günlük ZP =
   beyliğin başlangıç seviyesi, tabi beylik kendine biriktirir, tur 30 oyun günü): bölge haritası, bölge merkezleri (rakip beylikler), günlük ZP, köyde birikme,
   fetihte devir, tur sonu ve sonuç ekranı.
3. ✅ **Unvanlar ve kilitler** (2026-12-04; CLAUDE.md §4.24: Sipahi → Zaim → Alaybeyi → Sancakbeyi → Beylerbeyi, toplam
   nüfus + bölge şartı, köy hakkı unvandan, Subaşı Alaybeyi ister).
4. ✅ **Sıralama ve rekabet** (2026-12-04; CLAUDE.md §4.25: ZP, nüfus, saldırı, savunma; savaş puanı öldürülenlerden).
5. **Tempo ve denge turu** (hedef §3; kesin sorunlar dahil). 1. tur ✅ (2026-12-05; CLAUDE.md §4.26: üretim ×2, depo tavanı
   12.000/16.000, baskınlar oyun saatiyle ve sınırlı, ölçüm aracı `tools/tempo_sim.gd`). 2. tur ✅ (rakip büyümesi 18 sa,
   Göçer Konak 8). Ordulu (fetih/ZP) ölçüm sonra.
6. ✅ **Bitmiş oyun hissi** (2026-12-05; CLAUDE.md §4.27; test araçları Onur denemeyi bitirince kapanacak): kısa başlangıç rehberi, tur sonu ekranı, test araçları kapalı (`balance.test_tools: false`).
7. **Çok oyunculu sunucu** — tasarım onaylandı (2026-12-05): `docs/TASARIM_COK_OYUNCULU.md` (5 uygulama adımı). sürekli açık yetkili sunucu (çekirdek `scripts/core/`
   arayüzden bağımsız, oraya taşınır), hesaplar, kalıcılık, oyuncular arası saldırı/tabi/fetih, barındırma.
8. Arkadaşlarla deneme → geri bildirim → düzeltmeler.
