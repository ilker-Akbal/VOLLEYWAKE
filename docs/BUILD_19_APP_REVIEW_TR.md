# VOLLEYWAKE 1.0.0 (19) için App Review kabul kaydı

30 Kasım 2026. App Store Connect uygulaması `6840165728`, paket kimliği `com.gerigonder.arcade`. Apple’ın 1.0.0 sürüm kaydı `503f4aef-b5f0-419c-b963-84feb4f3518a`.

## Apple ve satın alma

- İmzalı build 18’de `VolleySandboxCheckoutOnly=true` doğrulandı. Build 19’un dağıtım arşivi ve dışa aktarılan IPA’nın imzası CI’da denetlendi. Apple build 19’u işledi. Durumu `VALID`, iç TestFlight durumu `IN_BETA_TESTING`. App Store sürümünün seçili build’i `7f035f71-3f90-4d74-978b-559ebeb50609` (19). IPA’nın SHA-256 özeti `760c8554ed5b60987f1fe7ceb2d82f73750d780f838003139b37460ecfead66b`. [İmzalama ve yükleme çalışması](https://github.com/ilker-Akbal/VOLLEYWAKE/actions/runs/46471169436)
- Build 19’da `VolleySandboxCheckoutOnly=false` ve `VolleyCloudTransactionsEnabled=true`. StoreKit mağaza ekranını açmadan önce imzalı `AppTransaction` ile bundle ve ortamı kontrol eder. Ortamın güncel sunucu onayıyla eşleşmesi ve aynı Firebase hesabının açık olması gerekir. Sandbox ve üretim cüzdanları ayrı kalır. 19’un imzalı IPA’sındaki 20 gizlilik manifesti 18 ile eşleşti. Her iki sürümün cihaz aileleri iPhone ve iPad’dir.
- Free Worker’a geçici bir Firebase hesabıyla gönderilen gerçek senkronizasyon istekleri iki ortamda da HTTP 200 aldı. Sunucu Sandbox’ta checkout’a izin verdi, üretimde kapalı döndü. Apple imzalı Sandbox TEST bildirimi HTTP 200 aldı. Test hesabı silindi. Üretim bildirim doğrulaması, yayın sonrası işlem olarak duruyor.
- App Store Connect’te `2026 Emirhan Keser`, manuel yayın, en-US ve tr yerelleştirmeleri doğrulandı. 175 bölgenin 174’ü etkin, CHN kapalı. İnceleme iletişim alanları dolu, demo hesabı gerekmiyor. Sekiz IAP `READY_TO_SUBMIT`. Sekiz inceleme görselinin her biri `COMPLETE`, 1206 × 2622 piksel. Apple kaynak dosyası özetleri yerel inceleme PNG’lerinin sekiziyle de eşleşti.
- Apple yüklemesinde 90725 kodlu, Nisan 2027’de yürürlüğe girecek iOS 27 SDK şartı hakkında uyarı var. Build 19 geçerli olarak işlendi.

## İçerik hakları ve veri işleme

Çekirdek ve gemi görselleri, arena katmanları, mermi ve isabet atlasları, müzik ve efektlerin proje kaynakları gözden geçirildi. Oyunun üç yazı tipi Barlow, Barlow Condensed ve Space Mono için OFL metinleri imzalı uygulamanın Godot paketinde bulunuyor. Google Sign-In ayrıca Roboto Bold içeriyor. Fontun dosya içi lisans kaydı Apache 2.0 ve Google 2014 telifini bildiriyor. Ağ üzerinden üçüncü taraf reklam kreatifleri gösterilebiliyor. Hesap sahibinin açık onayıyla Apple’daki `USES_THIRD_PARTY_CONTENT` seçimi kaydedildi ve API’den geri okundu. [Kaynaklar ve yazı tipi lisansları](../assets/fonts/SOURCES.md)

`VolleyUsesTracking=false`, ATT kullanım açıklaması yok. GMA Device ID alanını bildiriyor. UMP ve Firebase’e ek olarak Google Sign-In manifesti de incelendi. Amaç, bağlantı ve takip alanlarını değerlendirmek için arşivdeki SDK beyanları ve gerçek reklam köprüsü ayrı incelendi. [Veri envanteri](PRIVACY_DATA_INVENTORY.md)

## Kabul kanıtları

Windows Godot 4.7.2’de yalıtılmış profillerle mağaza akışında 56, reklam yerleşiminde 23, yayın öncesi işlevlerde 164, cihaz regresyonlarında 189 ve dil/ekran doğrulamasında 2495 kontrol geçti. 300 karşılaşmanın 300’ü geçildi ve 900 yıldız rotası doğrulandı. Üç modun uzun simülasyonları geçti. 13 odaklı Python/Godot testi, imzalama girdilerini, ortam ayrımını ve kesilen işlemin çift teslim edilmemesini kapsıyor. Bu kayıtlar fiziksel iPhone kabulünden ayrıdır.

Yerel kanıt dizini `build/release/app-review-1.0.0/`. `signed-build19.json`, `selected-build.json`, `live-checkout.json`, `version-baseline.json` ve `regressions/results.json` ilgili Apple, sunucu ve yerel test sonuçlarını saklar. `VOLLEYWAKE-1.0.0-19.ipa` Apple’a gönderilen dosyadır.

## Mağaza beyanlarının durumu

App Store Connect’te 1.0.0 sürümü için build 19 seçili ve yayın türü `MANUAL`. 30 Kasım tarihli API okumasında sürüm `PREPARE_FOR_SUBMISSION` durumundaydı. İç test grubu ayrıca build 20’ye erişebiliyor. [Build 20 ve fiziksel cihaz kabulü](BUILD_20_DEVICE_ACCEPTANCE_TR.md)

App Privacy panelinde imzalı SDK’larla eşleşen 15 veri türü var. On dördünün amaç ve bağlantı yanıtları kayıtlı. Son tür olan Device ID için üçüncü taraf reklam, analiz ve kullanıcıyla bağlantı yanıtları forma girildi. Apple son takip sorusuna yanıt verilmeden kaydetmeye izin vermiyor. `Save` ve `Publish` düğmeleri devre dışı. Bu üç seçim henüz Apple’a kaydedilmiş sayılmıyor. Alıcıların kimlik kullanımına ilişkin kanıtlar veri envanterinde, arşivin alan ve amaçları `privacy-manifest-matrix.csv` içinde. [Teknik inceleme](PRIVACY_DATA_INVENTORY.md) · [App Privacy paneli](https://appstoreconnect.apple.com/apps/6840165728/distribution/privacy)

Apple Business panelinde Free Apps Agreement ve Paid Apps Agreement etkin. AB için `Complete Compliance Requirements` bildirimi açık. Emirhan Keser’in kendi trader/non-trader statüsünü bildirmesi ve Apple isterse doğrulama belgelerini sunması gerekiyor. [Apple Business](https://appstoreconnect.apple.com/business)

## Mağaza galerileri

Apple altı ekran görüntüsü setinde 18 dosyayı işledi. Türkçe ve İngilizce mağazalarda her cihazda savaş, hangar ve kariyer haritası yer alıyor. iOS 26.2 Simulator çekimleri iPhone 17 Pro’da 1206 × 2622, iPhone 17 Pro Max’te 1320 × 2868 ve iPad Pro 13 inç (M5) üzerinde 2064 × 2752 pikseldir. İngilizce iPad’de oyun üstüne gelen sistem bildirimi görsel kontrolde tespit edildi. Temiz çekimler iPad Simulator’da tekrar alındı. Tam opak alfa kaldırıldı, RGB pikselleri kaynak görüntüyle karşılaştırıldı. Apple’dan geri okunan her görselin boyutları ve MD5 özeti teslim dosyasıyla eşleşti. İki yerelleştirmenin mağaza metni özetleri başlangıçtaki değerlerle eşleşti. [Üç cihaz ailesinin çekimleri](https://github.com/ilker-Akbal/VOLLEYWAKE/actions/runs/46475965348) · [İngilizce iPad çekimleri](https://github.com/ilker-Akbal/VOLLEYWAKE/actions/runs/46477954838)

Galeri teslimi `build/release/app-review-1.0.0/VOLLEYWAKE-1.0.0-Store-Gallery.zip`. `gallery/manifest.json` kaynak koşuları ve dosya özetlerini, `apple-gallery-current.json` işlenmiş Apple kayıtlarını saklar.

## Hesap sahibinin iPhone 12 kabulü

30 Kasım 2026 tarihli build 19 cihaz testinde Sandbox 100 kristal satın alma ve yeniden açılış, Remove Ads geri yükleme, uçak modunda oynanış ve yerel kayıt geçti. Ödüllü reklam doğrulanamadı. Kullanıcı UMP veya ATT ekranı görmedi ve test sırasında Remove Ads etkindi. Apple, Google ve misafir girişleri başarısız bildirildi. Sağlayıcı penceresi açıldı. Cihazdan bir Firebase hata kodu alınmadı. Test sonucu başarısız olduğu ve yayıncı başvuruyu beklettiği için sürüm ve sekiz ürün incelemeye gönderilmedi.
