# Android 0.8.0 derleme ve paket doğrulaması

Ana kimlik `com.gerigonder.arcade`, versionCode 8, minSdk 24, compile/target 36, arm64-v8a ve x86_64. Windows ve araştırma paketi aynı oyun içeriğini açar. Godot 4.7.2, eşleşen export şablonları, JDK 17, Python, SDK 36, Build Tools 36.0.0 ve NDK 28.2.13676358 kullanılır. Gradle 8.14.3, AGP 8.13.2 ve native bağımlılıklar hazırlandıkları varyant için kilitlidir.

| Hedef | Dosya | İçerik |
| --- | --- | --- |
| Windows / AdFree | EXE / araştırma APK | Çevrimdışı oyun ve Market. Platform ödeme ve reklam SDK’ları dışarıda. |
| MonetizationTest | Ana kimlikli debug APK | Billing 9.1.0, UMP ve resmî demo banner, geçiş ve ödüllü reklam. Varsayılan ödeme kapalı. |
| Verification | Ayrı `.verification` kimlikli release APK ve AAB | Aynı SDK’lar, demo reklamları ve kapalı ödeme ile release çalışma testi. |
| Production | Ana kimlikli yerel AAB | Billing 9.1.0 ve native köprü dahil. Teslimde ödeme kapalı, yayıncı reklam kimliği, GMA ve UMP bulunmuyor. |

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\Test.ps1
powershell -ExecutionPolicy Bypass -File .\tools\Export.ps1 -Target Both
python -B tools/admob/verify_bundles.py
python -B tools/billing/build_probe.py
python -B tests/android_phase_eight.py --probe build/phase-8c/qa/billing-probe.apk --bundle-splits
python -B tests/android_phase_eight.py --probe build/phase-8c/qa/billing-probe.apk --play-store
```

Çıktılar `build/phase-8c/{windows,android,qa}` altındadır. `-AndroidSdkRoot` ve `-GradleHome` yerel araç zincirini seçer. Test instrument’ı yalnız ayrılmış debug emülatörü içindir. Android QA için Pillow, Python testleri için cryptography ve pazarlama testleri için fontTools gerekir.

EXE gerçek giriş sahnesini açar. APK incelemesi v2/v3 imzalarını, `zipalign -c -P 16 4`, iki ABI’nin ELF PT_LOAD segmentlerini, katalog, SDK’lar, birleşik izinler ve varyant kapılarını kontrol eder. AAB’lerde JDK imza denetimleri ve bundletool validate, dump manifest, build-apks, get-size ve split APK hizalama/imza denetimleri çalışır. Yerel release AAB kısa ömürlü doğrulama anahtarıyla imzalanır. [Android 16 KiB desteği](https://developer.android.com/guide/practices/page-sizes) · [Bundletool](https://developer.android.com/guide/app-bundle/bundletool)

## Yayıncı yapılandırması

Lisans testi için ayrı seçenek ve test hesabı gerekir. Varsa gerçek üretim derlemesi için yayıncı `-Target Production -EnableProductionCheckout` seçeneğini, üretim onayını, uygulamanın Play açık anahtarını ve kendi upload imzasını sağlar. İmzalama sürecinin ortam değişkenleri `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER` ve `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`. Üretim ödeme ve reklam seçimleri bağımsızdır. Her ikisi de teslimde kapalıdır. [Lisans ve ürün ayarları](PLAY_CONSOLE_SETUP.md) · [Play App Signing](https://developer.android.com/studio/publish/app-signing)

Canlı reklam için ayrı bir yayıncı yapılandırması `GERIGONDER_AD_CONFIG` ile seçilir. `production.release_enabled`, aynı yayıncıya ait `android_app_id`, `android_banner_unit`, `android_interstitial_unit` ve `android_rewarded_unit` ile ayrıca `-Target Production -EnableLive` gerekir. Sadece demo testlerini koruyan kaynak yapılandırması sürüm kontrolündedir. Üretim anahtarı, gerçek reklam kimliği ve yayıncı imzalı çıktı bu teslime dahil değildir.
