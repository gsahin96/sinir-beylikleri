# Sınır Beylikleri — Devir Notu (HANDOFF)

Son güncelleme: 2026-12-13 · Durum: **v0.8.1 yayında (kayıt v42, `test_tools` false); main'de kayıt v43.** Faz 1–5, yol haritası 6 ve oyun
planı adım 1–7 tamamlandı; ayrıntılı özet CLAUDE.md §8.

**Bu dosya kısa tutulur** (~10 KB): yalnızca son 2–3 oturum, açık konular ve tuzaklar. Yeni oturum notu en üste eklenir;
eskiyen notlar `docs/handoff_arsiv.md`'ye taşınır (orada ayrıca eski oturum günlükleri, mimari özeti, autoload/çekirdek
sınıf listesi, hızlı başlangıç tablosu ve eski plan var). Okuma sırası: `CLAUDE.md` (çekirdek) → bu dosya → işe göre
`docs/mimari/<konu>.md` (dizin CLAUDE.md §4.9) → ilgili `scripts/core/` dosyası. Komutlar CLAUDE.md §4.8.

## Son oturumlar

### ▶ 2026-12-13 gece (10): Japon A grubu insan ölçeğinde

- §15.4 A grubu (24 resim) oyunda, ölçek Osmanlı'yla aynı (`docs/mimari/viking_japon.md` sonu). **Görkem'de:** B grubu
  (24 resim) Gemini'ye. Köy seviye 2 / 5 / 10'da ekran görüntüsüyle bakıldı, oyunda gözle denenmedi.

### ▶ 2026-12-13 gece (9): Japon binaları yeniden çizilecek

- Görkem insan ölçeğinde yeniden çizimi seçti: `GEMINI_PROMPTLARI` §15.4 (kurallar mesajı + 48 istem; önce A grubu:
  Konak, Depo, Ambar, Kışla, Pazar, Saray, Jinja, Medrese). Ölçek örneği `bina_osm_konak_temiz.png`; kural: arsa 4 m,
  kapı 2 m, kat 3 m, az ama büyük yapı. **Görkem'de:** Gemini'ye çizdirmek. Gelince: eskileri `_eski/`'ye, kes, ölç,
  geçici ×1,4 / ×1,15 büyütmeyi kaldır.

### ▶ 2026-12-13 gece (8): bayraklar, boş harita karesi, insan ölçeği

- Sur kapılarının üstünde büyük medeniyet bayrağı; haritada oyuncu köylerinde medeniyet bayrağı ve yürüyen ordunun
  bayrağı dalgalanır; seçilen boş harita karesi artık değişmez (`docs/mimari/harita_kurulum.md` sonu).
- İnsan ölçeğiyle bütün binalar ölçüldü, Japon binaları ×1,4 / ×1,15 büyütüldü (`docs/mimari/viking_japon.md`
  sonu). Oyunda gözle denenmedi (ekran görüntüleriyle bakıldı).

### ▶ 2026-12-13 gece (7): Japon binaları tamam, art/gemini klasörlü

- §15.3 2. grup (20 resim) oyunda: bütün Japon binaları üç aşamalı (`docs/mimari/viking_japon.md` sonu). İsteğe bağlı
  Saray/Medrese aşama 3 yeniden çizimi bekleniyor.
