# GeriGonder 0.5.0 · Faz 5 teknik teslimi

**Android 16 emülatöründe Google demo rewarded reklamı uçtan uca doğrulandı.** Teklif reddedildikten sonra oyun sürdü. Bir sonraki doğal sonucun temel ödülü 6 kristaldi ve bakiye reklamdan önce 30’du. Gerçek earned callback 4 kristal ekledi. Kapatma ve süreç yeniden başlatıldıktan sonra bakiye 34 kaldı. Oyuncu testi kiti reklamsızdır. Gerçek oyuncu oturumu ve gerçek gelir sıfırdır.

## Teslim ve bütünlük

Başlangıç `phase-4-development@7165c0e`, yerel geliştirme dalı `phase-5-development`. Paket adı `com.gerigonder.arcade`, sürüm `0.5.0`, versionCode `5`. Faz 4 EXE, APK ve ZIP’inin önceki SHA-256 değerleri tekrar doğrulandı. Windows EXE'nin GL Compatibility ile gerçek açılışı çalıştırıldı.

| Çıktı | Bayt | SHA-256 |
|---|---:|---|
| [Windows EXE](../build/phase-5/windows/GeriGonder.exe) | 110.706.896 | `bad13d365a7139a2a1cebf193190236b0dc7706f33ffcef331dc7db8ec1ec71d` |
| [Android reklamsız debug](../build/phase-5/android/GeriGonder-adfree-debug.apk) | 58.486.842 | `d2899957125f6bb06a010a436127c731188e1b68427262b8deb3ba7e4b477eb1` |
| [Android demo debug](../build/phase-5/android/GeriGonder-adtest-debug.apk) | 71.996.426 | `095e0df8ce1c140484c2a35ce09cf87b8af22dc270ce146fa22201f85c571523` |
| [Oyuncu testi ZIP’i](../build/phase-5/distribution/GeriGonder-0.5.0-oyuncu-testi.zip) | 97.441.563 | `05d036721f6a58bcddbf22b9223e3800ed8d30868e0e7bf2461425132529e360` |

ZIP tekrar açıldı, içerik özetleri ve CRC denetlendi. İçindeki tek APK reklamsızdır. 0.4.0 Android paketi 58.461.208 bayttı. 0.5.0 reklamsız APK artışı 25.634 bayt. Aynı sürümün demo APK’sı reklamsız paketten 13.509.584 bayt (%23,1) büyüktür. İki APK’da native kütüphaneler sıkıştırılarak karşılaştırıldı.

## Android kaynakları ve derleme

