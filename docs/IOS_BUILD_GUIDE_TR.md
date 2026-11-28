# macOS ve Xcode ile iOS derlemesi

Özel depodaki `phase-11-release` dalını kesin teslim commit’inde açın. Kaynak, ikon, açılış görseli, yerelleştirmeler ve derleme tarifleri Git’tedir. Çıktı marketing version 1.0.0, ilk build 13’tür. App Store Connect’te daha önce kullanılan 1.0.0 build numarası varsa daha büyük bir tamsayı seçin. Apple’ın 28 Nisan 2026’dan itibaren geçerli yükleme eşiği Xcode 26 ve iOS 26 SDK’dır. En düşük **oyuncu cihazı iOS 16.0**. StoreKit 2’nin doğrulanmış işlem ortamını bildiren API’si bu hedefi belirler. [Apple gönderim gereksinimleri](https://developer.apple.com/news/upcoming-requirements/) · [StoreKit Transaction](https://developer.apple.com/documentation/storekit/transaction)

## İlk hazırlık

Apple Silicon Mac, Xcode 26+, iOS 26+ SDK ve Simulator runtime, Git, Python 3.10+, SCons 4, Ruby 3.2+ ve Bundler 4.0.20 gerekir. Kilit dosyası taşınabilir Ruby ve Apple Silicon macOS platformlarını kapsar. Gerekirse seçtiğiniz Ruby ortamında `gem install bundler -v 4.0.20` çalıştırın. Godot 4.7.2 Stable ile tam eşleşen standart iOS export şablonlarını Godot’tan kurun. Godot çalıştırılabilir dosyası PATH’te `godot` adıyla bulunabilir veya `GODOT_BIN` ile seçilebilir. Xcode’un ilk çalıştırma ve lisans adımlarını tamamlayın. Köprü başlıkları her iki hedefte hazırlanır. İlk ARM64 Simulator derlemesinde Godot 4.7.2’nin resmi şablonundaki eksik mimari kaynaktan tamamlanır ve sonraki derlemeler için önbelleğe alınır. Mac erişimi olmayan ekipler aynı araçları standart GitHub runner üzerinde çalıştırabilir. [GitHub Actions ve TestFlight](GITHUB_ACTIONS_IOS_TR.md)

```bash
git clone --branch phase-11-release https://github.com/ilker-Akbal/VOLLEYWAKE.git
cd VOLLEYWAKE
mkdir -p ~/.config/volleywake
cp -n tools/ios/publisher.example.json ~/.config/volleywake/ios.json
xcodebuild -version
xcrun --sdk iphoneos --show-sdk-version
bash tools/build-ios.sh --help
```

Dosyaya App Store Connect ile eşleşen gerçek `bundle_id`, cihaz için gerçek `team_id`, seçilen `build_number` ve iki ticari tercihi girin. Simulator ve unsigned-device modlarında Team ID boş kalabilir. Dağıtımda kamuya açık HTTPS gizlilik adresi ve destek e-postası zorunludur. Canlı reklam seçilirse **iOS** için yayıncıya ait App ID ve üç birim gerekir. Takip kararı ve alan adları için reklam rehberini kullanın. [Reklam yapılandırması](ADMOB_SETUP_TR.md)

## Hedefler

```bash
bash tools/build-ios.sh
bash tools/build-ios.sh --mode unsigned-device --config ~/.config/volleywake/ios.json
bash tools/build-ios.sh --mode sandbox --config ~/.config/volleywake/ios.json
bash tools/build-ios.sh --mode distribution --config ~/.config/volleywake/ios.json
```

Varsayılan mod `simulator`. Her modun çıktısı `build/release/1.0.0/ios/<mod>/VOLLEYWAKE.xcodeproj`. Tekrar üretirken boş bir dizini `--output` ile verin. Script Godot’un kilitli `ed1daf0bf001b61586d9930840f2f1394092c079` kaynağını alır, SCons’tan cihaz ve Simulator derleme bayraklarını çıkarır. Swift StoreKit ve C++ Godot köprüsünü arm64 XCFramework olarak hazırlar. İmzalanacak projeyi Git HEAD’inden üretir, yerel `xcodeproj` 1.27.0 ile düzenler. Reklam seçilmişse SwiftPM sabit Google paketlerini çözer. Son adım Xcode ile gerçekten derleyip bağlar. Simulator’da Debug, Sandbox cihaz hedefinde Debug, dağıtımda Release derlenir. Bu otomatik derlemelerde kod imzalama kapalıdır.

Simulator şemasında ödemeler açıksa yalnız yerel StoreKit yapılandırması vardır. Sandbox cihaz şemasında Apple Sandbox kullanılır. Dağıtım projesi Xcode yerel işlemlerini kabul etmez; Apple imzalı Sandbox (TestFlight/App Review) ve production işlemlerini kendi yerel kayıtlarına yönlendirir. Geliştirme projeleri Archive eylemini durdurur.

Godot’un yerleşik AVAudioSession ve CoreAudio yolu oyun sesini ve sistem kesintilerini yönetir. Ek bir mikrofon kaydı veya arka plan ses modu açılmıyor. Cihaz kabulünde sessiz anahtar, kulaklık, telefon/mağaza kesintisi ve reklam kapanışından sonra efektlerin geri gelmesini deneyin. [Motorun iOS ses ve yaşam döngüsü kaynağı](https://github.com/godotengine/godot/blob/ed1daf0bf001b61586d9930840f2f1394092c079/drivers/apple_embedded/app_delegate_service.mm)

## İmzalama ve arşiv

1. Distribution projesini açın. Signing & Capabilities altında takım, Bundle ID, provisioning ve In-App Purchase yeteneğini App Store Connect kaydıyla karşılaştırın. Paid Applications sözleşmesi ile sekiz ürünün durumlarını kontrol edin.
2. İmzalı cihaz üzerinde portrait, çentik ve home indicator, duraklama/dönüş, ses kesintisi, reklam ve ödeme ekranlarından dönüşü test edin. Aktif oynanış sırasında arka plana geçince ateş kesilmelidir.
3. Xcode’da Generic iOS Device → Product → Archive. Organizer’dan arşivi bulun. Terminalde gerçek arşiv ve gerekiyorsa SwiftPM artifacts yolunu girin.

```bash
read -r -p 'xcarchive yolu: ' archive
read -r -p 'SourcePackages/artifacts yolu: ' artifacts
python3 tools/ios/audit_archive.py "$archive" --config ~/.config/volleywake/ios.json --packages "$artifacts"
```

4. Organizer’da **Generate Privacy Report** ile tüm uygulama ve SDK manifestlerini değerlendirin. **Validate App** ile imza, provisioning, simgeler, yetkiler ve paket doğrulamasını tamamlayın. TestFlight ve Sandbox senaryolarından sonra gönderim kararını yayıncı verir. Windows kanıtı kaynak ve proje sözleşmelerini kapsar. İmzalı iOS arşivi ve fiziksel cihaz sonucu Mac’te üretilecektir. [Apple SDK gereksinimleri](https://developer.apple.com/support/third-party-SDK-requirements/) · [StoreKit kabul senaryoları](STOREKIT_TEST_TR.md)
