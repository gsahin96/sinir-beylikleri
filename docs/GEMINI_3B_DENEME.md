# Gemini 3B model denemesi

Amaç: binaların 3B modellerini Gemini'nin yapıp yapamayacağını küçük bir denemeyle görmek. Şu an oyundaki binaların
hiçbiri dosya değil: her model `scripts/world/models/<bina>_model.gd` içinde GDScript koduyla, kutu, silindir ve
elle kurulan üçgenlerden çalışırken üretiliyor. Godot'nun en iyi okuduğu 3B dosya biçimi **glTF 2.0**: tek dosyalık
`.glb`. `.obj` da okunur, ama tek parça statik ağdır (dönen kanat, ayrı bayrak gibi parçalar taşıyamaz).

**Sonuç (2026-12-10):** Gemini dört `.glb`'yi de şartnameye uygun üretti (Godot'da sorunsuz açıldı; ölçek, yön,
adlı parçalar `Chimney_n`, `Flag`, `Sails` doğru; 814–2.360 üçgen). Ama görünüş kodla kurulan modellerin benzeri,
çizimlerin güzelliğine yaklaşmıyor; Görkem beğenmedi. **Karar: 2B çizim yolu** (CLAUDE.md §4.37); hareketli parçalar
ayrı katman (GEMINI_PROMPTLARI §9). Ham dosyalar `art/gemini3d/`.

Promptlar İngilizce (resim ve kod üreticileri İngilizce talimata daha sadık kalıyor), açıklamalar Türkçe.

## Nasıl kullanılır

1. Gemini'de **yeni bir sohbet** aç.
2. Referans resmi ekle: `art/gemini/bina_osm_konak.jpg` (üç aşama yan yana) ya da yalnızca istenen aşama
   (`assets/buildings/osmanli/konak_1.png`, `_2`, `_3`).
3. Önce **§1 Teknik şartname** mesajını gönder, sonra §2'deki model mesajlarını **birer birer** gönder.
4. Gemini ne verirse (dosya, kod bloğu veya betik) `art/gemini3d/` klasörüne kaydet, dosya adı tablodaki gibi
   (`osm_konak_1.glb` …). Kod bloğu verdiyse metni aynı adla `.obj` / `.mtl` / `.py` olarak kaydet.
5. Bana "3B denemeler geldi" de: Godot'ya alıp oyunun kamerasıyla çizimin ve şu anki modelin yanına koyup
   karşılaştırırım.

Önce yalnızca **konak_1** ile başla. O iyi gelirse 2 ve 3'e geç; kötü gelirse hangi biçimde (glb / obj / betik)
geldiğini ve nasıl kötü olduğunu söyle, şartnameyi ona göre düzeltelim.

## 1. Teknik şartname (ilk mesaj)

```
I am making a small isometric strategy game in the Godot 4 engine. I need low-poly 3D models of buildings that
match the attached reference drawing as closely as possible. Please read these rules once; the next messages will
each ask for one model.

OUTPUT FORMAT, in this order of preference:
A) A downloadable binary glTF 2.0 file (.glb).
B) If you cannot create downloadable files: a Wavefront OBJ file and its MTL material file, as two separate
   complete code blocks I can save as text (no "..." or omitted parts).
C) If neither is possible: a complete Blender 4.x Python script (bpy) that builds the model from scratch and
   exports it as .glb next to the .blend file.
Tell me clearly which option you used.

COORDINATES AND SCALE:
- 1 unit = 1 metre. +Y is up. Right-handed, like glTF.
- The model stands on the ground plane y = 0, centred on the origin.
- The whole building, including its yard objects, must fit inside a 3.6 m x 3.6 m square footprint
  (x and z from -1.8 to +1.8). Maximum height about 5 m.
- The game camera is orthographic and looks down 30 degrees from the +X/+Z diagonal (from the corner between +X and
  +Z). So the two faces the player sees are the +X face (screen right) and the +Z face (screen left). Put the main
  door, windows and details on those two faces, exactly as they appear in the drawing: the drawing's lower-left face
  is +Z, the drawing's lower-right face is +X.
- Do NOT model the sandstone ground slab / plot, and do NOT model any people. The game draws its own plot.

STYLE:
- Low-poly, flat-shaded, solid colours only. No textures, no UV maps needed, no image files.
- Keep each model under 3000 triangles. Simple geometric pieces (boxes, prisms, low-sided cylinders and cones,
  hemispheres for domes) are fine and preferred.
- All faces must point outwards; no hidden internal faces; no holes in visible surfaces.
- Use a small set of named materials with these colours (sRGB hex), reuse them:
  stone #CDB58C, stone_dark #A48F6B, plaster #F0E7D3, timber #74502F, roof #BB5634 (terracotta tiles),
  roof_dark #94432A, lead #848E9B (lead domes / grey roofs), glass #4B4134 (window glass), door #6A4528,
  trim #2F6FB3 (Iznik-blue tile band), flag #C0302A, gold #C9A227, cypress #3E6B3E, water #5E9CC0.

NAMED PARTS (the game animates or decorates these, so keep them as separate named objects / nodes):
- "Chimney_1", "Chimney_2", ...: an empty / point (or a tiny 2 cm cube) placed exactly at the mouth of each chimney.
  The game emits smoke there.
- "Flag": the cloth of a flag as its own separate flat mesh (a thin rectangle subdivided into about 8 x 2 quads),
  attached to the pole along its left edge. The game makes it wave.
- "Sails" (windmill only): the whole sail assembly as one object whose pivot / origin is the hub, so the game can
  spin it around its axis.
Everything else may be one merged mesh.

Before each model, briefly list the main parts you will build (2-6 lines), then produce it.
```

