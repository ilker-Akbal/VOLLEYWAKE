# VOLLEYWAKE 1.0.0 veri envanteri

29 Kasım 2026, build 14. Bu envanter yayıncının Google Data Safety ve Apple App Privacy yanıtları için teknik girdidir. Son yanıtlar yayımlanan varyanta, gerçek izin mesajlarına, destek ve gizlilik sayfasına, reklam hesabı ayarlarına ve mağazaların tanımlarına bağlıdır.

| İşlev / veri | Saklama ve aktarım | Yayıncının değerlendireceği konu |
|---|---|---|
| Misafir kariyeri, ayarlar, donanım | Yerel profile ve kurtarma yedeğine yazılır. Bağlanmış veya satın alma için anonim hesap oluşturmuş oyuncuda yıldızlar, kademeler, seçilen donanım ve işlem kayıtları şifreli istekle Firestore’a aktarılır. | Gameplay Content, User ID, App Functionality. |
| İşlem sunucusu etkin varyantta ücretli kristal ve haklar | Firebase UID ile ilişkilendirilen mağaza işlemi doğrulaması, ürün, miktar, iade ve bakiye. Android tokenı veya StoreKit JWS doğrulama sırasında gönderilir. Firestore satın alma dizininde tek yönlü işlem özeti tutulur. | Purchase History, User ID, App Functionality ve kötüye kullanım önleme. |
| Hesap açma ve bağlama | Firebase Auth sağlayıcı kimliği ve sağlayıcının verdiği e-posta/Apple relay. Uygulama parolayı almaz. Credential Manager/AndroidX sistem doğrulamasından uygulamaya biyometrik şablon gelmez. | E-posta, kullanıcı kimliği, amaç hesap yönetimi. SDK manifestleri ve bölgesel yapılandırmayı mağaza formlarında değerlendirin. |
| Ödeme | Google Play veya Apple’ın kendi ödeme ekranı. Oyun kart, banka, ödeme adresi ve mağaza hesap parolası almaz. | Billing/StoreKit, işlem doğrulama, tüketme/onaylama ve geri yükleme. |
| Android GMA ve UMP, yalnız reklamlı derleme | Reklam ağı IP üzerinden yaklaşık konum, cihaz/uygulama hakkında bilgi, reklam etkileşimi, tanı ve performans sinyalleri işleyebilir. İzin kararı UMP üzerinden yönetilir. Trafik şifrelidir. | Reklam, analiz, kötüye kullanım önleme ve sağlayıcıyla paylaşım. Birleştirilmiş manifestte AD_ID ve AD_SERVICES izinleri kaldırılmıştır. Bu tek başına bütün tanımlayıcıların yokluğunu göstermez. [Google Next-Gen veri açıklaması](https://developers.google.com/admob/android/next-gen/privacy/play-data-disclosure) |
| iOS GoogleMobileAds 13.13.0 | İndirilen sürümün manifestinde yaklaşık konum, reklam verisi ve ürün etkileşimi bağlantılıdır. Device ID bağlantılı ve takip amaçlı olarak işaretlenir. Performans, çökme ve diğer tanı verileri bağlantısız olarak listelenir. | SDK beyanını, gerçek ayarları ve ATT kararını Xcode Privacy Report ile birlikte inceleyin. [Google iOS veri açıklaması](https://developers.google.com/admob/ios/privacy/data-disclosure) |
| iOS UMP 3.1.0 | Sağlayıcı manifesti yaklaşık konum, performans ve ürün etkileşimi beyan eder. Bu üç kayıt bağlantısız ve takip dışı olarak işaretlidir. | Kullanılan izin formu, bölge, reklam seçenekleri ve üçüncü taraf alıcıları. [Google iOS UMP](https://developers.google.com/admob/ios/privacy) |
| Araştırma / destek | Araştırma kaydı açık bir oyuncu eylemiyle yerel CSV üretir. Üretim paketinde araştırma girişi yoktur. Destek düğmesi yayıncının destek sayfasını açar. | Kullanıcının ayrı olarak göndermeyi seçtiği e-posta, ekran görüntüleri ve destek saklama süresini yayıncı belirler. |

## iOS gerekçe ve SDK denetimi

| Uygulama manifestindeki API | Gerekçe | Kodda kullanım |
|---|---|---|
| FileTimestamp | C617.1 | Godot FileAccess/DirAccess uygulamanın eriştiği dosyaların zamanlarını okur. Kapsam uygulama kapsayıcısıdır. |
| SystemBootTime | 35F9.1 | Godot monoton saatinden kare, girdi ve oturumlar içindeki süre farkları ölçülür. |
| DiskSpace | E174.1 | Godot’un dosya yazma ve alan uygunluğu yolu. |

Google SDK manifestleri uygulama manifestinden ayrıdır. İncelenen GMA ayrıca SystemBootTime 35F9.1, UserDefaults CA92.1 ve DiskSpace E174.1 bildirir. UMP, UserDefaults CA92.1 bildirir. Uygulama düzeyinde kendi toplama dizisi boş, takip varsayılanı kapalıdır. Takip etkin bir yapılandırmada yayıncı gerçek takip alanlarını verir. Godot’un oluşturduğu gerekçeler karşılaştırılır, paketlerin kendi manifestleri korunur. Arşivi `audit_archive.py` ile doğrulayın, Xcode’un birleşik raporunu üretin ve Organizer Validate App sonucunu kaydedin. [Apple manifestleri](https://developer.apple.com/documentation/bundleresources/privacy-manifest-files) · [Apple üçüncü taraf SDK imzaları](https://developer.apple.com/support/third-party-SDK-requirements/)

## Sürümler ve lisanslar

| Bileşen | Sürüm / lisans veya kullanım koşulu |
|---|---|
| Godot | 4.7.2 Stable, MIT. Barlow ve Space Mono OFL lisansları Android paketlerinde doğrulanır. [Godot lisansı](https://godotengine.org/license/) |
| Google Play Billing | 9.1.0, Google Android SDK / Play koşulları. İndirilen AAR’ın SHA-256 değeri hazırlama betiğinde sabittir. [Play Billing](https://developer.android.com/google/play/billing) |
| Android reklam | Poing Studios şablonu v5.1.0 MIT bildirimi paketlenir. Google Next-Gen Ads 1.4.0 ve UMP 4.0.0, Google SDK/AdMob koşulları. [Android köprüsü](https://github.com/poingstudios/godot-admob-plugin) · [AdMob koşulları](https://developers.google.com/admob/terms) |
| iOS reklam | GoogleMobileAds 13.13.0, UserMessagingPlatform 3.1.0. SwiftPM tanımları Apache-2.0 lisanslıdır. Google’ın indirdiği ikili SDK’lar kendi koşullarına tabidir. İki manifest ve SDK başlıkları bu sürümlerin arşivlerinden incelendi. [Mobile Ads paketi](https://github.com/googleads/swift-package-manager-google-mobile-ads) · [UMP paketi](https://github.com/googleads/swift-package-manager-google-user-messaging-platform) |
| StoreKit, CryptoKit, UIKit, ATT | İşletim sistemi framework’leri, Apple SDK anlaşmaları. Xcodeproj 1.27.0 MIT yalnız derleme aracıdır. [Apple anlaşmaları](https://developer.apple.com/support/terms/) · [Xcodeproj](https://github.com/CocoaPods/Xcodeproj) |

Yayıncı son SDK ve imza raporlarını, cihaz ağ davranışını, seçilen AdMob bölgelerini ve web sayfalarının uygulamalarını inceleyerek beyanı tamamlar. Depodaki şablonlarda gerçek yayıncı iletişim bilgisi yoktur. [Apple App Privacy](https://developer.apple.com/app-store/app-privacy-details/) · [Google Data Safety](https://support.google.com/googleplay/android-developer/answer/10787469)

SwiftPM dağıtım arşivlerinin yayınlanan SHA-256 değerleri GMA için `9721b8258709181c07ccb886f1acb60d2675e56992f70ef0780161ef2cee555b`, UMP için `90fe6bf3b0f4ce0d0199628c0871de58b6f673375148b98d52348aecc86db231`. Bu özetlerle kaynak arşivleri doğrulandı. Apple imza doğrulaması Mac’te ayrıca yapılır.

### Spark dağıtımı

Android build 14 ve iOS build 16’da Firebase Authentication hesap kimliği ve sağlayıcının verdiği e-postayı işler. İsteğe bağlı kariyer yedeği EU `europe-west1` Firestore veritabanına bölüm yıldızlarını, donanım kademelerini ve kalıcı yükseltmeleri yazar. iOS birinci taraf manifesti User ID, Email Address ve Gameplay Content alanlarını kişiye bağlı, takip dışı ve uygulama işlevselliği amacıyla bildirir. Yedek silindiğinde yalnız UID ve sunucu zamanı içeren bir işaret kalır. Ücretli haklar, bakiye, sipariş kanıtları ve harcamalar bu yedekte yer almaz. QA reklam APK’sı resmî test birimlerini kullanır. Build 16’da reklam ve checkout kapalıydı. [Hesap ve veri işlemleri](ACCOUNTS_RELEASE_TR.md)

### iOS build 17

İlk taraf manifesti Purchase History alanını kişiye bağlı uygulama işlevselliği olarak ekler. Apple imzalı işlem bilgisi ve Firebase kimlik belirteci doğrulama sırasında işlenir. AB D1 veritabanlarında takma adlı hesap belirteci, Apple işlem numarası, SKU, miktar, iade durumu ve kozmetik harcamaları tutulur. Kart bilgisi ve ham makbuz saklanmaz. Hesap silme iki cüzdandaki içeriği kaldırır. Eski oturumların yeniden veri üretmesini önleyen takma adlı kapatma işareti kalır. iOS yayıncı birimleri UMP onayı ve reklam hakkı denetimlerine tabidir. Takip ve yayıncı birinci taraf kimlikleri kapalıdır. [Yayımlanan gizlilik metni](https://ilker-akbal.github.io/volleywake-website/privacy/) · [Hesap silme](https://ilker-akbal.github.io/volleywake-website/delete-account/)

### iOS 1.0.0 (19), App Review için arşiv denetimi

30 Kasım 2026 tarihinde imzalı 18 ve 19 IPA’larının içindeki 20 gizlilik manifesti karşılaştırıldı. İçerikleri aynı. Build 19’da `VolleyUsesTracking=false`, `NSUserTrackingUsageDescription` yok ve `VolleyAdsEnabled=true`. StoreKit’in yalnız Sandbox kısıtı kalktı. Satın alma yine sunucunun izin verdiği ortamda, Apple’ın doğruladığı uygulama işlemi, gerçek kullanıcı ve hesaba bağlı belirteçle açılır.

| Apple veri kategorisi | İmzalı paketteki kanıt | Bağlantı ve kullanım |
|---|---|---|
| User ID, Email Address, Gameplay Content, Purchase History | Uygulamanın kendi manifesti. Firebase Auth ve Spark kariyer yedeği, Apple StoreKit ve D1 makbuz defteri | Oyuncuya bağlı, uygulama işlevselliği. Uygulama kullanıcı kimliğini pazarlama amacıyla reklam köprüsüne iletmiyor. |
| Device ID | Google Mobile Ads 13.13.0 ve Google Sign-In 9.1.0 manifestleri | GMA bağlantılı, üçüncü taraf reklam, geliştirici reklamı ve analiz amaçlarını bildiriyor. GMA bu alanı olası takip için de işaretliyor. Google Sign-In bağlantılı analiz bildiriyor. ATT kararı bu veri tipinin bildirilmesi gereğini ortadan kaldırmıyor. |
| Coarse Location, Advertising Data, Product Interaction | Google Mobile Ads, ilgili alanlarda UMP 3.1.0 ve Google Sign-In | GMA bağlantılı reklam ve analiz bildiriyor. UMP yaklaşık konumu ve etkileşimi izin hizmeti için bağlantısız bildiriyor. Google Sign-In yaklaşık konumu oturum açma işlevine bağlı bildiriyor. |
| Crash Data, Performance Data, Other Diagnostic Data | GMA, UMP ve Firebase Auth 12.12.0 | GMA’da bağlantısız. Çökme verisi analiz için, performans ve diğer tanı verileri reklam ve analiz için listeleniyor. UMP performansı işlevsellik, Firebase Auth diğer tanı verisini analiz için listeliyor. |
| Name, Phone Number, Other Usage Data, Other Data Types | Google Sign-In paketinin kendi manifestinde bu dört alan bulunuyor | SDK bunları bağlantılı ve takip dışı bildiriyor. Ad ve telefon için işlevsellik, diğer kullanım verisi için analiz, diğer veri için analiz ve işlevsellik listelenmiş. Oyun varsayılan Google giriş kapsamını kullanıyor. Ayrı telefon girişi veya telefon numarası kapsamı istemiyor. Apple girişinde `fullName:nil` kullanılıyor. Yayıncı, sağlayıcının işlediği hesap verilerini uygulama içi form alanlarıyla sınırlamamalı. |

GMA başlatılmadan UMP `canRequestAds` kontrolü çalışıyor. `VolleyAds.mm` yayıncı birinci taraf kimliğini kapatıyor, yayıncı kişiselleştirmesini devre dışı bırakıyor ve takip kapalıyken her reklam isteğine `npa=1` veriyor. ATT istemi yalnız takip ayarı açık olduğunda çağrılabilir. GMA sağlayıcı manifesti ile uygulamanın etkin ayarı farklı kapsamları tarif ediyor. Google kişiselleştirilmemiş reklamda sıklık sınırlaması ve toplu raporlama için mobil tanımlayıcı kullanılabildiğini belirtiyor. Apple’ın takip ölçütü şirketler arasında hedefleme veya reklam ölçümü için veri ilişkilendirmesini de kapsıyor. Bölgesel UMP sonucu ve yayıncı birimlerindeki veri uygulaması ayrıca incelenir. [Google’ın iOS veri açıklaması](https://developers.google.com/admob/ios/privacy/data-disclosure) · [Kişiselleştirilmemiş reklam](https://support.google.com/admob/answer/7676680?hl=en) · [Firebase’in Apple platformlarındaki veri açıklaması](https://firebase.google.com/docs/ios/app-store-data-collection) · [Apple’ın takip tanımı](https://developer.apple.com/app-store/user-privacy-and-data-use/)

Arşivden çıkarılan alan ve amaç listesi `build/release/app-review-1.0.0/build18-sdk-privacy.json`, build 19’un eşleşme kanıtı `signed-build19.json` dosyasındadır. Bu bölüm App Store Connect anketinin yayımlanma durumunu göstermez.

iOS 26.2 Simulator’da reklam köprüsünün gerçek GMA ve UMP SDK’larıyla çalışması da izlendi. Resmî test reklamı isteğinde UMP reklam isteğine izin verdi, SDK başlatıldı ve isteğe `npa=1` eklendi. Yayıncı birinci taraf kimliğini kapatan çağrı yapıldı ve kişiselleştirme kapalıydı. ATT durumu `0 / notDetermined` olarak kaldı. Ölçüm kişisel tanımlayıcı veya reklam yanıtı içeriği kaydetmedi. Yayıncı reklam birimlerinin bölgeler ve iş ortakları bazındaki veri kullanımını bu test birimi ölçmüyor. [Simulator doğrulaması](https://github.com/ilker-Akbal/VOLLEYWAKE/actions/runs/46475965348)
