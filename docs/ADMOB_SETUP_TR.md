# AdMob ve izin yönetimi

Bu sürüm üç yerleşimi destekler. Şerit menü gibi uygun bir yüzeyde, güvenli alt bandın yüksekliği oyun tarafından ayrıldıktan sonra görünür. Savaş şeridi varsayılan kapalıdır. Her üç uygun doğal sonuçta bir geçiş fırsatı oluşur. Tam ekranlar arasında en az 120 saniye vardır. Ödüllü reklamı oyuncu seçer. Ödül, SDK’nın kazanım callback’i ve aynı gösterim kimliğiyle verilir. Kapatma bildirimi tek başına hibe üretmez. `remove_ads` şerit ve zorunlu geçişin yüklenmesini de durdurur. Ağ veya reklam yokken savaş devam eder.

| Hedef | SDK ve izin | Kimliklerin kaynağı |
|---|---|---|
| Android araştırma / yerel production | Araştırmada reklam ve Billing SDK’sı yoktur. Yerel production Billing 9.1.0 taşır, reklam SDK’sı ve ödeme kapalıdır. | Reklam kimliği yok. |
| Android monetizasyon / doğrulama | GMA Next-Gen 1.4.0, UMP 4.0.0, Android köprü şablonu 5.1.0. UMP güncellenir, izin verilen koşullarda SDK başlar. | Google’ın Android demo App ID ve üç demo birimi. |
| Android yayıncı | Aynı kilitli bağımlılıklar yalnız reklam seçilmişse eklenir. | Dış JSON’daki Android App ID, banner, interstitial ve rewarded. [Android derleme](ANDROID_RELEASE_GUIDE_TR.md) |
| iOS Simulator / Sandbox | İsteğe bağlı GMA 13.13.0 ve UMP 3.1.0. | Yalnız Google’ın iOS demo kimlikleri. |
| iOS Distribution | Reklam açıkken Xcode projesi aynı tam sürümleri SwiftPM ile ekler. | iOS yayıncı JSON’undaki App ID ve üç birim. [iOS derleme](IOS_BUILD_GUIDE_TR.md) |

Yayıncı AdMob’da her platformdaki uygulama kaydı ve birimleriyle eşleştirme yapar. UMP mesajlarını ilgili coğrafyalar için hesabında yayımlar. Oyun açılışında izin bilgisi güncellenir, gerektiğinde form sunulur. Gizlilik seçenekleri gerekli olduğunda Ayarlar’dan yeniden açılır. iOS köprüsü safe-area genişliğini ölçer, UIKit sunum ve kapanmayı ana kuyrukta yürütür. Erişim geciktiğinde veya reklam hazır olmadığında oyuna dönülür. [iOS hızlı başlangıç ve SKAdNetwork](https://developers.google.com/admob/ios/quick-start) · [iOS UMP](https://developers.google.com/admob/ios/privacy) · [Android UMP](https://developers.google.com/admob/android/next-gen/privacy)

Varsayılan iOS yapılandırmasında `uses_tracking=false`, first-party ID kapalı ve reklam kişiselleştirmesi kısıtlıdır. ATT istenmez. Yayıncının gerçek reklam uygulaması Apple’ın takip tanımına giriyorsa `uses_tracking=true` ve fiilen kullanılan `tracking_domains` ile arşiv hazırlayın. Bu durumda yerelleştirilmiş amaç metni eklenir. Yetki verilmeden kişiselleştirme açılmaz. SDK’nın kendi manifestindeki Device ID beyanı ayrıca incelenmelidir. Liste 50 SKAdNetwork kaydı içerir, gönderim günü Google’ın güncel listesini karşılaştırın. [Apple takip ve gizlilik](https://developer.apple.com/app-store/user-privacy-and-data-use/) · [Veri envanteri](PRIVACY_DATA_INVENTORY.md)

Kabul sırasında yalnız demo reklam veya Google tarafından test cihazı olarak tanınan yapılandırmayı kullanın. Onayı reddetme/kabul, izin formuna dönüş, no-fill, ağ kaybı, erken kapatma, kazanılmış ödül ve güvenli alanı sınayın. Gerçek birime geliştirici olarak tıklamayın. [Google test reklamları](https://developers.google.com/admob/ios/test-ads)
