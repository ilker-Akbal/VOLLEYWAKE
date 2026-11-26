# Kalıcı yükseltmeler ve teçhizat

Ana menüdeki **Upgrades** mevcut kademe, üst sınır, önceki ve sonraki değer, kredi fiyatı ve gereken kariyer zaferini gösterir. **Hangar → Arsenal** ise sahip olunan silahları ve destekleri kuşanır, yeni teçhizat açar ve ekipmana özel ayar kademeleri satar. Savaş içindeki XP seçimleri yalnız o tur boyunca etkilidir. [Yükseltme ekranı](media/phase9/upgrades-en.png) · [Cephanelik](media/phase9/arsenal-en.png)

| Aile | Açılış seviyesi | Kademe | İlk / son kademe fiyatı | Toplam kredi | Üst sınır etkisi |
|---|---:|---:|---:|---:|---|
| Core Health | Başlangıç | 20 | 110 / 1.389 | 9.841 | +60 gövde canı |
| Weapon Damage | Başlangıç | 30 | 150 / 6.523 | 54.922 | Taban hasara +%45 |
| Fire Rate | Başlangıç | 20 | 135 / 1.705 | 12.079 | Taban ateş hızına +%32 |
| Critical Power | 3 | 30 | 170 / 7.393 | 62.247 | Kritik çarpanı 1,60× → 2,65× |
| Shield Array | 1 | 10 | 220 / 669 | 4.094 | +3 parça, +5 dayanıklılık, profil öncesi tam parça açısına +2,29° |
| Shield Drive | 3 | 20 | 190 / 2.399 | 16.997 | +0,68 radyan/sn, profil öncesi yenilenme süresinden 1,40 sn düşer |
| Drone Power | 8 | 20 | 125 / 1.578 | 11.184 | Dron hasarına +%70 |
| Crystal Gain | 5 | 10 | 260 / 791 | 4.839 | Oynanıştan kazanılan temel kristallere +%30 |
| **Toplam** | | **160** | | **176.203** | |

Bir sonraki kademe fiyatı, mevcut kademe `r` ve ailenin taban fiyatıyla hesaplanır.

```text
round(base × (1 + 0.17r + 0.032 × max(0,r−5)² + 0.085 × max(0,r−14)²))
```

İlk beş kademe doğrusal artar. Altıncı ve on beşinci kademelerden itibaren eğrinin eğimi artar. Sekiz ailenin her fiyatı bir öncekinden büyüktür. Crystal Gain küsuratları profil yüzdelik defterinde birikir, küçük ödüller sonraki turlara katkı yapar. Bu bonus ücretli kristal bakiyesine uygulanmaz. [Fiyatlar ve kapılar](../resources/balance/campaign.tres) · [Bütün kademe fiyatları](qa/phase9/progression-model.json)

## Ekipman kararı

Başlangıçta bir silah ve bir destek yuvası vardır. Pulse ücretsizdir. En ucuz savunma seçeneği 100 kredilik yörünge kalkanıdır. Örneğin yönlendirilmiş ilk rota 125 kredi verdi. Bununla 110 kredilik gövde kademesi veya kalkan alınabilir. Yeni bir silah daha çok hasar tipi sunar. Güçlü bir destek ise silah yuvası tüketmeden onarım, savunma veya dron sağlayabilir.

Açılan her ekipmanın üç kalıcı ayar kademesi vardır. Bir sonraki ekipman ayarı `(max(100, açılış fiyatı) + 50) × (mevcut ayar + 1)²` kredi tutar. Ayar, başlangıç silah veya destek derecesini artırır. 160 aile kademesinin toplamına teçhizat alımları ve ayarlar dahil değildir. Dolu bir yuvada değiştirme işlemi çıkarılacak parçanın adını gösterir. Son silah çıkarılamaz. [Silah ve destek kataloğu](../resources/balance/arsenal.tres)

Kalkanın en fazla altı parçası bulunabilir. Her parça için yarım açı üst sınırı 0,28 radyandır. Altı parçada teorik üst sınır çemberin yaklaşık %53,5’idir. Dayanıklılık tükenince bütün parçalar en az 1,8 saniye yenilenir. Sentinel dengeli, Titan daha geniş ve daha yavaş yenilenen, Phantom dar ve hızlı, Accumulator daha dayanıklı bir profildir. Koruma için kalkan kuşanılır veya maç içinde geçici olarak seçilir.

Kalıcı alımda profil kilidi altında güncel bakiye, kapı, sınır ve beklenen kademe tekrar kontrol edilir. Yinelenen aynı istek tek ödeme üretir. Kuşanma işlemi beklenen yuva dizisini doğrular. İki bağımsız Godot sürecinde aynı sonuç ve aynı satın alma yarıştırıldı. [Mali işlem testleri](../tests/profile_contention.gd) · [Savaş sistemi](COMBAT_REDESIGN.md)
