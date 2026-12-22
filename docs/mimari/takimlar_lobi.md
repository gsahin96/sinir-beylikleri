# Elçilik/ittifaklar (tarihçe), takım modları, yapay zekâ oyuncular, harita işaretleri, lobi

> CLAUDE.md'den taşındı (2026-12-13; bağlamı küçültmek için). Metin aynen; bölüm numaraları korunur.
> Bu konudaki kararlar burada güncellenir; CLAUDE.md'deki dizin satırı gerekirse düzeltilir.

### 4.30 Elçilik ve ittifaklar (Görkem'in isteği, 2026-12-06; tasarım `docs/TASARIM_ITTIFAK.md`)
- **Değişti (Görkem'in kararı, 2026-12-12; §4.45):** Elçilik binası ve ittifak kurma/davet/ayrılma/çıkarma kaldırıldı;
  ittifakların yerini kurulumda seçilen **sabit takımlar** aldı. Destek birlikleri, saldırı yasağı, rapor kopyası ve
  takımın birlikte kazanması aynen duruyor (kod adları hâlâ `Alliance`/`Alliances`). Aşağıdaki adımlar tarihçedir.
- **Adım 1 Elçilik binası (uygulandı):** `buildings.json › elcilik` (§5.4), arsa `[11, -9]` + yol `[5,-10] → [11,-9]`, model `elcilik_model` (`BuildingModel`, aşama 1 konuk evi + iki sancak, 2 iki katlı elçilik + avlu duvarı + üç sancak, 3 kubbeli elçilik + kemerli revak + yan kanat + sancak sırası + çeşme; sancak renkleri `BANNER_COLORS`), visuals 0/4/8. **Tabiiyet hakkı Konak'tan Elçilik'e taşındı** (`vassal_levels_per_slot` artık Elçilik'te; eski kayıtta fazla tabi beylik silinmez, yalnızca yenisi alınamaz). Yeni etki `alliance: {join_level, found_level}` (en fazla bir binada; `BuildingDef`, `UiText.building_effects`). "Hak yok" metinleri veriden (`UiText.vassal_slot_hint`). Görevler q172 kurulum 400, q173 seviye 3 500 (Tabi beylik görevinden önce), q174 seviye 5 700, q175 seviye 8 1.350, q176 seviye 10 3.050 (toplam 176). Genel Bakış'ta Altyapı grubunda. Kayıt sürümü değişmedi.
- **Adım 2 ittifak çekirdeği + arayüz (uygulandı):** veri `data/alliances.json` → `AlliancesDef` (`max_members` 3, `leave_cooldown_days` 1 oyun günü, `name_max_length` 24, `tag_max_length` 4, `max_invites` 5). Dünyada `GameStateData.alliances: Array[Alliance]` (`id` (`take_id`), `name, tag, founder, members` (katılma sırasıyla; **üyeliğin tek kaynağı**), `invites`, `created`); oyuncuda `alliance_cooldown_until`. `core/Alliances` (saf; `actor` = komutu veren oyuncu): `of, by_id, are_allied, invitations_for, building` (alliance etkili bina), `join_level/found_level, embassy_level` (oyuncunun köylerindeki en yüksek), `check_free` (çok oyunculu, ittifaksız, bekleme bitmiş, Elçilik yeterli), `check_found/found` (ad/kısaltma boş değil, uzunluk, büyük/küçük harf duyarsız tekil), `invite/cancel_invite` (kurucu), `check_accept/accept` (davet, yer; tüm davetleri silinir; **yeni müttefikler arasındaki yoldaki keşif/yağma seferleri bulundukları yerden döner**: `Expeditions.turn_back`), `decline`, `kick` (kurucu), `leave` (kurucu ayrılırsa en eski üye kurucu; son üye ayrılınca dağılır; bekleme süresi). Saldırı yasağı: `Pvp.check_target` → `Pvp.FAIL_ALLIED` (keşif dahil); yoldayken müttefik olunduysa varışta savaşmadan döner (`Expeditions._arrive`, `bounced`). Komutlar `found_alliance, invite_to_alliance, cancel_alliance_invite, accept_alliance, decline_alliance, kick_from_alliance, leave_alliance`; `Commands.AFFECTS_OTHERS` (sunucu bunlardan ve `send`'den sonra herkese görüntü yollar). `ViewBuilder`: ittifaklar herkese açık, bekleyen davetleri yalnızca davet edilen ve üyeler görür; başka oyuncunun bekleme süresi görüntüde. Kayıt **v24** (`alliances`; tek oyunculu dünyada okunmaz; geçersiz üye/kurucu/davet düzeltilir). İstemci: `GameState.request_*` (yukarıdaki komutlar), EventBus `alliances_changed`, görüntüde değişince bildirim (yeni davet, çıkarıldın, yeni üye; `_notify_alliance_changes`). Arayüz: Elçilik seçilince `AllianceBox` (`scripts/ui/widgets/alliance_box.gd`: ittifak yokken davetler Katıl/Reddet + kurma formu; üyeyken üyeler ★ kurucu, kurucuya Çıkar, davet seçici, bekleyen davetler Geri al, iki tıklamalı "İttifaktan ayrıl"; tek oyunculuda bilgi), hata metinleri `UiText.alliance_failure`, kısaltma `UiText.alliance_tag`; harita: müttefik köyleri `visuals.json › map_tile.params.ally_color` (yeşil; `PlayerColors.of`, bölge sınırı ve sancaklar da), etikette "[KAY]"; başka oyuncu köyü panelinde "İttifak" ve müttefikse "İlişki: Müttefikin" (sefer gönderme yok). `player_colors`'taki yeşil turuncuyla değişti. Nasıl Oynanır'da "İTTİFAKLAR". Testler `tests/test_alliances.gd`, `test_server.gd › test_alliance_commands_reach_everyone`; `tools/net_pvp_smoke.gd` gerçek sunucuda geçti.
- **Adım 3 destek birlikleri (uygulandı):** sefer türü `Expedition.TYPE_SUPPORT` (hedef müttefikin köyü; kahraman, Göçer ve Subaşı gönderilemez: `Support.is_supportable`; kodlar `Support.FAIL_NOT_ALLY / FAIL_UNIT`). Varışta hâlâ müttefikse birlikler ev sahibi köyün `VillageState.support: Array[SupportGroup]` listesine girer (`owner` oyuncu, `from_village` çıkış köyü, `troops`; aynı sahip+köy birleşir), değilse döner (`bounced`). `core/Support`: `check_send, arrive, add, find, abroad(s, owner, from)` (oyuncunun başka köylerdeki destekleri), `send_home` (dönüş seferi sahibinin listesine, yol süresi ev sahibinden çıkış köyüne), `recall` (bağlam: sahibinin çıkış köyü; komut `recall_support {host_village}`), `send_back` (bağlam: ev sahibi köy; komut `send_back_support {from_village}`), `separate` (ittifaktan ayrılınca/çıkarılınca iki yöndeki destekler; `Alliances._remove_member`), `send_all_home` (köy fethedilince; `Pvp.conquer` ayrıca o köyden çıkmış destekleri kaybedenin başkentine bağlar), `defender_factors` (donanım çarpanı adet ağırlıklı ortalama; destekte sahibinin donanımı), `part_losses` (Combat.fight kuralıyla bölüm kaybı), `share_report`. **Savunma** `Raids.defend`: köydekiler + destekler birlikte savaşır; kayıplar bölüm bölüm; Hamam ev sahibinin; savunma puanı birlik sayısı payına göre sahiplere; hepsi düşen grup listeden çıkar; raporda `support: [{owner, owner_name, from_village, troops, losses, healed, points}]`; çağıranlar (`Raids.resolve`, `Rivals._arrive`, `Pvp.arrive`) rapor bitince `Support.share_report` ile destek sahiplerine kopya yazar (`support_copy`, `host_name`, kendi puanı). **Tüketim** `Economy.army_upkeep`: destekler çıkış köyünden; açlıkta köyde birlik yoksa o köyün desteklerinden biri terk eder (`_desert_from_support`). Kayıt **v25** (köyde `support`; okumada `_fix_support`: geçersiz sahip/birim atılır, çıkış köyü yoksa sahibinin başkenti, müttefik olmayanın desteği anında çıkış köyüne konur). Görüntü: başka oyuncunun köyünde yalnızca bakan oyuncunun destekleri (`ViewBuilder._with_own_support`; istemci tüketimi ve geri çağırmayı bilir). Sunucu bir olaydan sonra olayın oyuncusunun müttefiklerine de görüntü yollar. İstemci: `GameState._command` verilen `village`'ı korur; `request_recall_support(host, from)`, `request_send_back_support(host, from)`; "Destek birlikleri X köyüne ulaştı", görüntüdeki destek raporu kopyası bildirimi (`_notify_support_report`). Arayüz: müttefik köy panelinde `SendTroops.set_support(true)` ("Destek gönder") ve "Desteğin" satırı; sağ panel "DESTEK BİRLİKLERİ" (Geri yolla) ve "MÜTTEFİKLERDEKİ BİRLİKLERİM" (Geri çağır), köyde birlik yokken de ordu tüketimi; yoldaki seferlerde hedef köyün adı; raporda her destek için yeşil "Destek" tarafı, kopyada başlık "…: desteğin, X köyünde", savunan ev sahibi, puan bakanın destek satırında. Testler `tests/test_support.gd`, `test_server.gd › test_support_reaches_host_view`.
- **Adım 4 ZP takımları + İttifaklar sekmesi + ittifak raporları (uygulandı):** `Victory.team_standings(db, s, sort_key, rows)`: her ittifak tek satır (`kind` `HOLDER_ALLIANCE`, `alliance_id`, ad "Ad [KISA]", `members`, ZP/günlük ZP/bölge/nüfus/saldırı/savunma toplamları), ittifaksız oyuncular ve beylikler kendi satırlarıyla; `is_own_team`, `team_rank`, `winner_row` (takım sonucu varsa ondan, yoksa bireysel). `finish` bireysel `round_result`'a ek olarak `s.round_teams` saklar (kayıtta `round.teams`; eski kayıtlarda yok, kayıt sürümü değişmedi); **`player_won` takım sonucuna bakar: kazanan ittifakın tüm üyeleri kazanır.** `sort_standings` eşitlikte oyuncu/ittifak beylikten önde. Müttefik raporları: `Alliances.share_report` (Pvp.arrive'da, `Support.share_report`'tan sonra) oyuncu saldırısına karşı savunma raporunun kopyasını diğer üyelere yazar (`ally_copy`, `host_name`, puansız; destek kopyası alan ikinci kez almaz); başlık "…: müttefikin X, Y köyü", savunan taraf ev sahibinin adıyla; istemci bildirimi `_notify_ally_report`. Arayüz: İstatistikler'de **İttifaklar** alt sekmesi (`_fill_alliances`: sıralama düğmeleri ortak `_sort_buttons`, "İttifakının yeri", tablo: takım, üyeler, nüfus, ZP, günde, saldırı, savunma, bölge; tek oyunculuda bilgi), Oyuncular tablosunda ad yanında "[KAY]", tur sonu durumu ve penceresi "Kazandınız! (Ad [KISA])" / "İttifakın …, N takım arasında n. oldu · ittifak X ZP, sen Y ZP", tur sonu bildirimi kazanan takımla. Nasıl Oynanır › İTTİFAKLAR güncellendi. Testler `tests/test_alliance_victory.gd`.
- **Adım 5 uçtan uca deneme + belgeler (uygulandı):** `tools/net_alliance_smoke.gd` (`prepare <klasör>`: ×100 hızlı üç oyunculu dünya, Ali'nin "Komşu" ve Veli'nin "Karakol" köyleri Onur'un yanında; `run <url>`: ittifak kur → davet → kabul → müttefike keşif `allied` ile reddedilir → destek → Veli'nin saldırısı destekle püskürtülür, Onur'a destek kopyası → geri çağırma, birlikler eve döner) gerçek sunucuda geçti; `net_pvp_smoke` de geçiyor. `docs/SUNUCU.md` §5–§7, `dist/OKUBENI.txt` (çok oyunculu bölümüne ittifak ve destek). **Elçilik ve ittifaklar (adım 1–5) tamamlandı.** Sonraki sürümde herkes ve sunucu yeni sürüme geçmeli (kayıt v25, veri değişti).

### 4.45 Takım modları (Görkem'in isteği ve kararları, 2026-12-12; uygulandı; Elçilik ve ittifakların yerine)
- **Kararlar (Görkem):** Elçilik binası kaldırıldı; tabiiyet hakkı yeniden Merkez Konak'ta (her 3 seviyede 1,
  `vassal_levels_per_slot`); oyun kurulurken takım modu seçilir: **Herkes tek / 2'ye 2 / 3'e 3** (yalnızca çevrimiçi;
  tek oyunculu oyun hep herkes tek); oyuncu **katılırken takımını seçer**; aynı takımdakiler yakın yerlerden başlar.
- Veri `data/teams.json` → `TeamsDef` (`db.teams`; eski `alliances.json`/`AlliancesDef` kalktı): `modes` [{id, name,
  teams (0 = herkes tek), team_size}], `default` "ffa", `team_names` (Kızıl/Mavi/Yeşil/Sarı Takım), `team_tags`
  (KIZ/MAV/YEŞ/SAR), `team_spacing` 4 kare. Her mod 25×25 ve 51×51'e sığmalı (test eder).
- Durum: dünyada `team_mode` (`GameStateData.team_mode`, kayıtta `team_mode`); takımlar `s.alliances` (sıra = takım
  sırası; `Alliance` artık yalnızca `id, name, tag, members`). `GameStateData.create_new(..., p_team_mode, p_team)`:
  takımlı modda `Alliances.create_teams` takımları boş açar, ilk oyuncu seçtiği takıma girer. `core/Alliances` (eski
  ad, takım anlamında): `of, by_id, are_allied, mode, has_teams, capacity, create_teams, index_of, at_index,
  has_room, check_join_index, join` (`FAIL_NO_TEAMS/UNKNOWN_TEAM/FULL/IN_TEAM`), `first_open_index`, `choices` (katılma
  ekranı: üyelerin adları), `choices_for_mode` (dünya kurulmadan), `share_report` (değişmedi). Kurma, davet, ayrılma,
  çıkarma, bekleme süresi, `Support.separate` ve ittifak komutları kalktı (`Commands.AFFECTS_OTHERS` yalnızca `send`
  ve destek komutları).
- **Doğma yerleri** (`World`): `team_slots(db, seed, rules, takım sayısı, takım boyu)`: takım t'nin kümesi halkada
  2π·t/T açısında, üyeler halka boyunca `team_spacing` kare arayla (her yer ideal noktaya en yakın çayır); `slots_for`
  (takımlıda takımların yerleri art arda, herkes tekte eski halka), `player_slots(db, s)`; `site_centers` ve
  `generate_sites` takım modunu alır (obalar, vahalar, rakipler ve nehirler takım yerlerinden uzak); `spawn_tile(db,
  s, team)` takımlı modda yalnızca o takımın yerleri. Ölçüldü (test): 25×25 ve 51×51'de 2'ye 2 ve 3'e 3, üç tohum:
  takım arkadaşları en fazla ~11 kare, rakip takım her zaman daha uzak.
- **Sunucu:** `--teams ffa|2v2|3v3` (`ServerSettings` saklar, özet ve "Oyun kur" listesinde mod adı); `ServerCore`
  `team_mode`; yeni mesaj `{"t": "info"}` (giriş gerekmez) → `{"t": "info", team_mode, mode_name, teams [{index,
  name, tag, size, members}], players, max_players, world}`; hello'da `team` (takımın sırası; −1 → boş olan ilk takım;
  dolu/yanlış takım `ServerCore.FAIL_TEAM` "team_full"). Hata metni `UiText.net_error`.
- **Arayüz:** `GameSetupForm` çevrimiçi kipte "TAKIMLAR" (mod düğmeleri, açıklama) ve "TAKIMIN" (kurucunun takımı;
  `options()` `team_mode`, `team`; sinyal `team_mode_changed`); `HostPanel` sunucuyu `--teams` ile açar, takımlı modda
  arkadaş sayısı moddan (toplam − 1, değiştirilemez), kurucuyu seçtiği takımla bağlar; katılma formunda davet kodu
  yazılınca `TeamPicker` (`scripts/ui/widgets/team_picker.gd`: kısa bağlantıyla info sorar, takım düğmeleri "Kızıl
  Takım 1/2", dolu takım kapalı, "Yenile"); `GameState.connect_online(..., team)`. Elçilik paneli (`AllianceBox`)
  kalktı; başka oyuncunun köyünde "Takım" ve "İlişki: Takım arkadaşın"; İstatistikler › **Takımlar**; metinlerde
  "müttefik/ittifak" yerine "takım arkadaşı/takım"; Nasıl Oynanır › TAKIMLAR; sağ panel "TAKIM ARKADAŞLARINDAKİ
  BİRLİKLERİM".
- Kaldırılanlar: `elcilik` binası (5 görevi q172–q176, arsası, yolu, modeller `elcilik_model`/`curia_model`, tüm
  medeniyetlerin resimleri ve özel adları Curia/Thing/Yashiki), `alliance` bina etkisi, `UiText.alliance_failure`.
- Kayıt **v42** (dünyada `team_mode`; eksikse herkes tek). Eski kayıtta Elçilik seviyesi okumada uyarıyla atılır;
  eski ittifaklar (kurucu/davet/bekleme atılır) takım gibi kalır, mod herkes tek. Takımlı modda boş takımlar kalır,
  eksik takım açılır, fazla üye kırpılır. Veri parmak izi değişti.
- Testler `tests/test_teams.gd` (eski `test_alliances.gd`), `test_server.gd › test_team_mode_info_and_join`; diğer
  takım testleri `TestCase.make_team`. Ağ denemesi `tools/net_team_smoke.gd` (eski `net_alliance_smoke.gd`) gerçek
  sunucuda geçti.

### 4.46 Yapay zekâ oyuncular (Görkem'in isteği ve kararları, 2026-12-12; deneme için)
- **Kararlar (Görkem):** "Oyun kur" ekranında **yapay zekâ oyuncu sayısı**; **yalnızca test araçları açıkken**
  (`balance.test_tools`); vali kuralları + saldırı + takım arkadaşına destek.
- Veri `data/bots.json` → `BotsDef` (`db.bots`): `names` (+ `name_suffix` " (YZ)"), `focus_cycle` (i. yapay zekânın
  valisinin odağı: attack, defense, economy; `GameDb._check_bot_focus` doğrular), `check_hours` 2 (karar aralığı, oyun
  saati), `attack` {radius 40, power_ratio 1,5, keep_share 0,3, max_active 1}, `support` {radius 12, share 0,5}.
- Kod `core/Bots` (saf): `add_bots(db, s, count, now)` (çok oyunculu; takımlı modda boş yeri en çok olan takıma,
  medeniyetler sırayla tohumdan; başkentte vali + otomatik geliştirme + odak; oyuncuda `ai`, `bot_check_at`, kayıtta
  da, kayıt sürümü değişmedi), `next_time`, `tick` (bağlam: yapay zekâ; yeni köylere vali, `_support`: takım
  arkadaşının köyüne yürüyen oyuncu yağmasına yağmadan önce varabilen en yakın köyden savunma birliklerinin yarısı,
  hedef başına bir destek; `_attack`: rakip ve korumasız oyuncu köylerinden en yakını, saldırısı olan tüm savaş
  birlikleri (keep_share köyde), `estimate_defense` (köyün gerçek durumu: kasaba askerleri, destekler, Sur; kahraman
  sayılmaz) × power_ratio'ya yeten en küçük pay `AutoRaid.army_for(..., power_ratio)`), `estimate_defense`,
  `bot_count`. Simülasyonda oyuncu olayı `Simulation.EVENT_BOT` (sunucu bu olayda herkese görüntü yollar). Köyü
  geliştirme, eğitim ve oba/vaha yağması valinin kurallarıyla (AutoBuild, AutoTrain, AutoRaid).
- Sunucu `--bots N` (`ServerSettings`: 0 … toplam oyuncu − 1; dünya kurulurken `ServerCore._new_player` →
  `Bots.add_bots`). `HostPanel`: "Yapay zekâ oyuncu" satırı (test araçları açık ve yeni dünya), takımlı modda arkadaş
  sayısı = toplam − 1 − yapay zekâ; herkes tekte toplam haritanın sınırını aşamaz.
- Ölçüm (2'ye 2, ×1, sen boşta): yapay zekâlar köylerini geliştirir, saldırı odaklısı 5. günden sonra günde birkaç
  yağma yollar, takım arkadaşı destek yollar; 8 oyun günü 26 sn'de simüle edilir. Testler `tests/test_bots.gd`;
  `tools/net_smoke.gd` artık dünyada başka oyuncular varken de geçer. Gerçek sunucuda `--teams 2v2 --bots 2` denendi.
- **`balance.test_tools` v0.8.0 için false yapıldı (2026-12-12): sürümde YZ oyuncu eklenemez; denemek için geçici true.**
- Düzeltmeler (Görkem'in denemesi, 2026-12-12): yazılan sayı SpinBox'ta Enter'sız da geçerli
  (`update_on_text_changed`, başlatırken `apply()`; önceden "3" yazılıp başlatılınca 0 yapay zekâyla kuruluyordu);
  editörden çalışırken sunucu konsollu Godot'la (`*_console.exe`) açılır, önceden penceresiz arka planda çalışıyordu.
  Kayıtlı dünyaya devam ederken de yapay zekâ sayısı girilir: sunucu açılırken eksik yapay zekâlar eklenir
  (`ServerMain`, `--bots N`; önceden yalnızca yeni dünyada ekleniyordu, "Devam ettir"le yapay zekâsız kalınıyordu).

### 4.47 Haritada oyuncular ve sınırlar belirgin (Görkem'in isteği ve seçimleri, 2026-12-12)
- **Takım renkleri** (`PlayerColors.of`): sen `home_color` (mavi), takım arkadaşların `ally_color` (yeşil), takımlı
  dünyada rakip takım `enemy_color` (kırmızı, `visuals.json › map_tile.params`); herkes tekte diğerleri eskisi gibi
  `player_colors` listesinden. Bayrak, sınır, boyama ve sancaklar bu renkte.
- **Oyuncu köyü işareti** (`map_tile_model._player_marker`, `params.player_marker`): kendi ve başka oyuncu köylerinde
  zeminde takım renginde halka (kasabada yok) ve arka köşede yüksek direkte takım renginde sancak; etiket
  `label_scale` 1,2 kat büyük, kenarı takım renginde (`_style_label`).
- **Bölgeler** (`map_view._rebuild_regions`): kalın sınır (`region_border_width` 0,42; dış `region_border_edge` 0,1 m
  koyu), her karenin zemini merkezini tutanın renginde yarı saydam (`region_fill_alpha` 0,5; 0,16–0,3 neredeyse
  görünmüyordu). Aç/kapa `Ambience.regions_shown/set_regions_shown` (`user://settings.cfg [display] map_regions`),
  EventBus `map_regions_toggled`.
- **Harita kutusu** `MapBox` (`scripts/ui/widgets/map_box.gd`, `hud.tscn` sağ üstte, yalnızca Harita görünümünde):
  "Sınırlar" düğmesi ve çevrimiçi dünyada oyuncular listesi (sen, takım arkadaşların, rakipler; haritadaki renkte, takım
  kısaltması, ipucunda ilişki, medeniyet, köy sayısı, başkent); tıklayınca kamera başkente gider ve kare seçilir.
  Ayrı pencerede 2'ye 2 + 3 yapay zekâyla çizilip denetlendi.

### 4.48 Oyun öncesi lobi (Görkem'in isteği ve kararları, 2026-12-12; örnek bir MOBA oyununun özel oyun lobisi)
- **Kararlar (Görkem):** "Oyun kur" ile kurulan yeni dünya önce **lobi**: bağlanan herkes Takım 1 / Takım 2
  sütunlarında görünür (ya da "Herkes tek" listesi); her oyuncu kendi takımını ve medeniyetini seçer; **kurucu**
  (ilk giren) düzeni, hızı ve haritayı değiştirir, oyuncuları taşır, **YZ oyuncu ekler/çıkarır** (yalnızca test
  araçları açıkken; tek tür) ve **"Oyunu başlat"** der: dünya o anda kurulur, herkes aynı anda ve takım arkadaşlarının
  yanında başlar. Takımlar eşit olmak zorunda değil; başladıktan sonra gelen davetli boş yere katılır.
- Takım modu `teams` (`teams.json`, `team_size` 0 = haritanın en fazla oyuncusu ÷ takım sayısı: 25×25'te takım başına
  3, 51×51'de 6; `TeamsDef.layout`, `Alliances.mode` çözülmüş boyu verir). Eski `2v2`/`3v3` modları duruyor (sunucu
  `--teams`, testler).
- Sunucu: `ServerLobby` (`scripts/server/server_lobby.gd`, ağdan bağımsız: `join`, `leave` (kurucu kalır), `apply`
  (`set_team`, `set_civ`, `add_bot`, `remove`, `move`, `settings`; `FAIL_*`), `view` (kurucuya kullanılmamış davet
  kodları), `start` → dünya: önce kurucu `create_new`, sonra sırayla oyuncular ve `Bots.add_bot`). `ServerCore`:
  `enable_lobby()` (`ServerMain --lobby`; `HostPanel` yeni dünyada `--new-world --lobby` verir), dünya yokken hello →
  `_lobby_hello` (davetle hesap açılır, oyuncusu 0; ya da `ServerAccounts.verify`), mesaj `lobby_cmd` (kurucu
  `start` → `_start_lobby`: hesaplar oyuncularına bağlanır `set_player_id`, lobidekilere welcome + görüntü),
  `{"t": "lobby"}` herkese her değişiklikte, `lobby_error`; `on_disconnect` artık giden mesaj döndürür (lobiden çıkan).
  Oyuncusu olmayan hesap dünya kurulduktan sonra girerse boş yere katılır. `info` lobideyse `lobby: true`. Lobisiz
  sunucu (`Sunucu_Baslat.bat`) eskisi gibi ilk kayıtta dünyayı kurar.
- İstemci: `GameState.lobby_state`, `lobby_command(cmd, args)`, EventBus `lobby_changed`, `net_status` yeni durumlar
  `lobby` (açılış ekranı kapanır) ve `left` (lobiden ayrılınca açılış ekranı döner). `LobbyScreen`
  (`scripts/ui/lobby_screen.gd`, HUD'un son çocuğu): düzen/hız/harita (kurucu), iki takım sütunu (amblem, ad, ★
  kurucu, "(sen)", medeniyet seçici, kurucuya "→ Takım N" ve yapay zekâda "×"; boş yerler; "Bu takıma geç", "YZ
  oyuncu ekle"), kurucuya davet kodları ve bu bilgisayarın adresleri (kopyala), "Lobiden ayrıl", "OYUNU BAŞLAT".
  `HostPanel` yeni dünyada düzen/hız/harita/medeniyet sormaz (lobide), yapay zekâ satırı yalnızca "Devam ettir"de;
  katılma formundaki `TeamPicker` lobideyse "takımını lobide seçeceksin" der. Hata metinleri `UiText.lobby_error`.
- Testler `tests/test_lobby.gd`; ağ denemesi `tools/net_lobby_smoke.gd` (`-- ws://… KOD1 KOD2`, sunucu `--lobby
  --invite 2`). Lobi sunucu yeniden başlarsa kaybolur (hesaplar kalır, yeniden girenler lobiye döner).
- **Davet kodu kalktı (2026-12-13 gece; `cok_oyunculu.md` sonu):** lobiye bilinmeyen adla gelen hesap açar, `view`
  artık `codes` göndermez; kurucu yalnızca bu bilgisayarın adreslerini görür.

### 4.50 Ortak saldırı (Görkem'in isteği ve kararları, 2026-12-14; uygulandı; tasarım `docs/TASARIM_ORTAK_SALDIRI.md`)
- **Kararlar:** takım arkadaşları ordularını haritada boş bir karedeki kampta toplar (açan seçer, oyun önerir), açan
  elle "Saldır" der, hepsi tek ordu olarak yürür ve tek savaş yapar; yalnızca rakip oyuncu köyleri; ganimet taşıma
  payına göre; kahraman ve hükümdar katılır, bonusları kendi grubuna. Rakipler kampı görür (hedefi değil) ve
  saldırabilir. Tasarım §2'deki önerilen ayrıntılar (24 oyun saatlik kamp, geç kalan evine döner, fetih Subaşı'sı sağ
  kalanlardan en çok güç katana, tek açık ortak saldırı, kampa saldırıda Sur/Hamam yok) Görkem'in "başla"sıyla uygulandı.
- **Çekirdek** `core/JointAttacks` (+ `JointAttack`, `JointGroup`): dünyada `s.joint_attacks` (toplanan kamp ya da
  yürüyen ordu; açan, hedef köy, kamp, `expires_time`, `march_start/end`, gruplar `{owner, from_village, troops, hero,
  rulers}`). Açma `check_open`/`open` (takım: `has_team` = çevrimiçi ve en az iki kişilik takım; hedef `Pvp.target_village`,
  takım dışı, korumasız; kamp `is_camp_free` = `Villages.is_free_tile` + başka kamp yok, hedefe en az
  `teams.json › joint_attack.min_distance`; açanın tek ortak saldırısı), `suggest_camp` (takımın her oyuncusunun hedefe
  en yakın köyünden kampa + kamptan hedefe yolun en uzunu en kısa). Katılma `Expedition.TYPE_JOIN` (`target_id` ortak
  saldırı; `check_join`: Göçer olmaz, hedef başkentse Subaşı olmaz; hükümdarlar `_check_rulers`'ta başkentten),
  varış `arrive_join` (grup birleşir; kamp yoksa/yürüyorsa geri döner). `launch` (yalnızca açan; kampa yürüyen
  katılma seferleri `Expeditions.turn_back`; yürüyüş en yavaş grubun `_travel`'ı, sahibinin bağlamında), `cancel`,
  `recall`, `tick` (dağılma: `joint_expired`; varış `_resolve`). **Savaş** savunanın bağlamında `Raids.defend`: birim
  çarpanı = Σ adet × (donanım × (1 + kahraman bonusu + Fatih/Traianus)) / Σ adet, kahramanların saldırısı toplanır,
  taşıma çarpanı kapasite ağırlıklı; kayıp her gruba aynı oran, iyileşme sahibinin Hamam'ı, ganimet `_split_loot`
  (sağ kalanların taşıma kapasitesi payı; artan en çok taşıyana), puan ve kahraman deneyimi saldırı gücü payıyla;
  fetih `Pvp._reduce_loyalty` Subaşı'sı sağ kalan en güçlü grubun sahibinin bağlamında. Raporlar: her katılımcıya
  `REPORT_ATTACK` (kendi grubu + `"joint": {id, owner_name, camp, groups: [{owner, owner_name, troops, losses, loot,
  hero}]}`), savunana `"joint"`lu savunma raporu (destek/takım kopyalarıyla). **Kampa saldırı** `attack_camp`
  (yağma: kamptakiler birlikte savunur, ganimet yok, kahramanlar savaşmaz, askersiz grup düşer — hükümdarı da —,
  askersiz kamp dağılır; kamptakilere `camp_defense` savunma raporu; keşif: kamptaki keşifçiler karşılar).
- **Bağlantılar:** `Hero.is_away` ve `Rulers.marching` gruplara bakar; `Economy.army_upkeep` kamptakilerin ve yürüyen
  grupların tahılını çıktığı köye yazar; `Pvp.incoming` yürüyen ortak orduyu ekler (`joint: true`); `Pvp.on_sent`:
  katılma seferi korumayı bitirir; `Pvp.conquer` gruplarını başkente bağlar; `Simulation.EVENT_JOINT_ATTACK` (dünya
  olayı; sonuçta "player"). Kayıt **v44** (`joint_attacks`; sefer türü `join` okumada tanınır). İstemcide (`s.remote`)
  hiçbir şey çözülmez.
- **Komutlar** `open_joint_attack {target_x, target_y, camp_x, camp_y}`, `launch_joint_attack`, `cancel_joint_attack`,
  `recall_joint_group` (`{joint_id}`); katılma `send` türü `join`; hepsi `AFFECTS_OTHERS`. **Görüntü** (`ViewBuilder`):
  takımın ortak saldırıları tam; rakibin toplanan kampı `hidden: true`, hedef 0, birlikler boş (okumada korunur);
  rakibin yürüyen ordusu yalnızca yaklaşan ordu.
- **Arayüz:** `JointBox` (seçim paneli): rakip köyde "Ortak saldırı aç · kamp (x|y)" ve "Kampı haritadan seç" (statik
  `picking` kipi; boş karede "Kampı burada kur" / "Vazgeç"); kamp karesinde açan, hedef, durum, kamptakiler, kamptan
  hedefe yürüyüş, yoldaki katılımlarım, "Saldır!" (AccentButton), "İptal et", "Birliklerimi geri çağır"; rakip kampı.
  `SendTroops.set_join` ("Kampa gönder"). Harita (`map_view`): kampta sancak + üç çadır (`_add_tents`), takımın
  yürüyen ordusu kamptan hedefe. Sağ panel: ORTAK SALDIRILAR (kamp/ordu, geri sayım, Göster), ORTAK SALDIRIDAKİ
  BİRLİKLERİM (Geri çağır). Raporlar: "Ortak saldırı: …" başlığı, diğer grupların "Ortak" tarafları ve ganimet payı;
  kampa saldırı raporları. Bildirim: takım arkadaşı ortak saldırı açtı / yürüttü (`_notify_joint_changes`).
- **Testler** `tests/test_joint_attacks.gd` (açma/katılma denetimleri, birleşik savaş ve bölüşüm, geç kalan, dağılma,
  iptal/geri çağırma, tüketim ve kahraman, kampa saldırı ve keşif, fetih, kayıt, komutlar ve görüntü). Ağ denemesi
  `tools/net_joint_smoke.gd` (`prepare <klasör>` → sunucu `--data <klasör>` → `run ws://…`), gerçek sunucuda geçti.
  Ekran görüntüleriyle (ayrı APPDATA) rakip köy, kamp, yürüyüş ve raporlar denetlendi.
- **Açık:** yapay zekâ oyuncular ortak saldırı açmaz ve katılmaz (sonraki adım); kampa yürüyen rakip saldırısı için
  kamptakilere uyarı yok.
- **Yapay zekâ oyuncular test araçlarından bağımsız (Görkem, 2026-12-15: "çevrimiçi oyunu test etmek için oyun
  kurdum, yapay zekâ ekleyemiyorum"):** lobide kurucu "YZ oyuncu ekle"yi her zaman görür (`ServerLobby` `add_bot`
  artık `balance.test_tools` istemez, `bots_allowed` hep true); "Oyun kur"da kayıtlı dünyaya devam ederken yapay zekâ
  satırı da her zaman (`HostPanel._refresh_bots_row`). "Tüm hammaddeleri doldur" yine yalnızca test araçlarıyla.
  Başlamış bir dünyaya yapay zekâ, sunucu "Kayıtlı dünyaya devam" ile yeniden açılırken eklenir.

### Takım raporları (Görkem, 2026-12-15)

- Raporlar › **Takım** sekmesi (yalnızca çevrimiçi ve takım arkadaşı varken): takım arkadaşlarının saldırı ve savunma
  raporları (paylaşılan kopyalar hariç), en yenisi başta, en çok 40; satırda ve ayrıntıda raporun sahibi.
  `core/TeamReports.collect(s, player_id)`; sunucu görüntüye `team_reports` koyar (ViewBuilder), istemci
  `s.team_reports_view`'dan okur (kayda yazılmaz); değişince `reports_changed`. Test `test_battles.gd ›
  test_team_reports_show_teammates_attacks_and_defenses`.
- **Düzeltme (Görkem, 2026-12-15: "takım raporları yanlış"):** ayrıntı ekranı takım arkadaşının raporunu sanki
  bakan oyuncununmuş gibi yazıyordu (saldıran tarafta bakanın adı, başlıkta "köyün", "Sana tabi oldu", "senin
  köyün"). Artık `team_owner_name` varsa: kendi tarafı ve kasaba başlığı raporun sahibiyle (`ReportsPage._owner_name`),
  ortak saldırıda atlanan grup sahibininki, savunma başlığı "X saldırısı: Onur, Söğüt köyü"
  (`UiText.report_title`), fetih notu üçüncü kişiyle (`UiText._team_conquest_note`), ilhak ve tabiiyet satırları
  sahibin adıyla. Test `test_battles.gd › test_team_report_titles_name_the_teammate`.
- **Tekrar eden kopyalar kalktı (Görkem, 2026-12-15):** takım arkadaşının oyuncu saldırısına karşı savunması hem
  kendi raporlarına düşen `ally_copy` kopyasıyla hem Takım sekmesinde görünüyordu. `Alliances.share_report`
  kaldırıldı (Pvp, Battles, JointAttacks artık çağırmıyor); savunma yalnızca Takım sekmesinde. Desteğinin katıldığı
  savunma da Takım'da gösterilmez (`TeamReports._has_support_of`; destek kopyası zaten kendi raporlarında). "Takım
  arkadaşın X: Y, Z köyüne saldırdı" bildirimi artık görüntüdeki yeni takım savunma raporundan
  (`GameState._notify_team_reports`). Eski kayıtlardaki `ally_copy` raporları eskisi gibi gösterilir. Test
  `test_alliance_victory.gd › test_attack_on_ally_reports_to_members_once`.

### YZ oyuncuların gelişmesi ve saldırıları (Görkem'in 3'e 3 + 5 YZ denemesi, 2026-12-21)
- **Bildirim:** "YZ beylikler çok yavaş gelişiyor" (14. günde nüfus 43–50, Görkem 686), "YZ'lerin saldırı puanları
  sıfır, beyliklerin savunma puanları sıfır".
- **Yavaş gelişme:** valinin odak eğitimi gelirin tamamını askere veriyordu (bütçe oyun hızıyla şişiyordu ve zayıf köyde
  her saat gelirinden pahalı bir birlik); düzeltme ve ölçüm `vali.md` sonunda.
- **Kayıp saldırılar:** YZ'ler askersiz ama kahramanlı köye (Selim) 2–4 askerle defalarca saldırıp kaybediyordu:
  `Bots.estimate_defense` evdeki kahramanı saymıyordu. Artık `Raids.defend`'deki gibi kahramanın savunması ve
  savunma bonusu (`Hero.defends_raid`). Test `test_bots.gd › test_bot_counts_defending_hero`.
- **Beyliklerin savunma puanı 0:** doğru; o dünyada kimse beyliğe saldırmamıştı (yalnızca Görkem bir keşif). Saldırı
  puanlarının azlığı: beylik orduları dünya genelinde tek sıraya bağlıydı (`rakipler.md` sonu).
- YZ'ler hâlâ insan oyuncunun gerisindeydi; hızlandırma aşağıda.

### YZ zorluğu lobide, YZ'ler görev ödüllerini alır (Görkem'in seçimi, 2026-12-21)
- **Ölçüm** (Görkem'in dünyasının kopyası, 8 oyun günü, 5 YZ'nin ortalama nüfusu ~79'dan): şimdiki 178; görev ödülleri
  239 (YZ'ler hiç görev ödülü almıyordu, Görkem 14. günde 134 almıştı); maceraya gitmek 181 (etkisiz); üretim +%50 261;
  görev ödülleri + üretim +%50 334. Görkem: "lobide zorluk seçilsin" (görev ödülleri + zorluğa göre üretim).
- **Kod:** `bots.json › difficulties` (Kolay ×1, Normal ×1,5, Zor ×2; `production`) ve `default_difficulty` normal
  (`BotsDef.difficulty/has_difficulty`). Dünyada `GameStateData.bot_difficulty` ("" = varsayılan; **kayıt v61**, eskilerde
  yok → Normal). `Bots.production_factor` yalnızca YZ oyuncunun arazi üretimini çarpar
  (`Economy.field_production_per_hour`; insanınki değişmez). `Bots._claim_quests`: her karar anında biten görevlerin
  ödülünü başkente alır. Lobi: `ServerLobby.bot_difficulty`, `settings {bot_difficulty}` (yalnızca kurucu, bilinmeyen
  zorluk `FAIL_BAD`), görüntüde `bot_difficulty`, başlarken dünyaya yazılır; `LobbyScreen` "YZ ZORLUĞU" satırı (ipucunda
  üretim çarpanı). Lobisiz sunucuda ve eski dünyada varsayılan.
- Aynı dünyada yeni kodla (Normal) 8 günde ortalama nüfus 329. Testler `test_bots.gd ›
  test_difficulty_multiplies_bot_production_only`, `test_bot_claims_completed_quests`, `test_lobby.gd ›
  test_host_sets_bot_difficulty`.

### YZ köy kurar, kahramanı savunur, baskın yok, destek geri döner (Görkem'in kararları, 2026-12-22)
- QA denemesinden (`cok_oyunculu.md` sonu): `Bots._settle` (Göçmenle köy, `bots.json › settle`), `_setup_player`
  (kahraman savunur ve dirilir; YZ diriltmede altın ödemez, `Hero.revive_gold`; eşkıya baskını kapalı), `_support` köyün kendi savunmasının yettiği yağmaya gitmez,
  `_recall_supports` saldırı kalmayınca geri çağırır; yağma ordusu yalnızca saldırısı savunmasından yüksek birimlerden
  ve sağ kalan çıkaracak büyüklükte (`AutoRaid.army_for(..., need_survivors)`). Takımlı oyunda takım arkadaşları aynı
  bölgede başlar (`Rivals._team_anchors`). Testler `test_bots.gd` sonu.
