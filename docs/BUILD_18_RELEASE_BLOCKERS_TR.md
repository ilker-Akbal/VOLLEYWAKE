# VOLLEYWAKE build 18 sonrası yayın doğrulaması

29 Kasım 2026. Mevcut TestFlight sürümü 1.0.0 (18). Sunucu Workers Free ve D1 Free üzerinde çalışıyor. Kariyer yedeği Firebase Spark üzerinde. Sandbox satın alma açık, production satın alma kapalı. Apple production bildiriminin doğrulanması yayın sonrasına bırakıldı.

## Apple bildirimi ve cüzdan

`volleywake-store` sürümü `62d724ce-2ce0-459c-839a-2c9fee061aee` yayında. Yalnız servis bağlantısından erişilebilen `volleywake-apple-ocsp` sürümü `36acbe9e-0acb-4510-9265-cc2730f332f9`. Cloudflare’dan geri okunan iki JavaScript modülünün baytları yerel derlemelerle eşleşti. Gerçek Firebase misafirinin hesap belirteci dağıtım öncesiyle aynı kaldı. Cüzdan sorgusu ve Apple imzalı Sandbox TEST bildirimi yayındaki sürümden HTTP 200 aldı. [Cüzdan API adresi](https://volleywake-store.ilkerakbal2.workers.dev/v1/store) · [Apple Sandbox bildirim adresi](https://volleywake-store.ilkerakbal2.workers.dev/apple/notifications/sandbox)

Her yeni JWS için ES256 imza, ortam ve uygulama kontrolleri çalışıyor. Uç sertifika ve WWDR ara sertifikası için düzenleyici imzası, geçerlilik, Apple OID ve imzalı OCSP yanıtı ayrı doğrulanıyor. Zincir sabit Apple Root CA – G3’e bağlanıyor. İki kontrol de başarılı olunca doğrulanan anahtar en çok 15 dakika saklanıyor. Sertifika, OCSP yanıtı veya yanıtı imzalayan sertifika daha önce sona eriyorsa o süre geçerli. Süresi dolmuş kanıt ve erişilemeyen doğrulayıcıyla yeni satın alma teslim edilmiyor.

Cüzdan, bakiye, hak ve revizyonu D1’de tek sorguda okuyor. Boş cüzdanı okumak hesap satırı oluşturmuyor. Yalnız Apple API erişiminin olumlu sonucu, ortam ve kimlik bilgilerine bağlı olarak en çok beş dakika yeniden kullanılıyor. Firebase imzası, UID’ye bağlı `appAccountToken`, Apple’ın güncel işlem sorgusu ve işlem sahipliği denetimi yürürlükte.

### Workers Free CPU ölçümleri

Süreler milisaniye cinsinden CPU süresidir. Soğuk grupta her yol için 36 ayrı Worker sürümünün ilk isteği kullanıldı. Sertifika ve Apple API erişim önbellekleri D1’de her turda boştu. Özel doğrulayıcı da her turda yeni dağıtıldı. Apple satırları gerçek Apple imzalı Sandbox TEST bildirimini, cüzdan satırları Firebase imzalı misafir isteğini ölçüyor. Aynı turda doğrulanabilen sonraki istekler sıcak grubu oluşturdu. Örnekler mevcut Free hesap ve EU sandbox D1 üzerinde yalıtılmış tablolar kullandı.

| Yol ve durum | n | p50 | p95 | p99 | Maks. |
|---|---:|---:|---:|---:|---:|
| Bildirim, ana Worker, soğuk | 36 | 6,492 | 15,115 | 21,767 | 21,767 |
| Bildirim, ana Worker, sıcak | 81 | 1,215 | 2,724 | 3,644 | 3,644 |
| Cüzdan, soğuk | 36 | 8,500 | 16,416 | 19,513 | 19,513 |
| Cüzdan, sıcak | 87 | 1,519 | 2,611 | 4,175 | 4,175 |
| Özel sertifika ve OCSP çağrıları, soğuk | 72 | 8,833 | 17,364 | 24,040 | 24,040 |
| Aynı soğuk bildirimin ana ve iki özel çağrısındaki CPU sayaçlarının toplamı | 36 | 26,313 | 38,843 | 51,865 | 51,865 |

Önceki sürümde 14 soğuk turda bildirimin p50/p95 değerleri 22,127/34,621 ms, cüzdanın 6,028/18,620 ms idi. Yeni sürümde ana bildirim ve cüzdan p95 değerleri düştü. Cüzdanın soğuk p50’si ve tüm sertifika doğrulamasına harcanan toplam soğuk CPU arttı. Cloudflare, Free HTTP isteği için 10 ms CPU yayımlıyor. 288 dış isteğin hepsi HTTP 200 aldı. Tamamen soğuk isteklerin her zaman 10 ms içinde kalması hedefine ulaşılmadı. Bir bildirimin toplam satırı paralel çalışan üç çağrının CPU sayaçlarını toplar. [Cloudflare Workers sınırları](https://developers.cloudflare.com/workers/platform/limits/)

Günlük işletimi temsil eden ikinci ölçümde D1’de süresi geçmemiş, sunucunun doğruladığı sonuçlar tutuldu. 16 yeni Worker sürümünün ilk isteğinde bildirim p50/p95/p99/maks. 5,282/8,889/8,889/8,889 ms, cüzdan 6,931/10,866/10,866/10,866 ms verdi. Ayrıca yayındaki asıl adrese aralıklı gönderilen 72 Sandbox isteğinin 72’si de başarılı oldu. İstek bazlı Cloudflare Tail sayacında 36 sıcak bildirim 1/2/5/5 ms, 36 sıcak cüzdan okuması 1/2/2/2 ms verdi. Tail bu sayaçları tam milisaniyeyle bildiriyor.

Yalıtılmış ölçümde Cloudflare Analytics kayıtları dağıtım sürümü, saniye, HTTP durumu ve fetch olayıyla eşleştirildi. Örnekleme aralığı 1 idi. Tam ve ayrı bir sıcak grup olarak eşleştirilemeyen tur numaraları JSON’da kayıtlı. Küçük soğuk gruplarda p99 ve maksimum aynı örneğe denk geliyor. Ölçüm sonunda geçici Worker’lar ve sandbox D1 test tablolarının kaldırıldığı doğrulandı.

### Kesintiden sonra satın alma teslimi

- Gerçek EU sandbox D1’de yalıtılmış test cüzdanına, Apple doğrulamasından sonraki kayıt yolundan bir `crystals_100` işlemi verildi. Kayıt tamamlanınca test istemcisi 297 ms’de bağlantıyı kapattı. Başarı yanıtını almadı.
- Aynı işlem iki eşzamanlı ve bir sonraki teslim denemesinden sonra D1’de **1 makbuz, 100 kristal ve revizyon 1** bıraktı. Kayıttan önce verilen kontrollü 503/1102 ve 429 yanıtlarında revizyon 0 kaldı. Gerçek kotayı tüketmek bu testin parçası değildi.
- Godot testinde HTML hata yanıtı, bağlantı hatası, yeniden açılış ve yinelemeli mağaza güncellemesi işlendi. İstemci doğrulanmış bakiye yerel kayda yazılana kadar mağaza işlemini açık tuttu. Sunucu tarafındaki sekiz odaklı test geçti. Bunlar gerçek Apple imzalı TEST’i Apple’ın doğrulayıcısıyla karşılaştırmayı ve iki sertifika kontrolünden yalnız biri geçince isteğin reddedilmesini kapsıyor.
- Fiziksel iPhone 12’de Build 18 için satın alma ve geri yükleme kabulü bekliyor. Buradaki ölçümler gerçek Apple bildirimini, kontrollü işlem girdisiyle D1 teslimini ve Godot istemcisini ayrı ayrı kapsıyor.

Teslim kökü `build/release/1.0.0-postbuild18/`. Ölçümler `qa/worker/cpu.json`, `cpu-samples.csv`, `cpu-resident-samples.csv` ve `public-invocations.json` dosyalarında. Aynı dizindeki `deployment.json` dağıtımı, `d1-delivery.json` kesinti sonucunu belgeliyor.

## Android savaş ekranı

Godot 4.7.2 GL Compatibility şablonundaki 256 global shader vektörü SwiftShader’ın Canvas programında 261 vektör tahsisine yol açıyordu. Projeye özel Android şablonunda GLSL bildirimini 32 vektöre ve Android tarafındaki eşleşen tampon ayarını 32’ye indirdik. Dışa aktarma aracı resmî şablonun SHA-256 değerini ve her ABI’de hedef GLSL sabitinin bir kez bulunduğunu denetliyor. Dört ABI’nin hem debug hem release AAR’ı kontrol edildi.

| Aynı araştırma APK’sıyla emülatör testi | Menü | Basılı ateş ve düşmanlı savaş | Parmağı kaldırdıktan sonraki kare | Canvas bağlama hatası | 3B Scene shader bağlama hatası |
|---|---|---|---|---:|---:|
| Google SwiftShader, GLES 3.0 | Görüldü | Görüldü | Görüldü | 0 | 2 |
| NVIDIA GeForce RTX 3050 Laptop, GLES 3.1 | Görüldü | Görüldü | Görüldü | 0 | 0 |

Düzeltmeden önce SwiftShader görüntüsü tek renkti. Düzeltilmiş savaşta istasyon, düşmanlar, oyuncu ateşi ve HUD iki çizicide de seçilebiliyor. SwiftShader’ın açılışta hazırladığı ve bu 2B savaşın kullanmadığı iki 3B shader varyantı hâlâ bağlama hatası yazıyor. İki çizicide de GDScript hatası sayısı sıfır. Ölçümler Pixel 8 emülatöründe 1080 × 2400 çözünürlükte alındı. Donanım hızlandırmalı yol bilgisayarın NVIDIA GPU’sunu kullandı. Fiziksel Android kabulü bekliyor.

APK `android/VOLLEYWAKE-research-debug.apk`, SHA-256 `d53b6f25718ebadf1cc82013c258902b950f02b82f2cb6702d83cde3a95709fb`. Altı karenin birlikte görünümü `qa/android/android-review.jpg`. Ham PNG’ler, iki çizicinin günlükleri ve `verification.json` aynı dizinde.

## iOS inceleme ekranları

Orijinal koşuda `XCTestCore.h` ve `XCUIAutomationDefines.h` bulunamadığı için test hiç başlamamıştı. Sonraki fiyat zaman aşımı bu ilk hatanın sonucuydu. İnceleme testi artık ayrı bir Xcode test hedefinde derleniyor. Geçici hedefin debug dylib bağımlılığı kapalı. Test çalıştırılmadan önce derlenmiş oyun yürütülebilirinin SHA-256 eşleşmesi ve XCTest bağlantıları kontrol ediliyor. [İlk başarısız koşu](https://github.com/ilker-Akbal/VOLLEYWAKE/actions/runs/46293455609)

Başarılı koşuda standart macOS runner, iPhone 17 Pro Simulator ve iOS 26.2 kullanıldı. `testGameScreens` 21,496 saniyede geçti. StoreKit Test, sekiz ürünü ABD mağazası yapılandırmasından döndürdü. Gerçek Godot mağaza sayfası her ürünü açıp aynı fiyatı gösterdiğinde `simctl` ekranı kaydetti. Yalnız XCTest’in Simulator kopyasında reklam bandı kapatıldı. Sekiz görüntüde ürün adı, simge, açıklama ve satın alma düğmesindeki fiyat görsel olarak kontrol edildi. [Başarılı GitHub Actions koşusu ve özgün Simulator dosyaları](https://github.com/ilker-Akbal/VOLLEYWAKE/actions/runs/46302546072)

| Dosya | Görüntüdeki ürün | StoreKit fiyatı (USD) |
|---|---|---:|
| `crystals_100.png` | 100 crystals | $0.99 |
| `crystals_550.png` | 550 crystals | $4.99 |
| `crystals_1200.png` | 1200 crystals | $9.99 |
| `crystals_2500.png` | 2500 crystals | $19.99 |
| `crystals_5500.png` | 5500 crystals | $39.99 |
| `crystals_12000.png` | 12000 crystals | $79.99 |
| `remove_ads.png` | Remove ads | $3.99 |
| `starter_pack.png` | Starter pack | $2.99 |

Teslim kökündeki `VOLLEYWAKE-IAP-Review.zip` yalnızca bu sekiz PNG’yi içerir. Açık dosyalar `ios-iap-review/` altında. Hepsi 1206 × 2622 pikseldir. Tamamen opak alfa kanalı çıkarıldı. RGB değerlerinin her pikselde özgün çekimle aynı olduğu ve ZIP içindeki sekiz dosyanın SHA-256 değerleri kontrol edildi. Görünüm sayfaları `qa/ios/review-1.jpg` ve `review-2.jpg`, özgün ve teslim edilen dosya özetleri `qa/ios/manifest.json` içindedir. [Apple’ın inceleme görüntüsü açıklaması](https://developer.apple.com/help/app-store-connect/reference/in-app-purchases-and-subscriptions/in-app-purchase-information/) · [Apple’ın desteklediği görüntü boyutları](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/)

Simulator günlüğünde tüm testlerin geçmesinden 0,28 saniye sonra kapanış sırasında bir `libc++abi: mutex lock failed` kaydı bulunuyor. XCTest yürütmesi ve GitHub işi başarıyla tamamlandı. Sekiz PNG’nin tamamı bu kayıttan önce diske yazılmıştı. Bu gözlem Simulator test sürecine ait. Fiziksel iPhone 12 kabulü ayrı kalıyor. Bu koşu TestFlight yüklemesi veya App Store inceleme başvurusu içermiyor.
