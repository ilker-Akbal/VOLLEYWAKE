# VOLLEYWAKE

VOLLEYWAKE Android ve iOS için tek parmakla oynanan çevrimdışı bir istasyon savunma oyunudur. Sürüm 1.0.0, Android versionCode 14, TestFlight build 21, ana paket kimliği `com.gerigonder.arcade`, iç proje adı `GeriGonder` ve profil yolu `user://profile.json`. İlk açılış sistem diline göre Türkçe veya İngilizcedir. Desteklenmeyen dillerde İngilizce açılır.

## Çalıştırma

Proje kökü `C:\Dev\geri-gonder`. Motor `C:\Dev\Godot\Godot_v4.7.2-stable_win64_console.exe`, sürüm `4.7.2.stable.official.ed1daf0bf`. Başlangıç sahnesi `scenes/game/main.tscn`. Windows PowerShell 5.1 ile proje kökünde çalıştırın.

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\Run.ps1
powershell -ExecutionPolicy Bypass -File .\tools\Run.ps1 -Seed 4981
powershell -ExecutionPolicy Bypass -File .\tools\Run.ps1 -Editor
powershell -ExecutionPolicy Bypass -File .\tools\Run.ps1 -Playtest
powershell -ExecutionPolicy Bypass -File .\tools\Test.ps1 -Suite full
powershell -ExecutionPolicy Bypass -File .\tools\Test.ps1 -Suite smoke
powershell -ExecutionPolicy Bypass -File .\tools\Test.ps1 -Suite soak
powershell -ExecutionPolicy Bypass -File .\tools\Benchmark.ps1
powershell -ExecutionPolicy Bypass -File .\tools\Capture.ps1
powershell -ExecutionPolicy Bypass -File .\tools\Export.ps1
powershell -ExecutionPolicy Bypass -File .\tools\AndroidQA.ps1
```

`tools/Export.ps1` Windows EXE, araştırma ve monetizasyon testi APK’ları, doğrulama APK/AAB’si ve yerel release AAB üretir. Çıktı `build/release/1.0.0-build14` altındadır. Temiz importu, Windows açılışını, Android imza ve hizalamasını kontrol eder. AAB splitleri ve test cihazları için ek komutlar teslim raporundadır. Yayıncı imzası için `tools/Build-Release.ps1 -Config`, Mac derlemesi için `bash tools/build-ios.sh` kullanın. [Yayıncıya devir](docs/PUBLISHER_HANDOVER_TR.md) · [1.0.0 doğrulaması](docs/PHASE_11_RELEASE_REPORT.md)

## Mimari

- Typed GDScript ve GL Compatibility kullanın. Fizik 60 Hz, rastgele kararlar oturumun tohumlu RNG’sinden gelir. `RunSession` kariyer, Endless, Boss Rush, alıştırma ve sekiz görevin ortak simülasyonunu ve durum geçişlerini yönetir.
- Dünya desteleri, rota, zorluk bantları, krediler ve 160 kalıcı kademe `resources/balance/campaign.tres` içindedir. `CampaignLevel` seviye ve yıldız hedeflerini, `Career` fiyatları, açılışları ve kazanılan krediyi çözer. Dünya haritasını 30 hücrelik sayfalar halinde tutun. [Kariyer tasarımı](docs/CAMPAIGN_DESIGN.md)
- `StationController` basılı tutuşla ateşi, yönlendirmeyi, başlangıç ekipmanını ve geçici seçimleri yönetir. Parmak bırakıldığında, odak kaybında ve menü geçişinde ateş kesilir. Destek dronu ve bıçaklar üç ortak yükü kullanır. Yükleri aktif silah isabetleri doldurur. `WaveDirector` saldırı uyarılarını ve zayıf nokta pencerelerini, `ProjectileField` havuzları, süpürülmüş çarpışmaları ve durum etkilerini yürütür. Geçerli ilk doğrudan isabetler yük harcayan destekleri besler. Alan, zincir ve yardımcı atışlar yeniden dolum üretmez. 10 silah, 20 destek ve 10 evrimin kataloğu `resources/balance/arsenal.tres` içindedir. [Savaş tasarımı](docs/COMBAT_REDESIGN.md)
- Yakın ve menzilli aile parametreleri `resources/enemies/` altındadır. Temas hasarını saldırı zamanlayıcısıyla, kalkan engelini yön ve dayanıklılıkla çözün. Izgara, yer ayırma, nesne havuzu ve doğum kimliklerini koruyun. Üretim sınırı 30, yalnız araştırma stresinde 150 düşmana çıkılır.
- `OrbitInput` ilk işaretçiyi, arenada hedefe dokunmayı, arena altındaki nispi dönüş şeridini, dokunma/fare eşliğini ve odak kaybında iptali korur. Dikey referans 1080 × 1920, masaüstü penceresi 450 × 800’dür. Mobil varsayılan 60 FPS, 120 seçimi için ölçülen yenileme en az 119 Hz olmalıdır. Görsel kalite seçeneklerini simülasyondan bağımsız tutun. Eski düşman atışları `tools/bake_bolts.gd` ile üretilir. Oyuncu mühimmatı ve sesi `tools/bake_combat.py`, savaş ortamı ve isabet atlası `tools/bake_polish.py` ile yeniden hazırlanır.
- Görünen metinleri `resources/i18n/en.tres` ve `tr.tres` içine ekleyin. Görüntüler ve sesler savaş sinyallerini dinler. Haricî varlıkların kaynak ve lisanslarını kaydedin.
- `ProfileStore` tek tur biletiyle yıldız, ilk ödül, kredi, kristal, rekor ve açılışları atomik olarak kaydeder. Beklenen kademeyi ve kuşanılan yuvaları işlem kilidi altında doğrulayın. Şema 5 ilk yazmada şema 4 profilini yedekler; 0.8.0 ve önceki kayıtları okur. Eski puanlar tarihçede korunur. [Kalıcı kademeler](docs/UPGRADE_SYSTEM.md) · [Ekonomi](docs/PROGRESSION_ECONOMY.md)
- `PlaytestSession` yalnız oyuncu açıkça başlattığında `user://playtests/` altına yerel CSV yazar. Otomasyon geçici profil veya bellek kullanır. Ham oyuncu verisi, oluşan paketler, önbellekler, keystore dosyaları ve makineye özel tanımlayıcılar Git dışında tutulur.

