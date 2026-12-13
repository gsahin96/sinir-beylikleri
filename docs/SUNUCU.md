# Sınır Beylikleri — Sunucu kılavuzu (çok oyunculu deneme)

Bu belge oyunun arkadaşlara nasıl verileceğini, sunucunun nasıl çalıştırılıp yönetileceğini ve arkadaşların nasıl
bağlanacağını anlatır. Teknik tasarım: `docs/TASARIM_COK_OYUNCULU.md`. Durum: **adım 4 tamamlandı** (büyük harita,
oyuncular arası keşif, yağma, fetih ve başlangıç koruması); **adım 5 yayına alma** sürüyor (bu belge).

## 0. İlk deneme için yapılacaklar listesi

1. Kendi denemen bitince `data/balance.json › test_tools` değerini `false` yap (çevrimiçide test araçları zaten
   kapalı, ama arkadaşların tek oyunculuda da görmesin).
2. Oyunu dışa aktar (§1) ve klasörü arkadaşlarına ver. **Herkes aynı dışa aktarmayı kullanmalı**: kod veya `data/`
   değişirse yeniden dışa aktar ve yeniden dağıt (farklı sürüm "Oyunun sürümü / verisi sunucununkiyle uyuşmuyor"
   hatası verir).
3. Tailscale kur ve arkadaşlarını ağına davet et (§3).
4. Eski deneme dünyası varsa sunucu klasöründeki `world.json`'ı sil (§4), sunucuyu başlat (§2), adresini
   arkadaşlarına ilet (davet kodu yok, 2026-12-13).
5. Arkadaşlar "Çevrimiçi oyna" ile bağlanır (§3). İlk katılan dünyayı kurar.

## 1. Oyunu dışa aktarmak (Windows)

