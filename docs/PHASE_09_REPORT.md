# VOLLEYWAKE 0.9.0 · Faz 9 teslim raporu

0.9.0 teslimine ait arşiv kaydıdır. Basılı tutarak ateş edilen güncel sürümün ölçümleri, paketleri ve videosu [0.9.1 kontrol raporunda](PHASE_09_CONTROL_UPDATE.md) yer alır.

**26 Kasım 2026.** VOLLEYWAKE çevrimdışı, tek parmakla yönetilen bir istasyon savunma oyunu olarak çalışıyor. On dünyadaki **300 seviyenin tamamı** normal savaş simülasyonuyla geçildi. Aynı kayıt 68 seviyeyi yeniden oynayarak **900/900 yıldız** elde etti. Windows paketi açıldı. Android APK’ları ve iki release AAB’den üretilen splitler 16 KiB sayfa boyutlu emülatörde kuruldu.

| Teslim | Kapsam |
|---|---|
| Savaş | Ücretsiz otomatik Pulse Cannon, dokunarak hedef önceliği, 10 silah, 10 destek, tur içi XP seçimleri, dört savunma profili |
| Kariyer | Doğrudan Battle, 30 hücrelik sayfalı harita, üç yıldız, 10. zaferde Endless, 30. zaferde Boss Rush, sekiz görev ve Arcade Practice |
| Düşmanlar | 11 temel rol, prizma, elitler, iki çok evreli komutan. Normal kariyer dalgalarında 5.372 yakın ve 1.705 menzilli doğum, **%75,9 / %24,1** |
| Kalıcı ilerleme | Krediyle alınabilen 160 aile kademesi, silah ve desteklerin açılışı ve ayarı, toplam 900 yıldız |
| Platform | Godot 4.7.2 Stable, typed GDScript, GL Compatibility, fizik 60 Hz. Android versionCode 9, ana kimlik `com.gerigonder.arcade`, kayıt `user://profile.json` |

[Kariyer](CAMPAIGN_DESIGN.md) · [Savaş, düşman aileleri ve kalkan](COMBAT_REDESIGN.md) · [Yükseltmeler](UPGRADE_SYSTEM.md) · [Zorluk](DIFFICULTY_CURVE.md) · [Ekonomi](PROGRESSION_ECONOMY.md)

## Oyuncunun ilk turu ve ekonomi

İlk rotada oyuncu ücretsiz topu ve ilk XP seçimini kullanarak 31,40 saniyede 125 kredi kazandı. Yeni oyuncunun seçebileceği ilk gövde kademesi 110, yörünge kalkanı 100 kredidir. Ana sahne testi ilk galibiyetten atölyeye girip kalkanı satın aldı, kuşandı ve ikinci savaşta kalkanın gerçekten döndüğünü doğruladı.

Aynı donanım ve pilotla 180,009 saniyelik gerçek saat örneğinde aktif dakika başına kariyer **152,74**, Endless **229,50**, Boss Rush **305,43** kredi verdi. Kariyere oran aktif sürede **1,50× / 2,00×**, seçim ve menü süreleri dahil **1,61× / 1,95×** oldu. Ortalama sentetik hesapta ilk 300 seviye **9,02 aktif / 10,82 geçen saat**, 900 yıldız ve 160 kademe **21,39 / 25,71 saat** sürdü. İnsanlarda 20–40 saatlik hedefin doğrulanması açık. [Süreler, dokuz model ve varsayımlar](PROGRESSION_ECONOMY.md)

## Regresyon ve kalıcılık

