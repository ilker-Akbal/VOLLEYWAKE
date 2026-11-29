# VOLLEYWAKE 1.0.0 · GitHub Actions ile iOS ve TestFlight

Build 14 ve sonrasında TestFlight iş akışında `check_only=true` yalnız kayıtlı uygulamanın mevcut derlemelerini ve bekleyen yüklemelerini Apple API üzerinden okur. Kontrol standart Ubuntu runner’da yapılır. İmzalı iş için `IOS_FIREBASE_CONFIG_B64` ve Sign in with Apple yetkisini içeren güncel dağıtım profili de gerekir. [Hesap kurulumu](ACCOUNTS_RELEASE_TR.md)


Özel depoda iki manuel iş bulunur. **iOS Build Verification** Simulator uygulamasını ve imzasız Release cihaz arşivini Apple kimliği olmadan üretir. **iOS TestFlight** gerçek yayıncı bilgileriyle imzalı IPA’yı App Store Connect’e yükler. PR #5 açıkken Actions ekranında **Use workflow from → phase-11-release** seçilir. Ana dala yalnızca manuel işleri kaydeden iki dosya eklendi. Bu kayıtlarda hiçbir runner başlatılmaz. [Doğrulama](https://github.com/ilker-Akbal/VOLLEYWAKE/actions/workflows/ios-verify.yml) · [TestFlight](https://github.com/ilker-Akbal/VOLLEYWAKE/actions/workflows/ios-testflight.yml)

## İmzasız doğrulama

Tek standart `macos-26` ARM64 işinde Apple’ın cihaz ve Simulator SDK’ları kullanılır. Araç, resmi Godot 4.7.2 editörünün ve şablon arşivinin SHA-256 değerlerini denetler. Sabit motor commit’inden SCons ile köprünün gerçek derleme bayrakları ve üretilen başlıkları alınır. Cihaz motoru resmi `ios.zip` içindedir. Bu sürümün Simulator arşivi arm64 olarak da etiketlenmesine rağmen yalnızca x86_64 nesneleri içerir. İlk doğrulama eksik arm64 Simulator dilimini kilitli Godot kaynağından oluşturur. Giriş nesnesinin Mach-O platformunu doğrular ve kütüphaneyi sonraki işler için önbelleğe kaydeder. İki projede de Swift StoreKit 2, Objective-C++ reklam köprüsü, Google Mobile Ads 13.13.0 ve UMP 3.1.0 derlenip bağlanır. Simulator yerel StoreKit yapılandırmasını kullanır. İmzasız cihaz projesi Apple Sandbox yolunu içerir. İki hedefte de reklam kimlikleri Google’ın demo kimlikleridir. [Godot 4.7.2 sürümü](https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable)

Doğrulama `xcodebuild` çıkış kodunu, oluşan Mach-O’nun ARM64 mimarisini ve SDK platformunu, StoreKit bağlantısını, iki SDK’nın sembollerini, iOS 16.0 hedefini ve Türkçe/İngilizce kaynakları kontrol eder. Release arşivinde uygulamanın ve iki SDK’nın gizlilik manifestiyle Google’ın dağıttığı XCFramework imzaları da denetlenir. Rapor ve iki derleme günlüğü koşunun **Artifacts** bölümünde bir gün tutulur. Başarısız koşudaki kısmi rapor, hata veren hedefi gösterir. Günlükte **Set up job** runner görüntüsünü belirtir.

