# Build 14 hesap, kayıt ve yayın kurulumu

İlk açılış çevrimdışı çalışır. Misafir yıldız, kredi ve görünüm kazanabilir. Kaydet eylemi yerel yazmayı tamamlar. Yapılandırılmış uygulamada Firebase Auth kullanıcı kimliği ile alınan sunucu onayından sonra “Buluta eşitlendi” görünür. Google ve Apple hesapları e-posta eşitliğiyle birleştirilmez. Bağlı bir hesabın başka sağlayıcısını eklemek için aynı cihazda oturum açıkken o sağlayıcıyı seçin. Kimlik zaten başka hesaba bağlıysa önce bekleyen işlemleri eşitleyin ve doğru hesaba açıkça giriş yapın.

## Yayıncı yapılandırması

| Bileşen | Gerekli bilgi ve kullanım |
|---|---|
| Firebase | Aynı projede Android ve iOS uygulamalarını gerçek bundle kimlikleriyle kaydedin. Anonymous, Google ve Apple sağlayıcılarını açın. Açıkça izin verilen OAuth yönlendirme alanlarını tanımlayın. İstemci API anahtarlarını ilgili Firebase API’leri, paketler ve imzalarla kısıtlayın. |
| Google | Android geliştirme, dağıtım ve Play App Signing sertifikalarının SHA-1/SHA-256 parmak izlerini kaydedin. Web OAuth istemcisi bulunan güncel Android yapılandırmasının dosya yolunu `VOLLEY_FIREBASE_ANDROID_CONFIG` olarak verin. iOS OAuth istemcisini de aynı projede açın. |
| Apple | Sign in with Apple yeteneği, Services ID, Firebase yönlendirme URL’si, Apple sağlayıcı anahtarı ve yeni yeteneği içeren dağıtım profili gerekir. iOS Firebase plist’inin base64 karşılığı GitHub Secret `IOS_FIREBASE_CONFIG_B64` olur. Mevcut sekiz TestFlight imzalama secret’ı kendi görevlerinde kalır. İstemcide sağlayıcının özel anahtarı bulunmaz. |
| Firestore ve Functions | Seçilen bölgede Firestore ve Auth, europe-west1 işlevleri, sunucu kimliği, Play RTDN için `play-billing` Pub/Sub konusu gerekir. Üretime dağıtım Blaze ve ayrıca yayıncı onayı gerektirir. Emülatör testi ücretsiz ve yereldir. |
| Mağaza sunucuları | Play Console’da yalnız ilgili uygulamanın satın alma durumlarını sorgulayabilen çalışma kimliği gerekir. Apple işlevine `APPLE_BUNDLE_ID` ve sayısal `APPLE_APP_ID` verilir. Secret Manager alanları `APPLE_IAP_SIGNING_KEY`, `APPLE_IAP_KEY_ID`, `APPLE_IAP_ISSUER_ID`, `APPLE_ROOT_CERTS_B64` (Apple kök DER sertifikalarının base64 dizisi) olur. App Store Server Notifications V2 sandbox ve üretim hedefi `appleStoreNotification`'dır. |
| AdMob | Her platform için uygulama, banner, interstitial ve rewarded kimlikleri yayıncı yapılandırmasında ayrı alanlardır. Google UMP mesajları, gerekli bölgeler ve uygulanıyorsa iOS ATT seçimi yayıncı hesabıyla doğrulanır. Android sürüm imzası ve Google Play Billing lisans anahtarı ayrıca sağlanır. |

## İşlem ve çevrimdışı davranışı

