# VOLLEYWAKE 0.7.0 · Para kazanma tasarımı

Dört oyun modu çevrimdışı oynanabilir. Ücretsiz savaş kazancı ve kristalle açılan görünümler sürer. Reklamlı Android doğrulama sürümünde banner ile interstitial normal yerleşimlerdir. Rewarded ayrı bir oyuncu kararıdır. Geliştirme kimlikleriyle üretilen görüntülemelerin gerçek geliri sıfırdır.

## Üç reklamın davranışı

| Format | Fırsat ve ekran | Ödül | `remove_ads` etkinse |
| --- | --- | --- | --- |
| Anchored adaptive banner | Ana menü, Hangar, Market ve doğal sonuç ekranı. Gerçek Android alt güvenli alanı. Standart savaşta kapalı. | Yok | Native nesne bırakılır, ayrılan alt alan geri kazanılır. |
| Interstitial | Her üçüncü uygun doğal maç sonunda, ilk sonuç girdisinden önce. İkinci uygun sonuçtan sonra sonraki fırsat için ön yükleme. | Yok | Yükleme ve gösterim durur, sayaç ilerlemez. |
| Rewarded | Uygun doğal sonuçta hazır teklifin üzerinde oyuncunun açık dokunuşu. İlk tur ve hakkı bitmiş makbuz teklif üretmez. | Doğal turun temel miktarı kadar, en fazla 4 kristal. Yalnız gerçek earned callback’iyle. | Seçime bağlı teklif korunur. |

**Uygun maç.** Katılım içeren ve ProfileStore tarafından doğal olarak kaydedilmiş zafer, çekirdeğin düşmesi veya kural süresinin dolması değerlendirilir. Classic’te beş dalgalı normal turun sonu, Endless’ta birbirine bağlı sektörlerin sonunda tek nihai sonuç, Boss Rush’ta serinin tek nihai sonucu, Challenges’da seçili görevin tek nihai sonucu sayılır. Sektör veya boss geçişi ek hak yaratmaz. Bütün ailelerde en az 12 oyun saniyesi gerekir. 12 saniyeden kısa mücadeleler, gönüllü erken ayrılma, öğretici, geliştirici çekimi, oyuncu araştırması ve yinelenen sonuç sayaç dışında kalır.

Üçüncü, altıncı ve devamındaki her üçüncü doğal sonucun geçişi tek fırsattır. Native nesne o anda hazır değilse oyun derhal sonuç düğmelerini açar. Sonradan yüklenen nesne yeni maçta veya başka sayfada gösterilmez. Yükleme hatasından sonra aynı interstitial fırsatı tekrar denenmez. Yüklenmiş interstitial 55 dakikada geçersizleşir. Hazır olmayan banner sıfır yer ayırır. Banner hatasında yeni uygun ekran geçişi ve en az 60 saniye beklenir.

Tam ekran aralığı en az **120 saniye**. Rewarded gösterim rezervasyonları, interstitial rezervasyonu ve profil saat işareti kilitli kayıt içinde karşılaştırılır. Cihaz saatinin geri alınması süreyi kısaltamaz. Kayıt başarıyla yazılmadan reklam açılmaz. Uygulama sunum sırasında kapanırsa rezervasyon güvenli tarafta kalır. Interstitial gösterilen sonuçta ötelenmiş rewarded zinciri başlatılmaz. Rewarded için ayrıca son 30 dakikada en çok üç gösterim ve tur başına tek ödeme korunur. Rıza veya ağ sorunu temel maç ödülünü geri almaz. [Native yerleşim ve UMP](ADMOB_SETUP.md)

Native tam ekran açıldığında ve kapandığında profilin son gösterim zamanı atomik olarak ileri alınır. Uzun süre açık bırakılan bir reklamın ardından da sonraki tam ekran fırsatına en az 120 saniye kalır. Yinelenen kapanış aynı sonuç veya cüzdanı ikinci kez işletmez.

## Market ile bağlantı

`remove_ads` kalıcı üründür. Doğrulanmış satın alma veya hak geri yüklemesi UI’ye ulaştığında normal reklamlar iptal edilir. Önceden doğrulanmış hak ağ hatasında korunur. Kulisteki bir yüklemenin geç cevabı eski ekranı yeniden açamaz. Gerçek platform iade veya iptal bilgisi geldiğinde satın alma sistemi hakkı uzlaştırır. Rewarded seçeneği ürün açıklamasında ayrıca belirtilir.

Altı tüketilebilir paket 100, 550, 1.200, 2.500, 5.500 veya 12.000 kristal içerir. `starter_pack` bir kez 250 kristal ile başlangıç görünümü ve karşı atış izini verir. Yerel profil temel oyun ilerlemesini taşır. Gerçek para karşılığı hakların kaynağı platform doğrulaması ve benzersiz sunucu işlemi kaydıdır. Mağaza arayüzü fiyatı bağlı sağlayıcıdan alır. Gerçek satın alma, canlı doğrulama ve mağaza testleri tamamlanana kadar kapalıdır. Kristal paketleri oyun içi kullanılır. [Kristal ekonomisi](ECONOMY_DESIGN.md) · [Veri ve gizlilik](PRIVACY_DATA_INVENTORY.md)

