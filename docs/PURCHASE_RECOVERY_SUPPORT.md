# Satın alma, cüzdan erişimi ve destek

**Oyuncu için.** Market içinde Satın Alımlar → Cüzdan erişimi üzerinden cüzdan oluşturulur. Kodu parola yöneticisine kaydedip onaylayın. Onaydan önce ödeme açılamaz. Oyunda gerçek mağaza fiyatı görünmüyorsa ödeme düğmesi kapalı kalır. Marketten çıkıp çevrimdışı oyuna devam edebilirsiniz.

Yeni cihazda aynı Google Play hesabıyla oturum açın, Cüzdan erişimi içinden kayıtlı kodu girin ve satın alımları geri yükleyin. Başarılı aktarım diğer cihazların çevrimiçi oturumlarını iptal eder. Aynı cihazda yedi günlük oturum sona erdiğinde de kayıtlı kodla yeniden giriş yapabilirsiniz. Kod yenilemek için mevcut kodu girip **Kodu yenile** seçeneğini kullanın. Gösterilen yeni kodu kaydedip ardından onaylayın. Bağlantı onay sırasında kesilirse yeni kodla giriş deneyin. Değişiklik henüz sunucuya ulaşmamışsa önceki kod geçerli kalır.

**Çevrimdışı kullanım.** Önceden doğrulanmış haklar aynı kurulumda ve aynı Android açılışında en çok 72 saat kullanılabilir. İade taramasındaki gecikme bu süreyi kısaltır. Uygulamayı kapatıp açmak süreyi yenilemez. Telefon yeniden başlatıldığında, uygulama verisi silindiğinde, süre dolduğunda veya Keystore doğrulaması başarısız olduğunda ücretli hakları tekrar görmek için sunucu bağlantısı gerekir. Bilinen bir iade çevrimiçi cüzdanı günceller. Oyun içi kazanılmış ilerleme ayrı tutulur. Uygulama verilerini silmeden önce kurtarma kodunu saklayın.

**Destek ekibi için.** Oyuncudan ürün kimliği, yaklaşık satın alma zamanı, görünen durum ve mağaza sipariş referansını özel destek kanalı üzerinden isteyin. Kurtarma kodu, oturum belirteci, imzalama anahtarı veya ham satın alma token’ını sohbet, ekran görüntüsü ya da log yoluyla istemeyin. Aynı Play hesabı ve doğru cüzdanla geri yüklemeyi kontrol edin. Ödeme bekliyorsa Play tamamlanmasını bekleyin. Birden fazla geri yükleme aynı token için bakiyeyi artırmaz.

| Durum | Destek işlemi |
| --- | --- |
| Başarılı ödeme, görünmeyen hak | Doğru hesap/ortam, işçi güncelliği ve bekleyen teslim durumunu kontrol edin. Aynı makbuz için bir kez daha doğrulama güvenlidir. |
| İade sonrası eksik veya negatif ücretli bakiye | İade ve harcama sırasını defterden kontrol edin. Borç kapatılana kadar ücretli harcama yapılamaz. Kazanılan kristaller ayrıdır. |
| Kod kaybı ve erişilebilen cihaz | Kaydedilmiş kodu güvenli konumdan geri getirin. Kod yenileme mevcut kodu ve cihaz imzasını gerektirir. |
| Kod ve erişimin birlikte kaybı | Otomatik sahiplik devri yapılamaz. Yetkili yayıncı gerçek mağaza kaydı ve hesap bağını özel kanaldan incelemelidir. Karşılıksız manuel kristal eklemeyin. |
| Erişim silme | Kimlik doğrulanmış cihaz `delete-access` rotasına mevcut sahip kimliğini açık onay olarak gönderir. Bekleyen teslim tamamlandıktan sonra istek tekrarlanabilir. Kod ve oturumlar iptal edilir. İade ve çift teslimi önleme kayıtları defterde kalır. |
| Sunucu geri yükleme kilidi | Yeni oturum ve ödemeleri kapalı tutun. Silme/iptal, kod değişimi, harcama ve tüketme geçmişini yedek sonrasıyla eşleştirin. [Yedekten dönüş](BACKUP_RESTORE.md) |

Bu adayda kamuya açık destek adresi ve mağaza sistemi üzerinde müşteri işlemi kurulmadı. Erişim silme rotası bu fazda ayrıca oyuncu arayüzüne eklenmedi.
