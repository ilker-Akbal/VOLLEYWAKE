# VOLLEYWAKE 1.0.0 · TestFlight 18

Apple, `cb7dee2` kaynağından üretilen imzalı build 18’i kabul etti. İşleme durumu `VALID`, iç test durumu `IN_BETA_TESTING`. Paket `com.gerigonder.arcade`, iOS alt sınırı 16.0. IPA SHA-256 özeti `53179fc939f27947f4c776afc0427acbe9b1fd28b5c8d8546407764093d47fdc`. [TestFlight](https://appstoreconnect.apple.com/apps/6840165728/testflight/ios/d7820eee-b29d-4e9c-a948-3f3a72a8e268) · [İmzalama, IPA ve yükleme](https://github.com/ilker-Akbal/VOLLEYWAKE/actions/runs/46289806496)

## Atışın neden kaybolduğu

`463b5b3` sürümünde aktif savaş alanına dokunma, arena koordinatlarına dönüştürülerek `RunSession.read_pointer` üzerinden istasyona ulaşıyordu. `055f97f` alt başparmak şeridini eklerken sahnenin tek giriş yolunu `strip_pointer` yaptı. Şerit dışında başlayan geçerli dokunmalar elendi. Silahların bekleme süreleri ve mermi oluşturma kodu çalışmaya devam ediyordu. Simülasyona doğrudan HOLD gönderen eski testler kaybı yakalayamadı.

Artık arenada bir hedefe basmak namluyu o yöne çevirir ve basılıyken ateşler. Alt şerit önceki yönü koruyarak ateşe başlar, yatay sürükleme göreli dönüş sağlar. İlk parmak bırakılana kadar giriş biçimi sabittir. İkinci parmak yönü çalamaz veya ana atışı kesemez. Duraklatma düğmesi ikinci parmakla da çalışır. Güvenli alandan çıkış, odak kaybı ve duraklatma ateşi keser. Devam sayacı bittikten sonra yeni bir basış gerekir. Kalkan yörüngesi kendi fizik sayacında ilerler.

## Hangar

Önceki ses oynatıcısı her yeniden çizimde silinen önizleme düğümünün altındaydı ve yalnız düğmeye basılınca çalışıyordu. Kostüm seçimi artık Effects kanalındaki tek oynatıcıya gider. Yeni seçim öncekini keser, aynı kostümün yeniden çizimi sesi tekrarlamaz. Temalı kostümlerde o kostümün mevcut isabet sesi, standart kostümlerde oyunun standart sesi kullanılır. Sessizlik, efekt seviyesi, odak kaybı ve Hangar’dan çıkış uygulanır. Kilitli önizleme satın alma veya sahiplik yazmaz.

Dört savunma sınıfı kaynakta zaten farklıydı. Önceki ekran tüm sınıfları listelerken önizlemede yalnız kuşanılmış sınıfı ve genel bir yayı gösteriyordu. Seçilen sınıf artık kendi siluetini, darbe kapasitesini ve örnek atışlara tepkisini gösterir. Örnek mermi savaşın kullandığı `shield_contact` yolundan geçer. Dönme, kırılma ve yenilenme zamanları da ortak istasyon kodundan gelir. Görünüm kaplamaları ve sahiplik koşulları korunur.

| Sınıf | Birinci kademe darbe | Parça açısı | Dönüş | Yenilenme |
|---|---:|---:|---:|---:|
| Nöbetçi | 2 | 21,3° | 54°/sn | 4,8 sn |
| Titan | 3 | 25,6° | 54°/sn | 6,5 sn |
| Hayalet | 2 | 17,1° | 66°/sn | 3,4 sn |
| Biriktirici | 4 | 18,1° | 54°/sn | 5,4 sn |

Değerler kalıcı yükseltmesiz ve yörünge kalkanı birinci kademedeyken geçerlidir. Hangar, oyuncunun gerçek yükseltmeleriyle hesaplanan önizleme ve kuşanılmış değerlerini yan yana verir. Modül takılı değilse sınıfın nasıl etkinleştirileceği görünür. Türkçe ve İngilizce ekranlarda kuvvetli yönü, ödünleşimi ve oyun tarzı açıklanır.

## Kimlik ve kayıt

Hesap ekranı, bağlı sağlayıcıları sorgulamadan her iki giriş düğmesini ve kayıt çağrısını her çizimde ekliyordu. iOS köprüsü var olan her kullanıcıda yeniden bağlama deniyor, Firebase sağlayıcı listesini oyuna iletmiyordu. Yerel Apple onayından sonra cihazda hangi Firebase hatasının çıktığını gösteren bir fiziksel günlük yoktu.

Apple akışı rastgele nonce, SHA-256 istek özeti ve identity token kullanır. Apple ve Google işlemleri sonunda Firebase kullanıcı kaydı yeniden okunur. Giriş başarısı için etkin UID ve beklenen sağlayıcı eşleşmelidir. SDK’nın oturum değişikliği, yeniden açılan oturum ve tamamlanan bağlama arayüzü günceller. Bağlı sağlayıcının düğmesi kalkar. İptal ve servis hatası ayrı görünür.

Bağlı kimlik, Firestore yedeğinin durumu ve son başarılı senkronizasyon ayrı gösterilir. Zaman yalnız sunucu onayından sonra ilgili UID ile birlikte yerel profil kilidi altında saklanır. Kota ve ağ hatası başarılı zamanı ilerletmez. Başka hesaba bağlı sağlayıcı için oyuncu açıkça mevcut hesabı seçer ve yeniden kimlik doğrular. Kariyerde her öğenin en yüksek ilerlemesi korunur. Önceki cüzdanın bakiyesi yeni hesaba taşınmaz. Bekleyen harcamalar önceki UID’ye ayrılmış kalır. Ticari geçmişi olan anonim oyuncu, hesaba erişimi korumak için kullanılmamış bir sağlayıcı bağlayabilir.

## Testler ve cihaz kabulü

- Gerçek Godot sahnesine viewport üzerinden gönderilen dokunmalarla 10 temel silah ve 10 evrim hedefe hasar verdi. Evrimlerin kendi özel etkinleşmeleri sayıldı. Kariyer, eğitim, Endless, Boss Rush ve görevlerde basış ve bırakma denetlendi. Boss Rush ilk seçim ekranında atış engellendi.
- Odak, kenar, iki parmak, duraklatma ve sayımdan dönüş; ses değişimi, sessizlik, kilitli önizleme; dört kalkanın isabet açısı, dayanımı, yenilenmesi ve karşılıklı üstünlükleri denetlendi. Geçersiz UID, sağlayıcı çakışması, çıkış ve diskteki son yedek zamanı sınandı. Görüntüsüz ek paket 189 kontrolü geçti. 375 × 667, 390 × 844 ve 430 × 932 pencerelerde iki dilde alınan 36 görüntüyle birlikte toplam 225 kontrol geçti.
- Ortak regresyonda 661 istasyon, 185 Faz 10, 164 yayın öncesi, 56 mağaza ve 23 reklam kontrolü geçti. 300/300 kariyer rotası ve 900 yıldız doğrulandı. Üç uzun süreli senaryo, kayıt taşıma, eşzamanlı profil erişimi, 67 Python ve 9 pazarlama testi geçti.
- Firebase Auth ve Firestore emülatörleriyle 13 test geçti. İki sağlayıcıda UID korundu, yenilenen token ile doğru kullanıcının sağlayıcı listesi okundu ve başka kullanıcının kariyerine erişim 403 aldı. İki Godot cihaz oturumu aynı kariyeri birleştirdi. Kota hatasında bakiye ve yerel kayıt korundu.
- Cloudflare defteri ve Apple imzalı sandbox TEST için altı kontrol geçti. Önceki build 17’nin StoreKit XCTest’i tüketilebilir yeniden teslimi, kalıcı ürün geri yüklemeyi ve imzalı iadeyi doğruladı. [StoreKit Simulator sonucu](https://github.com/ilker-Akbal/VOLLEYWAKE/actions/runs/46288739201) · [Ücretsiz servis, CPU ve yayıncı durumu](IOS_STORE_WORKER_TR.md)

- iPhone 17 Pro Simulator’da dağıtımın Swift hesap köprüsü, aynı FirebaseAuth ve GoogleSignIn SDK sürümleriyle çalıştırıldı. Firebase Auth emülatörünün Apple ve Google test kimlikleri anonim UID’ye bağlandı. Başka UID’den bağlama reddedildi, onaylı hesap değişikliği doğru UID’yi açtı. İkinci bir uygulama süreci Keychain oturumunu, her iki sağlayıcıyı ve zorunlu token yenilemeyi doğruladı. Çıkış sonrasında Firebase kullanıcısı boştu. [Native Firebase ve yeniden açılış XCTest sonucu](https://github.com/ilker-Akbal/VOLLEYWAKE/actions/runs/46290664390)

Ayrı bir standart macOS runner tüm oyunun Simulator uygulamasını ve imzasız arm64 cihaz arşivini yeniden derledi. Xcode 26.6 ile SDK bağlantısı, gizlilik manifestleri ve yerelleştirmeler kontrol edildi. Tam oyun iOS 26.2 Simulator’da kuruldu ve açıldı. [iOS derlemesi, çalıştırma ve doğrulama raporu](https://github.com/ilker-Akbal/VOLLEYWAKE/actions/runs/46291290560)

## Paketler ve Android çalıştırması

Teslim dizini `build/release/1.0.0-ios18`. Önceki paketler kendi dizinlerinde kaldı.

| Platform | Paket ve kontrol |
|---|---|
| Windows | `windows/VOLLEYWAKE.exe` GL Compatibility ile ayrı bir duman testi profilinde açıldı. |
| Android | `android/` altında araştırma ve monetizasyon testi APK’ları, release doğrulama APK/AAB ve yerel imzalı production AAB. APK imzaları, ELF ve ZIP 16 KB hizalamaları denetlendi. AAB’nin imzalı içeriği doğrulandı. Android versionCode 14. |
| iOS | `ios/VOLLEYWAKE-1.0.0-18.ipa`. Dağıtım sertifikasıyla imzalandı. IPA içindeki yayıncı AdMob uygulama kimliği, bağımsız reklam ve işlem bayrakları, sürüm ve iOS 16 alt sınırı denetlendi. |

Android monetizasyon testi APK’sında Firebase projesi `volleywake`. APK’daki Web OAuth istemcisi indirilen güncel yapılandırmayla ve APK imzasının SHA-1’i kayıtlı Android istemcisiyle eşleşti. Nihai Google Play imzası ayrı yayıncı adımıdır.

Pixel 8 Android emülatöründe 1080 × 2400 çözünürlükte ayrı bir test kullanıcısına araştırma APK’sı kuruldu. RTX 3050 üzerinden Android Emulator OpenGL ES Translator ile oyun başlatıldı. İlk bölümde arenaya Android dokunma girdisi gönderildi. Önceki, basılı tutulan ve bırakılan kareler `qa/android-touch.jpg` içinde görülebilir. Basılı karede istasyon hedefe döner ve mermi namludan çıkar. SwiftShader yazılım çizicisi aynı APK’da canvas shader’ını bağlayamadı ve siyah ekran verdi. Günlükte 261 aktif fragment uniform vektörünün çizici sınırını aştığı görüldü. Fiziksel Android ölçümü yapılmadı.

Yayıncı iPhone 12 denemesini erteledi. Cihaz kabulü için build 18’de arenaya ve şeride basılı tutma, ikinci parmakla duraklatma, Apple’ın gerçek izin ekranından sonra bağlı durum ve yeniden açılışta yedek, sandbox’ta 100 kristalin tek teslimi ve Reklamları Kaldır geri yüklemesi bekleniyor. UMP ve reklam doluluğu ayrıca cihazda gözlenmelidir.
