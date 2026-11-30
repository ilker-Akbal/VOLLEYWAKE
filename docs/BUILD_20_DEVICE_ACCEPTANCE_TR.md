# VOLLEYWAKE 1.0.0 için iPhone 12 kabulü

## Build 19 cihaz sonucu

Yayıncı iPhone 12’de 100 Sandbox kristali alıp yeniden açtı ve tek teslimi doğruladı. Remove Ads geri yükleme, uçak modunda savaş ve yerel kaydın yeniden açılması geçti. Apple ve Google sağlayıcı pencerelerinin açıldığını, girişlerin başarıyla tamamlanmadığını bildirdi. Misafir girişi de başarısız bildirildi. Cihaz hata kodu henüz yok. Ödüllü reklam doğrulanamadı. Test sırasında Remove Ads etkindi ve izin ekranı gözlenmedi.

İmzalı IPA’da reklam kodu etkin. AdMob uygulama kimliği ve üç ayrı iOS birimi yayıncı ayarlarıyla eşleşti. Google Mobile Ads 13.13.0 ve UMP 3.1.0 pakette. `VolleyUsesTracking=false`. Uygulama ATT izni istemiyor. UMP’nin ekran göstermesi, bölgeye ve var olan izin durumuna bağlı. AdMob’un canlı talep ve mağaza inceleme durumu bu cihaz gözleminden belirlenemiyor.

Firebase iOS istemcisi, uygulamanın bundle kimliği, geri dönüş URL şeması, Godot’un URL temsilcileri ve imzalı çalıştırılabilirin Sign in with Apple yetkisi denetlendi. Projedeki Apple ve Google sağlayıcıları ile anonim oturum etkin. IPA’nın Firebase yapılandırmasıyla açılan geçici misafir için kayıt, kimlik sorgusu ve belirteç yenileme HTTP 200 verdi. UID aynı kaldı, test hesabı silindi. Bu deneme sunucu yolunu doğruluyor. Fiziksel telefondaki sağlayıcı dönüşünün sonucunu ölçmüyor.

## Kaynakta bulunan sorunlar

- Firebase, sağlayıcı bağlamayı tamamladıktan sonra ek bir ağ isteği zorunluydu. Bağlantı bu sırada kesilirse oyun, başarılı bağlamayı hata olarak sunabiliyordu. Yeni kod Firebase’in doğruladığı sağlayıcı kaydını kullanıyor ve yalnız eksikse yeniden istiyor. Giriş sonucu için aynı UID ve doğru sağlayıcı şartları sürüyor.
- Satın alma ve yedek aynı anda misafir isteyebiliyordu. Yeni kod Keychain yüklemesinin ilk Firebase bildirimini bekliyor ve aynı anda gelen anonim giriş çağrılarını birleştiriyor. Cüzdanın misafir cevabı açık Apple/Google girişini sonlandıramıyor. Bekleyen kariyer yedeği sırasında dokunulan sağlayıcı, aynı kullanıcı hâlâ açıksa bir kez başlatılıyor. Harcama, makbuz ve başka hesaba bağlı satın alma için mevcut sahiplik denetimleri korunuyor.
- iOS köprüsü ilk UMP cevabında sahne henüz görünür değilse izin formunu atlıyordu. Form artık ön plandaki görünümü bekliyor. SDK başlatma zaman aşımı yeni bir uygun sonuçta reklam yüklemeyi kilitlemiyor.
- Uygun iOS turlarında önceki sürüm, temel tur kazancı dörtten azsa daha düşük reklam ödülü ayırıyordu. Yeni gönüllü iOS ödülü dört kristal. Zaten ayrılmış işlemler kayıtlı tutarını koruyor. Ödeme yalnız SDK’nın hak ediş olayı ve kalıcı işlem kaydıyla bir kez gerçekleşiyor.
- Sonuç ekranı yükleniyor, doluluk yok, ağ hatası ve izin bekleniyor durumlarını ayırıyor. Google’ın iOS reklam alanında kod 1 doluluk yok, 2 ağ, 5 zaman aşımı demektir. Başka hata alanından gelen kod 1 bu şekilde sınıflandırılmıyor. Yerel tanılama yalnız önceden belirlenmiş aşamaları ve sayısal kodları içeriyor. E-posta, UID, yönlendirme URL’si, makbuz ve belirteç yazılmıyor. Kaynakta bulunan hata yolları, build 19’daki belirli iPhone hatasına ancak cihazdan sonuç alındığında bağlanabilir.

## Reklamların bağımsız doğrulaması

iPhone 17 Pro, iOS 26.2 Simulator üzerinde yalnız QA uygulaması Google’ın üç resmî test birimini kullandı. UMP, yayıncının Avrupa mesajını test coğrafyasında gösterdi. XCTest izin seçimini yaptı, SDK `Obtained` ve `canRequestAds=true` döndürdü. Test banner’ı 105 fiziksel piksel ayırdı ve görünür oldu. Geçiş reklamı yüklendi ve sunuldu. Ödüllü reklam yüklendi, sunuldu ve SDK hak ediş geri çağrısını verdi. Oyunun Remove Ads ve çift ödül koruması Godot regresyonunda ayrıca sınandı. Test coğrafyası ile UMP sıfırlama yalnız bu Simulator hedefinde derleniyor. [QA çalışması](https://github.com/ilker-Akbal/VOLLEYWAKE/actions/runs/46481766575) · [Google test reklamları](https://developers.google.com/admob/ios/test-ads)

## iPhone 12’de tekrar kabul

1. TestFlight güncellemesini mevcut uygulamanın üzerine kurun. Açılışta eski kristal bakiyesini, kariyeri ve Remove Ads hakkını kontrol edin.
2. Ayarlar → Hesap ekranındaki başlangıç durumunu okuyun. “Misafir hesabı bağlı” mevcut anonim oturumdur. “Misafir yedeği oluştur” görünüyorsa yalnız bir kez seçin. Bağlı bir misafirde önce Apple, sonra Google sağlayıcısını aynı hesaba bağlayın. Oyunu yeniden açınca bağlı göstergeleri, bakiye ve son yedek tarihini kontrol edin. Mevcut bir sağlayıcı başka hesaba aitse oyunun verdiği uyarıyı kaydedin. Bir hata olursa aşama, ekrandaki kısa kod ve yaklaşık saat yeterlidir.
3. Remove Ads etkinken menüde banner ve doğal bitişlerde geçiş reklamı görünmemeli. İsteğe bağlı reklam, en az ikinci turdan itibaren, temel kazancı olan doğal bir bitişte sunulabilir. İki tam ekran arasında 120 saniye ve 30 dakikada en fazla üç ödül sınırı var. Tek sonuçta tek hak verilir. Reklam gelirse tamamlayın, dört kristalin yalnız bir kez eklendiğini yeniden açarak kontrol edin. “Şu anda gösterilebilecek ödüllü reklam yok” sonucunu ayrı kaydedin.
4. Normal bölgede UMP her açılışta görünmez. Gizlilik seçenekleri gereken bölgede Ayarlar → Hakkında bölümünü kontrol edin. ATT bu yayın yapılandırmasında kapalıdır. Uçak modunda bir savaş oynayıp yerel kaydı yeniden açın.

Kanıt dizini `build/release/app-review-1.0.0/`. İmzalı paket ayrıntıları `build19-native-services.json`, Firebase denetimleri `auth-provider-configuration.json` ve `signed-ios-firebase-probe.json`, test reklamlarının gerçek geri çağrıları `ios-test-ads.json`, oyun testleri `build20-regressions/results.json` içindedir.
