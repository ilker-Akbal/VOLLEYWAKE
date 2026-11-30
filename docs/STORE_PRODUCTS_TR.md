# Mağaza ürünleri · VOLLEYWAKE 1.0.0

Google Play ve App Store aynı sekiz kimliği kullanır. USD tutarları yayıncının değerlendireceği önerilerdir. Ülke, vergi ve yerel fiyatı mağaza belirler. Oyunun satın alma düğmesi mağazanın yerelleştirilmiş fiyatı, para birimi ve güncel ödeme seçeneği geldiğinde açılır. Uygulama fiyatı yeniden biçimlendirmez. [Ortak katalog](../resources/store/products.json) · [Xcode test kataloğu](../tools/ios/VolleyWake.storekit)

| Kimlik | Tür | Türkçe ad / English name | Teslim | Öneri (USD) |
|---|---|---|---|---:|
| `crystals_100` | Tüketilebilir | 100 Kristal / 100 Crystals | 100 kristal | 0.99 |
| `crystals_550` | Tüketilebilir | 550 Kristal / 550 Crystals | 550 kristal | 4.99 |
| `crystals_1200` | Tüketilebilir | 1200 Kristal / 1200 Crystals | 1200 kristal | 9.99 |
| `crystals_2500` | Tüketilebilir | 2500 Kristal / 2500 Crystals | 2500 kristal | 19.99 |
| `crystals_5500` | Tüketilebilir | 5500 Kristal / 5500 Crystals | 5500 kristal | 39.99 |
| `crystals_12000` | Tüketilebilir | 12000 Kristal / 12000 Crystals | 12000 kristal | 79.99 |
| `remove_ads` | Kalıcı | Reklamları Kaldır / Remove Ads | Şerit ve zorunlu geçiş reklamları kapanır | 3.99 |
| `starter_pack` | Kalıcı | Başlangıç Paketi / Starter Pack | core_starter ve trail_starter, 0 kristal | 2.99 |

## Mağaza açıklamaları

Play için uzun açıklama, App Store Connect için 45 karakteri geçmeyen kısa açıklama aşağıdadır. Yerel StoreKit yapılandırması aynı kısa metni kullanır. [Apple yerelleştirme sınırları](https://developer.apple.com/help/app-store-connect/reference/in-app-purchases-and-subscriptions/in-app-purchase-information/)

### crystals_100

Cüzdanına 100 kristal ekler. Kristallerin kullanım süresi dolmaz. / Adds 100 crystals to your wallet. Crystals do not expire.

App Store TR · 100 kristal ekler. Süre sınırı yoktur.
App Store EN · Adds 100 crystals with no expiry.

### crystals_550

Cüzdanına 550 kristal ekler. Kristallerin kullanım süresi dolmaz. / Adds 550 crystals to your wallet. Crystals do not expire.

App Store TR · 550 kristal ekler. Süre sınırı yoktur.
App Store EN · Adds 550 crystals with no expiry.

### crystals_1200

Cüzdanına 1200 kristal ekler. Kristallerin kullanım süresi dolmaz. / Adds 1200 crystals to your wallet. Crystals do not expire.

App Store TR · 1200 kristal ekler. Süre sınırı yoktur.
App Store EN · Adds 1200 crystals with no expiry.

### crystals_2500

Cüzdanına 2500 kristal ekler. Kristallerin kullanım süresi dolmaz. / Adds 2500 crystals to your wallet. Crystals do not expire.

App Store TR · 2500 kristal ekler. Süre sınırı yoktur.
App Store EN · Adds 2500 crystals with no expiry.

### crystals_5500

Cüzdanına 5500 kristal ekler. Kristallerin kullanım süresi dolmaz. / Adds 5500 crystals to your wallet. Crystals do not expire.

App Store TR · 5500 kristal ekler. Süre sınırı yoktur.
App Store EN · Adds 5500 crystals with no expiry.

### crystals_12000

Cüzdanına 12000 kristal ekler. Kristallerin kullanım süresi dolmaz. / Adds 12000 crystals to your wallet. Crystals do not expire.

App Store TR · 12000 kristal ekler. Süre sınırı yoktur.
App Store EN · Adds 12000 crystals with no expiry.

### remove_ads

Şerit ve zorunlu geçiş reklamlarını kalıcı olarak kaldırır. Ödüllü reklamlar isteğe bağlıdır. / Permanently removes banners and interstitial ads. Rewarded ads remain optional.

App Store TR · Şerit ve geçiş kapalı. Ödüllü isteğe bağlı.
App Store EN · No banners or forced ads. Rewards optional.

### starter_pack

Fırlatma Uçurtması çekirdeğini ve Çifte Flama izini kalıcı olarak açar. / Permanently unlocks the Launch Kite core and Twin Pennant trail.

App Store TR · Fırlatma Uçurtması ve Çifte Flama açılır.
App Store EN · Unlocks the Launch Kite and Twin Pennant.

## Ürün başına kabul

Altı tüketilebilir için satın alma öncesi bakiyeyi kaydedin. Lisans kartı veya Sandbox ile bir adet alın. İlgili satırdaki miktarı tam bir kez görmelisiniz. Aynı işlemi yeniden bildirin, uygulamayı kapatıp açın ve bakiyeyi karşılaştırın. Tüketim tamamlandığında aynı ürün tekrar satın alınabilmelidir.

`remove_ads` için yeniden kurulumdan sonra aynı mağaza hesabıyla Market → Satın alımları geri yükle eylemini kullanın. Şerit ve zorunlu geçiş kapanmalı, ödüllü reklam oyuncunun seçimine bağlı kalmalıdır. `starter_pack` için aynı işlemin ardından iki görünümü tek tek kuşanın. İkinci geri yüklemeden sonra kristal ve sahiplik sayısını karşılaştırın.

Tüketilmiş kristallerin kalan bakiyesi silinme, cihaz değişimi ve platform değişiminde kurtarılamayabilir. Market bu bilgiyi ödeme öncesinde gösterir. [Play testi](PLAY_BILLING_TEST_TR.md) · [StoreKit testi](STOREKIT_TEST_TR.md)
