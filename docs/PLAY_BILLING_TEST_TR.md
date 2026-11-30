# Google Play Billing kabulü

Köprü Google Play Billing Library 9.1.0 kullanır. Google’ın destek tablosunda 9 için normal gönderim son tarihi 31 Ağustos 2028’dir. Bu sürümde kütüphane ve Android bağımlılık kilitleri korundu. Oyun açılışta, bağlantı geri geldiğinde ve ön plana dönünce fiyatları ve sahipliği sorgular. Bir ürün ancak geçerli yerelleştirilmiş fiyat, para birimi ve ödeme seçeneğiyle açılır. Basınca aynı seçenek tekrar doğrulanır. [Google entegrasyonu](https://developer.android.com/google/play/billing/integrate) · [Sürüm takvimi](https://developer.android.com/google/play/billing/deprecation-faq)

## Yayıncının lisans testi

1. Play Console’da aynı uygulama kimliği altında sekiz tek seferlik ürünü ve satın alma seçeneklerini test bölgesinde etkinleştirin. Cihazda lisans testçisi olarak tanımladığınız Play hesabını seçin. Test kanalına erişim ve lisans testçisi yetkisi ayrı ayarlardır. [Google test kılavuzu](https://developer.android.com/google/play/billing/test)
2. Ayrılmış test cihazı ve uygulamanın RSA **açık** anahtarıyla aşağıdaki paketi üretin. Başka bir imzayla kurulmuş örnek varsa ayrı test profili kullanın. Oyuncunun uygulamasını silmek bakiyesini kaybettirebilir.

```powershell
$env:VOLLEYWAKE_PLAY_PUBLIC_KEY = Read-Host 'Uygulamanın Base64 Play lisans açık anahtarı'
$env:VOLLEYWAKE_PLAY_LICENSE_TESTER_CONFIRMED = '1'
powershell -ExecutionPolicy Bypass -File .\tools\Export.ps1 -Target MonetizationTest -EnableLicenseCheckout -AndroidSdkRoot $env:ANDROID_SDK_ROOT
```

3. Çıktı `build/release/1.0.0/android/VOLLEYWAKE-license-test.apk`. Ödeme ekranında test kartını ve test hesabını doğrulayın. Gerçek kart kullanmayın. Her SKU için TR/EN fiyatı ve para birimini Play ekranıyla karşılaştırın. Bağlantı veya fiyat yokken ödeme düğmesinin durumunu kaydedin.
4. Aşağıdaki tabloyu uygulayın. Kabul kaydına sürüm, kanal, SKU, durum ve önce/sonra farkını yazın. Token, imza, hesap adresi ve sipariş numarasını paylaşmayın.

| Deneme | Beklenen |
|---|---|
| Başarılı tüketilebilir, yeniden başlatma ve yeniden bildirim | Miktar tam bir kez eklenir. Yerel kalıcı kayıttan sonra consume tamamlanır. Tekrar satın alınabilir. |
| Kalıcı ürün, ikinci teslim ve yeniden kurulum | İlk kayıttan sonra acknowledge edilir. Aynı mağaza hesabı → Market → Restore Purchases iki hakkı geri getirir. Başlangıç paketi kristal eklemez. |
| Yavaş onay / yavaş ret | PENDING sırasında hibe sıfırdır. Yalnız imzalı PURCHASED bakiyeyi değiştirir. |
| Kullanıcı iptali / reddedilmiş kart / bağlantı kaybı | Doğru dilde durum, bakiye ve haklar korunur. Yeniden bağlantıda fiyat ve envanter yenilenir. |
| Ödeme ekranındayken uygulamayı kapat / kayıt sonrası sonlandırmadan önce kapat | Yeniden açılış bekleyen teslim veya sonlandırmayı tamamlar. Tekrar kristal verilmez. |
| Reklam sırasında ödeme / ödeme sırasında ödüllü reklam | İkinci platform ekranı açılmaz. Oyuna dönüş girdiyi güvenle yeniden başlatır. |
| İmza hatası / aynı token / yerel kayıt yazma hatası | Native ve yerel regresyonda sırasıyla ret, tek hibe ve sonlandırmanın ertelenmesi beklenir. |

Google’ın normal onay süresi PURCHASED durumundan itibaren üç gündür. Bekleyen işlem sonradan onaylanırsa süre o geçişte başlar. Lisans testlerinde onay penceresi kısadır. Uygulama kapalı kaldığında işlemi tamamlayacak arka uç yoktur. Kalıcı ürün sahipliği mağazadan geri gelebilir. Tüketilmiş kristallerin kalan bakiyesi cihaz kaybı, temiz kurulum veya platform değişiminde kurtarılamayabilir. Cihazdaki defter ve imza denetimi, değiştirilmiş istemciyi ve cihazlar arası eşzamanlı harcamayı tamamen önleyemez. [Google güvenlik modeli](https://developer.android.com/google/play/billing/security) · [Yerel defter](BILLING_SETUP.md)
