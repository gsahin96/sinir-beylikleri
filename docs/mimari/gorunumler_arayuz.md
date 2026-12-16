# 3B görünümler ve arayüz

> CLAUDE.md'den taşındı (2026-12-13; bağlamı küçültmek için). Metin aynen; bölüm numaraları korunur.
> Bu konudaki kararlar burada güncellenir; CLAUDE.md'deki dizin satırı gerekirse düzeltilir.

### 4.11 3B görünümler (uygulandı)
- **`EntityView`** (`scripts/world/entity_view.gd`): tüm varlık görünümlerinin temeli. visuals.json'a göre sahneleri yerleştirir, `apply_visual` ile günceller, tıklamayla seçer, Space/Esc'yi işler. Alt sınıflar `_selection_kind, _entity_ids, _entity_position, _visual_entity, _entity_level, _entity_info, _request_upgrade, _build_static, _on_entity_clicked` uygular.
- **Sekme geçişi:** İki tür sekme var. (1) 3B görünümler (`Main._views`: `fields`, `village`, `map`): her birinin kendi `IsoCamera`'sı var (kaydırma/yakınlık konumunu hatırlar); etkin olmayan `visible = false` + `PROCESS_MODE_DISABLED` (çarpışma kutuları fizikten çıkar). (2) Arayüz sayfaları (`Main.PAGE_TABS`: `army`, `reports`, `quests`, `settings` — `settings` sekme değil, üst çubuktaki Ayarlar düğmesiyle açılır): son 3B görünüm arkada görünür kalır ama `EntityView.set_paused(true)` ile girdiye kapanır, `PageBackdrop` karartır ve boş alan tıklamalarını keser. `main.gd` `EventBus.view_requested` ile geçer (`""` = son 3B görünüme dön), `view_changed` yayınlar; geçişte seçim kaldırılır. Sayfalar Esc/× ile kapanır. Açılış görünümü `fields` (prototip gibi).
- **Araziler** (`fields_view.gd/tscn`): kimlikler alan sırası (`"0".."17"`), yerleşim `data/fields_layout.json` + `HexLayout` (sivri tepeli, prototipteki halka sırası). Ortadaki köy altıgeni köyün minyatürüdür (`village_hex_model`, §4.19) ve tıklanınca Köy'e geçer (`VillageHex` düğümünde `entity_id = "village"`). Model: `<tür>_field_model` (§4.19; eski yer tutucu `field_hex.tscn`).
- **Köy** (`village_view.gd/tscn`): zemin, yollar, binalar. Konumlar `data/village_layout.json`'dan (her binanın arsası; Sur'un arsası surun merkezi).
  **Mahalleli yerleşim ve bağlı yollar (Görkem'in isteği, 2026-12-11):** binalar sur içinde bir halka üzerinde
  (elips 18,9 × 12,3, eşit yay aralığıyla) üç mahallede: askerî kapının solunda (Ahır, Kışla, Hamam; Silahhane iç
  sokakta −9,0), geliştirme arkada (Saray, Medrese, Cami; Elçilik'in arsası 2026-12-12'den beri boş), ekonomi sağda ve kapının sağında (Değirmen,
  Kiremithane, Hızarhane, Dökümhane, Ambar, Sığınak, Pazar; Depo iç sokakta 9,0). Yollar: kapı yolu, meydanı çevreleyen
  orta halka (12,6 × 8,2), meydandan halkaya üç çapraz sokak, iç binalara doğu-batı caddesi, halkadan her binaya kısa
  sokak (önceden tüm yollar Konak'tan çıkıyordu). Kapalı köy yaşamı (`village_life`, §4.20) yolları Konak'tan çıkan
  diye varsayıyordu; yeniden açılırsa elden geçirilmeli.
- **Harita** (`map_view.gd/tscn`): (boyut)² kare (§4.34; düz kareler MultiMesh, yer kareleri düğüm), kimlik `"x,y"`, dünyada `(x × kare, 0, y × kare)`. Tüm kareler tek görsel varlık `map_tile` (visuals.json; low-poly `map_tile_model`, §4.19; eski yer tutucu `placeholders/map_tile.tscn`). Yoldaki seferler ilerleyen sancaklar (kodda çizilir, seçilemez); sancağın arkasında gittiği yöne bakıp yürüyen low-poly bölük (Görkem'in isteği, 2026-12-06; `map_view._add_army`, asker sayısı = sınırla(yuvarla(log2(birlik + 1)), 1, 9), gövde sancak renginin koyusu; zemine `terrain_heights`'e göre oturur, yürürken sallanır). `GameDb.VIEW_ENTITY_IDS` visuals.json'daki bina/arazi dışı varlıkları listeler.
- **Görsel sözleşme:** Her bina sahnesi `apply_visual(info: Dictionary)` uygular. `info`: `id, name, level, max_level, params, selected, under_construction, target_level`. Seçilebilmek için sahnede bir `CollisionObject3D` bulunur. `params` `visuals.json`'dan gelir (ör. `color`, sur için `radius_x/radius_z/segments/towers`). Seviye farklı bir sahne gerektirirse görünüm sahneyi kendisi değiştirir.
- Yer tutucular: `scenes/placeholders/building_block.tscn` (arsa + blok + etiket + inşaat hayaleti), `wall_ring.tscn` (elips sur + kuleler), `field_hex.tscn`; artık yalnızca `default` kuralı/geri dönüş. Modeller §4.19.
- `scripts/world/iso_camera.gd` (`IsoCamera`): ortografik −30°/45°, sürükleyince zemin imleçle kayar, tekerlek imlece doğru yakınlaştırır, touchpad hareketleri desteklenir, hedef zemin sınırında tutulur. Tıklama `clicked` sinyaliyle görünüme gider; fizik ışını `_physics_process` içinde atılır.
- Seçim: `EventBus.selection_changed(kind, id)`; kind `building` (id bina kimliği), `field` (id alan sırası) veya `tile` (id `"x,y"`). Input Map: `upgrade_selected` (Space), `clear_selection` (Esc). Dünya girdileri `_unhandled_input`'ta işlenir (arayüz önce yakalar).
- Görsel kontrol için Movie Maker kullanılabilir: `godot --path . --windowed --write-movie <klasör>/f.png --fixed-fps 10 --quit-after 12` (kısa süre bir pencere açar; görüntü ortadan 1920×1080 kırpıldığı için kenarlar kesik görünebilir, bu gerçek pencerede olmaz).

### 4.12 Arayüz (uygulandı)
- **Theme:** `scenes/ui/main_theme.tres` (proje ayarı `gui/theme/custom`). İlk hali bir betikle üretildi; artık kaynak bu dosyadır, doğrudan (veya editörden) düzenlenir. Prototipin açık paleti. Renkler kodda değil temadadır; tür varyasyonları: `TopBar, CardPanel, ChipPanel, ToastPanel` (PanelContainer), `TitleLabel, ValueLabel, MutedLabel, EyebrowLabel, DangerLabel, SuccessLabel, WarningLabel, AccentLabel, ToastLabel` (Label), `GhostButton, TabButton` (Button); bildirim kenar renkleri `Toast/colors/{info,success,warning,error}`. Kaynak renkleri `resources.json`'dan gelir.
- **Tahta ve parşömen görünüm (Görkem'in örneği, 2026-12-13; `art/gemini/oyun içi görsel örnek.jpeg`):** tema düz
  renkli kutulardan dokulara geçti (`tools/oyun_ici_arayuz.py` üretir, `assets/ui/`): `PanelContainer` varsayılanı
  `panel.png` (tahta çerçeve, pirinç köşeler; örnekteki sağ panelden kesildi, sağ köşeler aynalı, içindeki parşömen tek
  tona çekildi), `TopBar` `ust_cubuk.png` (süslü şerit + tahta; yatayda döşenir), `CardPanel` `kutu.png`, `ChipPanel`
  `kutu_koyu.png`, `TabButton` `sekme*.png` (seçili kırmızı, altın kenar, krem yazı), `GhostButton`/`OptionButton`
  `dugme*.png` (tahta çerçeveli parşömen), `LineEdit` `kutu.png`; yazılar koyu mürekkep. Tahta üstündeki yazılar için
  yeni varyasyonlar `BarTitleLabel`, `BarLabel`, `BarMutedLabel` (hud.tscn: oyun adı, köy adı, nüfus). Mavi ana düğme,
  bildirimler ve ipuçları değişmedi. Kurulum seçenekleri (hız, harita, oyun modu) parşömen tomarı, seçili kırmızı
  (Görkem'in örneği): `UiSkin.apply_scroll_buttons` (`scripts/ui/ui_skin.gd`, `tomar*.png`), seçim ekranının kurulum
  kartında ve anasayfa kartında. Ayrı APPDATA'yla Araziler, Ordu, Kahraman ve kurulum ekran görüntüsüyle denetlendi.
- **Köşe yuvarlatması yok, düz mavi düğme yok (Görkem, 2026-12-13 gece):** temadaki bütün `StyleBoxFlat`'lerin
  `corner_radius`'u 0; kodda kurulan stillerde `set_corner_radius_all` kalktı (medeniyet seçimindeki kart, sancak ve
  başlık, anasayfa kartının satırları, eşya kutusu, kaynak çubuğu); `tools/oyun_ici_arayuz.py` sekme, kutu ve tahta
  çerçeveli düğmeyi köşeli çizer (tomarın ruloları yuvarlak kalır). Varsayılan `Button` artık `GhostButton`'la aynı
  parşömen düğme (`x_ghost*`, koyu mürekkep yazı): ONAYLA, BAŞLA ve öteki mavi düğmeler; kapalı düğme yazısı soluk
  mürekkep (`GhostButton`'da da; önceki açık gri parşömende okunmuyordu). Eski mavi `btn_*` stilleri dosyada duruyor,
  kullanılmıyor. Kaydırıcı tutamakları Godot'nun varsayılanı (yuvarlak) kaldı. Anasayfa düğmeleri tahta (değişmedi).
- **`AccentButton` (Görkem, 2026-12-13 gece: "Ödülü al düğmeleri sönük"):** aynı tahta çerçevede kırmızı yüz, içte
  altın çizgi, krem yazı (`dugme_vurgu*.png`, `tools/oyun_ici_arayuz.py`). Görevler sayfasının ve rehber kartının
  "Ödülü al" düğmelerinde; öne çıkması gereken başka eylemler için de kullanılabilir.
- **HUD:** `scenes/ui/hud.tscn`: `PageBackdrop` (`page_backdrop.gd`), `TopBar` (`top_bar.gd`), `RaidBanner` (`raid_banner.gd`), sekmeler (`tab_strip.gd`, 1–6, rozetler), `SelectionPanel` (`selection_panel.gd`), sayfalar `ArmyPage`, `ReportsPage`, `QuestsPage`, `SettingsPage`, `SidePanel` (`side_panel.gd`: inşaat, eğitim, yoldaki seferler, köydeki ordu, üretim), `Toasts` (`toast_area.gd`). Bileşenler `scripts/ui/widgets/`: `ResourceDisplay`, `CostChips`, `QueueCard`, `TrainingRow`, `UnitCard`, `SendTroops`, `TradeBox`, `ResearchRow`; `QueueCard` hem inşaat hem araştırma için. Tema varyasyonları ayrıca `DangerBanner`, `BannerLabel`.
- **Sık yenilenen sayfalardaki düğmeler basınca tetiklenir** (`ACTION_MODE_BUTTON_PRESS`): Kahraman sayfasının
  Tak/Çıkar/Bozdur düğmeleri ve kartın puan "+" / Dirilt düğmeleri (sayfa kaynaklar her değiştiğinde yenilenir; basma
  ile bırakma arasında yenilenince tıklama kayboluyordu); düğmeler yalnızca durum değişince gizlenip gösterilir.
- **Üretim dökümü (Görkem'in isteği, 2026-12-11):** üst çubuktaki kaynak kutusunun ipucu (`ResourceDisplay._make_custom_tooltip`,
  `UiText.production_tooltip`): araziler (sayı ve tür), ilhaklı vahalar, üretim binası, araştırma ağacı, Cami/Templum/Hof,
  hükümdar, kahraman (yüzdesiyle) ve haraç ayrı satırlarda, toplam; tüketilen kaynakta (tahıl) tüketim ve net. Veri
  `Economy.production_breakdown` (saf; `SOURCE_*` türleri, toplamı `production_per_hour`'la aynı; test eder).
- Sağ panel (`side_panel.gd`) ve seçim paneli içeriği `ScrollContainer`'da: panel ekranın altına kadar uzar, fazlası kaydırılır (`_fit_height`; sağ panel rehber kartı açılıp kapanınca da yeniden hesaplar).
- **Köy geçişi performansı (2026-12-06):** `EntityView` `state_loaded`'ı `_on_state_loaded` ile dinler (varsayılan tümüyle yeniden kurar); `MapView` aynı dünyada (tohum + kip imzası) haritayı yeniden kurmaz, yalnızca `_refresh_all` (225 karenin sıfırdan kurulması ~5 sn sürüyordu; köy geçişi ~0,3 sn).
- Boş alanları kaplayan tüm kaplar `mouse_filter = IGNORE`; yalnızca paneller tıklamayı yakalar, böylece dünya tıklamaları `_unhandled_input`'a ulaşır.
- HUD düğmeleri `focus_mode = NONE` (tıklanan düğme odak alıp Space'i yutmasın).
- Arayüz seçim değişikliğini `EventBus.selection_requested(kind, id)` ile ister; görünüm seçer ve `selection_changed` yayınlar.
- Türkçe büyük harf için `UiText.upper_tr` (`to_upper` "Keşif"i "KEŞIF" yapar).
- Türkçe metin yardımcıları `UiText`'te: sayı (`1.200`), süre, saat, `rate` (sıfırda işaretsiz), bina etkileri, engel nedenleri, sayı ekleri (`locative_suffix`: 3'te, `dative_suffix`: 2'ye), kelimeye bulunma eki (`with_locative`: Kışlada; isim tamlamalarında "n" kaynaştırmasını bilmez).
- `set_pressed_no_signal` düğme grubunu güncellemez; sekmeler `tab_strip.gd`'de tek tek ayarlanır.
- Sekme rozetleri: Raporlar okunmamış, Görevler alınabilir ödül (zincirde görünür olanlar), Ordu kahramanın dağıtılmamış puanı (`Hero.free_points`); sinyallerle ve en geç saniyede bir (`BADGE_INTERVAL_MS`) yenilenir.
- Seçim panelinin ana düğmesi (`İnşa et / Sıraya ekle / Gönder …`) `ACTION_MODE_BUTTON_PRESS`: basınca tetiklenir (panel sık yenilenip kayınca bırakınca tetiklenen tıklama kayboluyordu).
- **Tuzak:** `LineEdit.max_length`'i her yenilemede atama: metni yeniden yazar, imleci sıfırlar ve yazılanı bozar (kahraman adı yazılamıyordu); yalnızca değişince ata.
- Headless test ipucu: fare olayı denerken `get_viewport().push_input(event, true)` kullan (headless pencerenin ölçeği yanlış; `Input.parse_input_event` olayı iletmez).

### Araziler türüne göre gruplu (Görkem'in isteği, 2026-12-15; §4.11'e ek)
- "Bütün odun arazileri yan yana, arkası ormanlık; demir madenleri yan yana, arkası dağ; tarlalar yan yana, düz ova."
  Yalnızca görünüş: `fields_layout.json › group_angles` (tür → dilim merkezinin açısı; 45 ekranın altı, 135 solu, 225
  üstü, 315 sağı): tarlalar önde, ormanlık solda, demir arkada, kil sağda. `FieldsView._group_fields` yuvaları açıya
  göre sıralar, her tür ardışık bir dilim alır, başlangıç hedef açılara en yakın seçilir; alan sırası → yuva
  (`_slot_of`). Alanın türü, seviyesi ve kayıttaki sırası değişmez (kayıt ve kurallar dokunulmadı).
- Dilimlerin arkası (`Scenery._sector_kind / _sector_place`, `visuals.json › fields_scenery.sector_kinds / sector_rules`):
  forest sık orman; mountain yakında iri kayalar, uzak katmanda karlı tepeli dağlar; plain ağaçsız ova; clay kızıl
  toprak lekeleri ve kayalar. Dilim payı `sector_margin` 14°.

### Beylik sekmesi (Görkem'in isteği, 2026-12-15)

- 9. sekme **Beylik** (kısayol 9, simge `tab_realm.svg`; `scripts/ui/realm_page.gd`, `hud.tscn › RealmPage`,
  `main.gd › PAGE_TABS`): beyliğin genel durumu. Solda köyler (nüfus), ilhak edilen vahalar ve damarlar (hak sayısı,
  bağlı köy, etkisi), tabi beylikler (seviye, köy, saatlik haraç ve toplamı); sağda hazine ve kahraman (altın ve
  geliri, seviye, ölüm sayısı ve sonraki diriltme çarpanı, eşyalar), Medrese araştırmaları (seviye ve etkileri),
  Silahhane donanımı, hükümdarlar. Yalnızca okur; açıkken saniyede bir yenilenir.

### Defter görünümü ve parşömen harita (Görkem, 2026-12-16: "askerlere defterden, haritaya parşömenden bakıyoruz gibi; bi dene")

- Örnek `art/gemini/kitap_tasarim_fikri.jpeg` (masada açık defter, yer imi sekmeler). Deneme: sayfa (PAGE_TABS) açıkken
  `PageBackdrop` arkada ahşap masa (`assets/ui/masa.jpg`) gösterir ve HUD'daki sayfalara (PAGE_ID'si PAGE_TABS'ta olan
  PanelContainer'lar) açık defter kutusu verir (`UiSkin.book_style`: `assets/ui/defter.png`, dokuz parça, deri
  kapak, pirinç köşeler, sayfa kenarları, ortada sırt gölgesi; içerik payları `BOOK_CONTENT_MARGIN`). Dokular
  `tools/defter_dokusu.py` (numpy + PIL) çizer; Gemini'den temiz defter ve masa gelirse değiştirilir
  (`GEMINI_PROMPTLARI.md` §21).
- Harita parşömen gibi: SkyFx'in tam ekran gölgelendiricisi harita kamerasında (`_on_map`) sepya ton, iki ölçekte kâğıt
  dokusu ve gürültülü yanık kenar uygular (`parchment`). Etiketler ve bayraklar etkilenmez. Gök efektleri kapalıysa
  parşömen de yok.
- Ayarlar › Görüntü: "Sayfalar defter gibi", "Harita parşömen gibi" (user://settings.cfg [display] book,
  map_parchment; açık varsayılan; `UiSkin.display_option`, değişince `EventBus.display_changed`).
- **Yer imi sekmeler** (Görkem, aynı gün: "evet, yer imi yap"): `scripts/ui/bookmark_strip.gd` (`BookmarkStrip`,
  `PageBackdrop` kurar). Sayfa açıkken ve defter görünümü açıksa sekmeler açık sayfanın sağ kenarına yapışan dikey
  yer imleridir (TabButton dokusu, 190 × 50; açık sayfanınki kırmızı ve 14 px dışarı taşar); yazı, simge ve rozetler
  TabStrip'in düğmelerinden. Üstteki sekme şeridi o sırada saydam ve tıklanmaz (yeri korunur, sayfa kaymaz;
  kısayollar çalışır). 3B görünümlerde üst şerit eskisi gibi.
- Henüz yok: masada pusula/mühür gibi süsler (Gemini çizimiyle gelebilir).

### Divan masası: Raporlar (Görkem'in isteği, 2026-12-16; örnek `art/gemini/kitap_tasarim_fikri_raporlar.jpeg`)

- Fikir: bey raporları sarayında (divan) okur. Ayarlar › Görüntü "Raporlar divan masasında" (`UiSkin.DIVAN_KEY`, açık
  varsayılan). Açıkken Raporlar sayfası defter almaz (`ReportsPage.own_backdrop` → `PageBackdrop` saydam kutu verir;
  arkada masa), başlık açık renkte; rapor türleri (Tümü, Keşif, Kahraman, Saldırı, Savunma, Takım) **tahta bölmeler**
  (196 × 154; doku rapor sayısına göre boş / birkaç (1–5) / dolu (6+), yazı alttaki levhada: ad, sayı, yeni sayısı),
  raporlar masada **tomarlar** (okunmamış: kırmızı mum mühürlü kurdele; okunmuş: mühürsüz; kurdele solda, yazı
  sağında; seçili olan sıcak ışıkla), okunan rapor **açılmış tomar** (iki yanda merdane; ayrıntı içinde). Bir rapora
  tıklayınca tomar ortadan iki yana açılır (0,35 sn, `_unroll`) ve kitap sesi çalar. Kapalıyken eski görünüm.
- Dokular `tools/divan_dokulari.py` (PIL) çizer: `assets/ui/bolme_{bos,az,cok}.png`, `tomar_muhurlu.png`,
  `tomar_okunmus.png`, `tomar_sayfa.png` (dokuz parça, payları `UiSkin.SHEET_TEXTURE_MARGIN`). Yardımcılar
  `UiSkin.texture_box`, `apply_texture_button` (üstüne gelince ve basılıyken sıcak ton).
- Sıradaki: Gemini'den divan odası ve nesneler (`GEMINI_PROMPTLARI.md` §22) gelince oda arka planı ve gerçek çizimler;
  sonra öteki sayfalar odaya (Görevler fermanlar, Beylik tahrir defteri, İstatistikler defterdar defteri, Çarşı tezgâh).
