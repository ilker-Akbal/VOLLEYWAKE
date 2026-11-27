# VOLLEYWAKE 1.0.0 · Faz 11 teslim raporu

Android sürüm kodu 13. iOS marketing version 1.0.0, varsayılan build 13. Başlangıç, uzak main üzerindeki `df791b38869233c8c49bf3143f5b570bd66aebd6`. Bu commit önceki 0.10.1 teslimi `14e528a14a5a1831314b7c3e1ef4714554edd93e` içerir. Paket kaynağı `8ae5c533cb07af871559d96636a5e985110205cd`. Bu kaynağın ardından gelen test, yayıncı yapılandırması ve belge değişiklikleri PR geçmişinde izlenebilir. [Paket kaynağı](https://github.com/ilker-Akbal/VOLLEYWAKE/commit/8ae5c533cb07af871559d96636a5e985110205cd)

## Teslim edilen dosyalar

`build/release/1.0.0` altında altı paket bulunur. Yerel production AAB ana kimlikle release yapılandırmasındadır. Yedi günlük geçici sertifikayla imzalandı. Yayıncı upload anahtarı, gerçek AdMob birimleri, lisans açık anahtarı, destek e-postası ve gizlilik URL’si bu çalışma için verilmedi. Yayıncı imzalı AAB üretimi için tek komutlu araç teslim edildi. [İmzalama](ANDROID_RELEASE_GUIDE_TR.md)

| Dosya | Bayt | SHA-256 |
|---|---:|---|
| `windows/VOLLEYWAKE.exe` | 113356560 | `e173b7604d88679aca6f9fe6f2209e824ff6b3d9d4bef1ef633683854960f26e` |
| `android/VOLLEYWAKE-monetization-test.apk` | 75353179 | `89d98f13d6e0d48eb6d23c120febc2627234a52ae521d64f304e5e11983b7854` |
| `android/VOLLEYWAKE-research-debug.apk` | 61112978 | `731160bbd1fe24c25cdc197e30bf4c8ca46c9cfff6a5404108868d033cb07258` |
| `android/VOLLEYWAKE-verification-release.apk` | 63424841 | `df197b47031db6eab474fb832fd1b44ea37bcde38a5659b8f9ed991a44909c57` |
| `android/VOLLEYWAKE-production-local.aab` | 57231865 | `04c34d58201cf9618f17937514eb488d32bb304bf5a941a2ccaecefc185ebae0` |
| `android/VOLLEYWAKE-verification-release.aab` | 63280331 | `b439636b798c5a2b5e3d6a3b6fd3115bf3db67cf63c6425f6da4102d2d7d67ee` |

## Oyun ve dil

- 300/300 kariyer rotası, 900 yıldız ve iki mod açılışı geçti. Faz 10'un 141 tohumlu karşılaşmasının kayıtları bire bir aynı çıktı. Seviye 300’de dört ücretsiz son oyun düzeni üç tohumun üçünde de kazandı. Karşılaştırmada ham başlangıç düzeninin üç yenilgisi de korundu. Fizik 60 Hz, içerik 10 dünya, 160 kademe, 10 silah, 20 destek ve 10 evrim.
- İstasyon 669, düşman yapay zekâsı 30, silah ve evrim 168, kariyer 1.093, premium 193, Market 52 ve reklam yerleşimi 23 kontrolü geçti. Kariyer, Endless ve Boss Rush modları birer simülasyon saati çalıştı. İki ayrı bellek koşusu ve eşzamanlı profil yazma testi geçti. Python tarafında 57 regresyon ve dokuz pazarlama/medya testi geçti. Görsel matriste dokuz sahne ve dört kalabalık durumu doğrulandı.
- 0.10.1 kaynağı 12 seviyeyi gerçekten oynayıp Türkçe seçimli, kozmetik, kalıcı hak, yükseltme ve kristal içeren bir profil yazdı. 1.0.0 bunu okuyup 13. savaşı kaydetti. Önceki yıldızlar, dil, ücretli bakiye, haklar ve donanım yeniden açıldığında korundu. Yeni kurulumun ilk savaşı da kaydedildi.
- 519 anahtar her iki dilde dolu. 1.643 denetimde 38 ekran, değişimden sonra kayıt ve üç fontun Türkçe karakterleri kontrol edildi. 1080 × 1920 gerçek Godot çizimi dahil. Android API 36’da tr-TR, en-US ve desteklenmeyen de-DE için yeni kurulum ve elle seçilen dilin yeniden açılışı sınandı. [İki dilde menü, Market ve savaş](qa/phase11/languages.webp)

## Platform kabulü

| Deney | Ölçülen sonuç |
|---|---|
| Windows | 4.7.2 resmi şablon, gömülü oyun paketi, release EXE, gerçek OpenGL açılış testi. |
| Android paket içerikleri | minSdk 24, targetSdk 36, arm64-v8a ve x86_64. İki release AAB bundletool ile doğrulandı. Tüm native ELF LOAD hizaları en az 16 KiB. Üretilen split APK’lar zipalign ve imza denetiminden geçti. |
| Production manifesti | Debug/test/instrumentation kapalı. Android şifresiz trafik ve uygulama yedeği kapalı. Billing 9.1.0 mevcut. Beş izin ağ durumu, internet, titreşim, Play Billing ve uygulamaya özel korumalı alıcı iznidir. AD_ID, demo reklam kimlikleri ve geliştirici dosyaları yoktur. |
| Gerçek kurulum | Ayrılmış Android 16 API 36, x86_64, 16.384 bayt sayfa, 720 × 1280, 280 dpi. Üç APK, iki AAB’nin her birinden beş ayrı split kuruldu ve açıldı. İki split setinde Market ve kozmetik ekranları gezildi. Üretim splitinde uçak modunda savaş açıldı. |
| Çevrimdışı kariyer | Araştırma APK’sında daha önce kazanılmış düzenden seviye 30 oynandı. Gerçek dokunma, ilk evrim seçimi, Android CANCEL, ev tuşu, dönüş ve yeniden açılış doğrulandı. |
| Ticari altyapı | İmza, pending, tekrar, başarısız kayıt, açılışta uzlaştırma, consume/acknowledge ve kalıcı restore yerel regresyonda çalıştı. Android tarafında gerçek BillingClient kullanıldı. Oturumsuz mağaza sekiz ürün için fiyat veya sahiplik döndürmedi, gerçek satın alma sayısı sıfırdı. |
| Google demo reklamı | Ayrı 1080 × 2400 / 320 dpi API 36 emülatörde menü şeridi görüntülendi. Ayarlar ve ağ kesintisinde alan boşaldı. Üç doğal sonucun üçüncüsünde interstitial açılıp kapandı. Bu kapanıştan 155,033 saniye sonra oyuncunun seçtiği ödüllü reklam açıldı. SDK kazanım callback’iyle bakiye tam 4 kristal arttı. |
| Apple | İndirilen 13.13.0 GMA ve 3.1.0 UMP SDK başlıkları ve manifestleri incelendi. Gerçek xcodeproj 1.27.0 ile Simulator, Sandbox ve Distribution proje yapılandırması üretildi ve yeniden okundu. Yerel Godot köprü fixture’ında üç ayrı cüzdan ve sonlandırmalar 15 kontrolden geçti. |

Emülatör GL Compatibility / OpenGL ES Translator kullandı. Ana makinede NVIDIA GeForce RTX 3050 6 GB Laptop GPU vardı. Windows’a bağlı fiziksel Android ve Xcode yoktu. Emülatördeki mağaza yanıtları, sentetik savaşlar ve cihaz sınıfı hakkında verilen bilgiler fiziksel telefon veya insan oyuncu ölçümü sağlamaz. [Makinece okunabilir kabul kayıtları](qa/phase11/release.json)

## Derleme ve güvenlik

Kaynak taraması `9c601f7` üzerinde 39 commit, 1.173 dosya yolu ve 1.971 blob inceledi. Bu geçmiş uzak deponun beş dalını da kapsıyordu. Tarayıcı yasaklı dosya veya tanımlı bir gizli bilgi imzası bulmadı. Önceki 0.10.1 tesliminin altı paketinin boyutu ve SHA-256 değeri kendi teslim kaydıyla eşleşti. [Kaynak denetim aracı](../tools/audit_git.py) · [Önceki teslim kaydı](qa/phase10-polish/delivery.json)

İlk iki temiz export arasında karşılaştırma, Godot’un başlangıç sahnesine atadığı beş iç düğüm kimliğini ve bunların sparse pack özetini ayırdı. Kaynak sahnesine sabit kimlikler yazıldı. Geçici imza dosyaları her koşuda bağımsız üretildi. Bir soğuk import Windows’ta `0xC0000374` ile kapandı. Yeni, boş worktree’de işlemci yakınlığı sınırlandırılarak tekrar çalıştırıldı.

İki temiz 1.0.0 export’unda Windows EXE bayt bayt aynıydı. İki AAB’nin ve release doğrulama APK’sının imza dışındaki bütün girdileri eşleşti. Araştırma APK’sının uygulama içeriği de eşleşti. Monetizasyon debug APK’sında yalnız `classes3.dex` içindeki D8 sınıf sağlama bilgisi ile ona bağlı DEX başlık özetleri farklıydı. Yöntem ve kaynak tabloları dahil kalan DEX baytları aynıydı. Denetim bu farkı ayrı alanda saklar. Yerel doğrulama komutu ayrıca yeni bir kısa ömürlü imzayla başarıyla çalıştırıldı. [D8 sınıf sağlama bilgisi](https://r8.googlesource.com/r8/+/refs/heads/main/src/main/java/com/android/tools/r8/dex/ClassesChecksum.java)

İlk emülatör koşusunda cihaz genelindeki AndroidRuntime kaydı Google Play Hizmetleri sürecinin çöküşünü oyun hatası olarak işaretledi. Denetim oyunun Android UID’sine bağlandı. Son koşuda üç APK ve iki split seti oyun sürecinde fatal/script hatası olmadan tamamlandı. [Kurulum ve oyun görüntüleri](qa/phase11/android.webp)

## Mağaza ve cihaz için kalan kabul

Yayıncı Android’de upload sertifikası ve lisans testçisiyle gerçek fiyat, test ödeme ekranı, gecikmeli ödeme, iade ve yeniden kurulumda restore akışını tamamlar. iOS’ta Xcode 26 ve iOS 26 SDK ile önce Simulator, sonra imzalı cihaz / Sandbox / TestFlight çalıştırılır. Kaynak, bağımlılık kilitleri, ikon, launch screen, iki dil, gizlilik manifesti ve arşiv denetimi teslim kapsamındadır. Swift, UIKit ve Google iOS SDK’ları Windows’ta derlenmedi. İmzalı IPA veya Apple arşiv doğrulaması bu teslimde yoktur. [Yayın durumu](RELEASE_READINESS.md) · [Teknik devir](PUBLISHER_HANDOVER_TR.md)
