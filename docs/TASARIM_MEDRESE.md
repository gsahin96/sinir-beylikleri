# Tasarım: Medrese ve araştırma ağacı

Durum: **uygulandı** (Görkem sayıları ve düğüm listesini onayladı, 2026-12-07). Ayrıntı CLAUDE.md §4.33.
Esin: strateji oyunlarındaki geliştirme ağaçları (bağlı düğümler, her düğümün seviyesi). Görseller, adlar ve sayılar özgün.

## 1. Alınan kararlar

| Konu | Karar |
|---|---|
| Kaynak | Yeni bina **Medrese**; her düğüm seviyesi **kaynak + süreyle** araştırılır (Silahhane gibi) |
| Dallar | **Ekonomi, Askerî, Lojistik** |
| Silahhane | Ayrı kalır: donanım birliğe özel, ağaç genel yüzdeler verir; ikisi toplanır |
| Sıfırlama | Yok |

## 2. Kurallar (öneri)

- Ağaç **oyuncuya** aittir (Silahhane donanımı gibi): araştırılan düğüm tüm köylerde geçerli. Medrese seviyesi oyuncunun
  köylerindeki en iyi Medrese'den.
- **Aynı anda tek araştırma** (Silahhane'nin donanım araştırmasıyla paralel). Bedel etkin köyden ödenir, iptalde tam iade.
- Ağaç üç **kademe**den oluşur. Kademe Medrese seviyesiyle açılır: **1. kademe Medrese 1, 2. kademe Medrese 4, 3. kademe
  Medrese 7.**
- Bir düğüm, çizgiyle bağlı olduğu önceki düğümler belirli seviyeye ulaşınca açılır (aşağıdaki tabloda "Gerekir").
- Bedel (her kaynaktan) = kademe tabanı × 1,3^seviye: 1. kademe 300, 2. kademe 700, 3. kademe 1.500. En pahalısı (3. kademe
  9 → 10) 15.905; en büyük depoya (16.000) sığar.
- Süre = kademe tabanı × 1,25^seviye ÷ oyun hızı × Medrese çarpanı (seviye başına −%4): 1. kademe 20 dk, 2. kademe 40 dk,
  3. kademe 80 dk (×1 hızda, seviye 0'dan).

## 3. Düğümler (öneri)

| Dal | Kademe | Düğüm | Etki (seviye başına) | En fazla | Gerekir |
|---|---|---|---|---|---|
| Ekonomi | 1 | Bereket | Tahıl üretimi +%2 | 10 | — |
| Ekonomi | 1 | Baltacılık | Kereste üretimi +%2 | 10 | — |
| Ekonomi | 1 | Kerpiççilik | Kil üretimi +%2 | 10 | — |
| Ekonomi | 1 | Madencilik | Demir üretimi +%2 | 10 | — |
| Ekonomi | 2 | Mimarlık | İnşaat süresi −%1,5 | 10 | Baltacılık 3, Kerpiççilik 3 |
| Ekonomi | 2 | Ambarcılık | Depo ve ambar kapasitesi +%3 | 10 | Bereket 3, Madencilik 3 |
| Ekonomi | 3 | Kervan yolları | Kervan kapasitesi +%10 | 5 | Ambarcılık 5 |
| Askerî | 1 | Hücum | Tüm birliklerin saldırısı +%1 | 10 | — |
| Askerî | 1 | Siper | Tüm birliklerin savunması +%1 | 10 | — |
| Askerî | 1 | Talimhane | Eğitim süresi −%2 | 10 | — |
| Askerî | 2 | Erzak | Ordunun tahıl tüketimi −%2 | 5 | Talimhane 3 |
| Askerî | 2 | Heybe | Taşıma kapasitesi +%4 | 10 | Hücum 3 |
| Askerî | 3 | Akın | Atlıların saldırısı +%2 | 10 | Hücum 5 |
| Askerî | 3 | Kale muhafızı | Piyadelerin savunması +%2 | 10 | Siper 5 |
| Lojistik | 1 | Yol bilgisi | Yürüyüş hızı +%2 (sefer, dönüş, kervan) | 10 | — |
| Lojistik | 1 | Gizli mahzen | Sığınak'ın gizlediği +%5 | 10 | — |
| Lojistik | 2 | Nöbet | Köy savunma bonusu +%1 (Sur'unkine eklenir) | 10 | Gizli mahzen 3 |
| Lojistik | 2 | Hekimlik | Kahraman diriltme süresi −%5, iyileşme +%10 | 5 | Yol bilgisi 3 |
| Lojistik | 3 | Ulak | Kervan hızı +%10 | 5 | Yol bilgisi 5 |

Toplam 19 düğüm, 170 seviye. Hepsi tamamlanınca örn. üretim +%20, saldırı +%10 (+atlı %20), inşaat −%15.

## 4. Medrese binası (öneri)

| Alan | Öneri |
|---|---|
| Kimlik / ad | `medrese` / Medrese |
| En yüksek seviye | 10 |
| Taban maliyet | 260 / 240 / 180 / 120, süre 450 sn |
| Gereksinim | Merkez Konak 4, Kışla 1 |
| Etki | `research_tree`: kademeler Medrese 1 / 4 / 7, araştırma süresi seviye başına −%4 |
| Arsa | `[0, -11]` (Değirmen ile Kiremithane arası; `-12.5` sura değiyordu), yol Konak'tan |
| Model | Low-poly 3 aşama: 1 kubbeli tek oda + avlu, 2 revaklı avlu + iki kubbe, 3 büyük kubbe + minare + çeşme |
| Görevler | kurulum, 3, 5, 8, 10 (diğer binalardaki kural) + "ilk araştırma" görevi |

## 5. Ekran

- Yeni sayfa **Medrese** (Medrese panelindeki "Araştırma ağacını aç" düğmesiyle; Ordu sayfasının yanında sekme gerekmez).
- Üç sütun (Ekonomi / Askerî / Lojistik), her sütunda kademeler yukarıdan aşağıya; düğümler kart (simge, ad, seviye n/en
  fazla, ilerleme çubuğu), bağlı düğümler arasında çizgi; açılmamış düğümler soluk ve kilitli.
- Düğüme tıklayınca altta ayrıntı: şimdiki ve sonraki etki, bedel çipleri, süre, "Araştır" veya neden kapalı.
- Sağ panelde "ARAŞTIRMA" kartları: Silahhane ve Medrese ayrı ayrı.

## 6. Uygulama adımları

1. Veri (`research_tree.json` düğümler, Medrese binası etkisi), çekirdek (`ResearchTree`: seviyeler, açılma, bedel, süre,
   tek iş, iptal, olay), kayıt **v30**.
2. Etkilerin bağlanması (üretim, depo, inşaat, eğitim, saldırı/savunma, taşıma, tüketim, yürüyüş, sığınak, Sur bonusu,
   diriltme, kervan) + testler.
3. Medrese binası: arsa, model, görevler, Genel Bakış.
4. Ekran: ağaç sayfası, sağ panel kartı, bildirimler.
5. Testler, Nasıl Oynanır, belgeler.