| Çalıştırılan kontrol | Sonuç |
|---|---|
| Ana sahne, silahlar, kalkan, yükseltme, profil ve arayüz | 614 kontrol geçti |
| Yakın/menzilli yapay zekâ, destek, kalkan, uzamsal ayırma, havuz ve boss saldırı hazırlığı | 30 kontrol geçti |
| Kariyer, görevler, modlar, kademesiz iki pilot, yıldızları tekrar kazanma | 763 kontrol geçti. İlk geçişte 812 yıldız, 71 gerçek tekrar savaşında kalan 88 yıldız kazanıldı |
| Premium, Market, reklam yerleşimleri | Sırasıyla 193, 50 ve 23 kontrol geçti |
| Süreç yarışı ve kayıt kurtarma | İki süreç aynı tur ve satın almayı denedi. Tek ödeme, tek alım, iki bağımsız turun korunması ve kesilmiş yazımdan kurtarma doğrulandı |
| Python ve pazarlama | 52 analiz/QA testi ve 9 pazarlama testi geçti |
| Gerçek çizim | Windows'ta dört kalabalık ve dokuz kalite/FPS kombinasyonu, Android'de üç kalite ve dört kalabalık yoğunluğu ölçüldü |

0.8.0’daki yakalama, hazne, bırakış ve kusursuz karşılık kontrolleri önceki sürüme aittir. 709 eski kontrol ve 18 rota Faz 8C ref’inde yeniden çalıştırılabilir. Yeni savaşın sonuçları yukarıdaki ayrı paketlerle elde edildi. Şema 4 eski puanları tarihçeye taşır. Haklar, makbuz özetleri, kozmetik sahipliği, kazanılmış ve ücretli kristaller ayrı ayrı korunur. Yeni savaşa 1. seviyeden, kredi ve kalıcı kademe sıfır olarak başlanır. Oyunun bilet ve sonuç işlemi ödülü, yıldızı, açılışı ve rekoru atomik yazar. Açıkça başlatılan yerel oyun testinin şeması 3, normal oyunda kayıt dışıdır. [Kabul kayıtları](qa/phase9/test-summary.json) · [Geçiş noktası](https://github.com/ilker-Akbal/VOLLEYWAKE/commit/385a58750eab0f104c0653eab65cea05520141e3)

## Uzun savaş ve performans

Her mod gerçek savaş koduyla 3.600 aktif saniye ilerletildi. Bu süreler hızlandırılmış sabit adımlı simülasyondur. Kariyerde 73 tur ve 7 boss, Endless’ta bir tur ve 62 boss, Boss Rush’ta 4 tur, 517 boss ve 3 doğal ölüm kaydedildi. Gözlenen en yüksek toplam mermi sayısı sırasıyla 15, 66 ve 26 idi. [Uzun koşu sayaçları](qa/phase9/ladder-soak.json)

Kalabalık ölçümü 60 Hz fizik, Standard kalite ve 60 FPS çizim hedefiyle yapıldı. Her yoğunlukta bir saniye ısınma ve 360 ölçüm adımı vardır. Aynı anda belirtilen sayıda canlı düşman korunur. İmha edilenler havuzdan yeni doğum kimliğiyle geri gelir. Fizik p95, bütün simülasyon adımını ve kadroyu tamamlama maliyetini içerir. Kare p95 uygulamanın ardışık çizim kareleri arasındadır.

| Eşzamanlı düşman | Windows FPS / kare p95 / fizik p95 (ms) | Android emülatörü FPS / kare p95 / fizik p95 (ms) |
|---:|---:|---:|
| 30 | 59,8 / 16,85 / 0,40 | 53,6 / 26,14 / 0,49 |
| 60 | 59,8 / 16,94 / 0,58 | 49,4 / 29,72 / 0,75 |
| 100 | 59,8 / 16,94 / 0,82 | 50,8 / 28,76 / 0,77 |
| 150 | 59,8 / 17,14 / 1,41 | 49,9 / 30,82 / 1,04 |

Windows ölçümü NVIDIA GeForce RTX 3050 6GB Laptop GPU, OpenGL Compatibility ve 450 × 800 pencerede yapıldı. Android ölçümü API 36, x86_64, 16 KiB sayfa, 720 × 1280, 280 dpi, üç sanal çekirdek ve host GPU çeviricisiyle alındı. Normal kariyer grupları aynı anda 3–9 düşman gönderir. Sınırlı refakatçi ve çağrılar için ek alan vardır. Olağan oyun için havuz üst sınırı 30’dur. 60, 100 ve 150 yalnız stres senaryolarıdır. Bu emülatörde 30 düşmanlı Standard stres koşusu ortalama 53,6 FPS verdi. Fiziksel telefonlarda sürdürülebilir yoğunluk ayrıca ölçülmelidir. [Windows ölçümü](qa/phase9/enemy-crowd-desktop.json) · [Android ölçümü](qa/phase9/device16k.json)

Ayrı Windows çizim testinde Low, Standard ve High ile 30/60/120 FPS hedeflerinde 420 fizik adımı oynatıldı. Başlangıçtaki 60 adımdan sonra p95 kare aralığı 30 FPS için **33,446–33,463 ms**, 60 FPS için **16,747–16,774 ms**, 120 FPS için **8,456–8,479 ms** aralığındaydı. Dokuz koşunun fizik özeti aynıydı. Odak kaybıyla kesilen deneme, başlangıç tohumundan tekrar çalıştırılır. [Dokuz koşunun ham ölçümü ve özetleri](qa/phase9/render-matrix.json)

Android araştırma APK’sında SurfaceFlinger kayıtları doğrudan sunulan yüzeyden alındı. Aktif savaş için dört yaklaşık bir saniyelik pencere kullanıldı. Tablodaki savaş p95’i bu pencerelerdeki en yüksek p95’tir.

| Kalite | Market FPS | Premium önizleme FPS | Aktif savaş FPS | Savaş p95 (ms) |
|---|---:|---:|---:|---:|
| Low | 44,42 | 60,00 | 60,01 | 20,06 |
| Standard | 59,99 | 60,00 | 59,01 | 33,30 |
| High | 60,00 | 59,75 | 59,73 | 18,27 |

## Paket ve ticari doğrulama

Yerel çıktılar proje kökünde `build/phase-9` altındadır. Oynanabilir paketlerin kaynak ref’i `8919cca202e9ff453e29b9a08e0545274d87eb64`. Dosya kontrol toplamları aynı içeriğin incelemede ve cihazda kullanılabilmesi için kaydedildi. [Dosya boyutları ve SHA-256](qa/phase9/release-hashes.json)

| Dosya | Bayt | Kullanım |
|---|---:|---|
| `windows/VOLLEYWAKE.exe` | 111.834.896 | Windows oyun paketi |
| `android/VOLLEYWAKE-research-debug.apk` | 59.588.114 | SDK’sız araştırma ve çevrimdışı oyun |
| `android/VOLLEYWAKE-monetization-test.apk` | 73.852.803 | Demo reklam ve Billing testi |
| `android/VOLLEYWAKE-verification-release.apk` | 61.926.381 | Release köprü doğrulaması |
| `android/VOLLEYWAKE-verification-release.aab` | 61.774.146 | Demo kimlikli release splitleri |
| `android/VOLLEYWAKE-production-local.aab` | 55.726.379 | Ana uygulama kimliğiyle yerel imzalı AAB |

Windows exe GL Compatibility ile 120 kare çalıştı. APK’larda v2/v3 imzası, ZIP 16 KiB hizalaması ve iki ABI’nin ELF segmentleri doğrulandı. AAB’lerde iki Java imza okuyucusu, bundletool doğrulaması, cihaz splitlerinin imzası/hizalaması ve kurulumları geçti. Her iki release paketi geçici yerel anahtarla imzalandı. Araştırma APK’sı uçak modunda Market, premium önizleme ve savaşı açtı. Demo ve doğrulama paketleri yerel Billing köprüsüne ulaştı. [Paket denetimleri](qa/phase9/package-checks.json)

16 KiB cihazda gerçek Billing Library instrument sonucu bağlantı **3**, ürün ve sahiplik sayıları **0 / 0** oldu. Play Store bulunan, oturum açılmamış ayrı 4 KiB sanal cihazda bağlantı **3**, ürün ve sahiplik sayıları **0 / 0** oldu. İki koşuda da gerçek işlem sayısı sıfırdı. [16 KiB kurulumlar](qa/phase9/device16k.json) · [4 KiB Play koşusu](qa/phase9/device-play.json)

Google Play Billing 9.1.0, StoreKit 2 kaynağı ve sekiz SKU korunur. Araştırma varyantı SDK’sızdır. Monetizasyon testi UMP sonrasında resmî demo reklamlarını kullanır. Üç uygun doğal bitişte bir interstitial fırsatı, tam ekranlar arasında 120 saniye ve isteğe bağlı ödüllü reklam kuralları geçerlidir. Aktif savaş banner’ı varsayılan kapalıdır. Yerel production AAB’de tahsilat ve canlı reklam kapalıdır. Bu sürümün oyun ve satın alma kaydı cihazdadır. [Sunucusuz satın alma tasarımı](BILLING_SETUP.md)

## Görseller ve yeniden üretim

İki dil için **30 gerçek oyun görüntüsü**, 270. seviyedeki komutan savaşından iki kesintisiz 12 saniyelik, 540 × 960, 30 FPS kayıt ve iki 13,8 saniyelik tanıtım videosu üretildi. Ekran görüntüsü dizini seviye, tohum, sayfa ve aktif zamanı saklar. Kullanıcı profili çekimlerde kullanılmadı. İki dilli geliştirici sitesi, mağaza galerileri, ilan metni ve basın kiti yeni savaş sistemini gösterir. Yerel sitede sekiz dil/ekran kombinasyonu ve 134 yerel bağlantı kontrol edildi. Beş dağıtım arşivi yerelde doğrulandı. [Çekim dizini](media/phase9/capture-index.json) · [Tanıtım videosu](../marketing/website/media/tr/trailer.mp4) · [Site kontrolü](qa/phase9/web-checks.json)

[Ana ekran](media/phase9/home-tr.png) · [Kariyer haritası](media/phase9/map-progress-en.png) · [Geliştirmeler](media/phase9/upgrades-en.png) · [Endless açılışı](media/phase9/unlock-10-tr.png) · [Boss Rush açılışı](media/phase9/unlock-30-tr.png) · [Yakın dövüş](media/phase9/melee-contact-tr.png) · [Topçu saldırı uyarısı](media/phase9/artillery-tr.png)

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\Test.ps1 -Suite full
powershell -ExecutionPolicy Bypass -File .\tools\Benchmark.ps1
& 'C:\Dev\Godot\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script res://tests/credits_clock.gd
python -B tools/campaign_economy.py
powershell -ExecutionPolicy Bypass -File .\tools\Capture.ps1
powershell -ExecutionPolicy Bypass -File .\tools\Export.ps1
python -B tools/admob/verify_bundles.py
python -B tools/billing/build_probe.py
python -B tests/android_phase_eight.py --profiles --bundle-splits --run-label local --probe build/phase-9/qa/billing-probe.apk
python -B tests/android_phase_eight.py --play-store --run-label local --probe build/phase-9/qa/billing-probe.apk
```

## Açık saha doğrulamaları

Fiziksel Android ve iPhone performansı, uzun cihaz oturumunda ısınma, pil, titreşim, güvenli alan ve dokunma hissi ölçülmedi. Windows’taki 120 FPS sonucu yüksek yenilemeli telefonda performans onayı sağlamaz. İnsan katılımcılarla öğreticiyi bitirme, modları keşfetme ve uzun vadeli tekrar oynama ölçümleri bekliyor. Apple için macOS/Xcode derlemesi, imzalı iOS arşivi ve StoreKit Sandbox işlemi yapılmadı. Yayıncı Play lisans alımı, gerçek fiyat ve tahsilat, canlı reklam ve mağaza yayını açık kalemlerdir. [iOS hazırlığı](IOS_BUILD_GUIDE.md) · [Play lisans testi](PLAY_CONSOLE_SETUP.md)

Faz 9, 0.8.0 kaynağı `385a587` üzerinden `phase-9-campaign` dalında hazırlandı. İnceleme hedefi `phase-8c-serverless` dalıdır. [Açık Faz 8C PR’ı](https://github.com/ilker-Akbal/VOLLEYWAKE/pull/2)
