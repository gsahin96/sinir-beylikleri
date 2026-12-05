# Teknik tasarım: çok oyunculu sunucu (oyun planı adım 7)

Durum: **onaylandı** (Onur, 2026-12-05: "Önerilerle yaz"). Kararlar §9'da. Sayılar öneridir; uygulanırken
`data/`'ya taşınır ve gerekirse Onur'a yeniden sunulur. Bu belge yol haritasıdır; kalıcı kurallar CLAUDE.md'ye
uygulandıkça yazılır.

## 1. Amaç ve kapsam

- Onur ve 2–6 arkadaşı **aynı dünyada**, **×2 hızda** (~15 gerçek gün) bir Zafer Puanı turu oynar.
- Oyun gerçek zamanlıdır: herkes istediği zaman girer çıkar; sunucu dünyayı sürekli ilerletir.
- İlk denemenin kapsamı: oyuncular arası keşif, yağma, takviye, **başkent dışı köy fethi**, başlangıç koruması.
- İlk denemede **yok**: ittifak/diplomasi, oyun içi sohbet (Discord), sıralama ödülleri, birden çok sunucu/dünya,
  mobil/web istemcisi (WebSocket ile ileride mümkün).

## 2. Bugünkü durum (neden mümkün, neden büyük iş)

**Elverişli olan:**
- Tüm kurallar `scripts/core/` içinde saf statik fonksiyonlar: `db: GameDb` ve `s: GameStateData` alır, Node'a ve
  arayüze bağlı değil. Aynı kod sunucuda değiştirilmeden çalışır.
- Arayüz durumu yalnızca **okur**, değişiklikleri `GameState.request_*` komutlarıyla ister (29 komut). Bu, ağ
  üzerinden komut göndermenin doğal sınırı.
- Zaman olay adımlı ve kare hızından bağımsız (`Simulation.advance`); çevrimdışı ilerleme ile canlı oyun aynı
  fonksiyon. Sunucu da aynısını yapar.
- Kayıt biçimi (`SaveCodec`, v19) sürümlü ve hoşgörülü: sunucunun kalıcılığı ve ağ anlık görüntüleri buna dayanır.
- Çoklu köyde denenmiş **bağlam** yöntemi (`s.village`): aynı yöntem oyuncu için de kullanılır.

**Büyük olan:**
- `GameStateData` **tek oyuncu** varsayar: kahraman, araştırma, görevler, raporlar, unvan, puanlar, işaretler,
  baskınlar doğrudan durumda.
- Harita oyuncunun başkentini (0,0) merkez sayar: obaların/vahaların seviyesi ve en yakın uzaklığı
  `World.distance(x, y)` (merkezden; `world.gd` üretimde), rakiplerin yerleşimi ve başlangıç seviyesi
  (`rivals.gd › generate`) merkezden uzaklıkla. Harita 15×15.
- Oyuncu köylerinde sadakat yok (yalnızca rakip beyliklerde, §4.22).

## 3. Mimari

```
            ┌─────────────── Sunucu (Godot --headless, yetkili) ────────────────┐
            │ ServerMain: döngü (Simulation.advance her ~0,25 sn), kalıcılık     │
            │ CommandHandler: komut → oyuncu bağlamı → core → sonuç              │
            │ ViewBuilder: oyuncuya özel anlık görüntü (görebildikleri)          │
            │ Accounts: davet kodu, ad, şifre karması                            │
            └──────────────▲───────────────────────────────┬─────────────────────┘
                 komut (JSON) │ WebSocket (wss/ws)          │ görüntü + olaylar (JSON)
            ┌──────────────┴───────────────────────────────▼─────────────────────┐
            │ İstemci (bugünkü oyun): GameState "çevrimiçi kip"                   │
            │   request_* → komutu sunucuya yollar (yerelde uygulamaz)            │
            │   gelen görüntü → GameStateData (SaveCodec ile) → EventBus          │
            │   arada yerel tahmin: Simulation.advance (geri sayımlar akıcı)      │
            └─────────────────────────────────────────────────────────────────────┘
```

- **Yetkili sunucu:** zaman, kaynaklar, savaşlar, rastgelelik ve kayıt yalnızca sunucuda. İstemcinin saati ve
  durumu güvenilmez sayılır → hile yapılamaz.
