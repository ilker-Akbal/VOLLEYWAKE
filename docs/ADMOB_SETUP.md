# VOLLEYWAKE · Android reklam kurulumu

0.8.0 için gelir modeli alt banner, doğal geçişte interstitial ve oyuncunun seçtiği rewarded reklamdır. Geliştirici doğrulaması Google’ın resmî demo birimlerini kullanır. Reklamsız araştırma kiti, Billing içeren reklamsız production AAB ve ayrı reklam doğrulama derlemesi farklı amaçlara hizmet eder. Canlı reklam kapalıdır.

## Birimler ve bağımlılıklar

| Android demo alanı | Resmî Google değeri | Kullanım |
| --- | --- | --- |
| App ID | `ca-app-pub-3940256099942544~3347511713` | SDK manifesti |
| Anchored adaptive banner | `ca-app-pub-3940256099942544/9214589741` | Güvenli genişliğe uyumlu alt banner |
| Interstitial | `ca-app-pub-3940256099942544/1033173712` | Üçüncü uygun doğal geçiş |
| Rewarded | `ca-app-pub-3940256099942544/5224354917` | Oyuncu seçerse en fazla +4 tur kristali |

Google’ın Android demo birimleri yalnız işlev ve yerleşim doğrulaması içindir. Kişisel test cihazı tanımlayıcılarını ve özel yayıncı yapılandırmasını depoya eklemeyin. [Google demo birimleri](https://developers.google.com/admob/android/test-ads) · [SDK başlangıcı](https://developers.google.com/admob/android/next-gen/quick-start)

Godot 4.7.2, Poing v5.1.0, GMA Next-Gen 1.4.0 ve UMP 4.0.0 kullanılır. Android şablonu, JDK 17, Build-Tools 36.0.0, SDK 36 ve proje Gradle bağımlılık kilidi birlikte seçilir. Debug ve release doğrulama kendi varyantlarının AAR dosyalarını kullanır. Yerel release doğrulama kimliği `com.gerigonder.arcade.verification`, asıl oyun kimliği `com.gerigonder.arcade` olarak korunur. [Poing dağıtımı](https://github.com/poingstudios/godot-admob-plugin/releases/tag/v5.1.0) · [Bağımlılık kilidi](../tools/admob/gradle.lockfile) · [APK hazırlama](../tools/admob/prepare.py)

## Native çağrılar ve Android alanı

Poing arşivindeki `AdSize.gd` ekran yönü için adaptive boyut sorgular. `AdView.gd` native oluşturucuya genişlik ve yüksekliği sayısal değerlerle iletir. 5.1.0 Android AAR’ındaki `convertToAdSize`, (`-1,-1`) girdisinde tam ekran yoğunluk genişliğinden SDK adaptive nesnesini oluşturur. Pozitif ölçü verildiğinde sabit boyutlu `AdSize(width,height)` oluşturur. İki yol arasındaki fark çentikli, bölünmüş veya daraltılmış pencerelerde önemlidir.

Projenin `BannerSlot` köprüsü Godot’un gerçek Android render yüzeyini, dekorun sistem çubukları ve kesik alanlar çıkarılmış dikdörtgeniyle kesiştirir. Elde edilen fiziksel genişliği gerçek yoğunluğa böler ve aşağı yuvarlar. Bu dp ölçüsünü doğrudan Google’ın `AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize` çağrısına verir. SDK’nın döndürdüğü aynı nesne `BannerAdRequest.Builder` ile yüklenir. Kreatifin raporladığı genişlik veya yükseklik alana sığmıyorsa doğal boyut korunur ve yerleşim atlanır. [Google anchored adaptive banner](https://developers.google.com/admob/android/next-gen/banner) · [Native uygulama](../tools/admob/native/BannerSlot.java)

Yükleme sırasında AdView görünmez. Native callback, gerekli alt alanı piksel olarak Godot’a bildirir. Bu alan banner, 24 dp etkileşim tamponu ve render yüzeyine denk gelen sistem alt payını içerir. Godot yeni yerleşimi uygulayıp tam bu ölçüyü onaylayınca reklam görünür. Sıfır dolulukta, izin kaybında, gezinme değişiminde ve reklam kaldırma hakkı alındığında görünüm bırakılır. Combat banner’ı yalnız açıkça seçilen Android ad-test geliştirme denemesidir. Savaşta sonradan hazır olan banner ekrana gelmez. Fiziksel konfor ve politika incelemesi bekler. [Önerilen banner yerleşimleri](https://support.google.com/admob/answer/6275335) · [Google’ın sakıncalı bulduğu oyun yerleşimleri](https://support.google.com/admob/answer/6275345)

Interstitial için gerçek Poing singleton’ında `create → load → show → destroy` çağrılır. Yükleme, hata, gösterim ve kapanış sinyalleri ilgili native nesne kimliğiyle eşlenir. Her üç doğal sonucun üçüncüsünde, giriş açılmadan önce, yalnız önceden hazır bir nesne sunulabilir. Rewarded ayrı singleton ve atomik makbuz yolunu kullanır. [Google interstitial](https://developers.google.com/admob/android/next-gen/interstitial) · [Doğal geçiş örnekleri](https://support.google.com/admob/answer/6201350) · [Ödüllü reklam](https://developers.google.com/admob/android/next-gen/rewarded)

Onaydan sonra gerçek kreatifi barındıran, odak almayan Android uygulama penceresi yalnız kreatifin dikdörtgenini kaplar. Böylece opak GL yüzeyi bannerı örtemez. Yükleme ve pencere geometrisi değişirken native görünümün veya açık bir pencerenin dokunma yakalaması önlenir. Alt tampon, sistem navigasyonu ve Godot düğmeleri bu pencerenin dışındadır. [Android PopupWindow](https://developer.android.com/reference/android/widget/PopupWindow) · [Native yerleştirme](../tools/admob/native/BannerSlot.java)

## UMP ve çalışma sırası

1. UMP onay bilgisi her uygulama açılışında güncellenir. Gerekiyorsa SDK’nın formunu gösterir. Geliştirici modundaki EEA test coğrafyası release kaynaklarına girmez. Temel oyun çevrimdışı çalışır.
2. Her reklam isteği için native `canRequestAds()` kontrol edilir. Gerekli mesaj tamamlandıktan sonra bu değer kişiselleştirme seçimine bağlı olarak da true olabilir. Gizlilik seçenekleri UMP `REQUIRED` döndürdüğünde Ayarlar’dan açılır.
3. Reklamlı demo derlemesinde ilk uygun menü banner talebi veya uygun ödül sonucu, izin verildikten sonra ortak SDK’yı bir kez başlatır. SDK’sız pakette bu çağrılar yapılmaz. Banner ve interstitial gösterimi kristal üretmez.
4. Ödül seçimi sunumdan önce kayıt altına alınır. Gerçek native earned geri çağrısı aynı tur makbuzuna bir kez ödeme yapar. Dismiss ve earned farklı sırada gelse de ödeme tek kalır. Kullanıcı hazır teklifi reddedebilir.
5. Arka plan, eksik ağ, geç cevap, rıza değişikliği ve satın alınıp geri yüklenen reklam kaldırma hakkı için otomatize sağlayıcıyı ve uygun demo cihazını kullanın. Demo reklama tıklamadan görüntüleme ve kapanışı doğrulayın. Sıklık kuralları gerçek ağ istekleri için korunur. [Google UMP](https://developers.google.com/admob/android/next-gen/privacy) · [Ödül ve sıklık kuralları](MONETIZATION_DESIGN.md)

## Çalıştırma ve yayına geçiş

```powershell
.\tools\Export.ps1 -Target MonetizationTest
.\tools\Export.ps1 -Target Verification
& 'C:/Dev/Godot/Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script res://tests/phase_eight_ads.gd
```

İzole Android deneyinde API 36 Google APIs x86_64, 16 KiB sistem sayfası, 1080 × 2400 ve 320 dpi kullanılır. Test AVD’sinin adı `GeriGonder_P8A_Ads16` olmalıdır. Android SDK kökünü `ANDROID_SDK_ROOT` ile seçip izole ADB sunucusunu ve emülatörü başlattıktan sonra aşağıdaki iki deneyi çalıştırın. Betik resmî demo APK’sını bu özel emülatöre kurar, oynanışı gerçek dokunma girdileriyle ilerletir ve anonim özetleri `build/phase-8c/qa/ads-device/` içine yazar. Ağ ve reklam doluluğu süreleri etkiler. Native test, reklamdaki açılış/mağaza düğmesine dokunmaz.

```powershell
python -B tests/android_phase_eight_ads.py --case menu
python -B tests/android_phase_eight_ads.py --case fullscreen
```

Üretim etkinleştirmesi ayrı bir ürün sahibi kararı gerektirir. O tarihte yayıncının gerçek uygulaması ve format başına birimleri, yayınlanan gizlilik mesajları, hedef yaş grubu, mağaza reklam beyanı, App readiness, doğrulanmış geliştirici sitesi ve app-ads.txt, doğru release imzası ile fiziksel cihaz testleri tamamlanır. Kişisel hesap bilgileri ve yayımlanmamış kimlikler oyuncu dosyalarına girmez. [app-ads.txt](https://support.google.com/admob/answer/9363762) · [App readiness](https://support.google.com/admob/answer/10564477) · [Play hedef kitle](https://support.google.com/googleplay/android-developer/answer/9285070)

iOS’ta ayrıca gerçek UMP gizlilik durumu, anchored banner güvenli alanı, tam ekran callback’leri ve ödül atomikliği macOS/iPhone’da doğrulanacaktır. Windows tesliminde native iOS reklam gösterimi yoktur. [iOS hazırlığı](IOS_BUILD_GUIDE.md)