- `art/gemini/` medeniyet ve türe göre klasörlere ayrıldı (Görkem'in isteği; `art/gemini/OKU.txt`); araçlar resmi
  adıyla bulur (`tools/gemini_yol.py`). Yeni resimler köke bırakılabilir, Claude adlandırıp taşır.

### ▶ 2026-12-13 gece (6): kayıtlı oyun kopyaları, son oynanış zamanı

- Aynı oyunun üç kopyası: iki pencere aynı anda açıkken eski pencere kaldırılan kaydı geri yazıyordu; artık yazmaz
  (`docs/mimari/veri_durum_kayit.md` §4.10 başı). Görkem'in klasöründe Takayama'nın üç kopyası duruyor
  (`save.old-2026-12-13T15-14-18/-14-40/-21-29`); fazlalarını Kayıtlı Oyunlar'dan "Sil"le kendisi siler.
- Kayıtlı Oyunlar satırında zaman kendi satırında.

### ▶ 2026-12-13 gece (5): sayı kutusu okları, Japon Konak boyu

- Sayı kutusunun oku ilk tıklamadan sonra çalışmıyordu: Kışla satırında adet artınca maliyet çipleri ikinci satıra
  taşıyıp adet kutusunu 38 px aşağı itiyordu, sonraki tıklama kutunun eski yerine düşüyordu. Adet kutusu ve düğmeler
  maliyetin üstünde (`training_row.gd`), `NumberInput.setup` kutuyu satır uzasa da üst kenarda sabitler. Oyunda gerçek
  fare tıklamasıyla denendi (1 → 2 → 3 → 2).
- Japon Konak'ı her aşamada büyütüldü (`docs/mimari/viking_japon.md` sonu); 2. grup Japon çizimlerinin istemleri hazır
  (`GEMINI_PROMPTLARI` §15.3: 20 resim + isteğe bağlı Saray/Medrese aşama 3). **Görkem'de:** Gemini'ye çizdirmek.

### ▶ 2026-12-13 gece (4): seçim ekranı ve kayıt düzeltmeleri, tahta-parşömen arayüz

- Aynı medeniyete ikinci kez basınca ONAYLA kartın dışına düşüyordu (hükümdar kutucukları yeniden kurulurken etiketler
  bir an çok uzun ölçülüyordu): seçili sancak yok sayılır, `_layout` kartı her seferinde yeniden dizer.
- Yeni oyun kurup oynamadan kapatınca açılışta "boş oyun" sayılıp Kayıtlı Oyunlar'a düşmüyordu: dünyada
  `player_started` (kayıt sürümü değişmedi; eskilerde yok = false), `GameState.is_fresh_state` buna bakar.
- Oyun içi arayüz Görkem'in örneğine göre tahta ve parşömen (`docs/mimari/gorunumler_arayuz.md` §4.12), kurulum
  seçenekleri parşömen tomarı. Oyunda gözle denenmedi (ekran görüntüleriyle bakıldı); diğer sayfalarda (Raporlar,
  İstatistikler, Harita seçim paneli) okunmayan yazı kalmış olabilir.

### ▶ 2026-12-13 gece (3): bey ekranında hareketli kahraman (Gemini Omni videosu)

- Görkem'in Japon kahraman videosu (Omni 1.2 Flash, magenta zemin) bey ekranında teçhizatsızken oynuyor; eşya takılınca
  durağan katmanlara döner. ffmpeg winget ile kuruldu (Görkem onayladı). Ayrıntı `docs/mimari/kahraman.md` sonu, istem
  `GEMINI_PROMPTLARI` §17. Seçim ekranı için `.ogv` arka plan yolu hazır, videosu yok. Diğer üç medeniyetin videosu
  bekleniyor.

### ▶ 2026-12-13 gece (2): davet kodu kapatıldı, girişte ad/şifre denetimi

- Görkem: davet kodları birikip "Oyuna geç"i karttan itiyordu → davet kodu tamamen kalktı; bilinmeyen adla ilk giriş
  hesap açar. Katılma formu bağlanmadan sunucuya sorar (`LoginCheck`, `ServerCore.check`): "Ad ve şifre doğru" +
  Bağlan, "Şifre yanlış", "Bu adla kayıtlı oyuncu yok" + "Yeni oyuncu olarak katıl". Ayrıntı
  `docs/mimari/cok_oyunculu.md` sonu; `OKUBENI.txt`, `Sunucu_Baslat.bat`, `docs/SUNUCU.md` güncellendi.
  **Eski sürümle uyumsuz:** v0.8.1 sunucusu davet kodu ister; herkes yeni sürüme geçmeli (v0.8.2).
- Arka plan denetimi: oyun/sunucu süreci yoktu (yalnızca editör), portlar boştu. Sunucu klasöründe eski yedekler
  (`world.2026-12-05…`, `world.2026-12-13T01-51-40.json`, üç `accounts.old-…`) ve üç Kasım tarihli `save.corrupt-…`
  duruyor (~220 KB, yük değil).

### ▶ 2026-12-13 gece: temizlik, Japon aşamaları (1. grup), temiz seçim arka planları

- Birleşmiş 5 alt oturum dalı ve worktree'si silindi (dört boş klasör `.claude/worktrees/` altında başka bir süreç
  kilitlediği için kaldı; uygulama kapanınca silinebilir). Takas sesi notu kaldırıldı (konu kapandı).
- Japon binalarının eksik aşamaları, 1. grup (11 resim): Saray, Medrese, Kışla, Ahır, Kiremithane için aşama 1 ve 3,
  Konak için aşama 2 (+ yedek çizim aşama 1). `bina_resimleri.py --stage --cool` (ayrıntı
  `docs/mimari/viking_japon.md` §4.43 sonu, `GEMINI_PROMPTLARI` §15.3). **Görkem'e soruldu:** Gemini aşama 3'leri
  2'den yüksek çizmedi; olduğu gibi mi kalsın, ölçekle mi büyütülsün, yeniden mi çizdirilsin.
