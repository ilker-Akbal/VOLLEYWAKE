# iOS StoreKit 2 köprüsü

Windows teslimi Swift işlem akışını, Godot singleton’ını, iOS plugin tanımını ve macOS derleme aracını içerir. İmzalı iOS arşivi, Xcode derlemesi, Sandbox satın alımı ve fiziksel cihaz sonucu bekliyor. iOS reklam sağlayıcısı bu sürümde bağlı değildir.

## macOS üzerinde derleme

1. Xcode, iOS ve Apple Silicon Simulator SDK’ları, Godot 4.7.2 export şablonları ve tam eşleşen motor kaynağını (`ed1daf0bf`) hazırlayın. Köprü, ortamı doğrulayan StoreKit API’leri nedeniyle iOS 16 veya üzerini hedefler. Son App Store gönderimi için güncel Xcode/SDK gereksinimlerini kontrol edin. [Apple gönderim gereksinimleri](https://developer.apple.com/news/upcoming-requirements/) · [Godot iOS derlemesi](https://docs.godotengine.org/en/stable/engine_details/development/compiling/compiling_for_ios.html)
2. Eşleşen Godot kaynak ağacında cihaz ve simülatör için `platform=ios arch=arm64 target=template_release` ile motoru derleyin. Simülatör için `simulator=yes` kullanın. SCons’un `compiledb=yes` ile ürettiği her mimarinin `compile_commands.json` dosyasını ayrı konuma saklayın. Özgün kaynak ve oluşturulmuş motor başlıkları bu konumlardan erişilebilir olmalıdır. Debug dışa aktarımı için aynı işlemi `template_debug` ile yapın.
3. Proje kökünde aşağıdaki komutu kendi veritabanı yollarınızla çalıştırın. Araç Godot’un gerçek C++ derleme ayarlarını kullanır, Swift ve C++ nesnelerini birleştirir ve cihaz/simülatör dilimli statik XCFramework üretir. `--target debug` için debug veritabanlarını kullanın.

```sh
python3 tools/billing/ios/build_plugin.py --target release \
  --device-commands /path/to/device/compile_commands.json \
  --simulator-commands /path/to/simulator/compile_commands.json
```

4. Godot iOS export presetinde oluşan `ios/plugins/VolleyStoreKit/VolleyStoreKit.gdip` eklentisini etkinleştirin. Swift runtime, StoreKit, Foundation ve CryptoKit bağlantılarını, iOS 16 deployment target’ını ve In-App Purchase capability’yi Xcode arşivinde kontrol edin. Araştırma presetinde eklentiyi kapalı tutun ve `research` özelliğini kullanın. Ürün kimlikleri uygulamanın kendi App Store Connect kaydında tanımlanır. [Godot iOS eklentileri](https://docs.godotengine.org/en/stable/tutorials/platform/ios/ios_plugin.html)
5. Kaynaktaki `VolleyStoreEnvironment` varsayılanı `closed`. Yalnız ayrı Sandbox adayında plist değerini `sandbox` yapın. Kaynakta satın almadan önce doğrulanmış AppTransaction’ın uygulaması ve ortamı, teslimden önce de doğrulanmış Transaction’ın ortamı kontrol edilir. Publisher imzalı production yapılandırması ayrı onayla hazırlanır. Yerel Xcode StoreKit yapılandırma dosyasıyla üretilmiş işlemler bu iki ortama kabul edilmez. [AppTransaction](https://developer.apple.com/documentation/storekit/apptransaction) · [StoreKit Transaction](https://developer.apple.com/documentation/storekit/transaction)

## Sandbox kabulü

Gerçek App Store Connect ürünlerinde `Product.products` ile yerel fiyatı, `Product.purchase` ile sistem penceresini kontrol edin. Bekleyen, iptal, doğrulanamayan ve doğrulanmış alımları ayırın. Uygulamayı teslimden önce ve hemen sonra sonlandırın. `Transaction.updates` ve `Transaction.unfinished` tekrar geldiğinde cihaz defteri tek teslim üretmeli ve kalıcı kayıttan sonra `Transaction.finish` çalışmalıdır. `Transaction.currentEntitlements` ve imzalı geri alma geçmişi üzerinden kozmetikleri, reklam kaldırmayı ve iade sonrası seçili görünümü kontrol edin. `AppStore.sync` yalnız oyuncu Geri Yükle’ye dokununca çağrılır. [Apple geri yükleme](https://developer.apple.com/documentation/storekit/appstore/sync()) · [StoreKit testleri](https://developer.apple.com/documentation/storekit/testing-in-app-purchases-with-sandbox)

Yeni kurulumda altı tüketilebilir paketin kalan bakiyesi ve platformlar arası aktarım garanti edilmez. Keychain’e ham makbuz, hesap parolası veya yeni bir cüzdan taşıma sırrı yazılmaz. TestFlight, fiziksel iPhone görüntüleri, performans, imza ve App Privacy beyanı yayıncının kendi cihaz ve hesabında doğrulanmalıdır.
