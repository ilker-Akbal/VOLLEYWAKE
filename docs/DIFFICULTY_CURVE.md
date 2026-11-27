# İstasyon savaşında zorluk eğrisi

0.9.1 kariyerinde yönlendirme ve tutuşu 60 Hz sabit fizik adımında sınadık. Aşağıdaki süreler, ücretsiz bir profilin ilk 300 galibiyetine aittir. [Kontrol ve performans raporu](PHASE_09_CONTROL_UPDATE.md)

Zorluk bandı eşzamanlı düşman sayısını, grup sayısını, kotayı, düşman mermi hızını, saldırı hazırlıklarının sıklığını ve hedefleri değiştirir. Her dünyanın destesi, sıra değişimleri ve saldırı geometrisi aynı bandın içindeki karşılaşmalara farklı öncelikler verir. İlk üç seviyenin destesi dar tutulur. Değerler merkezi kariyer kaynağındadır. [Denge kaynağı](../resources/balance/campaign.tres)

| Seviye | Beceri aşaması | Eşzamanlı düşman | Grup / temel kota | Dayanma tabanı, sn | Mermi hızı | Baskı | Kazanan rotada süre, en kısa / medyan / en uzun sn |
|---|---|---:|---:|---:|---:|---:|---:|
| 1–10 | Öğrenme | 3 | 2 / 5 | 33 | 0,90× | 0 | 23,02 / 30,49 / 42,43 |
| 11–30 | Temel beceri | 4 | 2 / 6 | 43 | 0,96× | 1 | 31,75 / 39,23 / 50,95 |
| 31–60 | Kombinasyonlar | 5 | 3 / 6 | 60 | 1,00× | 2 | 30,65 / 51,26 / 72,63 |
| 61–120 | Orta | 6 | 3 / 7 | 66 | 1,035× | 3 | 39,37 / 61,56 / 79,57 |
| 121–180 | İleri | 7 | 3 / 8 | 74 | 1,065× | 4 | 37,95 / 69,80 / 86,02 |
| 181–240 | Uzman | 8 | 3 / 8 | 81 | 1,085× | 5 | 41,80 / 69,50 / 87,02 |
| 241–300 | Endgame | 9 | 3 / 9 | 90 | 1,10× | 6 | 44,98 / 77,35 / 96,02 |

Kota bazı konumlarda bir artar. Dayanma hedefi konuma göre 0–6 saniye uzar. Elit ve boss sahnelerinde refakatçiler normal dalga sınırına eklenebilir. Düşmanların saldırı uyarıları ortak bir zaman aralığı rezerve eder. Yapay zekânın hazırlık alt sınırı 0,57 saniyedir. Sürülerin hazırlığı 0,65, topçularınki 1,43 saniyedir. Ağır zırh, prizma zayıflığı ve bossların iki sağlık eşiği, doğru silah ve hedef seçimlerinin önemini artırır. [Karşılaşmalar](CAMPAIGN_DESIGN.md) · [Düşman zamanlaması](../scripts/enemies/wave_director.gd)

## Gerçek simülasyon rotaları

Her seviye için tam savaş 60 Hz’de, tohum `49100 + seviye` ile oynandı. Pilot yalnız oyuncu girdilerini ve sunulan güçleri kullandı. İlk profille başladı ve yol boyunca kazandığı kredilerle yükseltme aldı. Dört kalkan profilini sıra ile denedi. **300/300 zafer**, ilk ödüllerin tekrar ödeme kontrolü ve 9/10/29/30 açılış sınırları geçti. İlk geçişte 798 yıldız kazanıldı. Pilot oyundan kazandığı kredilerle Tesla, Beam ve Critical Module satın alıp kuşandı. Eksik yıldızı olan 76 seviyede 84 ek savaşla **900/900** yıldıza ulaştı. Hiçbir tekrar ilk zafer bonusunu yeniden ödemedi. Sekiz uyarlanmış görev ve alıştırma rotası da çalıştırıldı. Bu rotalar birer kazanma örneği sunar. Her cihaz, tohum ve insan becerisi için kazanma oranı ölçmez. [Seviye başına süre, isabet, can, taslak, yıldız ve ödeme](qa/phase9-control/campaign-routes.json) · [Pilot](../tests/station_pilot.gd)

Aynı tohumlarda ve kalıcı kademesiz istasyonla dokunmayan oyuncu ve basılı tutup nişan alan pilot karşılaştırıldı. Hasar, onarımdan önceki kümülatif kayıptır. Dokunmayan profil sekiz düzeyin tamamında yenildi ve aktif silah atış sayısı sıfırdı.

| Seviye | Dokunmadan yenilgiye kadar, sn | Aktif pilotun galibiyeti, sn | Aktif pilotun aldığı hasar |
|---:|---:|---:|---:|
| 1 | 29,77 | 31,53 | 0 |
| 10 | 30,35 | 44,40 | 10 |
| 30 | 23,33 | 47,40 | 9 |
| 60 | 23,25 | 71,03 | 0 |
| 120 | 25,57 | 80,78 | 18 |
| 180 | 22,43 | 89,63 | 10 |
| 240 | 20,37 | 83,53 | 40 |
| 300 | 21,18 | 97,42 | 18 |

En güçlü savunmalarla bekleyen profiller için ayrıca yedi seviyede dört yasal ekipman birleşimi denendi. 28 koşunun tamamında kredi, yıldız ve yeni seviye sayısı sıfırdı. Birer saatlik sabit adım koşusunda Endless’ta 64 boss, Boss Rush’ta 499 boss ve üç doğal yenilgi kaydedildi. İnsanlarda nişan hassasiyeti ve mücadele süresi henüz ölçülmedi. [Durum ve ödül sayaçları](qa/phase9-control/campaign-routes.json) · [Uzun savaş](qa/phase9-control/ladder-soak.json)