Manuel doğrulamada iki kısa test seçeneği vardır. `store_only=true`, iOS 26.2 Simulator üzerinde sekiz ürünlü StoreKit yapılandırmasını, satın almayı, tekrar teslimi, iadeyi ve geri yüklemeyi çalıştırır. `accounts_only=true`, yerel Firebase Auth emülatörüyle Swift hesap köprüsünü sınar. Apple ve Google test kimliklerini anonim hesaba bağlar, çakışan UID’yi reddeder, ayrı bir uygulama sürecinde Keychain oturumunu yeniden açar ve çıkış yapar. Her iki seçenek de yayıncı anahtarı gerektirmez. [StoreKit sonucu](https://github.com/ilker-Akbal/VOLLEYWAKE/actions/runs/46288739201) · [Hesap sonucu](https://github.com/ilker-Akbal/VOLLEYWAKE/actions/runs/46290664390)

28 Kasım 2026’da Xcode 26.6 ve iOS 26.5 SDK ile iki koşu geçti. İlk koşu eksik Godot dilimini derledi ve 7 dakika 15 saniye sürdü. İkinci koşu hem motor kütüphanesini hem SCons nesnelerini önbellekten aldı ve 3 dakika 4 saniyede bitti. Simulator uygulamasıyla imzasız Release cihaz arşivi ARM64, iOS 16.0, sürüm 1.0.0 ve build 13 olarak doğrulandı. Release arşivinde uygulama, Google Mobile Ads 13.13.0 ve UMP 3.1.0 manifestleri bulundu. Google’ın iki XCFramework imzası doğrulandı. [İlk derleme](https://github.com/ilker-Akbal/VOLLEYWAKE/actions/runs/46169328611) · [Release arşivi ve Simulator](https://github.com/ilker-Akbal/VOLLEYWAKE/actions/runs/46170269371) · [Doğrulama verileri](qa/phase11/ios-actions.json)

İki koşu, standart fiyat üzerinden toplam 12 dakika için yaklaşık 0,74 ABD doları dahil kullanım tutarına karşılık geldi. İlk koşudan önce ekranda 12,00 ABD doları dahil kapasitenin 11,69 doları boştu. Windows tam regresyonu, 300 kariyer rotası, 900 yıldız, üç modun birer saatlik simülasyonu ve yerel ödeme kontrolleri geçti. Faz 11’de teslim edilen altı Windows ve Android paketi SHA-256 değerleriyle eşleşti.

## Maliyet ve çalıştırma

İki workflow yalnızca `workflow_dispatch` kabul eder. Tek seferde bir standart Mac işi çalışır. Doğrulama en fazla 25 dakika, imzalama ve yükleme en fazla 35 dakikadır. Aynı koşuyu otomatik tekrarlayan bir adım yoktur. SCons nesne önbelleği mimariye, Xcode ve iki SDK’nın build kimliklerine, hedefe ve derleme tariflerinin özetine bağlıdır. Keychain, dağıtım dosyaları, API anahtarı, imzalı IPA ve kaynak ağacı önbelleğe yazılmaz.

Yeni koşudan önce depo sahibinin **Settings → Billing and licensing → Overview → Actions** kartında dahil hesaplama ve depolama payını kontrol edin. 28 Kasım 2026 tarihli tarife standart Mac için dakika başına 0,062 ABD dolarıdır. Süre sınırlarının dahil bakiyeden kullanabileceği tutar sırasıyla 1,55 ve 2,17 ABD dolarıdır. Uygun ücretsiz pay doğrulanamadığında işi başlatmayın. [Hesabın kota ekranı](https://github.com/settings/billing) · [Resmî tarife](https://docs.github.com/en/billing/reference/actions-runner-pricing) · [Standart runner özellikleri](https://docs.github.com/en/actions/reference/runners/github-hosted-runners)

## Yayıncıdan gereken bilgiler

Apple Developer’da kayıtlı explicit Bundle ID, App Store Connect’teki VOLLEYWAKE uygulama kaydı ve App Store Connect dağıtım profili aynı uygulamaya ait olmalıdır. Profili oluştururken P12’ye karşılık gelen **Apple Distribution** sertifikasını seçin. App Store Connect **Users and Access → Integrations → App Store Connect API → Team Keys** bölümünden yükleme yetkisi olan bir takım anahtarı oluşturun. Apple yükleme için Developer rolünü de destekler. Bir defa indirilebilen özel anahtarı güvenli yerde saklayın. [Apple dağıtım profili](https://developer.apple.com/help/account/provisioning-profiles/create-an-app-store-provisioning-profile) · [App Store Connect API anahtarları](https://developer.apple.com/help/app-store-connect/get-started/app-store-connect-api/) · [Apple yükleme yetkileri](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds)

Depoda **Settings → Secrets and variables → Actions → New repository secret** bölümünde build 14 için aşağıdaki on ad kullanılır. [Depo Secrets ekranı](https://github.com/ilker-Akbal/VOLLEYWAKE/settings/secrets/actions)

| GitHub Secret | Güvenli olarak eklenecek değer |
|---|---|
| `IOS_TEAM_ID` | Apple Developer Membership içindeki 10 karakterli Team ID |
| `IOS_DISTRIBUTION_P12_BASE64` | Apple Distribution sertifikası **ve aynı CSR’a ait özel anahtarı** içeren, parolalı PKCS#12 dosyasının Base64 içeriği |
| `IOS_DISTRIBUTION_P12_PASSWORD` | P12 dışa aktarma parolası |
| `IOS_PROVISIONING_PROFILE_BASE64` | Bu Bundle ID ve dağıtım sertifikasıyla oluşturulan App Store Connect `.mobileprovision` dosyasının Base64 içeriği |
| `ASC_KEY_ID` | Team API Key satırındaki 10 karakterli Key ID |
| `ASC_ISSUER_ID` | App Store Connect’te Team Keys bölümündeki Issuer ID (UUID) |
| `ASC_API_KEY_P8_BASE64` | Aynı Key ID için indirilen `AuthKey_….p8` dosyasının Base64 içeriği |
| `IOS_PUBLISHER_CONFIG` | Aşağıdaki yayıncı yapılandırmasının doldurulmuş JSON metni |
| `IOS_FIREBASE_CONFIG_B64` | Kayıtlı iOS uygulamasına ait GoogleService-Info.plist dosyasının Base64 içeriği |
| `IOS_RELEASE_SERVICES_JSON` | Sürüme ait reklam ve satın alma anahtarları, gerçek iOS reklam birimleri, takip tercihi, yayıncı bağlantıları ve `cloud_transactions`. Bu katman takım, sertifika, profil veya bundle seçimini değiştiremez. |

Windows’ta GitHub CLI ile dosya içeriğini ekrana yazdırmadan üç dosya secret’ını aktarabilirsiniz. Komutları dosyaların güvenle saklandığı, Git dışında bir klasörde çalıştırın. Parolayı `gh secret set IOS_DISTRIBUTION_P12_PASSWORD --repo ilker-Akbal/VOLLEYWAKE` komutunun gizli girişinde yazabilirsiniz.

```powershell
$repoName = 'ilker-Akbal/VOLLEYWAKE'
[Convert]::ToBase64String([IO.File]::ReadAllBytes((Resolve-Path 'distribution.p12'))) | gh secret set IOS_DISTRIBUTION_P12_BASE64 --repo $repoName
[Convert]::ToBase64String([IO.File]::ReadAllBytes((Resolve-Path 'distribution.mobileprovision'))) | gh secret set IOS_PROVISIONING_PROFILE_BASE64 --repo $repoName
[Convert]::ToBase64String([IO.File]::ReadAllBytes((Resolve-Path 'AuthKey.p8'))) | gh secret set ASC_API_KEY_P8_BASE64 --repo $repoName
Get-Content -Raw -Encoding UTF8 'ios-publisher.json' | gh secret set IOS_PUBLISHER_CONFIG --repo $repoName
```

Elinizde yalnızca Apple’dan indirdiğiniz `.cer` varsa P12 için CSR’ı üreten özel anahtar da gerekir. Mac olmadan Windows OpenSSL ile **yeni** bir kimlik hazırlamak için boş, korumalı bir klasörde aşağıdaki ilk iki komutu çalıştırın. Parolayı istemde girin. Apple Developer Certificates bölümünde Apple Distribution seçip CSR’ı yükleyin. Verilen sertifikayı `distribution.cer` olarak kaydedip son iki komutu çalıştırın. P12 ve yedeğini yayıncı saklar.

```shell
openssl genpkey -algorithm RSA -aes-256-cbc -pkeyopt rsa_keygen_bits:2048 -out distribution.key
openssl req -new -key distribution.key -out distribution.csr
openssl x509 -inform DER -in distribution.cer -out distribution.pem
openssl pkcs12 -export -inkey distribution.key -in distribution.pem -out distribution.p12
```

### Yayıncı JSON’u

`IOS_PUBLISHER_CONFIG` için aşağıdaki alanları doldurun. `bundle_id`, kamuya açık HTTPS gizlilik adresi ve destek e-postası zorunludur. İki ticari özelliği yayıncı seçer. Reklam açılırsa iOS AdMob uygulama kimliği ile üç ayrı canlı reklam birimi gerekir. Takip yapılırsa `uses_tracking` ve gerçek `tracking_domains` tercihleri de doldurulur. TestFlight’ta StoreKit ve ücretli ürün kabulü için `enable_billing` açık olmalı ve sekiz ürün App Store Connect’te yapılandırılmalıdır. Takım ve build numarası ayrı girdilerinden alınır. [Ortak ürün kataloğu](STORE_PRODUCTS_TR.md) · [AdMob ayarları](ADMOB_SETUP_TR.md)

```json
{
  "bundle_id": "",
  "privacy_url": "",
  "support_email": "",
  "enable_billing": true,
  "enable_ads": false,
  "uses_tracking": false,
  "tracking_domains": [],
  "admob": {"app_id": "", "banner": "", "interstitial": "", "rewarded": ""}
}
```

## TestFlight yüklemesi ve iPhone 12

28 Kasım 2026’da Xcode 26.6, 1.0.0 build 13’ün imzalı arşivini ve IPA’sını oluşturdu. Arşiv ve IPA, beklenen Apple Distribution sertifikasını ve aynı provisioning profilini kullandı. Arşivin gizlilik denetimi geçti. App Store Connect yüklemeyi kabul etti ve TestFlight ekranında build 13 için `Processing` gösterdi. İlk koşudaki profil arama hatası, aynı profilin iki arama yoluna kurulması ve etkin Xcode ayarında gerçek profil adının kullanılmasıyla giderildi. [Başarılı TestFlight koşusu](https://github.com/ilker-Akbal/VOLLEYWAKE/actions/runs/46176431541) · [Teslim kanıtı ve IPA SHA-256 değeri](qa/phase11/ios-actions.json)

1. App Store Connect’te **1.0.0** için daha önce kullanılan en yüksek build numarasını kontrol edin. İlk değer **13**. Kullanılmışsa daha büyük, boş bir değer seçin.
2. **iOS TestFlight → Run workflow** içinde yayın dalını ve build numarasını seçin. Gerekli secret’lar yapım araçları kurulmadan denetlenir. Geçici keychain’deki sertifika ile profilin yetkilendirdiği sertifika eşleşmelidir. Uygulama kimliği, takım, profil süresi ve dağıtım yetkileri de kontrol edilir.
3. İş aynı doğrulanmış profili Xcode’un iki profil dizinine UUID ile yazar. `PROVISIONING_PROFILE_SPECIFIER` için CMS içindeki gerçek profil adı kullanılır. Xcode profil aramasında hata verirse aynı profil bir kez UUID ile seçilir. Arşiv ve IPA, gömülü profil ve Apple Distribution sertifikasıyla karşılaştırılır. Ardından Apple’ın `altool` aracı IPA’yı App Store Connect’e gönderir. Teslim kabul edildiyse koşu özetine IPA’nın SHA-256 değeri yazılır ve iş biter. Geçici anahtarlar, bu işin kurduğu profil kopyaları, keychain ve çalışma dizini temizlenir. [Xcode profil arama yolları](https://developer.apple.com/documentation/xcode-release-notes/xcode-16-release-notes) · [Profil seçme ayarı](https://developer.apple.com/documentation/xcode/build-settings-reference#Provisioning-Profile)
4. Apple işlemeyi tamamladığında App Store Connect → **TestFlight → Internal Testing** bölümünde build’i seçip dahili test kullanıcısını ekleyin. iPhone 12’de iOS 16 veya üstü ve TestFlight ile daveti açın. İlk kurulum, iki dil, çevrimdışı savaş, arka plan/dönüş, satın alma geri yüklemesi ve seçili reklam tercihlerini deneyin. Dış test grubu ve App Store incelemesi yayıncının ayrı kararlarıdır. [Apple TestFlight](https://developer.apple.com/testflight/) · [StoreKit kabul senaryoları](STOREKIT_TEST_TR.md)

Yüklemede bağlantı kesilirse tekrar çalıştırmadan önce App Store Connect’te build numarasını kontrol edin. Apple teslimi işlemişse aynı numara tekrar kullanılamaz. [Apple build teslimi ve işleme](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds)

Build 14 için salt okunur sorgu uygulama kimliğinin **Sign in with Apple** yetkisini de denetler. Takım API anahtarı yetki listesini okuyamazsa sonuç bunu bildirir. İmzalama aşaması arşivde ve IPA içinde hem gömülü profili hem de uygulamanın gerçek kod imzasındaki yetkiyi, takım ve paket kimliğiyle kontrol eder. [Apple yetki sorgusu](https://developer.apple.com/documentation/appstoreconnectapi/get-v1-bundleids-_id_-bundleidcapabilities) · [Apple imza ve profil doğrulaması](https://developer.apple.com/documentation/technotes/tn3125-inside-code-signing-provisioning-profiles)

İmzalı IPA, Apple teslimi kabul ettikten sonra özel deponun bir günlük imzalı iOS artifact’ine kopyalanır. Geçici keychain ve çalışma alanı temizlenir. Standart Ubuntu işi Apple’ın yüklenen build için bildirdiği işleme durumunu okur. Sürüm gönderimi, beta grubu ataması ve mağaza inceleme başvurusu ayrı yayıncı işlemleridir.

## Spark dağıtımı ve uygulama durumu

1.0.0 build 16’nın arşivi ve IPA’sı Apple Distribution sertifikasıyla imzalandı. Gömülü profil hem arşivde hem de IPA’da yetkili profille eşleşti. Sign in with Apple yetkisi gerçek uygulama imzasında kontrol edildi. Birinci taraf gizlilik manifesti kullanıcı kimliği, sağlayıcının e-postası ve kariyer yedeğini kapsar. Google dönüş şeması, bundle kimliği, iOS 16 alt sınırı ve Türkçe/İngilizce uygulama kaynakları denetlendi. App Store Connect, ayrı salt okunur sorguda build 16’yı `VALID` bildirdi. İç test grubunu yayıncı seçer. [İmzalama ve gönderme](https://github.com/ilker-Akbal/VOLLEYWAKE/actions/runs/46197211327/attempts/1) · [Apple işleme sonucu](https://github.com/ilker-Akbal/VOLLEYWAKE/actions/runs/46197211327/attempts/2)
