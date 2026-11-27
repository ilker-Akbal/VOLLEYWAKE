# VOLLEYWAKE 0.9.1 · Basılı tutarak ateş

26 Kasım 2026 · Faz 9, ek 03 · Android versionCode 10 · Godot 4.7.2 Stable

0.9.0’ı deneyen bir oyuncu, istasyonun müdahale olmadan kariyerde ilerlediğini bildirdi. 0.9.1’de oyuncu arenaya basarak ateşi başlatır, çekirdeğin çevresinde sürükleyerek namluyu yönlendirir ve kaldırarak ateşi keser. Ücretsiz pilot bu kontrollerle on dünyadaki **300 seviyeyi geçti ve 900 yıldız topladı**. Azami donanımla hiç dokunmayan istasyon, 28 denemenin tamamında yenildi. [Türkçe oynanış](../marketing/website/media/tr/trailer.mp4) · [Seviye sonuçları](qa/phase9-control/campaign-routes.json)

## Kontrol ve savaş

İlk geçerli dokunuş veya sol fare düğmesi silahları yönetir. Oyuncu boşluğa da ateş edebilir. Nişan yardımı yalnız parmağın yönündeki 7,5° yarım konide arar ve atışı en çok 3,75° çevirir. Namlu, işaretçi ve ışın sürüklemeyi izler. İkinci parmak, HUD düğmeleri ve çekirdek merkezindeki 44 birimlik alan ateş başlatamaz. Kontrolü alan parmak merkeze girince ateş kesilir ve aynı parmak dışarı çıktığında yeniden başlayabilir. Duraklatma, odak kaybı, XP seçimi ve tam ekran reklam veya satın alma geçişi işaretçiyi bırakır. Savaşa dönüşte yeni bir basış gerekir. [Girdi yolu](../scripts/core/run_session.gd) · [Ana sahne kabul testleri](../tests/station_suite.gd)

| Silah ailesi | Oyuncu basılı tuttuğunda |
|---|---|
| Pulse Cannon / Gatling | Pulse namlunun yönüne düzenli ateş eder. Gatling daha sık atışla yakın tehdidi takip eder. |
| Railgun / Scatter | Railgun tek hatta zırh deler. Scatter nişan doğrultusuna yelpaze açar. |
| Plasma / Frost | Plasma çarpma çevresine alan hasarı verir. Frost vurduğu düşmanı yavaşlatır. |
| Beam Laser / Tesla | Işın çizgisinin kestiği ilk gemiye değer. Tesla öndeki hedefe vurup menzilindeki ikinci hedefe sıçrar. |
| Homing Missiles / Combat Drone | Füze fırlatılırken nişandaki gemiye kilitlenir. Silah dronu yörüngedeki konumundan ileri sektördeki tehdide ateş eder. |

Parmak kalkınca ışın kapanır ve silahlar yeni mermi üretmeyi keser. Fırlatılmış mermiler kalan uçuşlarını tamamlar. Kalkanın dönüşü, bariyer ve onarım sürer. Destek dronu ve yörünge bıçakları en fazla üç ortak yük taşır. Her doğrudan silah isabeti bir yük yeniler. Düşmanlar yaklaşmaya ve saldırıya devam eder. Doğrudan isabeti olmayan turun yerel makbuzu sıfırdır. Dayanma görevleri süreye ek olarak, aralarında en az 1,5 saniye bulunan isabetli salvolar gerektirir. [Silah ve destek değerleri](COMBAT_REDESIGN.md) · [Ödül kaydı](../scripts/services/profile_store.gd)

## Öğretici, kayıt ve denge

