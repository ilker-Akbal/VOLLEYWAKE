# Spark üzerinde hesap, kariyer yedeği ve satın alma

Misafir çevrimdışı oynar. Android 1.0.0 (14) ve iOS 1.0.0 (16) sürümlerinde **Ayarlar → Hesap ve kayıt** üzerinden Google veya Apple hesabıyla giriş yapılabilir. “Misafir yedeği oluştur” anonim Firebase kimliği oluşturur. Hesabı Google veya Apple’a bağlamak aynı UID’yi korur ve cihaz değişiminde geri yüklemeyi mümkün kılar. Başka hesaba bağlı bir sağlayıcı çakışma verir. Yerel kaydı koruyan çıkış, cihazı sıfırlama ve hesap silme ayrı eylemlerdir.

## Ücretsiz kariyer yedeği

- `volleywake` projesinin `(default)` Firestore veritabanı `europe-west1` bölgesindedir. Google Cloud Billing API kontrolde faturalandırmayı kapalı bildirdi. Bu kurulumda ücretli deneme, Blaze, Functions, TTL, PITR veya zamanlanmış veritabanı yedeklemesi kullanılmaz.
- İstemci Firebase ID tokenıyla Firestore REST API’ye bağlanır. Yalnız kendi `sparkProgress/{uid}` belgesini okuyabilir. Şema 300 bölüm yıldızını, 30 silah/desteğin sahipliğini ve kalibrasyonunu, sekiz kalıcı yükseltmenin kademelerini içerir. Kurallar izin verilen alanları, dizileri ve sınırları doğrular. Listeleme, başka hesaplar, cüzdanlar, satın alımlar ve diğer yollar kapalıdır. [Firestore REST kimlik doğrulaması](https://firebase.google.com/docs/firestore/use-rest-api)
- Birden fazla cihazda yıldız ve kademeler öğe bazında en yüksek değerle birleşir. Yazım aynı belgenin okunan güncelleme zamanına ve bir sonraki revizyona bağlıdır. Çakışan cihaz yeniden okuyup birleştirir. Hesap onayı yerel profilin atomik yazma kilidi altında kontrol edilir. Cihazdaki kredi, kristal, mağaza hakkı, makbuz ve harcamalar yedek belgesinden içe aktarılmaz. Bunların silinen bir telefondan kariyer yedeğiyle kurtarılması mümkün değildir.
- Uygulama savaş bitişlerini ve donanım değişimlerini toplar, değişiklik yoksa otomatik istek göndermez. Elle kaydetmek yerel kaydı hemen yazar. Hesap bağlıysa güncel bulut belgesini de okur. Yalnız Firestore yanıtı geldikten sonra yedeğin güncel olduğunu gösterir. Bağlantı sorununda artan bekleme, kota yanıtında bir saat bekleme uygulanır. Kullanıcı çevrimdışı oynayıp daha sonra yeniden deneyebilir.
- Firestore’un ücretsiz günlük kotaları 50.000 belge okuma, 20.000 yazma ve 20.000 silmedir. Ücretsiz depolama 1 GiB’dir. Sayaçlar projedeki tüm kullanıcılar için ortaktır. [Firebase kotaları](https://firebase.google.com/docs/firestore/quotas)
- Silme, gerektiğinde yeniden doğrulama ve Apple yetkisinin geri alınmasıyla başlar. İstemci önce kariyer içeriğini UID ve sunucu zamanına bağlı silme işaretiyle değiştirir, sonra Firebase Auth hesabını siler. Önceden verilmiş bir token yedeği yeniden yazamaz. Ağ kesilirse silme tamamlandı diye gösterilmez, oyuncu yeniden deneyebilir. İşaret kariyer veya ödeme içeriği taşımaz.

## Mağaza ve güven sınırı

Sekiz SKU, yerel satın alma defteri, kazanılmış ve ücretli bakiye ile StoreKit sandbox ayrımı korunur. Apple’da StoreKit 2’nin doğruladığı uygulama, ortam ve ürün türü eşleşen güncel kalıcı hak veya imzalı iptal işlenir. Android’de kalıcı hakkın aynı mağaza hesabından geri yüklenmesi için uygulamanın Google Play lisans **açık** anahtarı ve Google imzasıyla doğrulanmış paket/ürün gerekir. Açık anahtar yayıncıdan gelince `VOLLEYWAKE_PLAY_PUBLIC_KEY` ile yalnız geri yükleme için de paketlenebilir. Bu anahtar Firebase OAuth sertifikasından bağımsızdır. Sunucuya hiç gönderilmemiş, önceden tüketilmiş bir kristal siparişinin özeti yeni cihazda harcanmamış bakiyeyi kanıtlamaz. [StoreKit güncel hakları](https://developer.apple.com/documentation/storekit/transaction/currententitlements) · [Google Play güvenliği](https://developer.android.com/google/play/billing/security)

Yeni tüketilebilir satın alma, harcanabilir bakiyenin cihazlar arasında taşınması, iade bildirimi ve çift harcamanın önlenmesi için güvenilir işlem hizmeti gerekir. İstemci Firestore kuralları, başka bir mağazanın makbuzunu sorgulayamaz. Firebase Functions üretim dağıtımı Spark’ta desteklenmez. Mevcut işlem hizmeti ve kuralları izolasyonlu emülatörde test edildi. Üretime dağıtılmadı. Google Play Developer API ve App Store Server API kimlikleri henüz sağlanmadı. [Firebase planları](https://firebase.google.com/docs/projects/billing/firebase-pricing-plans) · [App Store Server API](https://developer.apple.com/documentation/appstoreserverapi)

Cloudflare Workers Free, ayrı ücretsiz bir doğrulayıcı için adaydır. Resmî sınırlar günde 100.000 istek ve çağrı başına 10 ms CPU’dur. Workers Free ve D1 Free kotaları sınırlıdır. Mevcut Node/Firebase Admin işleyicisinin bu ortamda dağıtımı, Apple sertifika işlemlerinin CPU bütçesi, mağaza kimlikleri ve atomik işlem defterinin gerçek mağaza bildirimleriyle uçtan uca çalışması doğrulanmadı. Bu nedenle yeni checkout kapalıdır. Cihazda doğrulanan kalıcı haklar kullanılabilir. [Workers sınırları](https://developers.cloudflare.com/workers/platform/limits/) · [D1 ücretsiz sınırları](https://developers.cloudflare.com/d1/platform/pricing/)

## Yapılandırma ve yayıncı bilgileri

Android dosyası `google-services (1).json` ve iOS plist’i yayıncının Git dışı derleme klasöründe tutulur. iOS için `IOS_FIREBASE_CONFIG_B64`, `IOS_RELEASE_SERVICES_JSON` ve yetkili `IOS_PROVISIONING_PROFILE_BASE64` yapılandırılmıştır. Güncel Android test sertifikasının SHA-1 ve SHA-256 değerleri Firebase yönetim API’sinde kayıtlıdır. Son Play App Signing sertifikası geldiğinde onun izlerini de kaydedin. Firebase yönetim API’si Anonymous, Google ve Apple sağlayıcılarını etkin, Apple Services ID’yi kayıtla eşleşmiş bildirdi. Yeni dağıtım profili Apple giriş yetkisini taşır. [İmzalama otomasyonu](GITHUB_ACTIONS_IOS_TR.md)

İki platformun AdMob uygulama ve reklam birimleri dış yapılandırmada ayrıdır. Ödüllü reklam dört kristal verir. Canlı gösterim, UMP yayını ve yayıncı hesap işlemleri tamamlanana kadar kapalıdır. Satıcı dosyası alan adının kökünden erişilir. [app-ads.txt](https://ilker-akbal.github.io/app-ads.txt)

## Yerel doğrulama

Node 22+, Firebase CLI ve JDK 21+ kullanın. `cloud/functions` altında `npm ci` çalıştırın. `cloud` dizininde `firebase emulators:start --only auth,firestore --project demo-volleywake` başlatır. Ayrı terminalde `GCLOUD_PROJECT=demo-volleywake`, `FIREBASE_AUTH_EMULATOR_HOST=127.0.0.1:9195`, `FIRESTORE_EMULATOR_HOST=127.0.0.1:8185` ayarlarıyla Functions dizininde `npm test` çalışır. Test gerçek emülatör kimliklerini ve üretim HTTP işleyicisini kullanır. Mağaza defteri testindeki doğrulanmış işlem örnekleri canlı satın alma deneyi değildir.

Emülatörler açıkken Godot’u `--headless --path . --script res://tests/spark_backup.gd` ile çalıştırarak oyun istemcisinin iki yerel profil arasındaki geri yükleme, kota ve sahiplik denetimlerini sınayın.

## Yayındaki sayfalar

Türkçe ve İngilizce gizlilik, destek ve hesap silme sayfaları yayıncının sitesindedir. Play Console’un veri silme alanı için herkese açık silme sayfasını kullanın. [Gizlilik](https://ilker-akbal.github.io/volleywake-website/privacy/) · [Destek](https://ilker-akbal.github.io/volleywake-website/support/) · [Hesap silme](https://ilker-akbal.github.io/volleywake-website/delete-account/)
