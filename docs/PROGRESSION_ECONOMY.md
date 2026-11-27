# Kredi, kristal ve ilerleme ekonomisi

0.9.1 ölçümleri, basılı tutup nişan alan ücretsiz pilotun gerçek savaş sonuçlarına dayanır. Dokunmadan tamamlanan bir bekleme koşusu kredi, kristal veya yıldız kazandırmaz. [Kontrol raporu](PHASE_09_CONTROL_UPDATE.md)

İlk sabit tohumlu tur 31,53 saniyede 125 kredi verdi. Bir gövde kademesi 110, ilk yörünge kalkanı 100 kredi tutar. Kalıcı savaş gücü ve yeni silahlar kredilerle alınır. Kazanılmış ve satın alınmış kristaller, mevcut kozmetik ve premium ekonomi içinde ayrı bakiyeler olarak tutulur. Sekiz kalıcı yükseltme ailesinin 160 kademesi toplam **176.203 kredi** tutar. [İlk tur kaydı](qa/phase9-control/campaign-routes.json) · [Bütün maliyetler ve etkiler](UPGRADE_SYSTEM.md)

## Bir tur nasıl ödenir?

| Olay | Kredi |
|---|---:|
| Anlamlı aktif saniye | 0,95 × mod katsayısı, aşağı yuvarlanır |
| İmha / ilave elit / ilave boss | 2 / 12 / 20 (Boss Rush’ta boss başına 11) |
| Kariyer zaferi, tekrar oynamada da | 14 |
| İlk tamamlama | 38 |
| Her yeni en iyi yıldız | 8 |
| Dünyanın ilk final zaferi | 100 ek |
| Endless | Zaman katsayısı 2,25 · geçilen sektör başına 3 |
| Boss Rush | Zaman katsayısı 1,48 · yenilen boss başına 5 |

Süre ve imha kredisi için en az bir doğrudan silah isabeti ve isabetlerle imhaların toplamında en az iki olay gerekir. Normal turda en az 12 aktif saniye gerekir. Yenilmiş bir boss bu süre şartını karşılar. Ödüllendirilebilir süre, isabet ve imha toplamının dört katıyla sınırlıdır. Yenilgi ve yarıda bırakmada anlamlı katılım ile daha önce yenilmiş bossların getirisi kaydedilir. Üç saniyelik kısa tur vakası sıfır kredi üretti. Collector, taban ödeme hesaplandıktan sonra destek derecesi başına %4 kredi ekler. İlk zafer, yeni yıldızlar ve dünya bonusu aynı yerel işlemde saklanır. [Ödeme hesabı](../scripts/campaign/career.gd)

## Üç dakikalık gerçek saat karşılaştırması

Üç sentetik pilot normal 60 Hz fizik döngüsünde aynı 180,015 saniyelik monoton saatte çalıştı. Başlangıç durumu 60 tamamlanmış seviye, Pulse + Gatling, yörünge kalkanı, 6 gövde, 8 hasar, 5 ateş hızı kademesiydi. Her seçim 1,8 saniye, yeni tur arası 3 saniye bekledi. Açık tur ölçüm bitiminde normal kayıt yolu üzerinden kapatıldı. Kariyer yeni açık seviyeler üzerinden ilerledi. [Ham süre ve kredi sayaçları](qa/phase9-control/credit-clock.json) · [Ölçüm kodu](../tests/credits_clock.gd)

| Mod | Aktif sn | Kredi | Aktif dakikada | Geçen dakikada | Kariyere oran, aktif / geçen | Tur / yenilgi |
|---|---:|---:|---:|---:|---:|---:|
| Kariyer | 150,45 | 382 | 152,34 | 127,32 | 1,00× / 1,00× | 3 / 0 |
| Endless | 160,78 | 617 | 230,25 | 205,65 | 1,51× / 1,62× | 1 / 0 |
| Boss Rush | 138,62 | 704 | 304,73 | 234,65 | 2,00× / 1,84× | 2 / 1 |

Zaman katsayısı, imha ve ilk tamamlama gibi diğer ödüllerle birleşir. Bir dakikanın gözlenen getirisi oyuncunun hedef, ekipman, kariyer seviyesi ve seçim sürelerine bağlıdır. Farm modları kredi sağlar, yeni kariyer seviyesi açmak için kariyer zaferi gerekir.

## İlerleme modeli

Model dokuz senaryo için 9000–9063 aralığında 64’er tohum kullanır. Süreler ve ilk zafer ödemeleri, Godot oyununda kaydedilen 300 rotadan gelir. Kazanma olasılığı yeni başlayan için ilk/son seviyede %80/%41, düşük beceride %74/%34, ortalamada %91/%63, deneyimlide %98/%90 varsayılmıştır. Başarısız girişimler ilgili galibiyet süresinin %35–89’u sürer. Yalnız kariyerde yan mod payı sıfır, ortalamada %18, yan mod ağırlıklı senaryoda %48’dir. Her zaferden sonra uygun en ucuz aile kademesi alınır. Yeni ekipman ve kozmetik harcamaları bu hesapta bütçelenmemiştir.

