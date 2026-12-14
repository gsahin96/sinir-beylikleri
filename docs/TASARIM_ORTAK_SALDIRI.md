# Tasarım: Ortak saldırı (takım arkadaşlarıyla orduları birleştirmek)

Durum: **uygulandı (2026-12-14).** Ana kararlar Görkem'in; §2'deki ayrıntılar Claude'un önerisiydi, Görkem
"başla" dedi, öyle uygulandı. Ayrıntı ve kod: `docs/mimari/takimlar_lobi.md` §4.50.
Amaç: çevrimiçide takım arkadaşları ordularını haritadaki bir kampta toplayıp tek ordu olarak bir oyuncunun köyüne
saldırsın.

**Bugün olan:** takım arkadaşına gönderilen destek birlikleri yalnızca savunur (`core/Support`, `docs/mimari/takimlar_lobi.md`
§4.30). Saldırı seferi tek oyuncunun tek köyünden çıkar (`Expedition.TYPE_ATTACK`, `Pvp.arrive`). Savunmada farklı
sahiplerin birlikleri zaten birlikte savaşıyor: kayıplar bölüm bölüm, donanım çarpanı adet ağırlıklı, puan sahiplerine
(`Raids.defend`, `Support.defender_factors`, `Support.part_losses`). Ortak saldırı aynı kalıbı saldıran tarafa taşır.

## 1. Alınan kararlar (Görkem, 2026-12-14)

| Konu | Karar |
|---|---|
| Biçim | **Ortak saldırı açılır, ordular haritada bir kampta toplanır**, sonra tek ordu olarak hedefe yürür ve tek savaş yapar. Köyde değil: "herkesin yolunun birleştiği bir noktada, boş bir arazide ordular kamp kurabilir" |
| Kamp yeri | **Açan seçer, oyun önerir:** oyun, katılımcıların köyleriyle hedef arasında yolların buluştuğu boş bir kare önerir; açan kabul eder ya da haritadan başka boş bir kare seçer |
| Kampın güvenliği | **Rakipler kampı görür ve ona saldırabilir** (toplanan ordular dağıtılabilir) |
| Yürüyüş anı | **Açan elle başlatır** ("Saldır"); sabit bekleme süresi yok |
| Hedefler | **Yalnızca oyuncu köyleri** (rakip takımın; koruma süresindekiler hariç) |
| Ganimet | **Taşıma payına göre:** her oyuncu, sağ kalan birliklerinin taşıma kapasitesi oranında alır |
| Kahraman ve hükümdar | **Katılabilir, bonusları yalnızca kendi grubuna işler** (savunmadaki destek kuralı gibi) |

## 2. Ayrıntılar (öneri, onay bekliyor)

| Konu | Öneri |
|---|---|
| Kim açar, kim katılır | Çevrimiçi takım modunda her oyuncu açabilir; yalnızca takım arkadaşları katılır. Bir oyuncunun aynı anda en fazla 1 açık ortak saldırısı olur (açtığı); katılımcı olarak sınır yok |
| Boş kare | Köy, oba, vaha, göl ve nehir olmayan, başka bir kampın bulunmadığı kare. Önerilen kare: katılımcı köylerinin ve hedefin arasında, en uzak katılımcının kampa yürüyüşünü en kısa tutan ve hedefe makul uzaklıktaki boş kare (ayrıntı uygulamada) |
| Katılma | Takım arkadaşı kendi köyünden kampa "Ortak saldırıya katıl" seferi yollar (normal yürüyüş süresi). Kampa varan grup kampta bekler. Göçer gönderilemez |
| Üst sınır | Açan "Saldır" demezse kamp **24 oyun saati** sonra dağılır, herkes evine döner (`data/` ayarı) |
| İptal | Açan iptal edebilir; her katılımcı kendi grubunu geri çağırabilir (yürüyüşe çıkmadan önce) |
| Yürüyüş | "Saldır" anında kampta olan gruplar tek ordu olarak, en yavaş birliğin hızıyla hedefe yürür; yoldaki (kampa henüz varmamış) gruplar katılamaz, evine döner. Savunan, yaklaşan orduyu tek sancak olarak görür |
| Savaş | `Combat.fight` tek savaş: birlik türü başına saldırı çarpanı, sahiplerin donanım/kahraman/hükümdar çarpanlarının adet ağırlıklı ortalaması; kayıplar her gruba aynı oranla (`part_losses` kalıbı) |
| Fetih | Subaşı'lar katılabilir; sadakat düşüşü bir kez uygulanır. Köy düşerse, sağ kalan Subaşı'sı olan oyunculardan orduya en çok saldırı gücü katanın olur |
| Puan ve rapor | Saldırı puanı sahiplere katkı paylarına göre; her katılımcıya kendi grubunu vurgulayan rapor; savunana tek rapor (saldıran tarafta gruplar ayrı satırlarda) |
| Tahıl | Kampta ve yolda her grubun tüketimi kendi çıkış köyünden (destek kuralı) |
| Kampa saldırı | Rakip kampa yağma seferi yollayabilir: kamptakiler birlikte savunur (Sur, Hamam ve köy bonusu yok; ganimet yok). Kampta kimse kalmazsa ortak saldırı dağılır. Kampa keşif de gönderilebilir |
| Haritada | Kamp karesinde takımın renginde bir kamp/çadır işareti, etiket "Ortak saldırı → hedef"; seçince katılımcılar, kampa varmış ve yoldaki gruplar, "Katıl" / "Saldır" / "İptal" |
| Tek oyunculu | Yok (yalnızca çevrimiçi takım modlarında). YZ takım arkadaşlarının katılması sonraki adım |

## 3. Uygulama planı (adımlar)

1. **Çekirdek:** ortak saldırı durumu (açan, hedef köy, kamp karesi, gruplar `{owner, from_village, troops, hero, ruler,
   arrived}`, durum: toplanıyor / yürüyor), yeni sefer türleri (köyden kampa, kamptan hedefe), birleşik savaş ve
   bölüşüm (`Pvp.arrive`'ın genelleştirilmesi), kampa saldırı, dağılma ve dönüş. Kayıt sürümü artar (v44, göç).
   Testler: birleşik savaş = tek ordunun savaşı, kayıp/ganimet bölüşümü, geç kalan grup, kampın dağıtılması, fetih.
2. **Komutlar ve sunucu:** `open_joint_attack`, `join_joint_attack`, `launch_joint_attack`, `cancel_joint_attack`,
   `recall_joint_group`; görüntüde takımın ve rakiplerin gördüğü kamplar; olaydan sonra katılımcılara görüntü.
3. **Arayüz:** harita karesi panelinde "Ortak saldırı aç" (önerilen kamp vurgulu), kamp paneli, katılma için
   `SendTroops`'ta "Ortak saldırıya katıl", sağ panelde açık ortak saldırılar, yaklaşan ordular, raporlar.
4. **Deneme ve belgeler:** `tools/net_joint_attack_smoke.gd` (iki oyuncu kampta toplanıp üçüncüye saldırır), exe ile
   sunucu denemesi, `dist/OKUBENI.txt`, `docs/mimari/takimlar_lobi.md`'ye yeni bölüm. Sonraki sürümde herkes ve sunucu
   yeni sürüme geçmeli (kayıt ve veri değişir).
