# Yayın kabul durumu · VOLLEYWAKE 1.0.0

| Alan | Bu teslimdeki kanıt | Mağaza öncesi işlem |
|---|---|---|
| Oyun ve ekonomi | 300 seviye, 900 yıldız, 10 dünya, 160 kademe, 10 silah, 20 destek ve 10 evrim. 141 tohumlu karşılaşmada Faz 10 sonuçlarıyla eşleşme. Üç modda birer saat simülasyon. | Gerçek telefonlarda dokunma, termal kararlılık ve ses kesintisi kontrolü. |
| Windows | Tek EXE, temiz export, GL Compatibility açılışı ve görsel regresyon. | Yerel inceleme veya basın demosu için doğrudan çalıştırılabilir. |
| Android teslimi | 1.0.0 (13), release AAB, debug kapalı, production izinleri, bundletool, imza, 16 KiB ELF ve ZIP, API 36 emülatörde gerçek split kurulumu. | Gerçek upload anahtarı, yayıncının seçtiği reklam/ödeme yapılandırması ve fiziksel Android. |
| Yerelleştirme | 519 karşılıklı anahtar, 38 ekran, 3 yazı tipi, Türkçe karakterler, anlık dil değişimi. Android Türkçe/İngilizce/Almanca ilk açılış ve yeniden başlatma. | Gerçek fiyat ve izin ekranlarında ülke/dil kombinasyonlarını onaylayın. |
| Play Billing 9.1.0 | Native SDK, ürün ve sahiplik sorguları, imza, kesilen/tekrarlanan teslim ve yerel defter regresyonu. | Sekiz etkin SKU, Play lisans testçisi ve test kartıyla gerçek mağaza fiyatı, ödeme ekranı, pending ve iade. |
| Android reklam | Gerçek Google demo şeridi, üçüncü uygun sonuçta geçiş, 155 saniye sonra isteğe bağlı reklam ve kazanım callback’iyle dört kristal. İzin ve paket içerikleri denetlendi. | Yayıncıya ait UMP mesajı, seçilen coğrafyalar, yerleşim kimlikleri ve fiziksel cihaz. |
| iOS | Standart ARM64 GitHub runner’da Xcode 26.6 ve iOS 26.5 SDK ile Simulator ve imzasız Release arşivi. StoreKit 2, AdMob, UMP, iki dil, açılış görseli, gizlilik manifestleri ve Google XCFramework imzaları doğrulandı. | Yayıncı kimliğiyle imzalı IPA, TestFlight işleme, iPhone 12 cihaz kabulü, StoreKit Sandbox ve mağaza gizlilik beyanı. [GitHub Actions rehberi](GITHUB_ACTIONS_IOS_TR.md) |
| Gizlilik, destek ve hesaplar | Gerçek adresler dış yapılandırmadan alınır, seçilmeyen ticari özellikler kapalıdır. Kaynak taraması ve paket envanteri mevcuttur. | Yayıncı iletişimi, yayımlanmış politika, App Privacy/Data Safety yanıtları ve mağaza incelemesi. |

Mağaza yayını için yayıncı imzası, lisans testleri ve inceleme gerekir. Manuel iOS workflow’u TestFlight yüklemesiyle sona erer. [Paket özetleri ve test sonuçları](PHASE_11_RELEASE_REPORT.md) · [Yayıncının izleyeceği sıra](PUBLISHER_HANDOVER_TR.md)