İngilizce ve Türkçe öğretici ilk basışı, sürüklemeyi, bırakışı ve yaklaşan gemilerin imhasını savaşta gösterir. İlk XP seçiminde oyuncu yeni bir silah veya destek alır. İlk zaferin ardından atölye kazanılan krediyle kalkanı satın alıp kuşanmaya götürür. Öğretici basma, yön değiştirme, bırakma, isabet ve bir güç seçimini gördüğünde tamamlanır. 0.9.0 profilindeki kariyer, kalıcı kademeler, kozmetikler, haklar, satın alma kayıtları ve iki kristal bakiyesi korunur. Yeni öğretici durumu aynı şema 4 profilinde saklanır. [Kariyer akışı](CAMPAIGN_DESIGN.md) · [İngilizce metinler](../resources/i18n/en.tres) · [Türkçe metinler](../resources/i18n/tr.tres)

Yedi zorluk bandında grup büyüklüğü, dayanma hedefleri, hız ve baskı yeniden ayarlandı. Başlangıç Pulse atış aralığı 0,53 saniye, mermi hızı saniyede 845 oyun birimi oldu. Ücretsiz ilk seviye 31,53 saniyede 125 kredi verdi. İlk yörünge kalkanı 100, ilk gövde kademesi 110 kredidir. Normal kariyer dalgalarında 5.221 yakın ve 1.651 menzilli gemi doğdu. Yakın dövüş payı %76,0 oldu. [Yedi bandın değerleri ve süreleri](DIFFICULTY_CURVE.md)

## Kabul sonuçları

| Deneme | Sonuç |
|---|---|
| Kariyer, yeni ücretsiz hesap | Her seviyede gerçek dokunma ve sürükleme olaylarıyla 300/300 zafer. İlk geçişte 798 yıldız. 76 seviyede 84 tekrar sonunda 900/900. |
| Oyuncu girdileri | İlk 300 galibiyette 6.194 basış, 52.611 sürükleme, 4.706 açık bırakış ve 6.527 hedef değişimi. Seçim ve sonuç ekranları da o anki tutuşu keser. |
| Azami donanımla hareketsiz | 160 kalıcı kademe, üç ayarlı silah ve dört destek birleşimi yedi seviyede denendi. 28 yenilgi, sıfır aktif salvo, kredi, kristal, yıldız ve seviye açılışı. |
| Yükseltmesiz karşılaştırma | Sekiz seviyede de hareketsiz istasyon yenildi. Örneğin seviye 240’ta 20,37 saniyede düştü. Aynı başlangıçta nişan alan pilot 83,53 saniyede 60 canla kazandı. |
| Modlar | Her modda 3.600 aktif saniye. Kariyerde 72 tur ve 7 komutan, Endless’ta tek tur ve 64 komutan, Boss Rush’ta 4 tur, 499 komutan ve 3 yenilgi. |
| Ana sahne ve kalıcılık | 649 istasyon, 30 düşman yapay zekâsı, 1.140 kariyer, 193 premium, 50 Market ve 23 reklam kontrolü geçti. Eşzamanlı işlem ve kayıt kurtarma kontrolleri, 52 Python ve 9 pazarlama testi geçti. |

Pilot üretimdeki işaretçi yolunu kullanır. Tohum her seviyede 49100 + seviye olarak verildi. Ekipman oyun kredisiyle alındı, güçler ekranda sunulan seçeneklerden seçildi. Yeni ışın geometrisiyle yüksek isabet isteyen son yıldızlar için pilot Beam, Tesla ve Critical Module’ü kuşandı. Boss Rush komutan kredisinin ayarlanmasından sonra üç dakikalık gerçek saat örneğinde aktif dakika başına kariyer 152,34, Endless 230,25 ve Boss Rush 304,73 kredi verdi. Endless ve Boss Rush’ın kariyere oranları aktif sürede 1,51× ve 2,00×, seçim ve menü süreleri dahil 1,62× ve 1,84× oldu. [Test özeti](qa/phase9-control/test-summary.json) · [Pilot](../tests/station_pilot.gd) · [Uzun savaşlar](qa/phase9-control/ladder-soak.json) · [Ekonomi ve model sınırları](PROGRESSION_ECONOMY.md)

## Görüntü ve kare süreleri

