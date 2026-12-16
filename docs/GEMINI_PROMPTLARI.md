# Gemini promptları: medeniyet görselleri

Tasarım: `docs/TASARIM_MEDENIYET.md`. Promptlar İngilizce: resim üreticileri İngilizce talimatlara daha sadık
kalıyor. Açıklamalar Türkçe.

## DURUM (son güncelleme 2026-12-13 gece: §15.4 A grubu (24) ve B grubunun ilk 9'u (Sığınak, Değirmen, Hızarhane) oyunda; **sıradaki: B grubunun kalan 15'i**; yeni: §18 ağaç, çalı, kaya dekoru, 16 resim; §19 zemin dokuları, 16 resim; 2026-12-14: §20 Kuşatma Atölyesi, 6 bina resmi + isteğe bağlı 16 makine resmi)

**Dosyalar (2026-12-13'ten beri):** `art/gemini/` medeniyet ve türe göre klasörlü (`art/gemini/OKU.txt`). Yeni resmi
köke de kaydedebilirsin; ben adlandırıp yerine taşırım. Bu belgedeki `art/gemini/<ad>` yolları dosya adını söyler.

**Gemini için (bu bölümü her yeni sohbette ilk mesajla birlikte gönder):**

```
STATUS OF THE IMAGES — read before generating anything:
- Files marked ✅ are DONE and already used in the game. Do NOT generate them again.
- Files marked ☑️ are received and approved (waiting for the rest of their set). Do NOT generate them again.
- Files marked ➖ are no longer needed. Skip them.
- Generate ONLY files marked ⏳, keeping exactly the same style as the approved images.
Already done: EVERYTHING in this file — 13 full-body unit figures (6 Ottoman, 7 Roman incl. the tribune), 14
unit/hero portraits (7 Ottoman, 7 Roman), 5 NPC portraits and 5 NPC full-body figures, both civilization emblems and
all 16 Roman and all 16 Ottoman building references. harita_roma is NOT needed.
Section 6 hero equipment-layer test is done (kahraman_roma_taban, kahraman_roma_zirh_2, kahraman_roma_migfer_3).
Section 7, the full hero equipment set (both bases, 32 items, 4 mounts), is DONE too.
Section 8, the 16 Ottoman building references (bina_osm_*), is DONE too.
Section 9 is DONE for all 15 Ottoman buildings, the town wall and both moving parts (bina_osm_*_temiz, parca_osm_*).
Section 10, the Ottoman city view (sehir_osm), is DONE.
Sections 11 and 12 are DONE too (mosque, temple, town houses, palaces, janissary, praetorian, eight rulers).
Section 13.2 (all 17 Viking buildings) is DONE too.
Section 14: all 16 field tiles are DONE and used in the game (do not redraw unless asked).
Section 15, Feudal Japan: DONE are portre/figur for all 7 units (japon_mizrakci, japon_gozcu, japon_kilic,
japon_akinci, japon_gocer, japon_subasi, japon_yeniceri), portre_japon_hero, amblem_japon and the 4 ruler portraits.
All Japanese images received (2026-12-12; buildings came as single images, not three stages). Never draw a rising-sun
flag, no text or kanji.
Section 15.3: the missing upgrade stages of the Japanese buildings, ONE stage per image, each drawn from the attached
earlier Japanese building image with exactly the same plot size and camera. Group 1 (Gosho, Terakoya, Dojo, Umaya,
Kawara-gama, Tenshu) and group 2 (the other 10 buildings) are DONE, but they were drawn far too small (tiny doors,
crowded compounds). Section 15.4 is NEW and WAITING (⏳): all 16 Japanese buildings again, three stages each, at the
same human scale as the Ottoman buildings (doors 2 m, storeys 3 m, few big buildings per plot). Group A of 15.4
(Tenshu, Kura, Kome-gura, Dojo, Ichiba, Terakoya, Jinja, Gosho) is DONE; in group B, Kakushi-gura, Suisha and Kobiki-ba are DONE; the other 5 buildings (Kawara-gama, Tatara, Sento, Umaya,
Bugu-gura) are WAITING.
Section 16, the four governor portraits, is DONE.
Section 18 (scenery sprite sheets: trees, bushes, rocks) is NEW and WAITING (⏳).
Section 19 (seamless ground textures: grass, roads, fields, water, streets) is NEW and WAITING (⏳).
```

| İşaret | Anlamı |
|---|---|
| ✅ | oyunda kullanılıyor (yeniden üretme) |
| ☑️ | alındı ve beğenildi; setinin geri kalanı gelince oyuna girecek (yeniden üretme) |
| ⏳ | bekleniyor |
| ➖ | gerek kalmadı |

- **Tam boy çizimler:** 13 / 13 ✅ (Osmanlı 6, Roma 7). Roma kahramanının (Tribunus) tam boy çizimi alındı; kahraman
  sekmesindeki çizim teçhizata göre katmanlı olduğu için şimdilik kullanılmıyor.
- **Portreler:** 19 / 19 ✅ (Osmanlı 7, Roma 7, NPC 5; kahraman portresi oyuncunun medeniyetine göre).
- **NPC tam boy çizimleri:** 5 / 5 ✅.
- **Amblemler:** 2 / 2 ✅ (medeniyet seçicide: düğmelerde küçük, tanıtımın yanında büyük).
- **Kahraman teçhizat katmanları:** 38 / 38 ✅ (2026-12-10): iki taban, 32 eşya, 4 binek oyunda (Kahraman
  sekmesi). Deneme notu: Gemini düzenlemede figürü hiç kaydırmadı (0 px),
  eşya dışında fark yalnızca JPEG gürültüsü; `tools/kahraman_katman.py` eşyayı farktan kesiyor, zırh + miğfer
  üst üste kusursuz. Bütün setin promptları §7'de.
- **İnsansız temiz çizimler (§9):** 16 / 16 ✅ + 2 parça ✅ (2026-12-11): Sur dışındaki 15 Osmanlı binası köyde 2B.
- **Şehir görünümü (§10):** ✅ `sehir_osm` (2026-12-11): köyün şehir görünümüne örnek oldu (taş sokaklar, meydan,
  servi; CLAUDE.md §4.38).
- **§12 Saray, Yeniçeri/Praetorianus, hükümdar portreleri:** ✅ (2026-12-11): Osmanlı Sarayı köyde 2B, Palatium 3B + arayüz resmi; birlik portre/çizimleri ve 8 hükümdar portresi oyunda.
- **§11 Cami / Templum / mahalle evleri:** ✅ (2026-12-11): Cami köyde 2B, Templum 3B + arayüz resmi; mahalle evleri köyde.
- **§13 Vikingler:** ✅ 7 birlik portre + tam boy, Bey portresi, amblem ve §13.1 Bey'in tabanı + 16 eşya oyunda
  (2026-12-11); ✅ 4 hükümdar portresi oyunda; ✅ §13.2 17 Viking binasının hepsi köyde 2B (2026-12-11).
- **§15 Feodal Japonya:** ✅ 5 birliğin (Ashigaru, Shinobi, Samuray, Kiba Musha, Kaitakusha) portre + tam boy çizimi
  oyunda (2026-12-11 gece); ⏳ Daikan ve Hatamoto, Bushō portresi, amblem, 4 hükümdar portresi; ✅ §15.1 Bushō'nun
  tabanı + 16 eşya (2026-12-12); ☑️ §15.2 binalar geldi ama tek aşama (her binanın üç aşamasında aynı çizim; Elçilik
  çizimi kullanılmadı, Konak'ın tek katlı çizimi `bina_japon_konak_tek_katli_yedek`; zemin lekeli kâğıt:
  `bina_resimleri.py --paper --single`). ⏳ **§15.3 eksik aşamalar** (2026-12-13): var olan çizim aşama 2 sayılır,
  her bina için aşama 1 ve 3 isteniyor (Konak'ta yalnızca aşama 2). ✅ 1. grup (Saray, Medrese, Kışla, Ahır,
  Kiremithane, Konak; 11 resim) ve ✅ 2. grup (Depo, Ambar, Pazar, Sığınak, Değirmen, Hızarhane, Dökümhane, Hamam,
  Silahhane, İbadethane; 20 resim) oyunda (2026-12-13 gece). ⏳ İsteğe bağlı: Saray ve Medrese aşama 3 daha yüksek.
- **§14 Araziler:** ☑️ 10 / 16 alındı (Kil Ocağı 0–3, Demir Madeni 0–3, Tarla 2–3; altıgen); ⏳ Ormanlık 0–3 ve Tarla 0–1
  kare blok çizildi, altıgen olarak yeniden (§14.4). Not: Gemini şablonun boyutunu ve yerini korumadı (bloklar şablondan
  ~%10–30 büyük, kalınlıkları farklı); her resim tek tek ölçülüp ölçeklenecek.
- **Osmanlı bina referansları:** 16 / 16 ✅ (2026-12-10; §8). Arayüzde aşama resmi olarak kullanılıyor (seçim
  paneli, Genel Bakış › GÖRÜNÜM; `assets/buildings/osmanli/`). 16 binanın 3B low-poly modeli de bu çizimlere
  bakılarak yenilendi (2026-12-10).
- **Roma bina referansları:** 16 / 16 ✅. Hepsi arayüzde aşama resmi olarak kullanılıyor ve hepsinin 3B low-poly
  Roma modeli bu resimlere bakılarak yazıldı.
- **Notlar:** Eques kare resimde küçük çizilmişti, kırpıldı (sorun değil). Explorator tarifteki deri başlık yerine
  miğferli geldi; kabul edildi. Triarius ve Eques portreleri birbirine çok benziyor (ikisi de sorguçlu tunç miğfer,
  zincir zırh); kabul edildi, istenirse Eques'e pelerin/at yelesi ayrıntısıyla yeniden yaptırılabilir.

## 0. Nasıl çalışalım

**Önce stil denemesi (3 resim):** aşağıdaki stil mesajlarıyla yalnızca şunları yaptır:
`portre_osm_mizrakci`, `portre_roma_mizrakci`, `bina_roma_konak`. Bunları bana ver. Boyut, kontur ve zemin
uygunsa ve tarzı beğenirsen gerisine geç. Sonradan her şeyi yeniden yaptırmak zor olur.

**İki ayrı Gemini sohbeti aç:**
- **Sohbet A: karakterler** (portreler, tam boy çizimler, amblemler). Önce §1'deki stil mesajını gönder, sonra
  promptları teker teker gönder.
- **Sohbet B: binalar** (3B referans). Önce §4'teki stil mesajını gönder.

**İnternetten bulduğun resimleri Gemini'ye yükleme.** Çoğu lisanslı eser (Shutterstock, sanatçı imzası) veya
başka bir oyundan; tarzı kelimelerle tarif ediyoruz. Örnek olarak yalnızca Gemini'nin kendi ürettiği ve beğendiğin
resimleri kullan.

**Tutarlılık için:**
- İlk beğendiğin portreyi sonraki her portre promptuna ekle ve başına şunu yaz:
  `Match the style of the attached image exactly.` Tam boy çizimlerde ve binalarda da aynısını yap.
- Gemini kuralları unutursa (yazı ekler, çerçeve koyar, zemini değiştirirse) şunu yaz:
  `Same image, but follow the style rules: no text, no frame, flat magenta background.`
  Gerekirse stil mesajını yeniden gönder.

**Kaydetme:** dosyaları `C:\Users\gsahi\Documents\beylikler\art\gemini\` klasörüne, aşağıdaki adlarla PNG olarak
kaydet. Bu klasörü Godot görmez (`.gdignore`). Küçültme, zemini silme ve oyuna koyma işi bende.

| Tür | En-boy | Zemin | Kaç tane |
|---|---|---|---|
| Portre (baş ve omuzlar) | 1:1 kare | basit manzara (gökyüzü + tepe) | 7 Osmanlı + 7 Roma + 5 NPC = 19 |
| Tam boy çizim | 2:3 dikey | düz magenta `#FF00FF` | 6 Osmanlı + 6 Roma + 5 NPC = 17 |
| Medeniyet amblemi | 1:1 kare | düz magenta `#FF00FF` | 2 |
| Bina referansı (3 aşama yan yana) | 3:2 yatay | düz açık gri | 16 + 1 harita karesi = 17 |

Neden magenta zemin: oyunda çizimin arkası saydam olmalı. Gemini saydam PNG'yi güvenilir veremiyor. Düz magentayı
temizce silebiliyorum. Yeşil olmaz, çünkü Gözcü'nün kaftanı yeşil.

---

## 1. Sohbet A: stil mesajı (ilk mesaj olarak gönder)

```
You will make character art for a medieval/ancient strategy game. Every image in this conversation must follow these rules exactly:

STYLE
- Classic historical military encyclopedia color plate illustration (in the tradition of Osprey Publishing uniform plates), rendered in rich traditional hand-painted gouache and fine brushwork.
- Semi-realistic, grounded historical painting: smooth tonal modeling with crisp specular glints on hammered steel, bronze, brass rivets, and leather; subtle battle wear, scratches, and natural patina on armor plates, wood, and painted shields; realistic fabric folds and wool/linen texture.
- Fine, restrained dark structural contours that blend naturally into the painted form — NO thick cartoon black outlines, NO flat vector clip-art, NO glossy 3D CGI render, NO modern fantasy exaggeration, NO anime or chibi look.
- Authentic, weathered, battle-hardened adult faces with realistic skin tones, stern and dignified expressions, natural realistic anatomy and proportions (about 7.5 heads tall), standing upright and poised like a museum costume reference figure.
- Earthy, historically authentic pigment palette: weathered steel grey, aged bronze and brass gold, deep madder/crimson red, dark worn leather brown, muted ochre, forest green, deep indigo blue, unbleached linen.
- Clear silhouette and strong value contrast so the character and signature gear remain instantly readable even when displayed small in a game UI.
- Natural daylight coming from the upper left in every image, casting coherent form shadows.

ALWAYS
- No text, letters, numbers, inscriptions on shields or banners, logos, artist signatures, watermarks, borders or frames anywhere.
- One character per image, centered.
- Historically authentic clothing, armor, and weapons with crisp, readable silhouette.

I will tell you the format (portrait, full body or emblem) and the subject in each message.
```

### 1.1 Portre biçimi (her portre promptunun başına bu satır gelir)

```
FORMAT: square 1:1 image. Head-and-shoulders bust, the character turned three-quarters to the right and looking steadily slightly toward the viewer; head in the upper middle, shoulders cut by the bottom edge. Background: a softly painted, understated historical landscape in gouache filling the whole square — pale blue sky (#A9D3E8) with soft painted white clouds, and rolling green hills (#7FA35B) across the lower third, slightly muted so the character pops clearly. Nothing else in the background.
```

**NPC portrelerinde zemin farklı** (eşkıyalar ve hayvanlar ormanda):

```
FORMAT: square 1:1 image. Head-and-shoulders bust (for animals: head and neck), turned three-quarters to the right. Background: a softly painted dark forest at dusk in gouache filling the whole square — grey-blue sky (#6E7F8F), dark green rolling hills (#2F4A35) and muted pine silhouettes (#1E3326). Nothing else in the background.
```

### 1.2 Tam boy biçimi (her tam boy promptunun başına bu satır gelir)

```
FORMAT: portrait 2:3 image. Full-body standing historical plate figure, three-quarter view facing right, the whole character inside the frame with a small clean margin; feet resting on an invisible ground line near the bottom (about 6% above the bottom edge). Background: completely flat solid magenta (#FF00FF) — strictly NO painted ground patch, NO dirt or grass under feet, NO drop shadow, NO vignette, NO gradient, NO other color. The character itself must not contain any magenta or pink.
```

---

## 2. Karakterler: Osmanlı (yeniden çizim)

Her konu için iki resim yap: portre (§1.1 + konu) ve tam boy (§1.2 + konu). Kahramanın yalnızca portresi yapılır
(tam boy çizimi teçhizata göre katmanlı: §6).

| Dosya adı (portre / tam boy) | Konu (FORMAT satırından sonra yapıştır) |
|---|---|
| ✅ `portre_osm_mizrakci` / ✅ `figur_osm_mizrakci` | `SUBJECT: Ottoman frontier spearman (defensive infantry). Pointed steel helmet with mail aventail, red kaftan over mail, round shield with a red-and-gold spiral pattern, long spear held upright. Clean-shaven young man, alert expression.` |
| ✅ `portre_osm_gozcu` / ✅ `figur_osm_gozcu` | `SUBJECT: Ottoman scout. Soft felt cap (börk), green kaftan, light leather belt with pouches, short composite bow on his back; one hand raised to his brow, shading his eyes as he looks into the distance. Thin moustache, lean build.` |
| ✅ `portre_osm_kilic` / ✅ `figur_osm_kilic` | `SUBJECT: Ottoman swordmaster (elite infantry). Turban-wrapped steel helmet, scale armor over a blue kaftan, curved sword (pala) raised, small round shield. Full dark beard, fierce look.` |
| ✅ `portre_osm_akinci` / ✅ `figur_osm_akinci` | `SUBJECT: Ottoman akıncı light cavalryman on horseback. Fur kalpak hat, orange kaftan, composite bow in hand and a quiver at the hip, riding a bay (reddish-brown) horse with simple red saddle cloth. Moustache, confident grin. For the full-body image show the whole horse and rider.` |
| ✅ `portre_osm_gocer` / ✅ `figur_osm_gocer` | `SUBJECT: Turkmen settler who founds new villages. Tall felt hat, thick woolen cloak over plain clothes, a travel bundle tied to a wooden staff over his shoulder. Older man with a grey beard, kind but tough face.` |
| ✅ `portre_osm_subasi` / ✅ `figur_osm_subasi` | `SUBJECT: Ottoman subaşı (governor-commander who conquers towns). Large white turban (kavuk), purple kaftan with a fur collar, golden sash, a heavy mace (gürz) resting on his shoulder. Middle-aged, trimmed beard, stern authority.` |
| ✅ `portre_osm_hero` | `SUBJECT: the player's hero, a young Turkish bey (lord). Pointed steel helmet with a feather plume, mail shirt under a rich blue kaftan with gold trim, a red cape over one shoulder. Short dark beard, noble and determined face.` |

## 3. Karakterler: Roma ve ortak NPC'ler

| Dosya adı (portre / tam boy) | Konu |
|---|---|
| ✅ `portre_roma_mizrakci` / ✅ `figur_roma_mizrakci` | `SUBJECT: Roman triarius, a veteran spearman (defensive infantry) of the Republic. Bronze Montefortino helmet with a short black plume, mail shirt (lorica hamata) over a red tunic, large oval red shield with a gold rim, long thrusting spear held upright. Weathered middle-aged face, clean-shaven.` |
| ✅ `portre_roma_gozcu` / ✅ `figur_roma_gozcu` | `SUBJECT: Roman explorator (scout). Light brown leather cap, short brown cloak pinned at the shoulder, plain tunic, belt with a small knife, a short bow on his back; one hand raised to his brow, shading his eyes as he looks into the distance. Young, lean, sharp eyes.` |
| ✅ `portre_roma_kilic` / ✅ `figur_roma_kilic` | `SUBJECT: Roman legionary of the early Empire. Imperial Gallic helmet with a red transverse crest, segmented plate armor (lorica segmentata), red tunic, large curved rectangular red shield (scutum) with gold wings-and-lightning pattern, short sword (gladius) raised. Clean-shaven, determined.` |
| ✅ `portre_roma_akinci` / ✅ `figur_roma_akinci` | `SUBJECT: Roman cavalryman (eques). Bronze cavalry helmet with cheek guards, mail shirt, red cloak, flat oval shield, a spear in hand, riding a dark brown horse with a red saddle cloth. For the full-body image show the whole horse and rider.` |
| ✅ `portre_roma_gocer` / ✅ `figur_roma_gocer` | `SUBJECT: Roman colonus, a settler who founds new towns. Simple wool tunic and hooded travel cloak (paenula), a bundle tied to a wooden staff over his shoulder, sandals. Older man with a grey beard, kind but tough face.` |
| ✅ `portre_roma_subasi` / ✅ `figur_roma_subasi` | `SUBJECT: Roman legatus (commander who conquers towns). Polished bronze muscle cuirass, leather pteruges, large red general's cloak (paludamentum), crested helmet held under one arm, a short sword at the hip. Middle-aged, short grey hair, stern authority.` |
| ✅ `portre_roma_hero` | `SUBJECT: the player's hero, a young Roman tribune. Bronze helmet with a tall red horsehair crest, muscle cuirass with gold trim, red cloak over one shoulder. Clean-shaven, short dark hair, noble and determined face.` |
| ✅ `portre_eskiya` / ✅ `figur_eskiya` | `SUBJECT: a highway bandit. Patterned head scarf (yemeni), cloth mask over the lower face, patched brown vest, curved short sword (yatağan) in hand. Menacing eyes.` |
| ✅ `portre_okcu` / ✅ `figur_okcu` | `SUBJECT: a bandit archer. Dark hooded cloak, leather bracers, a quiver of arrows on the hip, a bow with an arrow nocked. Face half in the hood's shadow.` |
| ✅ `portre_kurt` / ✅ `figur_kurt` | `SUBJECT: a grey wolf, snarling, ears back. For the full-body image show the whole wolf standing in side view facing right.` |
| ✅ `portre_domuz` / ✅ `figur_domuz` | `SUBJECT: a wild boar with tusks, bristly dark brown fur. For the full-body image show the whole boar in side view facing right.` |
| ✅ `portre_ayi` / ✅ `figur_ayi` | `SUBJECT: a brown bear, roaring. For the full-body image show the bear standing up on its hind legs, front paws raised.` |

### 3.1 Medeniyet amblemleri (kurulum ekranındaki medeniyet seçimi için)

Biçim satırı:

```
FORMAT: square 1:1 image. A single heraldic emblem centered, filling about 80% of the square. Background: completely flat solid magenta (#FF00FF), no shadow. The emblem must not contain any magenta or pink.
```

| Dosya adı | Konu |
|---|---|
| ✅ `amblem_osm` | `SUBJECT: Ottoman frontier emblem: a horsetail standard (tuğ) with a golden finial, crossed behind a red war banner with a simple golden crescent, on a round blue (#1F4E9C) shield with a gold rim.` |
| ✅ `amblem_roma` | `SUBJECT: Roman legion emblem: a golden eagle (aquila) with spread wings on top of a standard pole, in front of a red (#9B1B1B) square banner (vexillum) with a gold fringe and golden laurel wreath. No letters.` |

---

## 4. Sohbet B: bina stili (ilk mesaj olarak gönder)

Bu resimler oyuna girmez. Ben oyundaki low-poly modelleri bunlara bakarak kodla kuracağım. Bu yüzden önemli olan
şunlar: biçim, oranlar, renkler ve üç aşamanın birbirinden farkı. Ayrıntı değil.

```
You will make 3D reference images for the buildings of a low-poly strategy game. Every image in this conversation must follow these rules exactly:

STYLE
- Clean low-poly 3D look: simple geometric shapes (boxes, prisms, cylinders with few sides, simple domes), flat-shaded faces, solid colors. NO textures, no surface noise, no fine ornament, no grass blades — like a tidy low-poly diorama.
- Soft daylight from the upper left, gentle shadows only directly under objects.

CAMERA
- Orthographic isometric view: looking down at 30 degrees, rotated 45 degrees so one corner of each plot points toward the viewer.
- Entrances, doors and windows are on the two faces that face the viewer.

LAYOUT
- One wide 3:2 image showing the SAME building in three upgrade stages side by side, left to right: stage 1 (small, humble), stage 2 (medium), stage 3 (large, grand).
- All three at the same scale. Each stands on its own identical flat square plot of pale sandstone (#CDBB94), 4 by 4 meters, slightly raised. Stage 3 fills its whole plot; stage 1 uses clearly less of it.
- One tiny villager (1.7 m tall) in a plain tunic stands next to each stage for scale.
- Background: plain flat light grey (#DDDDDD), nothing else.
- No text, labels, numbers, logos or watermarks.

PALETTE (Classical Rome)
- marble / travertine cream #E8DFC8, warm stone #C8B48A, dark stone #8F7F66
- terracotta roof tiles #B5532E, red brick #A0472F, ochre plaster #D9A65A
- Roman red #9B1B1B, gold #C9A227, bronze #8C6A3A
- dark timber #6B4A2E, cypress green #3E5B3A, water #4F8FB8

I will name the building and describe the three stages in each message.
```

## 5. Roma binaları

Her mesaj: `BUILDING: … STAGE 1: … STAGE 2: … STAGE 3: …` (aşağıdaki satırı olduğu gibi gönder).

| Dosya adı | Prompt |
|---|---|
| ✅ `bina_roma_konak` | `BUILDING: Forum, the Roman town centre. STAGE 1: a small Roman villa (domus) — ochre plaster walls, terracotta tile roof, a columned entrance porch, a tiny courtyard. STAGE 2: a small forum — a basilica hall with a tiled gable roof and a row of columns in front, a paved square with a statue on a pedestal. STAGE 3: a grand forum — a temple on a high podium with six front columns and a triangular pediment, colonnades around a paved square, a bronze statue, red banners.` |
| ✅ `bina_roma_depo` | `BUILDING: Horreum, the warehouse for timber, clay and iron. STAGE 1: an open timber shed with a tiled roof, logs and stacked bricks under it. STAGE 2: a long stone warehouse with a tiled roof, one arched doorway, crates and amphorae outside. STAGE 3: a two-storey brick warehouse with a row of arched doorways, a wooden loading crane, stacked goods.` |
| ✅ `bina_roma_ambar` | `BUILDING: Granarium, the grain store. STAGE 1: a small timber granary raised on short stone stilts, a ladder, grain sacks. STAGE 2: a stone granary on a raised floor with buttresses along its sides and small vent openings. STAGE 3: a large buttressed stone granary with a row of vents, a loading ramp, carts of grain sacks.` |
| ✅ `bina_roma_kisla` | `BUILDING: Castra, the barracks where infantry trains. STAGE 1: a training camp — two leather tents in neat rows, a wooden practice post, a standard pole. STAGE 2: a small fort with a timber palisade and a wooden gate tower, tents inside, a training post. STAGE 3: a stone fort with square corner towers, a gatehouse, long tiled barrack blocks inside, a red banner over the gate.` |
| ✅ `bina_roma_sur` | `BUILDING: Murus, the town wall. Show a short straight wall segment with one corner tower and part of a gate. STAGE 1: an earth bank topped by a sharpened timber palisade, a wooden watchtower. STAGE 2: a crenellated stone wall with a square stone tower. STAGE 3: a tall crenellated stone wall with a round tower with a tiled conical roof, an arched stone gate with red banners.` |
| ✅ `bina_roma_pazar` | `BUILDING: Macellum, the market. STAGE 1: a few wooden market stalls with striped red and cream awnings, baskets of goods. STAGE 2: a square courtyard surrounded by a tiled colonnade with shop openings, stalls in the middle. STAGE 3: a grand macellum — colonnaded courtyard with a round domed pavilion (tholos) and a fountain in the centre, shops all around.` |
| ✅ `bina_roma_siginak` | `BUILDING: Cryptoporticus, the hidden cellar where goods are kept safe from raiders. STAGE 1: a small grassy mound with a wooden trapdoor. STAGE 2: a mound with a stone-framed stairway leading down to a door. STAGE 3: a larger mound with an arched stone entrance, a row of small arched vents, a small stone shrine on top.` |
| ✅ `bina_roma_degirmen` | `BUILDING: Pistrinum, the mill and bakery. STAGE 1: an hourglass-shaped stone grain mill turned by a donkey walking in a circle, under an open timber roof. STAGE 2: a small bakery building with a domed bread oven and a chimney, the donkey mill beside it. STAGE 3: a watermill — a stone mill house with a large wooden water wheel and a small water channel, sacks of flour.` |
| ✅ `bina_roma_hizarhane` | `BUILDING: Serraria, the sawmill. STAGE 1: two workers' sawhorse with a big hand saw under a timber lean-to, piles of logs. STAGE 2: a water-powered sawmill like the one at Hierapolis — a water wheel driving a frame saw inside an open stone-and-timber shed, a small channel. STAGE 3: a larger sawmill workshop with the water wheel, stacks of planks, a crane for logs.` |
| ✅ `bina_roma_kiremithane` | `BUILDING: Figlina, the brick and tile works. STAGE 1: a small domed clay kiln with a fire opening, a pile of clay. STAGE 2: the kiln plus an open drying shed with rows of tiles and bricks on racks. STAGE 3: two kilns, a tall chimney, a drying shed, stacks of red roof tiles and amphorae.` |
| ✅ `bina_roma_dokumhane` | `BUILDING: Fabrica, the iron foundry. STAGE 1: an open forge with a stone hearth, an anvil and bellows under a timber roof. STAGE 2: a stone smithy with an arched front glowing with embers, a short chimney. STAGE 3: a large foundry with a tall stone furnace tower, a chimney, ingots and tools stacked outside.` |
| ✅ `bina_roma_hamam` | `BUILDING: Thermae, the bathhouse where wounded soldiers recover. STAGE 1: a small bathhouse with a tiled roof and a chimney for the furnace. STAGE 2: a bathhouse with a large dome over the hot room, smaller vaulted rooms, a columned entrance. STAGE 3: grand baths — a big central dome, two smaller domes, a colonnaded courtyard with an open-air pool.` |
| ✅ `bina_roma_ahir` | `BUILDING: Stabulum, the stable where cavalry trains. STAGE 1: an open timber stable with one horse and a hay pile. STAGE 2: a stable with a fenced paddock, two horses. STAGE 3: a long stone stable with a tiled roof, a hayloft, a fenced paddock, three horses.` |
| ✅ `bina_roma_silahhane` | `BUILDING: Armamentarium, the armory where equipment is upgraded. STAGE 1: a small workshop with an anvil, racks of spears and shields under a tiled lean-to. STAGE 2: a stone armory with red rectangular shields hung on the wall and spears in racks. STAGE 3: a fortified armory with a square tower, arched doors, displays of armor, a red banner.` |
| ✅ `bina_roma_elcilik` | `BUILDING: Curia, the council house for diplomacy and alliances. STAGE 1: a small hall with a tiled gable roof and two banners at the door. STAGE 2: a hall with a columned porch and a triangular pediment, three banners, a low courtyard wall. STAGE 3: a grand curia with tall bronze doors, a wide stair, a portico, a row of colourful banners and a small fountain.` |
| ✅ `bina_roma_medrese` | `BUILDING: Bibliotheca, the library and school where research is done. STAGE 1: a small reading hall with a columned porch and a few scroll shelves visible through the door. STAGE 2: a two-storey library with columns on both levels and a courtyard with a fountain. STAGE 3: a monumental library facade inspired by the Library of Celsus at Ephesus — two storeys of paired columns, statues in niches, a wide stair.` |

### 5.1 Haritada Roma şehri (tek resim)

```
BUILDING: Roman settlements on the world map. Instead of three stages, show three square ground tiles (4 by 4 meters, grassy green #7FA35B) side by side: TILE 1: a small Roman village — a low stone wall ring, a small villa, three tiled houses, a red banner. TILE 2: a rival Roman town, small — a timber palisade with wooden watchtowers, a few houses, red banners on the towers. TILE 3: a rival Roman city, large — crenellated stone walls with round towers, a small temple with columns, tiled houses, an aqueduct arch, red and gold banners.
```

Dosya adı: `harita_roma`. ➖ Gerek kalmadı: haritadaki Roma şehri ve Roma köyü kodla yapıldı (2026-12-09).


---

## 6. Kahraman teçhizat katmanları: DENEME (Roma, 3 resim)

**Amaç:** Kahraman sekmesindeki tam boy figür, takılı eşyalara göre katman katman giydirilecek. Önce teçhizatsız
taban figür çizilir. Her eşya resmi, **taban resmin düzenlenmesiyle** yapılır: aynı resim, yalnızca o eşya eklenmiş.
Ben her eşya resmini tabanla karşılaştırıp yalnızca eşyayı kesip saydam katman yapacağım. Bu yüzden eşya resimlerinde
pozun, yüzün, boyutun ve konumun **hiç değişmemesi** çok önemli.

Bu deneme 3 resim: taban + bir zırh + bir miğfer. Kesme işe yararsa bütün set (iki medeniyet, 4 yuva × 4 nadirlik)
aynı yolla yapılır. Yaramazsa her nadirlik için tam giyinmiş tek figür yoluna geçeriz.

**Nasıl gönderilir (Sohbet A'da, §1 stil mesajından sonra):**
1. `kahraman_roma_taban`: §1.2 tam boy biçimi + aşağıdaki taban konusu. Beğenene kadar yeniden yaptırabilirsin.
   Beğendiğin taban resim bundan sonra bütün eşyaların ortak temelidir, değişmez.
2. `kahraman_roma_zirh_2`: beğendiğin **taban resmi ekle** ve aşağıdaki DÜZENLEME mesajını gönder.
3. `kahraman_roma_migfer_3`: yine **taban resmi ekle** (zırhlı resmi değil!) ve DÜZENLEME mesajını gönder.

Her eşya resmini taban resimle yan yana koyup bak: figür kaymış, büyümüş, yüzü değişmişse
`The figure moved or changed. Redo it: the result must be pixel-identical to the attached image except the added item.`
yaz. Dosyaları `art/gemini/` klasörüne bu adlarla kaydet.

### 6.1 Taban figür (§1.2 tam boy biçiminden sonra yapıştır)

| Dosya adı | Konu |
|---|---|
| ✅ `kahraman_roma_taban` | `SUBJECT: the player's hero, a young Roman tribune, as a BASE FIGURE with NO equipment: only a plain short-sleeved off-white linen tunic belted with a simple leather belt, bare arms and bare lower legs, simple leather sandals. NO armor, NO helmet, NO cloak, NO weapon, NO shield. Clean-shaven, short dark hair, athletic build, noble and determined face (the same man as the tribune portrait). POSE (very important, every piece of equipment will later be added onto this exact pose): standing upright in three-quarter view facing right, feet a little apart, weight on both legs; his right arm hangs slightly away from the body with the right hand closed in a loose fist at hip height, knuckles forward, as if gripping an invisible sword hilt pointing down; his left forearm is bent forward at waist height, left hand closed, as if holding the strap of an invisible shield. Arms and legs must not cover the torso, so armor can be added later.` |

### 6.2 Eşya düzenlemeleri (taban resmi ekleyip gönder)

Her mesajın başı aynıdır:

```
EDIT the attached image. Keep EVERYTHING exactly the same: the same man, the same pose, the same position and size in the frame, the same face, hair, hands, tunic, legs, sandals, lighting and the same flat magenta (#FF00FF) background. Do NOT move, resize, redraw or restyle anything. ONLY add the item described below, drawn onto him in the same painting style, as if he is now wearing it. Nothing else changes.
```

Sonra eşyanın satırı:

| Dosya adı | Eşya (EDIT mesajının altına yapıştır) |
|---|---|
| ✅ `kahraman_roma_zirh_2` | `ITEM: Roman segmented plate armor (lorica segmentata) — bands of polished steel around the chest and shoulders, brass fittings, worn over the tunic; the tunic sleeves and skirt still show below it. Do not add a helmet, cloak, weapon or shield.` |
| ✅ `kahraman_roma_migfer_3` | `ITEM: a Roman officer's helmet — polished bronze with cheek guards and a tall red horsehair crest running front to back, sitting on his head over the hair. Do not add armor, cloak, weapon or shield.` |

(Dosya adındaki sayı nadirlik: 0 Genel, 1 Sıradan, 2 Nadir, 3 Seçkin. Oyundaki Roma zırhları: deri, halka, şeritli,
kaslı göğüslük; miğferler: keçe başlık, Montefortino, Gal, sorguçlu subay miğferi.)


---

## 7. Kahraman teçhizat seti: TAMAMI

§6'daki deneme tuttu (Gemini figürü 0 piksel bile kaydırmadı). Bütün set aynı yolla yapılır. Her medeniyette bir
taban figür ve 4 yuva × 4 nadirlik = 16 eşya resmi; ayrıca iki medeniyete ortak 4 binek.

**Kurallar (deneme gibi):**
- Her eşya resmi, o medeniyetin **taban resmi eklenerek** §6.2'deki `EDIT the attached image…` mesajı + eşya satırıyla
  yapılır. Hiçbir zaman başka bir eşya resmini (ör. zırhlıyı) ekleme; hep tabanı ekle.
- Resmi tabanla yan yana koyup bak: adam kaymışsa, büyümüşse, yüzü değişmişse ya da istenmeyen başka bir eşya
  eklenmişse §6'daki `The figure moved or changed…` cümlesiyle yeniden yaptır.
- **Dosyaları doğrudan bu adlarla kaydet** (Gemini'nin verdiği ad değil), `art/gemini/` klasörüne. Sondaki sayı
  nadirlik: 0 Genel, 1 Sıradan, 2 Nadir, 3 Seçkin.
- Gönderme sırası: önce Roma'nın kalanları (taban hazır), sonra Osmanlı tabanı (beğenene kadar), sonra Osmanlı
  eşyaları, en sonda binekler. Bir sohbette çok resim birikince Gemini yavaşlarsa yeni sohbet açıp §1 stil mesajını
  yeniden gönder; taban resmi eklediğin sürece sorun olmaz.

### 7.1 Roma eşyaları (taban: `kahraman_roma_taban`)

| Dosya adı | Eşya (EDIT mesajının altına yapıştır) |
|---|---|
| ✅ `kahraman_roma_zirh_0` | `ITEM: a plain leather cuirass — hardened brown leather chest piece with simple stitching, a skirt of hanging leather strips (pteruges) over the tunic at the hips. Do not add a helmet, cloak, weapon or shield.` |
| ✅ `kahraman_roma_zirh_1` | `ITEM: Roman mail shirt (lorica hamata) — grey riveted iron mail covering the torso down to the hips, with a doubled mail layer over both shoulders fastened by a small bronze hook on the chest. Do not add a helmet, cloak, weapon or shield.` |
| ✅ `kahraman_roma_zirh_2` | (denemede yapıldı: şeritli zırh, lorica segmentata) |
| ✅ `kahraman_roma_zirh_3` | `ITEM: a general's muscle cuirass (lorica musculata) — polished gilded bronze sculpted with chest and abdominal muscles, gold trim, a red sash tied around the waist, red and gold leather strips (pteruges) at the shoulders and hips. Do not add a helmet, cloak, weapon or shield.` |
| ✅ `kahraman_roma_migfer_0` | `ITEM: a simple brown felt cap (pileus), rounded and close-fitting, sitting on his head over the hair. Do not add armor, cloak, weapon or shield.` |
| ✅ `kahraman_roma_migfer_1` | `ITEM: a bronze Montefortino helmet — rounded bowl with a small knob on top, short neck rim, hinged bronze cheek guards. Do not add armor, cloak, weapon or shield.` |
| ✅ `kahraman_roma_migfer_2` | `ITEM: an Imperial Gallic steel helmet — polished steel bowl with a brass brow ridge, large hinged cheek guards and a wide neck guard at the back, brass rivets. No crest. Do not add armor, cloak, weapon or shield.` |
| ✅ `kahraman_roma_migfer_3` | (denemede yapıldı: sorguçlu subay miğferi) |
| ✅ `kahraman_roma_silah_0` | `ITEM: a pugio — a short leaf-shaped Roman dagger with a bronze-studded hilt, its hilt gripped in his right fist, the blade pointing down. Only his right hand holds it; do not change his pose. Do not add armor, helmet, cloak or shield.` |
| ✅ `kahraman_roma_silah_1` | `ITEM: a gladius — a short straight double-edged Roman sword with a wooden grip and round wooden pommel, its hilt gripped in his right fist, the blade pointing down and slightly forward. Only his right hand holds it; do not change his pose. Do not add armor, helmet, cloak or shield.` |
| ✅ `kahraman_roma_silah_2` | `ITEM: a spatha — a long straight Roman cavalry sword with a bronze guard and pommel and a dark leather grip, its hilt gripped in his right fist, the blade pointing down and slightly forward. Only his right hand holds it; do not change his pose. Do not add armor, helmet, cloak or shield.` |
| ✅ `kahraman_roma_silah_3` | `ITEM: a magnificent golden spatha — a long wide straight blade of bright polished steel, an ornate gold guard and gold pommel set with a red gemstone, its hilt gripped in his right fist, the blade pointing down and slightly forward. Only his right hand holds it; do not change his pose. Do not add armor, helmet, cloak or shield.` |
| ✅ `kahraman_roma_kalkan_0` | `ITEM: a parma — a small round wooden shield with a raised bronze boss in the centre, strapped on his left forearm and held in front of him at waist height, seen at an angle. It must not hide his face. Do not add armor, helmet, cloak or weapon.` |
| ✅ `kahraman_roma_kalkan_1` | `ITEM: an oval red Roman shield with a gold rim and a vertical central spine with a bronze boss, strapped on his left forearm and held in front of him at waist height, seen at an angle. It must not hide his face. No letters. Do not add armor, helmet, cloak or weapon.` |
| ✅ `kahraman_roma_kalkan_2` | `ITEM: a scutum — a large curved rectangular red legionary shield with a gold rim, a bronze boss and gold lightning-bolt decoration, strapped on his left forearm and held in front of him, seen at an angle; it may cover part of his body but must not hide his face. No letters. Do not add armor, helmet, cloak or weapon.` |
| ✅ `kahraman_roma_kalkan_3` | `ITEM: a ceremonial eagle scutum — a large curved rectangular deep red shield with an ornate gold rim, a golden boss and spread golden eagle wings across its face, strapped on his left forearm and held in front of him, seen at an angle; it may cover part of his body but must not hide his face. No letters. Do not add armor, helmet, cloak or weapon.` |

### 7.2 Osmanlı taban figürü (§1.2 tam boy biçiminden sonra yapıştır)

Taban, Roma tabanıyla **aynı poz ve aynı boyutta** olmalı. Bunun için Roma tabanını da ekleyip mesajın başına şunu yaz:
`Use exactly the same pose, framing and size as the attached figure, but draw a different man as described below.`

| Dosya adı | Konu |
|---|---|
| ✅ `kahraman_osm_taban` | `SUBJECT: the player's hero, a young Turkish bey (lord) of the Anatolian frontier, as a BASE FIGURE with NO equipment: only a plain off-white linen shirt with sleeves rolled up to the elbows, dark blue baggy trousers (şalvar), a simple red cloth sash around the waist, soft red leather boots; bare head with short dark hair. NO armor, NO helmet, NO kaftan, NO cape, NO weapon, NO shield. Short dark beard, athletic build, noble and determined face (the same man as the bey portrait). POSE (very important, every piece of equipment will later be added onto this exact pose): standing upright in three-quarter view facing right, feet a little apart, weight on both legs; his right arm hangs slightly away from the body with the right hand closed in a loose fist at hip height, knuckles forward, as if gripping an invisible sword hilt pointing down; his left forearm is bent forward at waist height, left hand closed, as if holding the strap of an invisible shield. Arms and legs must not cover the torso, so armor can be added later.` |

### 7.3 Osmanlı eşyaları (taban: `kahraman_osm_taban`)

| Dosya adı | Eşya (EDIT mesajının altına yapıştır) |
|---|---|
| ✅ `kahraman_osm_zirh_0` | `ITEM: a plain leather armor — a sleeveless vest of hardened brown leather, laced up the front with leather cords, reaching the hips over the shirt. Do not add a helmet, kaftan, cape, weapon or shield.` |
| ✅ `kahraman_osm_zirh_1` | `ITEM: an iron armor — a sleeveless coat of dark riveted iron plates (lamellar), laced together in rows, reaching the hips over the shirt, with a leather belt. Do not add a helmet, kaftan, cape, weapon or shield.` |
| ✅ `kahraman_osm_zirh_2` | `ITEM: a mail shirt — grey riveted iron mail covering the torso and upper arms down to the hips, with leather reinforcement on the shoulders. Do not add a helmet, kaftan, cape, weapon or shield.` |
| ✅ `kahraman_osm_zirh_3` | `ITEM: a splendid scale armor — overlapping polished steel scales covering the torso and shoulders, edged with gold, with a round polished steel chest plate (mirror plate) decorated with gold. Do not add a helmet, kaftan, cape, weapon or shield.` |
| ✅ `kahraman_osm_migfer_0` | `ITEM: a soft rounded felt cap (külah) in light brown felt, sitting on his head over the hair. Do not add armor, kaftan, cape, weapon or shield.` |
| ✅ `kahraman_osm_migfer_1` | `ITEM: a börk — a tall soft white felt cap with a red cloth band around its base, sitting on his head over the hair. Do not add armor, kaftan, cape, weapon or shield.` |
| ✅ `kahraman_osm_migfer_2` | `ITEM: a pointed Turkish steel helmet — a tall conical polished steel helmet with a brass band, a nasal guard bar in front of the nose and a short mail curtain at the back of the neck. Do not add armor, kaftan, cape, weapon or shield.` |
| ✅ `kahraman_osm_migfer_3` | `ITEM: a magnificent plumed helmet (sorguç) — a pointed steel helmet richly decorated with gold, a nasal guard, hinged cheek guards, and a tall red feather plume rising from a gold holder at the front. Do not add armor, kaftan, cape, weapon or shield.` |
| ✅ `kahraman_osm_silah_0` | `ITEM: a kama — a short straight double-edged dagger with a dark wooden grip, its hilt gripped in his right fist, the blade pointing down. Only his right hand holds it; do not change his pose. Do not add armor, helmet, kaftan, cape or shield.` |
| ✅ `kahraman_osm_silah_1` | `ITEM: a pala — a short broad curved Turkish sword with a simple iron guard and wooden grip, its hilt gripped in his right fist, the blade pointing down and slightly forward. Only his right hand holds it; do not change his pose. Do not add armor, helmet, kaftan, cape or shield.` |
| ✅ `kahraman_osm_silah_2` | `ITEM: a yatağan — a long single-edged Turkish sword with a slightly forward-curving blade and a brass-mounted hilt with a split "ears" pommel, its hilt gripped in his right fist, the blade pointing down and slightly forward. Only his right hand holds it; do not change his pose. Do not add armor, helmet, kaftan, cape or shield.` |
| ✅ `kahraman_osm_silah_3` | `ITEM: a legendary dragon sword — a long wide gently curved blade of bright polished steel, an ornate gold guard shaped like a dragon's head and a gold pommel set with a blue gemstone, its hilt gripped in his right fist, the blade pointing down and slightly forward. Only his right hand holds it; do not change his pose. Do not add armor, helmet, kaftan, cape or shield.` |
| ✅ `kahraman_osm_kalkan_0` | `ITEM: a round woven wicker shield (Turkish kalkan) — tightly coiled spiral wicker in natural straw colour with a small iron boss, strapped on his left forearm and held in front of him at waist height, seen at an angle. It must not hide his face. Do not add armor, helmet, kaftan, cape or weapon.` |
| ✅ `kahraman_osm_kalkan_1` | `ITEM: a round wooden shield with an iron rim and a domed iron boss, strapped on his left forearm and held in front of him at waist height, seen at an angle. It must not hide his face. Do not add armor, helmet, kaftan, cape or weapon.` |
| ✅ `kahraman_osm_kalkan_2` | `ITEM: a round wicker-and-silk shield with a deep red face covered by a gold spiral pattern, a gold rim and a gold boss, strapped on his left forearm and held in front of him at waist height, seen at an angle. It must not hide his face. No letters. Do not add armor, helmet, kaftan, cape or weapon.` |
| ✅ `kahraman_osm_kalkan_3` | `ITEM: a polished bronze round shield with rows of rivets around the rim and an embossed sun in the centre, strapped on his left forearm and held in front of him at waist height, seen at an angle. It must not hide his face. No letters. Do not add armor, helmet, kaftan, cape or weapon.` |

### 7.4 Binekler (iki medeniyete ortak; kahramanın yanında ayrı durur)

Bunlar düzenleme değil, yeni resim. Biçim satırı (§1.2 yerine):

```
FORMAT: landscape 3:2 image. One riderless saddled animal standing calmly in full side view facing right, the whole animal inside the frame with a small clean margin, hooves resting on an invisible ground line near the bottom (about 6% above the bottom edge). Background: completely flat solid magenta (#FF00FF) — strictly NO ground patch, NO shadow, NO gradient, NO other color. The animal and its tack must not contain any magenta or pink.
```

| Dosya adı | Konu |
|---|---|
| ✅ `binek_0` | `SUBJECT: a sturdy ash-grey mule with long ears, a simple rope halter and a plain wooden pack saddle with a folded blanket.` |
| ✅ `binek_1` | `SUBJECT: a strong grey-brown pack horse with a plain brown leather saddle, simple bridle and a rolled blanket behind the saddle.` |
| ✅ `binek_2` | `SUBJECT: a lean bay (reddish-brown) light cavalry horse with black mane and tail, a light leather saddle over a red saddle cloth, and a simple bridle.` |
| ✅ `binek_3` | `SUBJECT: a magnificent white Arabian horse (küheylan) with an arched neck and high tail, a fine saddle over a deep blue (#1F4E9C) saddle cloth with gold embroidered edges, a gold-studded bridle and breastplate.` |


---

## 8. Osmanlı binaları (Roma binalarıyla aynı tarzda, 16 resim)

Roma binalarının çizimleri arayüzde (bina paneli, Genel Bakış) gösteriliyor; Osmanlı binalarının çizimi yok, bu
yüzden yan yana zayıf kalıyor. Aynı tarzda Osmanlı seti. Aşama tarifleri oyundaki mevcut low-poly Osmanlı
modellerinin aşamalarıyla aynı, böylece resim oyundaki binayla uyuşur.

**Nasıl gönderilir:** Roma binalarını yaptığın Sohbet B'de devam edebilirsin. Önce aşağıdaki §8.1 mesajını bir kez
gönder (yalnızca paleti ve tarzı Osmanlı'ya çevirir). Beğendiğin bir Roma bina resmini de ekleyip başına
`Match the style, camera and plot of the attached image exactly.` yazmak tarzı korur. Sonra §8.2'deki satırları
teker teker gönder. Dosyaları `art/gemini/` klasörüne **tablodaki adlarla** kaydet.

### 8.1 Osmanlı palet mesajı (bir kez gönder)

```
From now on the buildings are OTTOMAN / ANATOLIAN BEYLIK (14th–16th century), in exactly the same style, camera, plot, scale figure, background and three-stage layout as the Roman buildings before.

PALETTE (Ottoman Anatolia) — replaces the Roman palette
- whitewashed plaster #EFE6D2, warm cut stone #C9B48C, dark stone #8F7F66
- terracotta roof tiles #B5532E, red brick #A0472F, dark timber frame #6B4A2E
- lead-grey domes and conical roofs #8A97A6
- Iznik blue #1F4E9C, turquoise #178A8A, crimson #B23A2E, gold #C9A227
- cypress green #3E5B3A, water #4F8FB8
- The scale villager wears a plain Anatolian shirt, baggy trousers and a soft cap.

Typical Ottoman details to use where they fit: timber-framed upper floors projecting over a stone ground floor (çıkma), bay windows on wooden brackets (cumba), hipped tile roofs with wide eaves, pointed arches, small lead domes, chimneys with little caps, Iznik-blue tile bands, red banners with a simple gold crescent (no text or letters).
```

### 8.2 Binalar (her satır bir mesaj)

| Dosya adı | Prompt |
|---|---|
| ✅ `bina_osm_konak` | `BUILDING: Merkez Konak, the lord's mansion and village centre. STAGE 1: a small house — a low stone foundation, one whitewashed storey with dark timber corner posts, a hipped terracotta tile roof, one chimney, a wooden door and two small windows. STAGE 2: a two-storey konak — a stone ground floor and a whitewashed timber-framed upper floor projecting out over the front and one side (çıkma), a timber beam belt between the floors, hipped tile roof. STAGE 3: a grand konak — three storeys, an Iznik-blue tile band, a large bay window (cumba) on carved wooden brackets under the wide eaves, two chimneys, a walled courtyard with a small garden and a red crescent banner.` |
| ✅ `bina_osm_depo` | `BUILDING: Depo, the warehouse for timber, clay and iron. STAGE 1: an open timber lean-to with a tiled roof, stacked logs, clay bricks and iron bars under it. STAGE 2: a vaulted stone storehouse with a pointed-arch doorway and a tiled roof, crates and sacks outside. STAGE 3: a long two-part stone warehouse with several pointed-arch doors, a wooden loading crane with a rope, stacked logs, bricks and iron.` |
| ✅ `bina_osm_ambar` | `BUILDING: Tahıl Ambarı, the grain store. STAGE 1: a small Black Sea style wooden granary (serender) raised on four wooden posts with flat round stone discs on top of each post, a tiled roof, a short ladder. STAGE 2: a larger two-room serender on taller posts with a wide overhanging tiled roof, grain sacks below. STAGE 3: a solid stone granary with small vents and a tiled roof, a serender beside it, a cart of grain sacks.` |
| ✅ `bina_osm_kisla` | `BUILDING: Kışla, the barracks where infantry trains. STAGE 1: a timber-framed whitewashed barracks hut with a tiled roof, a tall pole with a red crescent banner, two wooden training posts. STAGE 2: a stone-walled courtyard with a pointed-arch gate, a long stone barracks block with a tiled roof inside, training posts. STAGE 3: a crenellated stone courtyard, a two-storey barracks with a tiled roof, a square corner tower, a red crescent banner over the gate.` |
| ✅ `bina_osm_sur` | `BUILDING: Sur, the town wall. Show a short straight wall segment with one tower and part of a gate. STAGE 1: a sharpened wooden palisade with a wooden watchtower and a wooden gate. STAGE 2: a crenellated stone wall with a square stone tower. STAGE 3: a tall crenellated stone wall with a round tower topped by a lead-grey conical roof, a pointed-arch stone gate with a red crescent banner.` |
| ✅ `bina_osm_pazar` | `BUILDING: Pazar, the market. STAGE 1: a few open wooden market stalls with plain canvas awnings, baskets of fruit, spices and cloth. STAGE 2: an arasta — a short row of vaulted stone shops with pointed-arch openings under one small lead dome, awnings in front. STAGE 3: a bedesten — a square stone market hall with four lead domes, pointed-arch doors, shops and awnings all around.` |
| ✅ `bina_osm_siginak` | `BUILDING: Sığınak, the hidden cellar where goods are kept safe from raiders. STAGE 1: a small grassy earth mound with a wooden trapdoor and a crate. STAGE 2: a larger mound with a stone-framed doorway and steps going down, a small vent chimney on top. STAGE 3: a big mound faced with stone, a pointed-arch entrance, a capped vent chimney and a small red banner on top.` |
| ✅ `bina_osm_degirmen` | `BUILDING: Değirmen, the mill that grinds the grain. STAGE 1: a small round stone windmill with a conical timber roof and four cloth sails. STAGE 2: a taller whitewashed windmill tower with larger sails and a little door, sacks of grain outside. STAGE 3: the tall windmill plus a stone flour storehouse with a tiled roof beside it, a cart of flour sacks.` |
| ✅ `bina_osm_hizarhane` | `BUILDING: Hızarhane, the sawmill. STAGE 1: a saw pit under a timber lean-to with a long two-man saw and a log on trestles, piles of logs. STAGE 2: a bigger open timber workshop with stacks of sawn planks and log piles. STAGE 3: a water-powered sawmill — a timber-and-stone mill house with a large wooden water wheel on a small stone channel, planks stacked outside.` |
| ✅ `bina_osm_kiremithane` | `BUILDING: Kiremithane, the brick and roof-tile works. STAGE 1: a small domed clay kiln with a glowing fire opening, a pile of clay. STAGE 2: the kiln plus an open timber drying shed with rows of tiles and bricks on racks. STAGE 3: two kilns, a tall brick chimney, a long drying shed, stacks of red roof tiles and bricks.` |
| ✅ `bina_osm_dokumhane` | `BUILDING: Dökümhane, the iron foundry. STAGE 1: an open forge with a stone hearth and chimney, an anvil and bellows under a small timber roof. STAGE 2: a stone foundry with a pointed-arch front glowing with embers, a short chimney, iron bars outside. STAGE 3: a large foundry with a tall stone furnace tower, a chimney, iron ingots and tools stacked outside.` |
| ✅ `bina_osm_hamam` | `BUILDING: Hamam, the bathhouse where wounded soldiers recover. STAGE 1: a small stone bathhouse with one lead dome dotted with tiny glass skylights, a furnace chimney. STAGE 2: a bathhouse with one large dome and two smaller domes, all with glass skylights, a pointed-arch entrance. STAGE 3: a grand hamam — a large domed hot room, several smaller domes, a high domed entrance hall (camekân) with a lantern on top, a small fountain in front.` |
| ✅ `bina_osm_ahir` | `BUILDING: Ahır, the stable where cavalry trains. STAGE 1: an open timber stable with a tiled roof, one horse and a hay pile. STAGE 2: a stable with a fenced paddock and two horses, a water trough. STAGE 3: a long stone stable with a tiled roof and a hayloft above, a fenced paddock with three horses, hay bales.` |
| ✅ `bina_osm_silahhane` | `BUILDING: Silahhane, the armory where equipment is upgraded. STAGE 1: a small workshop with a forge and anvil, a rack of spears and round shields under a tiled lean-to. STAGE 2: a stone workshop with round red and gold shields hung on the wall and spears in racks. STAGE 3: a fortified armory with a square tower, pointed-arch doors, displays of armor and curved swords, a red crescent banner.` |
| ✅ `bina_osm_elcilik` | `BUILDING: Elçilik, the embassy for diplomacy and alliances. STAGE 1: a small whitewashed guest house with a tiled roof and two banners of different colours at the door. STAGE 2: a two-storey timber-framed embassy with a projecting upper floor, a low courtyard wall and three colourful banners. STAGE 3: a grand domed embassy with a pointed-arch portico, a side wing, a row of colourful banners and a small marble fountain.` |
| ✅ `bina_osm_medrese` | `BUILDING: Medrese, the school and library where research is done. STAGE 1: a domed stone classroom behind a low courtyard wall with a small pool. STAGE 2: two domed classrooms joined by a portico with a lead roof, a courtyard with an ablution fountain (şadırvan). STAGE 3: a large central dome, a portico of small domes around the courtyard, a slender minaret with a conical cap, a fountain and cypress trees.` |

## 9. İnsansız, bayraksız, hareketli parçasız bina çizimleri (düzenleme, 16 resim + 2 parça)

Köyde binalar Gemini çiziminin kendisiyle gösteriliyor (CLAUDE.md §4.37). Çizimde donuk kalacak şeyler düzenlemeyle
silinir; oyun onları ayrı katman olarak ekler ve hareket ettirir (duman gibi):
- **Köylüler** silinir (hepsinde).
- **Bayraklar ve sancaklar** direkleriyle silinir; oyun yerine rüzgârda dalgalanan bayrak koyar.
- **Değirmen kanatları** ve **Hızarhane'nin su çarkı** silinir; Gemini bunları ayrıca tam karşıdan çizer (§9.4),
  oyun o resmi kanadın gerçek düzlemine yerleştirip döndürür.

Düzenlemede bina, arsa, kamera ve renkler aynı kalmalı (kahraman katmanlarında Gemini düzenlemede resmi hiç
kaydırmamıştı). Claude'un kendi silme denemesi düz zeminde iş görüyor ama arsa kenarında ve duvar önünde leke
bırakıyor, bu yüzden Gemini'ye yaptırılıyor.

**Nasıl:** her mesajda `art/gemini/` klasöründeki özgün çizimi ekle; §9.1 mesajını, tabloda yazan ek cümlelerle
(§9.2) birlikte gönder. Gelen resmi `art/gemini/bina_osm_<bina>_temiz.<uzantı>` adıyla kaydet (özgünün üstüne
yazma). Kesme aracı `_temiz` sürümü varsa onu kullanır. Önce **Konak, Depo ve Değirmen** (+ değirmen kanadı),
beğenirsen kalanlar.

### 9.1 Düzenleme mesajı (her resimde)

```
Edit this exact image. Remove every person (all the small villagers standing next to the buildings) together with
their shadows on the ground, and fill those spots with exactly what would naturally be behind them: the sandstone
ground, the wall, the pavement or the plot edge, continuing the surrounding lines, texture and lighting seamlessly.
Change absolutely nothing else: keep the same buildings, objects, camera angle, framing, image size, colours and the
same plain light grey background. Do not add anything new and do not redraw or move the buildings.
```

### 9.2 Ek cümleler (tabloda yazıyorsa 9.1'in sonuna ekle)

**B — bayraklar:**
```
Also remove every flag and banner together with its pole or hanging bar (they will be added separately), and fill
behind them naturally in the same way.
```

**C — değirmen kanatları:**
```
Also remove the windmill sails completely (all four arms, their wooden lattice and the cloth), keeping only the
small round wooden hub at the front of the tower; show the tower wall that was hidden behind the sails, continuing
its stonework, windows and timber ring naturally.
```

**D — su çarkı (yalnızca sağdaki 3. aşamada var):**
```
Also remove the large wooden water wheel of the right-hand building completely, keeping only a short axle stub on
the wall; show the stone wall and the water channel that were hidden behind it, continuing them naturally.
```

### 9.3 Resimler

| | Eklenecek özgün | Ek | Kaydedilecek ad |
|---|---|---|---|
| ✅ | `bina_osm_konak.jpg` | B | `bina_osm_konak_temiz` |
| ✅ | `bina_osm_depo.jpg` | — | `bina_osm_depo_temiz` |
| ✅ | `bina_osm_ambar.jpg` | — | `bina_osm_ambar_temiz` |
| ✅ | `bina_osm_kisla.jpg` | B | `bina_osm_kisla_temiz` |
| ✅ | `bina_osm_sur.jpg` | B | `bina_osm_sur_temiz` |
| ✅ | `bina_osm_pazar.jpg` | — | `bina_osm_pazar_temiz` |
| ✅ | `bina_osm_siginak.jpg` | B | `bina_osm_siginak_temiz` |
| ✅ | `bina_osm_degirmen.jpg` | C | `bina_osm_degirmen_temiz` |
| ✅ | `bina_osm_hizarhane.jpg` | D | `bina_osm_hizarhane_temiz` |
| ✅ | `bina_osm_kiremithane.jpg` | — | `bina_osm_kiremithane_temiz` |
| ✅ | `bina_osm_dokumhane.jpg` | — | `bina_osm_dokumhane_temiz` |
| ✅ | `bina_osm_hamam.jpg` | — | `bina_osm_hamam_temiz` |
| ✅ | `bina_osm_ahir.jpg` | B | `bina_osm_ahir_temiz` |
| ✅ | `bina_osm_silahhane.jpg` | B | `bina_osm_silahhane_temiz` |
| ✅ | `bina_osm_elcilik.jpg` | B | `bina_osm_elcilik_temiz` |
| ✅ | `bina_osm_medrese.jpg` | — | `bina_osm_medrese_temiz` |

### 9.4 Hareketli parçalar (yeni resim; özgün çizimi stil için ekle)

Tam karşıdan çizilir ki oyun resmi parçanın gerçek düzlemine koyup eğik bakışı kendisi versin. Magenta zemini araç
siler (figürlerdeki gibi). `art/gemini/` klasörüne tablodaki adla kaydet.

| | Eklenecek özgün | Prompt | Kaydedilecek ad |
|---|---|---|---|
| ✅ | `bina_osm_degirmen.jpg` | `Using the attached windmill drawing only as the style reference, draw ONLY the windmill sail assembly of the middle and right windmills: four sails on wooden lattice frames with cream canvas, joined at a round wooden hub. Show it exactly face-on (orthographic front view, the sail plane parallel to the image), with the hub at the exact centre of a square image and the four arms in an X shape at 45 degrees, filling about 90 percent of the image. Same painted game-art style, dark outlines, colours and soft top-left lighting as the reference. Plain solid magenta (#FF00FF) background. No tower, no ground, no shadow, no text.` | `parca_osm_degirmen_kanat` |
| ✅ | `bina_osm_hizarhane.jpg` | `Using the attached sawmill drawing only as the style reference, draw ONLY the large wooden water wheel of the right-hand building: wooden rim, spokes and paddles around a round hub. Show it exactly from the side (orthographic, the wheel is a perfect circle parallel to the image), with the hub at the exact centre of a square image, filling about 90 percent of the image. Same painted game-art style, dark outlines, colours and soft top-left lighting as the reference. Plain solid magenta (#FF00FF) background. No water, no wall, no ground, no shadow, no text.` | `parca_osm_hizarhane_cark` |

## 10. Osmanlı şehir görünümü (tek resim; açılış ekranı / tanıtım)

Görkem'in örneği: İstanbul'un izometrik minyatür dioraması. Amaç açılış ekranı arka planı veya tanıtım resmi; oyundaki
köy binaları kodla dizildiği için bu resim köyün yerine geçmez. Bina çizimlerimizin tarzında olsun diye §8.1 palet
mesajından sonra gönder; özgün bir bina çizimini (ör. `bina_osm_konak.jpg`) stil için ekle.

| | Prompt | Kaydedilecek ad |
|---|---|---|
| ✅ | `Using the attached building drawing only as the style reference (same painted low-poly game-art look, dark outlines, warm sandstone, terracotta roofs, lead-grey domes, soft top-left daylight), draw a wide isometric miniature diorama of a 16th-century Ottoman city inspired by Istanbul, seen from the same camera (orthographic, looking down 30 degrees from a corner). A grand mosque with a large central lead dome, cascading half domes and four slender pencil minarets; a smaller mosque with a domed courtyard; a stone tower on a hill; a covered bazaar (bedesten) with rows of small domes; a hamam; timber-framed konak houses with projecting upper floors and bay windows packed along winding cobblestone streets; a harbour with wooden ships and a stone quay on a calm blue strait; cypress and plane trees; a few tiny people and carts. The whole city sits on a thick square base like a board-game tile. Wide 16:9 landscape, plain light grey (#DDDDDD) background, no sky, no clouds, no text, no letters, no labels anywhere.` | `sehir_osm_istanbul` |

## 11. Cami, Templum ve mahalle evleri (2026-12-11)

Cami (Görkem'in isteği) yeni bina: Osmanlı'da **Cami**, Roma'da aynı binanın karşılığı **Templum** (kimlik `cami`).
Oyunda şimdilik geçici 3B modelle görünüyor; çizim gelince köyde 2B olur (diğer Osmanlı binaları gibi). Mahalle evleri
şehir görünümü için: köyde binaların arasını dolduracak küçük evler (şehir resmindeki gibi), sayısı köy büyüdükçe artar.

**Nasıl:** Osmanlı bina setini yaptığın Sohbet B'de devam et (§8.1 palet mesajı orada gönderilmişti). Her mesaja
beğendiğin bir temiz çizimi (ör. `bina_osm_medrese_temiz.jpg`) ekleyip başına
`Match the style, camera, plot and light grey background of the attached image exactly.` yaz. Hepsinde: insan yok,
bayrak ve sancak yok, resimde yazı yok. Templum için Roma bina sohbetini (Sohbet B'nin Roma kısmı) kullan, stil için
bir Roma bina resmi ekle. Dosyaları `art/gemini/` klasörüne **tablodaki adlarla** kaydet.

| Dosya adı | Prompt |
|---|---|
| ✅ `bina_osm_cami` | `BUILDING: Cami, the town mosque. No people, no flags or banners, no text. STAGE 1: a small mescit — a square cut-stone prayer room with one lead-grey dome on a low drum, a timber porch (son cemaat yeri) with a tiled roof on wooden posts in front, a short wooden minaret with a conical tiled cap. STAGE 2: a stone mosque with one large lead dome on an octagonal drum, a front portico of three small domes on stone columns, one slender stone minaret with a single balcony and a pointed lead cap, a small octagonal ablution fountain (şadırvan) in front. STAGE 3: a grand mosque in the classical Ottoman style — a big central dome with half-domes and small corner domes cascading down, rows of arched windows, a walled forecourt with an arcade of small domes and a şadırvan in the middle, two tall slender minarets with two balconies each and pointed lead caps, cypress trees by the walls.` |
| ✅ `bina_roma_cami` | `BUILDING: Templum, the Roman temple. No people, no flags or banners, no text. STAGE 1: a small shrine (aedicula) on a low podium — two columns, a triangular pediment, a terracotta tile roof, a small stone altar in front. STAGE 2: a prostyle temple on a high podium with a front stair — four columns in front, a triangular pediment, a cella with a bronze door, an altar in front, a cypress tree. STAGE 3: a large peripteral temple like the Maison Carrée — columns on all four sides on a high podium, a wide front stair, a carved pediment, two bronze statues on pedestals, cypress trees.` |
| ✅ `ev_osm_1` | `TOWN HOUSES (not one building in three stages): THREE DIFFERENT small Ottoman town houses side by side, each on its own small square sandstone plot of the same size as the building plots, same camera. No people, no flags, no text. HOUSE 1: a one-storey whitewashed house with a stone base, a hipped terracotta roof, one chimney, a wooden door. HOUSE 2: a two-storey house with a stone ground floor and a whitewashed timber-framed upper floor projecting over the street (çıkma) on wooden brackets, hipped tile roof. HOUSE 3: a narrow two-storey ochre house with a small bay window (cumba) and a tiny walled garden with a fruit tree.` |
| ✅ `ev_osm_2` | `TOWN HOUSES (not one building in three stages): THREE DIFFERENT small Ottoman town houses side by side, each on its own small square sandstone plot of the same size as the building plots, same camera. No people, no flags, no text. HOUSE 1: a corner house with a shop on the ground floor (open wooden shutters, a striped awning, a few baskets) and a whitewashed upper floor. HOUSE 2: a pale blue two-storey timber-framed house with a projecting upper floor and a vine-covered pergola beside the door. HOUSE 3: a stone house with a wooden balcony, a well in its small courtyard and a cypress.` |

## 12. Saray, seçkin askerler ve hükümdarlar (2026-12-11)

Saray yeni bina (kimlik `saray`): Osmanlı'da **Topkapı Sarayı**, Roma'da **Palatium**. Seçkin birlikler **Yeniçeri** ve
**Praetorianus**; hükümdar portreleri Saray panelinde gösterilecek. Oyunda şimdilik saray geçici 3B modelle, birlikler
Kılıç Ustası / Legionarius çizimiyle görünüyor.

**Nasıl:** binalar Sohbet B'de (§11 gibi: temiz bir Osmanlı/Roma bina çizimi ekle, insan, bayrak ve yazı yok).
Birlikler ve hükümdarlar Sohbet A'da: portrede §1.1 FORMAT satırı, tam boyda §1.2 FORMAT satırı + konu. Hükümdarlar
için yalnızca portre (tam boy gerekmiyor). Dosyaları `art/gemini/` klasörüne tablodaki adlarla kaydet.

| Dosya adı | Prompt / konu |
|---|---|
| ✅ `bina_osm_saray` | `BUILDING: Topkapı Sarayı, the sultan's palace (only in the capital). No people, no flags or banners, no text. STAGE 1: the Gate of Salutation — a crenellated stone gatehouse between two octagonal towers with tall pointed lead-grey conical roofs, a small domed kiosk behind it. STAGE 2: the gate plus the Imperial Council hall (Divan) with three lead domes and a portico, and the slender square Tower of Justice with an octagonal windowed top and a tall pointed lead roof, a courtyard wall. STAGE 3: a grand palace complex — the gate, the council hall with a larger central dome, the Tower of Justice, a row of palace kitchens with many small domes and tall chimneys, arcaded courtyards, gardens with cypress trees.` |
| ✅ `bina_roma_saray` | `BUILDING: Palatium, the emperor's palace (only in the capital). No people, no flags or banners, no text. STAGE 1: an elegant villa with ochre plaster walls, a terracotta tile roof, a columned entrance and a small courtyard pool. STAGE 2: a two-storey palace with a marble throne hall with a columned porch and triangular pediment, a colonnaded side courtyard, a bronze statue. STAGE 3: an imperial palace on the Palatine — a throne hall on a high podium with a wide stair, two-storey colonnaded wings, a peristyle garden with a pool, bronze statues.` |
| ✅ `portre_osm_yeniceri` / ✅ `figur_osm_yeniceri` | `SUBJECT: Ottoman janissary (elite infantry of the sultan). Tall white felt börk hat falling back over the neck with a brass spoon-holder plate in front, long blue kaftan tucked up at the belt, red sash, a matchlock musket held across the body and a yatağan short sword at the waist. Thick moustache, proud disciplined look.` |
| ✅ `portre_roma_praetorianus` / ✅ `figur_roma_praetorianus` | `SUBJECT: Roman praetorian guardsman (the emperor's elite guard). Polished Attic helmet with a tall purple crest, ornate muscle cuirass, purple cloak, large oval purple shield with a golden scorpion and wings emblem, pilum in hand. Clean-shaven, stern and loyal look.` |
| ✅ `portre_hukumdar_osman_gazi` | `SUBJECT: Osman Gazi, founder of the Ottoman beylik (c. 1300). Large white turban wrapped around a red cap, simple fur-trimmed kaftan, grey beard, wise and determined face of a frontier lord.` |
| ✅ `portre_hukumdar_fatih` | `SUBJECT: Sultan Mehmed II the Conqueror (Fatih). Large white turban with a red cap, rich gold-embroidered red kaftan, smelling a rose as in his famous portrait, aquiline nose, trimmed reddish beard, calm and intelligent expression.` |
| ✅ `portre_hukumdar_yavuz` | `SUBJECT: Sultan Selim I the Grim (Yavuz). Tall white turban with a jewelled aigrette, dark red kaftan, a long drooping moustache and clean-shaven chin, a single earring, piercing fierce eyes.` |
| ✅ `portre_hukumdar_kanuni` | `SUBJECT: Sultan Suleiman the Magnificent (Kanuni). Very large white turban with a jewelled plume, gold and white brocade kaftan, long thin face, thin moustache and short beard, dignified and just expression.` |
| ✅ `portre_hukumdar_caesar` | `SUBJECT: Gaius Julius Caesar. Laurel wreath, white toga with a purple border over a red military tunic, receding hair, lean face, sharp confident look.` |
| ✅ `portre_hukumdar_augustus` | `SUBJECT: Emperor Augustus. Young idealised face, short combed hair, an ornate muscle cuirass with a relief and a red paludamentum cloak, calm authoritative expression.` |
| ✅ `portre_hukumdar_traianus` | `SUBJECT: Emperor Trajan. Short straight fringe hair, strong clean-shaven soldierly face, a general's cuirass and red cloak, a laurel wreath, determined look.` |
| ✅ `portre_hukumdar_marcus_aurelius` | `SUBJECT: Emperor Marcus Aurelius, the philosopher emperor. Curly hair and a full curly beard, a simple cuirass under a purple cloak, thoughtful gentle expression.` |

## 13. Vikingler (2026-12-11)

Üçüncü medeniyet **Vikingler** (CLAUDE.md §4.42). Oyunda şimdilik birlikler Osmanlı karşılıklarının çizimiyle,
binalar Osmanlı görünümüyle duruyor; simgeler (SVG) ve haritadaki Viking köyü/yurdu kodla yapıldı. Gelince:
karakterler `tools/figur_resimleri.py` ve `tools/portre_resimleri.py`'ye `viking_<rol>` eşlemesi eklenip kesilir
(rol → kimlik: mizrakci karl, gozcu njosnari, kilic berserker, akinci hirdman, gocer bondi, subasi godi, yeniceri
varang, hero hero_viking), amblem `tools/amblem_resimleri.py` ile `civ_viking.png` olur.

**Nasıl:** karakterler Sohbet A'da (portrede §1.1, tam boyda §1.2 FORMAT satırı + konu), amblem §3.1'in FORMAT
satırıyla, binalar Sohbet B'de (insan, bayrak ve yazı yok). Hükümdarlar için yalnızca portre.

| Dosya adı | Prompt / konu |
|---|---|
| ✅ `portre_viking_mizrakci` / ✅ `figur_viking_mizrakci` | `SUBJECT: Viking karl, a free farmer-warrior. Simple iron helmet without horns, padded wool tunic, round wooden shield painted in red and white halves with an iron boss, a long spear. Braided blond beard, sturdy and calm.` |
| ✅ `portre_viking_gozcu` / ✅ `figur_viking_gozcu` | `SUBJECT: Viking scout (njósnari). Dark hooded wool cloak, light leather jerkin, a seax knife at the belt, a black raven perched on his shoulder; one hand raised to his brow as he looks into the distance. Young, lean, sharp eyes.` |
| ✅ `portre_viking_kilic` / ✅ `figur_viking_kilic` | `SUBJECT: Viking berserker. Bear-skin cloak with the bear's head as a hood, bare muscular arms with blue tattoos, no shield, a big bearded axe raised in both hands. Wild red beard, fierce shouting face.` |
| ✅ `portre_viking_akinci` / ✅ `figur_viking_akinci` | `SUBJECT: Viking mounted retainer (hirdman). Spectacle helmet (gjermundbu style) with a mail aventail, mail shirt, blue cloak, round blue shield with a white cross, a spear, riding a sturdy grey Nordic horse. For the full-body image show the whole horse and rider.` |
| ✅ `portre_viking_gocer` / ✅ `figur_viking_gocer` | `SUBJECT: Viking settler (bóndi) looking for new land. Plain wool tunic and hooded travel cloak, a bundle and an axe over his shoulder, leather shoes. Older man with a long grey beard, tough but kind face.` |
| ✅ `portre_viking_subasi` / ✅ `figur_viking_subasi` | `SUBJECT: Viking goði, a priest-chieftain who wins over towns. Long dark fur-trimmed robe, a carved wooden staff topped with runes, a silver Thor's hammer pendant on his chest, silver arm rings. Long white beard, solemn commanding look.` |
| ✅ `portre_viking_yeniceri` / ✅ `figur_viking_yeniceri` | `SUBJECT: Varangian guardsman, a Norse elite warrior serving the Byzantine emperor. Polished conical helmet with a nasal guard, gilded scale armor over a red tunic, a red cloak with gold trim, a long two-handed Dane axe resting on the shoulder. Blond beard, proud disciplined look.` |
| ✅ `portre_viking_hero` | `SUBJECT: the player's hero, a young Viking chieftain (hövding). Iron helmet with a gold band and a mail aventail, a fur cloak fastened with a large silver brooch, mail shirt. Braided beard, determined face.` |
| ✅ `amblem_viking` | `SUBJECT: Viking emblem: a dragon-headed longship with a red-and-white striped square sail, on a round dark blue (#1F3A5C) shield with a gold rim, a row of round shields along the ship's side. No letters.` |
| ✅ `portre_hukumdar_ragnar` | `SUBJECT: Ragnar Lodbrok, legendary Viking raider. Shaggy fur-trimmed cloak, braided hair shaved at the sides, long braided beard, iron arm rings, a fierce cunning grin.` |
| ✅ `portre_hukumdar_harald` | `SUBJECT: Harald Hardrada, king of Norway and former commander of the Varangian Guard. Tall, conical helmet with a gold band, a red Byzantine silk cloak over mail, long blond moustache, stern warlike face.` |
| ✅ `portre_hukumdar_erik` | `SUBJECT: Erik the Red, explorer who settled Greenland. Flaming red hair and beard, weather-beaten face, a thick wool cloak with a fur collar, a bold adventurous look.` |
| ✅ `portre_hukumdar_knut` | `SUBJECT: Cnut the Great, king of England, Denmark and Norway. A simple gold crown, rich blue cloak with gold embroidery, neatly trimmed beard, calm and wise royal expression.` |
| ⏳ `bina_viking_<bina>` (isteğe bağlı, 18 bina) | Gerekirse ayrıca yazılacak: Langhus (Konak), Skemma, Kornhlada, Herskali, Virki, Kaupang, Jardhus, Kvern, Timburhus, Leirgerd, Smidja, Badstofa, Hesthus, Vapnhus, Thing, Runahus, Hof, Konungshöll. Şimdilik Viking köyü Osmanlı binalarıyla görünüyor. |

### 13.1 Vikinglerin Bey'i (Hövding): taban figür ve teçhizat katmanları

§6–§7'deki yolun aynısı. Önce taban, sonra her eşya **taban resim eklenerek** §6.2'deki `EDIT the attached image…`
mesajı + aşağıdaki eşya satırıyla. Binekler ortak (yeniden yapılmaz). Taban, Roma ve Osmanlı tabanlarıyla **aynı poz
ve boyutta** olmalı: Osmanlı tabanını (`kahraman_osm_taban`) ekle ve mesajın başına
`Use exactly the same pose, framing and size as the attached figure, but draw a different man as described below.`
yaz. Portre (`portre_viking_hero`) aynı adamı göstermeli; önce tabanı yaptırıp portreyi ona bakarak yaptırmak kolay.

| Dosya adı | Konu |
|---|---|
| ✅ `kahraman_viking_taban` | `SUBJECT: the player's hero, a young Viking chieftain (hövding), as a BASE FIGURE with NO equipment: only a plain undyed wool tunic reaching mid-thigh, belted with a simple leather belt, grey wool trousers wrapped with leg bindings below the knee, simple leather shoes; bare head with long blond hair tied back. NO armor, NO helmet, NO cloak, NO fur, NO weapon, NO shield. Short braided blond beard, athletic build, noble and determined face. POSE (very important, every piece of equipment will later be added onto this exact pose): standing upright in three-quarter view facing right, feet a little apart, weight on both legs; his right arm hangs slightly away from the body with the right hand closed in a loose fist at hip height, knuckles forward, as if gripping an invisible sword hilt pointing down; his left forearm is bent forward at waist height, left hand closed, as if holding the strap of an invisible shield. Arms and legs must not cover the torso, so armor can be added later.` |
| ✅ `kahraman_viking_zirh_0` | `ITEM: a padded leather jerkin — a sleeveless vest of thick brown leather over padded wool, laced at the sides, reaching the hips over the tunic. Do not add a helmet, cloak, weapon or shield.` |
| ✅ `kahraman_viking_zirh_1` | `ITEM: a short mail shirt (byrnie) — grey riveted iron mail covering the torso and upper arms down to the hips, with a leather belt over it. Do not add a helmet, cloak, weapon or shield.` |
| ✅ `kahraman_viking_zirh_2` | `ITEM: a long mail hauberk with a bear-fur mantle — grey iron mail down to the knees, a thick dark brown bear-fur mantle over both shoulders fastened with a round bronze brooch. Do not add a helmet, weapon or shield.` |
| ✅ `kahraman_viking_zirh_3` | `ITEM: a splendid chieftain's armor — fine polished mail down to the knees edged with brass rings, a gilded lamellar chest piece with knotwork engraving, a red wool cape fastened with a large silver brooch on the right shoulder, a broad belt with a silver buckle. Do not add a helmet, weapon or shield.` |
| ✅ `kahraman_viking_migfer_0` | `ITEM: a simple rounded leather cap with fur trim around the edge, sitting on his head over the hair. Do not add armor, cloak, weapon or shield.` |
| ✅ `kahraman_viking_migfer_1` | `ITEM: a plain rounded iron helmet with a nasal guard bar in front of the nose, no horns. Do not add armor, cloak, weapon or shield.` |
| ✅ `kahraman_viking_migfer_2` | `ITEM: a spectacle helmet (gjermundbu style) — rounded iron bowl with a spike on top, an iron mask with round eye holes around the eyes and nose, a mail curtain hanging at the back of the neck, no horns. Do not add armor, cloak, weapon or shield.` |
| ✅ `kahraman_viking_migfer_3` | `ITEM: a magnificent chieftain's helmet — polished iron bowl covered with gilded bronze plates embossed with knotwork and dragon heads, gilded eyebrows over the eye guard, a mail curtain at the neck, no horns. Do not add armor, cloak, weapon or shield.` |
| ✅ `kahraman_viking_silah_0` | `ITEM: a seax — a long single-edged Norse knife with a broken-back blade and a wooden grip, its hilt gripped in his right fist, the blade pointing down. Only his right hand holds it; do not change his pose. Do not add armor, helmet, cloak or shield.` |
| ✅ `kahraman_viking_silah_1` | `ITEM: a bearded hand axe — an iron axe head with a long lower "beard" on a wooden haft, its haft gripped in his right fist near the end, the axe head hanging down by his leg. Only his right hand holds it; do not change his pose. Do not add armor, helmet, cloak or shield.` |
| ✅ `kahraman_viking_silah_2` | `ITEM: a Viking sword — a straight double-edged blade with a short iron cross-guard and a lobed silver-inlaid pommel, its hilt gripped in his right fist, the blade pointing down and slightly forward. Only his right hand holds it; do not change his pose. Do not add armor, helmet, cloak or shield.` |
| ✅ `kahraman_viking_silah_3` | `ITEM: a legendary Ulfberht sword — a long wide straight blade of bright pattern-welded steel, a gold-inlaid guard and a gold lobed pommel with knotwork, its hilt gripped in his right fist, the blade pointing down and slightly forward. No letters on the blade. Only his right hand holds it; do not change his pose. Do not add armor, helmet, cloak or shield.` |
| ✅ `kahraman_viking_kalkan_0` | `ITEM: a plain round wooden shield of unpainted planks with a small iron boss, strapped on his left forearm and held in front of him at waist height, seen at an angle. It must not hide his face. Do not add armor, helmet, cloak or weapon.` |
| ✅ `kahraman_viking_kalkan_1` | `ITEM: a round wooden shield painted in red and white halves with an iron boss and a leather rim, strapped on his left forearm and held in front of him at waist height, seen at an angle. It must not hide his face. Do not add armor, helmet, cloak or weapon.` |
| ✅ `kahraman_viking_kalkan_2` | `ITEM: a round blue shield painted with a black raven with spread wings, an iron boss and an iron rim, strapped on his left forearm and held in front of him at waist height, seen at an angle. It must not hide his face. No letters. Do not add armor, helmet, cloak or weapon.` |
| ✅ `kahraman_viking_kalkan_3` | `ITEM: a magnificent round chieftain's shield — deep red face with a golden coiled dragon (knotwork style), a gilded boss and a gilded rim with rivets, strapped on his left forearm and held in front of him at waist height, seen at an angle. It must not hide his face. No letters. Do not add armor, helmet, cloak or weapon.` |

**Gelince ben:** `tools/portre_resimleri.py`, `figur_resimleri.py`, `amblem_resimleri.py` ve `kahraman_katman.py viking`
çalıştırıp `visuals.json`'daki geçici yolları (`karl` → `karl.png` …, `hero_viking` portresi, `civ_viking.png`)
değiştiririm. Dosyaları her zamanki `art/gemini/` klasörüne (ana proje klasörü) koyman yeter.

### 13.2 Viking binaları (17 resim; köyde 2B çizim olarak kullanılacak)

Osmanlı'daki gibi bina çiziminin kendisi köyde gösterilecek (CLAUDE.md §4.37). Bu yüzden resimler baştan **temiz**:
insan yok, bayrak/sancak yok, dönen parça (yel değirmeni kanadı, su çarkı) yok, yazı yok. Hayvanlar (Hesthus'taki
atlar) kalabilir. Sur bu sete girmiyor: Viking suru oyunda kodla yapılıyor.

**Nasıl gönderilir:** Sohbet B'de (Roma/Osmanlı binalarını yaptığın sohbette ya da yeni sohbette önce §4 stil mesajı).
Önce aşağıdaki §13.2.1 palet mesajını bir kez gönder. Her bina mesajına beğendiğin bir temiz Osmanlı çizimini (ör.
`bina_osm_konak_temiz`) ekleyip başına `Match the style, camera and plot of the attached image exactly.` yaz: arsa
ve kamera aynı kalsın (köyde arsaya oturtma buna bağlı). Dosyaları `art/gemini/` klasörüne **tablodaki adlarla** kaydet.

#### 13.2.1 Viking palet mesajı (bir kez gönder)

```
From now on the buildings are NORSE / VIKING AGE (9th–11th century), in exactly the same style, camera, plot (the same flat pale sandstone square plot), background and three-stage layout as before — but with NO people at all (no scale villager), NO flags or banners, NO windmill sails or water wheels, and NO text.

PALETTE (Viking Age Scandinavia) — replaces the previous palette
- weathered dark timber #5A3E28, pale split timber #9C7A4E, wooden shingles #6B5444
- thatch #B8934A, green turf roofs #6F8F45
- grey fieldstone #8A8378, dark stone #5E574D, iron #5E6670
- painted red #A8322B, painted blue #2F5E9E, gold #C9A227
- birch white #E8E2D0, pine green #2F5A3A, water #4F8FB8

Typical Norse details to use where they fit: long boat-shaped longhouses with gently curved walls and roof ridges, vertical plank or stave walls on low fieldstone footings, steep turf, thatch or shingle roofs, crossed gable boards ending in carved dragon heads, carved door posts, round painted shields hung on walls, wattle fences, raised storehouses on posts, carved runestones. No horned helmets.
```

#### 13.2.2 Binalar (her satır bir mesaj)

| Dosya adı | Prompt |
|---|---|
| ✅ `bina_viking_konak` | `BUILDING: Langhus, the chieftain's longhouse and village centre. STAGE 1: a small longhouse with a green turf roof on a low fieldstone footing, plank walls, one carved wooden door. STAGE 2: a long boat-shaped longhouse with a thatched roof and gently curved ridge, crossed gable boards with carved dragon heads at both ends, a small storehouse beside it. STAGE 3: a great chieftain's hall — a very long longhouse with a shingled curved roof, a carved portal with tall door posts, dragon heads on the gables, round painted shields along the wall, a side annex, a wattle-fenced yard with a carved runestone.` |
| ✅ `bina_viking_depo` | `BUILDING: Skemma, the storehouse for timber, clay and iron. STAGE 1: an open timber lean-to with a turf roof, stacked logs, clay blocks and iron bars under it. STAGE 2: a plank storehouse on a fieldstone footing with a turf roof, barrels and crates outside. STAGE 3: two long plank storehouses joined at a corner, a wooden loading crane with a rope, stacked logs, clay blocks and iron bars.` |
| ✅ `bina_viking_ambar` | `BUILDING: Kornhlada, the grain store. STAGE 1: a small wooden storehouse raised on four wooden posts, a shingled roof, a short ladder. STAGE 2: a two-storey raised storehouse (stabbur) whose upper floor overhangs the lower one, on wooden posts, a shingled roof, grain sacks below. STAGE 3: a large timber granary on a stone footing with a turf roof, the raised storehouse beside it, a wooden cart of grain sacks.` |
| ✅ `bina_viking_kisla` | `BUILDING: Herskali, the war hall where infantry trains. STAGE 1: a small timber hall with a thatched roof, two wooden training posts and a rack of spears and round shields. STAGE 2: a longer war hall inside a wattle-fenced yard with a wooden gate, training posts and a straw target. STAGE 3: a large war hall with round painted shields along both walls and dragon heads on the gables, a palisaded yard with a wooden gate and a wooden watchtower.` |
| ✅ `bina_viking_pazar` | `BUILDING: Kaupang, the trading place. STAGE 1: a few open wooden stalls with plain cloth awnings, furs, amber, dried fish and pottery. STAGE 2: a short row of small plank booths with turf roofs facing a plank-paved lane, barrels and bales. STAGE 3: a trading hall with booths around a plank-paved square, stacked barrels, bales of furs and a small boat resting on wooden stands.` |
| ✅ `bina_viking_siginak` | `BUILDING: Jardhus, the hidden earth cellar where goods are kept safe from raiders. STAGE 1: a small grassy mound with a wooden trapdoor and a barrel. STAGE 2: a larger mound with a fieldstone-framed doorway and steps going down, a small smoke vent on top. STAGE 3: a big mound faced with fieldstone, a heavy carved wooden door, a vent and a carved runestone standing on top.` |
| ✅ `bina_viking_degirmen` | `BUILDING: Kvern, the mill that grinds the grain. STAGE 1: a pair of round hand millstones (quern) on a wooden bench under an open lean-to with a turf roof, grain sacks. STAGE 2: a small horizontal watermill — a plank mill house standing over a little stream on wooden posts (the wheel is hidden under the floor, not visible), a turf roof. STAGE 3: a larger stone-footed mill house on a small stone dam with a millpond, a flour storehouse with a shingled roof beside it, a cart of flour sacks. No visible water wheel.` |
| ✅ `bina_viking_hizarhane` | `BUILDING: Timburhus, the woodworks and boatyard. STAGE 1: a saw pit with a log on trestles under a timber lean-to, piles of logs. STAGE 2: an open timber workshop with stacks of split planks and the curved wooden ribs of a small boat being built. STAGE 3: a boatyard — a long open shed with a shingled roof over a longship hull under construction on wooden stocks, stacks of planks, logs and a tar pot.` |
| ✅ `bina_viking_kiremithane` | `BUILDING: Leirgerd, the clay works. STAGE 1: a small clay pit with a wooden drying rack of clay pots and loom weights. STAGE 2: a domed clay kiln with a glowing fire opening and an open drying shed with a turf roof. STAGE 3: two clay kilns, a long workshop with a turf roof, stacks of pots, clay blocks and loom weights.` |
| ✅ `bina_viking_dokumhane` | `BUILDING: Smidja, the iron smithy. STAGE 1: an open forge with a fieldstone hearth, an anvil and leather bellows under a small turf-roofed lean-to. STAGE 2: a stone-and-timber smithy with a glowing hearth seen through the open front, a smoke hole in the roof, iron bars outside. STAGE 3: a large smithy with a tall clay bloomery furnace beside it, a charcoal pile, iron bars and tools stacked outside.` |
| ✅ `bina_viking_hamam` | `BUILDING: Badstofa, the bath house where wounded warriors recover. STAGE 1: a small turf-roofed bath hut with a smoke hole, a woodpile and a water bucket. STAGE 2: a larger plank bath house with a fieldstone stove chimney and a big wooden tub outside. STAGE 3: a bath hall with two rooms and a shingled roof, a stone-lined hot spring pool beside it with a little steam, a large woodpile.` |
| ✅ `bina_viking_ahir` | `BUILDING: Hesthus, the stable where cavalry trains. STAGE 1: an open timber stable with a turf roof, one stocky Nordic horse and a hay pile. STAGE 2: a stable with a wattle-fenced paddock and two horses, a wooden water trough. STAGE 3: a long timber stable on a stone footing with a shingled roof and a hayloft, a fenced paddock with three horses and hay stacks.` |
| ✅ `bina_viking_silahhane` | `BUILDING: Vapnhus, the armory where equipment is upgraded. STAGE 1: a small workshop with an anvil, racks of spears, axes and round shields under a turf-roofed lean-to. STAGE 2: a plank armory with round red and blue painted shields hung along the walls and weapon racks outside. STAGE 3: a fortified armory with a small wooden tower, mail shirts on wooden stands, racks of axes and swords, shields along the walls.` |
| ✅ `bina_viking_elcilik` | `BUILDING: Thing, the assembly place for diplomacy and alliances. STAGE 1: a low grassy speaker's mound with a few wooden benches around it and one carved runestone. STAGE 2: an open-fronted timber assembly hall with benches inside and a ring of standing stones in front. STAGE 3: a grand assembly hall with carved door posts and dragon heads, a stone circle in front and a flat law rock with a wooden seat.` |
| ✅ `bina_viking_medrese` | `BUILDING: Runahus, the hall of rune carvers and skalds where research is done. STAGE 1: a small carver's hut with a turf roof and two runestones being carved beside it. STAGE 2: a timber hall with a row of painted runestones in front. STAGE 3: a large hall with a carved portal and dragon heads, a ring of red-and-blue painted runestones and one tall memorial runestone.` |
| ✅ `bina_viking_cami` | `BUILDING: Hof, the temple of the old gods. STAGE 1: a small stone altar (hörgr) with a carved wooden pillar inside a low wattle fence. STAGE 2: a small temple hall with a shingled roof, crossed gable boards with dragon heads, a carved door. STAGE 3: a great temple hall in the style of a stave building — tiered shingled roofs, dragon heads on every gable, a carved portal, a covered gallery around it, a large ash tree beside it.` |
| ✅ `bina_viking_saray` | `BUILDING: Konungshöll, the king's hall (only in the capital). STAGE 1: a large longhouse on a stone footing with a shingled roof and carved door posts. STAGE 2: the king's hall with a covered gallery along its side and two smaller halls around a plank-paved courtyard. STAGE 3: a grand royal estate — a huge curved-roof hall with dragon heads and gilded carvings, several halls around a palisaded courtyard, a wooden gatehouse and a tall carved runestone.` |

**Gelince ben:** `tools/bina_resimleri.py viking_<bina>` (arayüz resmi) ve `--hd viking_<bina>` (köyde 2B) ile keser,
`visuals.json`'da `viking:<bina>` kurallarını `sprite_building_model` ile yazar, arsa ölçülerini (`anchor`) ve duman
noktalarını ölçerim.


## 14. Kaynak alanları: Ormanlık, Kil Ocağı, Demir Madeni, Tarla (2026-12-11; 16 resim)

Araziler sekmesindeki 18 altıgen kaynak alanı şimdi kodla kurulan low-poly modellerle duruyor (Görkem: "çok güzel
gözükmüyor"). Binalar gibi Gemini çizimine geçecek. Her arazi türünün 4 aşaması var: **0 işlenmemiş** (seviye 0),
**1** (seviye 1–3), **2** (seviye 4–7), **3** (seviye 8–10). Görkem'in örneği: kesit kenarlı, çimen üstlü izometrik
blok üstünde kayalık dağ (png tree tarzı) — biz aynı fikri bizim altıgenimize uyguluyoruz.

**Önemli — şablon:** oyundaki altıgen, oyunun kamerasından (yukarıdan 30°, 45° dönük) belirli bir açıyla görünüyor;
Gemini bunu kendiliğinden tutturamaz. Bu yüzden **her resimde `art/gemini/sablon_arazi.png`'yi ekle** (boş altıgen
blok, macenta zemin; `tools/arazi_sablonu.gd` üretir) ve Gemini o resmin ÜSTÜNE çizsin. Altıgenin şekli, boyutu ve
konumu birebir aynı kalmalı; ben resimleri altıgene göre keserim ve arazilerin yerine koyarım. Her resim tek aşama
(binalardaki gibi üç aşama yan yana DEĞİL), çünkü şablon tek altıgen.

**Nasıl gönderilir:** Sohbet B'de (bina sohbeti; stil oturmuş olsun). Önce 14.1 mesajını bir kez gönder. Sonra
tablodaki her satır ayrı mesaj: **şablonu ekle**, başına 14.2'deki EDIT cümlesini yaz, ardından satırdaki metni.
Dosyaları `art/gemini/` klasörüne **tablodaki adlarla** kaydet (ör. `arazi_demir_2.png`).

### 14.1 Stil mesajı (bir kez gönder)

```
From now on you will draw RESOURCE FIELD TILES for the same game, in exactly the same hand-painted isometric style,
lighting and palette as the buildings you drew (soft shading, clean dark outlines, warm natural colors). Every
image is an EDIT of the attached template: a single hexagonal block with a grass top and brown earth sides on a
flat magenta (#FF00FF) background. Rules for every tile:
- Keep the hexagonal block EXACTLY as in the template: same shape, same size, same position in the image, same
  camera angle. Do not move, rotate, resize, crop or re-draw the hexagon's outline; you may repaint its top surface
  (grass, soil, rock, crops) and add texture/strata to its earth sides, like a cut-out terrain block.
- Everything stands ON the hexagon's top surface and stays inside its outline (nothing hanging over the edges,
  except tall things like trees and mountains, which may rise high above it into the empty space).
- No people, no animals, no flags or banners, no text, no labels, no frame.
- Keep the background flat magenta (#FF00FF) everywhere outside the block, with no shadow on the background.
- Square image, same resolution as the template.
```

### 14.2 Her resmin başı (şablonu ekleyip)

```
EDIT the attached template image. Keep the hexagonal block exactly where it is (same outline, size and position)
and the magenta background. Draw on top of it:
```

### 14.3 Resimler (her satır bir mesaj: 14.2 + satırdaki metin)

| Dosya adı | Konu |
|---|---|
| ✅ `arazi_orman_0` | `UNTOUCHED WOODLAND: a dense wild forest of tall pines and a few broad-leaved trees covering the whole tile, mossy rocks, ferns and bushes on the forest floor. No buildings, no paths.` |
| ✅ `arazi_orman_1` | `SMALL LOGGING SITE: the same forest but with a small clearing at the front: a few fresh tree stumps, a felled log on two wooden trestles with a two-man saw, an axe stuck in a stump, a small pile of logs. Most of the tile is still forest.` |
| ✅ `arazi_orman_2` | `LOGGING CAMP: a larger clearing with neat stacks of logs, a timber skid track, a small woodcutters' hut with a plank roof, a sawhorse with planks, wood chips on the ground. Trees around the edges.` |
| ✅ `arazi_orman_3` | `LUMBER YARD: a big cleared yard with a roofed open saw shed, tall stacks of cut planks and logs, a wooden cart loaded with timber, a timber crane, a larger lodge. A row of trees at the back edge.` |
| ✅ `arazi_kil_0` | `UNTOUCHED CLAY GROUND: grassy uneven ground with patches of bare reddish-orange clay soil, a small muddy puddle, a few reeds and stones.` |
| ✅ `arazi_kil_1` | `SMALL CLAY PIT: a shallow reddish clay pit dug into the tile, a shovel and a pick, a few wicker baskets of clay, a small heap of wet clay.` |
| ✅ `arazi_kil_2` | `CLAY QUARRY: a deeper stepped clay pit with terraces, wooden ladders and planks, drying racks full of clay bricks and pots, a wheelbarrow of clay.` |
| ✅ `arazi_kil_3` | `LARGE CLAY WORKS: a big terraced reddish quarry with several levels, a wooden ramp, long drying racks with rows of bricks and roof tiles, a small round brick kiln with a chimney, a cart loaded with bricks, a small workers' hut.` |
| ✅ `arazi_demir_0` | `UNTOUCHED ROCKY HILL: a rocky grey mountain outcrop rising from the tile, with rust-brown iron-stained rocks and boulders, a few hardy pine trees and grass patches around its foot.` |
| ✅ `arazi_demir_1` | `SMALL IRON MINE: the same rocky hill with a timber-framed mine entrance (tunnel) cut into its side, a small wooden ore cart with dark iron ore, a pickaxe, a small pile of ore.` |
| ✅ `arazi_demir_2` | `IRON MINE: a larger rocky hill with a sturdy timber-framed mine entrance, short rail tracks coming out with ore carts, heaps of dark iron ore, a small wooden storage shed, a lantern post.` |
| ✅ `arazi_demir_3` | `LARGE IRON MINE: a tall rocky mountain (like a small peak) with two timber mine entrances at different heights, a wooden ore chute, rail tracks with several ore carts, big ore heaps, a wooden hoist/winch tower and a stone-and-timber miners' hut.` |
| ✅ `arazi_tarla_0` | `UNTOUCHED MEADOW: wild grassland with tall grass, wildflowers and a couple of small bushes; no crops, no fences.` |
| ✅ `arazi_tarla_1` | `SMALL FIELD: a small plowed field with neat brown furrows and young green sprouts covering part of the tile, a hoe leaning on a short wooden fence, the rest is meadow.` |
| ✅ `arazi_tarla_2` | `WHEAT FIELD: most of the tile is a golden wheat field in neat rows, a simple scarecrow, a low wattle fence along one edge, a narrow dirt path.` |
| ✅ `arazi_tarla_3` | `RICH FARMLAND: the whole tile is a ripe golden wheat field in rows, several round haystacks, a small wooden granary on stilts, a wooden cart with sheaves, a wattle fence.` |

**Gelince ben:** resimleri macenta zeminden ayırır, şablondaki altıgene göre hizalayıp keserim ve Araziler'deki
alan modellerinin yerine 2B çizim olarak koyarım (binalardaki `SpriteBuildingModel` kalıbı; seviye 0 / 1 / 4 / 8 →
aşama 0 / 1 / 2 / 3). Şablon yeniden gerekirse: `godot --path . -s res://tools/arazi_sablonu.gd -- art/gemini/sablon_arazi.png`.

### 14.4 Kare çizilen 6 arazinin yeniden çizimi (2026-12-11 gece)

Gemini Ormanlık 0–3 ve Tarla 0–1'i **kare** blok olarak çizdi; Araziler altıgen ızgara olduğu için kullanılamaz. Şablon
yerine beğenilen bir altıgen arazi resmini ekleyerek yaptır (Gemini kendi çizdiği bloğu daha iyi taklit ediyor).
Her mesaja **`arazi_kil_0.jpg`'yi ekle** ve önce şu cümleyi, ardından §14.3'teki o arazinin satırını yaz:

```
EDIT: Use the attached tile ONLY as a shape reference. Draw a NEW tile on a flat magenta (#FF00FF) background with
EXACTLY the same HEXAGONAL block as the attached image: same six-sided outline, same size, same position in the
image, same camera angle and the same earth-side thickness. Replace only the top surface and what stands on it.
The block must be a HEXAGON, never a square or diamond. Draw on top of it:
```

| Dosya adı | Durum |
|---|---|
| ✅ `arazi_orman_0`, `arazi_orman_1`, `arazi_orman_2`, `arazi_orman_3` | kare çizildi, altıgen yeniden |
| ✅ `arazi_tarla_0`, `arazi_tarla_1` | kare çizildi, altıgen yeniden |

**Yeniden çizimler geldi (2026-12-11 gece).** Ormanlık 0, 2, 3 ve Tarla 0 altıgen; Ormanlık 1 ve Tarla 1 yine köşeli.
Eski kare çizimler `art/gemini/_kare/`'de. Ayrıca 16 resmin hiçbiri şablonun altıgenini birebir tutmadı (blok şablondan
büyük, toprak yanları kalın; Kil 0, Demir 0 ve Tarla 3 kare). Görkem "olduğu gibi dene" dedi: 16'sı da oyunda
(CLAUDE.md §4.44; ölçeklenip basıklaştırılarak). Kötü duran olursa yalnızca o yeniden çizdirilir.


## 15. Feodal Japonya (2026-12-11)

Dördüncü medeniyet **Feodal Japonya** (CLAUDE.md §4.43). Oyunda şimdilik birliklerin portre ve çizimleri Osmanlı
karşılıklarınınki, binalar Osmanlı görünümünde; simgeler (SVG), bayrak, haritadaki Japon kalesi, köy minyatürü, Japon
suru ve sokaklar kodla yapıldı. Gelince karakterler `tools/figur_resimleri.py` ve `tools/portre_resimleri.py` ile
(`japon_<rol>`; rol → kimlik: mizrakci ashigaru, gozcu shinobi, kilic samuray, akinci kiba_musha, gocer kaitakusha,
subasi daikan, yeniceri hatamoto, hero hero_japon), amblem `tools/amblem_resimleri.py` ile `civ_japon.png`, Bushō'nun
katmanları `tools/kahraman_katman.py japon` ile, binalar `tools/bina_resimleri.py japon_<bina>` (+ `--hd`) ile kesilir.

**Görkem'in örnek samurayı hakkında:** gönderdiğin resim filigranlı bir stok görsel (lisansı yok); Gemini'ye
**yükleme**. Beğendiğin havayı (siyah lake zırh, bronz bağcıklar, altın boynuzlu kabuto, yüz maskesi, iki elle tutulan
katana) aşağıdaki Samuray satırına sözle yazdım.

**Nasıl:** karakterler Sohbet A'da (portrede §1.1, tam boyda §1.2 FORMAT satırı + konu), amblem §3.1'in FORMAT
satırıyla, binalar Sohbet B'de (§15.2). Hükümdarlar için yalnızca portre. Hiçbir resimde yazı veya kanji olmasın;
"yükselen güneş" (ışınlı güneş) bayrağı çizilmesin (siyasi olarak hassas), armalarda tomoe, çiçek vb. kullanılsın.

| Dosya adı | Prompt / konu |
|---|---|
| ✅ `portre_japon_mizrakci` / ✅ `figur_japon_mizrakci` | `SUBJECT: Japanese ashigaru, a foot soldier recruited from the villages. A black lacquered conical jingasa hat with a small red three-comma (tomoe) crest, a simple chest armor of black lacquered iron plates over an indigo cotton jacket, white leg wraps and straw sandals, a long straight yari spear. Young, weather-beaten, steady.` |
| ✅ `portre_japon_gozcu` / ✅ `figur_japon_gozcu` | `SUBJECT: Japanese shinobi scout. Dark indigo clothes with a hood and a cloth mask showing only the eyes, a short straight sword strapped on his back, a pouch of shuriken at the belt; one hand raised to his brow as he looks into the distance. Lean and alert.` |
| ✅ `portre_japon_kilic` / ✅ `figur_japon_kilic` | `SUBJECT: Japanese samurai. Full black lacquered armor of laced lamellar plates with dark bronze lacing and large square shoulder guards, a black lacquered kabuto helmet with tall golden kuwagata horns in front and a flared neck guard, a dark iron menpo half-mask with a stern moustache over the lower face, a katana held in both hands at a ready guard, a short wakizashi at the belt. For the full-body image a strong wide stance, knees bent. Fierce, disciplined.` |
| ✅ `portre_japon_akinci` / ✅ `figur_japon_akinci` | `SUBJECT: Japanese mounted samurai (kiba musha). Red lacquered armor with white lacing, a kabuto with a small golden crescent crest, a billowing red horo cloak on his back, a tall asymmetric yumi bow in his hand and a quiver of arrows, riding a stocky bay Japanese horse with a red tasselled harness. For the full-body image show the whole horse and rider.` |
| ✅ `portre_japon_gocer` / ✅ `figur_japon_gocer` | `SUBJECT: Japanese pioneer farmer (kaitakusha) going to open new rice fields. A wide straw sugegasa hat, a straw rain cape over a patched brown kimono tucked up at the knees, straw sandals, a hoe over his shoulder and a cloth bundle. Older man with a thin grey beard, tough but kind face.` |
| ✅ `portre_japon_subasi` / ✅ `figur_japon_subasi` | `SUBJECT: Japanese daikan, the lord's magistrate who takes over towns. A formal dark blue kamishimo with stiff winged shoulders over a grey kimono, two swords at his sash, a black lacquered gunbai war fan with a gold rim held in one hand, a rolled document in the other. Middle-aged, shaved pate with a topknot, stern and clever look.` |
| ✅ `portre_japon_yeniceri` / ✅ `figur_japon_yeniceri` | `SUBJECT: Japanese hatamoto, an elite bannerman of the lord's guard. Magnificent deep red lacquered armor with gold lacing and gilded fittings, a kabuto with a tall golden crest shaped like a three-comma tomoe and a red neck guard, a red lacquered menpo half-mask, a long naginata polearm with a curved blade. Proud and motionless.` |
| ✅ `portre_japon_hero` | `SUBJECT: the player's hero, a young Japanese samurai general (bushō). Black lacquered armor with blue lacing under a sleeveless dark green jinbaori surcoat with a white tomoe crest, a kabuto with a golden crescent-moon crest, face uncovered. Clean-shaven, black hair tied in a topknot, determined face.` |
| ✅ `amblem_japon` | `SUBJECT: Feudal Japan emblem: a round black lacquered crest disc (#2E2A28) with a thick gold rim, in the middle a golden three-comma tomoe crest, two crossed katanas behind the disc, a few pink cherry blossom petals. No letters, no rays of a sun.` |
| ✅ `portre_hukumdar_takeda` | `SUBJECT: Takeda Shingen, the Tiger of Kai. A big man with a thick black beard and a shaved head under a red-lacquered kabuto with a long flowing white yak-hair crest, a dark armor, a gunbai war fan in his hand, fierce confident eyes.` |
| ✅ `portre_hukumdar_nobunaga` | `SUBJECT: Oda Nobunaga, the warlord who began uniting Japan. A thin face with a sharp thin moustache and a small chin beard, a topknot, a black and gold formal garment with a crest, a bold arrogant look.` |
| ✅ `portre_hukumdar_hideyoshi` | `SUBJECT: Toyotomi Hideyoshi, the peasant who became ruler of Japan. A small wiry man with a lively wrinkled face and a thin moustache, a tall black lacquered court hat, a rich gold and red brocade robe, a shrewd smile.` |
| ✅ `portre_hukumdar_ieyasu` | `SUBJECT: Tokugawa Ieyasu, the patient founder of a long peace. A round calm face, a small moustache, a black court hat, a plain dark brown robe with a hollyhock-leaf crest, wise and watchful eyes.` |

### 15.1 Japon Bey'i (Bushō): taban figür ve teçhizat katmanları

§6–§7'deki yolun aynısı. Önce taban, sonra her eşya **taban resim eklenerek** §6.2'deki `EDIT the attached image…`
mesajı + aşağıdaki eşya satırıyla. Binekler ortak (yeniden yapılmaz). Taban, diğer tabanlarla **aynı poz ve boyutta**
olmalı: Osmanlı tabanını (`kahraman_osm_taban`) ekle ve mesajın başına
`Use exactly the same pose, framing and size as the attached figure, but draw a different man as described below.`
yaz. Portre (`portre_japon_hero`) aynı adamı göstermeli. Japon savaşçısı elde kalkan taşımadığı için kalkan yuvasında
komutan yelpazeleri var (sol elde, aynı yerde).

| Dosya adı | Konu |
|---|---|
| ✅ `kahraman_japon_taban` | `SUBJECT: the player's hero, a young Japanese samurai (bushō), as a BASE FIGURE with NO equipment: only a plain undyed short kimono and grey hakama trousers, white tabi socks and straw sandals, a simple cloth sash; bare head with black hair tied in a topknot. NO armor, NO helmet, NO surcoat, NO sword, NO fan. Clean-shaven, athletic build, noble and determined face. POSE (very important, every piece of equipment will later be added onto this exact pose): standing upright in three-quarter view facing right, feet a little apart, weight on both legs; his right arm hangs slightly away from the body with the right hand closed in a loose fist at hip height, knuckles forward, as if gripping an invisible sword hilt pointing down; his left forearm is bent forward at waist height, left hand closed, as if holding something small. Arms and legs must not cover the torso, so armor can be added later.` |
| ✅ `kahraman_japon_zirh_0` | `ITEM: a padded indigo cotton armor vest with quilted rows, tied at the front, reaching the hips over the kimono. Do not add a helmet, weapon or fan.` |
| ✅ `kahraman_japon_zirh_1` | `ITEM: a simple foot soldier's chest armor — black lacquered horizontal iron plates covering the torso, with a short skirt of plates at the hips, tied with dark cords. Do not add a helmet, weapon or fan.` |
| ✅ `kahraman_japon_zirh_2` | `ITEM: a laced lamellar samurai armor — dark blue silk lacing over black lacquered small plates, large square shoulder guards, armored sleeves and a plated skirt to the thighs. Do not add a helmet, weapon or fan.` |
| ✅ `kahraman_japon_zirh_3` | `ITEM: a magnificent general's armor — deep red lacquered plates with gold lacing and gilded edges, large shoulder guards, a sleeveless black jinbaori surcoat over it with a golden tomoe crest on the back. Do not add a helmet, weapon or fan.` |
| ✅ `kahraman_japon_migfer_0` | `ITEM: a white cloth hachimaki headband tied around his forehead, the knot at the back. Do not add armor, weapon or fan.` |
| ✅ `kahraman_japon_migfer_1` | `ITEM: a black lacquered iron jingasa — a low wide conical hat-helmet with a small red crest, tied under the chin. Do not add armor, weapon or fan.` |
| ✅ `kahraman_japon_migfer_2` | `ITEM: a black lacquered kabuto — a riveted iron bowl with a flared five-plate neck guard and small turned-back side wings, a small gold crescent crest in front. Face uncovered. Do not add armor, weapon or fan.` |
| ✅ `kahraman_japon_migfer_3` | `ITEM: a magnificent kabuto — black lacquered bowl with gilded rivets, tall golden kuwagata horns in front, a red-laced flared neck guard, gilded side wings. Face uncovered (no mask). Do not add armor, weapon or fan.` |
| ✅ `kahraman_japon_silah_0` | `ITEM: a tanto — a short Japanese dagger with a white wrapped grip and a small round guard, its hilt gripped in his right fist, the blade pointing down. Only his right hand holds it; do not change his pose. Do not add armor, helmet or fan.` |
| ✅ `kahraman_japon_silah_1` | `ITEM: a wakizashi — a short curved Japanese sword with a black wrapped grip and a round iron guard, its hilt gripped in his right fist, the blade pointing down. Only his right hand holds it; do not change his pose. Do not add armor, helmet or fan.` |
| ✅ `kahraman_japon_silah_2` | `ITEM: a katana — a long gently curved single-edged blade with a visible wavy temper line, a black and white diamond-wrapped grip and a round dark iron guard, its hilt gripped in his right fist, the blade pointing down and slightly forward. Only his right hand holds it; do not change his pose. Do not add armor, helmet or fan.` |
| ✅ `kahraman_japon_silah_3` | `ITEM: a legendary tachi — a long deeply curved blade of bright polished steel, a gold-fitted guard and pommel cap, a red silk-wrapped grip, its hilt gripped in his right fist, the blade pointing down and slightly forward. No letters. Only his right hand holds it; do not change his pose. Do not add armor, helmet or fan.` |
| ✅ `kahraman_japon_kalkan_0` | `ITEM: a closed iron war fan (tessen) — black iron ribs, held in his left hand in front of him at waist height. It must not hide his face. Do not add armor, helmet or weapon.` |
| ✅ `kahraman_japon_kalkan_1` | `ITEM: an open folding war fan (gunsen) — cream paper with a plain red disc in the middle and black ribs, held open in his left hand in front of him at waist height, seen at an angle. No rays around the disc. It must not hide his face. Do not add armor, helmet or weapon.` |
| ✅ `kahraman_japon_kalkan_2` | `ITEM: a gunbai — a flat oval commander's war fan of black lacquered wood with a gold rim and a short handle, held in his left hand in front of him at waist height, seen at an angle. It must not hide his face. Do not add armor, helmet or weapon.` |
| ✅ `kahraman_japon_kalkan_3` | `ITEM: a magnificent gunbai — a flat oval war fan of gilded lacquer with a black three-comma tomoe crest, a red silk tassel hanging from the handle, held in his left hand in front of him at waist height, seen at an angle. No letters. It must not hide his face. Do not add armor, helmet or weapon.` |

**Gelince ben:** `tools/portre_resimleri.py`, `figur_resimleri.py`, `amblem_resimleri.py` ve `kahraman_katman.py japon`
çalıştırıp `visuals.json`'daki geçici yolları (`ashigaru` → `ashigaru.png` …, `hero_japon` portresi, `civ_japon.png`,
hükümdar portreleri) değiştiririm. Dosyaları `art/gemini/` klasörüne (ana proje klasörü) koyman yeter.

### 15.2 Japon binaları (17 resim; köyde 2B çizim olarak kullanılacak)

Osmanlı ve Viking binaları gibi çizimin kendisi köyde gösterilecek (CLAUDE.md §4.37). Resimler baştan **temiz**: insan
yok, bayrak/sancak yok, dönen parça (su çarkı) yok, yazı ve kanji yok. Hayvanlar (Umaya'daki atlar) kalabilir. Sur bu
sete girmiyor: Japon suru (Ishigaki) oyunda kodla yapılıyor.

**Nasıl gönderilir:** Sohbet B'de (bina sohbeti ya da yeni sohbette önce §4 stil mesajı). Önce §15.2.1 palet mesajını
bir kez gönder. Her bina mesajına beğendiğin bir temiz çizimi (ör. `bina_osm_konak_temiz`) ekleyip başına
`Match the style, camera and plot of the attached image exactly.` yaz: arsa ve kamera aynı kalsın (köyde arsaya oturtma
buna bağlı). Dosyaları `art/gemini/` klasörüne **tablodaki adlarla** kaydet.

#### 15.2.1 Japon palet mesajı (bir kez gönder)

```
From now on the buildings are JAPANESE, SENGOKU / EARLY EDO PERIOD (16th–17th century), in exactly the same style, camera, plot (the same flat pale sandstone square plot), background and three-stage layout as before — but with NO people at all (no scale villager), NO flags or banners, NO water wheels or other moving parts, and NO text or kanji. Never draw a rising-sun flag.

PALETTE (feudal Japan) — replaces the previous palette
- white lime plaster #EFEBE2, dark stained timber #3A2E28, natural cypress wood #B08A5E
- dark grey kawara roof tiles #4A525C, copper-green roof accents #5E8C7A
- grey castle stone (ishigaki) #8C8579, dark stone #6E685E, raked white gravel #E2DDD0
- vermilion lacquer #B23A2A, black lacquer #2E2A28, gold #C9A24A
- tatami straw #CDBE8A, paper screens #F2EEE4, pine green #2F5A3A, cherry blossom pink #E7A6B6, water #4F8FB8

Typical Japanese details to use where they fit: wide curved eaves with dark tile roofs, hip-and-gable (irimoya) roofs with decorative gable boards, sloped stone bases (ishigaki), white plaster walls with dark timber bands, wooden lattice windows and sliding paper screens, verandas (engawa), noren cloth curtains in doorways, stone lanterns, small pine and cherry trees, raked gravel, bamboo fences, red torii gates at shrines.
```

#### 15.2.2 Binalar (her satır bir mesaj)

| Dosya adı | Prompt |
|---|---|
| ☑️ `bina_japon_konak` | `BUILDING: Tenshu, the lord's residence and castle keep at the centre of the village. STAGE 1: a single-storey wooden residence on a low stone base with a dark tile hip-and-gable roof, a veranda and sliding paper screens. STAGE 2: a two-storey white-plastered keep on a sloped stone base, wide curved eaves on each storey, small lattice windows, a stone lantern beside it. STAGE 3: a grand three-storey castle keep — tall sloped ishigaki stone base, white plaster walls with dark timber bands, layered curved roofs with decorative gables, golden fish ornaments (shachihoko) on the top ridge, a small walled forecourt with a pine tree.` |
| ☑️ `bina_japon_depo` | `BUILDING: Kura, the storehouse for timber, clay and iron. STAGE 1: an open timber shed with a tile roof, stacked logs, clay blocks and iron bars under it. STAGE 2: a thick-walled white plaster storehouse (dozo) on a stone base with a heavy dark door and a tile roof, crates outside. STAGE 3: two white plaster storehouses with black lower walls in a diamond tile pattern (namako) joined by a covered passage, a wooden loading frame, stacked logs, clay blocks and iron bars.` |
| ☑️ `bina_japon_ambar` | `BUILDING: Kome-gura, the rice granary. STAGE 1: a small wooden storehouse raised on wooden stilts with a thatched roof and a short ladder. STAGE 2: a larger raised granary of dark planks with a tile roof, straw rice bales (tawara) stacked below. STAGE 3: a long white-plastered granary on a stone base with two tile roofs, many rice bales stacked outside, a wooden cart of rice bales.` |
| ☑️ `bina_japon_kisla` | `BUILDING: Dojo, the training hall where infantry trains. STAGE 1: a small wooden practice hall with a tile roof and an open front, a rack of wooden practice swords and spears. STAGE 2: a larger dojo with a veranda inside a bamboo-fenced yard with straw training posts and archery targets. STAGE 3: a large training compound — a big dojo with layered curved roofs, a walled yard with a roofed gate, an archery range with targets, racks of spears and a small watchtower.` |
| ☑️ `bina_japon_pazar` | `BUILDING: Ichiba, the market. STAGE 1: a few open wooden stalls under cloth awnings with rice sacks, fish, pottery and rolls of cloth. STAGE 2: a short row of two-storey wooden shophouses (machiya) with lattice fronts and noren curtains facing a lane, goods displayed in front. STAGE 3: a busy market street — machiya on both sides of a stone-paved lane, a large merchant house with a white plaster storehouse behind it, stacked barrels and bales, a stone lantern.` |
| ☑️ `bina_japon_siginak` | `BUILDING: Kakushi-gura, the hidden cellar where goods are kept safe from raiders. STAGE 1: a small grassy mound with a wooden hatch and a bamboo fence. STAGE 2: a larger mound with a stone-framed doorway and steps going down, a small roof over the entrance. STAGE 3: a hillside cellar faced with fitted castle stone, a heavy dark wooden door with iron bands, a small shrine and a stone lantern on top.` |
| ☑️ `bina_japon_degirmen` | `BUILDING: Suisha, the rice mill. STAGE 1: a wooden rice-pounding mortar with a foot-operated pestle under a thatched lean-to, rice sacks. STAGE 2: a wooden mill house beside a small stream with a stone mortar inside seen through the open side, a tile roof (no water wheel shown). STAGE 3: a large mill house on a stone base beside a millpond with a wooden flume, a white plaster rice storehouse beside it, a cart of rice bales. No visible water wheel.` |
| ☑️ `bina_japon_hizarhane` | `BUILDING: Kobiki-ba, the timber yard. STAGE 1: a log on wooden trestles under a thatched lean-to with a long two-man saw resting on it, piles of logs. STAGE 2: an open timber workshop with a tile roof, stacks of sawn cypress planks and beams. STAGE 3: a large timber yard — a long open shed with a tile roof, tall stacks of planks and beams, a log pond with floating logs, a wooden crane frame.` |
| ☑️ `bina_japon_kiremithane` | `BUILDING: Kawara-gama, the roof tile and pottery works. STAGE 1: a small clay pit with a wooden rack of drying clay tiles and pots. STAGE 2: a domed clay kiln with a glowing fire opening and an open drying shed with a tile roof. STAGE 3: a long climbing kiln (noborigama) stepping up a slope, a workshop with a tile roof, stacks of dark roof tiles and pots.` |
| ☑️ `bina_japon_dokumhane` | `BUILDING: Tatara, the iron smelting works. STAGE 1: an open forge with a stone hearth, an anvil and a box bellows under a small tile-roofed lean-to. STAGE 2: a timber smithy with a glowing hearth seen through the open front and a smoke vent on the roof ridge, iron bars outside. STAGE 3: a large tatara smelting hall with a tall roof and smoke vent, a long clay furnace glowing inside, piles of charcoal and iron sand, iron blooms stacked outside.` |
| ☑️ `bina_japon_hamam` | `BUILDING: Sento, the bath house where wounded warriors recover. STAGE 1: a small wooden bath hut with a tile roof, a wooden tub and a woodpile. STAGE 2: a larger bath house with a tall chimney for the boiler, a noren curtain at the entrance and a stone-lined outdoor bath with a little steam. STAGE 3: a grand bath house with layered curved roofs, a walled garden with a steaming stone hot spring pool (onsen), rocks, a pine tree and a stone lantern.` |
| ☑️ `bina_japon_ahir` | `BUILDING: Umaya, the stable where cavalry trains. STAGE 1: an open wooden stable with a thatched roof, one stocky bay Japanese horse and a hay pile. STAGE 2: a stable with a tile roof and a bamboo-fenced paddock with two horses, a wooden water trough. STAGE 3: a long stable on a stone base with a tile roof, a fenced riding ground with three horses, an archery target post for mounted archery, hay stacks.` |
| ☑️ `bina_japon_silahhane` | `BUILDING: Bugu-gura, the armory where equipment is upgraded. STAGE 1: a small workshop with an anvil and racks of spears and bows under a tile-roofed lean-to. STAGE 2: a white plaster armory with racks of spears and naginata outside and a suit of lacquered armor on a wooden stand. STAGE 3: a fortified armory on a stone base with a small two-storey corner tower, several armor stands, racks of swords, spears and bows.` |
| ⏳ `bina_japon_elcilik` | `BUILDING: Yashiki, the residence for envoys, diplomacy and alliances. STAGE 1: a modest wooden guest house with a veranda and a small gate. STAGE 2: a walled residence with a roofed wooden gate, a reception hall with sliding screens and a small garden. STAGE 3: a grand daimyo residence — a large reception hall with layered roofs, an ornate roofed gate with copper-green accents, a garden with a pond, a stone bridge and a stone lantern.` |
| ☑️ `bina_japon_medrese` | `BUILDING: Terakoya, the temple school where research is done. STAGE 1: a small wooden schoolroom with a veranda and low writing desks seen through open screens. STAGE 2: a temple school with a tile roof, a bell on a small frame and a raked gravel courtyard. STAGE 3: a large temple academy with layered curved roofs, a covered corridor, a bell tower and a library storehouse, a raked gravel garden with rocks.` |
| ☑️ `bina_japon_cami` | `BUILDING: Jinja, the Shinto shrine. STAGE 1: a small wooden shrine on a stone base with a red torii gate in front and a stone lantern. STAGE 2: a shrine hall with a curved copper-green roof, a red torii gate, a purification water basin under a small roof, two stone guardian lions. STAGE 3: a grand shrine complex — a large worship hall with a curved roof and gilded fittings, a row of vermilion torii gates leading to it, a red two-storey gate, stone lanterns and a sacred tree tied with a rope.` |
| ☑️ `bina_japon_saray` | `BUILDING: Gosho, the lord's palace (only in the capital). STAGE 1: a large wooden residence on a stone base with a hip-and-gable roof and a veranda. STAGE 2: a palace hall with a long covered corridor and a second hall around a raked gravel courtyard, a roofed gate. STAGE 3: a magnificent palace — several halls with layered curved roofs and gilded ornaments, a grand ornate gate with copper-green and gold details, a walled garden with a pond, a stone bridge, pines and cherry trees.` |

**Gelince ben:** `tools/bina_resimleri.py japon_<bina>` (arayüz resmi) ve `--hd japon_<bina>` (köyde 2B) ile keser,
`visuals.json`'da `japon:<bina>` kurallarını `sprite_building_model` ile yazar, arsa ölçülerini (`anchor`) ve duman
noktalarını ölçerim.


### 15.3 Japon binalarının eksik aşamaları (2026-12-13; 30 resim + Konak 1 resim)

**Durum:** §15.2'de Gemini her binayı **tek resim** çizdi (üç aşama yan yana değil). Oyunda her binanın üç aşamasında
aynı çizim duruyor: Japon köyü seviye 1'den 10'a hiç büyümüyor. Diğer medeniyetlerde bina aşama 3'te belirgin büyüyor,
bu yüzden bazı Japon binaları yüksek seviyede karşılıklarından çok küçük kalıyor (köyde ölçüldü, yükseklik / alan):

| Bina | Japon (her seviyede) | Osmanlı aşama 3 | Viking aşama 3 |
|---|---|---|---|
| Gosho (Saray) | 3,9 m / 12 m² | 6,4 m / 17 m² | 4,9 m / 16 m² |
| Terakoya (Medrese) | 4,1 m / 12 m² | 6,0 m / 16 m² | 6,2 m / 20 m² |
| Dojo (Kışla) | 3,6 m / 11 m² | 4,7 m / 16 m² | 5,5 m / 18 m² |
| Umaya (Ahır) | 3,7 m / 11 m² | 4,7 m / 15 m² | 5,9 m / 19 m² |
| Kawara-gama (Kiremithane) | 3,6 m / 11 m² | 4,8 m / 15 m² | 4,0 m / 13 m² |

Tenshu (Konak) aynı gün geçici olarak ölçekle büyütüldü (CLAUDE.md §4.43); yeni çizimler gelince ölçek yeniden ölçülür.

**Karar:** var olan tek çizim her binanın **aşama 2**'si sayılır (Konak'ınki aşama 3: büyük kale); Gemini'den her bina
için **aşama 1** (daha küçük, mütevazı) ve **aşama 3** (daha büyük, görkemli) istenir. Konak'ın aşama 1'i zaten var:
`bina_japon_konak_tek_katli_yedek` (tek katlı konut); yalnızca aşama 2 istenir. **Öncelik:** önce tablodaki 5 bina
ve Konak (1. grup, 11 resim); geri kalanı (2. grup, 20 resim) sonra.

**Nasıl gönderilir:** Japon binalarını çizdiğin sohbette (yoksa yeni sohbette önce §4 stil mesajı, sonra §15.2.1 palet
mesajı) önce aşağıdaki §15.3.1 mesajını bir kez gönder. Sonra **her resim ayrı mesaj**: o binanın var olan çizimini
(`art/gemini/bina_japon_<bina>.png`) ekle ve tablodaki satırı gönder. Gemini üç aşamayı bir resimde çizmeye
kalkarsa ya da arsayı büyütüp küçültürse aynı mesajı "One stage only, same plot size as the attached image." diye
yinele. Dosyaları `art/gemini/` klasörüne **tablodaki adlarla** kaydet (ör. `bina_japon_kisla_1.png`,
`bina_japon_kisla_3.png`); var olan `bina_japon_<bina>.png` dosyalarına dokunma.

#### 15.3.1 Kurallar mesajı (bir kez gönder)

```
Next task: the Japanese buildings you drew earlier each came as ONE single image. Now I need their other upgrade stages, ONE STAGE PER IMAGE. In every message I attach one of your earlier Japanese building images and tell you which stage it is (usually STAGE 2, medium) and which stage to draw now.

RULES for every image:
- Exactly the same style, camera angle (orthographic isometric, looking down 30 degrees, one plot corner toward the viewer), lighting, background and ground texture as the attached image.
- The plot — the patch of ground the building stands on — must have EXACTLY the same size, shape and position in the frame as in the attached image. Do not zoom in or out. Only the building on the plot changes.
- STAGE 1 is smaller and humbler than stage 2: lower, simpler, fewer buildings, it uses clearly less of the plot (more bare ground around it).
- STAGE 3 is larger and grander than stage 2: it fills the whole plot and rises clearly higher — its highest roof about one and a half times as high above the plot as in the attached image — with more buildings, more roofs, a second or third storey and richer details. Do NOT only make it wider: a wide low compound is wrong; the main building must be TALLER than in the attached image.
- Keep the identity of the attached building (same materials, roof type and colours), so the three stages read as ONE building growing over time.
- No people, no flags or banners, no new moving parts, no text or kanji, never a rising-sun flag. Animals (horses) may stay.
- One image with one building at one stage — never several stages side by side.
```

#### 15.3.2 Resimler (her satır bir mesaj; ekteki resim: `bina_japon_<bina>.png`)

**1. grup (öncelikli):**

| Dosya adı | Prompt |
|---|---|
| ✅ `bina_japon_saray_1` | `The attached image is STAGE 2 of Gosho, the lord's palace. Draw STAGE 1: a single large wooden residence on a low stone base with a hip-and-gable tile roof and a veranda, a simple low fence and a small gate, a lot of bare raked gravel around it. No second hall, no courtyard walls.` |
| ✅ `bina_japon_saray_3` | `The attached image is STAGE 2 of Gosho, the lord's palace. Draw STAGE 3: a magnificent palace filling the whole plot — a tall two-storey main hall with layered curved roofs and gilded ornaments in the middle, several connected halls with covered corridors around it, a grand ornate roofed gate with copper-green and gold details, white plaster walls with tiled tops around everything, a garden with a pond, a stone bridge, pines and cherry trees.` |
| ✅ `bina_japon_medrese_1` | `The attached image is STAGE 2 of Terakoya, the temple school where research is done. Draw STAGE 1: a small single wooden schoolroom with a tile roof and a narrow veranda, low writing desks seen through open paper screens, a few stepping stones; no courtyard wall.` |
| ✅ `bina_japon_medrese_3` | `The attached image is STAGE 2 of Terakoya, the temple school. Draw STAGE 3: a large temple academy filling the whole plot — a two-storey main hall with layered curved roofs, a covered corridor to a second hall, a tall bell tower with a bronze bell, a white plaster library storehouse, a raked gravel garden with rocks and a pine tree, a roofed gate.` |
| ✅ `bina_japon_kisla_1` | `The attached image is STAGE 2 of Dojo, the training hall where infantry trains. Draw STAGE 1: a small wooden practice hall with a tile roof and an open front, a rack of wooden practice swords and spears beside it, one straw training post; no walled yard.` |
| ✅ `bina_japon_kisla_3` | `The attached image is STAGE 2 of Dojo, the training hall. Draw STAGE 3: a large training compound filling the whole plot — a big two-storey dojo with layered curved roofs on a stone base, a walled yard with a roofed gate, an archery range with targets, racks of spears, straw training posts and a small wooden watchtower in one corner.` |
| ✅ `bina_japon_ahir_1` | `The attached image is STAGE 2 of Umaya, the stable where cavalry trains. Draw STAGE 1: a small open wooden stable with a thatched roof, one stocky bay Japanese horse tied at the front, a hay pile and a short simple fence.` |
| ✅ `bina_japon_ahir_3` | `The attached image is STAGE 2 of Umaya, the stable. Draw STAGE 3: a long two-storey stable on a stone base filling the back of the plot, a tile roof with a hayloft above the stalls, a large fenced riding ground with three horses, an archery target post for mounted archery, hay stacks and a wooden water trough.` |
| ✅ `bina_japon_kiremithane_1` | `The attached image is STAGE 2 of Kawara-gama, the roof tile and pottery works. Draw STAGE 1: a small clay pit, a wooden rack of drying clay tiles and pots under a small thatched lean-to, a heap of clay; no kiln building yet.` |
| ✅ `bina_japon_kiremithane_3` | `The attached image is STAGE 2 of Kawara-gama, the roof tile and pottery works. Draw STAGE 3: a long climbing kiln (noborigama) with several chambers stepping up a slope across the plot, two tall brick chimneys, a two-storey workshop with a tile roof, a drying shed, tall stacks of dark roof tiles and pots.` |
| ✅ `bina_japon_konak_2` | `The attached image is STAGE 3 of Tenshu, the lord's castle keep. Draw STAGE 2: a two-storey white-plastered keep on a sloped ishigaki stone base, wide curved eaves on each storey, small lattice windows, a short white plaster wall with a roofed gate in front, a stone lantern and a pine tree. Clearly smaller and lower than the attached castle: no moat, no bridges, no side towers.` |

**2. grup (✅ oyunda, 2026-12-13 gece; Gemini aşama 3'lerin çoğunu yine geniş ama aşama 2'den alçak çizdi: Depo,
Ambar, Hızarhane, Hamam, Silahhane, İbadethane. Köyde seviye 2 / 5 / 10'da çizilip bakıldı; avlularla dolu arsa büyüme
olarak okunuyor, ölçeklenmedi):**

1. grupta Gemini aşama 3'leri arsayı dolduracak kadar geniş ama aşama 2'den **alçak** çizdi (Saray, Medrese, Kışla,
Ahır): oyunda bina seviye arttıkça küçülüyormuş gibi görünüyor. Kurallar mesajı bu yüzden güncellendi ("Do NOT only
make it wider"); yeni sohbet açmadıysan önce §15.3.1'i **yeniden** gönder. Aşama 3 yine alçak gelirse aynı mesajı
`The main building must be clearly TALLER than in the attached image, with a second and third storey.` diye yinele.
Zemin 1. gruptaki gibi düz açık gri olabilir (ben kesiyorum); ekte her zaman o binanın var olan çizimi
(`art/gemini/bina_japon_<bina>.png`). Dosyaları tablodaki adlarla `art/gemini/`'ye kaydet.

**1. grup, isteğe bağlı yeniden çizim (alçak gelen iki aşama 3):** oyunda Saray aşama 3 (2,2 m) aşama 2'den (2,5 m),
Medrese aşama 3 (2,1 m) aşama 2'den (3,0 m) alçak. Beğenirsen eskisinin üzerine aynı adla kaydet; ekte yine
`bina_japon_<bina>.png`.

| Dosya adı | Prompt |
|---|---|
| ✖ (yerini §15.4 aldı) `bina_japon_saray_3` | `The attached image is STAGE 2 of Gosho, the lord's palace. Draw STAGE 3: a magnificent palace filling the whole plot whose main hall is clearly TALLER than in the attached image — a three-storey main hall with layered curved roofs and gilded ornaments rising high in the middle, connected halls and covered corridors around it, a grand roofed gate with copper-green and gold details, white plaster walls with tiled tops, a garden with a pond, pines and cherry trees.` |
| ✖ (yerini §15.4 aldı) `bina_japon_medrese_3` | `The attached image is STAGE 2 of Terakoya, the temple school. Draw STAGE 3: a large temple academy filling the whole plot whose main hall is clearly TALLER than in the attached image — a three-storey main hall with layered curved roofs, a tall bell tower with a bronze bell, a covered corridor to a second hall, a white plaster library storehouse, a raked gravel garden with rocks and a pine tree.` |

| Dosya adı | Prompt |
|---|---|
| ✅ `bina_japon_depo_1` | `The attached image is STAGE 2 of Kura, the storehouse for timber, clay and iron. Draw STAGE 1: an open timber shed with a tile roof, stacked logs, clay blocks and iron bars under it.` |
| ✅ `bina_japon_depo_3` | `The attached image is STAGE 2 of Kura, the storehouse. Draw STAGE 3: two large white plaster storehouses with black lower walls in a diamond tile pattern (namako), one of them two-storey, joined by a covered passage, a wooden loading frame, stacked logs, clay blocks and iron bars.` |
| ✅ `bina_japon_ambar_1` | `The attached image is STAGE 2 of Kome-gura, the rice granary. Draw STAGE 1: a small wooden storehouse on low stilts with a thatched roof and a short ladder, a few straw rice bales.` |
| ✅ `bina_japon_ambar_3` | `The attached image is STAGE 2 of Kome-gura, the rice granary. Draw STAGE 3: the raised granary next to a long white-plastered granary on a stone base with two tile roofs, many straw rice bales stacked outside, a wooden cart of rice bales.` |
| ✅ `bina_japon_pazar_1` | `The attached image is STAGE 2 of Ichiba, the market. Draw STAGE 1: a few open wooden stalls under cloth awnings with rice sacks, fish, pottery and rolls of cloth.` |
| ✅ `bina_japon_pazar_3` | `The attached image is STAGE 2 of Ichiba, the market. Draw STAGE 3: a busy market street — two-storey machiya shophouses on both sides of a stone-paved lane, a large merchant house with a white plaster storehouse behind it, stacked barrels and bales, a stone lantern.` |
| ✅ `bina_japon_siginak_1` | `The attached image is STAGE 2 of Kakushi-gura, the hidden cellar. Draw STAGE 1: a small grassy mound with a wooden hatch and a bamboo fence.` |
| ✅ `bina_japon_siginak_3` | `The attached image is STAGE 2 of Kakushi-gura, the hidden cellar. Draw STAGE 3: a big hillside cellar faced with fitted castle stone, a heavy dark wooden door with iron bands, steps going down, a small shrine and a stone lantern on top.` |
| ✅ `bina_japon_degirmen_1` | `The attached image is STAGE 2 of Suisha, the rice mill. Draw STAGE 1: a wooden rice-pounding mortar with a foot-operated pestle under a thatched lean-to, rice sacks. No water wheel.` |
| ✅ `bina_japon_degirmen_3` | `The attached image is STAGE 2 of Suisha, the rice mill. Draw STAGE 3: a large two-storey mill house on a stone base beside a millpond with a wooden flume, a white plaster rice storehouse beside it, a cart of rice bales. Keep the water wheel exactly as in the attached image (same size and place relative to the mill), do not add another.` |
| ✅ `bina_japon_hizarhane_1` | `The attached image is STAGE 2 of Kobiki-ba, the timber yard. Draw STAGE 1: a log on wooden trestles under a thatched lean-to with a long two-man saw resting on it, piles of logs.` |
| ✅ `bina_japon_hizarhane_3` | `The attached image is STAGE 2 of Kobiki-ba, the timber yard. Draw STAGE 3: a large timber yard — a long two-storey open shed with a tile roof, tall stacks of planks and beams, a log pond with floating logs, a wooden crane frame.` |
| ✅ `bina_japon_dokumhane_1` | `The attached image is STAGE 2 of Tatara, the iron smelting works. Draw STAGE 1: an open forge with a stone hearth, an anvil and a box bellows under a small tile-roofed lean-to.` |
| ✅ `bina_japon_dokumhane_3` | `The attached image is STAGE 2 of Tatara, the iron smelting works. Draw STAGE 3: a large tatara smelting hall with a tall roof and smoke vent, a long clay furnace glowing inside, piles of charcoal and iron sand, iron blooms stacked outside.` |
| ✅ `bina_japon_hamam_1` | `The attached image is STAGE 2 of Sento, the bath house. Draw STAGE 1: a small wooden bath hut with a tile roof, a wooden tub and a woodpile.` |
| ✅ `bina_japon_hamam_3` | `The attached image is STAGE 2 of Sento, the bath house. Draw STAGE 3: a grand two-storey bath house with layered curved roofs, a walled garden with a steaming stone hot spring pool (onsen), rocks, a pine tree and a stone lantern.` |
| ✅ `bina_japon_silahhane_1` | `The attached image is STAGE 2 of Bugu-gura, the armory. Draw STAGE 1: a small workshop with an anvil and racks of spears and bows under a tile-roofed lean-to.` |
| ✅ `bina_japon_silahhane_3` | `The attached image is STAGE 2 of Bugu-gura, the armory. Draw STAGE 3: a fortified armory on a tall stone base with a two-storey corner tower, several suits of lacquered armor on stands, racks of swords, spears and bows.` |
| ✅ `bina_japon_cami_1` | `The attached image is STAGE 2 of Jinja, the Shinto shrine. Draw STAGE 1: a small wooden shrine on a stone base with a red torii gate in front and a stone lantern; no tower.` |
| ✅ `bina_japon_cami_3` | `The attached image is STAGE 2 of Jinja, the Shinto shrine. Draw STAGE 3: a grand shrine complex — a large worship hall with a curved copper-green roof and gilded fittings, a row of vermilion torii gates leading to it, a red two-storey gate, stone lanterns and a sacred tree tied with a rope.` |

**1. grup uygulandı (2026-12-13 akşam):** yeni çizimlerin zemini lekeli kâğıt değil **düz açık gri**, gölgesi hafif
mavimsi: `python tools/bina_resimleri.py [--hd] --stage --shadow --cool japon_<bina>_<1|3>` (`--stage`: tek aşama, adın
sonu aşama; `--cool`: mavimsi gölgeyi de siler); Konak aşama 1 yedekten (`--stage --paper japon_konak_1`, araçta
takma ad). Arsa ölçüsü belgedeki kural (alt uç ortası, sol köşe). Konak aşama 3'ün geçici ölçeği (731) **kaldı**:
kale çiziminde hendek ve geniş zemin var, ölçek kalkınca aşama 2'den küçük görünür. Bilinen: Gemini aşama 3'leri
arsayı dolduruyor ama 2'den yüksek çizmedi (Saray, Medrese, Kışla, Kiremithane), aşama 1'lerin bazıları (Kışla,
Ahır) 2'den yüksek; aşama 2'ler eski kâğıt kesimi olduğu için arsa kenarı yırtık görünüyor.

**Gelince ben:** her aşamayı `tools/bina_resimleri.py --paper` ile keser (`--single` olmadan: aşama 1 → `_1`, var olan
çizim → `_2`, yeni aşama 3 → `_3`; Konak'ta yedek → `_1`, yeni → `_2`, kale → `_3`), `visuals.json`'daki
`japon:<bina>` kurallarının `anchor`'larını aşama aşama ölçer, Konak'ın geçici ölçeğini kaldırırım. Bir binanın üç
aşaması gelmeden o bina değişmez.


### 15.4 Japon binaları insan ölçeğinde, yeniden (2026-12-13 gece; 48 resim)

**Neden:** binalar 1,75 m'lik ölçü insanıyla çizilip ölçüldü (`tools/model_onizle.gd … insan=1`). Osmanlı kapıları
insan boyunda; Japon çizimlerinde ise bir kat ~1,4 m, kapılar insanın yarısı: Gemini 4 m'lik arsaya çok sayıda
küçük yapıdan oluşan avlular çizdi, köyde oyuncak gibi duruyor. Şimdilik ölçekle ×1,15–1,4 büyütüldü (arsadan taşıyor);
asıl çözüm aynı arsaya **az ama büyük** yapı. Bu set her binanın üç aşamasını yeniden ister (Konak dahil).

**Nasıl gönderilir:** yeni bir sohbet aç; önce §4 stil mesajı, sonra §15.2.1 Japon palet mesajı, sonra aşağıdaki
§15.4.1 kurallar mesajını **`art/gemini/osmanli/binalar/bina_osm_konak_temiz.png` ekli** gönder (ölçek örneği). Sonra
**her resim ayrı mesaj**: tablodaki satır + o binanın şimdiki çizimi `art/gemini/japonya/binalar/bina_japon_<bina>.png`
(yalnızca kimlik için; ölçeği yanlış). Resim kalabalık ya da küçük ölçekli gelirse aynı mesajı `Too small and too
crowded. Follow the SCALE rule: doors 2 m, storeys 3 m, few big buildings.` diye yinele. Dosyaları tablodaki adlarla
`art/gemini/`'nin köküne kaydet (eskileri ben `_eski/`'ye alırım). **Önce A grubu** (merkezde ve en çok görünen 8
bina, 24 resim), beğenirsen B grubu.

#### 15.4.1 Kurallar mesajı (bir kez gönder; ekte `bina_osm_konak_temiz.png`)

```
New task: redraw the Japanese village buildings at the SAME HUMAN SCALE as the attached Ottoman building image (it shows three stages of a mansion; look at the size of its doors, windows and storeys). ONE STAGE PER IMAGE. In each next message I attach the earlier Japanese drawing of that building only to show its identity — its scale is WRONG (everything in it is drawn too small), do not copy its size.

SCALE — the most important rule:
- The square plot is 4 m x 4 m. A person would be 1.75 m tall: a little less than half of the plot's side.
- A door is 2 m tall (half of the plot's side). One storey is about 3 m tall (three quarters of the plot's side). Windows, roof tiles, stairs, crates and barrels are drawn at this real size, exactly like in the attached Ottoman image.
- Therefore a plot holds only a FEW BIG buildings — never a crowded compound of many tiny buildings, walls and courtyards.

STAGES:
- STAGE 1: one small, simple building or shelter (about 3–4 m high) on part of the plot.
- STAGE 2: one main building (about 5–6 m high, one or two storeys) filling most of the plot, at most one small annex.
- STAGE 3: the main building is grand and clearly TALLER (about 7–9 m high, two or three storeys) and fills the whole plot; at most one or two annexes. Grandeur comes from size, height and richer details — not from more small buildings.

STYLE:
- Same camera as before (orthographic isometric, looking down 30 degrees, one plot corner toward the viewer), the same flat pale sandstone square plot, plain light grey background and lighting. The plot always has the same size and position in the frame.
- Japanese Sengoku / early Edo architecture with the Japanese palette given before.
- No people, no flags or banners, no text or kanji, never a rising-sun flag. Water wheels stand still. Animals (horses) may stay.
- One image = one building at one stage.
```

#### 15.4.2 A grubu (✅ oyunda, 2026-12-13 gece: ölçü insanıyla Osmanlı'yla aynı ölçekte; geçici büyütme kalktı, yalnızca
Konak ×1,15 — merkez bina öne çıksın, Osmanlı Konak'ı kadar)

| Dosya adı | Prompt |
|---|---|
| ✅ `bina_japon_konak_1` | `BUILDING: Tenshu, the lord's residence and castle keep at the centre of the village. Draw STAGE 1 (at the real human scale of the rules): one single-storey wooden residence on a low stone base with a dark tile hip-and-gable roof and a veranda.` |
| ✅ `bina_japon_konak_2` | `BUILDING: Tenshu, the lord's residence and castle keep at the centre of the village. Draw STAGE 2 (at the real human scale of the rules): one two-storey white-plastered keep on a sloped ishigaki stone base, wide curved eaves on each storey, small lattice windows.` |
| ✅ `bina_japon_konak_3` | `BUILDING: Tenshu, the lord's residence and castle keep at the centre of the village. Draw STAGE 3 (at the real human scale of the rules): one tall three-storey castle keep on a high sloped ishigaki stone base, white plaster walls with dark timber bands, layered curved roofs with decorative gables and golden fish ornaments (shachihoko) on the top ridge.` |
| ✅ `bina_japon_depo_1` | `BUILDING: Kura, the storehouse for timber, clay and iron. Draw STAGE 1 (at the real human scale of the rules): one open timber shed with a tile roof, logs, clay blocks and iron bars stacked under it.` |
| ✅ `bina_japon_depo_2` | `BUILDING: Kura, the storehouse for timber, clay and iron. Draw STAGE 2 (at the real human scale of the rules): one two-storey white plaster storehouse (dozo) on a stone base with a heavy dark door and a tile roof, a few crates outside.` |
| ✅ `bina_japon_depo_3` | `BUILDING: Kura, the storehouse for timber, clay and iron. Draw STAGE 3 (at the real human scale of the rules): one big three-storey white plaster storehouse with black lower walls in a diamond tile pattern (namako) and a smaller attached storehouse, a wooden loading frame, logs, clay blocks and iron bars.` |
| ✅ `bina_japon_ambar_1` | `BUILDING: Kome-gura, the rice granary. Draw STAGE 1 (at the real human scale of the rules): one small wooden storehouse raised on wooden stilts with a thatched roof and a short ladder.` |
| ✅ `bina_japon_ambar_2` | `BUILDING: Kome-gura, the rice granary. Draw STAGE 2 (at the real human scale of the rules): one larger raised granary of dark planks with a tile roof, straw rice bales (tawara) stacked below it.` |
| ✅ `bina_japon_ambar_3` | `BUILDING: Kome-gura, the rice granary. Draw STAGE 3 (at the real human scale of the rules): one big two-storey white-plastered granary on a stone base with a tall tile roof, many rice bales stacked outside and a wooden cart.` |
| ✅ `bina_japon_kisla_1` | `BUILDING: Dojo, the training hall where infantry trains. Draw STAGE 1 (at the real human scale of the rules): one small wooden practice hall with a tile roof and an open front, a rack of wooden practice swords beside it.` |
| ✅ `bina_japon_kisla_2` | `BUILDING: Dojo, the training hall where infantry trains. Draw STAGE 2 (at the real human scale of the rules): one large dojo hall with a veranda and a tile roof, two straw training posts in front.` |
| ✅ `bina_japon_kisla_3` | `BUILDING: Dojo, the training hall where infantry trains. Draw STAGE 3 (at the real human scale of the rules): one grand two-storey dojo with layered curved roofs on a stone base, an archery target and one small wooden watchtower beside it.` |
| ✅ `bina_japon_pazar_1` | `BUILDING: Ichiba, the market. Draw STAGE 1 (at the real human scale of the rules): two open wooden stalls under cloth awnings with rice sacks, pottery and rolls of cloth.` |
| ✅ `bina_japon_pazar_2` | `BUILDING: Ichiba, the market. Draw STAGE 2 (at the real human scale of the rules): one two-storey wooden shophouse (machiya) with a lattice front and noren curtains, goods displayed in front.` |
| ✅ `bina_japon_pazar_3` | `BUILDING: Ichiba, the market. Draw STAGE 3 (at the real human scale of the rules): two big two-storey merchant houses side by side with a white plaster storehouse behind them, barrels and bales in front.` |
| ✅ `bina_japon_medrese_1` | `BUILDING: Terakoya, the temple school where research is done. Draw STAGE 1 (at the real human scale of the rules): one small wooden schoolroom with a narrow veranda and low writing desks seen through open screens.` |
| ✅ `bina_japon_medrese_2` | `BUILDING: Terakoya, the temple school where research is done. Draw STAGE 2 (at the real human scale of the rules): one temple school hall with a tile roof and a bronze bell on a small frame beside it.` |
| ✅ `bina_japon_medrese_3` | `BUILDING: Terakoya, the temple school where research is done. Draw STAGE 3 (at the real human scale of the rules): one grand two-storey temple hall with layered curved roofs and a tall bell tower beside it.` |
| ✅ `bina_japon_cami_1` | `BUILDING: Jinja, the Shinto shrine. Draw STAGE 1 (at the real human scale of the rules): one small wooden shrine on a stone base with a red torii gate in front and a stone lantern.` |
| ✅ `bina_japon_cami_2` | `BUILDING: Jinja, the Shinto shrine. Draw STAGE 2 (at the real human scale of the rules): one shrine hall with a curved copper-green roof, a red torii gate in front, two stone guardian lions.` |
| ✅ `bina_japon_cami_3` | `BUILDING: Jinja, the Shinto shrine. Draw STAGE 3 (at the real human scale of the rules): one grand worship hall with a tall curved copper-green roof and gilded fittings, a large red two-storey gate (romon) in front of it.` |
| ✅ `bina_japon_saray_1` | `BUILDING: Gosho, the lord's palace (only in the capital). Draw STAGE 1 (at the real human scale of the rules): one large wooden residence on a stone base with a hip-and-gable roof and a veranda.` |
| ✅ `bina_japon_saray_2` | `BUILDING: Gosho, the lord's palace (only in the capital). Draw STAGE 2 (at the real human scale of the rules): one palace hall with a big hip-and-gable roof and a roofed gate in front.` |
| ✅ `bina_japon_saray_3` | `BUILDING: Gosho, the lord's palace (only in the capital). Draw STAGE 3 (at the real human scale of the rules): one magnificent two-storey palace hall with layered curved roofs and gilded ornaments, one ornate roofed gate with copper-green and gold details.` |

#### 15.4.3 B grubu (Sığınak, Değirmen, Hızarhane ✅ 2026-12-13 gece; kalan 15 resim sıradaki; 24 resim — A grubundaki gibi: yeni sohbet, §4 + §15.2.1 + §15.4.1, ekte Osmanlı Konak'ı)

| Dosya adı | Prompt |
|---|---|
| ✅ `bina_japon_siginak_1` | `BUILDING: Kakushi-gura, the hidden cellar where goods are kept safe from raiders. Draw STAGE 1 (at the real human scale of the rules): a grassy mound with a wooden hatch and a short bamboo fence.` |
| ✅ `bina_japon_siginak_2` | `BUILDING: Kakushi-gura, the hidden cellar where goods are kept safe from raiders. Draw STAGE 2 (at the real human scale of the rules): a larger mound with a stone-framed doorway, steps going down and a small roof over the entrance.` |
| ✅ `bina_japon_siginak_3` | `BUILDING: Kakushi-gura, the hidden cellar where goods are kept safe from raiders. Draw STAGE 3 (at the real human scale of the rules): a big hillside cellar faced with fitted castle stone, a heavy dark wooden door with iron bands, a small shrine and a stone lantern on top.` |
| ✅ `bina_japon_degirmen_1` | `BUILDING: Suisha, the rice mill. Draw STAGE 1 (at the real human scale of the rules): a thatched lean-to over a wooden rice-pounding mortar with a foot-operated pestle, rice sacks.` |
| ✅ `bina_japon_degirmen_2` | `BUILDING: Suisha, the rice mill. Draw STAGE 2 (at the real human scale of the rules): one wooden mill house beside a small stream with a still wooden water wheel and a tile roof.` |
| ✅ `bina_japon_degirmen_3` | `BUILDING: Suisha, the rice mill. Draw STAGE 3 (at the real human scale of the rules): one big two-storey mill house on a stone base beside a millpond with a still water wheel, a white plaster rice storehouse attached to it.` |
| ✅ `bina_japon_hizarhane_1` | `BUILDING: Kobiki-ba, the timber yard. Draw STAGE 1 (at the real human scale of the rules): a thatched lean-to over a log on wooden trestles with a long two-man saw, a few logs.` |
| ✅ `bina_japon_hizarhane_2` | `BUILDING: Kobiki-ba, the timber yard. Draw STAGE 2 (at the real human scale of the rules): one open timber workshop with a tile roof, stacks of sawn cypress planks and beams.` |
| ✅ `bina_japon_hizarhane_3` | `BUILDING: Kobiki-ba, the timber yard. Draw STAGE 3 (at the real human scale of the rules): one big two-storey timber hall with a tile roof, tall stacks of planks and beams and a wooden crane frame.` |
| ⏳ `bina_japon_kiremithane_1` | `BUILDING: Kawara-gama, the roof tile and pottery works. Draw STAGE 1 (at the real human scale of the rules): a small clay pit with a wooden rack of drying tiles and pots under a thatched lean-to.` |
| ⏳ `bina_japon_kiremithane_2` | `BUILDING: Kawara-gama, the roof tile and pottery works. Draw STAGE 2 (at the real human scale of the rules): one domed clay kiln with a glowing fire opening beside a drying shed with a tile roof.` |
| ⏳ `bina_japon_kiremithane_3` | `BUILDING: Kawara-gama, the roof tile and pottery works. Draw STAGE 3 (at the real human scale of the rules): one long climbing kiln (noborigama) with a tall brick chimney beside a two-storey workshop with a tile roof, stacks of dark roof tiles.` |
| ⏳ `bina_japon_dokumhane_1` | `BUILDING: Tatara, the iron smelting works. Draw STAGE 1 (at the real human scale of the rules): an open forge with a stone hearth, an anvil and a box bellows under a small tile-roofed lean-to.` |
| ⏳ `bina_japon_dokumhane_2` | `BUILDING: Tatara, the iron smelting works. Draw STAGE 2 (at the real human scale of the rules): one timber smithy with a glowing hearth seen through the open front and a smoke vent on the roof ridge.` |
| ⏳ `bina_japon_dokumhane_3` | `BUILDING: Tatara, the iron smelting works. Draw STAGE 3 (at the real human scale of the rules): one big tall tatara smelting hall with a high roof and smoke vent, a long clay furnace glowing inside, piles of charcoal outside.` |
| ⏳ `bina_japon_hamam_1` | `BUILDING: Sento, the bath house where wounded warriors recover. Draw STAGE 1 (at the real human scale of the rules): one small wooden bath hut with a tile roof, a wooden tub and a woodpile.` |
| ⏳ `bina_japon_hamam_2` | `BUILDING: Sento, the bath house where wounded warriors recover. Draw STAGE 2 (at the real human scale of the rules): one bath house with a tall boiler chimney, a noren curtain at the entrance and a small stone-lined outdoor bath.` |
| ⏳ `bina_japon_hamam_3` | `BUILDING: Sento, the bath house where wounded warriors recover. Draw STAGE 3 (at the real human scale of the rules): one grand two-storey bath house with layered curved roofs and a steaming stone hot spring pool (onsen) beside it, rocks and a pine tree.` |
| ⏳ `bina_japon_ahir_1` | `BUILDING: Umaya, the stable where cavalry trains. Draw STAGE 1 (at the real human scale of the rules): one open wooden stable with a thatched roof, one stocky bay horse and a hay pile.` |
| ⏳ `bina_japon_ahir_2` | `BUILDING: Umaya, the stable where cavalry trains. Draw STAGE 2 (at the real human scale of the rules): one long stable with a tile roof and a small fenced paddock with two horses.` |
| ⏳ `bina_japon_ahir_3` | `BUILDING: Umaya, the stable where cavalry trains. Draw STAGE 3 (at the real human scale of the rules): one big two-storey stable on a stone base with a hayloft under the tile roof, a fenced paddock with three horses.` |
| ⏳ `bina_japon_silahhane_1` | `BUILDING: Bugu-gura, the armory where equipment is upgraded. Draw STAGE 1 (at the real human scale of the rules): a small workshop lean-to with an anvil and racks of spears and bows.` |
| ⏳ `bina_japon_silahhane_2` | `BUILDING: Bugu-gura, the armory where equipment is upgraded. Draw STAGE 2 (at the real human scale of the rules): one white plaster armory with racks of spears outside and a suit of lacquered armor on a stand.` |
| ⏳ `bina_japon_silahhane_3` | `BUILDING: Bugu-gura, the armory where equipment is upgraded. Draw STAGE 3 (at the real human scale of the rules): one fortified two-storey armory on a tall stone base with a corner tower, several armor stands and weapon racks.` |

**Gelince ben:** eski Japon çizimlerini `art/gemini/japonya/binalar/_eski/`'ye alırım; yenileri
`tools/bina_resimleri.py [--hd] --stage --shadow --cool japon_<bina>_<1|2|3>` ile keser, arsa ölçüsünü yazarım, ölçü
insanıyla (`model_onizle.gd … insan=1`) Osmanlı'yla karşılaştırırım; ölçek doğruysa geçici büyütme (÷1,4 / ÷1,15)
kalkar. Köyü seviye 2 / 5 / 10'da çizip bakarım.


## 16. Vali portreleri ("Sen yokken neler oldu?" penceresi, 2026-12-11; 4 resim)

Oyun açılınca vali, oyuncu yokken olanları bir pencerede anlatıyor (CLAUDE.md §4.17 sonu). Pencerenin solunda valinin
portresi var; şimdilik geçici olarak Subaşı / Legatus / Goði portreleri duruyor. Sohbet A'da, §1.1 portre biçimiyle
(her mesaj: FORMAT satırı + konu). Dört vali de **elinde bir defter/rapor tutan, güler yüzlü ama ciddi** bir kâhya gibi
olsun: oyuncuya rapor veriyor.

| Dosya adı | Prompt / konu |
|---|---|
| ✅ `portre_osm_vali` | `SUBJECT: an Ottoman provincial governor (vali / kethüda) reporting to his lord. A white turban wrapped around a red cap, a dark green fur-trimmed kaftan, a neat grey beard, an open ledger and a reed pen in his hands, a faint respectful smile, wise and loyal eyes.` |
| ✅ `portre_roma_vali` | `SUBJECT: a Roman provincial steward (procurator) reporting to his patron. A white toga with a narrow purple stripe, short grey hair, clean-shaven, a wax writing tablet and a stylus in his hands, a calm attentive expression.` |
| ✅ `portre_viking_vali` | `SUBJECT: a Viking estate steward (bryti) reporting to his chieftain. A brown wool tunic with a fur collar, a silver brooch, a braided grey beard, holding a carved wooden tally stick with notches, a friendly but serious face.` |
| ✅ `portre_japon_vali` | `SUBJECT: a Japanese steward (karō) reporting to his lord. A dark grey formal kimono with a small crest, hair in a topknot, a thin grey moustache, a folding fan tucked in his sash, an open scroll ledger in his hands, a composed respectful expression.` |

**Gelince ben:** `tools/portre_resimleri.py` (`osm_vali` → `vali.png`, `roma_vali` → `vali_roma.png`, …) çalıştırıp
`visuals.json › portraits`'teki geçici `vali*` yollarını değiştiririm.


## 17. Kahramanın teçhizatsız hareketi (Gemini Omni 1.2 Flash videosu, 2026-12-13)

Bey ekranında kahraman eşya takmamışken bu video oynar (CLAUDE.md §4.18 sonu, `docs/mimari/kahraman.md`). Eşya
takılınca durağan çizime dönülür. **Ekle:** o medeniyetin taban resmi (`art/gemini/kahraman_<osm|roma|viking|japon>_taban.jpg`,
magenta zeminli olan). Video `art/gemini/`'ye kaydedilir; ben `tools/kahraman_video.py` ile oyuna koyarım.

| Medeniyet | Durum |
|---|---|
| Japon | ✅ (2026-12-13; elinde kılıç var, tabanda yok: sonraki denemede "elleri boş" dene) |
| Osmanlı, Roma, Viking | ⏳ |

```
Animate the attached character as a seamless idle loop, 8 seconds, vertical. The camera is completely static: no zoom,
no pan, no cut. The character stays in exactly the same place and size, full body always in frame. Only small, calm
movements: breathing, a slow blink, a slight shift of weight, cloth moving gently. Do not add any weapon, shield, helmet
or other object; keep the hands as they are in the image. Keep the solid flat magenta background exactly the same in every
frame (no shadow, no gradient, no texture). The last frame must match the first frame so the loop has no jump.
```


## 18. Ağaçlar, çalılar ve kayalar (2B dekor; Görkem, 2026-12-13 gece; 16 resim)

**Neden:** binalar artık 2B Gemini çizimi. Çevredeki ağaç, çalı ve kayalar ise hâlâ kodla kurulan low-poly parçalar
(`scripts/world/scenery.gd`), çizimlerin yanında başka bir dünyadan gelmiş gibi duruyorlar. Bunlar PNG olacak;
oyun bunları Araziler, Köy ve Harita'nın çevresine serpiştirir. **Tarz (Görkem, 2026-12-13 gece): daha gerçekçi**,
Görkem'in örnek görselindeki gibi (`art/gemini/ortak/arayuz/ornek_koy_gercekci.png`: oyunun Japon köyü ekranının
Gemini'de gerçekçi boyanmış hali; ağaçlar sık yapraklı, doğal yeşil tonlarında, kayalar yosunlu kireçtaşı). Ormanlık arazilerindeki ve harita
orman karelerindeki ağaçlar da sonra bunlardan seçilebilir.

**Bir resim = bir tür, birden çok çeşit.** Her resimde aynı türün 9 (çalı ve kayada 12) farklı çeşidi, düz renkli
zeminde, birbirine değmeden dizili. Ben zemini silip her çeşidi ayrı keserim (bağlı parçalara göre; ızgara düzgün
olmasa da olur), hepsini tek bir doku atlasına paketlerim. Oyunda boyları türe göre veriden gelir (ör. meşe 2–3,5 m),
çizimdeki boyut önemli değil; yalnızca **bir resmin içindeki çeşitler aynı ölçekte** olmalı (küçük/genç → büyük/yaşlı).

**Nasıl gönderilir:** yeni bir sohbet aç; önce §18.1 kurallar mesajını **`art/gemini/ortak/arayuz/ornek_koy_gercekci.png`
ekli** gönder (tarz, ışık ve kamera açısı için; köyü çizdirme). Sonra **her resim ayrı mesaj**: tablodaki
satır. Zemin düz değilse (geçiş, doku, gölge) ya da nesneler birbirine değiyorsa aynı mesajı `The background must be ONE
flat colour, no shadow, and the objects must not touch each other.` ekleyerek yinele. Dosyaları tablodaki adlarla
`art/gemini/`'nin köküne kaydet (ben `art/gemini/ortak/dekor/`'a taşırım). **Önce ortak 9 resim** (her medeniyette
kullanılır); medeniyete özel 7 resim isteğe bağlı, sonra.

**Gelince ben (oyun tarafı, performans):**
- `tools/dekor_resimleri.py`: zemin rengini kenar yumuşatarak siler (magenta/turkuaz sızıntısını temizler), çeşitleri
  bağlı parçalara göre keser, her birinin **taban noktasını** (gövdenin yere bastığı en alt orta) ölçer, en uzun kenarı
  256 px'e (kaya/çalı 128 px) küçültür ve hepsini tek bir atlasa paketler (`assets/scenery/dekor_atlas.png`, mipmap'li,
  VRAM sıkıştırmalı + `dekor_atlas.json`: her çeşidin atlas dikdörtgeni, taban noktası, en/boy oranı, türü).
- Çizim: **MultiMesh** — tek bir dörtgen (quad) mesh'i, binlerce örnek; örnek başına konum/ölçek (dönüşüm), atlas
  dikdörtgeni (`custom_data`) ve renk tonu + sallanma payı (`color`). Kamera dönmediği için dörtgenler kuruluşta bir
  kez kameraya çevrilir (billboard hesabı yok). Tek gölgelendirici: ışıksız (çizim ışığını kendi taşır), **alpha
  scissor** (yarı saydam harmanlama yok: sıralama gerekmez, derinlik doğru, aşırı çizim ucuz), gölge düşürmez;
  rüzgârda yalnızca dörtgenin üst kısmı, örneğe göre faz kaymasıyla sallanır (köşe gölgelendiricisinde, CPU'ya yük yok).
- Görünüm başına **parçalara bölünmüş** MultiMesh'ler (ör. 16 × 16 m'lik kareler): Godot ekran dışındakileri kare
  kare eler; yakınlaşınca çizilen örnek sayısı düşer. Tüm türler aynı atlasta olduğu için parça başına tek çizim çağrısı.
- Örnek verisi `PackedFloat32Array` ile `MultiMesh.buffer`'a tek seferde yazılır (bugünkü köşe köşe mesh kurmaktan
  çok daha hızlı). Uzak katmanda (`simple_trees`) daha seyrek yerleşim ve küçük mip.
- Ağacın altına yumuşak, ucuz bir **gölge lekesi** (atlasta tek bir bulanık elips, aynı MultiMesh'te yere yatık).
- Yerleşim kuralları (kümeler, açıklıklar, yollar ve tarlalardan uzaklık) bugünkü `Scenery`'den aynen kalır; yalnızca
  parçaların çizimi değişir. Otlar ve çiçekler ekranda birkaç piksel olduğu için kodla kalır.
- Ölçüm: aynı sahnede bugünkü mesh ile yeni MultiMesh'in kare süresi ve çizim çağrısı sayısı (×200, 51×51).

### 18.1 Kurallar mesajı (bir kez gönder; ekte `ornek_koy_gercekci.png`)

```
New task: SCENERY SPRITE SHEETS for the strategy game shown in the attached screenshot. The attached image only shows the style, the lighting and the camera angle of the trees, bushes and rocks around the village — do NOT draw the village, the walls, the fields or the interface.

STYLE
- The same semi-realistic, richly detailed painted look as the trees, bushes and rocks in the attached image: natural foliage made of many small leaf clumps with light and shadow inside the crown, varied natural greens (not one flat green), visible bark texture, realistic proportions, soft natural shading. Rocks are weathered grey-beige limestone with cracks and patches of moss.
- No thick cartoon outlines, not low-poly, not flat-coloured, not a photograph.
- Soft daylight from the upper left (lit on the upper left, darker on the lower right), exactly like the attached image.

CAMERA
- The same orthographic isometric camera as the attached image: looking down at about 30 degrees. Each object is seen from slightly above, so the top of a tree crown and the upper face of a rock are visible.

LAYOUT OF EVERY IMAGE
- Square 1:1 image.
- One kind of object per image, in several clearly different variants (different size, shape and age), arranged in a loose grid with a WIDE gap of empty background between them. Objects never touch or overlap each other and never touch the image border.
- All variants in one image are drawn at the SAME scale (a young tree is clearly smaller than an old one).
- Every object is complete and stands on its own: the full crown and the full trunk down to where it meets the ground, with at most a tiny bit of soil or grass right at its foot. NO ground plane, no plot, no tile, no shadow cast on the background.
- Background: ONE perfectly flat solid colour (pure magenta #FF00FF unless the message says otherwise) — no gradient, no texture, no vignette, no shadow, no other colour anywhere in the background.
- No people, no animals, no buildings, no text, labels, numbers, logos or watermarks.

In each next message I name the object and the number of variants.
```

### 18.2 Ortak dekor (her medeniyette; 9 resim)

| Dosya adı | Prompt |
|---|---|
| ⏳ `dekor_mese` | `OBJECT: a broadleaf oak tree in summer: a short sturdy trunk and a wide, round, lumpy dark-green crown. 9 variants: from a young thin sapling to a big old oak with a broad crown and gnarled trunk.` |
| ⏳ `dekor_kayin` | `OBJECT: a deciduous beech or linden tree in summer: a straight smooth grey-brown trunk and a tall oval light-green crown. 9 variants: from a young slender tree to a tall mature tree.` |
| ⏳ `dekor_cam` | `OBJECT: a Scots pine: a tall straight orange-brown trunk, bare at the bottom, with an irregular flat-topped dark blue-green needle crown in layered clumps. 9 variants: from a young pine to a tall old pine.` |
| ⏳ `dekor_goknar` | `OBJECT: a fir or spruce tree: a narrow cone of dense dark-green needle branches in drooping tiers reaching almost to the ground, a pointed top. 9 variants: from a small young fir to a tall mature fir.` |
| ⏳ `dekor_servi` | `OBJECT: a Mediterranean cypress tree: a very tall, narrow, flame-shaped dark-green column with a pointed top and a short hidden trunk. 9 variants: from a short young cypress to a tall old cypress.` |
| ⏳ `dekor_kavak` | `OBJECT: a Lombardy poplar: a tall slim column-shaped tree with a straight pale trunk and upward-pointing branches covered in bright fresh-green leaves. 9 variants: from a young poplar to a tall mature poplar.` |
| ⏳ `dekor_cali` | `OBJECT: low bushes and shrubs: round leafy green bushes, some darker, two with small white or yellow flowers, one wild rose bush with a few red hips, one juniper shrub. 12 variants, each between knee and chest height.` |
| ⏳ `dekor_kaya` | `OBJECT: rocks and boulders of grey-beige limestone: single boulders, a cluster of two or three stones, a flat slab, two with moss and a few grass blades at the foot. 12 variants, from a small stone to a boulder taller than a person.` |
| ⏳ `dekor_kutuk` | `OBJECT: small forest details: a tree stump with roots, a stump with an axe-cut top, a fallen log, a log with mushrooms, a pile of three cut logs, a small fern clump, a dead bare tree, a thorny dry bush, a small rock pile with grass. 9 variants.` |

### 18.3 Medeniyete özel dekor (isteğe bağlı; o medeniyetin köyü ve arazileri çevresinde; 7 resim)

| Dosya adı | Prompt |
|---|---|
| ⏳ `dekor_osm_cinar` | `OBJECT: an oriental plane tree (Platanus orientalis), the great shade tree of Anatolian villages: a thick pale mottled trunk that forks low, a huge wide dome-shaped bright-green crown. 9 variants: from a young plane tree to a giant ancient one.` |
| ⏳ `dekor_roma_fistikcami` | `OBJECT: an Italian stone pine (umbrella pine): a tall bare reddish trunk, sometimes leaning, ending in a wide flat umbrella-shaped dark-green crown. 9 variants: from a young stone pine to a tall old one.` |
| ⏳ `dekor_roma_zeytin` | `OBJECT: an olive tree: a short twisted, gnarled grey trunk and a loose, rounded silvery grey-green crown. 9 variants: from a young olive tree to an ancient twisted one.` |
| ⏳ `dekor_viking_hus` | `OBJECT: a silver birch: a slender white trunk with black marks, thin drooping branches and a light, airy yellow-green crown. 9 variants: single trunks and a clump of two or three birches, from young to mature.` |
| ⏳ `dekor_japon_karacam` | `OBJECT: a Japanese black pine: a curving, leaning dark trunk with flat horizontal cloud-shaped pads of dark-green needles, like a garden pine. 9 variants: from a small young pine to a large old windswept one.` |
| ⏳ `dekor_japon_sakura` | `OBJECT: a Japanese cherry tree in full bloom: a dark trunk and a wide crown covered in pale pink blossoms. 9 variants: from a young cherry tree to a large old one. Background: pure flat cyan #00FFFF instead of magenta.` |
| ⏳ `dekor_japon_momiji` | `OBJECT: a Japanese maple in autumn: a slender dark trunk and a layered, lacy crown of bright red and orange leaves. 9 variants: from a young maple to a large mature one.` |


## 19. Zemin dokuları (gerçekçi zemin; Görkem, 2026-12-13 gece; 16 resim)

**Neden:** Görkem'in örneğinde (`art/gemini/ortak/arayuz/ornek_koy_gercekci.png`) çimen, toprak yollar, tarlalar ve taş
sokaklar dokulu; oyunda bunlar kodla düz renkle çiziliyor (`scenery.gd`, `town_streets.gd`, harita kareleri). Gemini'den
**tekrarlanabilir kare dokular** istenir; oyun bunları zemine dünya koordinatıyla giydirir (kamera açısını oyun verir,
bu yüzden dokular **tam tepeden**, perspektifsiz çizilir).

**Bir resim = bir yüzey.** Resmin tamamı o yüzeyle kenardan kenara dolu; nesne, çerçeve, gölge yönü yok. Her satırda
resmin gerçekte kaç metrelik alanı gösterdiği yazıyor (taşların, ekin sıralarının boyu buna göre doğru çıksın).

**Nasıl gönderilir:** yeni bir sohbet aç; önce §19.1 kurallar mesajını **`art/gemini/ortak/arayuz/ornek_koy_gercekci.png`
ekli** gönder (renkler ve gerçekçilik için). Sonra **her resim ayrı mesaj**: tablodaki satır. Resim perspektifli,
gölgeli ya da kenarında boşluk/çerçeve varsa aynı mesajı `Straight top-down, no perspective, flat even light, the surface
fills the whole image edge to edge.` ekleyerek yinele. Dosyaları tablodaki adlarla `art/gemini/`'nin köküne kaydet (ben
`art/gemini/ortak/zemin/`'e taşırım). **Önce ortak 12 resim**; medeniyetlerin sokak taşları (4 resim) sonra.

**Gelince ben (oyun tarafı, performans):**
- `tools/zemin_dokulari.py`: resmi kare kırpar, **kenarlarını kendim birleştiririm** (Gemini kenarları her zaman
  tutturamıyor: yarım kaydırıp dikişi yumuşak maskeyle karıştırma), tonunu ve parlaklığını dengeler (büyük ölçekli
  aydınlık/karanlık lekeleri düzleştirir, yoksa tekrar göze batar), 1024 px'e (sokak taşları 512) küçültür →
  `assets/ground/` (mipmap'li, VRAM sıkıştırmalı, tekrarlı).
- Tek bir zemin gölgelendiricisi: dünya koordinatından UV (`xz / metre`), **tekrar gizleme** (aynı dokuyu iki farklı
  ölçek ve dönüşle örnekleyip düşük frekanslı gürültüyle karıştırma), çimen çeşitlerinin gürültü maskesiyle geçişi
  (yeşil çimen ↔ kuru çimen ↔ çiçekli çimen), yolların kenarı yumuşak geçişli. Piksel başına 4–6 doku örneği; ekran
  kartı için hafif. Uzak katmanda daha az örnek.
- Tarlalar: ekin sıraları tarlanın yönüne döndürülmüş UV ile; yollar ve sokaklar mevcut şeritlerin üstüne; nehirde
  su dokusu akış yönünde kayar, kıyıda çakıl.
- Haritada çayır, orman tabanı ve kayalık kareler aynı dokuları kullanır (göl suyu da).
- Ölçüm: ışık denemesiyle birlikte kare süresi (×200, 51×51).

### 19.1 Kurallar mesajı (bir kez gönder; ekte `ornek_koy_gercekci.png`)

```
New task: GROUND TEXTURES for the strategy game shown in the attached screenshot. The attached image only shows the colours and the level of realism of the ground (grass, dirt paths, fields, cobbled streets, river) — do NOT draw that scene.

RULES FOR EVERY IMAGE
- Square 1:1 image, a SEAMLESS TILEABLE texture: the left edge continues exactly into the right edge and the top edge into the bottom edge, so the image can be repeated like floor tiles without visible seams.
- Camera straight down from directly above (90 degrees, orthographic): NO perspective, no horizon, no tilt. The surface fills the whole image from edge to edge. No border, no frame, no vignette.
- Flat, even, diffuse daylight: no strong directional shadows, no bright highlights, no large light or dark patches — the brightness must be uniform across the whole image so the repetition is not visible.
- Natural, slightly painted realistic look with the same colours as the ground in the attached image. Fine detail evenly spread over the image; no single eye-catching object (no lone big stone, flower or puddle) that would repeat visibly.
- Only the surface itself: no people, animals, buildings, trees, tools, text, labels, logos or watermarks.

In each next message I name the surface and how many metres the image covers.
```

### 19.2 Ortak zemin (her medeniyette; 12 resim)

| Dosya adı | Prompt |
|---|---|
| ⏳ `zemin_cimen` | `SURFACE: lush green meadow grass, short and slightly uneven, many shades of green, a few tiny clover leaves. The image covers 4 x 4 metres.` |
| ⏳ `zemin_cimen_kuru` | `SURFACE: drier late-summer grass: yellow-green and straw-coloured blades with small patches of bare light-brown soil showing through. The image covers 4 x 4 metres.` |
| ⏳ `zemin_cimen_cicekli` | `SURFACE: green meadow grass scattered evenly with many tiny wildflowers (white, yellow and a few purple). The image covers 4 x 4 metres.` |
| ⏳ `zemin_orman` | `SURFACE: forest floor: dark soil covered with moss, fallen brown leaves, pine needles and a few tiny twigs. The image covers 4 x 4 metres.` |
| ⏳ `zemin_toprak_yol` | `SURFACE: packed light-brown dirt of a country road, dry and dusty, with small pebbles and faint, non-directional cart marks. The image covers 3 x 3 metres.` |
| ⏳ `zemin_kum` | `SURFACE: open sandy earth of a village square: pale beige trodden sand and fine gravel with a few small stones, some faint footprints. The image covers 3 x 3 metres.` |
| ⏳ `zemin_cakil` | `SURFACE: river-bank gravel: rounded grey and beige pebbles of mixed sizes (2 to 10 centimetres) with a little damp sand between them. The image covers 2 x 2 metres.` |
| ⏳ `zemin_kayalik` | `SURFACE: rocky hillside ground: weathered grey-beige limestone rock showing through thin dry grass and gravel. The image covers 4 x 4 metres.` |
| ⏳ `zemin_su` | `SURFACE: the water surface of a calm, clear river seen from above: blue-green water with soft gentle ripples and faint sky reflections, slightly darker in places, no foam, no rocks, no riverbed objects. The image covers 4 x 4 metres.` |
| ⏳ `zemin_tarla_bugday` | `SURFACE: a ripe golden wheat field seen from above, in straight parallel rows running from the top edge to the bottom edge of the image (about 12 rows across the image). The image covers 3 x 3 metres.` |
| ⏳ `zemin_tarla_yesil` | `SURFACE: a young green crop field (barley or vegetables) seen from above, in straight parallel rows of green plants running from the top edge to the bottom edge with brown soil between the rows (about 10 rows across). The image covers 3 x 3 metres.` |
| ⏳ `zemin_tarla_surulmus` | `SURFACE: a freshly ploughed field seen from above: dark brown soil in straight parallel furrows running from the top edge to the bottom edge (about 12 furrows across). The image covers 3 x 3 metres.` |

### 19.3 Köy sokakları (medeniyete göre; 4 resim)

| Dosya adı | Prompt |
|---|---|
| ⏳ `zemin_sokak_osm` | `SURFACE: an Ottoman town street paved with small rounded warm-beige and sand-coloured cobblestones (each about 15 centimetres) set in light mortar, slightly worn. The image covers 2 x 2 metres.` |
| ⏳ `zemin_sokak_roma` | `SURFACE: a Roman street paved with large irregular polygonal grey basalt slabs (each about 40 centimetres) fitted tightly together, worn smooth. The image covers 3 x 3 metres.` |
| ⏳ `zemin_sokak_viking` | `SURFACE: a Viking town path of grey fieldstones of mixed sizes (15 to 40 centimetres) with green moss and grass growing between them. The image covers 3 x 3 metres.` |
| ⏳ `zemin_sokak_japon` | `SURFACE: a Japanese town street of light grey rectangular flagstones (about 30 x 60 centimetres) laid in a staggered pattern with fine raked gravel in the narrow gaps. The image covers 3 x 3 metres.` |

## 20. Kuşatma Atölyesi, koçbaşı ve mancınık (Görkem, 2026-12-14; 6 bina resmi + isteğe bağlı 16 makine resmi)

Yeni bina **Kuşatma Atölyesi** (kimlik `atolye`; özel adları Osmanlı **Tophane**, Roma **Ballistarium**, Viking
**Vígsmiðja**, Japon **Kōjō-sho**) koçbaşı ve mancınık eğitir. Oyunda şimdilik her medeniyette kodla kurulan geçici
low-poly atölye (`atolye_model`) görünüyor; çizimler gelince köyde 2B olur. Makinelerin simgesi, portresi ve tam boy
çizimi şimdilik benim SVG'm (`assets/{icons,portraits,figures}/kocbasi|mancinik.svg`, dört medeniyette ortak).

**Nasıl:** Osmanlı, Roma ve Viking binaları o medeniyetin bina sohbetinde, **üç aşama tek resimde** (§8, §13.2 gibi):
her mesaja o medeniyetin temiz bir bina çizimini ekle (Osmanlı `art/gemini/osmanli/binalar/bina_osm_silahhane_temiz.jpg`,
Roma ve Viking'de `bina_<roma|viking>_silahhane`) ve başına
`Match the style, camera, plot and light grey background of the attached image exactly.` yaz. İnsan yok, bayrak ve
sancak yok, resimde yazı yok. Japon binası §15.4 kurallarıyla **her aşama ayrı resim**, insan ölçeğinde (§15.4.1
kurallar mesajı gönderilmiş sohbette; ekte `bina_japon_silahhane_2.png` kimlik için). Dosyaları `art/gemini/`'nin
köküne tablodaki adlarla kaydet; ben yerine taşır, keser (`python tools/bina_resimleri.py --hd …`) ve `visuals.json`'a
bağlarım.

### 20.1 Binalar

| Dosya adı | Prompt |
|---|---|
| ⏳ `bina_osm_atolye` | `BUILDING: Tophane, the siege workshop where battering rams and catapults are built. No people, no flags or banners, no text. STAGE 1: an open timber shed with a terracotta tile roof on wooden posts, a pile of big logs inside, a half-built battering ram (a heavy log on four solid wooden wheels) in front, stacked planks. STAGE 2: a cut-stone workshop with a tiled roof, a capped chimney and a wide arched door, in front a finished battering ram with an iron head under its own small pitched roof on wheels, a spare wheel leaning on the wall, an anvil, a stack of planks. STAGE 3: a walled workshop yard with two stone workshops (L-shaped) and a smoking chimney, a large counterweight catapult (trebuchet: A-frame, long throwing arm, iron-bound counterweight box, sling with a stone) in the yard, a roofed battering ram by the gate, log piles.` |
| ⏳ `bina_roma_atolye` | `BUILDING: Ballistarium, the Roman siege workshop where rams and onagers are built. No people, no flags or banners, no text. STAGE 1: an open timber shed with a terracotta tile roof, a pile of logs, a half-built ram on wheels, stacked planks. STAGE 2: an ochre-plastered stone workshop with a tile roof and an arched door, in front a finished ram under a hide-covered testudo shed on wheels with a bronze ram's-head tip, a spare wheel, an anvil. STAGE 3: a walled courtyard with two workshops, an onager (a torsion stone-thrower: low heavy frame, one upright arm with a sling, thick twisted rope bundle) and a ballista on a stand in the yard, a testudo ram by the gate, stacked stone balls.` |
| ⏳ `bina_viking_atolye` | `BUILDING: Vígsmiðja, the Viking siege workshop. No people, no flags or banners, no text. STAGE 1: an open turf-roofed timber shed, a pile of logs, a half-built ram made from a ship's mast on wooden wheels, stacked planks. STAGE 2: a plank workshop with a turf roof and carved gable ends, in front a finished ram with an iron-capped tip under a roof of overlapping round shields, a spare wheel, an anvil. STAGE 3: a palisaded yard with two plank workshops, a traction stone-thrower (a tall wooden frame with a long throwing arm and many pulling ropes hanging from the short end, a sling with a stone) in the yard, the shield-roofed ram by the gate, log piles.` |
| ⏳ `bina_japon_atolye_1` | `BUILDING: Kōjō-sho, the siege workshop. Draw STAGE 1 (at the real human scale of the rules): an open tile-roofed timber shed with a pile of logs and a half-built battering ram (a heavy log on solid wheels) in front.` |
| ⏳ `bina_japon_atolye_2` | `BUILDING: Kōjō-sho, the siege workshop. Draw STAGE 2 (at the real human scale of the rules): one white plaster workshop with a dark tile roof and a wide wooden door, in front a battering ram hanging from ropes inside a wooden frame covered with wet straw mats, a spare wheel.` |
| ⏳ `bina_japon_atolye_3` | `BUILDING: Kōjō-sho, the siege workshop. Draw STAGE 3 (at the real human scale of the rules): one large two-storey workshop on a stone base, a traction stone-thrower (tall wooden frame, long throwing arm, many pulling ropes, sling with a stone) beside it and the straw-mat battering ram.` |

### 20.2 Makineler (isteğe bağlı; portre §1.1, tam boy §1.2 biçimiyle, Sohbet A'da)

İnsan çizilebilir (makineyi iten / çeken askerler), arka plan ve kadraj öbür birliklerle aynı. Gelirse portre ve tam boy
çizim SVG'lerin yerine geçer (`tools/portre_resimleri.py`, `tools/figur_resimleri.py`).

| Dosya adı | Konu |
|---|---|
| ⏳ `portre_osm_kocbasi` / ⏳ `figur_osm_kocbasi` | `SUBJECT: Ottoman battering ram: a heavy log with an iron ram head hanging under a pitched timber roof on four solid wheels, two soldiers in red kaftans pushing it.` |
| ⏳ `portre_osm_mancinik` / ⏳ `figur_osm_mancinik` | `SUBJECT: Ottoman counterweight trebuchet (mancınık): a tall wooden A-frame, long throwing arm, iron-bound counterweight box, sling with a round stone; a soldier in a red kaftan at the winch.` |
| ⏳ `portre_roma_aries` / ⏳ `figur_roma_aries` | `SUBJECT: Roman aries (battering ram) under a hide-covered testudo shed on wheels with a bronze ram's-head tip; legionaries pushing it.` |
| ⏳ `portre_roma_onager` / ⏳ `figur_roma_onager` | `SUBJECT: Roman onager: a low heavy wooden frame with thick twisted rope torsion bundle, one upright throwing arm with a sling and stone; a legionary winding it.` |
| ⏳ `portre_viking_hrutr` / ⏳ `figur_viking_hrutr` | `SUBJECT: Viking battering ram (hrútr): a ship's mast with an iron-capped tip on wooden wheels under a roof of overlapping round painted shields; warriors pushing it.` |
| ⏳ `portre_viking_valslongva` / ⏳ `figur_viking_valslongva` | `SUBJECT: Viking traction stone-thrower (valslöngva): a tall wooden frame, a long arm with many pulling ropes and a sling with a stone; warriors in mail pulling the ropes.` |
| ⏳ `portre_japon_hajotsui` / ⏳ `figur_japon_hajotsui` | `SUBJECT: Japanese battering ram (hajōtsui): a heavy log hanging from ropes inside a wooden frame covered with wet straw mats on wheels; ashigaru pushing it.` |
| ⏳ `portre_japon_tosekiki` / ⏳ `figur_japon_tosekiki` | `SUBJECT: Japanese traction stone-thrower (tōsekiki): a wooden frame with a long throwing arm, many pulling ropes and a sling with a stone; ashigaru in conical jingasa hats pulling the ropes.` |

## 21. Ağıl (hayvancılık; Görkem, 2026-12-16; 6 bina resmi)

Yeni bina **Ağıl** (kimlik `agil`; özel adları Roma **Ovile**, Viking **Fjós**, Japon **Bokujō**) koyunları ve sığırları
barındırır. Köyde **surun dışında, sol köşede** durur (tarlaların yanında). Oyunda şimdilik her medeniyette kodla kurulan
geçici low-poly ağıl (`agil_model`: çitli ağıl, saman, koyunlar, inekler) görünüyor; çizimler gelince köyde 2B olur.

**Nasıl:** §20 ile aynı: Osmanlı, Roma ve Viking **üç aşama tek resimde**, o medeniyetin bina sohbetinde, ekte o
medeniyetin temiz bir bina çizimi (`bina_osm_ahir` ya da `bina_<roma|viking>_ahir` iyi gider) ve başında
`Match the style, camera, plot and light grey background of the attached image exactly.` İnsan yok, bayrak yok, yazı
yok; hayvanlar çizilir. Japon binası §15.4 kurallarıyla her aşama ayrı resim, insan ölçeğinde. Dosyaları
`art/gemini/`'nin köküne tablodaki adlarla kaydet.

| Dosya adı | Prompt |
|---|---|
| ⏳ `bina_osm_agil` | `BUILDING: Ağıl, a sheepfold and cattle pen outside the town walls. No people, no flags or banners, no text. STAGE 1: a square pen of rough wooden fencing with a gate, a haystack, a wooden water trough, four white sheep with dark faces. STAGE 2: a low open timber shelter with a terracotta tile roof along one side of a larger fenced pen, a haystack, a trough, a flock of six sheep and one brown cow. STAGE 3: a long cut-stone barn with a tiled roof and an arched door, a wide fenced yard with a gate, two haystacks, a long stone trough, a flock of sheep and two brown cows with small horns.` |
| ⏳ `bina_roma_agil` | `BUILDING: Ovile, a Roman sheepfold and cattle pen outside the walls. No people, no flags or banners, no text. STAGE 1: a square pen of wooden fencing with a gate, a haystack, a wooden trough, four white sheep. STAGE 2: an open shelter on brick pillars with a terracotta tile roof beside a larger fenced pen, a haystack, a stone trough, sheep and one cow. STAGE 3: an ochre-plastered stone stable with a tile roof and an arched door, a walled yard with a gate, haystacks, a long stone trough, a flock of sheep and two cows.` |
| ⏳ `bina_viking_agil` | `BUILDING: Fjós, a Viking cowshed and sheep pen. No people, no flags or banners, no text. STAGE 1: a round pen of woven wattle fencing, a haystack, a wooden trough, four shaggy sheep. STAGE 2: a small plank shelter with a turf roof beside a larger wattle pen, a haystack, a trough, sheep and one shaggy brown cow. STAGE 3: a long plank-and-stone cowshed with a turf roof and carved gable ends, a fenced yard, haystacks on drying racks, a flock of sheep and two cows.` |
| ⏳ `bina_japon_agil_1` | `BUILDING: Bokujō, the stock pen. Draw STAGE 1 (at the real human scale of the rules): a small pen of bamboo and wooden fencing with a gate, a rice-straw stack and a wooden trough, two black oxen and a few goats.` |
| ⏳ `bina_japon_agil_2` | `BUILDING: Bokujō, the stock pen. Draw STAGE 2 (at the real human scale of the rules): one open timber shelter with a thatched roof beside a fenced pen, straw stacks, a trough, three black oxen.` |
| ⏳ `bina_japon_agil_3` | `BUILDING: Bokujō, the stock farm. Draw STAGE 3 (at the real human scale of the rules): one long white-plastered stable with a dark tile roof and wide wooden doors on a stone base, a fenced yard, straw stacks, black oxen and horses.` |
