# Gerçekçi görsel için kaynak araştırması (2026-12-18)

Görkem'in kararı (§2.3, §4.69): gerçekçi görünüm, hazır paket serbest. Bu belge seçenekleri, lisansları ve önerilen
ilk adımları toplar. Hiçbir şey indirilmedi; fiyatlar ve lisanslar araştırma anındaki ilanlardan, alırken yeniden
bakılmalı.

## Oyunun ihtiyacı (neyi arıyoruz)
- **Kamera:** ortografik izometrik, yakınlaştırma 10–60 m (varsayılan 30). Varsayılanda 1 m ≈ 36 piksel, 4 m'lik
  bina ~150 piksel; en yakında ~430 piksel. Bu yüzden 4K doku ve iç mekân gereksiz: bina başına **1K–2K doku**,
  **5–30 bin üçgen** yeter. Birinci şahıs oyunlar için yapılmış paketler (iç mekânlı, 4K) bizim için ağır.
- **Kapsam:** 4 medeniyet × ~21 bina × 3 aşama (seviyeye göre) ≈ 250 model; ayrıca sur, araziler (4 tür), harita
  kareleri, ağaçlar, kayalar, sokak dekoru. Elde 93 model sahnesi var (`scenes/models`).
- **Bütünlük:** dört medeniyet yan yana görünür (harita, çok oyunculu). Farklı satıcıların paketleri farklı ışık,
  doku yoğunluğu ve renk anlayışıyla gelir; karışınca "yama" görünür. Tek bir görsel dil şart.
- **Elde olanlar:** her medeniyetin bina çizimleri `art/gemini/<medeniyet>/binalar` (Osmanlı 38, Roma 18, Viking 17,
  Japon 49 dosya; aşamalı); Gemini'den denenmiş 4 Osmanlı 3B modeli `art/gemini3d/*.glb` (2026-12-10); bilgisayarda
  Blender 5.3 kurulu; ekran kartı AMD RX 6700.