- Medeniyet seçim ekranı Görkem'in temiz arka planlarıyla (`*_arkaplan.jpeg`); başlık oyunda çiziliyor
  (`docs/mimari/medeniyetler.md` §4.41 sonu). 636 test geçiyor. Oyunda gözle denenmedi (ekran görüntüsüyle bakıldı).

### ▶ 2026-12-13 akşam: YENİ SOHBET BURADAN BAŞLASIN (oturum özeti)

**Durum:** main push EDİLMEDİ; v0.8.1'den sonra yayınlanmamış çok iş var, **kayıt v43**, `test_tools` false, 636 test
geçiyor. Sıradaki doğal adım **v0.8.2** (Görkem isterse; akış aşağıdaki "Açık konular"da) — önce Görkem'in oyunda
denemesi.

**Bu sohbette yapılanlar (hepsi main'de, ayrıntı `docs/mimari/`):**
- Arkadaş denemesi düzeltmeleri: keşifte savunan gözcüler ölmez; SpinBox elle giriş (`NumberInput`); İbadethane kartı.
- Alt oturumlardan birleşenler: medeniyet sesleri, Roma 2B binaları, Japon Konak + `GEMINI_PROMPTLARI` §15.3 (Japon
  binalarının eksik aşamaları için 31 istem; çizimler gelince kesilecek), medeniyet seçim ekranı (Gemini arka planı).
  Bey "canlı resim" animasyonu yapıldı, Görkem beğenmedi, geri alındı.
- Hükümdarlar orduyla yürür (§4.39 sonu; 8 sa / 10.000; ordu yok olursa düşer).
- Anasayfa (§4.49, `gorevler_rehber.md`): Görkem'in salon resmi, sol üstte tahta menü, parşömen kart (örnek stilden),
  oklu Geri; açılışta bütün oyunlar kapalı (Aç/Sil); Kayıtlı Oyunlar'da tek kişilik + çevrimiçi (sunucu dünyaları ve
  katılınan oyunlar, şifre `client.cfg`'de, Görkem onayladı); Ayarlar (yalnızca ses+görüntü), Nasıl Oynanır (6 sayfalık
  görselli özet, `HowToPlay`), Genel Bakış ve lobi kartın içinde; durdurma (`core/Pause`, çevrimiçide kurucu).
- Yeni oyun: seçim ekranı tam ekran kaplar (başlıklar kesilmez), temsili köyler (`tools/temsili_koy.py`), sancaklar sol
  altta; ONAYLA'dan sonra kurulum aynı kartta (BAŞLA).
