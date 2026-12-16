extends Node
## Oyun genelindeki sinyaller. Durum (GameState) değişince burada yayın yapılır,
## arayüz ve sahneler bu sinyalleri dinleyerek kendini günceller.
## Burada mantık yoktur; yalnızca sinyal tanımları durur.

@warning_ignore_start("unused_signal")

## Kayıt yüklendi veya yeni oyun kuruldu; her şey baştan çizilmeli.
signal state_loaded

## Simülasyon ilerledi (GameClock her adımda yayınlar). `now` Unix zaman damgasıdır.
signal simulation_advanced(now: float)

## Kaynak miktarları veya kapasiteleri değişti.
signal resources_changed

## Bir inşaat başladı, bitti veya iptal edildi.
signal construction_changed

## Bir kaynak alanının seviyesi değişti.
signal field_level_changed(index: int, level: int)

## Bir binanın seviyesi değişti.
signal building_level_changed(building_id: String, level: int)

## Köydeki birlik sayıları değişti (teslim, ileride kayıp/sefer).
signal troops_changed

## Eğitim kuyruğu değişti (sipariş eklendi veya bitti).
signal training_changed

## Donanım araştırması başladı, bitti veya iptal edildi (birlik seviyeleri değişmiş olabilir).
signal research_changed

## Medrese araştırma ağacı değişti (araştırma başladı, bitti, iptal edildi).
signal tree_changed
## Bir köyün ibadethane güçlendirmeleri değişti (araştırma başladı, bitti, iptal edildi; Blessings).
signal blessings_changed
## Hükümdar veya Saraydaki hükümdar eğitimi değişti (Rulers).
signal ruler_changed

## Kahraman değişti (deneyim, puan, can, ölüm, diriltme, ad, sefere çıkma/dönme).
signal hero_changed

## Haritadaki maceralar değişti (çıktı, kayboldu, tamamlandı).
signal adventures_changed

## Vali atandı/görevden alındı veya sırası değişti.
signal governor_changed

## Yoldaki seferler değişti (gönderildi, vardı, döndü).
signal moves_changed
## Ortak saldırılar değişti (açıldı, gruba katıldı, yürüdü, dağıldı; bkz. JointAttacks).
signal joint_attacks_changed
## Turlu savaşlar değişti (açıldı, tur oynandı, katılan/çekilen oldu, bitti; Battles).
signal battles_changed
## Raporlar sayfasını belirli bir raporla açar (seçim panelindeki "Raporlar" bölümü).
signal report_requested(report_id: int)
## Görüntü ayarı değişti (defter görünümü, haritada parşömen; UiSkin).
signal display_changed
## Çarşı ilanları veya satış defteri değişti (Bazaar).
signal bazaar_changed

## Harita yerleri değişti (keşif bilgisi, savaş, ilhak).
signal sites_changed

## Raporlar değişti (yeni rapor veya okundu).
signal reports_changed

## Baskın zamanlayıcısı değişti (baskın oldu, açıldı/kapandı).
signal raid_changed

## Görev ödülü alındı.
signal quests_changed

## Köyün adı değişti.
signal village_renamed
## Köy kuruldu/fethedildi/kaybedildi (köy listesi değişti).
signal villages_changed
## Etkin köy değişti (arayüz ve görünümler yeniden kurulur).
signal active_village_changed

## Tur bitti (Zafer Puanı donar, sonuç s.round_result'ta).
signal round_ended

## Çevrimiçi bağlantı durumu: "connecting", "lobby" (oyun öncesi lobide), "online", "error" (detail: hata kodu),
## "closed" (detail: neden).
signal net_status(state: String, detail: String)
## Oyun öncesi lobinin durumu geldi (ServerLobby.view; LobbyScreen).
signal lobby_changed(state: Dictionary)

## Rehber kartı gösterildi/gizlendi.
signal guide_changed

