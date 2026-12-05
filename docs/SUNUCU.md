# Sınır Beylikleri — Sunucu kılavuzu (çok oyunculu deneme)

Bu belge sunucunun nasıl çalıştırılacağını ve arkadaşların nasıl bağlanacağını anlatır. Teknik tasarım:
`docs/TASARIM_COK_OYUNCULU.md`. Durum: **uygulama adımı 4 tamamlandı** (büyük harita, oyuncular arası keşif, yağma,
fetih ve başlangıç koruması); yayına alma ve ilk deneme adım 5.

## 1. Sunucuyu başlatmak

Proje klasöründe (PowerShell):

```powershell
& "C:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://scenes/server.tscn -- --port 7777 --speed 2 --invite 3
```

- `--port` (varsayılan 7777): dinlenen port.
- `--speed` (varsayılan 2): **yeni** dünyanın hızı (dünya ilk oyuncu katılınca kurulur; sonra kayıttaki hız geçerli).
- `--invite N`: N yeni davet kodu üretir ve ekrana yazar. Kodlar `accounts.json`'a kaydedilir; sunucu açılırken
  kullanılmamış kodları her seferinde yeniden yazar.
- `--data <klasör>` (varsayılan `user://server` = `%APPDATA%\Godot\app_userdata\Sınır Beylikleri\server`):
  `world.json` (dünya; 10 saniyede bir ve kapanışta), `world.<zaman>.json` (saatlik yedek, son 48), `accounts.json`
  (hesaplar; şifreler düz metin değil, tuzlu SHA-256 karması).

Sunucuyu kapatmak: pencerede Ctrl+C (en fazla son 10 saniye kaybolur).

## 2. Arkadaşların bağlanması

1. Herkes **aynı oyun sürümünü** kullanmalı (aynı kod ve aynı `data/` dosyaları; farklıysa "Oyun verisi sunucununkiyle
   aynı değil" hatası çıkar).
2. Açılış ekranında **Çevrimiçi oyna** → sunucu adresi (`ws://<sunucunun adresi>:7777`), ad, şifre ve **ilk girişte**
   davet kodu → Bağlan. Sonraki girişlerde davet kodu boş bırakılır.
3. İlk katılan oyuncu dünyayı kurar: 25×25 harita, başkentler ortadan 9 kare uzakta bir halkadaki 6 doğma yerinde
   (en fazla 6 oyuncu; dolu dünyada "Dünyada boş yer kalmadı" hatası). Adım 3'te kurulmuş eski bir dünya varsa
   (15×15) yeni deneme için sunucu klasöründeki `world.json`'ı sil (hesaplar `accounts.json`'da kalır, ama eski
   hesapların oyuncusu yeni dünyada yoktur: onlara yeni davet kodu ver).
4. Çevrimiçiyken oyun **yerel kayda yazmaz**; açılış ekranındaki **Tek oyunculuya dön** yerel oyuna döner.

## 3. Adresler

- Aynı bilgisayarda deneme: `ws://127.0.0.1:7777` (iki oyun penceresi açılabilir).
- Aynı ev ağında: sunucu bilgisayarının yerel IP'si (`ipconfig` → IPv4), ör. `ws://192.168.1.20:7777`.
  Windows Güvenlik Duvarı ilk açılışta Godot'ya izin isteyebilir.
- Farklı evlerden (önerilen ilk deneme): **Tailscale** (veya ZeroTier). Sunucu bilgisayarı ve arkadaşlar aynı
  Tailscale ağına katılır; adres sunucunun Tailscale IP'si (`100.x.y.z`), ör. `ws://100.101.102.103:7777`.
  Port açmaya gerek yoktur; sunucu bilgisayarı oyun süresince açık kalmalıdır.
- Sürekli açık sunucu (sonra): küçük bir Linux sunucu + Godot'nun Linux ekransız sürümü (adım 5).

## 4. Oyuncular arası kurallar (adım 4)

- Harita 25×25; en fazla 6 oyuncu (her biri ortadan 9 kare uzaktaki halkada bir doğma yerinde) ve 6 yapay zekâ
  beyliği. Haritanın ortasına yakın bölgeler günde daha çok ZP verir (3 / 2 / 1).
- Diğer oyuncuların köyleri haritada kendi renkleriyle görünür; seçince oyuncu, nüfus, son keşif bilgisi.
- Keşif ve yağma: savunma eşkıya baskınıyla aynı (köydeki birlikler, Sur, kahraman, Hamam, Sığınak); iki tarafa
  rapor ve bildirim, sıralamada saldırı/savunma puanı.
- Başlangıç koruması: katılınca 3 oyun günü (×2'de 1,5 gerçek gün) yalnızca keşif yenir; başka bir oyuncuya yağma
  gönderen korumasını kaybeder; beylikler korumalı oyuncuya saldırmaz.
- Fetih: Subaşı'lı zafer köyün sadakatini düşürür, 0'da köy fetheden oyuncuya geçer (kuyrukları silinir, Konak ve
  Sur 1 düşer). Başkent fethedilemez.

## 5. Deneme araçları (geliştirici)

- `tools/net_smoke.gd`: çalışan bir sunucuya iki yeni hesapla bağlanır, komut gönderir, birbirini görür:
  `godot --headless --path . -s res://tools/net_smoke.gd -- ws://127.0.0.1:7777 KOD1 KOD2`
- `tools/net_pvp_smoke.gd`: oyuncular arası savaşın ağ denemesi. Önce sunucu kapalıyken deneme dünyası yazılır
  (`-- prepare <klasör>`: hız ×100, Onur/sifre1 ve Ali/sifre2, korumasız), sonra sunucu `--data <klasör>` ile açılır
  ve `-- run ws://127.0.0.1:<port>` keşif → Subaşı'lı yağma → fethi uçtan uca dener. Gerçek dünyanın klasörünü
  kullanma (deneme dünyası üzerine yazar).

## 6. Şimdilik bilinen sınırlar

- Yaklaşan oyuncu saldırısı için uyarı yok; sonuç rapor ve bildirimle gelir (açık tasarım sorusu).
- Başka oyuncuya takviye, ittifak, sohbet yok (tasarım §1).
- Oyun içinde yönetici komutları (hız değiştirme, test araçları) çevrimiçide kapalıdır.
- Arkadaşlara verilecek Windows sürümü (dışa aktarma) adım 5'te.
