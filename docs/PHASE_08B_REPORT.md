# VOLLEYWAKE 0.7.0 · Faz 8B sürüm adayı

**Yerel sürüm adayı, Google Play lisans testine hazırlık.** Sunucu satın alma yetkisini, kurtarma onayını ve defterin güncelliğini denetliyor. Android her doğrulama isteğini kurulumun Keystore anahtarıyla imzalıyor. Gerçek para ve canlı reklam kapıları kapalı. Çalışma `be4947cf6dd702884fef8d4d6842275253bdb2e0` üzerinden mevcut PR #1’e eklendi. [PR #1](https://github.com/ilker-Akbal/VOLLEYWAKE/pull/1)

| Teslim | Sonuç |
| --- | --- |
| Sunucu, defter ve Google sözleşmesi | Cihaz kanıtı, yedi günlük oturum, iptal/aktarım, işlem içinde hesap ve yedek onayı, iade güncelliği, atomik harcama, tek hibe ve kurtarılabilir consume/ack teslimi doğrulandı. [Bulgular ve regresyonlar](https://github.com/ilker-Akbal/VOLLEYWAKE/blob/e27b839e27265944a1b6c340fce9d451f6b0da88/docs/COMMERCE_SECURITY_REVIEW.md) |
| Ortam ve dağıtım | Mock, lisans ve production kimlikleri ayrıldı. SQLite dosyası ortam ve anahtarlara bağlı. Linux’ta Caddy, Uvicorn, işçi ve izleyiciyle gerçek yerel HTTPS kuruldu. API ve işçi yeniden başlatılınca aynı defterle hazır duruma döndü. [İşletim rehberi](https://github.com/ilker-Akbal/VOLLEYWAKE/blob/e27b839e27265944a1b6c340fce9d451f6b0da88/docs/PRODUCTION_DEPLOYMENT.md) |
| Yedek | Çalışan servisten şifreli snapshot alınıp ayrı bir dizine açıldı. Bütünlük, imzalama anahtarı, oturum iptali ve inceleme kilidi doğrulandı. Bekleyen teslim içeren ikinci tatbikat aynı hibeyi bir defa tamamladı. [Geri yükleme](https://github.com/ilker-Akbal/VOLLEYWAKE/blob/e27b839e27265944a1b6c340fce9d451f6b0da88/docs/BACKUP_RESTORE.md) |
| Android | Ana kimlik `com.gerigonder.arcade`, sürüm 0.7.0 (7). Cihaz sorgusu fiyat sağlayamadığında iki dilde ödeme durumu açık. Ödeme, reklam ve UMP ekranları birbirini bekliyor. Aktif savaş banner’ı varsayılan kapalı. [Sekiz ürün ve lisans testi yolu](https://github.com/ilker-Akbal/VOLLEYWAKE/blob/e27b839e27265944a1b6c340fce9d451f6b0da88/docs/PLAY_CONSOLE_SETUP.md) |
| Oyuncu hakları | Son geçerli cüzdan aynı kurulum ve Android açılışında en fazla 72 saat kullanılabilir. Yeniden başlatılan telefonda çevrimiçi yenileme gerekir. Ücretli harcama için güncel sunucu gerekir. [Oyuncu ve destek rehberi](https://github.com/ilker-Akbal/VOLLEYWAKE/blob/e27b839e27265944a1b6c340fce9d451f6b0da88/docs/PURCHASE_RECOVERY_SUPPORT.md) |

## Temiz kaynak ve regresyon

Git üzerinden ayrı bir dizine alınan kaynakta sabit hash’lerle Python ortamı kuruldu. Godot 4.7.2 temiz importu, ana sahne, tam regresyon, Windows paketinin açılışı, Android APK/AAB dışa aktarımı ve ayrı lisans provası çalıştırıldı. Android SDK 36, JDK 17 ve Gradle’ın indirilmiş bağımlılık önbelleği yerel araç zincirinden sağlandı. Yeni derlemede eski oyun paketi kullanılmadı. İlk temiz koşu eski QA dizinine bağımlılık buldu. Test ve paketleme yolları düzeltildikten sonra doğrulama tekrarlandı.

| Kontrol | Sonuç |
| --- | --- |
| Godot ve oyun | 709 temel kontrol, 18 mod rotası, 154 premium kontrol. Öğretici yakalama/sürükleme/bırakma, duraklatma, yenilgi, zafer ve tekrar oynama kapsamı korundu. |
| Market ve reklam | 35 Store kontrolü ve 23 reklam yerleşimi kontrolü. Geri yüklemeden gelen olumsuz callback açık ödemenin ekran kilidini kaldıramıyor. |
| Python | 88 proje testi ve 8 pazarlama aracı testi. Defter kapsamı 23 mevcut test ve 13 yeni güvenlik/işletim testi içeriyor. Yerel JDK testi fiyat, para birimi ve satın alma seçeneği değişimini de sınadı. |
| Android emülatörü | API 36, x86-64, 16 KiB sayfalar, GL Compatibility. Araştırma, monetizasyon, lisans provası ve release doğrulama APK’ları ile iki AAB’nin cihaz split’lerinde Market, premium ürün ve kostüm ekranları çalıştı. Cihaz Keystore P-256 imzasını üretti ve eski şifreli cüzdan kaydını reddetti. |
| Play bağlantısı | Ayrıca Play Store yüklü, hesap girişi yapılmamış 4 KiB API 36 emülatörü kullanıldı. Billing bağlantı kodu 3, ürün ve sahiplik sorgu kodları −1 oldu. Ürün sayısı ve tahsilat sıfır. Market ve kostüm ekranları erişilebilirdi. Hazır testçi onayı olmadan gerçek lisans derleme komutu beklenen kapıda durdu. |
| AAB imzası | Özgün JarFile ve yeniden sıralanan JarInputStream tüm yük girişlerinin SHA-256 ve imzacılarını eşleştirdi. Her iki pakette jarsigner ve bundletool doğrulaması geçti. Üretilen split APK’ların v2 imzası ve 16 KiB hizalaması ayrıca denetlendi. Kullanılan release anahtarları kısa ömürlü yerel doğrulama anahtarlarıdır. [JDK JarInputStream sözleşmesi](https://docs.oracle.com/en/java/javase/17/docs/api/java.base/java/util/jar/JarInputStream.html) |

Derlenen oyun kaynağının commit’i, lisans önkoşulunun ayrıca sınandığı revizyon, paket hash’leri, imzalanmış giriş sayıları, emülatör ve işletim sonuçları makine tarafından okunabilen kayıtta bulunur. Üretilmiş APK, AAB ve özel anahtarlar Git geçmişine eklenmedi. [Doğrulama kaydı](media/phase8b/verification.json)

Faz 8A bağımlılık kilidindeki üç kamuya açık güvenlik bildirimi nedeniyle Guava, Protobuf Lite ve Okio güncellendi. Yeni Gradle çözümündeki 94 SDK bağımlılığı ve 38 production bağımlılığı ayrı ayrı tarandı. Hazır olma alarmı yerel API kontrollü olarak durdurulup yeniden başlatılarak sınandı. İzleyici hem kesintiyi hem de toparlanmayı kaydetti. [Bağımlılık taraması](media/phase8b/dependencies.json)

## Küçük sunucu ölçümü

Ölçüm Docker Desktop Linux x86-64 üzerinde Python 3.12.16 ve SQLite 3.40.1 ile yapıldı. Docker sanal makinesinde 20 mantıksal işlemci ve yaklaşık 31,2 GiB bellek vardı. API ve işçi ayrı ayrı en fazla 1 CPU ve 256 MiB ile sınırlandı. Trafik Windows istemcisinden makine içindeki, sertifikası doğrulanan HTTPS proxy’ye gitti. TLS bağlantısı açılışı ve cüzdan imza doğrulaması istemci sürelerine dahildir.

| Örnek iş yükü | Ölçüm |
| --- | --- |
| 1 istemci, 12 imzalı cüzdan okuması | 2,201 sn, 5,5 istek/sn, p50 12,7 ms, p95 2.060 ms, API CPU 0,086 sn |
| 4 istemci, 60 imzalı cüzdan okuması | 2,354 sn, 25,5 istek/sn, p50 12,8 ms, p95 2.074 ms, API CPU 0,543 sn |
| Dört servisin ölçüm sonu belleği | API 28,9 MiB, işçi 27,0 MiB, Caddy 54,9 MiB, izleyici 14,9 MiB. API tepe değeri 41,0 MiB. |
| Çevrimdışı SQLite yazma örneği | 4 yazıcı, 250 hesap, 2.000 hibe, 250 harcama ve 250 iade. 16,008 sn duvar süresi, 4,226 sn işlemci, 37,7 MiB tepe RSS ve 1.081.344 bayt defter. `integrity_check=ok`. |

Bu iş yükü için başlangıç **tahmini** 1 vCPU, 1 GiB RAM ve 10 GiB kalıcı disktir. İşletim sistemi, loglar, anahtarlar, anlık SQLite dosyaları ve yedekler için pay içerir. Bu bir üretim kapasite taahhüdü değildir. En büyük belirsizlik gerçek Google gecikmesi, yoğun eşzamanlı satın alma ve iade birikimidir. Dört istemci örneğinin p95’i iki saniyeyi aştı. İnternetteki hedef hizmet süresi ve gerçek kullanıcı yükü lisans testinde ayrıca ölçülmelidir. [HTTPS örneği](media/phase8b/service-load.json) · [SQLite örneği](media/phase8b/sqlite-load.json)

```powershell
.\tools\Test.ps1
.\tools\Export.ps1 -Target Both
.\tools\Export.ps1 -Target MonetizationTest -LicenseRehearsal
py -3 -B tools/admob/verify_bundles.py
py -3 -B tools/billing/build_probe.py
python -B tests/android_phase_eight.py --probe build/phase-8b/qa/credential-test.apk --bundle-splits
```

HTTPS ölçümünü yerel Compose çalışırken `tools/billing/measure_service.py --ca <yerel-CA> --public <mock-RSA-genel-anahtarı> --out <ölçüm.json>` ile tekrarlayın. SQLite deneyi `tools/billing/measure_sqlite.py` dosyası Python imajına salt okunur bağlanıp `PYTHONPATH=/app`, `--network none --cpus 1 --memory 256m` ile çalıştırılır.

## Açık yayın doğrulamaları

Gerçek Play Console ürünleri, lisans testçisi, gerçek mağaza ödeme ekranı, Google sunucusunda consume/acknowledge ve mağazadan kaynaklanan iade uçtan uca denenmedi. Kamuya açık doğrulayıcı, canlı reklam, gerçek para işlemi, upload key, Play App Signing ve mağaza yayını yapılmadı. Fiziksel Android cihazda ödeme/reklam penceresi geçişleri, yeniden başlatma ve termal performans ölçümü açıktır. iOS/Xcode, StoreKit, App Store Server ve fiziksel iOS doğrulaması açıktır. Yalnızca kullanıcının onayıyla main’e alınabilir.
