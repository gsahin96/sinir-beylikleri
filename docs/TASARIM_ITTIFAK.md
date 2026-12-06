# Tasarım: Elçilik ve ittifaklar

Durum: kararlar ve sayılar onaylandı (Görkem, 2026-12-06). Adım 1 (Elçilik binası) ✅, adım 2 (ittifak çekirdeği + arayüz) ✅, adım 3 (destek birlikleri) ✅, adım 4 (ZP takımları, İttifaklar sekmesi, ittifak raporları) ✅, adım 5 (uçtan uca deneme + belgeler) ✅. **Tamamlandı.**
Amaç: çevrimiçide arkadaşlar ittifak kurup yapay zekâ beyliklerine ve diğer oyunculara karşı birlikte oynasın.

## 1. Alınan kararlar

| Konu | Karar |
|---|---|
| Şart | Elçilik 1 olan ittifaka **katılabilir**, Elçilik 3 olan ittifak **kurabilir** (oyuncunun herhangi bir köyündeki en yüksek Elçilik) |
| Üye sınırı | **Sabit 3** (veriden değişir) |
| Zafer Puanı | **İttifak birlikte kazanır**: tur sonunda üyelerin ZP toplamı yarışır; bireysel sıralama da görünür |
| Destek birliği | Var: müttefik köyde kalır ve savunur, **tahılını gönderen öder**, gönderen geri çağırır, ev sahibi geri yollayabilir |
| Saldırı yasağı | Müttefike keşif, yağma ve fetih **gönderilemez**; ittifak kurulunca/katılınca yoldaki saldırılar geri döner |
| Üyelik | Kurucu davet eder, davetli kabul edince katılır; kurucu üye çıkarabilir; herkes ayrılabilir; kurucu ayrılırsa kuruculuk en eski üyeye geçer; son üye ayrılınca ittifak dağılır. Ayrılınca/çıkarılınca destek birlikleri iki yönde de evine döner. Ayrılan/çıkarılan **1 oyun günü** yeni ittifaka katılamaz |
| Tek oyunculu | Elçilik **tabiiyet hakkı** verir: hak Konak'tan Elçilik'e taşınır (her 3 seviyede +1). Eski kayıtta fazla tabi beylik silinmez (yalnızca yenisi alınamaz). İttifak bölümü tek oyunculuda görünmez |
| Görünüm | Haritada müttefik köyleri tek **müttefik renginde** bayrak + etikette ittifak kısaltması (ör. `[KAY]`); İstatistikler'de **İttifaklar** alt sekmesi; müttefike yapılan saldırıların **raporu tüm üyelere** gelir. Sohbet yok |

## 2. Elçilik binası (öneri, onay bekliyor)

