# VOLLEYWAKE ödeme doğrulama servisi

Faz 8B için güncel komutlar, ortamlar ve kurtarma kuralları [dağıtım rehberinde](PRODUCTION_DEPLOYMENT.md) ve [geri yükleme rehberinde](BACKUP_RESTORE.md) yer alır. Aşağıdaki Faz 8A uygulama kaydı tarihsel teslimi gösterir.


Python ve SQLite tek süreçli bir HTTP servisi ve aynı veri tabanını kullanan uzlaştırma komutuyla çalışır. Katalog hem Godot hem de sunucu tarafından `resources/store/products.json` üzerinden okunur. Harcama tutarı `economy.tres` içindeki güncel kozmetik fiyatından gelir. 0.7.0 paketlerinde gerçek ödeme kapalıdır.

## Yerelde çalıştırma

Proje kökünde Python 3.10+ ve tercihen ayrı bir sanal ortam kullanın. Temiz Python 3.12 ortamında cryptography 50.0.2 ve google-auth 2.63.1 ile servis testleri geçti. Testler geçici bir SQLite veritabanı, test anahtarı ve ayrı bir platform çifti oluşturur. Sunucunun varsayılan çevrimdışı adaptörü hiçbir makbuzu kabul etmez.

```powershell
python -m pip install -r backend/requirements.txt
python -B -m unittest discover -s tests -p test_commerce.py -v
python -m backend.server init
python -m backend.server serve
```

`init` RSA imza ve outbox şifreleme anahtarlarını Git dışında `build/phase-8a/verifier` altında bir kez üretir. `serve` yalnız 127.0.0.1:8765 üzerinde dinler. Yeniden başlatmada aynı veri dizinini kullanın. İmza anahtarı, SQLite ve şifreleme anahtarı aynı erişim ve yedekleme sınırında kalır. Mobil istemciye yalnız açık anahtar ve HTTPS origin girer. Gerçek lisans denemesi, önceden yetkilendirilmiş Android Publisher uygulama kimlik bilgileri (ADC), yayıncı kontrollü HTTPS, trafik sınırı ve lisans testçisi gerektirir. Bu çalışmada hesap, anahtar veya barındırma satın alınmadı.

## Kimlik ve istemci sözleşmesi

Bütün uçlar JSON POST kabul eder. `/v1/create` cihaza türetilmiş özetle rastgele hesap, 256 bit kurtarma sırrı ve ayrı oturum üretir. `/v1/recover` saklanan kurtarma sırrını doğrular ve yeni cihaza ayrı oturum verir. Oyuncu kodunu sakladığını onayladığında `/v1/confirm-backup` cüzdanı ödeme için hazırlar. Kurtarma da sahipliği kanıtlar. Konuk oyun hesap istemez. Cihaz belirteci tek başına cüzdanı geri getirmez.

Diğer uçlar `Authorization: Bearer` gerektirir. `wallet` sunucu bakiyesini ve hakları, `verify` belirteç ve ürünün doğrulama sonucunu, `spend` işlem anahtarı ile kalıcı kozmetik sahipliğini döndürür. `delete-access` hesabın açık kimlik onayıyla oturumları ve kurtarmayı siler. İstemci ödeme akışına sunucunun 64 onaltılık karakterli hesap referansını verir. Sunucu Google’ın bildirdiği obfuscatedExternalAccountId, ürün, sabit paket yolu, PURCHASED durumu, tek birim ve lisans testi bağlamını doğrular. Platform kodu bu sürümde yalnız test satın alımlarını kabul eder. Çoklu miktar ve karma sepet kapalıdır. [Google Play güvenlik uygulamaları](https://developer.android.com/google/play/billing/security) · [ProductPurchaseV2](https://developers.google.com/android-publisher/api-ref/rest/v3/purchases.productsv2)

## Ödeme, yarış ve iade

- SQLite WAL ve BEGIN IMMEDIATE ile her belirteç özeti için tek kayıt, tek yetkili hesap, net kristal kredisi ve kalıcı hak oluşur. Starter kostümü ve izi aynı işlemin görünümüdür. İkinci restore aynı 250 kristali tekrar vermez.
- Ürün sahipliği ve artık bakiye yazıldıktan sonra tüketilebilir ürün için consume, kalıcı ürün için acknowledge çağrılır. Bu ağ çağrısı veri tabanı kilidinin dışında yapılır. Başarı yanıtı kaybolursa Google’ın sonlandırma durumu yeniden okunur. Başarısız sonlandırma şifreli belirteciyle Granted durumunda kalır.
- Lisans ortamında ayrı bir süreçte `python -m backend.server worker --platform play-license` çalıştırılır. Dakikada bir bekleyen işlemleri yeniden dener, Voided Purchases sayfalarını okuyup kalıcı imleci ilerletir. Google satın alma PURCHASED olduğunda başlayan üç günlük onay penceresini uygular. Dağıtımda outbox yaşı, hata ve imleç gecikmesi izlenmelidir. 28 günü aşan kopukluk açık hata verir ve operatör mutabakatı ister. [Tek seferlik ürün yaşam döngüsü](https://developer.android.com/google/play/billing/lifecycle/one-time) · [Voided Purchases API](https://developers.google.com/android-publisher/api-ref/rest/v3/purchases.voidedpurchases/list)
- İade henüz doğrulanmamış işleme önce ulaşırsa belirteç özeti saklanır. Sonradan grant verilmez. İade tekrarı ek borç oluşturmaz. Kalıcı hak ve Starter aksesuarları kalkar. Harcanmış ücretli kristalin iadesi sunucu bakiyesini eksiye indirebilir. Sonraki krediler bu tutarı kapatır. Kazanılan çevrimdışı kristal ve dürüst oynanış ödülleri etkilenmez.
- Hangar önce yeterli kazanılmış bakiye kullanır. Yetersizse ve ücretli bakiye tam fiyatı karşılıyorsa açıkça ücretli harcama sunar. Tek alım tek bakiyeden yapılır. Sunucu item + sahip için benzersizlik ve aynı istek için aynı ürün şartını uygular. İki cihaz aynı kristali harcayamaz. Modlar çevrimdışı çalışır, kazanılmış bakiye önceki yerel profilde kalır. Satın alınmış bakiye zamanla silinmez.
- Sunucu paketi, hesap, cihaz, revizyon, net bakiye, sahip olunan ürün ve hakları RSA/SHA-256 ile imzalar. İstemci kesin origin ve derleme açık anahtarıyla imzayı doğrular. Bilinen revizyondan eski anlık görüntüyü reddeder. Ağ hatası son onaylı hakkı kaldırmaz. Çevrimdışı önbellek harcama yetkisi taşımaz. İade bilgisi sonraki başarılı senkronizasyonda uygulanır.

## Veri ve işletme sınırları

Sunucu kurtarma/oturum sırlarının ve kalıcı işlem referanslarının yalnız özetini tutar. Ham Play belirteci yalnız sonlandırma beklenirken şifrelidir. Başarı veya iade şifreli kopyayı siler. Günlükler istek gövdesi, IP veya satın alma belirteçlerini yazmaz. Erişimi silme kaydedilmiş mutabakatı ve iadeyi saklar. Halka açık hizmete geçmeden operasyonel yedek, kurtarma, yetki iptali, destek kanalı, bölgeye göre mali kayıt saklama/silme süreleri ve izleme tamamlanmalıdır. Yerel geliştirme örneği gerçek para hizmeti olarak dağıtılmadı.