Windows 11 Home, Core i7-13700H ve GeForce RTX 3050 6 GB Laptop GPU üzerinde GL Compatibility ile 450 × 800 pencerede ölçüm yapıldı. Düşük, Standart ve Yüksek kalitenin 30/60/120 FPS seçeneklerinde 420 sabit fizik adımı oynatıldı. Dokuz denemede basış, sürükleme, bırakış ve 12 salvo aynı simülasyon özetini verdi. Her örnek bir başlangıç ısınması ve yaklaşık altı saniyelik ölçüm içerir. [Her kalite ve hızın kare süreleri](qa/phase9-control/render-matrix.json)

| Windows’ta sürekli düşman | Ortalama FPS | Kare süresi p95, ms | Fizik süresi p95, ms |
|---:|---:|---:|---:|
| 30 | 59,83 | 16,842 | 0,362 |
| 60 | 59,83 | 16,841 | 0,438 |
| 100 | 59,84 | 16,844 | 0,548 |
| 150 | 59,84 | 16,871 | 0,845 |

Normal savaş aynı anda en fazla 30 düşman tutar. 60, 100 ve 150 düşman araştırma stres sahnesinde sürekli yenilendi. [Windows yoğunluk ölçümü](qa/phase9-control/enemy-crowd-desktop.json)


### Android’de sürüm karşılaştırması

Aynı Android 16 emülatörü üzerinde önce son 0.9.1 araştırma APK’sı, sonra SHA-256 değeri doğrulanmış 0.9.0 araştırma APK’sı kuruldu. Sistem x86_64, API 36, 16 KiB sayfa, 720 × 1280, 280 dpi ve 60 Hz’di. GL Compatibility, ana makinedeki RTX 3050 üzerinden OpenGL ES 3.1 kullandı. Her kalite için ana sahnede Android basma, sürükleme ve bırakma olayları gönderildi. SurfaceFlinger, savaşın açık olduğu dört ayrı birer saniyelik pencerenin sunum aralıklarını ölçtü. Ortalama FPS tüm geçerli aralıklardan, p95 ise dört pencerenin en yüksek p95 değerinden hesaplandı. [İki sürümün ham ölçümleri](qa/phase9-control/device16k.json)

| Olağan savaş | 0.9.0 FPS | 0.9.1 FPS | 0.9.0 p95, ms | 0.9.1 p95, ms | Kare aralığı sayısı, önce / sonra |
|---|---:|---:|---:|---:|---:|
| Düşük | 59,99 | 58,30 | 18,27 | 32,83 | 246 / 242 |
| Standart | 60,00 | 59,47 | 18,43 | 19,38 | 247 / 244 |
| Yüksek | 59,25 | 59,78 | 21,34 | 18,30 | 243 / 243 |

İlk eşleşmede Düşük ayar ortalaması 1,69 FPS düştü ve en yavaş pencerenin p95 değeri 32,83 ms’ye çıktı. Standart ve Yüksek ayarlarda ortalama fark 0,53 FPS’yi aşmadı. İlk 0.9.1 yoğunluk koşusunda 30/60/100/150 düşman sırasıyla 44,54 / 38,19 / 41,82 / 42,32 FPS verdi. Bu ölçümü sınamak için kurulum sırası ters çevrilerek iki ek eşleşme çalıştırıldı.

Aynı 16 KiB emülatörde iki sürüm 0.9.0 → 0.9.1 → 0.9.1 → 0.9.0 sırasında temiz kuruldu. Her yoğunlukta başlangıç ısınmasının ardından 360 fizik adımı ölçüldü. 0.9.0’ın yerleşik stres testi otomatik ateşi, 0.9.1’inki basılı tutarak ateşi kullandı. Her koşudan sonra Düşük kalitedeki olağan savaş, sistem dokunuşlarıyla dört kez birer saniye ölçüldü. Aşağıda hiçbir koşu dışarıda bırakılmadı. [Dönüşümlü ölçümlerin FPS, p95 ve fizik kayıtları](qa/phase9-control/android-density-pair.json)

