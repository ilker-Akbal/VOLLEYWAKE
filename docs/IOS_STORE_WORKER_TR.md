# iOS mağaza hizmeti ve TestFlight 17

VOLLEYWAKE 1.0.0, `com.gerigonder.arcade`. İmzalı build 17’nin kaynak commit’i `0b949fa`. Dağıtım arşivi Google Mobile Ads, UMP, StoreKit 2, Firebase Authentication, Türkçe ve İngilizce içeriyor. İlk taraf gizlilik manifestinde Purchase History var. İmzalı IPA’nın SHA-256 özeti `145f61da5b17e1566fc4a25768bbea3972618e603d2a85019b1125b4653af5c5`. [İmzalı derleme, arşiv denetimleri ve Apple yüklemesi](https://github.com/ilker-Akbal/VOLLEYWAKE/actions/runs/46284327708)

Apple işleme sonucu `VALID`, iç test durumu `IN_BETA_TESTING`. App Store incelemesine başvuru yapılmadı. Apple bu yüklemeyi kabul etti ve Nisan 2027’den sonraki yüklemeler için iOS 27 SDK’sı gerekeceğini bildirdi. [Build 17](https://appstoreconnect.apple.com/apps/6840165728/testflight/ios/ab637690-c1af-4200-99d0-932ac8d7c384)

## Adresler ve ortamlar

| Kullanım | Adres |
|---|---|
| Sağlık kontrolü | [GET /health](https://volleywake-store.ilkerakbal2.workers.dev/health) |
| Kimliği doğrulanmış cüzdan | [POST /v1/store](https://volleywake-store.ilkerakbal2.workers.dev/v1/store) |
| App Store Server Notifications V2, sandbox | [POST sandbox](https://volleywake-store.ilkerakbal2.workers.dev/apple/notifications/sandbox) |
| App Store Server Notifications V2, production | [POST production](https://volleywake-store.ilkerakbal2.workers.dev/apple/notifications/production) |

İki V2 adresi App Store Connect’e kaydedildi ve API’den geri okundu. Sandbox Get Test Notification Status sonucu `SUCCESS`. Production test isteği `401` döndü. Apple’ın production API erişimi ve fiziksel sandbox yaşam döngüsü doğrulanana kadar gerçek para ile checkout kapalıdır. Apple hesabında uygulama sürümü `PREPARE_FOR_SUBMISSION` durumundadır. Bu durum tek başına 401’in nedenini göstermez.

## Para ve kayıt davranışı

- Worker, Firebase imzasını ve `volleywake` projesini doğrular. UID’den sunucu anahtarıyla üretilen UUID yeni StoreKit işlemine `appAccountToken` olarak eklenir. Hem API, hem imzalı uygulama sandbox checkout’u sınırlar. Firebase kimlik belirteci ve Apple kanıtı istek sırasında işlenir.
- Her Apple JWS için ES256 imzası doğrulanır. Apple Root CA G3 zinciri, ara ve yaprak sertifika amaçları, geçerlilik ve iki imzalı OCSP yanıtı denetlenir. Worker satın alma veya iadeyi uygulamadan önce güncel işlemi Apple’dan alır ve ikinci JWS’yi de doğrular. Hesap belirteci, ortam, paket, ürün türü, miktar ve işlem numarası eşleşir. [Apple sunucu kitaplığı](https://github.com/apple/app-store-server-library-node) · [Apple sertifika yetkilisi](https://www.apple.com/certificateauthority/)
- EU D1 veritabanları `volleywake-store-sandbox` ve `volleywake-store-production` ayrıdır. Apple işlem numarası ortam içinde tektir. Bakiye doğrulanmış işlemlerden ve harcamalardan hesaplanır. D1’de yeterli bakiyeye bağlı tek yazma ve benzersiz işlem/ürün kontrolleri eşzamanlı harcamayı sınırlar. İade sonrası borç hesapta kalır. Sunucu onayı ve yerel kayıt gelene kadar StoreKit tüketilebiliri tamamlamaz.
- Eski cihaz bakiyesi, kazanılan kristaller ve eski kalıcı haklar korunur. İstemci verisinden çevrimiçi ücretli hak üretilmez. Oyun çevrimdışı ilerler. Firestore kariyer yedeği ayrı bağlantı ve yeniden deneme zamanlayıcısı kullanır. Hesap silme iki cüzdanı kapatır, kariyer yedeğini temizler ve Firebase kimliğini siler. Kapatma işaretleri geç gelen teslimi engeller.
- Yayıncı reklam birimleri UMP sonrasında kullanılır. Kişiselleştirme ve yayıncı birinci taraf kimliği kapalıdır. Banner ayrılan alanı onaylamadan gösterilmez. `remove_ads` banner ve geçiş reklamlarını durdurur. Ödüllü reklamın geçerli teslimi dört kristali bir kez verir. Gerçek cihaz doluluğu AdMob inceleme durumuna ve talebe bağlıdır.

## Ücretsiz çalışma ve ölçüm

Cloudflare API, hesabın Free planda olduğunu özel CPU limiti isteğine `100328` vererek doğruladı. Her iki mevcut D1 veritabanı da `jurisdiction=eu`. Firebase Spark ve güvenlik kuralları korundu. Worker dağıtımı `cloud/worker/wrangler.jsonc`, şema `cloud/worker/schema.sql`. Paket için `npm ci` ve `npm run build` kullanılır. `APPLE_IAP_KEY` ve `ACCOUNT_TOKEN_KEY` yalnız Worker secret’larıdır. İkinci anahtar var olan hesapların belirtecini belirler ve dağıtımlar arasında korunur. Apple giriş ve TestFlight anahtarları ayrıdır.

29 Kasım 2026 tarihli ölçüm Cloudflare Analytics `workersInvocationsAdaptive` CPU histogramından alınmıştır. Aynı gerçek Apple imzalı sandbox TEST bildirimini 32 kere gönderdik. Tamamı HTTP 200 döndü. Sertifika önbelleği doluyken p50 **1,152 ms**, p90 **2,238 ms**, p99 **7,306 ms** oldu. Boş önbellekle ayrı ilk isteğin CPU süresi **16,827 ms** oldu ve HTTP 200 döndü. Bu örnek Free planın 10 ms bütçesini aştı. Yeni bir Apple sertifika zincirinin ilk doğrulaması için 10 ms garantisi yoktur. Yalnız doğrulanmış genel anahtarlar D1’de en fazla 15 dakika ve OCSP geçerliliği sonuna kadar tutulur. On dakikalık Free Cron yeniden doğrular. Süresi dolan kayıt tekrar kullanılmaz. Bu ölçüm bildirim yoluna aittir. Fiziksel satın almanın tamamı için CPU ölçümü bekleniyor. [Workers limitleri](https://developers.cloudflare.com/workers/platform/limits/) · [D1 fiyatlandırması](https://developers.cloudflare.com/d1/platform/pricing/)

Cüzdan okuma ölçümünde doğrulanmış kimliklerin kısa ömürlü önbelleğini ve tek D1 sorgusunu kullandık. Önceki p50/p99 6,985/16,182 ms (16 çağrı), sonraki p50/p99 4,884/13,698 ms (16 okuma sırasındaki 18 gözlenen çağrı). İkinci p99 yine 10 ms üzerinde kaldı. İki ölçümde de Worker yürütme hatası sıfırdı. Sertifika yenilemesinin başarılı D1 kaydı 16:50 UTC’de güncellendi.

## Doğrulama

Gerçek Firebase misafir hesabıyla aynı oturumda Spark yazma/okuma, iki ayrı cüzdan, Apple sandbox API kimliği, yetersiz bakiye ve hesap silme doğrulandı. D1 sandbox’ta ayrı bir QA hesabına kontrollü test bakiyesi verildi. Aynı anda iki harcamanın biri HTTP 200, diğeri 409 döndü. Tekrar teslim bakiyeyi değiştirmedi. Test iadesi borç oluşturdu, production bakiyesi sıfır kaldı. QA hesapları silindi. Bu işlemler Apple üzerinden ödenmiş sipariş değildir.

Yerel defter testleri bildirim sırası, yeniden teslim, başka UID, iade, kısmi iade, iadeyi geri alma, harcama ve silme durumlarını kapsar. Gerçek Apple TEST belgesi, Apple’ın çevrimiçi doğrulayıcısı ve Worker’ın doğrulayıcısı ile aynı sonucu verdi. Değiştirilmiş imza ve yanlış ortam reddedildi. 164 yayın öncesi kontrol, 23 reklam yerleşimi kontrolü ve 300/300 kariyer rotası geçti.

Yayıncı 5.500 kristal paketi için ABD taban fiyatı 39,99 USD ve 2.500 paketiyle aynı satış bölgelerini onayladı. App Store Connect’te fiyat, 175 bölge, yeni bölgelerde satış tercihi ve iki yerelleştirme geri okunarak doğrulandı. Sekiz ürünün inceleme ekran görüntüsü eksikti. Fiziksel iPhone 12’de TestFlight satın alma, başka oturumda geri yükleme, iade ve reklam yüzeyleri için oyuncu doğrulaması bekleniyor. [Gizlilik](https://ilker-akbal.github.io/volleywake-website/privacy/) · [Hesap silme](https://ilker-akbal.github.io/volleywake-website/delete-account/)

13 Firebase Emulator erişim ve hesap testi geçti. Xcode, Simulator ve imzasız cihaz uygulamasını derledi. StoreKit yaşam döngüsü için ayrıca iPhone Simulator üzerinde native XCTest çalıştırıldı. StoreKit test hizmeti yapılandırmayı kaydederken `SKInternalErrorDomain Code=3` döndürdü ve ürün listesini boş verdi. Ürün satın alma, yeniden teslim, restore ve iade adımları bu koşuda doğrulanamadı. [Xcode sonucu](https://github.com/ilker-Akbal/VOLLEYWAKE/actions/runs/46288363009) · [Aynı CLI/Simulator hatasının Apple Developer Forums kaydı](https://developer.apple.com/forums/thread/826971)

Aynı StoreKit dosyası ile test, önceden kurulu Xcode 26.2 ve iPhone Simulator 26.2 üzerinde geçti. Apple tarafından yerel olarak imzalanan işlemde hesap belirteci eşleşti, onay öncesi aynı tüketilebilir işlem tekrar okundu, tamamlanınca kuyruktan çıktı, kalıcı ürün geri yüklendi ve iade sonrası imzalı iptal tarihi okundu. [Başarılı StoreKit yaşam döngüsü testi](https://github.com/ilker-Akbal/VOLLEYWAKE/actions/runs/46288739201)
