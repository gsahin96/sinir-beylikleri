# Kahraman

> CLAUDE.md'den taşındı (2026-12-13; bağlamı küçültmek için). Metin aynen; bölüm numaraları korunur.
> Bu konudaki kararlar burada güncellenir; CLAUDE.md'deki dizin satırı gerekirse düzeltilir.

### 4.18 Kahraman (uygulandı)
- **Kararlar (Onur):** oyunun başından köyde, ücretsiz kahraman ("Bey", ad değiştirilebilir). Savaşta **güçlü birlik + ordu bonusu**: kendi saldırı/savunması (piyade; Silahhane donanımı uygulanmaz), katıldığı seferde ordunun saldırısına, köydeyken köy savunma bonusuna yüzde. **Can + diriltme:** tarafının kayıp oranı kadar can kaybı, tarafı tamamen yenilirse veya can 0'da ölür; Merkez Konak'tan bedelli/süreli diriltme, seviye ve puanlar korunur. **Puan dağıtımı:** deneyim öldürülen düşmanlardan, her seviye 4 puan (güç, saldırı bonusu, savunma bonusu, üretim). **Maceralar** olacak (Adım 2). **Baskın savunması oyuncunun seçimi, varsayılan kapalı** (kapalıyken kahraman baskında saklanır; aksi halde birliksiz yeni oyuncunun kahramanı ilk baskında ölürdü). **Tüketim 4/sa × hız en baştan.**
- Veri `data/hero.json` → `HeroDef` (tüm sayılar; puan anahtarları `HeroDef.POINT_KEYS` sabit). Değerler: saldırı/savunma 60, hız 8, tüketim 4, taşıma 0, can 100, iyileşme 5/sa × hız, deneyim = Σ öldürülen × (saldırı + piyade savunması) / 4, seviye L→L+1 için 60 × L (seviye 1 başlar, en fazla 30; Görkem 2026-12-06: önceden /10 ve 100 × L, 10. seviye ≈ 150 macera → ≈ 28), puan başına güç +15, bonuslar +%1; diriltme 150 × (seviye + 1) her kaynak, 1800 sn × (1 + 0,1 × seviye) ÷ hız.
- Kod: `core/Hero` (seviye toplam deneyimden hesaplanır; `after_battle` deneyim + can + rapor özeti). Durum `GameStateData.hero_*` (ad, xp, puanlar, can, ölü, diriltme başlangıç/bitiş/bedel, `hero_defends`); seferde `Expedition.hero`. `Combat.fight(..., attacker_multiplier, attacker_hero_attack, defender_hero_defense)` ve sonuçta `attacker_ratio/defender_ratio`. `Expeditions.send/check_send/travel_time(..., with_hero)`; kahraman tek başına gidebilir, keşfe gidemez (`FAIL_SCOUT_ONLY`), köyde değilse `FAIL_HERO_UNAVAILABLE`. `Raids.resolve` kahramanı `Hero.defends_raid` ise katar. Raporlarda `hero` alanı. İyileşme `Simulation._accumulate`'te; olay `EVENT_HERO_REVIVED`. Tüketim `Economy.army_upkeep`, üretim bonusu `Economy.production_bonus`.
- Komutlar: `request_send(..., with_hero)`, `request_hero_point(key)`, `request_revive_hero()`, `request_rename_hero(name)`, `request_set_hero_defends(bool)`; sinyal `hero_changed`; seviye atlama ve ölüm bildirimleri.
- Kayıt **v7**: `hero {name, xp, points, health, dead, revive_start, revive_end, revive_cost, defends}`, seferlerde `hero`; v6'dan göçte kahraman köyde, tam can. Tutarsız kahraman seferi (ölüyken veya birden çok) okumada düzeltilir.
- Testlerde `TestCase.new_state()` kahramanı **ölü** kurar (eski testlerin tüketim/savunma sayıları değişmesin); kahraman testleri `with_hero(s)` kullanır.
- **Maceralar (uygulandı):** kurallar `hero.json › adventures` → `AdventuresDef` (**ilk macera oyunun başında** (`first_after_hours` 0, `Adventures.first_delay_sec`) köye en fazla `first_max_distance` 3 kare uzakta (`Adventures.FIRST_FLAG` işareti; Görkem'in isteği 2026-12-06), sonra her 3 oyun saatinde bir (2026-12-06'da 8'den), en fazla 5 aktif (3'ten), en fazla 3, 24 oyun saati sonra kaybolur; `terrains`: çayır/orman/tepe; can kaybı 5 + rastgele(0–15) + 2 × uzaklık; sağ kalırsa deneyim 50 + 15 × uzaklık (2026-12-06'da 15 + 5'ten) ve rastgele bir kaynaktan taban(100 + 40 × uzaklık), dönüşte depoya; ölürse ödül/deneyim yok). Kod `core/Adventures` + `Adventure`; durum `s.adventures`, `adventure_next` (0 = kapalı, yalnızca testlerde), `adventure_rng` (tohumlu, `GameStateData.adventure_seed`). Sefer türü `Expedition.TYPE_ADVENTURE` (yalnızca kahraman, `target_id` macera kimliği; macera varmadan kaybolduysa kahraman geri döner). Olay `Simulation.EVENT_ADVENTURE` (`spawned` / `expired`); rapor türü `Expeditions.REPORT_ADVENTURE` ("Macera" / "Kahraman düştü", ödül). Sinyal `adventures_changed`; yeni macera bildirimi. Kayıt **v8** (`adventures {list, next, rng}`, seferlerde `target_id`); v7'den göçte ilk macera şimdiden bir aralık sonra. Testlerde `new_state()` maceraları kapalı kurar.
- **Kahraman sekmesi ve envanter (Görkem'in isteği, 2026-12-07; `docs/TASARIM_ENVANTER.md`):** veri
  `hero.json › items` → `HeroItemsDef` (`db.hero.items`): `find_chance` 0,3, `bag_size` 12, `tiers` (nadirlik
  **Genel / Sıradan / Nadir / Seçkin**, ad ve çerçeve rengi beyaz / yeşil / mavi / mor (Görkem'in isteği,
  2026-12-08; sayılar onaylandı); bozdurma `sell` 50/100/300/800 her kaynak; 2026-12-18'den beri 2/5/15/45 altın, hazineye), `merge_count` 3, `tier_by_distance` (≤3 kare
  55/35/9/1, ≤5 35/40/20/5, ötesi 20/40/28/12), `slots` (weapon, shield, armor, helmet, mount), `list` 20 eşya (her
  yuva × nadirlik bir eşya; Genel: Kama, Hasır kalkan, Deri zırh, Keçe külah, Katır; eski "Keçe zırh" artık
  "Demir zırh" (kimlik `kece_zirh` kaldı); etkiler `attack_pct`/`defense_pct` (kahramanın kendi değerinin — taban + güç puanları — yüzdesi;
  Görkem'in kararı 2026-12-07, düz +15…+70 güç puanlarının yanında görünmüyordu): Silah saldırı %5/10/20/35, Kalkan
  savunma %5/10/20/30, Zırh savunma %6/12/25/40, Miğfer savunma %3/5/10/20, Binek hız +2/3/6/10; düz `attack`/`defense` (kullanılmıyor),
  `speed` kare/sa, `adventure_damage` oran, `regen` oran; her yuva ve
  derecede en az bir eşya olmalı). Kod `core/HeroItems` (saf): `bonus`, `equip` (çantadan; yuvadaki eşya çantada
  aynı yere), `unequip`, `sell` (bağlam köyüne), `roll` (oyuncunun ayrı eşya üreteci `hero_item_rng`: macera
  sonuçları değişmez; çanta doluysa `kept: false`),
  **birleştirme** (2026-12-15'ten beri el ile, aşağıda "El ile birleştirme"; eski otomatik `merge` duruyor ama
  çağrılmıyor: aynı eşyadan 3 tane (çanta + takılı) → bir üst nadirlikteki aynı yuva eşyası; önce
  çantadakiler harcanır, takılı olan harcandıysa sonuç takılır; zincirleme; Seçkin birleşmez; `roll` sonucunda
  `merged [{from, to}]`, kayıt okumada da uygulanır), takma/çıkarma kahraman seferde değilken (`FAIL_AWAY`), ölüyken
  olur, takılı eşya ölümde kalır. Etkiler: `Hero.attack/defense` = `base_attack/base_defense` × (1 + yüzde) + düz, yeni `Hero.speed` (seferde ve
  `Expeditions.travel_time`'da), `Adventures.resolve` (can kaybı × (1 − zırh), sağ dönüşte `roll`, raporda
  `item {item, kept}`), `Hero.regenerate` (× (1 + miğfer)). Oyuncuda `hero_items`, `hero_equipped`,
  `hero_item_rng` (kayıtta `hero.items/equipped/item_rng`). Kayıt **v31** (okumada bilinmeyen eşya atılır, yanlış
  yuvadaki çantaya döner, çanta sınırı). Komutlar `equip_item {index}`, `unequip_item {slot}`, `sell_item {index}`;
  `GameState.request_equip_item/unequip_item/sell_item`. Arayüz: **Kahraman sekmesi** (`scripts/ui/hero_page.gd`,
  `HeroPage.PAGE_ID "hero"`, sekme 5 — Raporlar 6, Görevler 7, İstatistikler 8; Input Map `tab_8`; sekme simgesi
  `tab_hero`, rozet dağıtılmamış puan): `HeroCard` Ordu sayfasından buraya taşındı (Ordu sayfasında bağlantı),
  TEÇHİZAT (beş `ItemTile`, `scripts/ui/widgets/item_tile.gd`: yuva simgesi, nadirlik renginde çerçeve (Genel'in
  beyazı açık zeminde gri), renkli adlı ipucu, boş yuva soluk), ÇANTA n/12 (6 × 2), ayrıntı (ad nadirlik renginde
  koyu konturlu, "Nadirlik: X · yuva · n / 3 → üst eşya", etkiler `UiText.item_effects_text`, takılıyla
  karşılaştırma, Tak / Çıkar / Bozdur). Simgeler `assets/icons/item_<yuva>.svg` (kılıç, kalkan, pullu zırh, sivri
  miğfer, eyerli at başı; `importer="keep"`; visuals.json › icons). Bildirim ve macera raporunda "Bulunan eşya: X
  (nadirlik)" / "Çanta dolu: X bırakıldı" / "3 X birleşti → Y (nadirlik)" (`UiText.item_found_text`,
  renkli ad `UiText.item_bbcode`). Sağ paneldeki köy ordusunda kahraman satırı
  (simge, ad, can / seferde / ölü). Nasıl Oynanır'da "KAHRAMAN VE TEÇHİZAT". Testler `tests/test_hero_items.gd`.
- **Silah daha sık (Görkem'in isteği, 2026-12-11):** bulunan eşyanın yuvası `hero.json › items.slots[].weight`
  ağırlığıyla seçilir (`HeroItems._pick_slot`; silah 3, diğerleri 1 → bulunanların ~%43'ü silah, maceraların ~%13'ü).
- **Vaha kahramanla ilhak edilir (Görkem'in kararı, 2026-12-11):** kahramanın katıldığı yağma seferi vahaya varınca
  savaştan sonra vahada hayvan kalmamışsa ve kahraman sağsa, ilhak hakkı varsa vaha çıkış köyüne ilhak edilir
  (`Expeditions.arrive` → `World.annex`; raporda `annex: "annexed"` ya da hata kodu, Raporlar'da "İlhak" satırı).
  Vaha panelindeki "Vahayı ilhak et" düğmesi kaldırıldı, yerine nasıl yapılacağı yazar (komut `annex` duruyor).
  Test `test_expeditions.gd › test_hero_annexes_cleared_oasis`.
- **Kahramanın görünümü (Görkem'in isteği, 2026-12-07):** Kahraman sekmesinde tam boy çizim `HeroFigure`
  (`scripts/ui/widgets/hero_figure.gd`): **Gemini katmanları (2026-12-10; önceki SVG katmanları ve
  `tools/kahraman_figur*.py` kaldırıldı)** `assets/figures/hero_<medeniyet>/` › `body.png` (teçhizatsız taban) ve
  `<armor|weapon|helmet|shield>_<d>.png` (yalnızca eşya; hepsi 600 × 900 aynı tuval) üst üste: body → armor → weapon →
  helmet → shield (d = nadirlik 0–3), boş yuvanın katmanı yok; medeniyetin klasörü yoksa varsayılanınki
  (`HeroFigure.layer_dir`). Binek resmi `assets/figures/hero_mounts/mount_<d>.png` (1000 × 900, ayak çizgisi
  tabanla aynı: alttan 57 px). Sayfada (Görkem'in isteği, 2026-12-10): çizim solda kart ve teçhizatın boyunca
  uzun sütun (`HeroPage.FIGURE_HEIGHT` 620), katmanlar boş kenarları kırpılarak (`HeroFigure.FIGURE_REGION`, tüm
  katmanların ortak dolu alanı; `AtlasTexture`) çizilir; binek ayrı kutuda (`MountPicture`,
  `scripts/ui/widgets/mount_picture.gd`: sağ sütunda eşya ayrıntısının altında, solda atın resmi, sağda ad, nadirlik,
  etki; binek takılı değilse gizli; kahramanın arkasında duran at doğal görünmüyordu). Kart portresi 84 px
  (`HeroCard.PORTRAIT_SIZE`). Üretim: Gemini'de taban figür, sonra her eşya **taban resmin düzenlenmesiyle**
  (yalnızca eşya eklenir; ölçüldü: kayma 0 px, eşya dışında fark ~1), `tools/kahraman_katman.py` eşyayı taban ile
  farktan keser (eşik, açma/kapama, boşluk doldurma, kenar yumuşatma, magenta silme + 1 px aşındırma; binekte pembe
  arındırma). Promptlar `docs/GEMINI_PROMPTLARI.md` §6–§7, ham dosyalar `art/gemini/kahraman_<osm|roma>_*`,
  `binek_<d>`. Haritada kahramanlı seferde bölüğün önünde altın renkli
  kahraman (`map_view._add_hero`); binek takılıysa bineğin renginde low-poly atın üstünde (`visuals.json ›
  map_tile.params.hero_color`, `hero_mount_colors`); kahraman tek başınaysa yalnız o. Kahraman kartında değerler
  toplam ("Saldırı 486"); fare üstüne gelince ipucu (`RichTooltipLabel`, renkli): "360 + 126 Ejder kılıcı bonusu"
  (eşyalar yeşil) ve "360 = taban 60 + güç puanları 300" (Görkem'in isteği 2026-12-08; önceden "180 +60") ve "Teçhizat: macerada can kaybı −%20, iyileşme +%70".
- **Ordu hızı:** sefer en yavaş birimin (ve kahramanın) hızıyla yürür (`Expeditions.slowest_speed`); `SendTroops`
  bilgi satırında "En yavaş: X (N kare/sa)".
- **Macera sırası (Görkem'in isteği, 2026-12-07):** kahraman seferdeyken veya ölüyken macera karesinde "Bey dönünce
  yolla (sıraya ekle)" / "Sıradan çıkar" (`Adventures.enqueue/dequeue`, en fazla `max_active`; gidilen macera
  girmez). Kahraman köyüne dönünce (ölüyse dirilince) sıradaki maceradan sağ çıkacak kadar canı varsa (en kötü can
  kaybı zırhla + 1, `Adventures.safe_health`) hemen, yoksa iyileşeceği an (`Hero.regen_per_second`) kendiliğinden
  yola çıkar: `Adventures.queue_dispatch_time` → `next_event_time(db, s)`, `tick` → `_dispatch` (kahramanın köyünden
  `Expeditions.send`; sonuç `dispatched`, gönderilemeyen düşer); sıradaki macera kaybolmaz, kahramanı bekler (2026-12-21; önceden kaybolan sıradan düşerdi). Oyuncuda
  `adventure_queue` (kayıtta `adventures.queue`). Kayıt **v32**. Komutlar `queue_adventure`, `unqueue_adventure`;
  `GameState.request_queue_adventure/unqueue_adventure`, "yola çıktı" bildirimi. Sağ panelde kahraman satırında
  "sırada N macera". Testler `test_adventures.gd` sonu.
- **Arayüz (eski, Ordu sayfası):** Ordu sayfasının üstünde `HeroCard` (ad düzenlenir, durum, seviye + deneyim çubuğu, can çubuğu, değerler, puan dağıtma "+", "Baskınlarda köyü savunsun", ölüyken diriltme bedeli/süresi/düğmesi; `simulation_advanced` ile canlı). Diriltme buradan yapılır (Merkez Konak'tan değil). `SendTroops`'ta "… katılsın (kahraman)" (kahraman köydeyse; birlik yokken de tek başına gönderilebilir). Haritada macera karesi `site_kind "adventure"` (sandık + bayrak, `visuals.json › map_tile.params.adventure_color`, `move_colors.adventure`); seçilince seçim panelinde kaybolma, yol süresi, can kaybı aralığı, kazanç ve "… maceraya gönder". Raporlarda "KAHRAMAN" satırı (`UiText.hero_report_line`). Sağ panelde macera seferleri ve kahraman ipucu. İşaret kutuları `GhostButton` varyasyonuyla (aksi halde temanın mavi düğme stilini alır).
- **Teçhizatsızken hareketli kahraman (Görkem'in isteği, 2026-12-13 gece; Gemini Omni 1.2 Flash):** önceki "canlı
  resim" (gölgelendiriciyle salınım, `0cdfb92`'de geri alındı) yerine gerçek video. `HeroFigure`: kahraman hiçbir eşya
  takmamışken ve `assets/figures/hero_<medeniyet>/idle.ogv` varsa taban çizimin yerine sessiz ve döngüde oynar
  (`VideoStreamPlayer`, ilk kare çözülene kadar 0,15 sn taban görünür), eşya takılınca durağan katmanlara döner
  (hareket eden gövdeye durağan eşya oturmaz; Görkem bu yolu seçti, kademe başına video seçeneği yerine). Görünmezken
  durur; `show_kit` (vitrin) hep durağan. Zemin magenta: `assets/shaders/magenta_key.gdshader` (magentalık =
  min(r, b) − g; 0,12–0,5 arası yumuşak kenar, kenardaki magenta kırmızı/maviden düşülür; **dikkat:** Godot 4'te
  gelen `COLOR` zaten doku × köşe rengi, dokuyu yeniden okuyup `COLOR`'la çarpmak renkleri karesiyle koyulaştırıyordu).
  Godot yalnızca Ogg Theora oynatır: `python tools/kahraman_video.py <mp4> <medeniyet>` (ffmpeg; winget
  `Gyan.FFmpeg.Essentials`, Görkem onayıyla kuruldu) ilk karede figürü `body.png`'ye hizalar (baş-ayak boyu, yatayda en
  çok örtüşme; `--preview` hizalama resmi), sesi atar, `FIGURE_REGION`'u (384 × 844) keser, Theora'ya çevirir.
  İlk video: Japon (`art/gemini/Nefes_alsın_küçük_hareketler_yapsın_514edef3.mp4`, 720 × 1280, 8 sn; ölçek 0,7036,
  kaydırma 47 px; 1,4 MB). Gemini kahramanın eline kılıç koymuş (taban çizimde el boş); kılıcın ucu sütunun sağ
  kenarında biraz kesiliyor. Diğer medeniyetler için istem `GEMINI_PROMPTLARI` §17. Oyunun Kahraman sekmesinde ayrı
  APPDATA ile ekran görüntüsüyle denetlendi. Seçim ekranına da hareketli arka plan yolu hazır (`civ_select_screen.gd ›
  VIDEO_PATH`, `assets/ui/secim_<kimlik>.ogv`, `tools/video_cevir.py`); henüz videosu yok.

### 4.56 + basma (Görkem'in isteği ve sayıları, 2026-12-15; Knight Online'daki gibi)
- **Kurallar** (`hero.json › items.upgrade` → `HeroItemsDef.scroll_name/scroll_chance/bonus_per_plus/upgrade_success`,
  `max_plus()` = tablonun uzunluğu): kahraman sağ dönülen macerada %25 olasılıkla bir **Yükseltme Parşömeni** bulur
  (`HeroItems.roll_scroll`, eşya bulmadan sonra aynı `hero_item_rng`'den; raporda `scroll: true`, bildirim ve Raporlar'da
  "Parşömen" satırı). Bir parşömenle eşya +N'den +N+1'e basılır; başarı `success[N]`: +1/+2/+3 %100, +4 %70, +5 %55,
  +6 %40, +7 %30, +8 %20, +9 %12. Başarısızlıkta eşya **yanar** (yok olur); parşömen her denemede gider. Her artı eşyanın
  bütün etkilerini temel değerin %10'u kadar artırır (+9 = × 1,9; `HeroItems.effects`, `bonus` bunu kullanır).
  Artılı eşyalar birleşmez (birleştirme yalnızca düz kimlikleri sayar). Takılı eşya da basılır (kahraman seferdeyken
  değil); çantadaki her zaman.
- **Kimlik:** artılı eşya `"<kimlik>+N"` (`HeroItems.PLUS_SEP`, `base_id`, `plus_of`, `with_plus`, `plus_valid`; +0 düz
  kimlik, "+0"/"+03"/en yüksek artının üstü geçersiz). `HeroItems.item` artıyı soyup verideki tanımı döndürür; bu yüzden
  çanta, takılı yuvalar ve kayıt aynı `String` dizileri olarak kaldı. Parşömenler oyuncuda sayaç `hero_scrolls`
  (kayıtta `hero.scrolls`). Kayıt **v47** (okumada geçersiz artılı eşya atılır, eksi sayaç 0).
- **Komut** `upgrade_item {index, slot}` (index ≥ 0 çanta, değilse yuva) → `HeroItems.upgrade` sonucu
  `{code, item, success, result ("" = yandı), chance}`; hatalar `FAIL_NO_SCROLL`, `FAIL_MAX_PLUS`, `FAIL_AWAY`,
  `FAIL_INVALID`. `GameState.request_upgrade_item` bildirim ve `hero_changed` vermez: canlandırma bitince ekran verir.
- **Arayüz:** Kahraman sekmesinde eşya ayrıntısında "Geliştir (+)" (ipucunda olasılık), çanta başlığının yanında parşömen
  simgesi ve sayısı (`assets/icons/item_scroll.svg`, `visuals.json › icons.item_scroll`), eşya kutularında sağ üstte
  altın "+N" (`ItemTile`), adlarda "Pala +3" (`UiText.item_short_name`). **Basma ekranı** `UpgradeDialog`
  (`scripts/ui/widgets/upgrade_dialog.gd`, CanvasLayer 15, Esc/Kapat; canlandırma sürerken kapanmaz): koyu bölmede eşya
  ve parşömen yuvası, parşömen tıklanarak konur; altta artı öncesi/sonrası etki, başarı olasılığı ve "güvenli basma" /
  "başarısızlıkta eşya yanar!". "Geliştir"de sonuç hemen hesaplanır, sonra tahta-demir kapaklar üstten ve alttan kapanır
  (0,32 sn, sarsıntı), ortadaki ince çizgi 1,25 sn kehribar titrer, sonra kızıl yanar (yandı: sarsıntı, kül, "YANDI",
  kömürleşmiş yuva, `defeat` sesi) ya da parıltılı beyaz parlar (kıvılcımlar, `fanfare`), kapaklar açılır. Canlandırma
  sürerken Kahraman sekmesi yenilenmez (`UpgradeDialog.is_busy`; sonuç arkadan görünmesin). Nasıl Oynanır'da
  "KAHRAMAN VE TEÇHİZAT" sonunda sayılar veriden. Testler `test_hero_items.gd` sonu (7 test). Pencerede ekran
  görüntüleriyle denetlendi.
- **Sonuç çizgisi (Görkem'in tarifi ve örnek ekran görüntüsü, 2026-12-15):** çizgi ince (2 px, hâlesi dar ve hafif:
  beyaz hâle doyup çizgiyi yutuyordu); yanınca üzerinde parlak bir parıltı (yatay elips, toplamalı) çizgi boyunca sağa
  sola kayar (`UpgradeDialog._sweep_glint`, `GLINT_PASS` 0,42 sn, sonuç 1,8 sn sürer); kızılda kırmızımsı, beyazda
  beyaz. Kapakların birleşme kenarı koyu demir, perçinli şerit dış kenarda (açık renkli perçinler çizgiyi bastırıyordu).
  Örnek görselin kendisi kullanılmadı; yalnızca çizgi ve parıltının davranışı.
- **Dereceli parşömenler (Görkem'in isteği ve sayıları, 2026-12-15):** parşömenlerin de nadirliği var (eşya
  dereceleriyle aynı ad ve renk: Genel, Sıradan, Nadir, Seçkin). `hero.json › items.upgrade.success` artık derece
  başına tablo (+4→+9: Genel 70/55/40/30/20/12, Sıradan 76/62/47/36/26/16, Nadir 84/70/56/44/33/22, Seçkin
  92/82/70/58/46/34; +1..+3 hepsinde güvenli), `scroll_tier_by_distance` bulunan parşömenin derecesi (≤3 kare
  70/22/7/1, ≤5 50/30/15/5, ötesi 35/35/20/10). Oyuncuda `hero_scrolls: Array[int]` (derece başına); **çantada derece
  başına bir yığın, bir eşya yeri kaplar** (`HeroItems.bag_used`, `bag_full`, `scroll_fits`: yığını varsa her zaman
  sığar, çanta doluyken yeni derece kaybolur; `add_scrolls`, `scroll_count`, `scroll_tiers_owned`). `roll_scroll(db,
  s, uzaklık)` → `{tier, kept}` (raporda `scroll`; eski raporlarda true). `upgrade(..., scroll_tier)`, komut
  `upgrade_item {index, slot, scroll_tier}`. Kayıt **v50** (eski tek sayaç Genel olur). Arayüz: Kahraman sekmesinde
  yığınlar eşyalardan sonra çantada (`ItemTile.show_scroll`: derece renginde çerçeve, "×N"; seçince ad, adet, başarı
  olasılıkları `UiText.scroll_odds_text`); basma ekranında parşömen yuvasına tıklamak en yüksek dereceyi koyar, her
  tıklama bir alt dereceye geçer, sonra boşaltır; olasılık seçilen dereceden. Çarşı'da mal `"scroll:<derece>"`
  (eski "scroll" Genel), değerler 12/25/60/150 altın. Testler `test_hero_items.gd` ve `test_bazaar.gd` sonu.
- **Artılı eşyalarda parıltı (Görkem'in isteği, 2026-12-15):** `ItemTile` kutunun üstünde
  `assets/shaders/plus_glow.gdshader` (renkli katman; açık parşömen zemininde toplamalı ışık görünmüyordu): +1..+3 hafif
  süzülen ışık, +4..+6 altın ışık ve kenar, +7..+8 turuncu nabız gibi atan kenar ve pırıltılar, +9 mor güçlü kenar ve
  bol pırıltı (`ItemTile.GLOW_LEVELS`). Çantada, teçhizatta, basma ekranında ve Çarşı'da görünür. Pencerede kare kare
  denetlendi.

### El ile birleştirme ve kahramanın taşıması (Görkem, 2026-12-15)

- **Birleştirme otomatik değil:** Kahraman › çantadaki eşya › "Birleştir (n / 3)": + basma ekranının (UpgradeDialog)
  birleştirme kipi açılır ("EŞYA BİRLEŞTİRME"; solda eşya ×3, sağda sonuç; yanma olasılığı ve "yanarsa 3 eşya da yok
  olur!"). Yalnızca **çantadaki düz** eşyalar sayılır (`HeroItems.bag_count`; takılı ve artılı olanlar sayılmaz).
  Yanma `hero.json › items.merge_burn` [0,1, 0,2, 0,35] (Genel→Sıradan, Sıradan→Nadir, Nadir→Seçkin); Görkem'in
  seçimi "yanarsa üçü gider". Çekirdek `HeroItems.combine_target / combine_burn / combine` (eşya üreteci
  `hero_item_rng`), komut `combine_items {item_id}`, `GameState.request_combine_items`. `roll` artık birleştirmez ve
  dolu çantaya eşya almaz; kayıt okuma ve Çarşı da birleştirmez. Testler `test_hero_items.gd ›
  test_combine_three_items_by_hand`, `test_combine_burns_all_three_and_is_not_automatic`.
- **Kahramanın yağma kapasitesi:** `hero.json › carry` 50 + `carry_per_level` × seviye (50; Görkem 2026-12-21: "kahraman
  seviye atladıkça taşıma kapasitesi de artsın", 15 fark edilmiyordu: 10. seviyede 200 → 550) + binek eşyası
  (`carry` etkisi: +60 / +120 / +200 / +300, + basmayla büyür). `Hero.carry(db, s)`; kahramanlı seferde ganimet
  kapasitesine eklenir (Expeditions, Raids, Pvp, Battles, JointAttacks; saldıran sözlüğünde `hero_carry`). Kahraman
  kartında "Taşıma N". Test `test_hero_carry_grows_with_level_and_mount`.

### Sürükle-bırak ve pahalanan diriltme (Görkem, 2026-12-15)

- **Sürükle-bırak:** `ItemTile` `drag_source` / `drop_check` / `drop_action` alır (Godot `_get_drag_data`,
  `_can_drop_data`, `_drop_data`). Kahraman sayfası: çantadaki eşya uygun yuvaya sürüklenince takılır, yuvadaki eşya
  çantaya sürüklenince çıkar; çantadaki parşömen yığını bir eşyanın (çantada ya da takılı) üstüne bırakılınca + basma
  ekranı o eşya ve o dereceyle açılır (`UpgradeDialog.open(index, slot, scroll_tier)`). + basma ekranında bölmenin
  altında parşömen yığınları (derece başına kutu): tıkla ya da yuvaya sürükle; yuvadaki parşömen yığınlara geri
  sürüklenince çıkar. Yuva `click_on_release` (tıklama bırakınca: basınca derece değişip sürükleme bozulmasın).
- **Diriltme her ölümde pahalanır:** `hero.json › revive` `death_step` 0,5, `max_factor` 4, `gold_per_level` 10.
  Çarpan `Hero.revive_factor` = min(1 + 0,5 × (ölüm − 1), 4); bedel, süre ve altın (`Hero.revive_gold` = 10 × seviye ×
  çarpan, hazineden; yoksa `Gold.FAIL_GOLD`) çarpılır. Kaynak bedeli köyün kapasitesine kırpılır. Ölüm sayısı
  `hero_deaths` (`Hero.die` artırır; ölüyken yeniden ölmek sayılmaz), kayıt v52 (eskilerde ölüyse 1). Kahraman
  kartında altın çipi ve "N. ölüm: ×K pahalı". Test `test_hero.gd › test_revive_gets_dearer_with_each_death`.

### Artısı farklı eşyalar birleşir; +4 ve üstü parlar, kahraman çiziminde de (Görkem, 2026-12-15)

- **Birleştirme:** artısı ne olursa olsun aynı eşyalar birleşir (her yuva ve nadirlikte tek eşya olduğu için "aynı
  nadirlik" = aynı eşya), sonuç en yüksek artıyı taşır. `HeroItems.bag_count` artıyı saymaz; `combine_picks` harcanan
  kopyaları seçer: en yüksek artılı kopya ve en düşük artılı ikisi (en çok artı korunur, en az artı harcanır);
  `combine_result` sonucu artısıyla verir ("pala+5"). Birleştirme ekranında "en yüksek artı (+N) kalır". Test
  `test_hero_items.gd › test_plus_items_merge_and_keep_highest_plus`.
- **Parıltı:** kutularda yalnızca +4 ve üstü (`ItemTile.GLOW_LEVELS`'ten +1..+3 satırı kalktı; `glow_level`).
  Kahraman çiziminde (`HeroFigure`) her eşya katmanının üstünde aynı dokuyla `assets/shaders/item_aura.gdshader`:
  eşyanın çevresinde dışa doğru sönen, nabız gibi atan hale (üç halkada 12 yönlük ortalama doluluk; `AURA_RADIUS` 20
  doku pikseli), eşyanın dolu yerlerinde aşağıdan yukarı süzülen ışık ve pırıltılar; renk ve güç kutularla aynı
  tablodan (+4..+6 altın, +7..+8 turuncu, +9 mor), hale gücü en az 0,75. Zırhın boşluklarındaki gövde (kuşak) haleden
  hafif renk alır. Pencerede kare kare denetlendi.
- **Kahramanın gittiği macera kaybolmaz (Görkem, 2026-12-16 gece: "kahraman maceraya giderken macera bitiyor"):**
  `Adventures.tick` süresi dolan macerayı kahraman yoldayken de siliyordu; kahraman varınca bulamayıp geri dönüyordu.
  Artık hedeflenen macera (`_targeted`) süresi dolsa da bekler (sıradaki olay anından da çıkar, sonsuz döngü olmasın).
  Test `test_adventures.gd › test_adventure_waits_for_hero_on_the_way`.

### 4.65 Çanta, ayakkabı ve canlandırma parşömeni (Görkem'in isteği ve sayıları, 2026-12-16; uygulandı)
- **İstek:** "Kahraman envanterini arttıralım. Çanta ekle taşıma kapasitesini arttırsın, ayakkabı ekle hızını arttırsın,
  canlandırma parşömeni ekle kahramanı öldüğünde canlandırsın." Görkem'in seçimleri: çanta ordunun taşımasını, ayakkabı
  kahramanlı ordunun hızını artırır; parşömen elle, anında; kaynakları macera + Çarşı + Medrese; sayılar onaylandı.
- **Yuvalar** (`hero.json › items.slots`): `bag` (Çanta) ve `boots` (Ayakkabı), ağırlık 1 (silah 3 / 9 → bulunanların
  %33'ü silah). Eşyalar: Bez torba / Deri çanta / Sırma heybe / Ganimet heybesi (`army_carry_pct` 0,05/0,1/0,2/0,3),
  Çarık / Mest / Çizme / Akıncı çizmesi (`army_speed_pct` 0,05/0,1/0,15/0,25); + basma ve birleştirme diğerleri gibi.
- **Etkiler:** `Combat.carry_factor(db, s, with_hero)` kahraman ordudaysa (ve yaşıyorsa) çantayı ekler (yağma, PvP, turlu
  savaş, ortak saldırı ve raporun `carry_factor`'ü `move.hero` / `group.hero` ile); `Expeditions.hero_march_bonus` ayakkabıyı
  `travel_time(with_hero)` ve ortak saldırının `_travel`'ına ekler (Yol bilgisi, hükümdar ve medeniyetle toplanır).
- **Canlandırma parşömeni** (`hero.json › items.revive`): `PlayerState.hero_revives` sayaç, çantada tek yığın
  (`HeroItems.bag_used`). `Hero.scroll_revive` (komut `scroll_revive_hero`): ölüyken, bedelli diriltme sürmüyorken; bedelsiz,
  anında, tam can, bağlam köyünde; ölüm sayısı ölümde artmıştı (sonraki bedelli diriltme yine pahalanır). Kaynaklar:
  maceradan sağ dönüşte %3 (`HeroItems.roll_revive`, eşya ve + basma parşömeninden sonra, kese çekildikten sonra; rapor
  `revive: {kept}`); Çarşı malı `"revive"` (`Bazaar.GOOD_REVIVE`, ilana koyarken `REVIVE_INDEX` −2, değer 80 altın, tüccar
  malının %10'u: aynı zarla önce revive_share, sonra scroll_share); Medrese 5'te yazım (`Workshop` üçüncü iş türü
  `WorkshopJob.KIND_SCRIBE`, `VillageState.scribe_job`, komut `scribe_revive`; her kaynaktan 1.500 + 25 altın, 8 oyun saati
  × (1 − 0,04 × Medrese seviyesi) ÷ hız; iptal ve "Çantaya al" diğer işler gibi).
- **Kayıt v57:** kahramanda `revives`, köy atölyesinde `scribe`.
- **Arayüz:** Kahraman sayfasında teçhizat iki sıra (4 sütun), kart: "Parşömenle dirilt: anında, bedelsiz (çantada N)";
  çantada parşömen yığını (yemeklerden sonra; ayrıntısı), teçhizat satırında ordunun taşıması/hızı; Çarşı'da al-sat
  (parşömen süzgecinde); Medrese panelinde "YAZIM" bölümü. Simgeler (`item_bag`, `item_boots`, eşya başına
  `item_<kimlik>`, `item_revive_scroll`) simge oturumunda çiziliyor; yoksa yuva simgesine / parşömen simgesine düşer.
- **Testler:** `tests/test_hero_gear.gd`. 792 test.

### 2026-12-18 küçük istekler (Görkem)
- **Bozdurma altınla:** `HeroItems.sell` derecenin `sell` × Çarşı'nın `plus_factor`^artı (1,35; +5 ≈ ×4,5) kadar
  altını hazineye koyar (`hero.json › tiers.sell`
  2/5/15/45: Çarşı değerinin dörtte biri, Tabakhane'nin altın bedelinin altında; öneri, Görkem değiştirebilir).
- **Saldırı/savunma canlanır:** `HeroCard` değer değişince etiketi büyütüp oturtur; artış yeşil, düşüş kırmızı
  (üst çubuktaki üretim artışı gibi). Oyun yüklenince karşılaştırma sıfırlanır.
- **Tabakhane** çanta ve ayakkabı da yapar (`livestock.json › crafting.slots`).
- **Raporlar:** köye gelen gözcülerin raporu (`scout: true` savunma raporu) Keşif sekmesinde, sonucu "Keşif"; listede
  kazanılan raporlar yeşil, kaybedilenler kırmızı (`_good`). Üst çubukta altına tıklamak Çarşı'yı açar.

### 4.71 Puan sıfırlama parşömeni (Görkem'in isteği, 2026-12-18; uygulandı)
- **İstek:** "kahraman statlarını sıfırlama parşömeni ekle." Görkem canlandırma parşömeninin (§4.65) kalıbını seçti.
- **Veri** `hero.json › items.reset` (ad "Sıfırlama parşömeni", `find_chance` 0,03, `scribe` Medrese 5, her kaynaktan
  1.500 + 25 altın, 8 saat); `bazaar.json › values.reset` 80, `merchants.reset_share` 0,1 (revive_share'den sonra,
  scroll_share'den önce). `HeroItemsDef._parse_special` iki parşömeni aynı biçimde okur.
- **Kurallar:** `PlayerState.hero_resets` (çantada tek yığın, `HeroItems.bag_used`; `reset_enabled`, `add_resets`,
  `reset_fits`, `roll_reset` maceradan canlandırmadan sonra, raporda `"reset": {kept}`). `Hero.scroll_reset` (komut
  `scroll_reset_hero`): dağıtılmış puan yoksa `FAIL_NOTHING_TO_RESET`; `hero_points` temizlenir, seviye ve deneyim
  aynı. Medrese yazımı aynı iş yeri (`scribe_job`, köy başına bir), hedef `Workshop.SCRIBE_RESET` (komut
  `scribe_reset`; `scribe_level/cost/time/check_scribe/start_scribe` hedef alır, varsayılan canlandırma). Çarşı malı
  `Bazaar.GOOD_RESET`, ilana koyarken çanta sırası `RESET_INDEX` (−3).
- **Kayıt v59:** kahramanda `"resets"` (eskilerde 0).
- **Arayüz:** çantada canlandırmadan sonraki yığın (`ItemTile.show_reset`: canlandırmanın simgesi, turkuaz çerçeve);
  seçince ayrıntı ve "Puanları sıfırla" düğmesi; Çarşı'da satılır/alınır, Parşömen süzgecinde; Medrese'nin YAZIM
  kutusunda iki satır. Testler `tests/test_hero_reset.gd` (6). Oyunda elle denenmedi.

### Sıradaki maceralar kahramanı bekler (Görkem, 2026-12-21: "maceralar ben gitmeden kayboluyor")
- Görkem'in seçimi: "sıraya eklediğim maceralar kahraman dönmeden kayboluyor" (saat düzeltmesinden sonra da; ×200'de
  bir macera ~7 gerçek dakika yaşar). Önceden yalnızca gidilen macera beklerdi (2026-12-16). Artık `Adventures._waits`
  (gidiliyor ya da sırada): süresi dolsa da kaybolmaz, `next_event_time` de onu saymaz; kahraman seferdeyken, ölüyken
  ya da iyileşmeyi beklerken sırada kalır. Sıradan çıkarılınca süresi dolmuşsa sonraki adımda kaybolur. Sıra en çok
  `max_active` (5); sıradakiler yeni maceraların yerini tutar. Testler `test_adventures.gd ›
  test_queued_adventure_waits_for_hero`, `test_queue_waits_for_dead_hero_and_dequeued_expires` (eski
  `test_queue_drops_expired_and_dead_hero_waits` yeni kurala çevrildi).