| Kurulum sırası | 30 düşman FPS | 60 düşman FPS | 100 düşman FPS | 150 düşman FPS | Ardından Düşük savaş FPS | Düşük p95, ms |
|---|---:|---:|---:|---:|---:|---:|
| 1. kurulum · 0.9.0 | 14,11 | 8,87 | 18,47 | 20,84 | 53,96 | 34,56 |
| 2. kurulum · 0.9.1 | 51,29 | 57,60 | 56,22 | 56,65 | 60,03 | 18,15 |
| 3. kurulum · 0.9.1 | 48,62 | 45,96 | 39,99 | 44,79 | 59,76 | 18,52 |
| 4. kurulum · 0.9.0 | 56,61 | 51,08 | 51,72 | 51,57 | 59,96 | 18,52 |

0.9.1’de ilk Düşük kalite ölçümünde görülen uzun kareler iki tekrarda görülmedi. İki tekrarda da olağan savaş yaklaşık 60 FPS verdi. Eşzamanlı 30 düşmanı sürekli sahnede tutan stres testi 0.9.1’de 48,62–51,29 FPS verdi. Aynı 30 düşmanda 0.9.0’ın ilk ve son koşuları 14,11 ve 56,61 FPS verdi. Kalabalık sahnelerin 60 FPS hedefi emülatörde tutarlı biçimde karşılanmadı. Bu koşular, iki sürüm arasında kalıcı bir performans farkı saptamaya yetmiyor. Fiziksel telefonlarda eşdeğer bir sürüm karşılaştırması yapılmadı.

Araştırma APK’sı uçak modunda Market’i ve savaşı açtı. Android giriş katmanında basış, sürükleme ve bırakış gönderildi. Nişangâhın 32 noktalı çevresinde ilk konumda basışın 28, ikinci konumda sürüklemenin 29 noktası görüldü. Bırakışta iki konumda da sayı sıfıra indi. Üç APK ve iki AAB’nin beşer parçalık kurulumu Market, premium ve kostüm ekranlarına ulaştı. [Android dokunma kareleri](qa/phase9-control/android-touch.png)

Play Store yüklü, oturum açılmamış 4 KiB cihazda imzalı monetizasyon test APK’sı açıldı. Ayrı test uygulaması gerçek Billing Library’ye bağlanmayı denedi. Bağlantı kodu 3, katalog ve hak sorgularının her biri -1 döndü. Ürün, hak ve satın alma sayıları sıfırdı. [Play Store ve Billing ölçümü](qa/phase9-control/device-play.json)

## Oynanış videosu

Seviye 91, Zehirli Bulutsu, tohum 88009. İngilizce ve Türkçe sürümler gerçek Godot arenasında ayrı ayrı çekildi. Her çekim 540 × 960 çözünürlükte, 30 FPS ve kesintisiz 12 saniyedir. Kontrol girdilerini pilot gönderdi. Temiz kayıtlar sessizdir. Fragmanlarda oynanışın ardından 1,8 saniyelik kapanış gelir. [Türkçe fragman](../marketing/website/media/tr/trailer.mp4) · [İngilizce fragman](../marketing/website/media/en/trailer.mp4) · [Dört oynanış karesi](qa/phase9-control/input-review.jpg)

| Kayıt zamanı | Görülen davranış |
|---|---|
| 0,00–1,20 sn | Düşmanlar ilerlerken istasyon boşta. 0 atış. |
| 1,23–5,23 sn | İlk basış ve yön değiştirme. Atış sayısı 29’a çıktı. |
| 5,27–6,97 sn | İlk bırakışta nişan işareti ve ışın kapandı. Atış sayısı 29’da kaldı. |
| 7,00–11,10 sn | İkinci basış ve sürükleme sırasında atış sayısı 65’e ulaştı. |
| 11,13 sn–son | İkinci bırakıştan kaydın sonuna kadar 65 atış. |

Her iki dilde de aynı karelerde aynı sayıda salvo ve atış kaydedildi. 30 oyun içi görsel yakalandı, 12 yerelleştirilmiş mağaza görseli ve iki fragman doğrulandı. Web sayfaları iki dilde dört ekran boyutunda çevrimdışı açıldı. 134 yerel bağlantı ve video oynatma denetlendi. [Kare ve nişan ölçümleri](qa/phase9-control/control-video.json) · [Kayıt ve kodlama komutları](../marketing/trailers/README.md) · [Video SHA-256 değerleri](../marketing/trailers/sources.json) · [Tarayıcı sonuçları](qa/phase9-control/web-checks.json)

