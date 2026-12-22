# Çok oyunculu sunucu

> CLAUDE.md'den taşındı (2026-12-13; bağlamı küçültmek için). Metin aynen; bölüm numaraları korunur.
> Bu konudaki kararlar burada güncellenir; CLAUDE.md'deki dizin satırı gerekirse düzeltilir.

### 4.28 Çok oyunculu (oyun planı adım 7; tasarım `docs/TASARIM_COK_OYUNCULU.md`)
- **Adım 1 durum ayrımı (uygulandı, 2026-12-05):** oyuncuya ait durum `PlayerState`'te (`scripts/core/player_state.gd`): köyler ve bağlam köyü, etkin köy, donanım/araştırma, kahraman (`hero_*`), maceralar, **kendi seferleri** (`moves`), raporlar, işaretler, eşkıya baskını zamanlayıcısı (`raid_*`), alınmış görevler, unvan, savaş puanları, rehber (`guide_hidden`, `help_seen`); ayrıca `id`, `name`. `GameStateData.players` + **bağlam oyuncu** `player`; bu alanlar (ve `villages`/`village`) bağlam oyuncusuna yönlenen vekillerdir → çekirdek ve arayüz kodu değişmedi (çoklu köydeki bağlam köyü yöntemi, §4.22). Dünyaya ait olanlar `GameStateData`'da doğrudan: harita tohumu, hız, `last`, yerler, bölgeler, tur, rakip orduları, `rival_attacks_enabled`, `next_id`.
- Bağlamı yalnızca `Simulation`, komut katmanı ve bir olayı belirli oyuncuda çözen çekirdek yardımcılar değiştirip geri koyar (`s.use_player(p)` öncekini döndürür; oyuncunun bağlam köyü kendi üzerinde saklanır). Yardımcılar: `GameStateData.add_player(db, s, x, y, now)` (yeni oyuncu varsayılanları, kimlik en büyük + 1), `player_by_id`, `all_villages`, `owner_of(v)`, `any_village_by_id`, `any_village_at` (kare doluluğu, bölge sahibi), `next_village_id` (**köy kimlikleri dünyada tekil**). `village_at` yalnızca bağlam oyuncusunun köyleri.
- `Simulation.advance`: köy olayları tüm oyuncuların tüm köylerinde (o oyuncu + köy bağlamında), oyuncu olayları (sefer varışı, baskın, araştırma, diriliş, macera) oyuncu bağlamında (köy: başkent), dünya olayları (rakip seviye/saldırı, tabiiyet, tur) dünyada; terfi her oyuncu için; olaylarda `player`. Biriktirme her oyuncunun her köyünde; kahraman iyileşmesi oyuncu başına. Çağıranın bağlam oyuncusu ve her oyuncunun bağlam köyü geri konur.
- Dünya kuralları tüm oyuncularla: `Villages.is_free_tile` (`any_village_at`), `Rivals.target_village` (tüm köylerin en yakını) ve `_arrive` hedef köyün oyuncusuna geçer (sonuçta `player`), `Rivals.vassal_tick` isyanı beyliğin sahibinin bağlamında çözer (`Rivals.owner_player`), `World.owner_id` köyü tüm oyuncularda arar, `Victory.holder` her oyuncunun köyü, `is_player_held` bağlam oyuncusu, `standings` her oyuncu için satır (`player_id`), `player_rank(rows, key, player_id)`, `is_own_row`, `player_won`.
- Kayıt **v20**: oyuncuya ait alanlar `players` listesinde (`SaveCodec.PLAYER_KEYS`); v19'dan göçte tek oyuncu (kimlik 1). Okuma: oyuncular önce (`_decode_player`: köy kimlikleri ve kareleri oyuncular arasında tekil), sonra yerler (`_decode_sites`), rakip orduları (`_decode_rival_attacks`), kimlik sayacı (`_fix_next_id`), bölgeler, her oyuncunun unvanı.
- Testler: `tests/test_players.gd` (iki oyunculu dünya); eski sürüm göç testleri `TestCase.flatten_players(d)` (sürüm < 20; `flatten_villages` de çağırır); güncel kayıtta oyuncu alanları `d["players"][0]`.
- **Adım 2 komut katmanı (uygulandı, 2026-12-05):** `scripts/core/commands.gd` (`Commands`, saf): `execute(db, s, player_id, command, args, now, allow_admin)` → `{"ok", "code", …komuta özel alanlar}`. Komutlar ve argüman türleri `Commands.SPECS` (26 komut: upgrade_field/building, cancel_construction, train, research, cancel_research, send, annex, release_vassal, trade, claim_quest, rename_village, hero_point, revive_hero, set_hero_defends, rename_hero, appoint/dismiss_governor, remove_plan_item, set_raids_enabled, switch_village, mark_reports_read, set_guide_hidden, mark_help_seen; yönetici `ADMIN`: set_speed, set_rival_attacks_enabled, fill_resources). Argümanlar doğrulanır (JSON'dan gelen tam değerli ondalıklar tam sayı sayılır); isteğe bağlı `village` (oyuncunun kendi köyü) komutu o köyde çalıştırır; oyuncu ve köy bağlamı sonra geri konur (`switch_village` hariç: kalıcı). Durum çağrıdan önce ilerletilmiş olmalı. İnşaat komutu başlayamazsa ve vali atandıysa sıraya ekler (`queued`, `item`, `target_level`; olmazsa `code`, `plan_code`, `slot`). `release_vassal` yalnızca beyliğin bağlı olduğu oyuncu.
- `GameState.request_*` artık `_command(name, args)` → `advance(now)` + `Commands.execute(..., data.player.id, ..., true)`; sinyaller ve Türkçe bildirimler `GameState`'te kaldı (`_construction_result`). `request_new_game` yerel oyuna özgü (komut değil). `tests/test_commands.gd`.
- **Adım 3 sunucu çekirdeği (uygulandı, 2026-12-05):** kullanım `docs/SUNUCU.md`. Sunucu `scenes/server.tscn` (`godot --headless --path . res://scenes/server.tscn -- --port 7777 --speed 2 --invite N --data <klasör>`), `scripts/server/`: `ServerMain` (TCPServer + WebSocketPeer, 0,25 sn'de bir tick, 10 sn'de bir `world.json`, saatlik yedek son 48, `accounts.json`), `ServerCore` (ağdan bağımsız, test edilebilir: `handle_message`, `tick`, `on_disconnect`; protokol `PROTOCOL` 1: hello → welcome + view, cmd → result + view, error + kapanış; ilk kayıt dünyayı kurar (`create_new`, hız `--speed`), sonrakiler `spawn_tile`; olayın `player`ı veya dünya olayı herkesi "kirletir"; en geç `VIEW_INTERVAL_SEC` 5 sn'de bir görüntü; aynı oyuncunun eski bağlantısı kapanır; ağdan yönetici komutu yok), `ServerAccounts` (davet kodları, ad 2–20, şifre ≥ 4, tuzlu SHA-256), `ViewBuilder` (oyuncuya özel görüntü: kendisi ilk ve tam; diğer oyuncular yalnızca ad + köylerin kimlik/ad/konum/başkent/seviyeleri), `ServerStorage` (güvenli JSON yazma, dünya okuma/yazma, yedek). Giriş kontrolü: protokol, kayıt sürümü ve **veri parmak izi** (`GameDb.fingerprint`, `load_from_dir`'de veri dosyalarının md5'i).
- İstemci: `scripts/net/net_client.gd` (`NetClient`, WebSocket, 16 MB tampon). `GameState.online`: `connect_online(url, ad, şifre, davet)`, `leave_online()` (yerel kayda döner); görüntü `SaveCodec.decode` ile durum olur (ilkinde `state_loaded`, sonrakilerde yalnızca değişen bölümlerin sinyalleri: köyler kaynaklar hariç, seferler, raporlar, kahraman, araştırma, görevler, baskın, unvan, rehber, harita imzası (tür/seviye/ilhak/tabi/sahip/ad), rakip orduları, diğer oyuncular, hız, tur sonu). Komutlar yerelde de uygulanır (anında tepki, yönetici yok) ve etkin köyle sunucuya gider; sunucu reddederse uyarı. Yerel tahmin sürer (`Simulation`), başka oyuncuların olayları gösterilmez (`_handle_event` olayın `player`ına bakar). `GameClock.offset` (sunucu − yerel saat), `SaveSystem` çevrimiçide yazmaz, `request_new_game` çevrimiçide kapalı. EventBus `net_status(state, detail)`. Açılış ekranında "Çevrimiçi oyna" formu (adres ve ad `user://client.cfg`'de; şifre saklanmaz), bağlantı koparsa ekran açılır, "Tek oyunculuya dön"; hata metinleri `UiText.net_error`. `balance.game_speed.options` artık ×2'yi içerir.
- Araçlar: `tools/net_smoke.gd` (çalışan sunucuya iki istemciyle uçtan uca ağ denemesi). Testler `tests/test_server.gd`.
- **Adım 4 oyuncular arası kurallar** — alt adımlar (Onur onayladı, 2026-12-05): 4a büyük harita + doğma halkası ✅ → 4b haritada diğer oyuncular ✅ → 4c oyuncu keşfi/yağması + başlangıç koruması ✅ → 4d sadakat + başkent dışı fetih ✅ → 4e uçtan uca deneme + belgeler ✅. **Adım 4 tamamlandı.** **Kararlar (Onur):** 25×25'te 28 oba, 16 vaha (aynı yoğunluk); fethedilen oyuncu köyünde inşaat/eğitim kuyrukları ve vali sırası iadesiz silinir, o köyden çıkmış seferler ve oradaki kahraman kaybedenin başkentine döner; başlangıç koruması yağma/fetih gönderince biter, keşif bozmaz ve korumalıya keşif gönderilebilir.
- **4a büyük harita (uygulandı):** dünya kipi `GameStateData.mode` (`MODE_SINGLE` / `MODE_MULTIPLAYER`, `is_multiplayer()`; kayıt **v21**, v20'den göçte tek oyunculu). Veri `world.json › multiplayer` (`radius` 12, `spawn_ring_radius` 9, `spawn_order` [0,3,1,4,2,5] = en fazla 6 oyuncu, `camps` 28, `oases` 16) ve `victory.json › multiplayer_region_vp` (bölge merkezinin (0,0)'a uzaklığı ≤ 4 → günde 3, ≤ 8 → 2, ötesi 1; `VictoryDef.mp_region_vp`). `World.radius/radius_for`, `in_bounds(db, s, x, y)` (artık durum alır), `spawn_slots` (halkada eşit açılı, ideale en yakın çayır karesi; tohumdan, kayıtta yok), `site_centers` (tek oyunculuda (0,0), çok oyunculuda doğma yerleri), `nearest_distance`, `spawn_tile` (spawn_order sırasıyla ilk boş yer; bir başkentin en yakın yeri dolu sayılır; karesi doluysa yanındaki boş kare; yer yoksa `World.NO_TILE`). Obalar/vahalar (`generate_sites(..., mode)`) ve beylikler (`Rivals.generate(db, s, …)`) en az uzaklık ve seviyeyi en yakın doğma yerinden alır; tek oyunculu harita prototiple birebir kaldı. `GameStateData.create_new(db, now, seed, mode)`: çok oyunculuda ilk oyuncu ilk doğma yerinde. Sunucu ilk kayıtta çok oyunculu dünya kurar; dolu dünyada kayıt `ServerCore.FAIL_WORLD_FULL` (`UiText.net_error`). Adım 3'te kurulmuş sunucu dünyaları tek oyunculu kipte (15×15) kalır; yeni deneme için sunucunun `world.json`'ı silinmeli. Kare doluluğu tüm oyuncuların maceralarını sayar (`Adventures.any_at`). Harita görünümü yarıçapı dünyadan alır, kip değişince zemini yeniden kurar, durum yüklenince kamerayı etkin köye ortalar. `tests/test_mp_world.gd`.
- **4b haritada diğer oyuncular (uygulandı):** başka oyuncunun köyü harita karesinde `site_kind "player"` (köy modeli, bayrak o oyuncunun renginde; etiket "Köy / Oyuncu"). Renkler görsel: `visuals.json › map_tile.params.player_colors` (oyuncu kimliğine göre sırayla; kendi köylerin hep `home_color`), `scripts/ui/player_colors.gd` (`PlayerColors.of`, `display_name`: adsızsa başkentin adı). Bölge sınırı merkezi tutan oyuncunun renginde. Seçim panelinde `_fill_other_village`: oyuncu, nüfus (`Economy.village_population`, bağlamsız), köy sayısı; işlem yok (4c). Çevrimiçide diğer oyuncular değişince `villages_changed` haritayı yeniler.
- **4c oyuncu keşfi/yağması + başlangıç koruması (uygulandı):** `core/Pvp`. Hedef `Pvp.target_village` (başka oyuncunun köyü); `Expeditions.check_send` ortak birlik denetimi `_check_troops` + `Pvp.check_target` (korumalıya yağma `Pvp.FAIL_PROTECTED`, keşif serbest); `send` sonrası `Pvp.on_sent` (korumalı oyuncu başka oyuncuya yağma gönderirse koruma biter). Varış `Pvp.arrive` (saldıranın bağlamı): keşif savunanın bağlamında okunur (köydeki birlikler, Sığınak'ın üstündeki kaynaklar `stash`, `hidden`, savunma binaları `buildings`, `hero_defends`; savunana rapor yok; `flags.scouted`); yağma `Raids.defend(..., attacker)` ile savunanın bağlamında (saldıranın donanımı `factors`, kahraman `multiplier`/`hero_attack`; dönüşte `fight`), saldırana Hamam iyileşmesi, kahraman deneyimi, saldırı puanı; iki rapor (`site_kind "player"`, saldırana `site_name` "Köy · Oyuncu", savunana `site_name` saldıranın adı + `village_name`); sonuç `{"kind": "defended", "player": savunan}` (Simulation olayın oyuncusunu sonuçtan alır). `Expeditions.send_back` artık açık. İstemci kopyası `GameStateData.remote` (kayda yazılmaz; `_apply_view` kurar): oyuncuya varış yerelde çözülmez, sonucu görüntü getirir; `GameState._notify_new_player_reports` görüntüdeki yeni oyuncu raporlarını bildirir (iki taraf). Koruma `PlayerState.protected_until` (`world.json › multiplayer.protection_days` 3 oyun günü, katılınca; tek oyunculuda yok), görüntüde herkese açık; `Rivals.target_village(s, site, t)` korumalı oyuncuları atlar (herkes korumadaysa saldırı yok). Kayıt **v22**. Arayüz: başka oyuncunun köyünde koruma süresi, son keşif (`_fill_player_intel`), `SendTroops`; kendi köyünde koruma süresi; korumayı bitiren saldırıda uyarı (`EventBus.protection_changed`). `tests/test_pvp.gd`.
- **4d oyuncu köyü fethi (uygulandı):** sadakat `VillageState.loyalty` + `loyalty_time` (kurallar beyliklerle aynı: `rivals.json › conquest`; `Pvp.loyalty_at` tembel toparlanma). `Pvp.check_target`: Subaşı'lı saldırı başkente gönderilemez (`Pvp.FAIL_CAPITAL`), boş köy hakkı ister (`Rivals.pending_conquests` artık oyuncu köylerini de sayar). `Pvp.arrive`: Subaşı'lı yağma zaferinde `_reduce_loyalty` (her sağ Subaşı `Rivals.roll_loyalty_drop`); 0'da hak varsa `Pvp.conquer`: köy saldırana geçer (kimlik aynı; ilhaklı vaha ve tabi beylik köyle gider), birlikler/inşaat ve eğitim kuyrukları/vali sırası iadesiz silinir, `Rivals.apply_level_loss` (Konak, Sur 1), sadakat tam; kaybedenin o köyden çıkmış seferleri, kahramanı, baskın hedefi ve etkin köyü başkentine; Subaşılar dönmez. Hak yoksa sadakat 1 (`no_slot`). İki raporda `conquest {before, after, result, village}` (`UiText.conquest_note` savunma raporunda da); sonuçlar `conquered` (saldıran) ve `village_lost` (kaybeden). Kayıt **v23**. Arayüz: başka oyuncunun köyünde "Başkent fethedilemez" veya son saldırıdaki sadakat; kendi köyünde düşük sadakat; bildirimler görüntüden (`_notify_player_report`, köy sayısı değişse de).
- **4e uçtan uca deneme (uygulandı):** `tools/net_pvp_smoke.gd` (`prepare <klasör>`: ×100 hızlı iki oyunculu deneme dünyası + hesaplar; `run <url>`: gerçek sunucuda iki istemciyle keşif → Subaşı'lı yağma → fetih; iki tarafın raporu ve köy sayıları denetlenir) geçti; `tools/net_smoke.gd` yeni çok oyunculu dünyayla geçti. Nasıl Oynanır'a "ÇOK OYUNCULU" bölümü (sayılar veriden). `docs/SUNUCU.md` §4–§6. Yaklaşan saldırı uyarısı sonradan eklendi (aşağıda).
- **Adım 5 yayına alma (başladı, 2026-12-05; Onur yokken "izin isteme" dedi):** oyunun kendisi sunucudur: `main.gd` kullanıcı argümanlarında `--server` görürse (`Main.SERVER_FLAG`) kayda dokunmadan `scenes/server.tscn`'e geçer (`<oyun> --headless -- --server …`). Dışa aktarma ön ayarı `export_presets.cfg` › "Windows Desktop" (include `data/*.json`; exclude tests, tools, docs, reference, CLAUDE.md; konsol sarmalayıcısı; çıktı `build/windows/`). Şablonlar Onur'un onayıyla indirildi ve kuruldu (4.7.2, resmi sürüm, SHA-512 doğrulandı); `--export-release "Windows Desktop"` ile `build/windows/` (exe + konsol sürümü `debug/export_console_wrapper=2` + pck) üretildi: exe sunucu kipinde net_pvp_smoke'u geçti, istemci olarak açılış ekranına kadar açıldı. Dağıtım zip'i `build/SinirBeylikleri_v<sürüm>.zip` (`tools/paketle.py <sürüm>`; `dist/` klasörüyle; `build/` git'te değil). Sunucu yönetimi: `--players` (liste), `--reset-password AD --new-password ŞİFRE` (`ServerAccounts.set_password`). Çevrimiçide Ayarlar'da hız ve rakip saldırıları kapalı, test araçları gizli. Kılavuz `docs/SUNUCU.md` (yapılacaklar listesi, dışa aktarma, exe'den sunucu, Tailscale adım adım, yedekten dönme, sıfırlama). Kalan (Onur): `test_tools: false` → yeniden dışa aktar → Tailscale ile arkadaşlarla deneme.
- **Yaklaşan oyuncu saldırısı uyarısı (Onur onayladı, 2026-12-05):** `Pvp.incoming(s)` bağlam oyuncusunun köylerine yürüyen başka oyuncuların **yağma** seferleri (keşif, birlikler ve kahraman gizli; `{id, attacker, player_id, from_x/y, x/y, village_name, start_time, end_time}`); sunucu `ViewBuilder.build` görüntüye `incoming` ekler (dünya kaydına yazılmaz), istemci `GameStateData.incoming_view`'a okur (`s.remote` iken `Pvp.incoming` onu döndürür). Sunucu başarılı `send` komutundan sonra herkesin görüntüsünü yollar (savunan hemen görür). Arayüz: `RaidBanner` satırı ("Ali'nin ordusu X köyüne geliyor! · süre · Köydeki savunma"), yan panel "YAKLAŞAN ORDULAR", haritada saldıranın renginde sancak (`map_view._incoming_markers`), yeni saldırıda bildirim (`GameState._notify_new_incoming`, sinyal `raid_changed`). Ayrıca `Rivals.armies_against(s)`: şerit ve yan panel yalnızca kendi köylerine yürüyen beylik ordularını gösterir (önceden çok oyunculuda başkalarına yürüyenler de "köyüne geliyor" görünüyordu); haritada beylik ordusu gerçek hedef köye yürür.
- **Dağıtım klasörü `dist/` (2026-12-05):** zip'e giren oyuncu dosyaları: `OKUBENI.txt` (ayrıntılı kılavuz; arkadaşlar Görkem yokken kendi sunucularını açabilsin), `Sunucu_Baslat.bat`, `Sunucu_Sifre_Sifirla.bat` (CRLF, `.gitattributes`); paketleme `python tools/paketle.py <sürüm>` → `build/SinirBeylikleri_v<sürüm>.zip` (Görkem'in isteği, v0.2.0'dan sonra; önceki sürümlerde `SinirBeylikleri-windows.zip`); dışa aktarmadan hariç. Bu turda düzeltilenler: istemci adresi tamamlar (`TitleScreen.normalize_url`: "100.1.2.3" → "ws://100.1.2.3:7777"); sunucu yeni hesap açılınca hemen kaydeder (önceden 10 sn'lik otomatik kayda kadar kapanırsa hesap ve ilk dünya kayboluyordu); `GameStateData.create_new(..., p_speed)`: sunucu dünyayı kendi hızıyla kurar (önceden ilk oyuncunun koruması, zamanlayıcıları ve beylik büyümesi varsayılan ×25 hızla hesaplanıyordu). Bat dosyaları zip'ten çıkarılmış exe ile denendi (davet, iki istemci, şifre sıfırlama).
- **İstatistikler sekmesi (Görkem'in isteği, 2026-12-05):** Sıralama sayfası (`standings_page.gd`, `PAGE_ID "standings"`) artık 7. sekme "İstatistikler" (`tab_strip.TABS`, kısayol `tab_7`; üst çubuk düğmesi ve tur sonu da açar). Alt sekmeler: Oyuncular (ZP/nüfus/saldırı/savunma sıralaması + unvan, köy sayısı, bölge), Köyler (tüm oyuncu köyleri ve beylik merkezleri, nüfusa göre ilk 40), Kahramanlar (portre, ad, oyuncu, seviye `Hero.level_for_xp`, deneyim), Unvanlar (tablo + oyuncuların unvanları), Genel (dünya özeti). Açıkken en sık 1 sn'de bir yenilenir; içerik kaydırılır. Sunucu görüntüsünde başka oyuncuların `title_rank` ve kahraman adı/deneyimi artık herkese açık (`ViewBuilder.public_player`).
- Test çalıştırıcı (`tests/run_tests.gd`) artık yüklenemeyen test dosyasını ve çalışırken hata yazan testi (`Logger` ile sayılır) başarısız sayar; önceden ikisi de sessizce geçiyordu.

- **Açılışta yetiştirme bağlantıdan önce (2026-12-13):** Görkem'in ×200 dünyası 02:50'de kapanmış, 13:26'da "Devam
  ettir" ile açılınca ilk bağlanan oyuncunun girişinde aradaki ~10,5 saat (≈ 90 oyun günü) işlenmeye başlıyordu; bu
  ~30–35 sn sürdüğü için istemci 25 sn bekleyip "Sunucu cevap vermiyor" diyordu. Artık `ServerMain` dünyayı yükleyince,
  port dinlenmeden önce `ServerCore.catch_up` ile kapalıyken geçen süreyi işler (pencerede "Kapalıyken geçen süre
  işleniyor: X saat (×H hızda ≈ G oyun günü)…" / "İşlendi (S sn)"), kaydeder, sonra "Hazır" der. `HostPanel` portu
  300 sn'ye kadar bekler (önceden 30) ve 6 sn sonra neden beklendiğini yazar. Görkem'in 01:51 yedeğiyle (11,9 saat)
  denendi: 29 sn'de işlendi, sonra port açıldı. Ardından (aynı gün) tur bitince dünya durduğu için yetiştirme en fazla
  tur sonuna kadar sürer; `Simulation.advance` uzun boşlukta ~2,2 kat hızlandı (aynı olaylar): köy emri, otomatik
  yağma ve köyün net üretimi/kapasitesi de valinin "sıradaki an"ı gibi olaydan olaya saklanır; yalnızca o köyü
  ilgilendiren olaylarda (inşaat, teslim, vali, köy emri, güçlendirme) yalnızca o köyünki silinir, macera belirip
  kaybolunca hiçbiri (Görkem'in 01:51 yedeği, gün 6 → 30: 3.443 olay 21,5 sn → 9,6 sn).
- **Davet kodu kapatıldı, girişte ad/şifre denetimi (Görkem'in isteği, 2026-12-13 gece):** kodlar her "Yeni dünya
  kur"da üretilip `accounts.json`'da birikiyordu, kurma panelinin listesi "Oyuna geç"i karttan dışarı itiyordu;
  arkadaşlar zaten Tailscale adresiyle bağlanıyor. Artık: bilinmeyen adla ilk giriş hesabı açar
  (`ServerAccounts.register(ad, şifre, oyuncu)`, `has_user`), var olan hesapta şifre yanlışsa
  `wrong_password` ("Şifre yanlış."); lobide de aynı. Eski `--invite` yok sayılır, `invites` alanı dosyada kalır ama
  okunmaz; kurma panelinde "Kaç arkadaş" ve kod listesi, lobide kodlar kalktı (yalnızca adresler).
  **Denetim:** yeni mesaj `{"t": "check", protocol, data, save_version, name, password}` → `{"t": "check", "result",
  "lobby"}` (`ServerCore.check`: `ok`, `wrong_password`, `new`, `bad_name`, `bad_password`, `world_full`,
  `protocol`, `data_mismatch`; giriş yapmaz, hesap açmaz). İstemcide `LoginCheck`
  (`scripts/ui/widgets/login_check.gd`): katılma formunda adres, ad ve şifre yazılınca 0,6 sn sonra kısa bir
  bağlantıyla sorar; "Bağlan" yalnızca sonuç gelince görünür ("Ad ve şifre doğru." / "Yeni oyuncu olarak katıl" +
  medeniyet ve takım / "Şifre yanlış." / "Kullanıcı adı yanlış: … yer de kalmadı" / "Sunucuya ulaşılamadı" +
  "Yeniden dene"); eski sunucu soruyu bilmezse ("bad_message") denetimsiz "Bağlan". Kayıtlı Oyunlar'daki "Aç"
  denetimsiz bağlanır. `GameState.connect_online(url, ad, şifre, civ, team)` (davet parametresi kalktı).
  Testler `test_server.gd › test_new_name_joins_without_invite`, `test_check_tells_what_is_wrong`; ayrı portta
  gerçek sunucuyla `net_smoke` geçti, form üç durumda ekran görüntüsüyle denetlendi.

### 4.59 Turlu savaş (Görkem'in isteği ve kararları, 2026-12-15; tasarım `docs/TASARIM_TURLU_SAVAS.md`)
- **Kapsam:** çevrimiçi dünyada **iki insan oyuncu** arasındaki köy savaşları (yağma, Reis'le fetih, ortak saldırı
  ordusu) turludur (`Battles.applies`: dünya çok oyunculu, ikisi de `ai` değil). Keşif, eşkıya, beylik, oba/vaha/altın
  damarı, yapay zekâ oyuncuyla savaşlar ve tek oyunculu oyun anlık kalır.
- **Kurallar** (`balance.json › battle` → `BalanceDef.battle_*`): süre 8 dk + 1,5 dk × √(küçük tarafın askeri × 2, en çok toplam; 2026-12-18, `Battles.battle_units`),
  en çok 3 saat (oyun saati, ÷ hız), kuşatmada (hedefte Sur ya da saldıranda koçbaşı/mancınık) × 1,5; tur sayısı ≤ 50
  asker 3, ≤ 500 4, ≤ 2.000 5, ötesi 6. İlk tur varışta, sonrakiler eşit aralıkla (`Battles.plan`). Her tur
  `Raids.defend`'in tur kipiyle (`battle_round`: rounds_left, rounds_total, first, attacker_dead, defender_dead):
  güç bugünkü formülle ama savaşın başından beri ölenler de sayılır; turu kaybeden kalan askerinin
  1 / kalan tur'unu, kazanan 1 − (1 − oran)^(1 / toplam tur)'unu kaybeder (`Combat.fight(..., rounds_left,
  attacker_dead, defender_dead, rounds_total)`; `rounds_left` 1 iken eskisiyle aynı; `Support.part_losses` turun payını
  kullanır). **Dışarıdan değişiklik yoksa sonuç anlık savaşla aynı** (yuvarlama ve turlar arasında açlıktan kaçan
  birkaç asker kadar fark; test). Koçbaşı yalnızca ilk turda, mancınık / ganimet / Reis / fetih savaş bitince
  (son tur ya da bir taraf tükendi).
- **Savaş sürerken:** köye varan destekler ve yeni eğitilen askerler kendiliğinden savunmaya katılır (her tur köyün o
  anki hali okunur); aynı köye varan başka bir insan oyuncunun yağması ya da ortak ordu yeni savaş açmaz, saldıran
  tarafa grup olarak katılır (`Battles.begin_many`; gruplar birleşir: birim çarpanları adet ağırlıklı, ordu çarpanı
  saldırı ağırlıklı, kahramanlar toplanır, taşıma kapasite ağırlıklı). Saldıran grup tur aralarında **geri çekilir**
  (komut `retreat_battle {battle_id}`, `Battles.retreat`): kalan askerinin %20'si (`retreat_loss`) daha düşer,
  ganimetsiz eve döner; hepsi çekilirse savunan kazanır.
- **Durum:** dünyada `s.battles: Array[Battle]` (`core/Battle`: köy, savunan, tur bilgisi, saldıran gruplar
  {owner, move (varıştaki sefer), troops, sent, lost, joined, state active/retreated/beaten, hero özeti, points},
  ölenler, savunanın toplam kayıpları, destek/kasaba kayıpları, kuşatma, tur özeti `log`, ilk turun güç dökümü
  `power`). Simülasyonda sıradaki tur olay (`Battles.next_time/tick`; istemcide `s.remote` hiç yok); açılış ve bitiş
  `EVENT_EXPEDITION` sonuçları (`battle_started[_enemy]`, `battle_joined[_enemy]`, `report`, `defended`,
  `conquered`, `village_lost`), ara turlar `EVENT_BATTLE`. Raporlarda `rounds` (tur tur güçler, kazanan, kayıplar,
  çekilenler), `battle_rounds`, savunanda `attackers`; çekilende `retreated`, `retreat_lost`. Kayıt **v51**.
  Sunucu görüntüsünde savaşlar herkese (harita), birlik sayıları ve kayıplar yalnızca taraflara ve takım
  arkadaşlarına (`ViewBuilder`).
- **Arayüz:** haritada savaşılan köyde çapraz kılıçlar ve etikette "⚔ Savaş · tur 2 / 5" (`MapTileModel._battle_marker`,
  `map_view._add_battle`); sağ panelde "SAVAŞLAR" (köy, tur, sıradaki tura geri sayım, ipucunda saldıranlar ve
  kayıplar `UiText.battle_tooltip`, saldırana "Geri çekil"); savunanın kırmızı şeridinde "X köyünde savaş! Tur 2 / 5 ·
  sıradaki tur …"; bildirimler (savaş başladı / köyün kuşatıldı / katıldı; savaş davulu); Raporlar'da "Turlu savaş"
  bölümü. Sinyal `battles_changed`.
- **Testler** `tests/test_battles.gd` (8) ve `test_joint_attacks.gd › test_joint_army_fights_round_battle_against_human`;
  eski oyuncu-oyuncu testleri `TestCase.finish_battles(s)` ile savaşı sonuna kadar oynatır (anlık ortak saldırı
  testleri yapay zekâ savunanla). Ağ denemeleri: `tools/net_pvp_smoke.gd` (hedefte 8 mızrakçı: Ali savaşı görüntüsünde
  "tur 1 / 3" görür, fetih) ve `tools/net_joint_smoke.gd` (ortak ordu 3 turluk savaş) gerçek sunucuda geçti.

### İstemcinin saati anasayfanın donmuş saatine kuruluyordu (Görkem'in 3'e 3 ×200 denemesi, 2026-12-21)
- **Bildirim:** "Eşkıyaların yürüme ve kahramanın macera animasyonları çalışmıyor; eşkıyaların geliş ve kahramanın
  maceraya gidiş süreleri yanlış." Görkem: ikisi de haritada görünüyor ama yürümüyor, geri sayım ve "Yol süresi"
  tutmuyor, yalnızca çevrimiçinde.
- **Teşhis:** sunucu dünyasının kopyasıyla sunucu + istemci tahmini yan yana çalıştırıldı (geçici betik): baskın ordusu
  ve macera seferi iki tarafta aynı anlarla; çekirdek doğru. **Kök neden:** oyun açılınca anasayfa tek oyunculu oyunun
  saatini dondurur (`GameClock.freeze`, §4.49). Çevrimiçine geçince `welcome` ve ilk görüntü saat kaymasını sunucuya
  göre kurar, ama hemen ardından `net_status "online"` anasayfayı kapatır (`TitleScreen._close` →
  `GameClock.unfreeze`); donma `state_loaded`'da temizlendiği için henüz duruyordu ve saat kayması donmuş tek oyunculu
  ana kuruluyordu. İstemci, anasayfada ve lobide geçen süre kadar sunucudan geride kalıyordu: ×200'de yürüyüşler
  15–30 sn sürerken istemcide ilerleme 0'da (işaret yerinde, bacaklar durgun), geri sayımlara o fark ekleniyordu.
  Tüm geri sayımlar (inşaat, eğitim) aynı farkla kayıktı; yerel tahmin de ilerlemiyordu (`now < last`).
- **Düzeltme:** `GameState._on_net_message` `welcome`'da önce `GameClock.clear_freeze()`, sonra saat kayması. Test
  `test_server.gd › test_online_clock_follows_server_after_home_freeze` (anasayfada donmuş saat, `welcome` + görüntü,
  anasayfanın kapanışı; düzeltmeden önce istemci tam donma süresi kadar geride).

### QA denemesi: 3'e 3 + 5 YZ (Görkem'in isteği, 2026-12-22)
- **İstek:** "Günlerdir hata bulup çözüyorum, yoruldum; sen bir oyun kurup 3v3 deneyip hataları bul." Araç
  `tools/qa_sim.gd` (ağsız; `ServerLobby.start` gibi dünya, 1 insan + 5 YZ, her oyun saatinde `Simulation.advance`,
  her oyun gününde tutarlılık denetimi, `SaveCodec` gidiş-dönüşü (bütün farklar), her oyuncunun `ViewBuilder`
  görüntüsü istemci gibi okunur; `-- tohum hız gün harita`). İnsan oyuncu denemede oynamaz (çevrimiçinde ilk köyde
  otomatik geliştirme yok). Günlükler çok ajanlı bir hata avında (5 alan, her bulguya şüpheci doğrulayıcı) okundu.
- **Düzeltilen hatalar:** kayıt/görüntü okununca beyliğin büyümüş ordusu tabana kırpılıyordu (`_fix_rival` artık
  `Rivals.full_troops`'a kırpar); Medrese'deki sıfırlama parşömeni yazımı okununca siliniyordu (v59 hedefi "reset"),
  okuma sırasındaki altınlı iadeler oyuncunun altını sonradan okunduğu için kayboluyordu (altın köylerden önce);
  `add_player` etkin köyü atamıyordu; istemci haritası beyliğin vaha almasını (rival_owner, parent) görmüyordu;
  takım sıralamasında bölge sütunu aynı bölgeyi her üye için sayıyordu (artık takımın tuttuğu bölgeler); kimse sağ
  kalmasa da sürü sürülüyor, hayvanlar yok oluyordu; beylik saldırısının ganimet deposuna hayvan anahtarları
  giriyordu; keşif savunma raporunda saldıranın köyü yerine savunanınki yazıyordu; "Vaha ilhak et" görevleri
  başkalarının ilhakını da sayıyordu (YZ'ler ödülü alıyordu; `World.annexed_total` kaldırıldı); vali yağması vahanın
  hayvan artışını görmüyor ve beyliğin vahasına gidiyordu; beyliğin vahasında bekçiler hayvan çarpanıyla doluyor,
  serbest kalan vaha taban sayıda kalıyordu; YZ savunma birliklerini oyunculara yağmaya yolluyordu (bots.json:
  saldırısı savunmasından yüksek birimler); YZ sağ kalan çıkmayacak (çoğu kez tek askerlik) ordular gönderiyordu
  (`AutoRaid.army_for(..., need_survivors)`); YZ aynı köye yoldaki desteği varken yenisini yolluyordu; harita
  karesindeki "Serbest bırak" düğmesi hep kapalıydı; tabi etmeden söz eden eski metinler. Testler
  `tests/test_online_qa.gd` (11).
- **Görkem'in kararları (2026-12-22):** bölge kuralı aynı kalır (beylik ailesi tam nüfusla yarışır). YZ'ler
  Göçmenle köy kurar (`Bots._settle`, `bots.json › settle.radius`: köy hakkı boşsa ve Göçmen açıksa başkentte bir
  Göçmen; kaynak yetmezse başkentin otomatik geliştirmesi o karar aralığında durur; önce bitişik kare). Takımlı
  oyunda her takımın kümesine bir beylik merkezi (`Rivals._team_anchors`: doğma yerlerinden min_distance, üyelere en
  uzak olanı en yakın kare; öbür beylikler bir üyeye kendi takım merkezinden yakın olamaz, `_takes_member`):
  takım arkadaşları aynı bölgede başlar (yalnızca yeni dünyalar). YZ'nin kahramanı köyü savunur ve ölünce dirilir
  (parşömen, yoksa bedel; altın yoksa bekler), YZ'lere eşkıya baskını gelmez (çevrimiçinde "baskın kapatılamaz"
  kuralının istisnası; okumada YZ'lerinki açılmaz), YZ desteği köyün kendi savunmasının yettiği yağmaya gitmez ve
  köye saldırı kalmayınca geri çağrılır (`_recall_supports`), beyliklerin saldırı oranı `rivals.json ›
  attacks.power_ratio` 1,1 → 1,5. Beylik başka beyliği alınca asker tablosu yeni medeniyete geçer.
- **Sonuç (qa_sim, tohum 42, 25×25):** YZ'ler 20. günde 5'er köy, iki takım 5. günden beri kendi bölgelerini tutuyor
  (önce 30 günde hiç bölge yoktu).
- **Sunucuyu donduran döngü (2026-12-22, QA'nın 25. gününde):** iki olay tam aynı anda düşünce (Pessinus'ta vali
  yağması, başka köyde eğitim teslimi) `Simulation.advance` yağmayı işliyor ama önbelleği `touched_village` (teslimin
  köyü) için siliyordu; yağma köyünün eski zamanı kalıp olay aynı ana sonsuza dek kuruluyordu (önceden de vardı; YZ
  köyleri çoğalınca sıklaştı). Düzeltme: vali, köy emri ve yağma dalları kendi köylerinin önbelleğini siler; ayrıca
  `Simulation.MAX_EVENTS_PER_ADVANCE` (200.000) aşılırsa hata yazılıp çıkılır, sunucu donmaz. Test
  `test_auto_raid.gd › test_raid_and_delivery_at_same_moment_do_not_loop` (düzeltmesiz sınıra takıldığı denendi).
  İz için `tools/qa_sim.gd`'nin 5. ve 6. argümanı (iz günü, klasör: her saatin dünyası `hour.json`) ve
  `tools/qa_step.gd` (kaydı açıp küçük adımlarla ilerletir).
- **YZ kahramanı altınsız dirilir** (Görkem, 2026-12-22): savunurken ölen kahraman, diriltme altın istediği için
  (seviye başına 10) altını olmayan YZ'lerde hiç dirilemiyordu; `Hero.revive_gold` YZ'de 0 (kaynak bedeli ve süre
  aynı). Test `test_bots.gd › test_bot_revives_hero_without_gold`.
