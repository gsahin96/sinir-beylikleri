# Turlu savaş (oyuncular arası) — tasarım taslağı

> Görkem'in isteği (2026-12-15): "Savaşlar ve kuşatmalar anlık olarak gerçekleşiyor. Gerçek hayatta böyle olmuyor;
> savaşlar ordu büyüklüklerine göre uzasın." Görkem'in seçimleri: **turlu savaş**, süre **kısa formül**,
> **yalnızca gerçek oyuncular arasında**, savaş sürerken **saldırı ve savunma destekleri katılabilir**, **tur
> aralarında saldıran çekilebilir ama çekilmek ordusunun bir kısmını daha kaybettirir**.
> **Onaylandı (Görkem, 2026-12-15):** "önerim" yazan sayılar olduğu gibi kabul edildi; **yapay zekâ oyuncularla
> savaşlar anlık kalır, yalnızca insan oyuncular arası turlu.**

## 1. Kapsam
- **Turlu:** bir oyuncunun **başka bir oyuncunun köyüne** yağma (ve Reis'le fetih) seferi; takım arkadaşlarının
  aynı köye gelen saldırıları ve ortak saldırı orduları. Yani çevrimiçi oyunda **insan oyuncular** arasındaki köy
  savaşları (saldıran da savunan da insan; yapay zekâ oyuncu taraflardan biriyse anlık).
- **Anlık kalır:** keşif (gözcü karşılaşması), eşkıya baskını, beylik orduları, oba / vaha / altın damarı / rakip
  beylik yağmaları, kahraman maceraları. Tek oyunculu oyun hiç değişmez.

## 2. Süre ve turlar
- Savaşın süresi (oyun saati, ÷ oyun hızı): **8 dk + 1,5 dk × √(küçük tarafın asker sayısı × 2, en çok iki tarafın toplamı)** (Görkem, 2026-12-18; önceden toplam: kalabalık köye gönderilen tek asker köyü saatlerce savaşa kilitliyordu), en çok
  **3 saat**. Kuşatmada (hedefte Sur var ya da saldıranda koçbaşı / mancınık) **× 1,5** (önerim).
- Tur sayısı (önerim): **≤ 50 asker 3 tur, ≤ 500 asker 4 tur, ≤ 2.000 asker 5 tur, daha fazlası 6 tur**. Turlar
  eşit aralıklı.
  Örnekler: 40'a 40 asker ≈ 21 oyun dakikası, 3 tur (×25 hızda ≈ 50 sn); 300'e 300 ≈ 45 dk, 4 tur (×25'te ≈ 1,8 dk);
  2.000'e 2.000 ≈ 1 sa 43 dk, 6 tur (×25'te ≈ 4 dk).
- Varış anında savaş başlar; **ilk tur hemen** (orduların ilk çarpışması), sonrakiler aralıklarla. Bir taraf
  tükenince savaş erken biter.

## 3. Bir turun hesabı (bugünkü formülle uyumlu)
- Her tur o anki iki ordunun gücüyle bugünkü savaş formülüne göre hesaplanır (saldırı, savunma, Sur, Silahhane,
  kahraman, hükümdar, medeniyet etkileri aynı).
- Turu kaybeden taraf kalan askerinin **1 / (kalan tur sayısı)** kadarını kaybeder; kazanan taraf bugünkü kayıp
  oranının (zayıf / güçlü)^1,5 kalan turlara yayılmış payını kaybeder.
- **Hiçbir şey değişmezse** (destek gelmez, çekilme olmaz) savaşın sonucu ve kayıplar **bugünkü anlık savaşla
  aynı** olur; yalnızca zamana yayılır. Ordular değişince (destek, çekilme, yeni eğitilen asker) her tur yeniden
  hesaplandığı için savaşın yönü dönebilir.
- **Koçbaşı** ilk turdan önce Suru yıkar (bugünkü gibi); **mancınık** savaş kazanılınca vurur; **ganimet,
  sadakat (Reis), fetih, kahraman canı ve deneyim** savaşın sonunda hesaplanır.

## 4. Savaş sürerken
- **Savunma desteği:** savunanın köyüne savaş sürerken varan destek birlikleri (takım arkadaşları) ve köyde yeni
  eğitilip teslim edilen askerler **bir sonraki turdan itibaren** savunmaya katılır.
- **Saldırı desteği:** savaş sürerken aynı köye varan başka bir yağma seferi (saldıranın kendisi ya da takım
  arkadaşları, ortak saldırı orduları) yeni savaş açmaz, **saldıran tarafa katılır** (bir sonraki turdan itibaren).
  Herkes kendi birliklerinin kayıplarını ve ganimetten payını alır (ganimet taşıma kapasitesine göre paylaşılır).
- **Geri çekilme:** saldıran taraftaki her oyuncu **tur aralarında** kendi ordusunu çekebilir: kalan askerlerinin
  **%20'sini** (önerim) daha kaybeder, ganimet almaz, kalan askerler eve döner. Saldıranların hepsi çekilirse savaş
  savunanın zaferiyle biter. Savunan çekilemez.
- **Görünüş:** haritada hedef karede savaş alanı (toz, çarpışan kılıçlar) ve tur sayacı; sağ panelde "Savaşta:
  tur 2 / 4 · sıradaki tur 0:35" ve iki tarafın kalan gücü; savunanda kırmızı şeritte "Köyünde savaş: tur 2 / 4";
  saldıranda seferin satırında "Geri çekil" düğmesi.
- **Rapor:** savaş bitince her katılana bir rapor; tur tur kayıplar ve katılanlar (kim hangi turda katıldı/çekildi).

## 5. Uygulama notları (Claude için)
- Yeni durum `Battle` (dünyada `s.battles`): hedef köy, saldıran gruplar (sahip, birlikler, kahraman, hükümdarlar,
  koçbaşı/mancınık), savunan katkılar, tur sayısı, sıradaki tur anı, tur geçmişi. Kayıt sürümü artar (v51).
- `Pvp.arrive`: hedefte savaş yoksa savaş açar ve ilk turu oynar; varsa saldırana katılır. `Simulation`: sıradaki
  tur anı olay olur. Destek varışı (`Support.arrive`) ve eğitim teslimi savunan tarafa yansır.
- Komut `retreat {battle_id}`. Sunucu görüntüsünde savaşlar herkese görünür (birlik sayıları yalnızca taraflara).
- Testler: değişiklik yokken turlu sonucun anlık sonuçla aynı olduğu; desteğin savaşı çevirdiği; çekilme kaybı;
  kayıt; sunucuda iki istemciyle uçtan uca (`tools/net_pvp_smoke.gd` genişletilir).
