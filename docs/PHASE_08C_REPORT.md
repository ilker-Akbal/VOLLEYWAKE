# VOLLEYWAKE 0.8.0 · Faz 8C teslim raporu

26 Kasım 2026. VOLLEYWAKE kendi satın alma hizmetine ihtiyaç duymadan açılıyor. Market yerel profili, Google Play Billing 9.1.0 köprüsünü ve iOS için hazırlanan StoreKit 2 kaynağını kullanıyor. Android versionCode 8, ana kimlik `com.gerigonder.arcade`, iç proje adı `GeriGonder` ve kayıt yolu `user://profile.json`.

## Kaynak ve ürün kararı

Temiz çalışma ağacı ve özel remote doğrulandı. `phase-8c-serverless` dalı GitHub main birleşimi `e27b839e27265944a1b6c340fce9d451f6b0da88` üzerinden açıldı. Faz 8B’nin servis kodu, dağıtımı, güvenlik ve kurtarma testleri aynı commit’te incelenebilir. 0.8.0 çalışma ağacından HTTP doğrulayıcı, hesap/kurtarma ekranları, RSA cüzdanı, servis defteri ve dağıtım araçları çıkarıldı. Sunucu, hosting veya ücretli servis alınmadı. [Faz 8B kaynak arşivi](https://github.com/ilker-Akbal/VOLLEYWAKE/tree/e27b839e27265944a1b6c340fce9d451f6b0da88)

Sekiz SKU korundu. Altı kristal paketinin miktarı ve Hangar fiyatları aynı. `remove_ads` kalıcıdır. Yeni kurulumda eski 250 kristalin harcanıp harcanmadığı belirlenemediği için `starter_pack` adayı yalnız Fırlatma Uçurtması ve Çifte Flama verir. İlk alım ve geri yükleme aynı iki kozmetiği açar. Yayıncı mağaza açıklamasını ve fiyatı onayladıktan sonra satışa geçebilir. [Ürün ve ekonomi](BILLING_SETUP.md) · [Güncel İngilizce Market](media/phase8c/store-en.png) · [Türkçe Market](media/phase8c/store-tr.png)

## Teslim ve geri yükleme

Android köprüsü fiyatı mağazadan sorgular ve satın alma penceresini açmadan hemen önce seçeneği tekrar kontrol eder. Play’in özgün satın alma verisinin imzası, uygulamanın Play lisans açık anahtarıyla denetlenir. Bekleyen, iptal edilmiş ve doğrulanamayan işlemler yeni içerik vermez. `PurchaseLedger` işlem özetini, platformu, ürünü, verilen içeriği ve grant/sonlandırma durumunu profilin atomik kaydında saklar. Yedek yazımı doğrulandıktan sonra kalıcı ürüne acknowledge, tüketilebilir ürüne consume uygulanır. Süreç kapanırsa mağaza bildirimi yeniden işlenebilir. Google’ın üç günlük onay süresi satın alınmış duruma geçişle başlar. [Play Billing](https://developer.android.com/google/play/billing/integrate)

Kalıcı hak ve ücretli bakiye cihazda süresiz kullanılabilir. Başarısız veya tek bir boş sahiplik yanıtı hakkı geri almaz. İki bağımsız, ağ ve ürün fiyatıyla desteklenen başarılı Play sorgusunda en az 24 saat arayla eksik görülen kalıcı hak askıya alınır. Mağaza sahipliği tekrar bildirirse hak geri açılır. İmzalı geri alma ayrıca işlenir. Geçerli `remove_ads` banner ve interstitial yüklemelerini durdurur. Üçüncü uygun doğal sonuç, 120 saniye aralık, isteğe bağlı rewarded, UMP ve varsayılan kapalı savaş banner’ı korunur.

Cihaz sahibi yerel kaydı veya uygulamayı değiştirebilir. İstemci doğrulaması sunucu doğrulamasıyla eşdeğer güvenlik sağlamaz. Tüketilmiş kristallerin kalan bakiyesi, harcama geçmişi ve platformlar arası aktarım garanti edilmez. Android istemcisi tüketilmiş paket iadelerini güvenilir biçimde izleyemez. Bakiye ve aktarım sınırları iki dilde ödeme düğmesinden önce ve geri yükleme sekmesinde görünür. Android iade sınırı her iki gizlilik bildiriminde de açıklanır. [Güvenlik ve cihaz kaydı](BILLING_SETUP.md) · [Google güvenlik rehberi](https://developer.android.com/google/play/billing/security) · [Veri envanteri](PRIVACY_DATA_INVENTORY.md)

## Temiz checkout ve test sonuçları

Oyun paketleri temiz ve ayrı bir Git checkout’unda `fa09b5b` kaynağından üretildi. SDK 36, JDK 17 ve indirilmiş bağımlılık önbelleği yerel araç zincirinden kullanıldı. Genişletilen son testler ikinci temiz checkout’ta `73773ca` üzerinde çalıştı. İki commit arasında dağıtılan oyun kodu veya kataloğu değişmedi. Aşağıdaki testlerde hata sayısı sıfırdır. [Paket özetleri ve ölçüm kaydı](media/phase8c/verification.json)

| Alan | Ölçülen sonuç |
| --- | --- |
| Oynanış | 709 Godot kontrolü, gerçek ana sahne, öğretici, dokunma, zafer/yenilgi ve tekrar deneme. 18 oyun rotası ve 154 premium kontrolü. |
| Market | 50 kontrol. JSON native köprü yolu, mağazadan gelen fiyat biçimi, iptal/bekleme, yinelenen token, satın alma ekranında süreç kaybı, grant ile consume arasında kesinti, yazılamayan yedek, acknowledgement tekrarı, yeni kurulumda kalıcı restore, iade ve ayrı bakiyeler. |
| Reklam | 23 yerleşim kontrolü. Geri yüklenen reklam kaldırma hakkı, ödemeyle eşzamanlı sunum, üç sonuç ve 120 saniye aralığı dahil. |
| Python | 52 proje testi ve 8 pazarlama testi. Önceki 88 proje testindeki 23 servis işlemi ve 13 servis güvenliği/işletim testi, Faz 8B kapsamı olarak Git geçmişinde kaldı. |
| Yayın kapıları | Lisans hesabı onayı, üretim ödeme onayı veya canlı reklam ayarları olmadan ilgili üç seçenek sıfırdan farklı kodla durdu. Mağaza fiyatı alınamadığında satın alma düğmesi kapalı kaldı. |

### Android ve Windows

Windows EXE gerçek ana sahneyi GL Compatibility ile açtı. API 36, x86_64, 16.384 bayt sayfalı emülatörde araştırma APK’sı uçak modunda ve varsayılan ağ yokken açıldı. Dokunarak Market’e, premium görünümlere ve Flight School öğreticisine girildi. Monetizasyon ve release doğrulama APK’ları ile iki AAB’nin beşer cihaz split’i de çalıştırıldı. Görüntü 720 × 1280, 280 dpi, çizici Android Emulator OpenGL ES Translator, ana GPU NVIDIA GeForce RTX 3050 Laptop. Süreler tek soğuk açılışta `am start -W`, bellek menüde tek `dumpsys meminfo` örneğidir. Fiziksel telefon performansı ölçülmedi.

Play Store yüklü, oturum açılmamış ayrı 4 KiB emülatörde de gerçek Billing Library çağrıldı. Instrument bağlantı kodu 3, ürün ve sahiplik sorgu kodları −1, fiyatlanan ürün ve sahip olunan işlem sayısı sıfır. Bu deneme gerçek fiyatı, ödeme penceresini veya lisans alımını doğrulamadı. Başarılı işlem senaryoları yalıtılmış fixture ile sınandı. Önceki fazlarda ve bu teslimde gerçek ödeme yapılmadı. [Lisans testi koşulları](PLAY_CONSOLE_SETUP.md) · [Google test rehberi](https://developer.android.com/google/play/billing/test)

APK’larda v2/v3 imzaları, iki ABI’nin ELF segmentleri ve 16 KiB ZIP hizalaması geçti. AAB’lerde JDK arşiv ve akış imza denetimi, bundletool validate ve oluşturulan split APK’ların imza/hizalama kontrolleri geçti. Yerel production AAB Billing 9.1.0 içerir. Tahsilat kapısı kapalıdır, canlı reklam yapılandırması yoktur. [Yeniden üretim](ANDROID_RELEASE_GUIDE.md)

| Yerel çıktı, `build/phase-8c/` altında | Bayt | SHA-256 |
| --- | ---: | --- |
| `windows/VOLLEYWAKE.exe` | 111714048 | `1b210979e34508b6f217e1067001efbb1de81d604963cdfb3b8cfe1ece7830de` |
| `android/VOLLEYWAKE-research-debug.apk` | 59492797 | `33703582683dd32cc3962a08ed1d7c23fe2350877aaa26cffa7757454020e5b5` |
| `android/VOLLEYWAKE-monetization-test.apk` | 73760157 | `afacbd8f0a4ae7c8f34a39d49117055218f98010279b8ea723fb5afdf76fe1da` |
| `android/VOLLEYWAKE-production-local.aab` | 55634147 | `76e58a0bcf4ef6656803dc6deb97925e1b52cfc1c41b0464aa39669f253bce5d` |

## Yayıncıda kalan doğrulamalar

Apple için ürün sorgusu ve satın alma, doğrulanmış işlem süzgeci, updates, unfinished, currentEntitlements, finish ve oyuncunun başlattığı AppStore.sync kaynakları hazırlandı. Windows’ta iOS derlemesi veya Sandbox testi yapılmadı. Eşleşen Godot başlıklarıyla macOS/Xcode derlemesi, App Store Connect ürünleri, Sandbox test hesabı, fiziksel iPhone ve imzalı arşiv gerekiyor. Mevcut iOS reklam yolu kapalıdır. [iOS derleme ve Sandbox adımları](IOS_BUILD_GUIDE.md) · [Apple Transaction](https://developer.apple.com/documentation/storekit/transaction)

Canlı Play lisans testi için yayıncı ürünleri, uygulamanın açık anahtarı ve lisans test hesabı gerekiyor. İki platform için fiyat onayı, dağıtım imzası, gizlilik ve destek iletişimi, cihaz ve insan oyuncu doğrulaması yayın öncesinde tamamlanmalıdır. Geliştirici sitesinin İngilizce ve Türkçe sürümleri, destek ve gizlilik sayfaları yerelde güncellendi. Mağazaya veya bir web barındırma hizmetine yükleme yapılmadı. [Yayın durumu](RELEASE_READINESS.md)
