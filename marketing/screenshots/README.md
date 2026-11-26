# Gerçek oyun ekran görüntüleri

Bu dosyalar GeriGonder 0.6.0’ın Windows üzerinde çalışan Godot GL Compatibility çizicisinden alındı. Her dil ve ekran sınıfı kendi viewport’unda çalıştı. Kamera, test profili ve tohumlu pilot çekim aracına aittir. Kişisel kayıt yolu boştur. Bu çekimlerin fiziksel telefon veya iPad görüntüsü olarak kullanılmaması gerekir. [Çekim kayıtları](sources.json)

| Dosya sırası | Sahnede görünen | Gerçek kaynak |
| --- | --- | --- |
| 01 | Kalkan üzerinde kusursuz yakalama | `perfect-catch` |
| 02 | Ters yöne gönderilen salvo ve kusursuz karşılık | `perfect-return` |
| 03 | Sonsuz modda kullanılan güç dizilimi | `power-combo` |
| 04 | Boss Serisi’nde Muhafız saldırısı | `boss-counter` |
| 05 | Hangarda altın çekirdeğin kilitli görünüm önizlemesi | `hangar` |
| 06 | Mod seçiminde Boss Serisi, Muhafız ve Mimar | `modes` |

`phone` 1080 × 1920, `tablet7` 1200 × 1920, `tablet10` 1600 × 2560 boyutundadır. `en` ve `tr` alt klasörleri hem arayüzü hem de güç adlarını ilgili dilde taşır. Temiz kareler oyun içi HUD’u ve menüleri korur. Piksel değerleri motorun tamamen opak çıktısıyla aynıdır. Mağaza kopyaları RGB PNG olarak kaydedilmiştir. Ekran görüntüleri, oyun sanatları ve yazı tiplerinin kaynakları GeriGonder deposundadır. [Görsel kimlik ve font lisansları](../brand/README.md)

## Mağaza yerleşimi

Altı ayrı telefon karesinde çekim aracı HUD’u, oyun olay yazılarını ve duraklatma düğmesini çizim sırasında kapatır. Arenaya sonradan piksel silme uygulanmaz. Bu altı yazısız kare İngilizce çekim oturumundan gelir ve görüntü üzerinde yerelleştirilecek sözcük içermez. [HUD’suz savaş kareleri](hud-free/phone/en/)

Telefon posterlerinde başlık bandı yüksekliğin %12,24’üdür. Bu bant oyun resminin dışında kalır. Altı renklendirilmiş başlık kurgu sırasını takip eder. Gerçek kaynak kadrajı kırpılmadan ve orantısı bozulmadan eklenir. İki temas sayfası ve galeride kullanılan daha hafif WebP dosyaları bu posterlerden üretilir. [İngilizce altılı görünüm](../store/google/en-overview.jpg) · [Türkçe altılı görünüm](../store/google/tr-overview.jpg) · [İki dilde alternatif metin](../store/google/ALT_TEXT.md)

Google Play’in büyük ekran rehberi oyuna ait olmayan ek metinleri dışarıda bırakmayı ister. Mağaza için hazırlanan 7 inç sınıfı 1440 × 2560, 10 inç sınıfı 2160 × 3840 pikseldir. Gerçek 5:8 tablet kadrajının tamamı 9:16 tuvalde, kendi renkleriyle ve nötr kenar payıyla görünür. Altı görselin başlıklı tablet yorumları yalnız yerel tasarım karşılaştırması için `store/tablet-concepts` altındadır. [Google Play görsel gereksinimleri](https://support.google.com/googleplay/android-developer/answer/9866151?hl=en) · [Google’a uygun dosyalar](../store/google/)

Depo kökünde gerçek motor çekimleri hazır olduğunda seri yeniden üretilir. Verilen en, boy, oran ve RGB kanal kontrollerine ek olarak doğrulayıcı her kompozisyonun oyun bölümünü aynı ölçeğe getirilmiş gerçek kare ile piksel piksel karşılaştırır. Dosya SHA-256 değerleri ve kayıtlı güçler manifestte yer alır.

```powershell
python -B tools/marketing/screenshots.py
python -B tools/marketing/screenshots.py --verify-only
```

Yalnız HUD’suz telefon serisini yeniden almak için ayrı klasöre yazan çekim yolu kullanılabilir.

```powershell
python -B tools/marketing/capture.py stills --hide-hud --size phone --lang en
python -B tools/marketing/screenshots.py --refresh-hud-free
```
