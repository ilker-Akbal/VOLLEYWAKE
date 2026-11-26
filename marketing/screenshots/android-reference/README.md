# Android çalışma doğrulama kareleri

26 Kasım 2026’da teslim edilmiş reklamsız `GeriGonder-adfree-debug.apk` Android emülatörüne kuruldu. Kaynak APK ile kurulu base.apk SHA-256 değeri birebir eşleşti. Paket `com.gerigonder.arcade`, sürüm 0.6.0, versionCode 6, SHA-256 `3baaae710e6eb9d1bbe0c3b420f451997ead8f92662046a5932fe2d8dc7d535e`. Mağaza posterlerinin yanında bu görüntüler Android’deki gerçek arayüzü incelemek için kullanılabilir. Başlık olarak uygulamanın mevcut adı görünür.

Sadece bu çekim için oluşturulan, salt okunur özel x86_64 Android 16 / API 36 Google APIs emülatöründe `getconf PAGE_SIZE` sonucu 16384 bayttı. Telefon düzeni 1080 × 2400 / 320 dpi, tablet düzeni 1600 × 2560 / 240 dpi. Bunlar farklı mantıksal ekran genişlikleri olan iki emülatör düzenidir. Fiziksel telefon veya iPad ölçümü yoktur. Oyun İngilizce çalıştırıldı.

| Dosya | Ekranda görünen an |
| --- | --- |
| [phone-catch.png](phone-catch.png) | Öğreticide yakalanan ilk enerji kalkanın haznesinde. Parmağı kaydırıp bırakma yönergesi açık. |
| [phone-classic.png](phone-classic.png) | Aynı öğretici bitirildikten sonra girilen Klasik turun ilk dalgası. |
| [phone-hangar.png](phone-hangar.png) · [tablet-hangar.png](tablet-hangar.png) | Ana menüden dokunarak açılan Hangar, başlangıç kalkanının canlı önizlemesi. |
| [phone-modes.png](phone-modes.png) · [tablet-modes.png](tablet-modes.png) | Ana menüden açılan oyun modları ve Klasik modun dalga önizlemesi. Mücadeleler ana menüde ayrı bir giriş kullanır. |
| [tablet-classic.png](tablet-classic.png) | Tablet düzeninde normal düğmeden başlatılan ilk dalga. |

Çekimde özel build, profil düzenleyicisi, sabit tohum veya çekim sahnesi kullanılmadı. Dokunmalar ADB ile gönderildi. Android’in kendi `screencap -p` çıktısı `adb pull` ile aktarıldı ve tam çözünürlükte RGB PNG olarak kaydedildi. Kırpma, rötuş, başlık ekleme veya yeniden boyutlandırma uygulanmadı. Her dosyanın SHA-256 değeri ve kaynak işlemi manifestte bulunur. [Çekim kaydı](provenance.json)

Yeniden üretim için Faz 6’nın aynı APK’sı, proje SDK’sı, 16 KiB imajı ve AVD yapılandırması gereklidir. Depo kökünde `python -B tools/marketing/capture_android_reference.py` çalıştırın. Araç ayrı bir ADB sunucusu ve geçici AVD kullanır, boş profilde gerçek öğreticiyi oynar ve sonunda bu örneği kapatır. Tekrarda doğal oyun tohumu ve kare zamanlaması değişebilir.
