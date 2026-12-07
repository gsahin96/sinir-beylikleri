# Tasarım: Kahraman sekmesi ve envanter

Durum: **uygulandı** (Görkem onayladı, 2026-12-07; açık sorular önerideki gibi: yeni sekme, takma yalnızca
kahraman seferde değilken). Ayrıntı CLAUDE.md §4.18 sonu. Esin: kahramanın maceralardan eşya bulduğu strateji
oyunları; eşya adları, görseller ve sayılar özgün.

## 1. İstek (Görkem)

- Kahraman için ordudan ayrı bir sekme.
- Envanter: maceralardan eşya bulunur. At bulunca hızı, kılıç bulunca saldırısı, kalkan/zırh/miğfer bulunca
  savunması artar.

## 2. Kurallar (öneri)

- **Beş yuva**, her yuvaya bir eşya takılır: Silah, Kalkan, Zırh, Miğfer, Binek.
- **Üç derece**: Sıradan (gri çerçeve), Usta işi (mavi), Efsanevi (altın).
- **Bulma**: sağ dönülen her macerada %30 olasılıkla bir eşya. Yuva rastgele. Derece maceranın uzaklığına göre:
  uzak macera daha iyi eşya verir (aşağıdaki tablo). Ölümle biten macerada eşya yok.
- **Takma/çıkarma** yalnızca kahraman köydeyken (seferdeyken değişmez). Takılı eşya ölümde kaybolmaz.
- **Çanta** 12 eşya. Çanta doluyken bulunan eşya kaybolur (raporda yazar). Eşya **bozdurulabilir**: derecesine göre
  her kaynaktan 100 / 300 / 800 (bozduran köyün deposuna).
- Eşya etkisi kahramanın kendi değerine eklenir; Silahhane donanımı ve Medrese ağacı kahramanı zaten etkilemiyor,
  öyle kalır.

| Yuva | Eşya (Sıradan / Usta işi / Efsanevi) | Etki (Sıradan / Usta / Efsanevi) |
|---|---|---|
| Silah | Pala / Yatağan / Ejder kılıcı | Saldırı +%10 / +%20 / +%35 |
| Kalkan | Kalkan / Sarmal kalkan / Tunç kalkan | Savunma +%10 / +%20 / +%30 |
| Zırh | Keçe zırh / Zincir zırh / Pullu zırh | Savunma +%12 / +%25 / +%40, macerada can kaybı −%10 / −%20 / −%30 |
| Miğfer | Börk / Sivri miğfer / Sorguçlu miğfer | Savunma +%5 / +%10 / +%20, iyileşme +%20 / +%40 / +%70 |

Yüzdeler kahramanın kendi saldırısına/savunmasına (taban + güç puanları) uygulanır (Görkem'in kararı, 2026-12-07;
ilk sürümde düz +15…+70 idi, güç puanları büyüdükçe görünmez oluyordu).
| Binek | Yük atı / Akıncı atı / Küheylan | Hız +3 / +6 / +10 kare/sa (kahramanın hızı 8) |

Karşılaştırma: kahramanın taban saldırı ve savunması 60, puan başına güç +15. Tam Efsanevi takım: saldırı +60,
savunma +155. Binek yalnızca kahraman en yavaş olduğunda işe yarar (tek başına maceralar, Akıncı/Gözcü ile seferler);
macera sayısını ve dolayısıyla kahramanın seviye atlamasını hızlandırır.

| Macera uzaklığı | Sıradan | Usta işi | Efsanevi |
|---|---|---|---|
| ≤ 3 kare | %80 | %18 | %2 |
| 4–5 kare | %60 | %32 | %8 |
| ≥ 6 kare | %40 | %42 | %18 |

Beklenti: macera başına ~0,3 eşya; 25 macerada ~7–8 eşya, ilk Efsanevi ~20–40. macerada.

## 3. Ekran (öneri)

- **Yeni sekme "Kahraman"**, Ordu'nun yanına (kısayol 5; Raporlar 6, Görevler 7, İstatistikler 8 olur).
  Kahraman kartı (ad, seviye, can, puanlar, diriltme, baskın savunması) Ordu sayfasından buraya taşınır. Ordu
  sayfasında yalnızca birlikler kalır (bir "Kahraman" bağlantısı ile).
- Solda kahramanın portresi ve çevresinde beş yuva (takılı eşyanın simgesi, derece çerçevesi). Sağda 12 kutulu
  çanta. Eşyaya tıklayınca altta ayrıntı: ad, derece, etki, şimdi takılıyla karşılaştırma (+/−), "Tak", "Çıkar",
  "Bozdur (+N her kaynak)".
- Eşya simgeleri: yuva başına bir SVG (portrelerle aynı tarz: kalın kontur, düz renk), derece çerçeve rengiyle
  ayrılır. Toplam 5 simge (gerekirse sonra derece başına ayrı çizim).
- Macera raporunda ve bildirimde "Bulunan eşya: Yatağan (Usta işi)". Sekmede yeni eşya rozeti.

## 4. Veri ve kod (öneri)

- `data/hero.json › items`: yuvalar, dereceler, eşya tanımları (ad, yuva, derece, etkiler), bulma olasılığı,
  uzaklığa göre derece tablosu, çanta boyutu, bozdurma bedelleri. Sayılar burada, kodda yok.
- `core/HeroItems` (saf): bulma (tohumlu üreteç: macera üreteci), tak/çıkar/bozdur, toplam etkiler. Kahraman
  değerleri (`Hero.attack/defense/speed`, can kaybı, iyileşme) eşya etkilerini ekler.
- Kayıt **v31**: oyuncuda `hero.items` (çanta) ve `hero.equipped` (yuva → eşya). Komutlar `equip_item`,
  `unequip_item`, `sell_item`.
- Testler: bulma oranları ve derece dağılımı, tak/çıkar kuralları, etkiler (savaş, hız, can kaybı), kayıt.

## 5. Uygulama adımları

1. Veri + çekirdek + kayıt v31 + testler.
2. Kahraman sekmesi (kartın taşınması), envanter ekranı, eşya simgeleri.
3. Raporlar/bildirimler, Nasıl Oynanır, belgeler.

## 6. Açık sorular (Görkem)

1. Sayılar (etkiler, %30 bulma, derece tablosu, çanta 12, bozdurma) uygun mu?
2. Kahraman sekmesi Ordu'nun yanında yeni sekme olsun mu (sekme numaraları kayar), yoksa Ordu sayfasında bir alt
   sekme mi?
3. Eşya takma yalnızca kahraman köydeyken mi, her zaman mı?
