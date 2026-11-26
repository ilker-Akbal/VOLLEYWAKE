# Kredi, kristal ve ilerleme ekonomisi

İlk sabit tohumlu tur 31,40 saniyede 125 kredi verdi. Bir gövde kademesi 110, ilk yörünge kalkanı 100 kredi tutar. Kalıcı savaş gücü ve yeni silahlar kredilerle alınır. Kazanılmış ve satın alınmış kristaller, mevcut kozmetik ve premium ekonomi içinde ayrı bakiyeler olarak tutulur. Sekiz kalıcı yükseltme ailesinin 160 kademesi toplam **176.203 kredi** tutar. [İlk tur kaydı](qa/phase9/campaign-routes.json) · [Bütün maliyetler ve etkiler](UPGRADE_SYSTEM.md)

## Bir tur nasıl ödenir?

| Olay | Kredi |
|---|---:|
| Anlamlı aktif saniye | 0,95 × mod katsayısı, aşağı yuvarlanır |
| İmha / ilave elit / ilave boss | 2 / 12 / 20 |
| Kariyer zaferi, tekrar oynamada da | 14 |
| İlk tamamlama | 38 |
| Her yeni en iyi yıldız | 8 |
| Dünyanın ilk final zaferi | 100 ek |
| Endless | Zaman katsayısı 2,25 · geçilen sektör başına 3 |
| Boss Rush | Zaman katsayısı 1,48 · yenilen boss başına 5 |

Katılım için en az iki toplam isabet veya imha gerekir. Normal turda en az 12 aktif saniye gerekir. Yenilmiş bir boss bu süre şartını karşılar. Ödüllendirilebilir süre, isabet ve imha toplamının dört katıyla sınırlıdır. Yenilgi ve yarıda bırakmada anlamlı katılım ile daha önce yenilmiş bossların getirisi kaydedilir. Üç saniyelik kısa tur vakası sıfır kredi üretti. Collector, taban ödeme hesaplandıktan sonra destek derecesi başına %4 kredi ekler. İlk zafer, yeni yıldızlar ve dünya bonusu aynı yerel işlemde saklanır. [Ödeme hesabı](../scripts/campaign/career.gd)

## Üç dakikalık gerçek saat karşılaştırması

Üç sentetik pilot normal 60 Hz fizik döngüsünde aynı 180,009 saniyelik monoton saatte çalıştı. Başlangıç durumu 60 tamamlanmış seviye, Pulse + Gatling, yörünge kalkanı, 6 gövde, 8 hasar, 5 ateş hızı kademesiydi. Her seçim 1,8 saniye, yeni tur arası 3 saniye bekledi. Açık tur ölçüm bitiminde normal kayıt yolu üzerinden kapatıldı. Kariyer yeni açık seviyeler üzerinden ilerledi. [Ham süre ve kredi sayaçları](qa/phase9/credit-clock.json) · [Ölçüm kodu](../tests/credits_clock.gd)

| Mod | Aktif sn | Kredi | Aktif dakikada | Geçen dakikada | Kariyere oran, aktif / geçen | Tur / yenilgi |
|---|---:|---:|---:|---:|---:|---:|
| Kariyer | 150,45 | 383 | 152,74 | 127,66 | 1,00× / 1,00× | 3 / 0 |
| Endless | 160,78 | 615 | 229,50 | 204,99 | 1,50× / 1,61× | 1 / 0 |
| Boss Rush | 146,35 | 745 | 305,43 | 248,32 | 2,00× / 1,95× | 2 / 1 |

Zaman katsayısı, imha ve ilk tamamlama gibi diğer ödüllerle birleşir. Bir dakikanın gözlenen getirisi oyuncunun hedef, ekipman, kariyer seviyesi ve seçim sürelerine bağlıdır. Farm modları kredi sağlar, yeni kariyer seviyesi açmak için kariyer zaferi gerekir.

## İlerleme modeli

Model dokuz senaryo için 9000–9063 aralığında 64’er tohum kullanır. Süreler ve ilk zafer ödemeleri, çalışan Godot oyununda kaydedilen 300 rotadan gelir. Kazanma olasılığı yeni başlayan için ilk/son seviyede %80/%41, düşük beceride %74/%34, ortalamada %91/%63, deneyimlide %98/%90 varsayılmıştır. Başarısız girişimler ilgili galibiyet süresinin %35–89’u sürer. Yalnız kariyerde yan mod payı sıfır, ortalamada %18, yan mod ağırlıklı senaryoda %48’dir. Her zaferden sonra uygun en ucuz aile kademesi alınır. Yeni ekipman ve kozmetik harcamaları bu hesapta bütçelenmemiştir.

Tablodaki her satır, o senaryo için medyan bitiş süresine karşılık gelen tek tutarlı hesaptır. Saat çiftleri **aktif / geçen** süreyi verir. Son sütun, 900 yıldız, eksik kademeler için serbest mod kredisi ve 160 kalıcı kademe için tahmindir. “İlk yükseltme” ilk kademenin alındığı ana kadar geçen dakikadır.