| Alan | Öneri |
|---|---|
| Kimlik / ad | `elcilik` / Elçilik |
| En yüksek seviye | 10 |
| Taban maliyet (ker/kil/dem/tah) | 180 / 150 / 110 / 90 (×1,5^seviye, Pazar'a yakın) |
| Taban süre | 330 sn (×1,45^seviye × Konak çarpanı) |
| Gereksinim | Konak 1 (tabiiyet hakkı şimdiki gibi erken açılabilsin) |
| Etkiler | `vassal_levels_per_slot: 3` (Konak'tan taşınır), yeni `alliance: {join_level: 1, found_level: 3}` |
| Arsa | `[11, -9]` (Silahhane'nin aynası), yol `[5,-10] → [11,-9]` |
| Model | `elcilik_model` (`BuildingModel`, 3 aşama, eşikler 0/4/8): 1 bayrak direkli küçük konuk evi, 2 kemerli avlulu iki katlı elçilik + iki sancak, 3 kubbeli büyük elçilik + bayrak sırası (sancaklar ittifak yoksa nötr) |
| Genel Bakış | Altyapı grubu (etkiden; `alliance` taşıyan binalar) |
| Görevler | kurulum 400 · seviye 3 500 (ittifak kurabilir) · 5 700 · 8 ve 10 = 0,6 × o seviyenin ortalama maliyeti (diğer binalardaki kural) |

**Denge etkisi:** Konak 3'te gelen ilk tabiiyet hakkı artık Elçilik 3'te gelir (≈ 600 + 900 + 1.350 kaynak ve birkaç dakika ek inşaat). İstenirse Konak'ta da bırakılabilir (ikisi toplanır); öneri taşımak.

## 3. İttifak çekirdeği

- Veri `data/alliances.json` → `AlliancesDef`: `max_members` 3, `leave_cooldown_days` 1, `name_max_length` 24, `tag_max_length` 4, `max_invites` 5.
- Dünya durumu `GameStateData.alliances: Array[Alliance]` (`id, name, tag, founder, members` (katılma sırasıyla; üyeliğin tek kaynağı), `invites` (oyuncu kimlikleri), `created`). Oyuncuda yalnızca `alliance_cooldown_until`.
- `core/Alliances` (saf): `of`, `are_allied`, `check_free` (Elçilik seviyesi, bekleme süresi), `found, invite, cancel_invite, accept, decline, kick, leave`; katılınca yeni müttefikler arasındaki yoldaki saldırılar döner (`_turn_back_allied_moves`); üye çıkınca destekleri eve gönderme adım 3'te `_remove_member`'e eklenecek.
- Saldırı yasağı: `Pvp.check_target` → `Pvp.FAIL_ALLIED`; varışta da denetlenir (yolda ittifak kurulduysa sefer savaşmadan döner).
- Komutlar (`Commands.SPECS`): `found_alliance(name, tag)`, `invite_to_alliance(player_id)`, `cancel_alliance_invite(player_id)`, `accept_alliance(alliance_id)`, `decline_alliance(alliance_id)`, `kick_from_alliance(player_id)`, `leave_alliance()`. Tek oyunculuda `FAIL_SINGLE_PLAYER`. (Yeniden adlandırma uygulanmadı.)
- Sunucu görüntüsü: tüm ittifaklar herkese açık (ad, kısaltma, üyeler); davetler yalnızca davet edilene ve ittifak üyelerine.

## 4. Destek birlikleri

- Yeni sefer türü `Expedition.TYPE_SUPPORT` (hedef müttefik köyü; kahraman **gönderilemez**, ilk sürümde; Göçer/Subaşı gönderilemez). Varışta birlikler hedef köyde `VillageState.support: Array[SupportGroup]` (`owner, from_village, troops`) olarak kalır (aynı köyden gelenler birleşir).
- **Savunma:** `Raids.defend` köydeki birliklere destekleri ekler. Güç doğrusal olduğu için her birimin donanım çarpanı adet ağırlıklı ortalama alınır (toplam güç birebir aynı). Kayıp oranı herkese aynı; her sahibin kaybı ayrı yuvarlanır. Hamam iyileşmesi ev sahibinin Hamam'ıyla, savunma puanı ve kahraman deneyimi gibi kazançlar öldürülen düşmandan **birlik payı oranında** sahiplere bölünür. Raporda destekler ayrı satır grubu ("Destek · Oyuncu"), sahibine de rapor gider.
- **Tüketim:** destek birliklerinin tahılı gönderen köyün tüketimine eklenir (`Economy.army_upkeep`). Gönderen köy açlığa düşerse terk önce köydeki birliklerden, köyde birlik yoksa o köyün desteklerinden olur.
- **Geri çağırma / geri yollama:** komutlar `recall_support {host_village}` (sahibi; bağlam köyü desteğin çıktığı köy), `send_back_support {from_village}` (ev sahibi; bağlam köyü ev sahibi köy); dönüş normal dönüş seferi (`TYPE_RETURN`), yol süresi en yavaş birlikle. Kahraman deneyimi desteklere bölünmez (yalnızca ev sahibinin kahramanı).
- Destek alan köy fethedilirse destekler evlerine döner. İttifaktan ayrılınca destekler iki yönde evine döner.
- Destekler ev sahibinin köy ekranında ve sağ panelde "Destek birlikleri" altında; gönderenin sağ panelinde "Başka köylerdeki birliklerim".

## 5. Zafer Puanı, sıralama, görünüm

- Tur sonu: her ittifak bir takım (üyelerin ZP toplamı), ittifaksız oyuncu ve her beylik kendi başına. `Victory.standings` takım satırları da üretir; `round_result`'ta kazanan takım (ittifak kimliği + adı + üyeler). Tur sonu penceresi: "Kayılar kazandı! (sen de üyesin)".
- İstatistikler › **İttifaklar**: sıra, ittifak [kısaltma], üye sayısı, ZP toplamı, günde, nüfus, saldırı, savunma, bölge; satır açılınca üyeler.
- Harita: müttefik köyleri `visuals.json › map_tile.params.ally_color` (yeşil), etiket "Köy / Oyuncu [KAY]"; bölge sınırı merkezi tutanın rengi kuralı aynı (müttefikse müttefik rengi).
- Raporlar: müttefike gelen yağma/fetih raporu (savunma tarafı) tüm üyelere kopya, `ally_copy: true` ("Müttefik: Ali'nin X köyüne saldırı").

## 6. Uygulama adımları (her biri çalışır halde, ayrı commit)

1. ✅ **Elçilik binası** (tek oyunculuda da çalışır): veri, arsa + yol, low-poly model, visuals, tabiiyet hakkı taşıma, görevler, Genel Bakış. Kayıt sürümü değişmez.
2. ✅ **İttifak çekirdeği + arayüz**: `alliances.json`, `Alliance`, `core/Alliances`, komutlar, saldırı yasağı, kayıt **v24** (`alliances`, oyuncuda `alliance`), sunucu görüntüsü; Elçilik panelinde ittifak bölümü (kur, davet et, kabul/ret, üyeler, çıkar, ayrıl), haritada müttefik rengi.
3. ✅ **Destek birlikleri**: sefer türü, köyde destekler, savunma, tüketim, geri çağırma/yollama, kayıt **v25**; arayüz (gönderme, sağ panel, rapor satırları).
4. ✅ **ZP takımları + İttifaklar sekmesi + ittifak raporları**; tur sonu penceresi.
5. ✅ **Uçtan uca ağ denemesi** (`tools/net_alliance_smoke.gd`: iki oyuncu ittifak kurar, saldırı reddedilir, destek gönderilir, beylik saldırısında destek savunur), Nasıl Oynanır, `docs/SUNUCU.md`, CLAUDE.md §4.30.
