# GeriGonder · AdMob kurulumu

0.6.0 oyuncu testi Windows ve Android’de reklamsızdır. Android geliştirici APK’sı yalnız Google’ın demo yayıncısını kabul eder. Production kapısı kapalıdır. Bu faz için hesap açma, ödeme bilgisi, mağaza yüklemesi veya canlı kimlik gerekmez.

## 0.6.0 sağlayıcı seçimi

Ad-test ile release-verification ayrı Gradle dizinlerinden çıkar. İkisinde de Google demo kimlikleri vardır. Doğrulama paketi release AAR kullanır ve geliştirici arayüzünü kapatır. Varsayılan production AAB çevrimdışı, release ve SDK’sızdır. Gelecekte yayıncı yapılandırması, aynı yayıncıya ait geçerli Android uygulama ve ödüllü birim kimliği ile ayrı komut satırı onayı gerektirir. Etkin kimliği derleme manifesti sağlar. [Release ve imzalama](ANDROID_RELEASE_GUIDE.md)

UMP her uygulama başlangıcında bilgiyi günceller. Gerçek SDK’nın `canRequestAds()` sonucu ve uygun doğal tur makbuzu birlikte ilk GMA başlatmasını tetikler. Bir sonuç açıkken en fazla iki yükleme denenir. Yeni oyuna geçiş hazır nesneyi bırakır. Kazanç sinyali makbuzla eşleştirilir ve işlem tek seferde yazılır. Dismiss ve earned birlikte gelince native nesne bırakılır. Ters sırada kapanış için 30 saniyelik pencere ve sınırlı makbuz eşlemesi vardır. Window, odak veya ağ dönüşü ödül vermez.

