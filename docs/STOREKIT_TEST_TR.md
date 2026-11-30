# StoreKit 2 kabulü

Köprü sekiz ürünü `Product.products(for:)` ile sorgular, `displayPrice` ve mağazanın para birimini gösterir. `Product.purchase()` öncesi teklif yenilenir. İmzalı `VerificationResult.verified` işleminde uygulama kimliği, ürün türü, ortam ve adet denetlenir. `Transaction.updates` dinlenir. `unfinished`, `currentEntitlements` ve iki kalıcı ürünün son imzalı iade kaydı açılış/dönüşte okunur. Kullanıcının geri yükleme eylemi `AppStore.sync()` çağırır. `finish()` için önce atomik yerel kayıt gerekir. [Apple In-App Purchase](https://developer.apple.com/in-app-purchase/) · [Transaction](https://developer.apple.com/documentation/storekit/transaction)

| Ortam | Nasıl açılır | Kabul kanıtı |
|---|---|---|
| Xcode yerel | Simulator modunda ödemeyi açın. Run → Options içinde VolleyWake.storekit görünür. | Ürünleri ve iki dili deneyin. Xcode StoreKit Transaction Manager ile başarısızlık, bekleme ve iade üretin. Bu şema yalnız test cüzdanını kullanır. |
| Apple Sandbox | Sandbox cihaz derlemesinde Sandbox Apple Account ile giriş yapın. Yerel yapılandırmayı seçmeyin. | Gerçek test ürünleri, yerel fiyat, satın alma, ask-to-buy, restore ve iade. [Sandbox testi](https://developer.apple.com/documentation/storekit/testing-in-app-purchases-with-sandbox) |
| TestFlight / App Review | Yayıncı imzalı Distribution arşivi, Xcode test dosyasız. | Apple imzalı Sandbox işlemi kabul edilmeli, ücretli test bakiyesi production profile geçmemeli. İnceleme için ürünleri ilk uygulama sürümüyle ekleyin. [İnceleme için satın alımları hazırlama](https://developer.apple.com/help/app-review/before-submitting-for-review/configure-in-app-purchases) |
| Mağaza dağıtımı | Aynı Distribution kodu doğrulanmış production işlemini ayrı cüzdanda işler. | Sertifika, imza, mağaza kaydı ve gerçek anlaşmalar yayıncıya aittir. [İnceleme kuralları](https://developer.apple.com/app-store/review/guidelines/) |

1. Her kristal ürününün miktarını kontrol edin. İşlemi teslimden önce ve yerel kayıttan hemen sonra kesip yeniden açın. `unfinished` bildiriminin ve tekrar oynatılan `updates` olayının aynı miktarı iki kez eklemediğini doğrulayın. Kristalin süre sonu yoktur.
2. İki kalıcı ürünü test ortamında alın. Aynı mağaza hesabıyla temiz kuruluma geri yükleyin. Reklam hakkını ve iki kuşanılabilir kozmetiği ayrı ayrı doğrulayın. Yeni cihaza tüketilmiş bakiye taşınması beklenmez.
3. İptal, bekleyen onay, bağlantı yok, fiyat yok, boş geri yükleme ve güncel hak bulunması durumlarında iki dildeki Market mesajlarını kontrol edin. Reklam ve ödeme aynı anda açılmamalıdır.
4. Kalıcı ürünü iade edin. Aktifken imzalı güncelleme ve kapalıyken imzalı son işlem sorgusunun hakkı kaldırdığını görün. Eski bildirim yeniden geldiğinde hak açılmamalıdır.
5. Köprü işlem ortamını Apple’ın doğrulanmış nesnesinden alır. Production profil `user://profile.json`, test kayıtları `user://storekit-sandbox.json` ve `user://storekit-xcode.json` yollarındadır. Eski production kayıtlarının işlem özeti korunur. Test işlem numarasının bu üç ortamda aynı olması ikinci bir production hibesi sağlamamalıdır.

Windows’ta doğrulanan kaynak sözleşmeleri, yerel defter testleri ve Xcode proje kontrolleri rapordadır. Apple imzalı uçtan uca sonuç için cihaz ve Sandbox hesabı gerekir. [Teslim raporu](PHASE_11_RELEASE_REPORT.md)