- Sunucu her istekte Firebase ID tokenını doğrular ve sahibini doğrulanan UID’den alır. İstemci Firestore belgelerini doğrudan okuyamaz veya yazamaz. Native kanıtlar işlem doğrulaması için bellekte ve şifreli istek gövdesinde kullanılır. Kimlikler, tokenlar ve makbuzlar uygulama günlüğüne yazılmaz.
- Yıldızlar, kazanılmış başarılar, donanım sahipliği ve kalıcı kademeler monoton birleşir. Kuşanılan düzen ayrı sürümle yazılır. Ücretli haklar ve bakiye için Apple imzalı işlem ile Apple sunucu yanıtı veya Google Play Developer API yanıtı kullanılır. Sandbox ayrı cüzdandır.
- Bağlama sonrasında kazanılan tur ödülleri tur kimliğiyle diske alınır. Tek seferlik görev ve rozet ödülleri iki cihazdan yinelense de bir kez işlenir. Firestore işlemi satın alma, iade ve harcamaları tek işlemde kesinleştirir. Eksik para durumunda yerel geçici kesinti geri çözülür. Çevrimdışı PvE savaş sonuçları istemci tarafından bildirilir.
- Bağlamadan önceki yerel paralar ve tüketilmiş Android işlemlerinin yalnız özeti bulunan bakiyeleri cihazda kullanılabilir. Eski bir bakiye sayısı sunucuya yeni bir ödeme gibi yüklenmez. Tarihî cihaz parası ile bulut parasını birlikte kullanan kısmi kozmetik alışverişi cihazda sahiplik oluşturur. Reklam ödülleri yerel cüzdana işlenir. Yeni doğrulanmış ücretli haklar aynı bağlı hesapta cihazlar arasında geri gelir. Misafir satın almalarında anonim UID kullanılır. Cihaz kaybından önce bir sağlayıcı bağlamak, bu UID’ye yeniden erişim sağlar.
- İade kişisel harcamadan sonra geldiyse ücretli cüzdan defterinde borç kalabilir. Önceden harcanmış tüketim paketinin hash’i makbuz olarak kullanılamaz. Tamamlanmamış yerel işlemler platformdan yeniden istenir. Makbuz cihaz ve sunucuya kalıcı kaydedilince consume/acknowledge/finish sırası ilerler.
- Silme sırasında bağlı sağlayıcı yeniden doğrulanır, gereken Apple yetkisi geri alınır. Sunucu önce silme işareti koyar, ardından hesap alt belgelerini, bakiye ve Auth kullanıcısını kaldırır. İşlem tekrarını önleyen özetlerden UID kaldırılır. Çıkış ve yerel sıfırlama ayrı onay ister. Yayıncının mevcut sitesindeki onaylı iletişim adresi web üzerinden silme talebi için de kullanılır.

## Yerel doğrulama

Node 22+, Firebase CLI ve JDK 21+ kullanın. `cloud/functions` altında `npm ci` çalıştırın. `cloud` dizininde `firebase emulators:start --only auth,firestore --project demo-volleywake` başlatır. Ayrı terminalde `GCLOUD_PROJECT=demo-volleywake`, `FIREBASE_AUTH_EMULATOR_HOST=127.0.0.1:9195`, `FIRESTORE_EMULATOR_HOST=127.0.0.1:8185` ayarlarıyla Functions dizininde `npm test` çalışır. Test gerçek emülatör kimliklerini ve üretim HTTP işleyicisini kullanır. Mağaza defteri testindeki doğrulanmış işlem örnekleri canlı satın alma deneyi değildir.

## Web yayını

`marketing/website/privacy/`, `tr/privacy/`, iki destek sayfası ve iki yeni `delete-account/` sayfasındaki içerikleri mevcut site deposunun karşılık gelen bölümleriyle birleştirin. Site yayındaki varlıklarını ve iletişim bilgilerini koruyun. Play Console veri silme alanına yayına alınan `https://ilker-akbal.github.io/volleywake-website/delete-account/` adresini girin ve oturum açmadan isteğin e-posta taslağını açtığını doğrulayın.

AdMob konsolunun verdiği tam satırı hostname’i yayımlayan sitenin kökünde `/app-ads.txt` adıyla düz metin olarak yayınlayın. Bu GitHub Pages kurulumunda hedef `https://ilker-akbal.github.io/app-ads.txt` adresidir. `python tools/release/app_ads.py --seller-line "<AdMob konsolundaki tam satır>" --site-root "<hostname dağıtım kökü>"` mevcut diğer satırları korur. Dosyanın HTTP 200 döndüğünü ve satırın konsolla eşleştiğini kontrol ettikten sonra AdMob taraması isteyin. [Google app-ads.txt kurulumu](https://developers.google.com/admob/android/app-ads)

[Firebase sağlayıcı bağlama](https://firebase.google.com/docs/auth/android/account-linking) · [Firestore işlemleri](https://firebase.google.com/docs/firestore/manage-data/transactions) · [Play satın alma doğrulaması](https://developer.android.com/google/play/billing/security) · [Apple Store Server API](https://developer.apple.com/documentation/appstoreserverapi)