## Ticari sınırlar

Misafir oyun çevrimdışı başlar, yerel otomatik kayıt sürer. Spark yapılandırmasında isteğe bağlı anonim, Google veya Apple kimliğiyle yalnız sahibine açık Firestore kariyer yedeği vardır. Yıldız, krediyle alınan donanım ve kalıcı yükseltmeler öğe bazında birleşir. İstemcinin yazdığı `sparkProgress` belgesinden bakiye, ücretli hak veya makbuz içe aktarmayın. Oyun kotadan ve bağlantıdan bağımsız çalışır. Kalıcı ürün geri yüklemesi mağazanın kriptografik doğrulamasını gerektirir. Yeni ticari işlemler için güvenilir sunucu koşulu korunur. iOS işlem hizmeti Workers Free ve iki AB D1 veritabanını kullanır. Sandbox checkout için sunucunun onayı ve StoreKit’in doğruladığı sandbox ortamı gerekir. Android’de `cloud_transactions` kapalıdır. Sekiz SKU ile sandbox cüzdan ayrımı sürer. [Hesap ve veri işlemleri](docs/ACCOUNTS_RELEASE_TR.md)

Araştırma paketinde reklam ve Billing SDK’sı bulunmaz. Test varyantı UMP izni ve uygun yüzey sonrasında resmî demo reklamları kullanır. Üç uygun doğal bitişte bir interstitial fırsatı vardır. Tam ekranlar arasında en az 120 saniye geçer. Savaş banner’ı varsayılan kapalıdır. Geçerli `remove_ads` hakkı banner ve interstitial yüklemelerini durdurur. iOS build 20 yayıncı reklam birimlerini UMP sonrasında kullanır. Uygun gönüllü reklam iOS’ta dört kristal verir. Üretim checkout izni sunucuda `open` olarak hazırlanmıştır; gerçek checkout için Apple üretim API kontrolünün de başarılı olması gerekir. İlk yayın öncesi son kontrolde Sandbox izin verdi, üretim izin vermedi. [Güncel yayın hazırlığı](docs/POST_SUBMISSION_RELEASE_TR.md) [iPhone kabulü](docs/BUILD_20_DEVICE_ACCEPTANCE_TR.md)

## Kabul ve Git

300 karşılaşmanın kazanma rotalarını, 10/30 açılışlarını, eski profilin taşınmasını, yinelenen işlemleri ve üç modun birer saatlik simülasyonlarını çalıştırın. Başarısız komut sıfırdan farklı çıkmalıdır. Cihaz ölçümünü donanımı, çiziciyi, örnek süresini ve yöntemini belirterek raporlayın. İnsan davranışını veya fiziksel cihaz performansını emülatör ve sentetik pilot sonuçlarından çıkarmayın.

Kabul edilen 0.8.0 geri dönüş noktası `385a58750eab0f104c0653eab65cea05520141e3`, dalı `phase-8c-serverless`. Önceki savaşın 709 kontrolü ve o dönemin 18 rotası bu ref’te çalışır. 1.0.0 için doğrulanmış main tabanı `df791b38869233c8c49bf3143f5b570bd66aebd6`, dal `phase-11-release`. PR hedefi main. Gönderilecek ref’i önce denetleyin. Kullanıcı onayı olmadan birleştirme yapmayın.

```powershell
python -B tools/audit_git.py phase-11-release
```
