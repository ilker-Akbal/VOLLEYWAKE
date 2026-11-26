# İstasyon savaşında zorluk eğrisi

Zorluk bandı eşzamanlı düşman sayısını, grup sayısını, kotayı, düşman mermi hızını, saldırı hazırlıklarının sıklığını ve hedefleri değiştirir. Her dünyanın destesi, sıra değişimleri ve saldırı geometrisi aynı bandın içindeki karşılaşmalara farklı öncelikler verir. İlk üç seviyenin destesi dar tutulur. Değerler merkezi kariyer kaynağındadır. [Denge kaynağı](../resources/balance/campaign.tres)

| Seviye | Beceri aşaması | Eşzamanlı düşman | Grup / temel kota | Dayanma tabanı, sn | Mermi hızı | Baskı | Kazanan rotada süre, en kısa / medyan / en uzun sn |
|---|---|---:|---:|---:|---:|---:|---:|
| 1–10 | Öğrenme | 3 | 2 / 5 | 33 | 0,90× | 0 | 22,80 / 32,2 / 43,18 |
| 11–30 | Temel beceri | 4 | 2 / 6 | 43 | 0,96× | 1 | 30,00 / 38,6 / 60,07 |
| 31–60 | Kombinasyonlar | 5 | 3 / 6 | 60 | 1,00× | 2 | 29,78 / 55,0 / 71,97 |
| 61–120 | Orta | 6 | 3 / 7 | 66 | 1,035× | 3 | 39,37 / 61,6 / 95,05 |
| 121–180 | İleri | 7 | 3 / 8 | 74 | 1,065× | 4 | 37,37 / 69,4 / 92,07 |
| 181–240 | Uzman | 8 | 3 / 8 | 81 | 1,085× | 5 | 45,57 / 70,9 / 87,13 |
| 241–300 | Endgame | 9 | 3 / 9 | 90 | 1,10× | 6 | 48,70 / 76,5 / 109,27 |

Kota bazı konumlarda bir artar. Dayanma hedefi konuma göre 0–6 saniye uzar. Elit ve boss sahnelerinde refakatçiler normal dalga sınırına eklenebilir. Düşmanların saldırı uyarıları ortak bir zaman aralığı rezerve eder. Yapay zekânın hazırlık alt sınırı 0,57 saniyedir. Sürülerin hazırlığı 0,65, topçularınki 1,43 saniyedir. Ağır zırh, prizma zayıflığı ve bossların iki sağlık eşiği, doğru silah ve hedef seçimlerinin önemini artırır. [Karşılaşmalar](CAMPAIGN_DESIGN.md) · [Düşman zamanlaması](../scripts/enemies/wave_director.gd)

## Gerçek simülasyon rotaları

Her seviye için tam savaş 60 Hz’de, tohum `49100 + seviye` ile oynandı. Pilot yalnız oyuncu girdilerini ve sunulan güçleri kullandı. İlk profille başladı ve yol boyunca kazandığı kredilerle yükseltme aldı. Dört kalkan profilini sıra ile denedi. **300/300 zafer**, ilk ödüllerin tekrar ödeme kontrolü ve 9/10/29/30 açılış sınırları geçti. İlk geçişte 812 yıldız kazanıldı. Pilot oyundan kazandığı kredilerle Tesla, Beam ve Critical Module satın alıp kuşandı. Eksik yıldızı olan 68 seviyede 71 ek savaşla **900/900** yıldıza ulaştı. Hiçbir tekrar ilk zafer bonusunu yeniden ödemedi. Sekiz uyarlanmış görev ve alıştırma rotası da çalıştırıldı. Bu rotalar birer kazanma örneği sunar. Her cihaz, tohum ve insan becerisi için kazanma oranı ölçmez. [Seviye başına süre, isabet, can, taslak, yıldız ve ödeme](qa/phase9/campaign-routes.json) · [Pilot](../tests/station_pilot.gd)

Aynı tohumda kalıcı kademesiz istasyon ve aynı taslak tercihleriyle iki pilot karşılaştırıldı. İkisinde de otomatik silah ateşi aktiftir. Yönlendiren pilot tehdit, refakatçi, zayıf nokta ve yaklaşan mermilere dokunur. Hasar değerleri, onarımdan önceki kümülatif kayıptır.

| Seviye | Otomatik hedefleme, hasar / sn | Yönlendirmeli, hasar / sn |
|---|---:|---:|
| 1 | 0 / 31,40 | 0 / 31,40 |
| 10 | 53 / 59,57 | 10 / 44,72 |
| 30 | 36 / 51,98 | 27 / 50,73 |
| 60 | 40 / 74,13 | 20 / 71,98 |
| 120 | 54 / 76,93 | 9 / 70,58 |
| 180 | 40 / 90,92 | 10 / 87,72 |
| 240 | 67 / 98,55 | 30 / 80,37 |
| 300 | 72 / 112,23 | 25 / 100,85 |

İlk on seviyede dört optimize rota 30 saniyenin altında bitti. Son banttaki en kısa hedef 48,70 saniye, medyan 76,5 saniyeydi. Aceminin ilk ölümü, yönlendirmeyi keşfetme süresi ve dünya finallerinin tekrar oynanma isteği insan testinde ölçülecek. Bir saatlik ayrı yıpratma koşularında Endless 62 boss gördü. Boss Rush’ta 517 boss ve üç doğal ölüm kaydedildi. [Uzun savaş sayaçları](qa/phase9/ladder-soak.json) · [Süre ve ekonomi varsayımları](PROGRESSION_ECONOMY.md)