| Senaryo | İlk yükseltme, dk | İlk 300, saat | Yeniden deneme | Kazanılan kredi | Alınan kademe | 900 yıldız + 160 kademe, saat |
|---|---:|---:|---:|---:|---:|---:|
| Yeni başlayan | 1,58 | 11,45 / 13,61 | 210 | 91.237 | 141 | 54,60 / 66,49 |
| Düşük beceri | 1,30 | 13,09 / 15,46 | 268 | 98.046 | 144 | 105,08 / 127,89 |
| Ortalama | 1,23 | 9,02 / 10,82 | 95 | 84.307 | 138 | 21,39 / 25,71 |
| Deneyimli | 0,65 | 5,91 / 7,33 | 19 | 65.059 | 127 | 14,93 / 17,70 |
| Yalnız kariyer | 1,23 | 7,64 / 9,23 | 95 | 63.381 | 126 | 25,60 / 31,01 |
| Endless ağırlıklı | 1,23 | 13,41 / 15,69 | 95 | 142.662 | 154 | 23,13 / 27,62 |
| Boss Rush ağırlıklı | 1,23 | 13,41 / 16,30 | 95 | 167.857 | 158 | 23,13 / 28,23 |
| Ödeme yapmayan | 1,23 | 9,02 / 10,82 | 95 | 84.307 | 138 | 21,39 / 25,71 |
| Ödüllü reklamı seçen | 1,23 | 9,02 / 11,19 | 95 | 84.307 | 138 | 21,39 / 26,08 |

Ortalama senaryo ilk geçişte **704/900 yıldız** topladı. Kalan yıldızlar için 505 tekrar denemesi ve 11,93 ek saat hesaplandı. Kalan **36.496 kredi** için ölçülen Endless temposu kullanıldı. Ortalama modelde 900 yıldız ve 160 kademe 25,71 saat sürüyor. Düşük beceri modelindeki 127,89 saatlik ustalık hedefi, gerçek oyuncu testinde izlenecek bir denge sorusudur. [Dokuz senaryonun altı kilometre taşı ve varsayımları](qa/phase9/progression-model.json) · [Model kodu](../tools/campaign_economy.py)

| Ortalama modelde tamamlanan seviye | Aktif saat | Geçen saat | Yeniden deneme | Toplam kredi | Alınan kademe |
|---|---:|---:|---:|---:|---:|
| 10 | 0,11 | 0,14 | 1 | 1.309 | 9 |
| 30 | 0,46 | 0,57 | 5 | 5.192 | 27 |
| 50 | 0,96 | 1,19 | 12 | 10.021 | 45 |
| 100 | 2,31 | 2,80 | 23 | 23.137 | 78 |
| 200 | 5,43 | 6,54 | 53 | 52.132 | 116 |
| 300 | 9,02 | 10,82 | 95 | 84.307 | 138 |

Modelin yıldız olasılıkları ve tekrar deneme tercihleri insan gözleminden gelmiyor. Gelirin ve güç seçimlerinin beceri geliştikçe birbirini nasıl etkilediğini ölçmek için gerçek oyuncularla ilk yükseltme, 10/30 geçişi, bırakılan seviye ve ustalık için geri dönüş izlenmeli.

## Ödüllü reklam ve isteğe bağlı hızlandırma

Mevcut ödüllü reklam yalnız açık oyuncu seçimiyle, kazanılan temel kristale bağlı miktarda ve en fazla dört kristal verir. İki tam ekran arasında en az 120 saniye ve 30 dakikada en fazla üç ödüllü fırsat vardır. Aynı tohumda normal savaş ödülü ve kazanma kuralları reklamsız modelle birebir korunur. Reklam seçen örnek hesapta 60 tamamlanmış gösterimin her biri 22 saniye sürer. Toplam üst sınır **240 kristal**, ilave süre 22,0 dakikadır. Ödülün bunun yerine gösterim başına 20 kredi olması **1.200 kredi**, hesabın 300 seviyedeki normal gelirine yaklaşık %1,42 eklerdi. Bu kredi ödülü tasarım senaryosudur. [Politika ve sonuç akışı](../tests/phase_eight_ads.gd)

Gelecekte denenebilecek bir atölye teklifi **100 kristal → 150 kredi** şeklindedir. Örneğin teklif ilk gövde kademesini karşılar. Seviye, yıldız veya mod kapısı vermez. Uygulamaya alınırsa harcanan kristal kaynağı ve verilen kredi tek kimlikli, tekrar edilemez yerel işlemde tutulmalıdır. Mevcut satın alma kuralı, yeterliyse kazanılmış bakiyeden, aksi halde yalnız yeterli ve kullanılabilir ücretli bakiyeden harcar. Harcama onayında kaynağı ve kalan bakiye görünmelidir. Tüketilmiş kristalin kalan kısmı veya bundan alınan kredi yeniden kurulum ve platform değişiminde mağazadan geri getirilemeyebilir. Bu sürüm sekiz SKU kullanır. Teklif ve reklamla kredi kazanımı canlı Market’e eklenmemiştir. [Ürün kataloğu](../resources/store/products.json) · [Yerel satın alma ve kurtarma](PURCHASE_RECOVERY_SUPPORT.md)
