# VOLLEYWAKE 1.0.0 yayın öncesi teslimi

Android ve Windows build 14, iOS build 16. Telefon denemesi için Android monetizasyon testi APK’sını veya iPhone’da TestFlight build 16’yı kullanın. Bu sürümler Google/Apple girişi, isteğe bağlı misafir kimliği ve Spark kariyer yedeğini içerir. Çevrimdışı misafir oyunu sürer. Yerel AAB geçici doğrulama sertifikası taşır.

| İzlenebilirlik | Değer |
|---|---|
| Kullanıcı tarafından bildirilen başlangıç | `7184d75b51f21211363375d62637f2e5cd48b6cc` |
| Beş paketin kaynak commit’i | `0c40330df476d861f0abafca110b084b602de52d` |
| Motor ve kimlik | Godot 4.7.2, GL Compatibility, com.gerigonder.arcade |
| Git | `phase-11-release`, PR #5 açık. Main başı `6e2ede9b1074cfce15a5d0097fc65c67f7ca6e56`. Fiziksel cihaz ve mağaza kabulü açık. |

[Kaynak commit](https://github.com/ilker-Akbal/VOLLEYWAKE/commit/0c40330df476d861f0abafca110b084b602de52d) · [PR #5](https://github.com/ilker-Akbal/VOLLEYWAKE/pull/5)

## Paketler

| Kullanım | Tam Windows yolu | Bayt | SHA-256 |
|---|---|---:|---|
| Windows x64 | `C:\Dev\geri-gonder\build\release\1.0.0-build14\windows\VOLLEYWAKE.exe` | 113.420.880 | `123863325a52fbb7447b4151876cb2567eb1ce1edfae677346bf6c85833a15b8` |
| Android cihaz ve hesap testi, resmî demo reklamları | `C:\Dev\geri-gonder\build\release\1.0.0-build14\android\VOLLEYWAKE-monetization-test.apk` | 76.682.565 | `6de2bdd017dc6130c7a1603693d43d48c0353e940777c22b469ddf911ab34f41` |
| Android çevrimdışı araştırma | `C:\Dev\geri-gonder\build\release\1.0.0-build14\android\VOLLEYWAKE-research-debug.apk` | 61.166.920 | `649a9285062806405b546c931118ee58ac5956b6819377364e1f6d2fee00eae8` |
| Yerel doğrulama AAB | `C:\Dev\geri-gonder\build\release\1.0.0-build14\android\VOLLEYWAKE-production-local.aab` | 59.060.702 | `916499ebe7b45d51da27b688e70f54c01ad6bc4def70b807f515766ca9a53913` |
| İmzalı TestFlight IPA | `C:\Dev\geri-gonder\build\release\1.0.0-build14\ios\VOLLEYWAKE-1.0.0-16.ipa` | 32.229.004 | `10465edeeff6dbb14ce834bfa1c9f47580c935f76508d545920ecdb27b2e7268` |

İki APK’da API 24–36, arm64-v8a/x86_64, v2/v3 APK imzası ve 16 KiB ELF/ZIP hizaları denetlendi. Monetizasyon testi resmî demo reklamlarını, UMP ve Billing 9.1.0’ı içerir. Araştırma varyantı çevrimdışı çalışır ve native hesap, reklam veya satın alma SDK’sı içermez. Yerel AAB için iki ABI'nin splitleri Bundletool ile üretildi. Son Play paketi yayıncı anahtarını bekliyor. İmzalı iOS IPA’sındaki dağıtım profili ve Firebase plist’i yayıncının doğrulanan dosyalarıyla eşleşti.

`PACKAGE_MANIFEST.json` paketleri, sertifikaları ve önceki sürümleri listeler. `SHA256SUMS.txt` güncel beş dosyanın özetidir. Build 13 klasörü, önceki Android adayları ve imzalı iOS build 14/15 IPA’ları ayrı korunur.

## Eski paket ve yerinde güncelleme

Önceki üç APK diskte yeniden `aapt` ve `apksigner` ile okundu. Üçünde de 1.0.0 ve versionCode 13 bulundu. Paketlerin kaynak commit’i `8ae5c533cb07af871559d96636a5e985110205cd`.

| Eski APK | Paket adı | APK SHA-256 |
|---|---|---|
| `VOLLEYWAKE-monetization-test.apk` | `com.gerigonder.arcade` | `89d98f13d6e0d48eb6d23c120febc2627234a52ae521d64f304e5e11983b7854` |
| `VOLLEYWAKE-research-debug.apk` | `com.gerigonder.arcade` | `731160bbd1fe24c25cdc197e30bf4c8ca46c9cfff6a5404108868d033cb07258` |
| `VOLLEYWAKE-verification-release.apk` | `com.gerigonder.arcade.verification` | `df197b47031db6eab474fb832fd1b44ea37bcde38a5659b8f9ed991a44909c57` |

Eski araştırma ve reklam testi APK’ları yeni APK’larla aynı sertifikayı taşır. Ayrı `.verification` APK’sının sertifika özeti `734faf738b6304653aa764e4a4e9ae776b33540df9c9f2724af1a0ca67b40581`. Yayıncı veya Play imzası farklıysa Android aynı paket adına yerinde güncelleme kabul etmez.

QA emülatöründe başlangıçta versionCode 6 kurulu bulundu. Önce 13, sonra 14 kaldırmadan kuruldu. Son teslim APK’sı da `adb install -r` ile açıldı. Cihazdaki APK’nın dosya özeti teslimle eşleşti. Şema 5 yerel kayıtta önce ve sonra **38 kristal, 5 sahiplik, İngilizce ve aynı kariyer ilerlemesi** okundu. Ayrı kesinti testinde şema 4’ün orijinal baytları yedeklendi, dil, yıldızlar, iz seçimi, bakiye ve reklam kaldırma kurtarıldı. Kullanıcının telefon ekranındaki eski menünün sürüm numarası görüntüden belirlenemedi. Hakkında ekranı Android’de 1.0.0 (14), son iOS paketinde 1.0.0 (16) gösterir.

## Oyuncunun göreceği değişiklikler

| Alan | Önceki sorun | Build 14 davranışı |
|---|---|---|
| Geri ve kesintiler | Ana menü ilk hareketle kapanabiliyor, önizlemeden dönüş konumu kaybediliyordu. | Android’de ilk geri çıkış ipucu verir, iki saniye içindeki ikinci ayrı hareket kapatır. Sayfa, arka plan ve bekleme süresi çıkış niyetini sıfırlar. İç sayfalar geçmişten açılır. Savaşta geri duraklatır. |
| Savaşa dönüş | Kısa gecikme aktif savaş için yeterli hazırlık vermiyordu. | 3–2–1 süresince simülasyon ve ateş donar. Yeni kesinti sayımı iptal eder. Uygulama yeniden açıldığında duraklatılmış kalır. Bekleyen yükseltme seçimi önce gösterilir. Ana ateş yeni basışla başlar. |
| Hangar | Donanım erişimi ve dolu yuvanın hangi eşyayı değiştireceği belirsizdi. | Donanım varsayılan sekmedir. Hareketli önizleme, silah/destek yuvaları, savunma sınıfı, açma ve kalibrasyon bedelleri, evrim şartları aynı ekrandadır. Dolu yuvayı oyuncu seçer. |
| Geliştirme ve görünüm | Kalıcı katkılar ve kozmetik seçimler farklı sayfalarda izleniyordu. | Kalıcı katkı ile sonraki kademe aynı savaş hesabından gelir. Savunma sınıfı kalkanla etkinleşir. Görünümde çekirdek, kalkan, iz, sahiplik, önizleme ve kuşanılma ayrı seçilir. |
| Market, reklam alanı, ayarlar | Kart üzerindeki sürükleme ve yeniden çizim listeyi veya seçimi değiştiriyordu. | Liste kaydırma sırasında tıklamayı iptal eder. Sekme ve kaydırma konumu önizlemeden dönüşte korunur. Banner güvenli alanın içinde tek kez ayrılır. Ses, görüntü, kontrol, dil, hesap ve gizlilik ayrı ayar bölümleridir. |
| Nişan | Parmağın düşmanın üzerinde olması gerekiyordu. | Arena altındaki şeride ilk basış namlu yönünü korur. Yatay sürükleme göreli döndürür. Hassasiyet ve el tercihi ayarlanır. Bırakma, iptal veya odak kaybı ateşi keser. |
| Savaş ve görev | Ortak çıkış noktası, kaybolan füze kilidi ve hayali ışın isabetleri görülebiliyordu. | Silahların ayrı namlu, hazırlık ve çıkış ritimleri vardır. Füze bağımsız kilit edinir ve hedefini kaybedince 120 ms aralıkla yeniden arar. Canlı doğum kimliği denetlenir. Işın yalnız geçerli hasarda isabet sayar. Yörünge Tesla’sı 3/5/6/7 farklı hedefe ulaşır. |
| Zafer ve yıldızlar | Bazı sonlu hedeflerde canlı düşmanlar kalabiliyor, ustalık ölçütleri silaha veya şansa bağlı olabiliyordu. | Görev ilerlemesi XP’den ayrılır. Hedef dolunca normal üretim kesilir. Bekleyen bölünmeler, eskortlar ve son düşmanlar sonuçtan önce çözülür. Temizleme en az 18 s ve kalan yük başına 2,5 s sağlar, bölümün mevcut son tarihini kısaltmaz. Üç yıldız koşulları bölümden önce gösterilir. Endless sürer. |
| Para ve ödüller | Yerel kazanılan ve ücretli kristaller bir alışverişte birlikte kullanılamıyordu. iOS ödüllü reklam sağlayıcısı kabul edilmiyordu. | 60 kazanılmış + 50 satın alınmış kristal ile 100’lük görünüm bir kez alındı, 10 kaldı. Android ve iOS native sağlayıcılarında kapanış ve kazanma sırası ayrı işlendi. Kazanılmadan kapanana ödeme çıkmadı. |

## Savaş gücü, ekonomi ve oynanış kayıtları

Aşağıdaki ölçüm kalibrasyonsuz, kalıcı katkısız, desteksiz teçhizat içindir. İlk ve dördüncü savaş kademesi aynı `LoadoutStats` işlevleriyle çalıştırıldı. Hasar, ilgili silahın temel darbe değeri olup çoklu mermi veya zincir toplamı değildir.

| Silah | Hasar, kademe 1 → 4 | Atış aralığı, saniye |
|---|---:|---:|
| Pulse | 6 → 10,32 | 0,53 → 0,412 |
| Gatling | 2,4 → 4,128 | 0,22 → 0,171 |
| Railgun | 13 → 22,36 | 1,55 → 1,206 |
| Güdümlü füze | 9 → 15,48 | 1,45 → 1,128 |
| Tesla | 6 → 10,32 | 1,3 → 1,012 |
| Plazma | 9 → 15,48 | 1,65 → 1,284 |
| Frost | 4,8 → 8,256 | 0,77 → 0,599 |
| Scatter | 3,5 → 6,02 | 0,95 → 0,739 |
| Beam | 2 → 3,44 | 0,2 → 0,156 |
| Savaş dronu | 4,5 → 7,74 | 1,18 → 0,918 |

Kalibrasyonun üçüncü kademesi başlangıç savaş seviyesini ikiye taşır ve savaşta iki gelişim daha bırakır. 20 desteğin dört kademesinin sayısal sonucu `qa/loadout-ranks.json` içindedir. Zırh kırma 2,6 → 4,1 s, hedef işaretleme 2,7 → 4,2 s sürer. Çoklu atışın yeniden hazır olma süresi 1,20 → 0,686 s, kritik reaktörünki 0,45 → 0,257 s oldu. Kozmetikler savaş gücü vermez.

Ücretsiz pilot kampanyada 300/300 bölümü geçti. İlk geçişten sonra 85 bölümün yıldız hedefi tekrar oynandı ve 900/900 yıldız elde edildi. İlk savaş 122 kredi getirdi, yörünge kalkanı 100 krediye alındı. İlk kalıcı yükseltme bölüm 2 sonunda mümkün oldu. Aynı harcama rotası Gatling’i bölüm 12 sonunda 190 krediye, Railgun’ı bölüm 73 sonunda 520 krediye aldı. Rota, harcamalar ve tekrarlar `qa/campaign-routes.json` içindedir. İnsan oyuncuların tamamlanma oranı henüz ölçülmedi.

Tüm medya `C:\Dev\geri-gonder\build\release\1.0.0-build14\media` altındadır.

| Dosya | İçerik |
|---|---|
| `hangar.png`, `hangar-android.mp4` | Gerçek Hangar ekranları ve Android’de üç sekme arasında gezinme |
| `weapons.mp4`, `evolutions.mp4` | Aynı tohumlu gerçek savaşta 10 temel silah ve 10 evrim. Her çekim 30 FPS’de 150 kare, gerçek ateş ve en az üç ana salvo içerir. |
| `weapons-sheet.jpg`, `evolutions-sheet.jpg` | Hızlı görsel karşılaştırma. Tekil MP4, PNG ve ateş ölçümleri aynı klasördedir. |
| `resume-android.mp4` | Android’de duraklatma ve geri sayım. Odak kaybı dizisi ayrıca `qa/countdown-summary.png` içindedir. |

## Platform ve performans kanıtları

- **Windows x64** — Son EXE açıldı. Godot 4.7.2, OpenGL Compatibility ve NVIDIA GeForce RTX 3050 6GB Laptop GPU çalışma günlüğüne yazıldı.
- **Android 16 emülatörü** — Geri hareketi öncesi, ilk geri sonrası ve ikinci geri sonrası ön plan uygulaması sırasıyla oyun, oyun ve sistem başlatıcısıydı. Market’te dokunmayla ilk ve son görünüme ulaşıldı. Kart üzerinde sürüklemede istenmeyen önizleme açılmadı. Son görünümün önizlemesinden dönüşte liste konumu korundu. Android yazı ölçeği %150 ile üç Hangar sekmesi görüntülendi. Şeritte sürükleme ve kesilen sayım ekran kaydına alındı.
- **Kare süresi** — Oynanış adayı `055f97f` üzerinde, aynı savaş ve çizim koduyla ölçüldü. AVD `GeriGonder_P6_16k`, ranchu, 1080 × 2400, GL Compatibility, NVIDIA RTX 3050 üzerinden Android Emulator OpenGL ES Translator. Standart kalitede normal savaşın üç SurfaceFlinger örneği, her biri 126 sunum, sırasıyla **59,52 / 58,45 / 59,81 FPS** ve **29,89 / 30,90 / 27,51 ms p95** verdi. Süreç PSS değeri 322.759 KiB idi.
- **Yoğun savaş** — 60 fizik adımı ısınma, ardından 360 adım ve aktif ateş. Üretim sınırındaki 30 düşman sürekli korundu. 41 salvo, 338 render karesi, 6,005 s, **56,28 FPS**, kare p50 **17,133 ms**, p95 **21,704 ms**, fizik p95 **0,594 ms**. Araştırma yükünde 60/100/150 düşmanda sırasıyla 51,77/44,89/33,45 FPS gözlendi. Sürekli 60 FPS hedefi emülatörde sağlanmadı. Fiziksel Android ve iPhone 12’de başparmak ergonomisi, kare süreleri ve kesintiler açık kabul kalemleridir.
- **iOS** — Standart macos-26 ARM64, Xcode 26.6 (17F113), minimum iOS 16.0. Build 16 Simulator ve imzasız arm64 cihaz ürünlerinde StoreKit, GoogleMobileAds, UMP, FirebaseAuth, GoogleSignIn ve iki dil doğrulandı. İlk çalıştırmada imzasız cihaz ürünü geçti, Simulator için Godot 4.7.2 içe aktarımı SIGSEGV ile durdu. Aynı commit üzerinde tek kontrollü tekrarda iki ürün de geçti. Ticari SDK’lı doğrulama ürünü kendi doğrulama bundle kimliğini kullanır. Dağıtım IPA’sında canlı reklam ve yeni ödeme kapalıdır. [Simulator ve cihaz doğrulaması](https://github.com/ilker-Akbal/VOLLEYWAKE/actions/runs/46197597814)
- **TestFlight** — App Store Connect, iş başında 16 numarasının boş olduğunu bildirdi. Xcode arşivi, ilk taraf ve SDK gizlilik denetimi, imzalı IPA ve Apple’a yükleme geçti. Son işlem sorgusu **VALID** döndürdü. İmzalı paket SHA-256’sı yukarıdaki tablodadır. App Store yayın başvurusu veya dış tester daveti gönderilmedi. Fiziksel iPhone 12’de önceki oyun/satın alma denemesi build 13’e aittir. [Build 16 yüklemesi](https://github.com/ilker-Akbal/VOLLEYWAKE/actions/runs/46197211327) · [Build 15](https://github.com/ilker-Akbal/VOLLEYWAKE/actions/runs/46196229638) · [Build 14](https://github.com/ilker-Akbal/VOLLEYWAKE/actions/runs/46194673221)
- **İmza** — Güncel dağıtım profilinin CMS zinciri, Sign in with Apple yetkisi, takım, paket, 28 Kasım 2027 17.31 UTC bitişi ve distribution.cer eşleşmesi denetlendi. Yeni profil Secret’ı yazıldı, Firebase plist’i ve ticari hizmet ayarları iki ayrı Secret olarak eklendi. Diğer yedi mevcut imzalama Secret’ı korundu. Xcode arşivi çıktısındaki kod imzasının yetkileri Apple’ın XML seçeneğiyle okunup IPA’da tekrar karşılaştırıldı. [Apple imza belgesi](https://developer.apple.com/documentation/technotes/tn3125-inside-code-signing-provisioning-profiles)

## Firebase, satın alma ve reklam

- `volleywake`, `(default)`, `europe-west1`. Firebase yönetim API’si iki Android sertifika izini ve doğru projeyi, Cloud Billing API faturalandırmanın kapalı olduğunu doğruladı. Güncel `google-services (1).json` dosyasındaki tip 1 istemci paket ve APK imzasına, tip 3 istemci web OAuth ID’sine karşı kontrol edildi. iOS plist'inde Google dönüş şeması imzalı paketle karşılaştırıldı.
- Android test sertifikası SHA-1 `42:55:46:D7:39:01:7A:44:56:E3:A5:7D:62:A4:93:4E:0A:41:31:2E`. SHA-256 `28:BF:E5:18:86:7A:60:89:AC:08:3F:0C:72:71:7D:86:78:47:86:1A:D7:10:CF:C0:E2:9C:CC:10:E3:75:E0:E9`. Gelecek Play App Signing sertifikası ayrı kaydedilmelidir.
- Mevcut canlı kurallar önce okundu ve yedeklendi. İki kimlikle emülatör testleri geçtikten sonra yalnız `firestore:rules` yayımlandı. Sahip kendi kariyerini okuyup yazabilir. Listeleme, başka bir UID, cüzdan, makbuz ve ücretli hak değişiklikleri reddedilir. Sürüm önkoşulu aynı anda yazan cihazların ilerlemesini korur. Silme eski tokenın yedeği geri getirmesini engeller. Canlı projede iki geçici misafirle erişim, çakışma ve silme tekrar doğrulandı. [Firestore kuralları](../cloud/firestore.rules)
- Gerçek Android APK’sı Android 16 emülatöründe Firebase Anonymous Auth ile hesap açtı, kariyer yedeğini Firestore’a yazdı ve aynı UID ile yeniden açıldı. Silme, Auth kullanıcısını ve kariyer içeriğini kaldırdı. Cihazda 38 kristal ve 5 sahiplik korundu. Google kimlik seçici ile Apple’ın tarayıcı girişi açıldı, iptal edilince oyun geri geldi. Gerçek kişisel Google/Apple hesaplarıyla yetkilendirme ve telefonlar arası geri yükleme fiziksel kabul bekliyor. Ayrı Auth emülatörü testinde her iki sağlayıcı misafir UID’sine bağlandı ve yeni oturumda aynı ilerleme geri geldi.
- Kariyer yedeği yıldız, ücretsiz donanım ve kalıcı geliştirmeleri içerir. Para ve satın alma defteri ayrı kalır. StoreKit doğrulanmış kalıcı ürün ve iptalleri okuyabilir. Android’de aynı işlemi Google imzasıyla doğrulamak için Play lisans açık anahtarı gereklidir. Mevcut kayıt, karma bakiyeyle harcama, yinelenen işlem ve sandbox cüzdanı sınandı. Tüketilmiş kristaller için yeni cihazda kalan bakiyeyi kanıtlayan güvenilir işlem hizmeti henüz yoktur. Yeni satış kapalıdır ve Market’te gerekçesi görünür. [Ücretsiz hizmet ve geri yükleme sınırları](ACCOUNTS_RELEASE_TR.md)
- İki platformun gerçek AdMob kimlikleri dış yapılandırmada bulunur, ücretli canlı gösterim kapalıdır. İsteğe bağlı ödül dört kristaldir. Savaşta banner kapalı, tam ekranlar arasında alt sınır 120 saniyedir. Android ve iOS native ödül sıraları, yinelenen callback ve erken kapanış sınandı. Emülatörün resmî test banner’ına tıklanmadı. UMP yayını ve AdMob hesap/ödeme adımları açık.
- `app-ads.txt` doğru tek satır ve HTTP 200 ile alan adı kökünde doğrulandı. Ayrı site deposunun dört dosyalık güncellemesi b108044 ile yayınlandı. Gizlilik, destek ve silme sayfaları iki dilde HTTP 200 verdi. İletişim info@emirhankeser.com.tr. [Satıcı dosyası](https://ilker-akbal.github.io/app-ads.txt) · [Gizlilik](https://ilker-akbal.github.io/volleywake-website/privacy/) · [Destek](https://ilker-akbal.github.io/volleywake-website/support/) · [Hesap silme](https://ilker-akbal.github.io/volleywake-website/delete-account/)
- Standart GitHub runner’ları kullanıldı. Dahil kullanım ekranı 12,00 USD içinden 1,49 USD kullanım ve 0 USD fatura gösterdi. Sonraki çalıştırmalardan önce hesaplanan üst sınır kalan tutarın altındaydı. Firebase projesi Spark’ta kaldı.

## Kabul sonuçları

| Test | Sonuç |
|---|---|
| Oyun ve kayıt | 156 yayın öncesi, 661 istasyon, 30 düşman AI, 185 Faz 10, 1.241 kariyer, 193 premium, 56 Market, 23 reklam denetimi geçti. Kesinti ve çakışan kayıtlar toparlandı. |
| Uzun çalışma | Kariyer, Endless ve Boss Rush için üç adet birer saatlik simülasyon, ayrıca iki birer saatlik bellek senaryosu geçti. |
| Dil ve ekranlar | 591 iki dilli dizge, 56 ekran/durum, 2.478 headless ve 2.504 görüntülü kontrol geçti. Hesap yardım metninin mobil kartın dışına taşması giderildi. |
| Dış hizmetler | 13 Node emülatör testi, iki cihaz profiliyle çalışan Godot Firestore testi, canlı Spark erişim denetimleri ve Android native misafir döngüsü geçti. |
| Paket ve araçlar | 67 Python ve 9 pazarlama testi, APK imza/hiza ve AAB split denetimleri, Windows açılışı, iOS imzalı arşiv ve TestFlight yüklemesi geçti. |

Android emülatöründe eski DNS ayarları dış ağa erişemedi. Çevrimdışı oyun sürdü. Son testte ayrı, geçici bir AVD’de çalışan DNS ile gerçek Firebase hesabı ve yedeği kullanıldı. Fiziksel cihazlarda yapılacak son kabul, iPhone 12’de son TestFlight paketiyle Google/Apple oturumu, yüklenebilir kalıcı ürünün sandbox restore’u, çevrimdışı başparmak kontrolü ve bir fiziksel Android’de aynı akışlarla kare sürelerini kapsar. Canlı satış için Play ve Apple mağaza doğrulama yetkileri, uygun ücretsiz doğrulayıcı ve gerçek bildirim kabulü gerekir. Yayıncı imzalı Android mağaza AAB’si nihai anahtarı bekliyor. [Gizlilik envanteri](PRIVACY_DATA_INVENTORY.md) · [Mağaza beyanları](STORE_PRIVACY_MATRIX.md)

Ölçüm ve görüntüler teslim klasöründeki `qa` ve `media` dizinlerindedir. Kaynak deposu ikili paket ve oyuncu verisi içermez.
