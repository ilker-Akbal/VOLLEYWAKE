# Volleywake · marka taslakları

Volleywake, GeriGonder 0.6.0 için geçici uluslararası isimdir. Basın ve mağaza taslaklarında birinci yön olarak **Catch shield / Yakalama kalkanı** kullanılır. Ticari isim, son işaret ve mağaza kullanımı yayıncının onayını bekler. [Logo karşılaştırması](concepts.png) · [İkon karşılaştırması](../icons/concepts.png)

| Yön | Siluet ve anlam | Küçük ölçekte okunacak ana biçim |
| --- | --- | --- |
| Catch shield · Yakalama kalkanı | Turkuaz yay tehdit yönünü karşılar. İçte bir enerji tanesi vardır. Altın çıkış yayı kesen boşluğa oturur. | Açık çember ve tek çıkış |
| Turn salvo · Ters salvo | Mercan giriş ve altın dönüş, nişan değişiminin iki parçasını çizer. Aradaki boşluk iki ayrı atışı gösterir. | Bükülmüş V |
| Wake core · İz çekirdeği | Öne giden fasetli çekirdek, arkada iki sıkıştırılmış yay bırakır. | Kristal ve çift dalga |

## Logoyu kullanma

Koyu yüzey için açık yazılı `lockup-dark`, açık yüzey için koyu yazılı `lockup-light` dosyasını seçin. `master.svg` birinci yönün saydam, ölçeklenebilir birleşimidir. `on-ink.png` ve `on-paper.png` kendi zeminleriyle gelir. Tek renk baskı için `mono.svg`, küçük alan için `symbol.svg` kullanın. Yatay alan daraldığında sembolü ayrı kullanın. Kilitli birleşimde oran, eğim ve harf aralığını koruyun. Çevresinde en az yazının büyük harf yüksekliğinin yarısı kadar boşluk bırakın. [SVG master](master.svg) · [Üç özgün yön](directions/)

Yazı işareti için açılı uçlara ve kesilmiş köşelere sahip özgün harf yolları çizildi. Lacivert `#0B1420` ve koyu petrol `#102D38` zemin, turkuaz `#55E8D0` kalkan, altın `#FFD071` depolanan enerji, mercan `#FF716A` gelen atış ve kırık beyaz `#F5F2E8` yazı için ayrıldı. Tek renk varyantta biçimler arasındaki boşluk aynı anlatımı taşır.

## Mağaza ve launcher dosyaları

- Üç ikonun her birinde 1024 × 1024 RGB master, SVG ve 32, 48, 64, 128, 192 piksel PNG vardır. Karşılaştırma panosunun altında 32, 48 ve 64 piksel sürümleri gerçek ölçü oranıyla görünür. [İkon dizini](../icons/)
- Google Play ikonu 512 × 512, 8 bitlik dört kanallı PNG’dir. Tam yüzey opaktır. Köşeleri mağaza maskeler. Üç feature graphic 1024 × 500, 8 bit RGB PNG olarak üretilir. `en` ve `tr` yerelleştirilmiş, `clean` yazısız marka illüstrasyonudur. [Play ikonu](../icons/play-512.png) · [İngilizce görsel](../store/feature/en.png) · [Türkçe görsel](../store/feature/tr.png) · [Google Play görsel özellikleri](https://support.google.com/googleplay/android-developer/answer/9866151?hl=en)
- Android kaynak örneğinde 108 dp tasarım alanı üzerinde arka plan, saydam ön katman ve tek renk tema maskesi bulunur. Tüm boyalı ön katman pikselleri merkezdeki 66 dp çaplı daire içindedir. `res/mipmap-anydpi-v26` uyarlanabilir katmanları, `v33` tek renk katmanı da tanımlar. API 24–25 için beş yoğunlukta sıradan kare PNG hazırlanmıştır. Onaydan sonra Android üretim projesinde ayrı bir launcher önizlemesi yapılır. [Android kaynakları](../icons/android/) · [Android adaptive icon kılavuzu](https://developer.android.com/develop/ui/compose/system/icon_design_adaptive)
- iOS varsayılan görünüm adayı `AppIcon.appiconset` içinde 1024 × 1024 opak RGB PNG ve Xcode katalog tanımıyla gelir. Ek görünümler ve gerçek cihazdaki maske, yayıncı tasarımı onayladıktan sonra macOS üzerinde değerlendirilir. [Xcode katalog örneği](../icons/ios/AppIcon.appiconset/) · [Apple ikon rehberi](https://developer.apple.com/design/human-interface-guidelines/app-icons)

## Kaynaklar ve kullanım

Semboller, harf geometrisi, yörünge çizgileri, çekirdek fasetleri ve tüm renk kompozisyonları bu proje için vektör olarak çizildi. Store feature, oynanışı soyutlayan bir marka illüstrasyonudur. Gerçek oyun kareleri ayrı ekran görüntüsü ve video klasörlerindedir. Marka ve oyun mülkiyeti ile basın kullanımı için yayıncının basın kiti koşulları geçerlidir.

İkincil başlıklarda Barlow Condensed Bold, açıklamalarda Barlow Regular, boyut bilgilerinde Space Mono Regular kullanılır. Tüm karakterler, Türkçe noktalı harfler dahil, SVG içinde vektör yoludur. Dosyalar sistem yazı tipine, internetten çekilen görsele veya üçüncü taraf raster görsele ihtiyaç duymaz. Yazı tiplerinin telif ve SIL Open Font License 1.1 belgeleri dağıtıma dahildir. [Barlow Condensed](licenses/Barlow-OFL.txt) · [Barlow Regular](licenses/BarlowRegular-OFL.txt) · [Space Mono](licenses/SpaceMono-OFL.txt)

## Yeniden üretme

Depo kökünden Python 3.10+ kullanın. Bu üretimde Pillow 10.4.0, fontTools 4.25.0 ve resvg-py 0.5.0 (resvg 0.48.1) kullanıldı. Yalnız yerel pazarlama klasörleri yazılır.

```powershell
python -m pip install --target build/phase-7/brand-renderer Pillow==10.4.0 fontTools==4.25.0 resvg-py==0.5.0
python -B tools/marketing/brand.py --title VOLLEYWAKE
python -B tools/marketing/brand.py --verify-only
```

Kontrol, dosyaları çözer, SVG yol bağımsızlığını, üç küçük boyut serisini, alfa kanalını, Play'in 1.024 KiB sınırını ve feature grafiklerinin boyutunu denetler. Çıktılardaki renk ve biçim karşılaştırmaları yerel görsel kontroldür. Mağaza dönüşümü ve marka hatırlanırlığı için kullanıcı örneklemi henüz sıfırdır.
