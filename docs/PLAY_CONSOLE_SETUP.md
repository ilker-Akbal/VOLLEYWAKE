# Google Play ürünleri ve lisans testi

Uygulama kimliği **com.gerigonder.arcade**, versionName **0.7.0**, versionCode **7**. Aşağıdaki USD değerleri Faz 8A’nın ABD başlangıç fiyatı önerileridir. Konsola ürün girilmedi. Oyunda gösterilecek yerel fiyat, para birimi ve satın alma seçeneği Google Play’den gelir.

| Play ürün kimliği | Tek seferlik ürün | ABD hedefi | English title and description | Türkçe ad ve açıklama |
| --- | --- | ---: | --- | --- |
| `crystals_100` | Tüketilebilir | $0.99 | 100 Crystals · Adds 100 crystals to your wallet for cosmetic items. | 100 Kristal · Görünümlerde kullanmak üzere cüzdanına 100 kristal ekler. |
| `crystals_550` | Tüketilebilir | $3.99 | 550 Crystals · Adds 550 crystals to your wallet for cosmetic items. | 550 Kristal · Görünümlerde kullanmak üzere cüzdanına 550 kristal ekler. |
| `crystals_1200` | Tüketilebilir | $7.99 | 1,200 Crystals · Adds 1,200 crystals to your wallet for cosmetic items. | 1.200 Kristal · Görünümlerde kullanmak üzere cüzdanına 1.200 kristal ekler. |
| `crystals_2500` | Tüketilebilir | $14.99 | 2,500 Crystals · Adds 2,500 crystals to your wallet for cosmetic items. | 2.500 Kristal · Görünümlerde kullanmak üzere cüzdanına 2.500 kristal ekler. |
| `crystals_5500` | Tüketilebilir | $29.99 | 5,500 Crystals · Adds 5,500 crystals to your wallet for cosmetic items. | 5.500 Kristal · Görünümlerde kullanmak üzere cüzdanına 5.500 kristal ekler. |
| `crystals_12000` | Tüketilebilir | $59.99 | 12,000 Crystals · Adds 12,000 crystals to your wallet for cosmetic items. | 12.000 Kristal · Görünümlerde kullanmak üzere cüzdanına 12.000 kristal ekler. |
| `remove_ads` | Kalıcı | $3.99 | Remove Ads · Permanently removes banners and interstitials. Voluntary rewarded ads remain available. | Reklamları Kaldır · Banner ve geçiş reklamlarını kalıcı olarak kaldırır. İsteğe bağlı ödüllü reklamlar kullanılabilir. |
| `starter_pack` | Kalıcı, tek hibe | $1.99 | Starter Pack · Includes 250 crystals, the Launch Kite core and the Twin Pennant trail. | Başlangıç Paketi · 250 kristal, Fırlatma Uçurtması çekirdeği ve Çifte Flama izi içerir. |

Her kimlik için normal satın alma seçeneğini kullanın. Kiralama, ön sipariş, çoklu adet ve ek indirim teklifi bu katalogda tanımlı değildir. Tüketim ve onay davranışını doğrulama servisi uygular. Satın alma durumunun `PURCHASED` olması, doğru ürün/hesap ve ortam eşleşmesi gerekir. Test işaretli makbuz yalnız lisans adaptörüne uygundur. [Tek seferlik ürünler](https://developer.android.com/google/play/billing/one-time-products) · [Publisher ProductPurchaseV2](https://developers.google.com/android-publisher/api-ref/rest/v3/purchases.productsv2)

## İki derleme komutu

```powershell
.\tools\Export.ps1 -Target MonetizationTest -LicenseRehearsal
.\tools\Export.ps1 -Target MonetizationTest -EnableLicenseCheckout
```

İlk komut, gerçek lisans testiyle aynı `Android License Test` preset’ini, Gradle dizinini, Billing kitaplığını, paket adını ve `billing_license` özelliğini kullanır. Native `LICENSE_CHECKOUT=false` ve dağıtılan doğrulayıcı adresi boştur. Faz 8B’de bu APK derlendi, imza/hizalama ile manifest incelendi ve emülatörde açıldı. Genel `Android Monetization Test` preset’i ödeme başlatamaz. Release doğrulama paketinin `.verification` son eki vardır. Yerel production AAB ana paket adını taşır ve Billing/reklam SDK’sı içermez.

İkinci komut yalnız yayıncı gerçek bir lisans testçisi, etkin ürünler ve hazır lisans servisi sağladıktan sonra kullanılabilir. Güvenilen HTTPS kökeni, lisans servisine ait RSA **genel** anahtarı ve `realm="license"` derleme çalışma alanındaki `resources/store/service.cfg` dosyasına girilir. Yayıncı gerçek test hesabını doğruladığında o PowerShell sürecinde `VOLLEYWAKE_PLAY_LICENSE_TESTER_CONFIRMED=1` tanımlar. Eksik önkoşul derlemeyi durdurur. Ödeme akışını etkinleştiren APK ayrı isimle çıkar. Anahtar ve kimlik dosyalarını uygulama paketine eklemeyin.

## Yetkili mağaza testi

1. Yayıncı Play Console’da uygulamayı ve tek seferlik ürünleri oluşturur, uygun satın alma seçeneğini, ülkeleri, fiyatları ve yerelleştirmeleri etkinleştirir. Test hesabını lisans testi listesine ekleyip cihazda doğru Play hesabını seçer. Gerekirse iç test kanalına katılımı ayrıca düzenler. Test kanalına katılmak tek başına lisans testçisi kaydı sağlamaz. [Google Play Billing test rehberi](https://developer.android.com/google/play/billing/test)
2. Test cihazında ana paket adına sahip adayla gerçek ProductDetails ve yerel fiyatları kontrol eder. Geliştirici test yöntemiyle kapalı bir test satın alımı başlatır. Ödeme ekranında test ödeme yöntemi görünmelidir. Normal kartla ödeme bu doğrulamanın kapsamına girmez.
3. Satın alınan, bekleyen, başarısız, iptal ve iade senaryolarını lisans ortamında kontrol eder. Test token’ının production tarafından reddedildiğini, tüketilebilir ürünü tekrar alabilmeyi, kalıcı ürünü ikinci kez almamayı ve cihaz aktarımını doğrular. Defter ve işçi sonuçlarını kişisel veri içermeden kaydeder.
4. Play App Signing kaydı ve gerçek upload key yönetimi yayıncıya aittir. Bu adayın release APK/AAB imzaları yerel, kısa ömürlü doğrulama anahtarlarına aittir. Gerçek upload key üretilmedi ve mağazaya dosya yüklenmedi. [Android App Bundle imzalama](https://developer.android.com/build/building-cmdline#sign_bundle)