## Doğrulama ayrımı

Otomatik sağlayıcı araçları sırasız ve yinelenen callback, aralık sınırı, üçüncü maç, kısa mücadele, izin kaybı, satın alım sonrası reklamların kalkması ve görünüm rezervasyonu gibi durumları üretir. Native cihaz denemesi kullanılan binary, sayfa boyutu, test reklamının gerçekten görülmesi, banner açık/kapalı PSS ve tam ekran kapanışından sonraki ölçümleri ayrıca kaydeder. Fiziksel Android’de aktif savaş yerleşiminin konforu, istemsiz dokunma sıklığı ve uzun oturum maliyeti açık kalır. Uygulama içinde bir reklam ağına tıklama teşvik edilmez. [Sakıncalı banner yerleşimleri](https://support.google.com/admob/answer/6275345) · [Interstitial politika örnekleri](https://support.google.com/admob/answer/6201362)

### Android ölçümü · 26 Kasım 2026

Teslim ad-test APK’sının SHA-256 değeri `fd777fd53c883a95b5574effbe5d0d9a145f1b87251d995b59f9fb05a8d05a96`. Ölçüm tek bir Google APIs Android 16 API 36 x86_64 emülatörde, 16 KiB sistem sayfası, 1080 × 2400 ekran, 320 dpi ve GL Compatibility ile yapıldı. Üçer ardışık `dumpsys meminfo` örneğinden uygulama sürecinin toplam PSS medyanı alındı. WebView’in ayrı sandbox süreçleri ve fiziksel telefon ölçümü bu sayılara dahil değildir. [Örnekler ve APK eşleşmeleri](media/phase8a/ads.json)

| Aynı 0.7.0 test derlemesinde ekran | Medyan PSS (KiB) |
| --- | ---: |
| Online menü, görünür Google test bannerı | 306.662 |
| Çevrimdışı aynı menü, gerçek banner yükleme hatası | 312.435 |
| Ayarlar, banner kapalı | 312.522 |
| On ikinci uygun maçın interstitial ekranı | 335.381 |
| Interstitial kapandıktan sonra | 336.081 |
| Oyuncunun seçtiği rewarded açık | 335.557 |
| Rewarded kapandıktan sonra | 337.663 |

GMA’nın gerçek bannerı 540 × 69 dp ölçüldü. Kreatif fiziksel ekranda x=0–1079 ve y=2214–2351 piksellerini kapladı. Üstte 48 px tampon ve altta 48 px sistem navigasyonu ile toplam rezervasyon 234 px oldu. Ayrı bir önceki derlemede banner görünürken menü düğmesi 117 px kaymıştı. Düzeltilen APK’da gerçek banner açıkken ve ağ kapalıyken aynı düğmenin üst/alt sınırları her iki durumda da y=1887–2019 px bulundu. Çevrimdışı istekte SDK hatası görüldü ve menü alanı geri alındı. Sıcak süreçteki bellek farkı, tek başına banner maliyeti olarak yorumlanamaz. [Online menü](media/phase8a/banner-menu.webp) · [Aynı menü çevrimdışıyken](media/phase8a/banner-offline.webp)

Gerçek dokunma girdileriyle oynanan Classic koşusunda ilk iki uygun maçta interstitial açılmadı. Üçüncüde SDK yükleme hatası verdi, temel ödül kaydedildi ve sonuç bekletilmedi. Altıncıda resmî Google interstitial göründü ve kapanınca cüzdan 38’de kaldı. Ayrı derlemedeki dokuzuncu fırsatta test ekranı operatör tarafından 179,18 saniye açık bırakıldı. Kapanıştaki cüzdan 60, PSS medyanı 336.087 KiB idi. Teslim APK’sında onuncu doğal maçın gönüllü rewarded ekranı 12,14 saniye açık kaldı. Native earned ile ödül tek kez işlendi ve cüzdan 66’dan 70’e çıktı. Teslim APK’sında on birinci maçta sonraki interstitial hazırlandı. On ikinci sonuçta, önceki rewarded kapanışından 141,68 saniye sonra, Google test ekranı açıldı. Kapanışta cüzdan 82’de kaldı. Geliştirici test reklamları gelir üretmedi. [Interstitial gözlemi](media/phase8a/interstitial-test.webp) · [Rewarded gözlemi](media/phase8a/rewarded-test.webp)

Geliştirici ayarından açıkça etkinleştirilen savaş bannerı da aynı demoda görüntülendi. (540,775) pikselde kuzeye yapılan basışta kalkan iki enerji yakaladı ve skor 24 oldu. Kreatif yine y=2214–2351 aralığında kaldı. Varsayılan savaşta bu seçenek kapalıdır. Bu otomasyon fiziksel oyuncunun istemsiz dokunma oranını ölçmez. [Savaşta geliştirici denemesi](media/phase8a/banner-combat-opt-in.webp)
