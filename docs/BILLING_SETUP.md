# VOLLEYWAKE 1.0.0 satın alma akışı

Build 14 ile isteğe bağlı hesap ve mağaza sunucu doğrulaması eklendi. Yeni yayın kurulumu, yerel eski işlemlerin kapsamı ve anonim restore için [hesap kılavuzunu](ACCOUNTS_RELEASE_TR.md) kullanın. Aşağıdaki sunucusuz paket bilgileri build 13 ile ilgilidir.

Oyuncu oyuna doğrudan girer. Ödeme ekranını ve bölgesel fiyatı Android’de Google Play, iOS kaynağında StoreKit 2 sağlar. Teslim edilen paketlerde tahsilat kapalıdır. Kurulum için yayıncıya ait bir web hizmeti gerekmez.

| Ürün | Mağaza türü | Teslim |
| --- | --- | --- |
| `crystals_100`, `crystals_550`, `crystals_1200`, `crystals_2500`, `crystals_5500`, `crystals_12000` | Tüketilebilir | Kimlikteki kristal miktarı × doğrulanmış adet |
| `remove_ads` | Kalıcı | Alt banner ve geçiş reklamlarını kaldırır. İsteğe bağlı ödüllü reklam sürer. |
| `starter_pack` | Kalıcı | Fırlatma Uçurtması ve Çifte Flama |

Yeni kurulumda kalıcı bir paketin önceki 250 kristal hibesinin harcanıp harcanmadığı saptanamaz. Aday katalog ilk alımda ve geri yüklemede iki kozmetiği teslim eder. Canlı satış geçmişi yoktur. Paket içeriğinin mağaza metnini ve satış fiyatını yayıncı onaylar. Diğer paket miktarları ve Hangar fiyatları korunur.

## Android

Proje içindeki `VolleyPlayBilling` köprüsü Google Maven Billing Library 9.1.0 kullanır. Bağlantı kurulduğunda sekiz INAPP ürün ve sahip olunan işlemler sorgulanır. Arayüz yalnız geçerli yerelleştirilmiş fiyat, para birimi ve satın alma seçeneği dönen ürünü satışa açabilir. Dokunulduğunda aynı seçenek ve fiyat yeniden sorgulanır. Oyuncu ödemeyi Play ekranında tamamlar. [Google Play entegrasyonu](https://developer.android.com/google/play/billing/integrate)

Köprü satın alma durumunu, paket kimliğini, tek ürün ve miktarı denetler. Play Console’un **bu uygulamaya ait** Base64 RSA açık anahtarıyla `Purchase.getOriginalJson()` baytlarının `getSignature()` imzasını denetler. İmzalı satın alınmış durum, bekleyen durumdan ayrılır. Token yalnız native bellekte kalır. Godot’a platformla ad alanı ayrılmış SHA-256 özeti geçer. İmza hatası, eksik anahtar, iptal veya bekleyen ödeme yeni içerik üretmez. [Purchase API](https://developer.android.com/reference/com/android/billingclient/api/Purchase) · [Play lisans anahtarı](https://developer.android.com/google/play/licensing/client-side-verification)

`ProfileStore` kilidi altında işlem özeti, ürün, miktar, verilen kristal/kozmetik, hak ve sonlandırma durumu aynı profil neslinde yazılır. Geçici dosya, atomik yeniden adlandırma ve doğrulanan ikinci kopya kullanılır. Tüketilebilir teslimde `consumeAsync`, kalıcı teslimde `acknowledgePurchase` çağrılır. Önceden onaylı işlem tekrar onay gerektirmez. Bekleyen işlem satın alınmış duruma geçtiğinde Google’ın üç günlük onay süresi başlar. Uygulama bu sürede açılamazsa Google otomatik iade yapabilir. Lisans testleri hızlandırılmıştır. [Satın alma yaşam döngüsü](https://developer.android.com/google/play/billing/integrate) · [Lisans testi](https://developer.android.com/google/play/billing/test)

Ön plana dönüş, yeniden bağlantı, oyuncunun geri yükleme düğmesi ve geri çekilmeli yeniden deneme satın alımları uzlaştırır. İşlenmiş token tekrar kristal vermez. Sonlandırma yanıtı kaybolmuş ve işlem artık mağaza sorgusunda görünmüyorsa defter sonucu belirsiz olarak kaydeder. Yeniden bildirildiğinde tekrar denenir. Başarılı teslim ve harcama cihazda süresizdir.

## Geri yükleme, iadeler ve kayıt güvenliği

Aynı mağaza hesabında kalıcı ürün yeniden açılır. Tüketilmiş paket bakiyesi ve hangi kozmetiğe harcandığı yeni kurulumda, cihaz değişiminde ve platformlar arasında geri getirilemeyebilir. Market, ödeme düğmesinden önce ve Satın Alımlar sekmesinde bunu bildirir. Kazanılmış ve ücretli kristaller ayrı izlenir. Çevrimdışı harcamada önce yeterli kazanılmış bakiye, aksi durumda yeterli ücretli bakiye kullanılır.

İmzalı iptal/geri alma bildirimi ilgili işlemi geçersiz kılar. StoreKit imzalı geri alma bilgisini sağlar. Play genellikle iade edilmiş kalıcı ürünü sahiplik listesinden çıkarır. Hatasız, doğrulanmış ağdaki tam sahiplik sorgusu ile fiyatı doğrulanmış ürünün eksikliği kaydedilir. En az 24 saat arayla iki böyle gözlem yerel hakkı askıya alır. Geçerli işlem tekrar görülürse anında açılır. Boş tek yanıt veya çevrimdışı bekleme hak kaybına yol açmaz. Mağaza hesabı değişikliği de listeyi etkileyebilir. Android’de tüketilmiş paket iadeleri istemciye güvenilir biçimde bildirilmez.

**Cihazdaki imza denetimi ve yerel defter, sunucu doğrulamasıyla eşdeğer güvenlik sağlamaz.** Yerel dosyalar, saat ve uygulama kodu cihaz sahibinin denetimindedir. Profildeki SHA-256 yanlışlıkla oluşan bozulmayı saptar. Yedekle birlikte tüm satın alma kayıtları kaybedilirse eldeki satın alma işareti, tüketilebilir hibeleri durdurur. Kalıcı haklar yine mağazadan doğrulanabilir. Android Keystore ve iOS Keychain cihaz içi gizlileri koruyabilir. Bu sürüm hesap sırrı veya kalıcı ham token tutmaz. Aynı açık tüketilebilir işlemi iki cihaz eşzamanlı alırsa cihazlar arasındaki ikinci hibeyi engelleyen ortak bir kayıt yoktur. Bu depolar tek başına cihazlar arası harcama geçmişi veya geri yüklenebilir tüketilebilir bakiye sağlamaz. [Google’ın güvenlik modeli](https://developer.android.com/google/play/billing/security)

Android yayın ve lisans ayarları ile Apple doğrulama adımları ayrı rehberlerdedir. [Play Console](PLAY_CONSOLE_SETUP.md) · [Android paketleri](ANDROID_RELEASE_GUIDE.md) · [StoreKit 2](IOS_BUILD_GUIDE.md)
