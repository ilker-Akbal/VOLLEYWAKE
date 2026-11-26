# Android 0.7.0 derleme ve paket doğrulaması

API 24 alt sınır, compile/target SDK 36, versionCode 7, ARM64 ve x86_64. Ana kimlik com.gerigonder.arcade. Google Play, 31 Ağustos 2026’dan beri telefonlar için yeni uygulama ve güncellemelerde en az API 36 ister. Bu kontrol 26 Kasım 2026 tarihlidir. Gönderim tarihinde yeniden bakın. [Play hedef API gereksinimi](https://support.google.com/googleplay/android-developer/answer/11926878)

| Hedef | Derleme ve kimlik | Kullanım |
| --- | --- | --- |
| AdFree | Debug APK, ana kimlik, SDK’sız | Çevrimdışı oyuncu testi, yerel araştırma seçeneği |
| MonetizationTest | Debug APK, ana kimlik, resmî üç Google demo reklamı, UMP, Google Play Billing 9.1.0 | UMP ve mağaza sorguları, ödeme kapalı |
| Verification | Release APK ve AAB, .verification, resmî demo, UMP ve Billing 9.1.0 | Release çalışma yolunu ayrı paket olarak kontrol |
| Production | Release AAB, ana kimlik, varsayılan SDK’sız | Yerel ABI ve mağaza paketleme provası |

## Yeniden üretme

Godot 4.7.2, eşleşen Windows ve Android şablonları, JDK 17, Python 3.10+, SDK platform 36, Build-Tools 36.0.0 ve NDK 28.2.13676358 gerekir. SDK dizini için `-AndroidSdkRoot` kullanılabilir. Proje Gradle 8.14.3, AGP 8.13.2 ve SHA-256 ile doğrulanan Poing v5.1.0 arşivini kullanır. Debug/release sınıf yollarında GMA Next-Gen 1.4.0, UMP 4.0.0 ve Google Play Billing 9.1.0 sürümleri kilitlenir. Varyantların Java, AAR, manifest ve Gradle çıktı dizinleri ayrıdır. [Godot Android export](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_android.html)

```powershell
.\tools\Export.ps1 -Target Both
python -B .\tools\admob\verify_bundles.py
.\tools\PackagePlaytest.ps1
```

Export, EXE’yi çalıştırır. APK denetimi v2/v3 imzası, iki ABI, tüm ELF PT_LOAD segmentleri, `zipalign -c -P 16 4`, sürüm, minimum API ve birleşik izinleri okur. Release kontrolünde debuggable kapalıdır. Test coğrafyası yalnız debug DEX içinde bulunur. Oyuncu dosyaları için test, pilot, araç, doküman, keystore, geliştirme yolu ve demo kimliği filtreleri uygulanır. Yerel oyun verisini değiştirebilen cihaz sahibi için mutlak hile koruması varsayılmaz.

Bundletool 1.18.3 resmî dağıtımı SHA-256 ile sabitlenir. Araç her AAB için validate, dump manifest, build-apks ve get-size total çalıştırır. İçeriği oluşturan APK’larda imza ve hizalama tekrar denetlenir. AAB arşiv imzası jarsigner ile doğrulanır. Rastgele oluşturulan kısa ömürlü test anahtarları yalnız geçici klasörde tutulur ve işlem sonunda silinir. AAB ile onun yerel split seti ayrı test anahtarları kullanabilir. Varsayılan Godot release native kitaplıkları kullanılır. Şablonda uygulama için R8 minify ve kaynak küçültme etkinleştirilmemiştir. Eklentinin reflection ve Godot singleton kayıtları nedeniyle yeni shrink kuralları bu faza alınmadı. [Android bundletool](https://developer.android.com/guide/app-bundle/bundletool) · [16 KiB doğrulama](https://developer.android.com/guide/practices/page-sizes)

```powershell
$jar = 'build/phase-6/vendor/bundletool-all-1.18.3.jar'
java -jar $jar install-apks --apks=build/phase-8a/qa/bundles/verification.apks --device-id=emulator-5580
```

Komutta kendinize ait boş test emülatörünü seçin. Tek APK’nın dosya boyutu, AAB arşivi ve Play’in sıkıştırılmış cihaz indirmesi farklı ölçümlerdir. Türkçe, 320 dpi, API 36 için hesaplanan iki ABI değeri güncel çıktıdaki `build/phase-8a/qa/bundles/verification.json` ve `production.json` içindedir. [Faz 8A teslim raporu](PHASE_08A_REPORT.md)

Normal monetizasyon APK’sında ve doğrulama AAB’sinde ödeme penceresi kapalıdır. Lisans test sürümü, ana uygulamanın ürünleri için ayrı derleme gerektirir. Araştırma paketini açarken ve oyuncu kiti üretirken SDK içermeyen araştırma APK’sı kullanılır. [Billing kurulumu](BILLING_SETUP.md)

## Yayıncının güvenli imzalama yolu

1. Play Console’daki yayıncı hesabı ve Play App Signing sahipliğini doğrulayın. Kalıcı **upload key** yayıncı tarafından güvenli ortamda oluşturulur. Örnek etkileşimli komut `keytool -genkeypair -v -keystore <korumalı-yol>/upload.p12 -storetype PKCS12 -alias upload -keyalg RSA -keysize 4096 -validity 10000`. Parolayı istemde girin. Anahtarı, kurtarma bilgilerini ve şifreli yedeği depo dışında saklayın. [Android imzalama](https://developer.android.com/studio/publish/app-signing)
2. Godot export için imzalama sürecine gizli değişkenler olarak GODOT_ANDROID_KEYSTORE_RELEASE_PATH, GODOT_ANDROID_KEYSTORE_RELEASE_USER ve GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD aktarın. Yerel prova varsayılanı kendi geçici anahtarını kullanır. Reklamsız mağaza adayı için önce test edilen production presetini gerçek upload key ile ayrı korumalı çıkış konumuna `--export-release` edin. Jarsigner sertifika parmak izini yayıncı kaydıyla eşleyin.
3. Gelecekte reklamlı production istenirse yayıncı kendisine ait Android App ID ve rewarded unit değerlerini özel derleme ortamında verir. Depo dışındaki JSON kopyasını GERIGONDER_AD_CONFIG ortam değişkeniyle seçebilir. Aynı yayıncıya ait iki geçerli kimlik, production.release_enabled ve ayrıca `Export.ps1 -Target Production -EnableLive` gerekir. Eksik, demo veya yayıncısı uyuşmayan kimlikler reddedilir. Bu fazda canlı derleme kapısı açılmadı. Canlı AAB için manifest, UMP, veri beyanı ve sertifikayı yeniden denetleyin.
4. App readiness, hedef kitle, güncel mağaza kuralları, gizlilik metinleri ve yayıncı mesajları tamamlandığında onaylı iç test kanalından ilerleyin. Yerel prova anahtarı ve doğrulama paketi gerçek yayın sertifikası yerine geçmez. [AdMob kurulumu](ADMOB_SETUP.md)
