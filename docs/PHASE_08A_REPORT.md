# VOLLEYWAKE 0.7.0 · Faz 8A teslimi

26 Kasım 2026. Dört oyun modu, eski kayıt yolu ve Android uygulama kimliği korunarak ticari Market, premium görünümler, test reklamları ve yerel ödeme doğrulaması eklendi. Bu teslimde gerçek tahsilat, canlı reklam geliri ve gerçek oyuncu oturumu **0**.

## GitHub’a aktarım

Hedef [özel VOLLEYWAKE deposu](https://github.com/ilker-Akbal/VOLLEYWAKE). İlk denetimde depo boştu, görünürlük private ve kullanılan hesabın push yetkisi vardı. Kaynak çalışma ağacı temizdi. Yerel `phase-7-marketing` dalı ve özgün `325a3b432d96eb4b3ada581e3b614a9d0d467100` geçmişi korundu.

Özgün commit, 39.760.608 baytlık üretilmiş basın kiti ZIP’ini içeriyordu. Kullanıcı, yerel geçmişi koruyarak yeni SHA ile temiz aktarımı onayladı. Özgün Faz 7 tarihinde 8 commit, 1.073 Git nesnesi ve 860 benzersiz dosya içeriği tarandı. ZIP ve 30 yeniden üretilebilir video türevi GitHub kaynağından çıkarıldı. Site için gerekli iki nihai fragman korundu. Yerel üretim çıktıları diskte durur. Basın ve sosyal medya dosyaları temiz checkout’ta Faz 7 çekim aracı, `tools/marketing/video.py all` ve `tools/marketing/package_media.py` ile yeniden hazırlanabilir. [Üretim komutları](PHASE_07_REPORT.md)

Özel depoda `main` ile temiz kaynak ref’inin SHA’sı `git ls-remote` ile **`32c1e5392f59d9b994364799f2d4a588034ddafd`** olarak eşleşti. Gönderilen baseline ağacında 674 yol ve 770 ulaşılabilir nesne var. En büyük dosya 6.131.295 bayt. Yasak dosya ve kimlik bilgisi taramasında eşleşme çıkmadı. Yerel filtre eski commitlerde silinmiş dosyaları da görür. LFS, force push ve geçmiş yeniden yazımı kullanılmadı. [Denetim aracı](../tools/audit_git.py) · [Nesne taraması](media/phase8a/git-transfer.json)

Barlow, Barlow Condensed ve Space Mono fontlarının SIL OFL bildirimleri kaynakta ve paketlerde yer alır. Poing Studios lisansı üretim aracına dahildir. Oyunun şekilleri, yeni kostüm atlası ve sesler proje kaynaklarından üretilir. Google reklam/Billing kitaplıkları yetkili bağımlılık depolarından derleme sırasında çözülür. Android SDK, Google kütüphane arşivleri, dağıtım dosyaları, imzalama anahtarları ve oyuncu dosyaları GitHub’a eklenmedi. Özel kaynak aktarımı halka açık medya dağıtım izni vermez. [Medya kaynakları ve haklar](../marketing/presskit/CREDITS.md) · [Poing lisansı](../tools/admob/Poing-LICENSE.txt)

Geliştirme dalı **phase-8a-monetization** aynı özel depoya gönderildi. Açık inceleme [PR #1](https://github.com/ilker-Akbal/VOLLEYWAKE/pull/1) üzerinden yürür. Main Faz 7’de kaldı. Kaynak ve dokümantasyon tesliminin `b56cf4efceff51eaede3173af52726b02595ec75` commit’i uzak ref ile karşılaştırıldı. PR’ın Commits sekmesi sonraki denetim kaydıyla birlikte güncel dal başını gösterir.

## Oyun ve Market

- Görünen ad VOLLEYWAKE, çalışma ikonu Yakalama Kalkanı. Windows’ta 0.6.0 ve 0.7.0 Godot projeleri aynı kullanıcı dizinini ve `user://profile.json` yolunu döndürdü. Android ana kimliği `com.gerigonder.arcade`, versionCode 7. Nihai marka hukuki incelemesi ve görsel onay açık. [Kayıt yolu ölçümü](media/phase8a/profile-path.json)
- Türkçe ve İngilizce tam ekran Market altı kristal paketi, kalıcı reklam kaldırma, tek seferlik başlangıç paketi ve 12 yeni kostüm sunar. Windows ve SDK’sız araştırma sürümünde satın alma kapalıdır. Platform fiyatı yokken düğmede fiyat alınamadığı görülür. Başlangıç paketi sunucuda aynı işlemle 250 satın alınmış kristal, Fırlatma Uçurtması ve Çifte Flama verir. [Market](media/phase8a/store-tr.png) · [Reklam kaldırma ayrıntısı](media/phase8a/remove-ads-tr.png)
- Hangar ücretsiz başlangıç ekipmanını, önceki 16 kozmetik kimliğini ve eski sahiplikleri korur. Yeni kostümler siluet, kalkan çizimi, karşı atış izi, kusursuz yakalama/karşılık, zincirleme etki, ses ve zafer sunumu kullanır. En ucuz Common 25 kristal. Modelde düzenli oyuncu ikinci, yeni oyuncu dördüncü anlamlı turda karşılayabildi. Altı senaryoda 1, 5, 10, 20, 50 ve 100 tur ile her paketin alım gücü hesaplandı. [Kostüm galerisi](media/phase8a/premium-collection.webp) · [Ekonomi hesabı](media/phase8a/economy.json)
- İmzalı cüzdan ayrı bir yerel önbellekte kalır. Ücretli harcama ve gerçek sahiplik sunucuda doğrulanır. İlk tercih yeterli kazanılmış bakiyedir. Ücretli bakiye tek alımın tamamını karşılıyorsa açıkça bu bakiyeyle harcanabilir. Dört mod çevrimdışı çalışır. [Ödeme servisi ve kurtarma](https://github.com/ilker-Akbal/VOLLEYWAKE/blob/e27b839e27265944a1b6c340fce9d451f6b0da88/docs/PURCHASE_BACKEND.md) · [SDK ve katalog](https://github.com/ilker-Akbal/VOLLEYWAKE/blob/e27b839e27265944a1b6c340fce9d451f6b0da88/docs/BILLING_SETUP.md)
- EN/TR site ve mağaza taslakları reklam türlerini, uygulama içi alımları ve geliştirme kapılarını açıklar. Sitede gerçek 0.7.0 Market ve Hangar görüntüleri vardır. Sekiz çevrimdışı tarayıcı koşulunda dil geçişi, görsel galeri, video, destek ve ekran genişliği denetlendi. [Türkçe site](../marketing/website/tr/index.html) · [Web testi](media/phase8a/web-checks.json)

## Kabul ve performans

709 temel Godot kontrolü, 18 mod rotası ve ayrı süreçte kayıt çakışması testi geçti. Premium paketin 154 kontrolü siluetleri, 52 özgün sesi, atlasları, kalite sınırlarını ve eş tohumda savaş kurallarını denetledi. Üretilmiş klasörleri içermeyen ayrı bir checkout üzerinden temiz Godot importu, ana sahne ve tüm test komutu yeniden çalıştırıldı. Yerel Python ve GDScript testleri tekrar bildirim, bekleyen/iptal ödeme, bağlantı kaybı, süreç yeniden başlatma, tüketme/onay yeniden denemesi, hatalı ürün/paket/sahip, iade, negatif ücretli bakiye, cihazlar arası sahiplik ve tek kullanımlık başlangıç paketini sınadı. 20 reklam yerleşim kontrolü, 32 Store/ödeme ve giriş kontrolü, eski 43 dahil 73 Python testi ve 8 pazarlama aracı testi geçti. Gerçek Godot istemcisi geçici HTTP doğrulayıcısını kullandı ve Python’un RSA imzasını denetledi. Üretilen test belirteçleri yalnız geçici veritabanındaydı.

Masaüstü testinde RTX 3050 Laptop GPU ve OpenGL Compatibility kullanıldı. 450 × 800 stres sahnesinde 48 düşman mermisi, 64 dönüş mermisi ve 88 parçacık ile premium düşük/standart/yüksek ve karma yükler yaklaşık 120 FPS verdi. p95 kare süresi 8,395–8,414 ms, p95 çizim çağrısı 158 oldu. 1080 × 1920 alt görünümde animasyonlu Market paketi için kalite başına 120 kare ölçüldü. Emülatör ve fiziksel telefon sonuçları ayrı değerlendirilmelidir. [Premium stres ölçümü](media/phase8a/premium-performance.json) · [Market ölçümü](media/phase8a/store-desktop.json)

## Yerel paketler

Dosyalar proje kökündeki `build/phase-8a/` altında bulunur. AAB’ler yerel doğrulama amacıyla imzalanmıştır. ZIP araştırma EXE/APK’sını, oyuncu belgelerini ve lisansları içerir. Derleme ikilileri yalnız yerel teslimdedir.

| Çıktı | Dosya | Bayt | SHA-256 |
| --- | --- | ---: | --- |
| Windows | `VOLLEYWAKE.exe` | 111712616 | `6c35935eb476f83068e58da7227ccb02f00bfaf93b716062893767c143447a08` |
| Araştırma APK | `VOLLEYWAKE-research-debug.apk` | 59488787 | `bde717c9a031964638726da217d59d5decd420f2ddabeb7b625cb67efa00027e` |
| Monetizasyon APK | `VOLLEYWAKE-monetization-test.apk` | 73695291 | `fd777fd53c883a95b5574effbe5d0d9a145f1b87251d995b59f9fb05a8d05a96` |
| Release doğrulama APK | `VOLLEYWAKE-verification-release.apk` | 61787737 | `8b462a39dd42ee1cdcab5be98bd8d97a20e02f9844f35fcf15b01256e4ccef42` |
| Release doğrulama AAB | `VOLLEYWAKE-verification-release.aab` | 61639749 | `4dd65d5882b3f75c3bae50306313b9369b96d9af44c5eceade7ad1b62938e323` |
| SDK’sız yerel production AAB | `VOLLEYWAKE-production-local.aab` | 54778006 | `097a178799619e52bf8a3f954bd4dff8690e4b9ef3678b5b9719907d8c25a418` |
| Oyuncu test kiti | `VOLLEYWAKE-0.7.0-oyuncu-testi.zip` | 99352795 | `3293c14d5c40704b370a39eb5e2cf8a698c1b4ae38d83b89c543657c95b2d7b6` |

JDK 17 jarsigner, her iki AAB için JarFile imzasını doğruladı. İmzalar yerel ve kendinden imzalıdır, güvenilir zaman damgası taşımaz. JDK, MANIFEST.MF başta yer almadığı için JarInputStream akış okuyucusunda aynı imzaların görülmediğini de bildirdi. Bundletool iki arşivi doğruladı ve bunlardan üretilen splitler kuruldu. Halka açık Play dağıtımı için yayıncının kendi upload/App Signing süreci gerekir. [İmza denetimi](media/phase8a/aab-signatures.json)

## Android’de gözlenen davranış

Son monetizasyon APK’sı, API 36 / x86_64 / 16 KiB / 1080 × 2400 / 320 dpi emülatörde gerçek Google demo banner’ı gösterdi. 1080 × 138 piksellik kreatifin 48 piksel altında sistem gezinme alanı, 48 piksel üstünde giriş tamponu vardı. Toplam 234 piksel güvenli alan ayrıldı. Bağlantı kesildiğinde alan geri alındı. Aynı x kesitinde Launch düğmesi banner açık ve kapalıyken aynı [1887, 2019) y aralığında kaldı. Aynı menüde medyan toplam PSS banner ile 306.662 KiB, no-fill sonrasında 312.435 KiB idi. SDK ve sürücü bellek tuttuğundan bu fark banner başına bellek maliyeti olarak yorumlanamaz.

Onuncu sonuçtaki gönüllü rewarded gösterimi 12,14 saniye sürdü ve bakiye 66’dan 70’e tek kez çıktı. On birinci doğal sonuçta yüklenen interstitial on ikinci sonuçta açıldı. Önceki rewarded kapanışından itibaren 141,68 saniye geçmişti. 9,42 saniyelik gösterim boyunca bakiye 82’de kaldı. Rewarded kapanışı sonrası PSS 337.663 KiB, interstitial kapanışı sonrası 336.081 KiB ölçüldü. Önceki adayda üçüncü fırsatta no-fill kullanıcının sonucunu geciktirmedi. [Yerleşim ve frekans ölçümleri](media/phase8a/ads.json) · [Ekranlar ve yöntem](MONETIZATION_DESIGN.md)

Google Play Store kurulu, oturum açılmamış 4 KiB emülatörde gerçek Billing 9.1.0 bağlantısı kod 3 (BILLING_UNAVAILABLE), ürün ve sahiplik sorguları kod −1 (SERVICE_DISCONNECTED) döndürdü. Platform fiyatı ya da sahiplik satırı gelmedi. Market ve Hangar çalışmaya devam etti. Android Keystore yazma/okuma, değiştirilmiş şifreli veriyi reddetme ve temizleme cihaz üstü testleri geçti. Bu testlerin hiçbiri bir Play lisans satın alımı değildir. [Paket ve cihaz doğrulamaları](media/phase8a/android-native-qa.json)

### Android açılışı ve kalite ölçümleri

API 36 / 16 KiB emülatörde araştırma APK’sı soğuk açılışta 2.232 ms, menüde 209.878 KiB PSS verdi. UMP ve Billing içeren monetizasyon APK’sında karşılıkları 2.000 ms ve 254.464 KiB idi. Tekrarsız örnekler, bağımlılıkların tek başına gecikmesini ayırmaya yetmez. Üç APK ve her iki AAB’den seçilen beşer split kuruldu. Her kurulumda Market → kostümler → Inferno Hangar önizlemesi çalıştı. Bundle kıyaslamasında 758 varlık her iki asset split’te de kaynak içerikle eşleşti. APK imza ve 16 KiB ZIP/ELF denetimleri ile AAB doğrulama sonuçları makine kaydındadır.

| Grafik kalitesi | Market kare sayısı | Market medyan / p95 | Canlı Inferno kare sayısı | Inferno medyan / p95 |
| --- | ---: | ---: | ---: | ---: |
| Düşük | 74 | 33,783 / 148,277 ms | 187 | 17,093 / 49,949 ms |
| Standart | 139 | 32,501 / 66,281 ms | 57 | 66,823 / 152,332 ms |
| Yüksek | 122 | 33,178 / 65,729 ms | 83 | 49,819 / 96,962 ms |

SurfaceFlinger örnekleri 720 × 1280, 280 dpi, mobil 60 FPS sınırı ve Windows i7-13700H / RTX 3050 ana bilgisayar koşullarına aittir. Bu emülatör örneklerinde kararlı 60 FPS elde edilmedi. Geliştirici savaş banner’ı açıkken kalkan alanındaki gerçek bir emülatör dokunuşu iki enerji yakaladı. Aktif savaşta varsayılan kapalıdır. [Android Market görüntüsü](media/phase8a/android-store.png) · [Android kostüm önizlemesi](media/phase8a/android-costume.png) · [Cihaz ve zamanlama kaydı](media/phase8a/android-native-qa.json)

## Yayın kapıları

Yayımlanmış Play ürünleri, lisans testçisiyle Google ödeme ekranı, gerçek Google sunucusuna consume/acknowledge ve mağaza iadesi için uçtan uca kanıt bekleniyor. Yerel defter bu koşulları test çiftleriyle çalıştırdı. Canlı Billing etkinleştirilmedi. Kamuya açık doğrulama servisi, izlenen iade/uzlaştırma işçisi, saklama süreleri, destek adresi ve hedef yaş kararı yayıncıya ait. Fiziksel Android cihazda uzun oturum, aktif savaş banner’ı UX/politika incelemesi ve macOS/Xcode üzerinde StoreKit 2, Sandbox, App Store Server ve iOS gizlilik doğrulaması açık. [Yayın durumu](https://github.com/ilker-Akbal/VOLLEYWAKE/blob/e27b839e27265944a1b6c340fce9d451f6b0da88/docs/RELEASE_READINESS.md) · [iOS hazırlığı](https://github.com/ilker-Akbal/VOLLEYWAKE/blob/e27b839e27265944a1b6c340fce9d451f6b0da88/docs/IOS_BUILD_GUIDE.md)