EEA testi sadece debug Java kaynağındaki `geri_ump_eea` ve tek seferlik `geri_ump_reset` intent seçeneklerini kullanır. Emülatör UMP tarafından test cihazı olarak tanınır. Oyuncu Ayarlar içindeki gizlilik seçeneklerine UMP gerekli gördüğünde erişir. Canlı yayıncı kendi Privacy & messaging mesajını yayımlar. [Google UMP](https://developers.google.com/admob/android/privacy) · [Cihaz kanıtı](PHASE_06_REPORT.md)

## Bu sürümü yeniden derleme

PowerShell 5.1 ile depo kökünde çalıştırın. Godot 4.7.2 Stable, aynı sürümün Windows ve Android export şablonları, JDK 17 ve Python 3 gerekir. Bu proje için Build-Tools 36.0.0, platform android-36, platform-tools ve kurulu NDK 28.2.13676358 kullanılır. `tools/admob/sdk.ps1` yalnız gereken klasörleri proje SDK’sına bağlar. Godot editöründeki mevcut debug keystore aynı imzayla sürüm yükseltmek için kullanılır.

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\Export.ps1 -Target AdFree
powershell -ExecutionPolicy Bypass -File .\tools\Export.ps1 -Target AdTest
python -B .\tools\admob\config_gate.py --variant production
```

Temiz bir makinede Android komut satırı araçlarının `sdkmanager.bat` aracına `--sdk_root=C:\Dev\geri-gonder\build\phase-6\android-sdk` vererek `platform-tools`, `platforms;android-36`, `build-tools;36.0.0` ve `ndk;28.2.13676358` paketlerini bu klasöre kurabilirsiniz. Lisansları aynı SDK için inceleyip kabul edin. `Export.ps1 -Target AdTest -AndroidSdkRoot <proje-SDK-yolu>` doğrudan o kurulumu seçer. Test ve gelir araçları Python 3.10+ ile çalıştırıldı.

İlk Gradle derlemesi GitHub, Gradle ve Maven depolarına erişir. Sonraki derlemeler proje önbelleğini kullanır. `prepare.py` resmi Android şablonunu ve eklenti arşivini SHA-256 ile doğrular, seçilen varyant için Poing ads/core debug veya release modüllerini ekler ve sürüm kilidini uygular. Paket içerikleri gerçek APK üzerinde okunur. [Poing v5.1.0](https://github.com/poingstudios/godot-admob-plugin/releases/tag/v5.1.0) · [Bağımlılık kilidi](../tools/admob/gradle.lockfile) · [Derleme tarifi](../tools/admob/prepare.py)

| Platform | Örnek uygulama kimliği | Rewarded demo birimi |
|---|---|---|
| Android | `ca-app-pub-3940256099942544~3347511713` | `ca-app-pub-3940256099942544/5224354917` |
| iOS hazırlığı | `ca-app-pub-3940256099942544~1458002511` | `ca-app-pub-3940256099942544/1712485313` |

Uygulama kimliği SDK yapılandırmasına, birim kimliği rewarded yükleme çağrısına gider. Test derlemesindeki tüm alanlar dört resmi değerle birebir eşleşmelidir. [Android örnek App ID](https://developers.google.com/admob/android/quick-start) · [Android rewarded](https://developers.google.com/admob/android/next-gen/rewarded) · [iOS örnek App ID](https://developers.google.com/admob/ios/quick-start) · [iOS rewarded](https://developers.google.com/admob/ios/rewarded)

## Yayıncının canlı sürüm için yapacağı işlemler

1. Yayıncı kendi Google hesabıyla AdMob’a kaydolur. Ülke, hesap türü ve ödeme profilini kendi bilgileriyle tamamlar. İstenirse kimlik doğrulaması, adres/PIN ve ödeme yöntemi adımlarını doğrudan Google’da tamamlar. Bu bilgileri depoya koymayın. [Hesap açma](https://support.google.com/admob/answer/7356219) · [Ödeme doğrulaması](https://support.google.com/admob/answer/6149211)
2. **Apps → Add app** üzerinden Android ve iOS için ayrı uygulama kayıtları açın. Android paket adı `com.gerigonder.arcade`. iOS kaydında Apple projesinde kesinleşen bundle ID’yi kullanın. Uygulama henüz mağazada değilse yayımlanmamış olarak ekleyip sonradan doğru mağaza kaydına bağlayın. [AdMob uygulama kurulumu](https://support.google.com/admob/answer/9989980)
3. Her uygulamada yalnız **Rewarded** biçiminde ayrı bir birim açın. Oyun tek ve devredilemeyen enerji kristali bakiyesini kullanır. Teklifte vaat edilen kesin tutarı gösterir. Sunucudan gelen SDK ödül etiketi oyun ekonomisindeki miktarı değiştirmez. [Rewarded birimi oluşturma](https://support.google.com/admob/answer/7311747) · [Ödüllü reklam politikaları](https://support.google.com/admob/answer/7313578)
4. **Privacy & messaging** içinde hedef bölgelerin ve ürünlerin gerektirdiği mesajları, desteklenen dilleri ve gizlilik politikası URL’sini yapılandırıp yayımlayın. Yerel tercihi değiştirme girişini, reddi ve ağ hatasını denetleyin. Hedef yaş grupları, çocuklara yönelik kullanım, yaş altı işaretleri ve azami reklam derecesi yayıncı kararıdır. Karma kitle için gerekiyorsa tarafsız yaş ekranını ve çocuklara reklam gösterirken izin verilen SDK sürümlerini değerlendirin. [Google UMP](https://developers.google.com/admob/android/next-gen/privacy) · [Play hedef kitle](https://support.google.com/googleplay/android-developer/answer/9285070) · [Reklam hedefleme](https://developers.google.com/admob/android/next-gen/targeting)
5. Mağaza sayfasına yayıncının geliştirici web sitesini ekleyin. Alan adının kökündeki `/app-ads.txt` dosyasına AdMob hesabında gösterilen yetkili satırı aynen koyun. HTTPS üzerinden okunmasını ve tarayıcının erişimini kontrol edin. AdMob’da sahiplik doğrulamasını, mağaza bağlantısını ve **app readiness** durumunu izleyin. [app-ads.txt kurulumu](https://support.google.com/admob/answer/9363762) · [Uygulama doğrulama](https://support.google.com/admob/answer/14538460) · [App readiness](https://support.google.com/admob/answer/10564477)
6. QA’da resmi demo birimlerini kullanın. Yayıncıya ait birimleri sınamak için gelecekte, cihazı AdMob test cihazı olarak kaydedip ekrandaki test işaretini doğrulayın. Test cihazı kimliğini ürün günlüğüne veya Git’e kaydetmeyin. Kendi canlı reklamınızla etkileşim, otomatik canlı trafik, ödül karşılığı reklam tıklaması ve oyuncuyu yanlışlıkla tıklatacak yerleşimler geçersiz trafik riski taşır. [Android test cihazları](https://developers.google.com/admob/android/test-ads) · [iOS test cihazları](https://developers.google.com/admob/ios/test-ads) · [Geçersiz trafik](https://support.google.com/admob/answer/3342054)
7. Yayıncı yapılandırması ve açık canlı derleme onayı birlikte gerekir. Varsayılan production çıktısı SDK’sız release AAB olur. [Yapılandırma](../tools/admob/config.json) · [Derleme kapısı](../tools/admob/config_gate.py)
8. Canlı etkinleştirme ayrı bir sürüm değişikliğidir. Yayıncı onayı, gerçek platform/birim eşleşmesi, değerlendirilmiş hedef kitle, mağaza beyanları, yayınlanmış UMP mesajları, hazır uygulama, cihaz QA’sı ve kontrollü release imzası tamamlandığında ayrı release preset ve native release sağlayıcısını bağlayın. CI’da ad-test demo sınırını koruyun, canlı kimliklerin demo dışı ve doğru platforma ait olduğunu denetleyin. Hatalı yapılandırmada reklamsız çalışmayı ve kapatabilmeyi yeniden test edin. Yerel debug anahtarıyla mağaza paketi imzalamayın.

## iOS teknik devir

Poing’in 4.7.2 arşivi cihaz ve simülatör statik kitaplıklarını içerir. Ads tanımının Swift Package Manager sürümleri GoogleMobileAds **13.9.0** ve GoogleUserMessagingPlatform **3.1.0**. macOS’ta Godot export, Apple takım kimliği ve imzalama ayarları gerekir. Ortak servis kimlik, consent, yükleme, gösterme, earned ve dismiss sözleşmesini sağlar. iOS’ta gerçek UMP `canRequestAds` kontrolü ve Ayarlar’daki gerekli seçenekler native köprüye bağlanmalıdır. Windows tesliminde iOS sağlayıcısı pasiftir. [Poing dağıtımı](https://github.com/poingstudios/godot-admob-plugin/releases/tag/v5.1.0) · [Google iOS UMP](https://developers.google.com/admob/ios/privacy) · [iOS rewarded](https://developers.google.com/admob/ios/rewarded)

Google quick-start tabanı Xcode 16+ ve iOS 13+. Xcode 27 kullanıldığında deployment target için iOS 15+ gerekir. App Store yükleme araç zincirinin kendi güncel sürüm şartı vardır. Proje ve paket hedeflerini birlikte doğrulayın. `Info.plist` içine platforma ait `GADApplicationIdentifier` ve Google’ın güncel `SKAdNetworkItems` listesini koyun. Listeyi release gününde kaynaktan yenileyin. [iOS başlangıç ve SKAdNetwork](https://developers.google.com/admob/ios/quick-start) · [Apple yükleme gereksinimleri](https://developer.apple.com/news/upcoming-requirements/)

Apple tanımına göre şirketler arası izleme veya IDFA erişimi varsa ATT uygulanır. Önce amacını doğru açıklayan `NSUserTrackingUsageDescription` belirleyin. Ret halinde temel oyun çalışır. UMP tercihlerini ve ATT durumunu ayrı yönetin. Xcode arşivinin privacy raporunda `PrivacyInfo.xcprivacy`, gerekli neden API’leri, SDK imzaları ve izleme alanlarını denetleyin. App Store Connect’te uygulamanın ve tüm entegre SDK’ların veri pratiklerini beyan edin. [Apple izleme kuralları](https://developer.apple.com/app-store/user-privacy-and-data-use/) · [SDK gereksinimleri](https://developer.apple.com/support/third-party-SDK-requirements/) · [Google iOS veri beyanı](https://developers.google.com/admob/ios/privacy/data-disclosure)