## Lisanslar (Godot'da kullanılabilir mi)
- **Fab (Epic):** "Standard" lisanslı içerik herhangi bir motorda kullanılabilir; Epic'in kendi belgesi böyle söylüyor
  ([lisanslar](https://dev.epicgames.com/documentation/fab/licenses-and-pricing-in-fab),
  [forum](https://forums.unrealengine.com/t/can-i-use-assets-from-fab-for-godot-engine/2451166)). Bağlayıcı olan
  EULA ([fab.com/cla](https://www.fab.com/cla)). Dikkat: bazı ilanlar yalnızca Unreal biçiminde (.uasset) gelir;
  FBX/glTF kaynak dosyası olanlar seçilmeli.
- **Unity Asset Store:** standart EULA başka motorlarda kullanıma izin veriyor; "Restricted Asset" ve Unity'nin kendi
  yayınladığı (Companion License) paketler hariç ([Unity destek](https://support.unity.com/hc/en-us/articles/34387186019988-Can-I-use-assets-from-the-Asset-Store-with-other-engines),
  [EULA](https://unity.com/legal/as-terms)).
- **CGTrader / Superhive:** "Royalty Free" lisans oyunda kullanıma izin verir; ham dosyalar dağıtılamaz.
- **Poly Haven, ambientCG:** CC0, her kullanım serbest, atıf gerekmez ([Poly Haven lisans](https://polyhaven.com/license),
  [ambientCG](https://ambientcg.com)).
- **Yapay zekâ ile 3B (görüntüden model):** araca ve plana bağlı. Tripo'nun ücretsiz planı ticari kullanıma izin
  vermiyor, Pro ~20 $/ay ([Tripo](https://www.tripo3d.ai/game-development/image-to-3d-model-ai-with-automatic-pbr-texture-generation-for-realistic-games));
  Meshy'nin koşulları doğrudan sitesinden bakılmalı; açık model TRELLIS.2 (MIT) ve Hunyuan3D 2.1 (AB, İngiltere,
  Güney Kore hariç lisans) ([özet](https://app.cinevva.com/guides/ai-3d-model-generation-timeline-2026)). Açık
  modeller genelde NVIDIA (CUDA) ister; bizdeki kart AMD.

## Seçenekler

### A) Dokular: mevcut modellere gerçek malzeme (önerilen ilk adım)
- ambientCG / Poly Haven'dan CC0 dokular (taş, sıva, kerpiç, kiremit, ahşap, kaldırım, çimen, toprak, kum, kaya).
  Godot'nun **triplanar** eşlemesi UV istemez: kodla kurulan modellerin malzemelerine doğrudan uygulanabilir.
  Zemine (köy, araziler, harita) dokulu ve karışımlı arazi.
- **Kazanç:** en hızlı ve en büyük sıçrama; 93 modelin hepsi ve aşamaları korunur; dört medeniyet tek dokuluk setle
  bütün görünür; para yok.
- **Sınır:** biçimler hâlâ basit kutular; "gerçekçi" değil, "dokulu low-poly" olur.
- **Maliyet:** 1–3 gün. İndirme: ~15–25 doku × 1K (her biri birkaç MB; toplam ~50–150 MB), onayla.

### B) Hazır bina paketleri (medeniyet başına)
Bulunanlar (gerçekçi ya da gerçekçiye yakın, PBR):

| Medeniyet | Aday | Yer, fiyat |
|---|---|---|
| Osmanlı | Ottoman Middle East Oriental Historical House Pack (6 ev + cami, minare; Octagon Game Assets; dört paketlik "Oriental Istanbul Ottoman Architecture" demeti) | [Fab](https://www.fab.com/listings/62071deb-21f6-4068-aeac-467d205a9c14), [demet](https://forums.unrealengine.com/t/octagon-game-assets-oriental-istanbul-ottoman-architecture-bundle-pack/2840919) |
| Osmanlı | Ornate Mosque model pack (4K PBR) | [CGTrader](https://www.cgtrader.com/3d-models/architectural/other/ornate-mosque-model-pack), 45 $ |
| Roma | Roman Villa & Forum (25 parça: villa, sütunlu forum, tapınak, zafer takı) | [Fab](https://www.fab.com/listings/4d9f7651-b6cd-4cce-b8e3-5e605af350da) |
| Roma | Ancient Rome Environment Collection (2K PBR, düşük-orta poligon) | [CGTrader](https://www.cgtrader.com/3d-model-packs/ancient-rome-environment-collection), 89 $ |
| Viking | Viking Village Pack and Kit (salon, evler, gemi; PBR, .blend) | [CGTrader](https://www.cgtrader.com/3d-models/architectural/other/viking-village-pack-and-kit) |
| Viking | Authentic Longhouse (trim sheet, 4K) | [Fab](https://www.fab.com/listings/f85977cd-28e0-42ec-9bd6-c0c14710c31b) |
| Japon | Feudal Japan Megapack (400+ parça) | [Unity](https://marketplace.unity.com/packages/3d/environments/feudal-japan-megapack-273750), 129,99 $ |
| Japon | Feudal Japanese Village Environment | [CGTrader](https://cgtrader.com/3d-models/exterior/historic-exterior/feudal-japanese-village-environment), 109,99 $ |

- **Sorunlar:** dört farklı satıcı, dört farklı görsel dil; çoğu birinci şahıs ölçeğinde (iç mekân, 4K, ağır);
  bina listemizle birebir örtüşmüyor (Değirmen, Kiremithane, Dökümhane, Tabakhane, Aşhane, Hamam… ve her binanın 3
  aşaması yok): parçalardan yeniden kurmak (kitbash) gerekir. Bazı Fab ilanları yalnızca Unreal biçiminde.
- **Maliyet:** paketler ~300–700 $; uyarlama haftalar (ölçek, malzemeleri Godot'ya taşıma, aşamaları kurma, LOD).

### C) Yapay zekâ ile görüntüden 3B (Gemini çizimlerinden)
- Her binanın her aşamasının çizimi zaten var; Meshy / Tripo gibi bir araçla çizimden dokulu model üretilir.
- **Kazanç:** bina listemizle ve aşamalarla birebir; dört medeniyet çizimlerin tek elden çıkmış diliyle bütün;
  ölçek ve biçim çizimle uyumlu.
- **Sorunlar:** topoloji dağınık, doku modele "pişmiş" (ışıkla oynanamaz), yakında bozulabilir; temizlik ister
  (Blender). Görkem 3B modelleri Gemini Antigravity ile yapıyor (2026-12-18; ilk 4 Osmanlı denemesi
  `art/gemini3d`, 2026-12-10).
- **Maliyet:** ücretli plan ~20 $/ay, 1–2 ay; ~250 model × birkaç deneme; temizlik ve Godot'ya alma günler-haftalar.

### D) Blender'da modelleme (Claude, `bpy` ile)
- Blender 5.3 kurulu; bina başına gerçek geometri (saçak, kemer, kiremit sırası) + CC0 dokular, tek elden tek dil.
- **Kazanç:** tam kontrol, tutarlılık, performans bizim elimizde.
- **Sorun:** en çok emek ve token; 250 model uzun iş.

## Öneri
1. **Önce A:** CC0 dokular ve dokulu zemin (birkaç gün, para yok). Işık ayarlarıyla (§4.69) birlikte en büyük
   görünür sıçrama; sonraki her yolun da temeli (aynı doku seti B, C ve D'de de kullanılır).
2. **Sonra bir deneme binası:** Merkez Konak'ın 3 aşaması üç yoldan (C: Gemini çiziminden yapay zekâ; B: Osmanlı
   paketinden; D: Blender'da) oyunda yan yana; Görkem seçer, seçilen yol bütün binalara yayılır.
3. Ağaçlar ve kayalar için Poly Haven CC0 (tarama modeller ağır: azaltılmış sürümler) ya da düşük poligonlu ama
   dokulu alternatifler; deneme binasıyla birlikte bakılır.

Her indirmeden önce dosya, kaynak, boyut ve lisans için onay alınır.