Poing Studios’un resmi **v5.1.0** kararlı sürümü, Git etiketi `615974e9f66921a54e3c71c33db0856bdbf19d13`. Godot 4.7.2 için sunulan Android arşivinden sadece ads/core debug AAR’ları kullanılır. Rewarded yükleme, fullscreen ve earned sinyalleri çalışan APK üzerinde doğrulandı. Tek ads AAR’ı başka format sınıfları da içerir. Manifest yalnız temel Poing ve rewarded singleton’larını, ayrıca UMP köprüsünü kaydeder. Mediation ağı, Firebase Analytics veya Crashlytics eklenmedi. Poing MIT bildirimi demo APK’daki `META-INF/Poing-Studios-LICENSE.txt` içinde de bulunur. Godot ve font lisansları oyuncu ZIP’indedir. Google SDK ikilileri Google’ın kendi koşullarına tabidir. [Resmi sürüm](https://github.com/poingstudios/godot-admob-plugin/releases/tag/v5.1.0) · [Poing MIT lisansı](../tools/admob/Poing-LICENSE.txt) · [Google geliştirici koşulları](https://developers.google.com/terms)

| Girdi | Sabitlenen değer |
|---|---|
| Godot 4.7.2 Stable Android kaynak şablonu | SHA-256 `a15416b528efb0a19a7d187e4d9f4e5336d0689144b111329fb4bd12c4447ad3` |
| Poing 4.7.2 Android arşivi | `f7fdf644d50c0e231d8f02ae044057e489d0bcafcf50e908a4858477e7ee05ee` |
| Poing ads / core debug AAR | `fac3128d6e64b59666b1bac3097952bbbde2f1b1573656cd51b9f64f745edd79` / `f78a4075635d4d3f27d7de66d350fb77c16f21e60e24ceee702c80efe5b96e29` |
| İncelenen Poing GDScript / iOS arşivleri | `8c53ff52719edf6a81cc7d32a9cdaad2d9e11693c85faca25008a1c19355726f` / `6e7f1c807761f9c0ad45d335ac4c74acd4bba7a31f9e1c7cd16a5220010cce71` |
| Gradle 8.14.3 dağıtımı | `bd71102213493060956ec229d946beee57158dbd89d0e62b91bca0fa2c5f3531` |
| Android araçları | AGP 8.13.2, JDK 17.0.21, Kotlin 2.1.21, Build-Tools 36.0.0, compile/target 36, minSdk 24 |
| Reklam bağımlılıkları | Google GMA Next-Gen 1.4.0, Google UMP 4.0.0, AndroidX ConstraintLayout 2.2.0. Gradle compile/runtime bağımlılıkları kilitli. |

Standart APK şablonu oyuncu paketinden SDK’yı fiziksel olarak dışarıda tutar. Demo paketi için proje altındaki Gradle şablonu, özel SDK yolları ve bağımlılık önbelleği kullanılır. İlk denemede şablonun Gradle 8.11.1 dönüşüm önbelleğinde Windows dizin taşıma hatası oluştu. Sabitlenmiş yeni wrapper ve AGP ile derleme geçti. Özel NDK 28.2.13676358 yolu kullanıldı, Godot motoru hazır AAR’dan geldi. [Gradle doğrulama değerleri](https://gradle.org/release-checksums/) · [Android Gradle Plugin](https://developer.android.com/build/releases/agp-8-13-0-release-notes) · [Tam bağımlılık ağacı](../tools/admob/gradle.lockfile) · [Kurulum tarifi](../tools/admob/prepare.py)

Her iki APK’da ARM64 ve x86_64 için `libgodot_android.so` ve `libc++_shared.so` denetlendi. Bütün ELF PT_LOAD bölümleri en az 16.384 bayt hizalı ve dosya ofseti ile sanal adres 16 KiB modülünde uyumlu. `zipalign -c -P 16 4`, APK Signature Scheme v2 ve v3 geçti. Çalışan AVD sayfa boyutu 4.096 bayt. 16 KiB çekirdek üzerinde yürütme ayrı bir cihaz testidir. Reklamsız DEX’te GMA ve UMP yoktur. İzinler ve kaynakları [veri envanterinde](PRIVACY_DATA_INVENTORY.md), ham incelemeler [reklamsız APK](../build/phase-5/qa/adfree-package.json) ve [ad-test APK](../build/phase-5/qa/adtest-package.json) çıktılarındadır.

## Oyuncu akışı ve güvenilir ödül

- Windows, reklamsız Android ve eksik production yapılandırması null sağlayıcı kullanır. Native sağlayıcı Android, debug ve `ad_test` koşullarını birlikte arar. Yayın aracındaki kapı demo/canlı alanları doğrular. Otomatik sağlayıcı çiftleri yalnız editor script çalıştırırken bellekte veya geçici profilde kullanılabilir.
- Oturum başında Google UMP durumunu yeniler. Gereken formu SDK sunar. Sonuç başarılıysa ve gerçek `canRequestAds()` izin veriyorsa SDK bir kez başlatılır. Poing’in GDScript yüzeyinde bu yöntem bulunmadığından küçük bir Java Godot eklentisi doğrudan UMP’yi çağırır. Tercih formu gerekiyorsa Ayarlar’da görünür. Ağ/consent hatasında normal oyun sürer. [UMP kılavuzu](https://developers.google.com/admob/android/next-gen/privacy) · [Native köprü](../tools/admob/native/ConsentGate.java)
- İlk sonuca, katılımsız/erken gönüllü çıkışa, öğreticiye, geliştirici senaryosuna veya anonim oyuncu testine teklif verilmez. Uygun doğal sonuçtan sonra oyun önce kaydedilir. O tur için en çok bir teklif seçilebilir. Gösterimler arasında en az 120 saniye ve hareketli 1.800 saniyede en çok üç gösterim vardır. Kalıcı saat/rezervasyon, süreç yeniden başladığında da geçerlidir. Oturum içinde ileri saat sıçramasını monotonic süre sınırlar. Geri alınan saat kısıtı uzatabilir. Sunucusuz sistem cihaz saati ve kullanıcı tarafından değiştirilmiş profile karşı sınırlıdır.
- Durumlar Unsupported, Disabled, ConsentRequired, Initializing, Loading, Ready, Showing, RewardEarned, Closed ve Failed. Bir sonuç için en çok iki yükleme, arada 4 saniye ve 18 saniye yükleme sınırı vardır. Hazır reklam 55 dakika sonra elenir. Uygunluk ve UMP izni yükleme ve seçimde tekrar kontrol edilir. Oyuncu sonuçtan ayrılırsa geç gelen yükleme açılmaz. Sonuç ekranında tekrar ve ana menünün yeri reklam hazır olurken sabit kalır. [Merkezi politika](../scripts/ads/ad_policy.gd) · [Servis](../scripts/ads/rewarded_service.gd)
- Seçimde 128 bit rastgele işlem kimliği, tur kimliği, zaman ve `min(kaydedilmiş temel ödül, 4)` profilde atomik olarak rezerve edilir. Başarı, ilk tamamlama veya mağaza bakiyesi hesaba girmez. SDK nesnesi gösterilirken native kimlik bu işleme bağlanır. Yalnız `on_rewarded_ad_user_earned_reward` geçerli kanıt oluşturur. Bakiye ve ödendi işareti aynı profil kuşağına yazılır. Eski bir sonuçtan gelen geçerli callback doğru işlemi öder. İkinci callback ödemez. Ekrana dönüş, tıklama, süre veya kapanışla ödül çıkmaz. [Android rewarded](https://developers.google.com/admob/android/next-gen/rewarded) · [Profil işlemi](../scripts/services/profile_store.gd)
- Fullscreen sırasında giriş kesilir, önceki Master ses durumu saklanır. Kapanınca sonuç, ses ve güvenli alan geri gelir. Gösterilemeyen veya başlamayan sunum oyunu serbest bırakır. Gerçek callback alındıktan sonra geçici disk hatası olursa eldeki kanıtla tekrar denenir. Süreç callback teslim edilmeden veya diskte geçerli bir kuşak oluşmadan öldürülürse tamamlanmayı sunucusuz cihazdan kanıtlamak mümkün olmaz. Teslim edilmiş işlemde intent/kuşak kurtarma çift ödemeyi önler.

## Kısa tur ekonomisi

İlk ölçümde bir yakalama ve üç saniye sonrası art arda gönüllü çıkış, dakikada 80 temel kristale ulaşıyordu. Seed 72 ile otomatik bitirilen Zincir Ustası yolu bir yakalama ve 1,95 saniye ile 123,08 kristal/dakika verebiliyordu. Düzeltme yalnız gönüllü çıkış ve tekrar tamamlanan kısa mücadelenin katılım payına uygulanır. İlk katılım için dört kristallik kapasite vardır. Aktif oyun her üç saniyede bu payın bir kristalini geri kazandırır. Yakalama/dalga/boss payları, doğal yenilgiler, ilk tamamlama, başarılar ve fiyatlar korunur. Hızlı bitirilen ilk mücadele tam temel ödülü alır. Bu düzenleme reklamsız oyunda da aynıdır.

İlk turdan sonra 50 tekrar için **temel kristal/dakika** aşağıdadır. Aktif süre savaş saatidir. Duvar saati modeline tur başına açıkça varsayılan dört saniye sonuç/yeniden giriş eklenmiştir. Bir defalık ödüller ve reklamlar hariçtir. Süreler oyuncu davranışı tahmini değildir. [Çalıştırılabilir hesap](../tests/ad_economy.gd) · [Sayısal sonuçlar](../build/phase-5/qa/ad-economy.json)

| Senaryo | Savaş sn | Önce aktif / duvar | 0.5.0 aktif / duvar |
|---|---:|---:|---:|
| Classic başlangıç | 23 | 18,26 / 15,56 | 18,26 / 15,56 |
| Classic orta | 68 | 10,59 / 10,00 | 10,59 / 10,00 |
| Classic ileri | 111 | 14,05 / 13,57 | 14,05 / 13,57 |
| Doğal erken yenilgi | 7 | 34,29 / 21,82 | 34,29 / 21,82 |
| Gönüllü erken çıkış | 3 | 80,00 / 34,29 | 20,00 / 8,57 |
| Sonsuz | 300 | 7,20 / 7,11 | 7,20 / 7,11 |
| Zincir Ustası tekrarı | 1,95 | 123,08 / 40,34 | 19,69 / 6,45 |

## Doğrulama

**528 Godot kontrolü, 37 Python araç testi, 18 otomatik rota ve eşzamanlı profil yazma testi geçti.** Önceki 481 + 27 kapsamı korunur. Altı eski ekonomi senaryosunda 30 kontrol noktası, Faz 5’te ayrıca yedi hız karşılaştırması çalıştırıldı. Mock testleri izolasyon, izin reddi/değişimi, no-fill, sınırlı retry, timeout, başarısız gösterim, kanıtsız kapanış, iki callback sırası, eski/yanlış kanıt, saat sınırları, atomik kurtarma, disk hatası ve arka plan/ses/giriş durumlarını kapsar. Gerçek Android deneyi aşağıdadır. [Godot testleri](../tests/phase_five.gd) · [Araç testleri](../tests/test_phase_five.py)

Pixel_8, Android 16/API 36, x86_64 salt okunur AVD. 0.4.0’daki bir tamamlanmış tur, 4 kristal, koleksiyon, seçimler, başarılar ve eğitim bayrağı `adb install -r` ile korundu. İki 0.5.0 APK’sı da çevrimdışı açıldı ve doğal tur ödülünü verdi. Çevrimdışı ad-test turunun temel ödülü 6 idi. Çevrimiçi testte UMP `canRequestAds=true` bildirdi. Bu oturumda SDK form gerektirmedi.

| Gerçek SDK gözlemi | Sonuç |
|---|---|
| İlk hazır teklifi ana menüyle reddetme | Otomatik gösterim açılmadı, bakiye korundu, sonraki tur oynandı. |
| Uygun sonuç → bilinçli seçim | Reklamdan önce bakiye 30. Gerçek iki yükleme 2.108 ms ve 926 ms sürdü. İkinci teklif seçildikten 67 ms sonra fullscreen bildirimi geldi. |
| Earned → kalıcı kayıt → kapanış | Gösterimden 7.781 ms sonra earned, ardından 3 ms içinde tek 4 kristal kaydı. Dikey sonuç ekranı ve bakiye 34 geri geldi. Süreç yeniden başlatıldığında 34 okundu. |
| Callback gelmeden süreç öldürme | Ayrı salt okunur AVD’de demo açıldı. Earned gelmeden süreç kapatıldı. Yeniden açılışta bir ödenmemiş rezervasyon ve aynı 12 kristal vardı. |
| Erken Android geri hareketi | Google’ın gösterdiği bu demo erken geri hareketinde açık kaldı. O anda bakiye 18’di. Sağlayıcı earned verdikten sonra kapatma çalıştı ve 22 okundu. Ödülsüz gerçek erken dismiss bu kreatifte gözlenmedi. Mock’ta dismiss-only ve iki callback sırası ayrı test edildi. |

Aşağıdaki üç ekran soldan sağa ilk hazır teklifi, Google’ın **Test Ad** etiketli sunumunu ve tamamlanan teklifte 34 kristale ulaşan sonuç ekranını gösterir. Geliştirici ölçüm CSV’si yalnız Ayarlar’dan açılan oturumda yazıldı. Etkileşimler oyunun düğmeleri ve Android’in geri hareketiyle sınırlı kaldı. [Doğrulama verisi](media/phase5/verification.json) · [Android test akışı](../tests/android_phase_five.py)

![Android emülatöründe ödül teklifi, Google test reklamı ve 34 kristalli sonuç](media/phase5/android-demo.webp)

## Performans

Masaüstü Windows 11, i7-13700H, RTX 3050 Laptop 6 GB, GL Compatibility, 450 × 800. Normal ve yoğun senaryoların her birinde 960 karede sırasıyla ortalama 120,00 / 120,00 FPS, p95 8,397 / 8,435 ms ölçüldü. Standart stres p95 11,807 ms. Faz 4’ün en ağır 14 kapasite, 112 mermi ve yoğun kozmetik efekt sahnesinde 300 karede **84,52 FPS, p95 12,778 ms** görüldü. Faz 4 aynı sahnede 84,72 FPS ve 12,619 ms idi. Bu sahne 120 FPS hedefinin altında kaldı. [Masaüstü benchmark](../build/phase-5/qa/benchmark.json) · [Ağır sahne](../build/phase-5/qa/phase4-render.json)

Android ölçümleri aynı 1080 × 2400 Pixel_8 AVD’de, API 36 ve host GPU ile yapıldı. Çevrimiçi karşılaştırmada her APK için üç kez `am force-stop` ve `am start -W` kullanıldı. TotalTime Android etkinliğinin açılışıdır. Menü belleği açılıştan beş saniye sonra, savaş belleği aynı giriş dizisinin sonunda `dumpsys meminfo` TOTAL PSS olarak okundu.

| Çevrimiçi AVD ölçümü | Reklamsız | Ad-test |
|---|---:|---:|
| Soğuk açılış, üç ölçüm (ms) | 918 / 1.588 / 1.864 | 874 / 716 / 1.142 |
| Menü PSS medyanı (KiB) | 173.262 | 269.184 |
| Classic savaş PSS (KiB) | 194.921 | 287.476 |
| Prizma Fırtınası savaş PSS (KiB) | 206.665 | 288.226 |
| Classic, pencere FPS medyanı / en yüksek pencere p95’i | 58,16 / 34,42 ms | 59,99 / 18,26 ms |
| Prizma Fırtınası, aynı ölçüm | 58,18 / 18,73 ms | 59,05 / 18,48 ms |

Her rota için SurfaceFlinger’ın oyunun BLAST yüzeyinden üç pencere alındı. Her pencerede 126 ardışık sunum aralığı vardı. Bu kısa denemede iki yapının kare hızı 60 hedefi civarındaydı. SDK’lı menünün medyanı 95.922 KiB daha yüksekti. Açılış süreleri değişkendi. Ek çevrimdışı seride soğuk açılış medyanları reklamsız/ad-test için 1.048 / 605 ms, menü PSS medyanları 212.107 / 264.539 KiB idi. Fiziksel telefonun sürdürülebilir FPS’i, ısısı ve pil tüketimi ölçülmedi.

İlk tamamlanan reklam kapandığında süreç PSS’si 321.536 KiB, bağımsız yaşam döngüsü deneyinde ikinci gerçek gösterim kapandığında 308.382 KiB idi. İki örnekten uzun dönem sızıntı sonucu çıkarılamaz. Ölçülen gönüllü çıkışta ADB girdisiyle bir tur ve menüye dönüş 5,39–5,44 saniye sürdü. Reklamsız üç tekrar 4 / 1 / 1 temel kristal verdi. Ad-test serisi, aynı profilin birikmiş katılım payıyla 2 / 1 / 2 verdi. Yukarıdaki dört saniyelik UI varsayımı ve bu otomatik giriş temposu ayrı verilerdir. [Emülatör ölçümleri](media/phase5/verification.json)

## Gelir aracı ve yayın durumu

Çevrimdışı Python aracı günlük aktif oyuncu, oyuncu başına uygun fırsat, gönüllü seçim, doluluk, dolu reklamın gösterilme oranı, tamamlanma, varsayımsal eCPM ve dönem alır. Gösterim × eCPM / 1.000 brüt gelirdir. Tamamlanma yalnız ödül sayısını etkiler. Aşağıdaki örnek 800 gösterim, 600 tamamlanma ve eCPM’nin para biriminde 2,40 varsayımsal brüt üretir. Edinim maliyeti, vergiler ve diğer maliyetler hariçtir. Ticari sonuç veya sektör ortalaması ölçülmedi. [Hesaplayıcı](../tools/revenue.py)

iOS için sabit paketler ve ortak sağlayıcı sözleşmesi incelendi. macOS/Xcode arşivi, imza, iOS cihazı, fiziksel Android, gerçek oyuncu, zorunlu bölgesel UMP formunun canlı yayıncı mesajıyla gösterimi ve gerçek gelir bu teslimde doğrulanmadı. Canlı yayın için yayıncı hesabı, gerçek kimlikler, hedef kitle kararı, gizlilik beyanları, mağaza bağlantısı, app-ads.txt doğrulaması, readiness ve ayrı bir release değişikliği gerekir. [AdMob ve iOS kurulumu](ADMOB_SETUP.md) · [Veri envanteri](PRIVACY_DATA_INVENTORY.md)

## Yeniden çalıştırma

Proje kökünde Windows PowerShell 5.1 kullanın. Emülatör testleri temiz Pixel_8 AVD’sini salt okunur örnek olarak başlatır. `ads` senaryosu yalnız resmi demo hesaba erişir. `perf` aynı iki APK’yı ayrı ölçer.

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\Test.ps1
powershell -ExecutionPolicy Bypass -File .\tools\Export.ps1
powershell -ExecutionPolicy Bypass -File .\tools\PackagePlaytest.ps1
powershell -ExecutionPolicy Bypass -File .\tools\Benchmark.ps1
powershell -ExecutionPolicy Bypass -File .\tools\CapturePhase4.ps1
python -B tests/android_phase_five.py --case ads --avd Pixel_8 --port 5582
python -B tests/android_phase_five.py --case perf --avd Pixel_8 --port 5584
python -B tests/android_phase_five.py --case lifecycle --avd Pixel_8 --port 5586
python -B tools/admob/config_gate.py --variant production
python -B tools/revenue.py --dau 100 --opportunities 2 --opt-in 0.5 --fill 0.8 --ecpm 3 --days 10 --completion 0.75
```