## Başlangıç koruması bitti (çok oyunculu; oyuncu başka bir oyuncuya saldırdı).
signal protection_changed
## Takımlar değişti (bir oyuncu takıma katıldı; bkz. Alliances).
signal alliances_changed

## Oyuncu yeni bir unvan aldı (köy hakkı ve kilitler değişmiş olabilir).
signal title_changed

## Oyun hızı değişti.
signal game_speed_changed(speed: int)

## Görünümlerde seçim değişti. `kind`: "building", "field", "tile" (id "x,y"),
## seçim kalktıysa "". `id`: seçilenin kimliği.
signal selection_changed(kind: String, id: String)

## Arayüz bir seçim yapılmasını istiyor (ör. panelin kapat düğmesi: kind "" = seçimi kaldır).
## İlgili görünüm seçimi yapar ve selection_changed yayınlar.
signal selection_requested(kind: String, id: String)

## Arayüz bir sekmeye geçilmesini istiyor: 3B görünüm ("fields", "village", "map") veya
## arayüz sayfası ("army"). "" son 3B görünüme döner (sayfayı kapatır).
signal view_requested(view_id: String)

## Genel Bakış sayfasının bir kaydı açılsın: kind "unit" / "building" (id kimlik) veya "" (ana sayfa).
signal overview_requested(kind: String, id: String)

## Etkin sekme değişti (3B görünüm veya sayfa kimliği).
signal view_changed(view_id: String)

## Bir ses çalınsın (Sound autoload'u dinler; kimlikler AudioDef.SOUND_IDS, dosyalar data/audio.json).
signal sound_requested(sound_id: String)

## Ortam efektleri (duman, rüzgâr, uçuşan yapraklar) açıldı/kapandı (Ambience; Ayarlar › Görüntü).
signal ambient_effects_changed(enabled: bool)
## Haritada bölge sınırları ve boyaması açıldı/kapandı (Ambience.set_regions_shown).
signal map_regions_toggled(shown: bool)

## Yeni oyun kurulum ekranı açılsın (açılış ekranı dinler: mod, hız, harita seçilir).
signal new_game_setup_requested()
## Oyundan anasayfaya dönülsün (üst çubuktaki "Anasayfa"; açılış ekranı dinler).
signal home_requested()

## Anasayfadan oyuna "Devam et" ile dönüldü (oyunun saati, sesleri ve sahnesi sürer).
@warning_ignore("unused_signal")
signal home_closed()
## Oyun durduruldu / devam etti (bkz. Pause).
signal pause_changed(paused: bool)

## Kaynak kazanıldı (görev ödülü): arayüz simgeleri fareden üst çubuğun kaynak kutularına uçurur (FxLayer).
## `gained`: kaynak kimliği → etkin köye gerçekten eklenen miktar (depoya sığan).
signal resources_gained(gained: Dictionary)

## Ekrandaki bir inşaat bitti ve nüfus arttı: FxLayer nüfus simgelerini binanın üstünden (`world_position`, etkin
## 3B görünümün kamerasıyla ekrana çevrilir) üst çubuktaki Nüfus yazısına uçurur.
signal population_gained(amount: float, world_position: Vector3)

## Mevsim değişti (Seasons; üretim ve yolculuk etkileri, görüntü).
signal season_changed(season_id: String)

## Oyuncunun köyünde bir savunma savaşı sonuçlandı (eşkıya baskını, rakip ya da oyuncu saldırısı): ekran sarsılır,
## yenilgide kızıl, zaferde altın bir an parlar (FxLayer).
signal defense_fought(won: bool)

## Oyuncuya kısa süreli bir bildirim gösterilmesi istendi.
## `kind`: "info", "success", "warning", "error"
signal notification_posted(text: String, kind: String)

@warning_ignore_restore("unused_signal")

## Oyun açılınca çevrimdışı geçen sürede olanların özeti hazır (AwaySummary.build; "Sen yokken" penceresi).
@warning_ignore("unused_signal")
signal away_summary_ready(summary: Dictionary)