Proje bir dışa aktarma ön ayarı içerir (`export_presets.cfg` › "Windows Desktop"): testler, araçlar, belgeler ve
prototip pakete girmez; `data/*.json` girer; çıktı `build/windows/SinirBeylikleri.exe` (+ `.pck` ve konsol sürümü
`SinirBeylikleri.console.exe`; `build/` git'e girmez).

1. Şablonlar bu bilgisayarda kurulu (4.7.2, `%APPDATA%\Godot\export_templates\4.7.2.stable`; 2026-12-05'te resmi
   sürümden indirildi, SHA-512 doğrulandı). Başka bir bilgisayarda: **Editor › Manage Export Templates › Download and
   Install** (≈1,3 GB, yalnızca ilk sefer).
2. **Project › Export… › Windows Desktop › Export Project…** (Debug işaretini kaldır) → `build/windows/`.
   Komut satırından: `godot --headless --path . --export-release "Windows Desktop" build/windows/SinirBeylikleri.exe`
3. Paketle: `python tools/paketle.py X.Y.Z` → `build/SinirBeylikleri_vX.Y.Z.zip` (exe, konsol exe, pck + `dist/`
   klasöründekiler: `OKUBENI.txt` oyuncu kılavuzu, `Sunucu_Baslat.bat` çift tıkla sunucu (davet kodu sorar),
   `Sunucu_Sifre_Sifirla.bat`; metinler Windows için CRLF). Oyuncuya yönelik her şey `dist/OKUBENI.txt`'de: kurulum,
   tek oyunculu, Görkem'in sunucusu, **Görkem yokken kendi sunucusunu açma**, tek bilgisayarda deneme, sorunlar.
   Bat dosyaları exe'yi tam yoluyla (`%~dp0`) çağırır (bazı bilgisayarlarda cmd geçerli klasörde aramıyor) ve soruları
   bilgisayarın kendi kod sayfasında sorar (Türkçe yazılar UTF-8).
4. `data/` değişince (ör. `test_tools: false`) veri parmak izi değişir: yeniden dışa aktar, sunucuyu da yeni exe'yle
   aç, herkese yeni zip'i ver.
5. **GitHub'dan dağıtım:** depo https://github.com/gsahin96/sinir-beylikleri (herkese açık). Arkadaşların son sürümü
   https://github.com/gsahin96/sinir-beylikleri/releases/latest adresinden hesapsız indirir. Yeni sürüm (ör. v0.2.0):
   `git push`, sonra
   `gh release create vX.Y.Z build/SinirBeylikleri_vX.Y.Z.zip --title "vX.Y.Z" --notes "…"`.

Not: şablonsuz yalnızca paket (`.pck`) üretilebilir; geliştirme denemesi için:
`godot --headless --path . --export-pack "Windows Desktop" <klasör>/SinirBeylikleri.pck` ve
`godot --main-pack <klasör>/SinirBeylikleri.pck` ile çalıştırılır.

## 2. Sunucuyu başlatmak

Sunucu oyunun kendisidir: aynı exe (veya proje) `--server` bayrağıyla ekransız sunucu olarak açılır.

**En kolayı: oyunun içinden.** Açılış ekranı › Çevrimiçi oyna › **Oyun kur (sunucu ol)** (`HostPanel`): mod, hız,
harita (25×25 / 51×51), ad, şifre, port; kayıtlı dünya varsa "Devam ettir" / "Yeni dünya kur". Oyun
sunucuyu ayrı bir konsol penceresinde aşağıdaki komutla açar (yeni dünyada `--new-world --lobby`), port açılınca
kurucuyu bağlar ve adresleri (Tailscale önce) gösterir. Port doluysa (sunucu zaten çalışıyor) yalnızca bağlanır.

Dışa aktarılmış oyunla (klasörde, PowerShell; konsol sürümü çıktıyı pencerede gösterir):

```powershell
.\SinirBeylikleri.console.exe --headless -- --server --port 7777 --speed 2
```

Proje klasöründen (editör ikilisiyle):

```powershell
& "C:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -- --server --port 7777 --speed 2
```

- `--port` (varsayılan 7777): dinlenen port.
- `--speed` (varsayılan 2): **yeni** dünyanın hızı (dünya ilk oyuncu katılınca kurulur; sonra kayıttaki hız geçerli).
- `--map 25|51` (varsayılan 25): yeni dünyanın harita boyutu (`world.json › map_sizes`). Hız ve boyut veri
  klasöründe `settings.json`'da saklanır (sunucu dünya kurulmadan yeniden açılırsa kaybolmaz).
- `--new-world`: kayıtlı dünyayı ve hesapları `world.old-<zaman>.json` / `accounts.old-<zaman>.json` olarak kenara
  alır; yeni dünya kurulur, herkes yeniden hesap açar.
- Davet kodu yok (Görkem'in kararı, 2026-12-13): bilinmeyen adla ilk giriş hesap açar, var olan hesapta şifre
  denetlenir. Eski `--invite N` yok sayılır.
- `--data <klasör>` (varsayılan `user://server` = `%APPDATA%\Godot\app_userdata\Sınır Beylikleri\server`).
- `--players`: açılışta oyuncuları listeler (köy sayısı, nüfus, başkent, kalan koruma).
- `--reset-password AD --new-password ŞİFRE`: unutulan şifreyi değiştirir (en az 4 karakter).

Sunucuyu kapatmak: pencerede **Ctrl+C** (en fazla son 10 saniye kaybolur). Aynı veri klasörüyle **iki sunucu
açma** (biri diğerinin kaydının üzerine yazar). Bayraklı yönetim işleri (şifre, liste) için sunucuyu kapatıp
bayrakla yeniden aç; açık kalır, oyun kaldığı yerden sürer.

## 3. Arkadaşların bağlanması

1. Açılış ekranında **Çevrimiçi oyna** → sunucu adresi (`ws://<sunucunun adresi>:7777`), ad, şifre. Oyun bağlanmadan
   sunucuya sorar (`{"t": "check"}`): doğruysa "Bağlan", şifre yanlışsa "Şifre yanlış", bu adla hesap yoksa
   "Yeni oyuncu olarak katıl" (medeniyet ve takım seçimiyle). Adres ve ad hatırlanır; girilen oyun Kayıtlı Oyunlar'da.
2. İlk katılan oyuncu dünyayı kurar: 25×25 haritada başkentler ortadan 9 kare uzakta bir halkadaki 6 doğma yerinde
   (en fazla 6 oyuncu), 51×51'de 19 kare uzakta 12 doğma yerinde (en fazla 12 oyuncu); dolu dünyada "Dünyada boş
   yer kalmadı" hatası.
3. Çevrimiçiyken oyun **yerel kayda yazmaz**; açılış ekranındaki **Tek oyunculuya dön** yerel oyuna döner.

Adresler:

- Aynı bilgisayarda deneme: `ws://127.0.0.1:7777` (iki oyun penceresi açılabilir).
- Aynı ev ağında: sunucu bilgisayarının yerel IP'si (`ipconfig` → IPv4), ör. `ws://192.168.1.20:7777`.
  Windows Güvenlik Duvarı ilk açılışta izin isteyebilir ("Özel ağlar"a izin ver).
- **Farklı evlerden (önerilen): Tailscale.**
  1. Sunucu bilgisayarına ve her arkadaşın bilgisayarına Tailscale kurulur, aynı hesapla veya senin davetinle
     (Tailscale yönetim sayfası › Users › Invite / Share machine) aynı ağa girilir.
  2. Sunucu bilgisayarının Tailscale adresi: Tailscale simgesi › bilgisayarın adı (`100.x.y.z`) veya
     `tailscale ip -4`.
  3. Arkadaşlar adrese `ws://100.x.y.z:7777` yazar. Port açmaya gerek yoktur; Güvenlik Duvarı yine izin isteyebilir.
  4. Sunucu bilgisayarı oyun süresince açık ve uyanık kalmalı (Güç ayarlarında uyku kapalı).
- Sürekli açık sunucu (sonra): küçük bir Linux sunucu + Godot'nun Linux ekransız sürümü.

## 4. Dünya, yedekler ve sıfırlama

Veri klasöründe (`--data`):

- `world.json`: dünya (10 saniyede bir ve kapanışta yazılır).
- `world.<zaman>.json`: saatlik yedek, son 48'i tutulur. **Geri dönmek:** sunucuyu kapat, `world.json`'ı kenara al,
  istediğin yedeği `world.json` adıyla kopyala, sunucuyu aç.
- `accounts.json`: hesaplar (şifreler düz metin değil, tuzlu SHA-256 karması; eski `invites` alanı kullanılmıyor).
- **Yeni tur / yeni dünya:** oyunda "Oyun kur" › "Yeni dünya kur" veya `--new-world`. Elle: sunucuyu kapat, `world.json`'ı sil (veya yeniden adlandır). Hesaplar kalır ama eski
  hesapların oyuncusu yeni dünyada yoktur (ilk girişte boş yere katılırlar); temiz başlangıç için `accounts.json`'ı
  da sil.

## 5. Oyuncular arası kurallar (adım 4)

- Harita 25×25; en fazla 6 oyuncu (her biri ortadan 9 kare uzaktaki halkada bir doğma yerinde) ve 6 yapay zekâ
  beyliği. Haritanın ortasına yakın bölgeler günde daha çok ZP verir (3 / 2 / 1).
- Diğer oyuncuların köyleri haritada kendi renkleriyle görünür; seçince oyuncu, nüfus, son keşif bilgisi.
- Keşif ve yağma: savunma eşkıya baskınıyla aynı (köydeki birlikler, Sur, kahraman, Hamam, Sığınak); iki tarafa
  rapor ve bildirim, sıralamada saldırı/savunma puanı.
- Başlangıç koruması: katılınca 3 oyun günü (×2'de 1,5 gerçek gün) yalnızca keşif yenir; başka bir oyuncuya yağma
  gönderen korumasını kaybeder; beylikler korumalı oyuncuya saldırmaz.
- Yaklaşan saldırı: başka bir oyuncu köyüne yağma gönderince üstte kırmızı şerit, sağ panelde "Yaklaşan ordular"
  ve haritada saldıranın renginde sancak (varış süresiyle; birlikleri gizli; keşifler görünmez).
- Fetih: Subaşı'lı zafer köyün sadakatini düşürür, 0'da köy fetheden oyuncuya geçer (kuyrukları silinir, Konak ve
  Sur 1 düşer). Başkent fethedilemez.
- Takımlar (Elçilik ve ittifakların yerine, 2026-12-12): sunucu kurulurken takım modu seçilir (`--teams ffa|2v2|3v3`,
  "Oyun kur" ekranında "Takımlar"; `data/teams.json`; dünya kurulduktan sonra değişmez). Takımlı modda davet sayısı
  moddan (toplam oyuncu − 1); her oyuncu ilk girişte boş yeri olan takımı seçer (katılma formu sunucuya
  `{"t": "info"}` sorar), takım arkadaşları halkada yan yana doğar. Takım arkadaşına sefer gönderilemez; köyüne destek
  birliği (orada kalır ve savunur, tahılını gönderen öder, geri çağrılır/yollanır); tur sonunda takımın ZP toplamı
  yarışır, kazanan takımın tüm üyeleri kazanır. Kayıt sürümü 42: eski sunucu dünyası açılınca kendiliğinden taşınır
  (herkes tek; eski ittifaklar takım gibi kalır), ama **herkes aynı oyun sürümünü kullanmalı** (veri parmak izi ve
  kayıt sürümü girişte denetlenir).

## 6. Deneme araçları (geliştirici)

- `tools/net_smoke.gd`: çalışan bir sunucuya iki yeni hesapla bağlanır, komut gönderir, birbirini görür:
  `godot --headless --path . -s res://tools/net_smoke.gd -- ws://127.0.0.1:7777 KOD1 KOD2`
- `tools/net_pvp_smoke.gd`: oyuncular arası savaşın ağ denemesi. Önce sunucu kapalıyken deneme dünyası yazılır
  (`-- prepare <klasör>`: hız ×100, Onur/sifre1 ve Ali/sifre2, korumasız), sonra sunucu `--data <klasör>` ile açılır
  ve `-- run ws://127.0.0.1:<port>` keşif → Subaşı'lı yağma → fethi uçtan uca dener. Gerçek dünyanın klasörünü
  kullanma (deneme dünyası üzerine yazar).
- `tools/net_team_smoke.gd`: takımların ve destek birliklerinin ağ denemesi, aynı iki aşamayla (`-- prepare
  <klasör>`: 2'ye 2, hız ×100, Onur/sifre1 ve Ali/sifre2 bir takımda, Veli/sifre3 öbüründe, Ayşe için davet kodu;
  `-- run ws://127.0.0.1:<port>`): takım bilgisi (girişsiz) → Ayşe 2. takıma girer → takım arkadaşına keşif
  reddedilir → destek gönder → rakip takımın saldırısı destekle püskürtülür (destek kopyası raporu) → destek geri
  çağrılır.

## 7. Şimdilik bilinen sınırlar

- Sohbet yok; başka oyuncuya kalıcı takviye yok (takım arkadaşına destek birliği var).
- Çevrimiçide yönetici ayarları (hız, rakip saldırıları, test araçları) oyun içinde kapalıdır; hız sunucunun
  `--speed`'inden.
- Dışa aktarılmış oyun, editördeki oyunla aynı kayıt klasörünü kullanır (`%APPDATA%\Godot\app_userdata\Sınır
  Beylikleri`); arkadaşların bilgisayarında sorun değil.