## 2. Modeller (her satır ayrı bir mesaj)

| Dosya adı | Mesaj |
|---|---|
| `osm_konak_1.glb` | `MODEL: Merkez Konak, stage 1 (the LEFT building in the attached drawing). A humble single-storey Ottoman house: low grey stone foundation, whitewashed plaster walls with dark timber corner posts, a middle post and one diagonal brace on each visible face, a hipped terracotta tile roof with wide eaves, one whitewashed chimney with a tiny tiled cap near the back of the roof. Door with two stone steps on the +X face; one window on the +X face; two windows on the +Z face. A small wooden bench and a clay jar beside the door. Name the chimney marker "Chimney_1".` |
| `osm_konak_2.glb` | `MODEL: Merkez Konak, stage 2 (the MIDDLE building). Two storeys: a cut-stone ground floor with an arched wooden door on the +X face and small barred windows; a whitewashed timber-framed upper floor that projects about 25 cm out over the +X and +Z faces (çıkma), carried by diagonal wooden brackets; a small projecting bay (cumba) on the +X face with its own small hipped roof joining the main roof; a hipped terracotta roof with wide eaves; two whitewashed chimneys with tiny tiled caps ("Chimney_1", "Chimney_2"); a short low stone wall behind the house on the +X side.` |
| `osm_konak_3.glb` | `MODEL: Merkez Konak, stage 3 (the RIGHT building). A grand three-storey konak: cut-stone ground floor with arched windows and an arched door on the +X face; two whitewashed timber-framed upper floors, each projecting slightly, with many small dark windows; an Iznik-blue tile band under the eaves; a two-storey bay window (cumba) on the +X face with its own hipped roof; a large hipped terracotta roof; three capped chimneys ("Chimney_1".."Chimney_3"). In front of the +X face a small paved courtyard enclosed by a low stone wall with an arched gate, a stone well with a tiny tiled roof, a cypress tree, and a flag pole with a red flag ("Flag").` |
| `osm_degirmen_2.glb` | `MODEL: Değirmen (windmill), stage 2 (the MIDDLE building of the attached windmill drawing, art/gemini/bina_osm_degirmen.jpg). A tall round whitewashed stone tower, slightly tapered, with a timber ring at the top and a lead-grey conical cap; four large cloth sails on wooden lattice frames facing +X, built as one object named "Sails" with its pivot at the hub so it can spin around the X axis; a small wooden door on the +X face and a wooden landing with railing and stairs on the +Z side; grain sacks and a barrel at the foot.` |

## 3. Neye bakacağım

- Dosya Godot'ya sorunsuz giriyor mu (biçim, ölçek, yön, yüz yönleri).
- Kamerayla bakınca çizime ne kadar benziyor; şu anki kodla kurulan modelden iyi mi.
- Adlı parçalar (baca noktası, bayrak, kanat) yerinde mi; duman, bayrak dalgası ve kanat dönüşü bağlanabiliyor mu.
- Üçgen sayısı ve renkler (düz renk, şartnamedeki malzemeler).

Deneme iyi giderse: dosyalar `assets/models/osmanli/<bina>_<aşama>.glb` olur, `visuals.json`'daki kurallar bu
dosyaları gösterir, kodla kurulan model geri dönüş olarak kalır. Kötü giderse kodla kurulan modellerle devam ederiz
ya da 2B çizim yolunu deneriz.
