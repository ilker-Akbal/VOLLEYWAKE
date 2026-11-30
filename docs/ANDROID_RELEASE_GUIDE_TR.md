# Android yayın paketi · 1.0.0 (13)

Uygulama kimliği `com.gerigonder.arcade`, en düşük Android API 24, hedef API 36. AAB iki mimari içerir, arm64-v8a ve x86_64. Fizik 60 Hz, çizici GL Compatibility. Google Play’in hedef API ve 16 KiB sayfa gereksinimlerini gönderim günü yeniden kontrol edin. [Hedef API](https://developer.android.com/google/play/requirements/target-sdk) · [16 KiB sayfa boyutu](https://developer.android.com/guide/practices/page-sizes)

## Derleme ortamı

Windows PowerShell 5.1, Git, JDK 17 (`java`, `keytool`, `jarsigner` PATH üzerinde), Python 3.10+ ve `cryptography`, Godot 4.7.2 Stable ile bu sürümün Windows/Android export şablonları gerekir. SDK Manager ile platform-tools, platforms;android-36, build-tools;36.0.0 ve ndk;28.2.13676358 paketlerini kurun, lisansları kabul edin. Godot sürümü `4.7.2.stable.official.ed1daf0bf` olmalıdır. İlk derleme bağımlılıkları indirir.

PowerShell’de `VOLLEYWAKE_GODOT` değişkenine gerçek Godot konsol EXE yolunu ve `ANDROID_SDK_ROOT` değişkenine SDK dizinini verin. Android üretim aracı mevcut Git HEAD’i ayrı bir dizine çıkarır. Yayın için üzerinde çalışılacak kesin commit’i önce checkout edin. Önceki sürümlerin paketleri kendi klasörlerindedir.

## Upload anahtarı

Mevcut uygulama için Play Console → App integrity alanında **upload certificate** SHA-256 değerini bulun. Yayıncının elindeki anahtar ve alias için aşağıdaki sorguyu çalıştırıp sertifikayı karşılaştırın. Google Play App Signing’in dağıtım anahtarını Google yönetir. Upload anahtarı kayıpsa Play’in sıfırlama prosedürünü kullanın. [Google imzalama ve anahtar kurtarma](https://developer.android.com/studio/publish/app-signing)

```powershell
$keyDir = Read-Host 'Depo dışında yedeklenen anahtar klasörü'
$upload = Join-Path $keyDir 'volleywake-upload.p12'
keytool -list -v -keystore $upload -alias volleywake-upload
```

Yalnız ilk kayıt için yeni bir upload anahtarı gerekiyorsa aşağıdaki komut mevcut dosyanın üzerine yazılmasını engeller. Klasörü önceden oluşturun. Parolayı keytool istemine girin. PKCS12 depo ve alias parolası bu araçta aynıdır. İki şifreli yedeği ayrı ortamlarda saklayın. Parola yöneticisinden ilk yedeği geri okuyup sertifika özetini doğrulayın.

```powershell
if (Test-Path -LiteralPath $upload) { throw 'Bu konumda zaten anahtar var.' }
keytool -genkeypair -storetype PKCS12 -keystore $upload -alias volleywake-upload -keyalg RSA -keysize 3072 -validity 10000
if ($LASTEXITCODE) { throw 'Anahtar üretimi başarısız.' }
keytool -list -v -keystore $upload -alias volleywake-upload
```

## Tek komutla derleme

`tools/release/android.publisher.example.json` dosyasını deponun dışına kopyalayın. Sürüm alanları 1.0.0 ve 13’tür. `keystore` mutlak ya da JSON dosyasına göre bağıl yoldur. Gerçek `alias`, HTTPS gizlilik sayfası ve destek e-postasını girin. `enable_ads` ve `enable_billing` için ayrı ayrı true veya false seçin. Ödeme açıkken bu uygulamanın Play lisans RSA açık anahtarı gerekir. Reklam açıkken aynı AdMob yayıncısına ait Android App ID ile üç farklı yerleşimin birimlerini girin. Şablonda parola alanı yoktur.

```powershell
$configFile = Read-Host 'Doldurulmuş yayıncı JSON dosyasının yolu'
powershell -ExecutionPolicy Bypass -File .\tools\Build-Release.ps1 -Config $configFile -AndroidSdkRoot $env:ANDROID_SDK_ROOT
```

Araç parolayı gizli istemle alır. Seçilen ticari özellikleri geçici checkout’a uygular. Bundletool, birleştirilmiş manifest, Android izinleri, SDK sürümü, imza, ABI, tüm ELF LOAD bölümleri, oluşturulan split APK imzaları ve 16 KiB ZIP hizalamasını denetler. AAB sertifikasını verilen alias ile eşleştirir. Doğrulanan çıktı `build/release/1.0.0/android/VOLLEYWAKE.aab`; SHA-256 ve kaynak commit konsola yazılır. Yayıncının e-postası ve yayınlanmış gizlilik sayfasını gerçek bir telefondan açın. Sürüm kodunu, Play’deki en yüksek kullanılmış sürümle karşılaştırın.

Yalnız yerel aday üretmek için ayrı komut vardır. Kısa ömürlü imza kullanır, ödeme ve canlı reklam kapalıdır.

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\Build-Release.ps1 -LocalVerification -AndroidSdkRoot $env:ANDROID_SDK_ROOT
```

Yerel çıktı `android/VOLLEYWAKE-production-local.aab`. Altı test/masaüstü çıktısının tamamı için `tools/Export.ps1` çalıştırılır. Teslimdeki split arşivleri kurulum testine özgü yeniden imzalı APK’lardır. Üretim AAB’sini Play Console’da kullanacak kişi yayıncıdır. [Paket ve test kanıtları](PHASE_11_RELEASE_REPORT.md)