Tablodaki her satır, o senaryo için medyan bitiş süresine karşılık gelen tek tutarlı hesaptır. Saat çiftleri **aktif / geçen** süreyi verir. Son sütun, 900 yıldız, eksik kademeler için serbest mod kredisi ve 160 kalıcı kademe için tahmindir. “İlk yükseltme” ilk kademenin alındığı ana kadar geçen dakikadır.

| Senaryo | İlk yükseltme, dk | İlk 300, saat | Yeniden deneme | Kazanılan kredi | Alınan kademe | 900 yıldız + 160 kademe, saat |
|---|---:|---:|---:|---:|---:|---:|
| Yeni başlayan | 0,81 | 11,31 / 13,45 | 210 | 90.322 | 141 | 53,70 / 65,36 |
| Düşük beceri | 0,85 | 12,92 / 15,28 | 274 | 96.805 | 143 | 105,94 / 128,57 |
| Ortalama | 0,75 | 8,89 / 10,69 | 90 | 83.256 | 138 | 21,32 / 25,59 |
| Deneyimli | 0,65 | 5,83 / 7,24 | 19 | 64.285 | 126 | 14,87 / 17,62 |
| Yalnız kariyer | 0,75 | 7,53 / 9,09 | 90 | 62.524 | 125 | 25,68 / 31,03 |
| Endless ağırlıklı | 0,75 | 13,23 / 15,46 | 90 | 141.030 | 154 | 22,90 / 27,27 |
| Boss Rush ağırlıklı | 0,75 | 13,23 / 16,44 | 90 | 165.429 | 158 | 22,90 / 28,25 |
| Ödeme yapmayan | 0,75 | 8,89 / 10,69 | 90 | 83.256 | 138 | 21,32 / 25,59 |
| Ödüllü reklamı seçen | 0,75 | 8,89 / 11,06 | 90 | 83.256 | 138 | 21,32 / 25,96 |

Ortalama senaryoda ilk geçişte 697 yıldız toplandı. Eksik yıldızlar için 503 tekrar ve 11,81 ek saat hesaplandı. Kalan 38.137 kredi ölçülen Endless temposuyla tamamlandı. Ortalama modelde tam ustalık 25,59 saat, düşük beceri modelinde 128,57 saat sürdü. [Dokuz senaryonun sonuçları](qa/phase9-control/progression-model.json) · [Model](../tools/campaign_economy.py)

| Ortalama modelde tamamlanan seviye | Aktif saat | Geçen saat | Yeniden deneme | Toplam kredi | Alınan kademe |
|---|---:|---:|---:|---:|---:|
| 10 | 0,12 | 0,15 | 3 | 1.373 | 9 |
| 30 | 0,44 | 0,55 | 4 | 5.051 | 27 |
| 50 | 0,87 | 1,07 | 5 | 9.480 | 44 |
| 100 | 2,22 | 2,69 | 16 | 22.621 | 77 |
| 200 | 5,21 | 6,28 | 40 | 50.774 | 115 |
| 300 | 8,89 | 10,69 | 90 | 83.256 | 138 |

Modelin yıldız olasılıkları ve tekrar deneme tercihleri insan gözleminden gelmiyor. Gelirin ve güç seçimlerinin beceri geliştikçe birbirini nasıl etkilediğini ölçmek için gerçek oyuncularla ilk yükseltme, 10/30 geçişi, bırakılan seviye ve ustalık için geri dönüş izlenmeli.

## Ödüllü reklam ve isteğe bağlı hızlandırma

Mevcut ödüllü reklam yalnız açık oyuncu seçimiyle, kazanılan temel kristale bağlı miktarda ve en fazla dört kristal verir. İki tam ekran arasında en az 120 saniye ve 30 dakikada en fazla üç ödüllü fırsat vardır. Aynı tohumda normal savaş ödülü ve kazanma kuralları reklamsız modelle birebir korunur. Reklam seçen örnek hesapta 60 tamamlanmış gösterimin her biri 22 saniye sürer. Toplam üst sınır **240 kristal**, ilave süre 22,0 dakikadır. Ödülün bunun yerine gösterim başına 20 kredi olması **1.200 kredi**, hesabın 300 seviyedeki normal gelirine yaklaşık %1,44 eklerdi. Kredi ödülü yalnız bu modelde değerlendirilmiştir. [Politika ve sonuç akışı](../tests/phase_eight_ads.gd)

Gelecekte denenebilecek bir atölye teklifi **100 kristal → 150 kredi** şeklindedir. Örneğin teklif ilk gövde kademesini karşılar. Seviye, yıldız veya mod kapısı vermez. Uygulamaya alınırsa harcanan kristal kaynağı ve verilen kredi tek kimlikli, tekrar edilemez yerel işlemde tutulmalıdır. Mevcut satın alma kuralı, yeterliyse kazanılmış bakiyeden, aksi halde yalnız yeterli ve kullanılabilir ücretli bakiyeden harcar. Harcama onayında kaynağı ve kalan bakiye görünmelidir. Tüketilmiş kristalin kalan kısmı veya bundan alınan kredi yeniden kurulum ve platform değişiminde mağazadan geri getirilemeyebilir. Bu sürüm sekiz SKU kullanır. Teklif ve reklamla kredi kazanımı canlı Market’e eklenmemiştir. [Ürün kataloğu](../resources/store/products.json) · [Yerel satın alma ve kurtarma](PURCHASE_RECOVERY_SUPPORT.md)
