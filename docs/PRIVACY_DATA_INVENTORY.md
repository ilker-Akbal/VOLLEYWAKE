# GeriGonder · 0.5.0 gizlilik ve veri envanteri

## 0.6.0 dağıtımları

| Paket | Veri ve ağ davranışı |
| --- | --- |
| Windows ve reklamsız Android araştırma paketi | Profil yerel disktedir. Kullanıcı oyuncu testini açarsa ayrı, yerel CSV üretilir. Android manifesti yalnız VIBRATE ister. |
| Ad-test | UMP bilgilerini açılışta günceller. Google test SDK’sı ancak uygun doğal sonuç ve UMP izni bir aradayken başlatılır. İsteğe bağlı reklam UX günlüğü sadece bu debug pakette açılabilir. |
| Release doğrulama | Ayrı paket kimliğinde resmî demo yapılandırması ve release SDK bulunur. Oyuncu testi, yerel reklam günlüğü, sabit seed ve debug coğrafyası kapalıdır. |
| Yerel production AAB | Uygulama kimliği korunur. SDK ve UMP dahil edilmez. Manifestte yalnız VIBRATE vardır. Araştırma oturumu kullanılamaz. |

Görüntü kalitesi ve kare sınırı yerel profil tercihleridir. Sahadan alınabilecek kare aralığı, süreç PSS ve termal durum bilgisini araştırmacı kendi ADB oturumunda tutar. Test aracı kişisel bir cihaz kimliğini oyuna yazmaz. UMP’nin reklam isteğine izin vermesi kişiselleştirme tercihini açıklamaz. Gerçek yayıncı için etkin SDK, bölgeler, hedef kitle ve fiili veri akışı mağaza formuna ayrı işlenir. [Manifest incelemesi](ANDROID_RELEASE_GUIDE.md) · [Google veri açıklamaları](https://developers.google.com/admob/android/next-gen/privacy/play-data-disclosure)


Android oyuncu testi APK’sı ile Windows EXE çevrimdışı çalışır. Android ad-test geliştirici APK’sında UMP ve Google reklam SDK’sı çevrimiçi hizmet kullanabilir. Paket adı her iki Android yapısında da `com.gerigonder.arcade` olduğu için aynı cihazdaki debug güncellemesi aynı profile erişir.

| Kaynak | İçerik ve amaç | Saklama / aktarım |
|---|---|---|
| Oyun profili | Dil, ses, erişilebilirlik, tur istatistikleri, en iyi skor, seçimler, koleksiyon, başarı ve kristal bakiyesi | Uygulama özel alanında `user://profile.json`. İşlem sırasında geçici kuşaklar ve kurtarma kopyası oluşturulur. Oyun sunucusuna aktarım yok. |
| Ödül işlem kaydı | Rastgele işlem kimliği, ilgili yerel tur, vaat edilen tutar, zaman, ödeme ve hata işareti. Son rezervasyon zamanı sıklık denetimi içindir. | Aynı profil işlemi içinde. Yeni rezervasyonda 48 saatten eski satırlar budanır. Sonuç makbuzu yalnız son tur içindir. |
| Anonim yerel oyuncu testi | Açık tercihle öğretici, oyun olayları, seçimler ve süreler. Test profili kişisel bakiyeden ayrıdır. | `user://playtests/`. Cihazdan dışarı aktarmayı katılımcı/yürütücü ayrıca seçer. Oyuncu kiti SDK içermez. [Oyuncu testi protokolü](PLAYER_TEST_PROTOCOL.md) |
| Reklam UX testi | Yalnız geliştirici yapısında Ayarlar’dan o oturum için açılır. CSV sütunları geçen milisaniye, olay adı ve sayısal değer. Teklif, seçim, yükleme hatası, gösterim, kapanış, earned, kayıt, yinelenen callback ve reklamdan sonra tekrar oynama. | `user://ad-ux/`. Oturumu durdurma dosyayı kapatır. Uygulama yeniden başladığında kayıt kapalıdır. Normal anonim test başladığında reklam kaydı kapanır. CSV’de reklam/cihaz kimliği, isim, e-posta, tur/işlem kimliği veya ağ yükü yoktur. |
| Android debug tanısı | `GERI_ADTEST` etiketli olay adı ve sayı. SDK kendi sistem tanılarını ayrıca üretebilir. | Yerel logcat. Depoya alınan QA kanıtları yalnız seçili olaylar/ölçülerdir. Ham SDK logları test cihazı tanımlayıcısı içerebilir. |
| Google UMP | Oturum başında resmi hizmetle onay durumunu ve gerekli mesajı alır. SDK kendi consent anahtarlarını uygulama alanında yönetir. | UMP/Google hizmeti. Gerekli tercih ekranı Ayarlar’dan açılır. Uygulama `canRequestAds()` izin vermeden reklam yüklemez. [UMP](https://developers.google.com/admob/android/next-gen/privacy) |
| Google Mobile Ads | Test reklamı isteği, sunumu ve SDK işleyişi. Google IP üzerinden yaklaşık konum, ürün etkileşimi, tanılama ve yapılandırmaya bağlı cihaz/hesap tanımlayıcıları gibi kategoriler açıklar. | SDK’nın Google’a yaptığı aktarım yerel CSV’den bağımsızdır. Demo kimlikleri ağ trafiği üretir. Bu projede AD_ID izinleri ve temel telefon durumu izni çıkarıldı. Bir izni çıkarmak tüm SDK aktarımını ortadan kaldırmaz. [Next-Gen SDK veri açıklaması](https://developers.google.com/admob/android/next-gen/privacy/play-data-disclosure) |

## Android izinlerinin kaynağı

Reklamsız APK sadece `VIBRATE` ister. Ad-test bunu korur ve `INTERNET` ile `ACCESS_NETWORK_STATE` kullanır. Birleştirilmiş manifestteki `WAKE_LOCK` ve `FOREGROUND_SERVICE` AndroidX WorkManager bağımlılığından gelir. AndroidX’in pakete özgü `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` imza izni dahili yayın alıcılarını korur. Oyunun eklentisi konum, kamera, mikrofon, rehber veya dosya paylaşımı izni istemez. AAR’ların birleştirme kuralları ve sonuç APK’sı yayın değişikliklerinde yeniden incelenmelidir. [APK denetleyicisi](../tools/admob/inspect_apk.py) · [Bağımlılık kilidi](../tools/admob/gradle.lockfile)

## Kullanıcı kontrolü ve mağaza beyanları

- Cihazdaki uygulama verisini temizlemek yerel profili, bakiyeyi, günlüğü ve consent deposunu da siler. Paylaşılmış bir test dosyasının ayrı kopyasını test yürütücüsü kaldırır. Test dosyaları otomatik yüklenmez.
- Consent yenilemesi veya resmi form başarısızsa sonuç ekranı yeniden oynama ve menüyü sunar. Gerekli bölgelerde UMP’nin kendi formu açılır. Canlı yayında mesajın geçerliliği, farklı bölge/tercihler ve güncelleme senaryoları yayıncının gerçek hesabıyla tekrar doğrulanmalıdır.
- Hedef yaş grubu ve çocuğa yönelik sınıflandırma henüz belirlenmedi. Ürün sahibi Play hedef kitle/Families, yaş altı onayı, azami reklam derecesi ve gerekirse SDK uygunluğunu değerlendirmelidir. iOS’ta takibin uygulanıp uygulanmadığı, ATT açıklaması ve App Store beyanları yayımlanan ikiliye göre belirlenir. [Play hedef kitle](https://support.google.com/googleplay/android-developer/answer/9285070) · [Google hedefleme](https://developers.google.com/admob/android/next-gen/targeting) · [Apple kullanıcı gizliliği](https://developer.apple.com/app-store/user-privacy-and-data-use/)
- Mağaza öncesinde herkese açık gizlilik politikası, yayıncı iletişim adresi, saklama/silme süreci ve SDK sürümünün gerçek davranışı doğrulanmalıdır. Google’ın güncel açıklama sayfası başka SDK sürümlerini de kapsayabilir. Play Data safety ve App Store privacy yanıtlarını release arşivi üzerinden verin. [Google veri beyanı](https://developers.google.com/admob/android/next-gen/privacy/play-data-disclosure) · [Apple SDK manifestleri](https://developer.apple.com/support/third-party-SDK-requirements/)
