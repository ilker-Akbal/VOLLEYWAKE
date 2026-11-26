# VOLLEYWAKE 0.8.0 veri envanteri

| İşlem | Veri ve saklama | Cihaz dışındaki alıcı |
| --- | --- | --- |
| Çevrimdışı oyun | Ayarlar, skor, seçili ekipman, başarı, kazanılan kristal, tur ve reklam sıklığı. Uygulamanın özel profil dizini ve kurtarma kopyaları. | Oyuncu paylaşmadıkça yok. |
| İsteğe bağlı araştırma | Açıkça başlatılan ayrı testin yerel CSV dosyası. | Davetli oyuncu paylaşmayı seçerse araştırmayı yürüten kişi. |
| Mağaza | Platform ürün ve yerelleştirilmiş fiyat bilgisi sağlar. Uygulamanın ödeme penceresi mağaza hesabıyla çalışır. | Android’de Google Play, iOS adayında Apple App Store. Kart ve mağaza parolası uygulamaya gelmez. |
| İçerik teslimi | Profilde platform, ürün, tek yönlü işlem özeti, miktar ve içerik, grant ve sonlandırma durumu, ücretli harcama toplamı. Ham makbuz ve token yalnız native bellekte. | Yayıncının bir doğrulama veya analiz uç noktası yoktur. |
| Android reklamları | Resmî demo yapılandırmasında rıza güncellemesi ve desteklenen reklam istekleri. SDK ayarına göre IP’den türetilen yaklaşık konum, uygulama/cihaz tanımlayıcıları, reklam etkileşimleri ve tanı verileri işlenebilir. | Google UMP ve AdMob. [Google veri beyanı](https://developers.google.com/admob/android/next-gen/privacy/play-data-disclosure) |

Araştırma APK’sında ağ izni ve ticari SDK yoktur. Yerel production AAB, Play Billing içerir. Yayıncı reklam yapılandırması teslimde kapalıdır. Reklamlı test varyantında Google’ın izin istemi başlatılır, uygun yüzey ve izin sonrası reklam istenir. Gerektiğinde Ayarlar’dan gizlilik seçenekleri yeniden açılır.

Uygulama verisini silmek yerel profil, yedek, işlem işareti ve araştırma kayıtlarını kaldırır. Mağazanın kendi işlem geçmişi platform hesabına bağlıdır. Aynı mağaza hesabında kalıcı haklar geri yüklenebilir. Tüketilen bakiyenin veya harcamaların yeni kuruluma aktarılması garanti edilemez. Android yedekleme kuralları uygulama verisinin bulut ve cihaz transferini dışlar.

Halka açık destek iletişimi, veri sorumlusunun kimliği, ülkeler, yaş grubu, SDK yapılandırması, mağaza gizlilik formu ve Apple’da imzalı paketin Privacy Manifest/ATT değerlendirmesi yayından önce yayıncıya aittir. [Mağaza matrisi](STORE_PRIVACY_MATRIX.md) · [İngilizce bildirim](../marketing/store/policy-en.md) · [Türkçe bildirim](../marketing/store/policy-tr.md) · [Apple App Privacy](https://developer.apple.com/app-store/app-privacy-details/)
