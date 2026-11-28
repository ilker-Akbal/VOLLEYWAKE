# VOLLEYWAKE 1.0.0 · yayıncıya devir

## Güncel yayın adayı

Android 1.0.0 (14) ve iOS 1.0.0 (16) aynı oyun kaynağından üretildi. App Store Connect, TestFlight build 16’yı `VALID` olarak bildirdi. Firebase Spark, ücretsiz kariyer yedeği ve isteğe bağlı Google/Apple/misafir kimliği etkindir. Son paket yolları, SHA-256 özetleri, fiziksel kabul ve mağaza sınırları güncel rapordadır. [Paketler ve kabul raporu](PRELAUNCH_BUILD_14_REPORT_TR.md) · [Spark ve geri yükleme](ACCOUNTS_RELEASE_TR.md)

## İlk 1.0.0 teslimi, build 13

Android paket kimliği **com.gerigonder.arcade**, sürüm kodu **13**. iOS marketing version **1.0.0**, varsayılan build **13**, minimum cihaz sürümü **iOS 16**. Yayıncı mevcut App Store Connect uygulamasıyla eşleşen Bundle ID ve takımı seçer. Oyuncunun kariyeri, kristalleri, kozmetikleri ve tercihleri cihazda saklanır.

## Teslimi açma

Windows’ta `build/release/1.0.0/windows/VOLLEYWAKE.exe` doğrudan çalışır. Android’de araştırma APK’sı çevrimdışı oyun içindir. Monetizasyon testi APK’sı UMP ve Google demo reklamlarını içerir. `android/VOLLEYWAKE-production-local.aab` release ayarlarında, yerel doğrulama anahtarıyla imzalanmıştır. Dağıtım için yayıncı upload anahtarını kullanın. Kontrol dosyaları ve paketlerin SHA-256 değerleri raporda yer alır. [Sürüm raporu](PHASE_11_RELEASE_REPORT.md) · [Yayın durumu](RELEASE_READINESS.md)

## Yayıncıdan gerekenler

| Yer | Gerekli bilgi veya işlem | Sonuç |
|---|---|---|
| Play Console | Uygulama kaydı, yerel fiyatlar, sekiz ürün, testçiler, mevcut upload sertifikası, gerçek lisans açık anahtarı | Test kartı, yerelleştirilmiş fiyat ve kalıcı hak doğrulanır. |
| App Store Connect | Bundle ID, Team ID, imzalama yetkisi, Paid Applications sözleşmesi, ürünler ve Sandbox test hesabı | İmzalı arşiv, cihaz, TestFlight ve App Review provası. |
| AdMob | Platform başına ayrı uygulama kimliği, üç birim, izin mesajları, gerçek takip kararı | İzin sonrası uygun yüzeylerde reklam. Yayıncı ödeme ve reklamı ayrı ayrı seçebilir. |
| Destek ve gizlilik | Yayınlanmış HTTPS politika adresi, gerçek destek e-postası ve veri uygulamaları | Ayarlar → Hakkında altında doğrulanacak bağlantılar, mağaza beyanları. |

1. Özel GitHub deposundan **phase-11-release** ve rapordaki SHA’yı doğrulayın. Windows paketlerinin SHA-256 değerlerini `Get-FileHash -Algorithm SHA256` ile karşılaştırın. Eşleşen kodu ve paketleri sürüm arşivinizde birlikte tutun.
2. Android’de tek komutla yayıncı anahtarına bağlı AAB’yi üretin. iOS’ta GitHub Actions üzerinden imzasız derlemeyi doğrulayabilir ve yayıncı anahtarıyla TestFlight’a yükleyebilirsiniz. Mac kullanan yayıncılar aynı projeyi yerel Xcode ile de üretebilir. [Android kılavuzu](ANDROID_RELEASE_GUIDE_TR.md) · [GitHub Actions ve TestFlight](GITHUB_ACTIONS_IOS_TR.md) · [Yerel Xcode](IOS_BUILD_GUIDE_TR.md)
3. Mağazalardaki sekiz ürünün kimliğini aynen kullanın. Öneri fiyatlarını ve yerel fiyat noktalarını onaylayın. Gerçek mağaza testlerini iki dilde, yayıncı hesabının test araçlarıyla tamamlayın. [Ürün kataloğu](STORE_PRODUCTS_TR.md) · [Play testi](PLAY_BILLING_TEST_TR.md) · [StoreKit testi](STOREKIT_TEST_TR.md)
4. Gerçek cihazda çentik, ses, ev tuşu, uygulama dönüşü ve mağaza ekranını sınayın. Reklam onayı kabul/ret, ödül, reklam kaldırma ve zaman aralıklarını kontrol edin. Manifest ve mağaza veri beyanını seçtiğiniz yapılandırmayla karşılaştırın. [Reklam kurulumu](ADMOB_SETUP_TR.md) · [Veri envanteri](PRIVACY_DATA_INVENTORY.md)
5. Android’de yayıncı imzalı AAB’yi, iOS’ta doğrulanmış dağıtım arşivini kendi mağaza hesabınızdan yönetin. Teknik kabul kanıtı, hesap yapılandırması ve mağaza inceleme sonucu ayrı kayıtlardır.

Destek sorusunda platform, uygulama sürümü, SKU, görünen mesaj ve varsa anonim ekran görüntüsü yeterlidir. Aynı mağaza hesabındaki kalıcı ürünleri Market’ten geri yükleyin. Tüketilmiş kristallerin kalan bakiyesi cihaz silindiğinde kaybolabilir. Ödeme ekranı bilgileri, ham işlem tokenı ve hesap parolası destek talebine eklenmemelidir. [Kurtarma ve destek](PURCHASE_RECOVERY_SUPPORT.md)
