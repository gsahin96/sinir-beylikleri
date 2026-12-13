# Oyun kurulumu, harita boyutları ve nehirler

> CLAUDE.md'den taşındı (2026-12-13; bağlamı küçültmek için). Metin aynen; bölüm numaraları korunur.
> Bu konudaki kararlar burada güncellenir; CLAUDE.md'deki dizin satırı gerekirse düzeltilir.

### 4.34 Oyun kurulumu ve harita boyutları (Görkem'in isteği, 2026-12-08; uygulandı; `docs/TASARIM_OYUN_KURULUMU.md`)
- **Harita boyutları** `world.json › map_sizes` → `MapSizeDef` (`scripts/core/data/map_size_def.gd`; `db.world.map_sizes`,
  `size_def`, `sizes_for(mode)`, `default_size(mode)`, `size_rules`): 15×15 (10 oba, 6 vaha, 6 beylik; yalnızca tek
  oyunculu), 25×25 (28 / 16 / 6; çevrimiçide halka 9, en fazla 6 oyuncu), 51×51 (116 / 66 / 24; halka 19, en fazla 12
  oyuncu; `spawn_order` 12 yer). Eski `world.radius`, `camps/oases.count`, `multiplayer.radius/spawn_*/camps/oases`
  ve `rivals.json › count` kaldırıldı (sayılar boyutta). Beylik adları ve renkleri 24'e çıktı (18 yeni ad); ad havuzu
  boyutun beylik sayısı kadar (küçük haritada hep ilk 6 ad; eski haritalar değişmez). Çevrimiçi bölge ZP bantları
  yarıçapa oranla (`victory.json › multiplayer_region_vp.bands[].max_distance_ratio` 0,34 / 0,67: 25×25'te 4 / 8
  kare, 51×51'de 8,5 / 16,75; `mp_region_vp(uzaklık, yarıçap)`).
- Durum: dünyada `map_size` (kenar; `World.radius` = (boyut − 1) / 2, `World.size_rules`). `GameStateData.create_new(db,
  now, seed, mode, speed, size)` (geçersiz boyut kipin varsayılanı). `generate_sites`, `site_centers`, `spawn_slots`
  boyut kurallarını alır. Kayıt **v35** (göçte tek oyunculu 15, çevrimiçi 25; veride olmayan tek sayı boyut da açılır).
- **Yeni oyun kurulum ekranı** (`GameSetupForm`, `scripts/ui/widgets/game_setup_form.gd`): oyun modu (şimdilik yalnızca
  Zafer Puanı), hız düğmeleri (`balance.game_speed.options`; altında tahmini tur süresi `UiText.long_duration`),
  harita düğmeleri (altında kare, oba, vaha, beylik ve çevrimiçide en fazla oyuncu). Açılış ekranında "Yeni oyun" ve
  ilk açılıştaki "Başla" açar; Ayarlar'daki "Yeni oyuna başla" ve tur sonu "Yeni tur başlat" `EventBus.new_game_setup_requested`
  ile açar. `GameState.request_new_game(options)` → `boot(null, now, options)`. Hız sonra Ayarlar'dan değişebilir.
- **Çevrimiçi oyun kur** (`HostPanel`, `scripts/ui/widgets/host_panel.gd`; açılış ekranı › Çevrimiçi oyna › "Oyun kur
  (sunucu ol)"): ayarlar (`GameSetupForm` çevrimiçi kipte; hız varsayılanı `balance.game_speed.multiplayer_default` 2),
  ad, şifre, arkadaş sayısı, port; `user://server`'daki sunucu dünyalarının listesi (Görkem'in isteği, 2026-12-10: `ServerSettings.list_worlds`:
  şu anki `world.json` ve "Yeni dünya kur" ile kenara alınan `world.old-<zaman>.json` + `accounts.old-<zaman>.json`;
  saatlik yedekler listelenmez; her satırda oyuncu sayısı ve adları, turun günü, hız, harita, kayıt tarihi; eski
  dünyada "Aç" (`activate_world`: şu anki kenara alınır, seçilen şu anki olur), her birinde iki tıklamalı "Sil"
  (`delete_world`, çöp kutusuna); bağlantı noktasında sunucu çalışıyorsa ikisi de engellenir; testler
  `tests/test_server_worlds.gd`) ve "Devam ettir" /
  "Yeni dünya kur". Port boşsa oyun kendi exe'sini (dışa aktarılmışta `.console.exe`) `--headless -- --server --port
  --speed --map --players --invite N [--new-world]` ile `OS.create_process(..., true)` ayrı konsol penceresinde açar
  (oyun kapansa da çalışır), port açılınca davet kodlarını `accounts.json`'dan okur, kurucuyu (hesabı yoksa bir kodla)
  bağlar; sonra kalan kodlar ve adresler (`HostPanel.host_addresses`: Tailscale 100.64–127 önce) "Kopyala"
  düğmeleriyle. Port doluysa yalnızca bağlanır. Kurucunun adresi ve adı `client.cfg`'ye yazılır.
- **Sunucu:** `--map 25|51`, `--new-world` (`ServerSettings.retire_world`: `world.json` ve `accounts.json` →
  `*.old-<zaman>.json`); ayarlar `settings.json` (`ServerSettings.resolve/load_file/save_file`; komut satırı saklananı
  geçer; dünya kurulduysa etkisiz); `ServerCore.new(..., speed, map_size)`. Hazır satırında boyut.
- **Harita performansı:** düz kareler (yer/köy/macera taşımayan, seçili olmayan) arazi × 6 çeşit başına bir
  `MultiMeshInstance3D` (çeşit ve 4 yön karenin kimliğinden; çeşidin meshi bir kez `map_tile_model` ile kurulur,
  `MapView._variant_mesh`, statik önbellek); yer kareleri ve seçili kare eskisi gibi düğüm (düz örneği gizlenir),
  kameraya yakından kare başına 8 ms bütçeyle kurulur (`_pending_details`). Düz karelere tıklama haritayı kaplayan
  zemin gövdesinden (`GROUND_META`, `EntityView._entity_id_at`). Ölçüm 51×51: açılış ~1 dk → 0,3 sn (yer kareleri
  ~7 sn içinde dolar), 0,3 → ~170 fps, çizim çağrısı 26.847 → ~720; 15×15 de hızlandı.
- Testler `test_mp_world.gd` sonu, `test_server.gd` sonu.

### 4.40 Haritada nehirler (Görkem'in kararları, 2026-12-11; uygulandı)
- **Kararlar:** karelerden akan nehir (yeni arazi türü `river` "Nehir"; nehre köy, oba, vaha, macera kurulmaz —
  `sites.blocked_terrain`), köprüsüz her geçiş +1,5 kare yol, hazır köprüler (ordu dolanmak daha kısaysa köprüden
  geçer), kural herkese (oyuncu seferleri, maceralar, rakip orduları, eşkıya baskınları, kervanlar).
- Veri `world.json › rivers` (`WorldDef.river_*`): `count_by_size` (15: 1, 25: 1, 51: 2), `meander` 0,35,
  `edge_margin` 2, `bridges_min/max` 2–4, `crossing_penalty_tiles` 1,5, `seed_offset`.
- `core/Rivers` (saf): `generate` (dünya kurulurken bir kez; her nehir bir kenardan karşı kenara 4-komşulu kareler
  zinciri, kendi tohumuyla; ikinci nehir öbür yönde; köylerin, yerlerin, maceraların ve çok oyunculuda doğma
  yerlerinin üstünden geçmez — önü kapalıysa önceki sütunda yana kayıp dolanır; yolundaki göl kareleri de nehir olur ve çıkmaz kollar atılır
  (`_tidy`: ilk kareden son kareye en kısa yol; Görkem'in isteği, 2026-12-11: nehrin üstünde göl, köprülü çıkmaz kol
  gereksizdi; eski kayıtlarda okurken de uygulanır, atılan koldaki köprü nehrin en yakın karesine taşınır); köprüler
  nehir boyunca eşit aralıklı), `set_rivers` (dizinler `river_tiles`, `bridge_tiles`, yol önbelleği `route_cache`;
  kayda yazılmaz), `is_river/is_bridge`, `connections` (kanal yönleri: nehir komşusu, harita kenarı; yandaki göle kol açılmaz),
  `crossings` (düz yol üzerindeki karelerde nehir dizileri; dizide köprü varsa cezasız), `travel_distance`
  (düz + ceza ya da tek köprüden dolanma, hangisi kısaysa), `route` ([başlangıç, (köprü), varış]). Prototip harita
  testi değişmez (`World.terrain` ve `generate_sites` aynı; nehir `World.tile_terrain`). `World.travel_distance` →
  `Expeditions.travel_time`, `Raids.march_seconds`, `Rivals.march_seconds`, `Caravans.travel_time`.
- Kayıt **v40**: dünyada `rivers: [{tiles, bridges}]`; eski kayıtta okurken mevcut köylerin ve yerlerin üstünden
  geçmeyecek biçimde üretilir (hiçbir şey silinmez). Testlerde `new_state()` nehirsiz kurar; `tests/test_rivers.gd`.
- Harita: nehir kareleri ayrıntılı düğüm (`map_view._is_plain`), `info.river` yönleri + `info.bridge`;
  `map_tile_model._river`: kıyı + kanal (su rengi köşe renginden tanınıp dalgalanır, §4.36), sazlar, köprü karesinde
  akışa dik taş köprü (etiket "Köprü"). Sancaklar köprüden dolanan yolu izler (`map_view._march_path` →
  `Rivers.route`). Seçim panelinde nehir/köprü açıklaması; Nasıl Oynanır › ORDU VE HARİTA.
- **Akan su ve göller (Görkem'in isteği, 2026-12-11):** nehir karesinde suyun geldiği kenardan ortaya ve ortadan
  gittiği kenara iki şerit (`map_tile_model._flow_water`; birleşik meshe girmez, `NO_MERGE_META`; tüm karelerde ortak
  malzeme, `water.gdshader` `uv_flow` kipi, hız `map_tile.params.river_flow_speed`); yönler ve sıra
  `Rivers.flow(db, s, x, y)` → `info.river_up/river_down/river_order` (UV.x = sıra × kare boyu: desen kareden kareye
  sürer; sıradaki kare göl ardındaysa göle, ilk/son karede harita kenarına bakar). **Hata düzeltmesi:** haritanın
  çevre çayır levhası (`map_scenery`, 0,24 m) haritanın altından değil üstünden geçiyordu ve göl karelerini (0,1 m)
  örtüyordu (sazlar dışarı çıkıyordu; nehir göllerde kopuk görünüyordu). Artık harita alanını dışarıda bırakan çerçeve +
  karelerin altında `map_floor_y` (0,08 m) zemin.
- **Medeniyet bayrakları (Görkem'in isteği ve örnekleri, 2026-12-11):** sefer sancakları büyüdü (`MapView.FLAG_SIZE`
  1,15 × 0,77 m, direk 2 m) ve bezi medeniyetin bayrağı: `assets/flags/<medeniyet>.svg` (Osmanlı yeşil zemin üç beyaz
  hilal, Roma altın zemin iki başlı siyah kartal, Vikingler kırık beyaz zemin çeyrek daire çerçevede kuzgun; özgün
  çizimler, `importer="keep"`, dışa aktarma `include_filter`'da), `civilizations.json › flag` (`CivilizationsDef.flags`).
  Kendi seferlerin (kervan hariç), Roma şehri / Viking yurdu orduları ve başka oyuncuların ordusu bayraklı, askerleri
  medeniyetin renginde; beylik orduları ve eşkıyalar düz renk (`MapView._make_marker(..., civ)`, `_flag_texture`).
- **Harita dışında süren nehir (Görkem'in isteği, 2026-12-11):** her nehrin girdiği ve çıktığı kenardan çevre
  katmanının sonuna kadar kıvrılan görsel uzantı (`map_view._river_extensions`; `map_scenery.params.river_extension`:
  genişlik, kıyı, renk ve akış haritanın nehir karesiyle aynı, `step` m adımda `meander` oranında kıvrılır; desen
  `along_start`/`along_end` ile kenardaki kareden sürer). `Scenery` artık `params.rivers` listesiyle birden çok nehir
  çizer. Nehirler değişince (başka dünya) çevre katmanı yeniden kurulur (`_built_river_sig`).
- **Bayraklar dalgalanır, seçilen boş kare değişmez (Görkem'in isteği, 2026-12-13 gece):**
  - Sur kapılarının tam üstünde büyük medeniyet bayrağı (`WallModel._gate_standard`: 1,6 × 1,05 m bez, direk
    2–3,2 m; dört kapı stilinde; burçlardaki küçük bayraklar duruyor).
  - Haritada oyuncu köylerinin (kendi köyün dahil) yüksek direğinde medeniyetin bayrağı dalgalanır
    (`MapTileModel._player_marker`: bez `NO_MERGE_META`, birleştirilen meshe girmez; takım rengi halkada ve direğin
    tepesinde kalır). Yürüyen ordunun bayrağı düz dörtgen yerine dalgalanan bez (`MapView`, `Ambience.flag_material`).
  - Boş kare seçilince başka bir kareye dönüşüyordu: düz kareler kimliğin özetinden çeşit (6) ve yön (4) seçen
    MultiMesh, seçilen kare ise süsünü kimliğin kendisinden üretiyordu. Artık seçilen boş kare aynı çeşit (`"id":
    "plain:N"`) ve yönle (`_plain_basis`) çizilir (`MapView._is_empty_tile`).