- **Aynı kod, iki kip:** tek oyunculu kip bugünkü gibi yerel kalır (komutlar yerelde uygulanır). Çevrimiçi kipte
  `GameState` aynı `request_*` arayüzüyle komutu sunucuya yollar; arayüz kodu değişmez.
- **Yerel tahmin:** istemci aldığı görüntüyü kendi `Simulation.advance`'ı ile ilerletir (kaynak sayaçları, geri
  sayımlar akar). Sunucudan gelen her görüntü tahmini düzeltir. Savaş sonuçları gibi olaylar yalnızca sunucudan
  gelir (istemci savaş çözmez: görünmeyen düşman verisi istemcide yok).
- **Bağlantı:** Godot `WebSocketPeer` (sunucu `TCPServer` + WebSocket). Mesajlar JSON. Seyrek ve küçük:
  komutlar, ~1 sn'de bir veya değişince görüntü, olay bildirimleri.
- **Kalıcılık:** dünya `SaveCodec` biçiminde (çok oyunculu sürüm) diske yazılır: her ~10 sn ve kapanışta; saatlik
  yedekler (`world.<zaman>.json`, son 48'i tutulur). Önce `.tmp` sonra yerine koyma (bugünkü gibi).

## 4. Durum modeli: dünya + oyuncular

Yeni sınıf **`PlayerState`** (`scripts/core/player_state.gd`); `GameStateData.players: Array[PlayerState]` +
**bağlam oyuncu** `player` (çoklu köydeki bağlam köyüyle aynı yöntem: bugünkü alanlar bağlam oyuncusuna yönlenen
özellikler olur, çekirdek ve arayüz kodu çok az değişir).

| Oyuncuya ait (`PlayerState`) | Dünyaya ait (`GameStateData`) |
|---|---|
| kimlik, ad, renk, hesap kimliği | harita tohumu, hız, `last`, kimlik sayacı |
| köyler (`villages`) ve bağlam köyü, etkin köy | yerler: obalar, vahalar, yapay zekâ beylikleri |
| birlik donanımı (`unit_levels`), araştırma | bölgeler, tur, tur sonucu |
| kahraman (`hero_*`), maceralar | yoldaki seferler (her biri sahibini bilir) |
| raporlar, görevler, işaretler, rehber | rakip saldırıları (`rival_attacks`; hedef oyuncu + köy) |
| unvan, saldırı/savunma puanı | eşkıya baskını zamanlayıcıları (oyuncu başına liste) |
| başlangıç koruması bitişi | |

- `Expedition` ve `MapSite.owner_village` sahiplik için oyuncu kimliği de taşır (`owner_player`).
- Köy kimlikleri dünyada tekil olur (bugün oyuncu içinde tekil) → `VillageState.id` dünya sayacından.
- `Simulation.advance`: köy olayları tüm oyuncuların tüm köylerinde (o oyuncu + o köy bağlamında); oyuncuya ait
  küresel olaylar (araştırma, kahraman, macera, baskın) oyuncu bağlamında; dünya olayları (rakipler, bölgeler,
  tur) dünyada. Olaylarda `player` (kimlik) alanı → sunucu bildirimi doğru oyuncuya yollar.
- **Tek oyunculu oyun = tek oyunculu dünya:** yerel kipte `players` tek elemanlıdır; bugünkü kayıtlar (v19)
  göçte tek oyuncuya taşınır (çoklu köydeki v11 → v12 göçü gibi).

## 5. Harita ve doğma

- **Boyut:** 25×25 (`world.json › radius: 12`). Prototip harita testi (15×15 fixture) tek oyunculu yapılandırma için
  korunur; çok oyunculu harita ayrı bir veri ayarıyla (`world.json` içinde mod veya ayrı `world_mp.json`).
- **Doğma yerleri:** oyuncu başkentleri merkezden eşit uzaklıkta bir halkada (yarıçap ~9), açılar eşit dağıtılır;
  boş (yer/göl olmayan) en yakın kareye. Ortada ve aralarda yapay zekâ beylikleri (6).
- **Seviyeler en yakın başkente göre:** obaların/vahaların seviyesi bugün merkezden uzaklıkla; çok oyunculuda
  en yakın oyuncu başkentine uzaklıkla (yakınlar zayıf, uzaklar güçlü — her oyuncu için adil).
- **Bölge değeri merkeze yakınlıkla:** çok oyunculuda harita merkezi kimsenin evi değil; oyun planındaki ilk fikir
  geri gelir: merkeze yakın bölge daha değerli (ör. günde 3 / 2 / 1 ZP). Tek oyunculuda bugünkü kural (başlangıç
  seviyesi) kalır. Kural veriden seçilir.
- Rakip beyliklerin büyümesi, saldırıları ve tabiiyet/fetih kuralları aynı; rakip ordusu **en yakın oyuncu köyüne**
  yürür (bugün en yakın kendi köyün).

## 6. Oyuncular arası kurallar

- **Keşif:** başka oyuncunun köyüne gözcü → birlikler, kaynaklar (Sığınak'ın üstü), Sur. Keşfedilmeden yalnızca
  ad, köy adı, nüfus (harita etiketi) görünür.
- **Yağma:** köy savunması bugünkü `Raids.defend` ile (köydeki birlikler + Sur + kahraman + Hamam + Sığınak);
  saldıran kazanırsa taşıyabildiği kadar ganimet. İki tarafa rapor; savaş puanları sıralamaya.
- **Takviye:** başka oyuncuya takviye ilk denemede **yok** (ittifak yokken anlamsız); kendi köylerine var.
- **Fetih:** oyuncu köylerinde `loyalty` (100, saatte +1 × hız; Konak ile hızlanabilir). Orduda Subaşı olan
  zaferde düşer; 0'da köy saldırana geçer (birlikler ölü, Konak ve Sur 1 düşer — §4.22 kararı). **Başkent
  fethedilemez.** Fethedilen köydeki ZP (bölge merkeziyse) de geçer. Köy hakkı (unvan) fetihte de geçerli.
- **Başlangıç koruması:** her oyuncu ilk **3 oyun günü** saldırıya kapalı (×2'de 1,5 gerçek gün); koruma
  bitmeden kendisi başka oyuncuya saldırırsa koruması biter. Yapay zekâ beylikleri de korumalı oyuncuya saldırmaz.
- **Eşkıya baskınları:** oyuncu başına (bugünkü gibi), oyun saatiyle.
- **Sıralama:** oyuncular + yapay zekâ beylikleri (bugünkü dört kategori).

## 7. Sunucu

- `scenes/server.tscn` + `scripts/server/` (oyun içine alınmaz; ayrı dışa aktarma ön ayarı veya
  `godot --headless --path . -- --server`). Bileşenler:
  - `ServerMain`: yükleme/kalıcılık, `Simulation.advance` döngüsü, olayları oyunculara dağıtma.
  - `NetServer`: WebSocket bağlantıları, oturumlar, mesaj çerçeveleme, hız sınırı.
  - `Accounts`: `accounts.json` (ad, şifre karması = SHA-256 + tuz, davet kodu kullanıldı mı). Davet kodlarını
    sunucu sahibi üretir (`--invite 5`). Oturum anahtarı girişte verilir; yeniden bağlanınca kullanılır.
  - `CommandHandler`: `{cmd, args}` → oyuncu bağlamı → bugünkü `GameState.request_*` mantığının çekirdek karşılığı
    → `{ok, code}`. Komut listesi ve doğrulama tek yerde; istemcinin her girdisi doğrulanır.
  - `ViewBuilder`: oyuncuya özel görüntü: kendi oyuncu durumu tam; dünyadan herkese açık olanlar (harita, yerlerin
    türü/seviyesi, bölgeler, tur, sıralama), diğer oyuncuların köyleri yalnızca ad/konum/nüfus; keşif bilgisi
    oyuncunun kendi raporlarında. İlk sürüm tam görüntüyü ~1 sn'de bir ve değişince yollar (küçük dünya, birkaç
    oyuncu: yeterli). Gerekirse sonra fark (delta) gönderimi.
- **Saat:** sunucu `Time.get_unix_time_from_system()`; istemci girişte saat farkını öğrenir (yerel tahmin için).
- **Tek oyunculu kodun yeniden kullanımı:** `GameState`'teki komut gövdeleri `scripts/core/commands.gd`'ye
  (saf, `db, s, player_id, args`) taşınır; yerel `GameState` ve sunucu aynı fonksiyonları çağırır. Bildirim
  metinleri (Türkçe) istemcide `UiText` ile kalır; sunucu kod ve veri yollar.

## 8. Yayına alma

- **İlk deneme:** sunucu Onur'un bilgisayarında, arkadaşlar **Tailscale** (veya ZeroTier) ağıyla bağlanır: ücretsiz,
  port açmak gerekmez; Onur'un bilgisayarı açık kalmalı.
- **Sürekli açık sunucu:** küçük bir Linux VPS (ayda ~5 €; para kararı Onur'da), Godot headless Linux sürümü,
  `systemd` ile otomatik başlatma, gece yedekleri. TLS için Caddy ters vekil (wss).
- **İstemci dağıtımı:** Windows dışa aktarımı (Godot dışa aktarma şablonları indirilmeli — indirme Onur'un izniyle).
  Açılış ekranına "Çevrimiçi oyna" (sunucu adresi, ad, şifre / davet kodu) eklenir; "Tek oyunculu" kalır.
- `balance.test_tools` çok oyunculu sunucuda her zaman kapalı (sunucu yapılandırması zorlar).

## 9. Kararlar (Onur, 2026-12-05)

1. 2–6 oyuncu, 6 yapay zekâ beyliği, ~25×25 harita.
2. Sunucu: ilk deneme Onur'un bilgisayarı + Tailscale/ZeroTier; sürekli açık sunucu için küçük VPS (ödeme kararı
   Onur'da, sonra).
3. Giriş: davet kodu → ad + şifre (sunucuda karma).
4. Oyuncular arası ilk kapsam: keşif, yağma, başkent dışı fetih, başlangıç koruması. İttifak/diplomasi ve oyun içi
   sohbet yok (Discord).
5. Yapay zekâ beylikleri kalır (bölge merkezlerini başta onlar tutar).
6. Başlangıç koruması 3 oyun günü. Sunucu hızı ×2.

## 10. Uygulama adımları (her biri çalışır halde, ayrı commit)

1. ✅ **Durum ayrımı** (2026-12-05; CLAUDE.md §4.28): `PlayerState`, bağlam oyuncu, `players`; `Simulation` tüm oyuncular; kayıt **v20** (v19 → tek
   oyuncu). Tek oyunculu oyun aynen çalışır; testler bağlam oyuncusuyla geçer. (En büyük adım; çoklu köy adım 1 gibi.)
2. ✅ **Komut katmanı** (2026-12-05; CLAUDE.md §4.28): `core/Commands` (saf); `GameState` komutları ona taşınır; sonuç kodları + olaylar. Davranış
   değişmez.
3. ✅ **Sunucu çekirdeği (yerel ağda)** (2026-12-05; CLAUDE.md §4.28, kullanım `docs/SUNUCU.md`): `scripts/server/`, kalıcılık, hesaplar, WebSocket, komutlar, görüntü; istemcide
   çevrimiçi kip ve açılış ekranında "Çevrimiçi oyna". Aynı bilgisayarda iki istemciyle uçtan uca deneme.
4. ✅ **Oyuncular arası kurallar** (2026-12-05; alt adımlar ve kararlar CLAUDE.md §4.28: 4a büyük harita, 4b haritada
   oyuncular, 4c keşif/yağma + koruma, 4d fetih, 4e uçtan uca deneme; kayıt v21–v23): büyük harita ve doğma yerleri, en yakın başkente göre seviyeler, merkeze yakın bölge
   değeri, oyuncu köylerinde sadakat ve fetih, başlangıç koruması, oyuncu keşfi/yağması ve raporları, sıralamada
   oyuncular.
5. **Yayına alma ve ilk deneme** (hazırlık ✅ 2026-12-05: `--server` ile aynı exe sunucu, dışa aktarma ön ayarı,
   sunucu yönetimi, `docs/SUNUCU.md`; kalan: dışa aktarma şablonları + exe + deneme): Windows dışa aktarımı, Tailscale ile kurulum notları (`docs/SUNUCU.md`), sunucu
   yönetimi (davet kodu, yedek), arkadaşlarla deneme → geri bildirim.