- Sunucu: kapalıyken geçen süre açılışta, port açılmadan önce işlenir ("Sunucu cevap vermiyor" düzeltmesi).
- **Tur bitince oyun biter** (Görkem'in kararı): dünya durur (`Victory.is_finished`), kazanan sayfası
  (`round_end_window.gd`), komutlar reddedilir. Simülasyon uzun boşlukta ~2,2 kat hızlı (köy başına önbellekler).

**Açık / bekleyen:** Görkem'in oyunda denemesi (anasayfa, çevrimiçi Aç, lobi kartta, kazanan sayfası, hükümdar
seferi); Japon binalarının Gemini çizimleri (§15.3); daha fazla hız gerekirse
valinin otomatik geliştirme seçimi (`AutoBuild.pick`, olay başına ~0,6 ms). Alt oturumların worktree'leri
(`.claude/worktrees/`) hâlâ duruyor; dalları birleşti, temizlenebilir (Görkem'e sorarak).

### ▶ 2026-12-13: anasayfa, oyundan anasayfaya dönüş, oyunu durdurma (uygulandı; §4.49)

- Anasayfa taş salon resmiyle tam ekran (oyun arkada görünmez), "Çıkış" düğmesi; üst çubukta "Anasayfa" ve
  "Durdur"/"Devam et". Durdurulmuşken her şey kilitli; zaman yalnızca Durdur'la durur (kapalıyken akar); çevrimiçide
  yalnızca kurucu. Ekran görüntüsüyle kontrol edildi (ayrı APPDATA), çevrimiçi durdurma gerçek sunucuda denenmedi
  (yalnızca `test_pause.gd`'deki sunucu testi).
- Bey animasyonu (canlı resim) yapıldı, birleştirildi; Görkem beğenmedi, geri alındı (`0cdfb92`).
- Anasayfa ikinci tur: Görkem'in boş salon resmi (`anasayfa_arka_plan.jpeg`), menü sol üstte (ortadaki kart beğenilmedi).
- Anasayfa üçüncü tur: Görkem'in örnek stili (tahta düğmeler, parşömen kart), Ayarlar ve Nasıl Oynanır kartın içinde,
  "Devam et" kalktı (şu anki oyun Kayıtlı Oyunlar'da en üstte). Ekran görüntüsüyle kontrol edildi.
- Dördüncü tur: açılışta bütün oyunlar kapalı (son oyun kayıtlı oyunlara kalkar), hepsinde Aç / Sil; anasayfa
  Ayarları yalnızca görüntü + ses; seçim ekranında Geri sol üstte; kurulum kartı genişledi.
- Nasıl Oynanır: görselli, tıklayarak geçilen 6 sayfalık özet (Giriş/Gelişme/Sonuç); Genel Bakış anasayfada.
- Çevrimiçi dünyalar Kayıtlı Oyunlar'da (Tek kişilik / Çevrimiçi); "Yeni dünya kur" port doluyken artık uyarır;
  temsili köyler seçim kartında büyük, sancaklar sol altta; Genel Bakış ipuçları okunur.
- Katılınan çevrimiçi oyunlar Kayıtlı Oyunlar'da (Aç ile yeniden bağlanır; şifre client.cfg'de düz metin);
  lobi anasayfanın kartında; kayıtlı dünyada "Kaç arkadaş" gizli. Ayrı portta lobili sunucuyla denendi.
- Kurulum (hız, mod, harita) medeniyet seçim ekranının kartında ikinci adım; seçim ekranı tam ekran kaplar;
  menü düğmesine ikinci basışta panelin kaybolması düzeldi.
- "Sunucu cevap vermiyor": kayıtlı dünyada kapalıyken geçen süre ilk girişte işleniyordu (×200'de 30+ sn);
  artık sunucu açılırken, port açılmadan önce işleniyor (`docs/mimari/cok_oyunculu.md` sonu). Optimizasyon
  önerisi uygulandı: simülasyon ~2,2 kat hızlı; tur bitince oyun biter, dünya durur, kazanan sayfası çıkar
  (Görkem'in kararı; "oyun serbest devam eder" kalktı).
- Effort uyarısı CLAUDE.md'den kaldırıldı (Görkem hep High kullanır).

### ▶ 2026-12-13: hükümdarlar orduyla yürüyor (uygulandı, kayıt v43; ayrıntı `docs/mimari/binalar_arastirma.md` §4.39 sonu)

Görkem'in isteği ve seçimleri (§4.39'daki "pasif, savaşa girmez, ölmez" kuralının yerini aldı; oyunda gözle denenmedi):
- Hükümdar orduyla sefere çıkar (gönderme penceresinde kahraman gibi seçilir). **Savaş etkileri yalnızca yanındaki
  orduda:** saldırı, ordu hızı, surlu hedefe saldırı, fetih sadakati, iyileşme. **Üretim, tahıl tüketimi, inşaat,
  Göçer süresi ve köy savunması eskisi gibi her yerde** (hükümdar sağken).
- **Ölüm:** kendi gücü yok; ordusu savaşı kaybedip tamamen yok olursa ölür, kazanırsa sağ döner. Ölen hükümdar
  Saraydan **ilk yetiştirmeyle aynı bedel ve süreyle** yeniden yetiştirilir.
- **Süre ve bedel:** 24 oyun saati / her kaynaktan 4.000 → **8 oyun saati / 10.000** (`rulers.json`).
- Alt oturumlar: Japon Konak boyutu (`japon-konak`), medeniyet seçim ekranı Gemini tasarımlarına göre
  (`civ-secim-ekrani`; `art/gemini/*_medeniyet_seçim_sayfası.jpeg`).

### ▶ 2026-12-13: arkadaş denemesinin geri bildirimleri

- **Keşif:** savunan gözcüler artık hiç ölmez; saldıranın kaybı savaştaki gibi (D/A)^1,5, başarısızlıkta hepsi
  (Görkem seçti; `Scouting.duel` `defender_ratio` hep 0; CLAUDE.md §5.7, Nasıl Oynanır metni).
- **Elle girilen sayılar:** SpinBox'a yazılan metin Enter/odak kaybına kadar değere geçmiyordu, odak kaybı da bir kare
  sonra işleniyordu ("Eğit"/"Takas et" eski değeri okuyordu); Pazar ve kervanda adım 50 yazılanı yuvarlıyordu.
  `NumberInput` (`scripts/ui/widgets/number_input.gd`): adım 1, oklar 50, yazdıkça değer, tıklayınca seçili; komuttan
  önce `NumberInput.read` (`SpinBox.apply`). Kışla/Ahır/Saray satırları, Pazar takası, kervan, sefer gönderme.
- **İbadethane kartı 00:00'da kalıyordu:** çevrimiçi görüntüde güçlendirmeler köy bölümünde, `blessings_changed`
  yayınlanmıyordu → sağ panel kartı bitmiş işi gösteriyordu (`GameState._emit_view_changes`). Ayrıca `BlessingBox`
  bedel renkleri artık canlı. Oyunda gözle denenmedi.
- Alt oturumlar (kendi worktree'lerinde): medeniyete özel sesler (`civ-sesler`), Roma binaları 2B PNG (`roma-png`);
  dalları Görkem'in onayıyla birleştirilecek.

### ▶ 2026-12-13: sıradaki adım

- Main push edildi. Performans düzeltmeleri (`b7f6dc5`) henüz bir sürümde değil: sıradaki sürüm **v0.8.2**
  (Görkem isterse; oyunda gözle denenmedi). Açık öneriler: kısmi sunucu görüntüsü, valinin sonucunu tick'ler arasında
  saklamak (aşağıdaki performans notu).
- CLAUDE.md 270 → 31 KB inceltildi (ayrıntılar `docs/mimari/`, dizin §4.9). Alt oturum kuralı CLAUDE.md §2 madde 7:
  görsel/ses işleri kendi worktree'sinde, oyun kuralları tek oturumda ana dalda; her konu yeni sohbet.

### ▶ 2026-12-13: performans ölçümü (×200, 51×51, 3'e 3 + 3 YZ)

- Görkem "nehir gibi özellikler oyunu yoruyorsa kaldıralım mı" diye sordu; önce ölçüldü. **Nehir yük değil:**
  `Rivers.travel_distance` önbellekli 1 µs (soğuk 131 µs), harita yenilemesine ~10 ms ekliyordu (artık kare başına
  önbellek), ilk harita açılışında ~380 ms'lik ayrıntılı kare kurulumu karelere yayılır.
- Asıl maliyetler ve düzeltmeler: (1) valinin "sıradaki an" taraması her olayda tüm köylerde, net üretimi köy başına
  3–6 kez hesaplıyordu → `Economy.begin_memo/end_memo` (saf hesap kapsamında net üretim ve kapasite bir kez) +
  `Simulation.advance`'ta vali sonucu yalnızca olayın oyuncusunun köylerinde yeniden hesaplanır (tek oyunculuda
  davranış aynı); (2) `Adventures.free_tiles` 51×51'de macera başına ~50 ms (6 oyuncu aynı tick'te → 300 ms) → dolu
  kareler bir kez toplanır, arazi `GameStateData.terrain_cache`'te; (3) haritada `construction_changed` → 20 ms'lik
  `_refresh_all` kaldırıldı; (4) sunucu dünyayı görüntü başına değil flush başına bir kez kodlar; (5) istemci aynı
  dünyada yol/arazi önbelleğini görüntüden görüntüye taşır.
- Sonuç: sunucu tick ort. 24 → 13–15 ms, en uzun 300–600 → 70–100 ms; istemci simülasyon adımı 17–19 → 10–11 ms.
  Kalan en büyük kalem: istemcide sunucu görüntüsünün işlenmesi (~23 ms, ~0,5/sn: decode 14 + JSON 5) — kısmi
  (değişen bölümler) görüntü önerildi, uygulanmadı. Ölçüm betikleri kalıcı değil (oturumun scratchpad'inde).

### ▶ 2026-12-13 gece: v0.8.0 sunucusu donuyordu (v0.8.1 ile düzeltildi)

- Görkem'in 3 kişilik çevrimiçi oyununda sunucu dondu, yeniden açılınca da aynı yerde takıldı ("Bağlanılıyor…").
  Neden: `Raids.departure_time` obayı varış anına göre seçiyordu, `_depart` çıkış anına göre; temizlenmiş ve varıştan
  önce dolan obada ordu kurulamıyor, `tick` "departed" deyip aynı anı sonsuza kadar işliyordu. Düzeltme: çıkış oba
  dolunca, kurulamazsa baskın ertelenir (test `test_raids.gd` sonu). İstemciye bağlanma zaman aşımı (25 sn) ve oyunda
  sunucu sessizliği uyarısı (30 sn). Görkem'in dünyasının kopyası (`world.json` 02:04) ile doğrulandı.
- **v0.8.1 yayınlandı (2026-12-13).** Zip'ten çıkan exe sunucusu Görkem'in donan dünyasının kopyasını açıp yetiştirdi ve cevap verdi; net_smoke geçti.
- Görkem için kalan: takılı eski sunucu penceresini kapatıp v0.8.1 ile "Oyun kur › Devam ettir"; arkadaşlar da
  v0.8.1'i indirmeli (eski istemcinin yerel simülasyonu da aynı hatayla donabilir). Sıradaki işi Görkem söyleyecek.

### ▶ v0.8.0 yayınlandı (2026-12-12 akşam; kayıt v42)

- GitHub Release `v0.8.0` (`build/SinirBeylikleri_v0.8.0.zip`, 242 MB); main push edildi. `test_tools` false.
- Zip'ten çıkan exe ile düz sunucu + `net_smoke` geçti; lobili sunucuda lobi akışı çalıştı, YZ ekleme beklendiği gibi
  `lobby_bots_off`. Exe denemesi sağ panelde "zaten bağlı" sinyal hatasını yakaladı (kasma düzeltmesinden; eğitim ve
  araştırma bölümleri yenilenmiyordu) → düzeltildi, yeniden dışa aktarıldı. İstemci exe'si ayrı kayıtla hatasız açıldı.
- `dist/OKUBENI.txt` lobiyi anlatıyor. Kalan: Görkem ve arkadaşlarının yeni dünyada denemesi.

### ▶ 2026-12-12 akşam: araziler Gemini çizimlerine göre low-poly

- Görkem "Gemini'ye arazi yaptırdım güzel oldu, kendin dener misin?" dedi: dört arazi türünün dört aşaması
  `art/gemini/arazi_*.jpg`'ye göre kodla yeniden kuruldu (CLAUDE.md §4.19 "Araziler Gemini çizimlerine göre").
  Kalın katmanlı blok, tek mesh (çizim çağrısı ~1.840 → ~306), alçak etiketler. Görkem'in dünyasının kopyasıyla
  oyunda ayrı pencerede çizildi; Görkem beğendi.

### ▶ 2026-12-12 akşam: çevrimiçi kasma giderildi

- Görkem'in 3'e 3 ×200 + 5 YZ oyununda kasma: (1) önceki oturumdan kalan takılmış test süreci 9 GB bellek tutuyordu
  (veri yarım düzenliyken başlatılmış; `run_tests.gd` artık veri bozuksa hemen durur); (2) sekme rozetleri her
  simülasyon adımında 202 görevi baştan denetliyordu (`Quests.is_available` O(n²), 25 ms; zincir önbelleği), (3) başka
  oyuncunun bina seviyesi değişince harita + bölge boyaması baştan kuruluyordu (`GameState._others_signature`).
- 2. tur (Görkem "hâlâ kasıyor"): vali + otomatik geliştirme açıkken istemci simülasyonu 12 ms'ydi
  (`production_per_hour` bonusu 18 kez hesaplıyordu; rehber seçimi yuva başına tekrar), gizli Araziler her inşaatta
  ~50 ms yenileniyordu (`EntityView` artık gizliyken erteler ve aynı bilgiyi yeniden uygulamaz), sağ panel aynı
  bölümü bir görüntüde birkaç kez kuruyordu (`_later`). Görkem'in dünyasının kopyası `--reset-password` ile kopyada
  açılıp kendi oyuncusuyla ölçüldü.
- Ölçüm yöntemi: ayrı portta lobili deneme sunucusu + ayrı APPDATA ile pencereli istemci, `-s` betiği autoload'lara
  `root.get_node("GameState")` ile erişir (derlemede autoload adları tanınmaz), sinyal bağlantılarını tek tek zamanlar.

### ▶ 2026-12-12 öğleden sonra: SIRADAKİ İŞ ve oturum özeti (yeni oturum buradan başlasın)

**Bu oturumda yapılanlar (hepsi commit'li, push EDİLMEDİ; v0.7.0'dan sonra; kayıt v42):**
1. Elçilik kaldırıldı, ittifaklar sabit takımlar oldu (CLAUDE.md §4.45): Herkes tek / 2'ye 2 / 3'e 3, tabiiyet hakkı
   yeniden Konak'ta.
2. Yapay zekâ oyuncular (§4.46, `core/Bots`, `data/bots.json`): valinin kurallarıyla gelişir, rakip oyunculara yağma,
   takım arkadaşına destek. Yalnızca `balance.test_tools` açıkken (ŞU AN TRUE — sürümden önce false yap).
   "Devam ettir"de eksik yapay zekâ sunucu açılırken eklenir (`--bots N`).
3. Japonya'nın Gemini çizimleri (§4.43 adım 5): Bushō teçhizatı + 16 bina (tek aşama, üç aşamada aynı çizim;
   `tools/bina_resimleri.py --paper --single`).
4. Açılış ekranı kartı kaydırılır; editörden sunucu konsollu açılır; SpinBox Enter'sız; giriş reddedilince
   "Bağlanılıyor…"da kalmıyor (sunucu hata mesajından sonra 0,5 sn bekleyip kapatır).
5. Haritada oyuncular ve sınırlar belirgin (§4.47): takım renkleri (sen mavi, arkadaş yeşil, rakip kırmızı), köyde halka
   + yüksek sancak + büyük etiket, kalın sınır + bölge boyaması, harita kutusu (`MapBox`: "Sınırlar" + oyuncu listesi).
6. **Oyun öncesi lobi (§4.48, son iş):** "Oyun kur › Yeni dünya kur" sunucuyu `--lobby` ile açar; Takım 1 / Takım 2
   sütunları, YZ ekle, kurucu ayarlar ve "Oyunu başlat" (`ServerLobby`, `LobbyScreen`). 620 test geçti; lobi ekranı ayrı
   pencerede çizildi. `tools/net_lobby_smoke.gd` gerçek sunucuda geçti (2026-12-12 akşam; sunucu:
   `--headless --path . res://scenes/server.tscn -- --port 7799 --data <geçici> --lobby --teams teams --invite 2`,
   sonra `-s res://tools/net_lobby_smoke.gd -- ws://127.0.0.1:7799 KOD1 KOD2`; `--teams teams` şart, yoksa lobi
   "Herkes tek" açılır — "Oyun kur" bunu kendisi verir). Takım arkadaşları yan yana, YZ karşıda başladı.
   **Kalan:** Görkem'in oyunda denemesi.

**Görkem'in makinesinde:** eski sunucu süreçleri açık kalabiliyor (Görev Yöneticisi'nden kapatıyor; Claude yalnızca
kendi başlattığı süreçleri kapatır). Sunucu dünyası `%APPDATA%/Godot/app_userdata/Sınır Beylikleri/server/`
(şu an yapay zekâsız 2'ye 2 dünya; lobiyi denemek için "Yeni dünya kur").

**Sıradaki:** ~~lobinin ağ denemesi~~ ✅ → Görkem'in denemesi → gelen geri bildirimler → yeni sürüm (v0.8.0; `test_tools`
false, dışa aktar, `tools/paketle.py`, zip exe ile sunucu + istemci denemesi, push, GitHub Release).

---

## Açık konular (2026-12-13)

- **Görkem'de:** takılı eski sunucu penceresini kapatıp v0.8.1 ile "Oyun kur › Devam ettir"; arkadaşlar da v0.8.1'i
  indirmeli. Lobi, takımlar ve yapay zekâ oyuncular gerçek oyunda henüz baştan sona denenmedi. Sıradaki işi Görkem söyler.
- **Feodal Japonya (CLAUDE.md §4.43):** binalar tek aşama (üç aşamada aynı çizim); yüksek Japon suru (aşama 3) öndeki
  Pazar, Sığınak ve Ambar'ın alt kenarını biraz örtüyor; Değirmen'in su çarkı ve bazı sancaklar çizimde durağan.
- **Köy yaşamı kapalı (§4.20):** yeniden açılırsa yolları Konak'tan çıkan varsayıyor, mahalleli yerleşime göre elden
  geçirilmeli (§4.11).
- **Haritada nehir kural, Köy/Araziler çevresinde yalnızca görsel** (§4.36, §4.40); haritaya başka bir kural eklenecekse
  Görkem'e sorulur.
- Yeni sürüm akışı: `test_tools` false → dışa aktar → `python tools/paketle.py <sürüm>` → zip'ten çıkan exe ile sunucu +
  istemci denemesi → push → GitHub Release (push ve sürüm kararı Görkem'in).

### 6.2 Diğer küçük açık konular
| Konu | Durum / öneri |
|---|---|
| Tahıl açığı | Onur'un köyünde net tahıl −900/sa (nüfus + kahraman tüketimi > tarla üretimi, hız ×100). Denge önerisi olarak konuşulabilir; istenirse "tahılı dolu tut" test aracı |
| Prototip fontları | Eklenmedi (indirme izin ister) |
| Kaydırma | Ordu sayfası (kahraman kartıyla) ve Silahhane paneli 1080'e ancak sığıyor; birlik artarsa `ScrollContainer` |
| `UiText.with_locative` | İsim tamlamasında "n" kaynaştırmasını bilmez ("Tahıl Ambarıda") |
| Test araçları | Dağıtım öncesi `balance.json › test_tools: false` |
| Denge | Onur oynadıkça gözlem toplanıp **öneri** olarak sunulmalı (kendiliğinden değiştirme) |

---

## 5. Çalışma yöntemi ve öğrenilen tuzaklar

- **Onur'un kaydını koru.** Kayda dokunabilecek her headless/Movie Maker çalıştırmasından önce `save.json`'ı oturumun
  scratchpad'ine kopyala, sonra geri koy ve hash karşılaştır. Kayıttaki `save.old-…json` dosyaları Onur'un "Yeni oyun"undan; silme.
- **Geçici test kodu:** `scripts/main.gd`'ye `# GECICI` işaretli satırlar enjekte edilir (scratchpad'deki bir .py ile;
  `EventBus.view_requested.connect(show_view)` satırının arkasına), test sonrası dosya **kendi yedeğinden** geri konur
  ve `grep -c GECICI` 0 olmalı. `git checkout` kullanma. Kullanışlı enjeksiyonlar: seviyeleri ayarla, `show_view.call_deferred("village")`,
  `var cam: IsoCamera = $World/VillageView/Camera` + `cam.focus_on(...)`, `cam.size = …`, `EventBus.selection_requested.emit.call_deferred(...)`.
  Görüntüleri PIL ile kırpıp birleştirerek karşılaştır.
- **Satır içi betiklerde ters eğik çizgi kayboluyor:** Bash heredoc içindeki Python'da `\` + satır sonu (GDScript satır devamı)
  tek satıra birleşiyor veya harf olarak `n` oluyor. Ters eğik çizgi içeren düzenlemeleri Write ile scratchpad'e yazılmış
  bir .py dosyasından yap (`chr(92)`); sonra `git grep -nP '[^\t\n]\t{2,}(and|or|\+|\*)'` ile birleşmiş satır ara.
- **Uzun satır içi Python** bu ortamda bozuluyor. Betiği scratchpad'e yaz, `python <yol>` ile çalıştır; her değişiklikte
  `assert a in t` ile eşleşmeyi doğrula; bağımlı adımları `&&` ile zincirle. Bir betik yarıda kalırsa önceki dosyaların
  yazılmış olabileceğini unutma (yeniden çalıştırmadan önce hangi düzenlemenin uygulandığını kontrol et).
- **Headless girdi testi:** `get_viewport().push_input(event, true)`; fizik ışını tıklamadan sonra birkaç `physics_frame` bekler.
- **Godot/GDScript notları:** `Variant`'tan tür çıkarımı hata verir (`var x: float = d["k"]`, `var v: Vector3 = … * d["k"]`,
  `var n: int = [..][i]`); tamsayı bölmesi uyarısı için `floori(a / 2.0)`; `set_pressed_no_signal` düğme grubunu güncellemez;
  `String.to_upper` Türkçe i'yi bilmez (`UiText.upper_tr`); düğmeler `focus_mode = NONE`; üye değişkene `Node.new()` verip
  sonra üzerine yazmak sızıntı uyarısı üretir (tip ver, sonra ata); düğüm özellik adıyla (`position`) parametre adı kullanma;
  `CheckBox`/`CheckButton` temanın mavi düğme stilini alır → `theme_type_variation = &"GhostButton"`.
- **Testlerde** `TestCase.new_state()` baskınları ve maceraları kapalı, kahramanı ölü kurar; ilgili testler açıkça açar
  (`with_hero(s)`). Sürüm testlerinde `CURRENT_VERSION >= N` kullan (tam eşitlik bir sonraki sürümde kırılır).
- Her adım sonunda Onur'a: ne değişti + Godot'da ne test etmeli (Türkçe, kısa). Effort uyarısı verilmez (Görkem hep High kullanır).
