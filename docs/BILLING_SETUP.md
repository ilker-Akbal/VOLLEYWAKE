# VOLLEYWAKE 0.7.0 ve Google Play Billing

Faz 8B adayında doğrulanan iki lisans derleme yolu, güncel sekiz ürün ve gerçek mağaza testi koşulları [Play Console kurulum rehberinde](PLAY_CONSOLE_SETUP.md) yer alır.


**Teslim edilen monetizasyon APK’sı Google Play Billing 9.1.0 ile bağlantı, ürün ayrıntıları ve sahip olunan ürün sorgularını kullanır. Ödeme penceresi yalnız ayrı bir lisans testi derlemesinde açılabilir.** Araştırma APK’sı ve Windows sürümü çevrimdışı çalışır. Yayıncı hesabı, ürün yayını, lisans test cihazı ve çalışan doğrulama hizmeti gerektiren uçtan uca adımlar uygulama sahibinin kontrolündedir.

## Sürüm seçimi

Godot’un önerdiği `godot-google-play-billing` adayının kararlı 3.3.0 sürümü, bağlantı, ürün sorgusu, satın alma, bekleyen işlemler, hesap bağlama ve istemci üzerinden tüketim/onay API’lerini içeriyor. VOLLEYWAKE’te hesap bağını ve miktarı her geri yükleme olayında kontrollü biçimde aktarmak ve ödeme sonlandırmayı tek sunucu işlemine bağlamak için proje içindeki küçük Java köprüsünü seçtik. Adayın AAR’ı ayrıca paketlenmez. Köprü gerçek Google Maven `com.android.billingclient:billing:9.1.0` bağımlılığına karşı derlenir. İncelenen AAR’ın SHA-256 değeri `d28286d4e4c18725510980de01211d9b72501e7146d96817fa0c9999af9b0d22`. Tüm çözülmüş sürümler `tools/admob/gradle.lockfile` içinde. Godot 4.7.2, JDK 17, Gradle 8.14.3, AGP 8.13.2, compile/target 36 kullanılır. Gönderim günü Google’ın geçerli kütüphane takvimini ve hedef API şartını kontrol edin. [Godot rehberi](https://docs.godotengine.org/en/stable/tutorials/platform/android/android_in_app_purchases.html) · [Aday sürüm](https://github.com/godot-sdk-integrations/godot-google-play-billing/releases/tag/3.3.0) · [Google sürüm notları](https://developer.android.com/google/play/billing/release-notes) · [Destek takvimi](https://developer.android.com/google/play/billing/deprecation-faq)

## Derleme ve paket ayrımı

| Çıktı | Paket kimliği | Mağaza davranışı |
| --- | --- | --- |
| Windows ve araştırma APK | Android’de `com.gerigonder.arcade` | Ortak market gezinilir. Sağlayıcı ve fiyat yoktur. |
| Monetizasyon test APK | `com.gerigonder.arcade` | Gerçek Billing, UMP ve resmî demo reklamları. Ödeme kapalı. |
| Release doğrulama APK/AAB | `com.gerigonder.arcade.verification` | Aynı native bileşenlerin release derlemesi. Ayrı kimlik nedeniyle ana uygulamanın ürünlerini kullanamaz. |
| Yerel production AAB | `com.gerigonder.arcade` | Varsayılan derlemede Billing ve reklam SDK’ları yoktur. |
| Yetkili lisans testi APK | `com.gerigonder.arcade` | Ayrı preset, `billing_license` özelliği ve native manifest kapısı. |

```powershell
.\tools\Export.ps1 -Target MonetizationTest
.\tools\Export.ps1 -Target Verification
python -B tools/admob/verify_bundles.py
```

Yerel çıktılar `build/phase-8a/` içindedir. Doğrulama komutu verification ve production AAB’lerini birlikte inceler. İki paketi de üretmek için `Export.ps1 -Target Both` kullanılabilir. SDK’lı, ana paket kimlikli debug APK ve araştırma APK aynı Android uygulama yuvasını paylaşır. Geçiş için ayrılmış test profili kullanın.

## Ürünler ve fiyat

Play Console’da uygulama sahibinin etkinleştireceği tek seferlik INAPP ürün kimlikleri ortak `resources/store/products.json` kataloğuyla bire bir eşleşir. Altı kristal paketi `crystals_100`, `crystals_550`, `crystals_1200`, `crystals_2500`, `crystals_5500`, `crystals_12000` tüketilebilirdir. `remove_ads` ile `starter_pack` kalıcıdır. Başlangıç paketi, aynı hesapta bir kez 250 kristal ve iki kozmetik verir. Her ürün için etkin standart tek seferlik satın alma seçeneği, dağıtım bölgesi, ad, açıklama ve fiyat gerekir. Yalnız mağazanın döndürdüğü uygun standart satın alma seçeneğinin biçimlendirilmiş fiyatı görüntülenir. Bölge veya ürün eksikse ilgili düğme erişilemez. [Tek seferlik ürünler](https://developer.android.com/google/play/billing/one-time-products) · [Ürün sorgusu ve satın alma](https://developer.android.com/google/play/billing/integrate)

## Native sözleşme

Godot singleton adı `VolleyPlayBilling`. Tek sinyal `billing_event(kind: String, json_text: String)`. Bağlantı Android ana iş parçacığında yönetilir. Hazır bağlantıda sekiz ürün sorgulanır ve sahip olunan tek seferlik ürünler geri alınır. Yeniden bağlanma, ön plana dönüş ve oyuncunun geri yükleme düğmesi sonuçların tekrar işlenmesine izin verir.

| Giriş veya olay | Veri |
| --- | --- |
| `connectStore()`, `releaseStore()` | `connection` olayında `state` ve Google `code` döner. |
| `queryProducts(ids_json)` | `products` olayı `items`, `unfetched`, `code` taşır. Ürün başına `id`, `title`, `description`, `price`, `currency` ve `price_micros` gelir. |
| `canLaunch()`, `launchPurchase(id, account_id)` | Oyuncu onayından sonra güncel fiyat tekrar sorgulanır ve gösterilen seçenekle eşlenir. Hash biçimli 64 haneli takma hesap bağı `setObfuscatedAccountId` ile Google’a iletilir. |
| `restorePurchases()` | `purchases` olayı `source=restore` veya `update` ile döner. Her satır ürün, token, hesap bağı, miktar, sağlayıcı durumu ve onay bitini içerir. |
| `flow` | `launched`, `cancelled`, `failed`, `unavailable` ve Google yanıt kodu. `ITEM_ALREADY_OWNED` sonrasında geri yükleme mevcut işlemi uzlaştırır. |
| `saveStoreSession(value)`, `readStoreSession()` | Cihaza özgü oturum belirteci Android Keystore AES-GCM ile şifrelenir. Boş değer kaydı temizler. Yedekleme ve cihaza aktarım kuralları şifreli tercihi hariç tutar. Kurtarma kodunu oyuncu kendisi saklar. |

Sunucu, oyuncu hesabı, gerçek Google ürün kimliği, miktar, token ve PURCHASED durumunu Developer API ile doğrular. Ledger’a kalıcı yazım tamamlandıktan sonra tüketilebilir ürünü sunucu tüketir, kalıcı ürünü sunucu onaylar. Tekrar teslim, kesinti ve yeniden denemede aynı token ikinci hak üretmez. PENDING işlemler hak sağlamaz. Google’ın üç günlük onay süresi PURCHASED geçişinde başlar. Lisans testinde saat hızlandırılmıştır. İade ve geri alma sunucu bildirimi ve periyodik uzlaştırmayla işlenir. Token, kurtarma kodu ve oturum gizlisi uygulama günlüğüne yazılmaz. [Sunucu entegrasyonu](https://developer.android.com/google/play/billing/backend) · [Google güvenlik önerileri](https://developer.android.com/google/play/billing/security) · [VOLLEYWAKE doğrulama servisi](PURCHASE_BACKEND.md)

## Yerel Android kanıtını yeniden üretme

Aşağıdaki komutlar Windows’ta Android API 36 x86_64 Google APIs 16 KiB ve Google Play sistem imajlarıyla çalışır. SDK’da Emulator, platform-tools ve Build Tools 36.0.0, Python ortamında Pillow ve psutil gerekir. Ölçüm aracı her çalışmada yalnız yeni bir proje emülatörü yaratır. Hazır Android cihazlara bağlanmaz. Her AVD ayrı ADB sunucusu, geçici kullanıcı alanı ve salt okunur açılış kullanır.

~~~powershell
.\tools\Export.ps1 -Target Both
python -B tools/admob/verify_bundles.py
python -B tools/billing/build_probe.py
python -B tests/android_phase_eight.py --probe build/phase-8a/qa/credential-test.apk --bundle-splits --profiles
python -B tests/android_phase_eight.py --play-store --probe build/phase-8a/qa/credential-test.apk
~~~

Ayrı debug imzalı test APK’sı, yüklü oyunun Android Keystore AES-GCM yazma, okuma, aynı değerin yeni nonce ile şifrelenmesi, tahrif edilmiş verinin reddi ve silme davranışını sınar. Aynı instrument Google’ın gerçek istemcisine bağlantı, ürün ayrıntıları ve sahip olunan ürün sorgusu yapar. Çıkışa yalnız cevap kodları ve öğe sayıları alınır. Araştırma kitine ve dağıtılan uygulamaya bu test APK’sı girmez.

Süreler `am start -W`, bellek ana menü açıldıktan sonraki tek `dumpsys meminfo` PSS örneğidir. İsteğe bağlı kalite ölçümü oyunun normal ayar menüsünü kullanır ve gerçek SurfaceFlinger sunum zamanlarını örnekler. JSON ve Android ekran görüntüleri `build/phase-8a/qa/device16k/` ve `device-play/` altında yazılır.

Son paketler API 36’da 4 KiB Play Store ve 16 KiB Google APIs emülatörlerinde sınandı. Lisans hesabı bulunmayan iki imajda gerçek Play hizmeti bağlantı için 3, ürün ve sahiplik sorguları için −1 döndürdü. Ürün ve satın alma sayıları sıfırdı. Android Keystore instrument’i iki imajda geçti. 16 KiB imajda her iki AAB’nin beşer kurulum parçası da gerçek mağaza ve kostüm ekranlarına ulaştı. [İmzalar, koşullar, gerçek sonuçlar ve Android ekranları](media/phase8a/android-native-qa.json)

## Yetkili Google Play lisans testi

1. Yayıncı ana paket kimliğiyle Play Console uygulamasını, etkin ürünleri, ilgili test bölgesini ve lisans test hesabını hazırlar. Ayrılmış, Play Store içeren cihazda satın almayı yapacak hesap lisans test listesinde bulunmalıdır. Test kanalına erişim tek başına lisans test hesabı sağlamaz. [Google test hesabı ve satın alma araçları](https://developer.android.com/google/play/billing/test)
2. Doğrulama servisi gerçek, yetkilendirilmiş Google Play Developer API erişimiyle HTTPS uç noktasında çalışmalıdır. Geçici özel çalışma kopyasında `resources/store/service.cfg` içindeki `[verifier]` bölümüne yalnız herkese açık origin ve RSA doğrulama anahtarı girilir. Servis hesabı, özel anahtar ve sunucu sırları APK’ya girmez. Cihazdan sunucu adresi değiştirilemez. [Sunucu kurulumu](PURCHASE_BACKEND.md)
3. Yetkili testçi doğrulandıktan sonra özel derleme ortamında `VOLLEYWAKE_PLAY_LICENSE_TESTER_CONFIRMED=1` tanımlayıp `.\tools\Export.ps1 -Target MonetizationTest -EnableLicenseCheckout` çalıştırın. Herkese açık HTTPS adresi, geçerli RSA anahtarı, ayrı Godot özelliği ve manifest kapısı gereklidir. Google’ın istemci API’si deneme hesabını ödeme penceresinden önce kesin olarak bildirmez. Ödeme sayfasında ilgili test hesabı ve **test ödeme aracı** görünmelidir. Gerçek ödeme aracı görünürse işlemi iptal edin. [Google lisans testleri](https://developer.android.com/google/play/billing/test)
4. Mağazadan yerelleştirilmiş fiyatı ve biçimi kaydedin. Test onayı, ret, kullanıcı iptali, yavaş onaylanan/iptal edilen ödeme, işlem sırasında uygulamayı kapatıp açma ve aynı ürünün tekrar teslimini sınayın. Kalıcı ürün için tekrar yüklemede geri yükleme, tüketilebilir için tekrar satın alma, başlangıç paketinin tek seferlik verilmesi ve sunucu iade işleminden sonraki bakiyeyi kontrol edin. Yalnızca vaka durumu, ürün, test kanalı ve tarih kaydedin. [Google test senaryoları](https://developer.android.com/google/play/billing/test)
5. Yerel sahte sağlayıcı ve doğrulayıcı testleri, imzalı APK’nın hesabı olmayan emülatördeki davranışı ve lisans hesabıyla gerçek Play sonuçları ayrı raporlanır. Bu fazdaki yerel AAB ve özel test export’u herhangi bir mağazaya yükleme yapmaz.

## Ürün konsoluna giriş için fiyat adayları

| Ürün | Tür ve teslim | Önerilen ABD taban fiyatı |
| --- | --- | ---: |
| crystals_100 | Tüketilebilir, 100 kristal | $0.99 |
| crystals_550 | Tüketilebilir, 550 kristal | $3.99 |
| crystals_1200 | Tüketilebilir, 1.200 kristal | $7.99 |
| crystals_2500 | Tüketilebilir, 2.500 kristal | $14.99 |
| crystals_5500 | Tüketilebilir, 5.500 kristal | $29.99 |
| crystals_12000 | Tüketilebilir, 12.000 kristal | $59.99 |
| remove_ads | Kalıcı banner ve geçiş reklamı kaldırma | $3.99 |
| starter_pack | Tek seferlik 250 kristal, Fırlatma Uçurtması ve Çifte Flama | $1.99 |

Yerelleştirme, vergiler ve gerçek tutarlar yayıncı mağaza konsolunda belirlenir. Oyun fiyat etiketini native ürün metadatasından alır.