## Teslim dosyaları

Paketler temiz bir çalışma kopyasındaki `c4c0fd600bc28fae625f5e791e56e756a0595c8c` oyun kaynağından üretildi. Aşağıdaki yollar proje kökündeki `build/phase-9/0.9.1/` dizinine göredir. Windows EXE gerçek ana sahneyi GL Compatibility çizicisiyle 120 kare çalıştırdı. Android paketlerinin asgari API düzeyi 24, hedef API düzeyi 36’dır. Ana paket kimliği `com.gerigonder.arcade` olarak korundu. [Bayt boyları ve tam SHA-256](qa/phase9-control/release-hashes.json) · [Android paket denetimleri](qa/phase9-control/package-checks.json)

| Teslim | Yerel dosya | SHA-256 başlangıcı |
|---|---|---|
| Windows | `windows/VOLLEYWAKE.exe` | `cc617616843c` |
| Android araştırma APK | `android/VOLLEYWAKE-research-debug.apk` | `3943d8617a8a` |
| Android monetizasyon test APK | `android/VOLLEYWAKE-monetization-test.apk` | `cce03feb1c89` |
| Yerel release AAB | `android/VOLLEYWAKE-production-local.aab` | `5cdbd0e6e576` |

Temiz videolar `media/VOLLEYWAKE-gameplay-tr.mp4` ve `media/VOLLEYWAKE-gameplay-en.mp4` dosyalarındadır. Üç APK için v2/v3 imzası, 16 KiB ZIP hizalaması ve iki mimarideki ELF yükleme bölümleri doğrulandı. Yerel release ve doğrulama AAB’leri bundletool ile denetlendi. Yerel release geçici anahtarla imzalandı. Sekiz ürünlü Market yerel profil defterini kullanır. Araştırma APK’sı internet izni içermez. Monetizasyon test APK’sı UMP, resmî demo reklamları ve Google Play Billing 9.1.0 içerir. Yerel release paketinde gerçek tahsilat ve canlı reklam kapalıdır.

### Tekrarlamak için

PowerShell komutları proje kökünden çalıştırılır. Android testleri ayrı, geçici emülatörler açar. Karşılaştırma için önceki 0.9.0 araştırma APK’sı ilk teslim dizininden okunur.

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\Test.ps1 -Suite full
powershell -ExecutionPolicy Bypass -File .\tools\Benchmark.ps1
powershell -ExecutionPolicy Bypass -File .\tools\Export.ps1
python -B tools/admob/verify_bundles.py
python -B tools/billing/build_probe.py
python -B tests/android_phase_eight.py --profiles --bundle-splits --run-label final --probe build/phase-9/0.9.1/qa/billing-probe.apk --baseline-apk build/phase-9/android/VOLLEYWAKE-research-debug.apk
python -B tests/android_phase_eight.py --play-store --run-label final --probe build/phase-9/0.9.1/qa/billing-probe.apk
python -B tests/android_phase_eight.py --compare-crowds build/phase-9/android/VOLLEYWAKE-research-debug.apk --run-label dense-pair
```

Fiziksel Android’de uzun oturum, 120 Hz panel, dokunma gecikmesi ve titreşim ile iOS cihazı, Apple Sandbox ve Play lisans satın alımı saha doğrulaması bekliyor. 0.9.0’daki oyuncu bildirimi bu düzeltmeyi başlattı. 0.9.1 için yeni insan oturumu yapılmadı. Kontrol hissi insanlarla yeniden ölçülmeyi bekliyor. 20–40 saatlik ustalık hedefi için süre tahminleri pilot koşularına ve ekonomi modeline dayanıyor. [0.9.0 arşiv raporu](PHASE_09_REPORT.md)
