# VOLLEYWAKE

Android ve iOS için tek parmakla oynanan, çevrimdışı bir arcade roguelite geliştiriyoruz. Oyuncu gelen enerjiyi bir yay kalkanla toplar, nişan alır ve parmağını kaldırarak geri gönderir. İlk dil İngilizce, ikinci dil Türkçedir. Faz 2 aynı 120 saniyelik turda zamanlama, enerji türleri ve güç sinerjileri üzerine kuruludur.

## Çalıştırma

Proje kökü `C:\Dev\geri-gonder`. Godot sürümü `4.7.2.stable.official.ed1daf0bf`, dil typed GDScript ve çizici GL Compatibility. Aşağıdaki komutlar proje kökünde Windows PowerShell 5.1 ile çalışır.

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\Run.ps1
powershell -ExecutionPolicy Bypass -File .\tools\Run.ps1 -Seed 4981
powershell -ExecutionPolicy Bypass -File .\tools\Run.ps1 -Editor
powershell -ExecutionPolicy Bypass -File .\tools\Test.ps1
powershell -ExecutionPolicy Bypass -File .\tools\Test.ps1 -Suite full
powershell -ExecutionPolicy Bypass -File .\tools\Test.ps1 -Suite smoke
powershell -ExecutionPolicy Bypass -File .\tools\Test.ps1 -Suite soak
powershell -ExecutionPolicy Bypass -File .\tools\Test.ps1 -Visual
powershell -ExecutionPolicy Bypass -File .\tools\Export.ps1
powershell -ExecutionPolicy Bypass -File .\tools\Benchmark.ps1
powershell -ExecutionPolicy Bypass -File .\tools\Benchmark.ps1 -ReplayAudit
powershell -ExecutionPolicy Bypass -File .\tools\Capture.ps1 -Scene boss -Seed 72 -Boss architect
powershell -ExecutionPolicy Bypass -File .\tools\Run.ps1 -Playtest
powershell -ExecutionPolicy Bypass -File .\tools\TestPhase3.ps1
powershell -ExecutionPolicy Bypass -File .\tools\AnalyzePlaytests.ps1 -InputDir .\playtest-data
powershell -ExecutionPolicy Bypass -File .\tools\AndroidQA.ps1
powershell -ExecutionPolicy Bypass -File .\tools\PackagePlaytest.ps1
powershell -ExecutionPolicy Bypass -File .\tools\CapturePhase4.ps1
python -B tests/android_phase_five.py --avd Pixel_8 --port 5582
python -B tools/revenue.py --dau 100 --opportunities 2 --opt-in 0.5 --fill 0.8 --ecpm 3 --days 10 --completion 0.75
```

Motor yolu `C:\Dev\Godot\Godot_v4.7.2-stable_win64_console.exe`, başlangıç sahnesi `scenes/game/main.tscn`. 0.8.0 sürümünün versionCode değeri 8, uygulama kimliği `com.gerigonder.arcade` olarak korunur. İç proje adı önceki kullanıcı dizinini ve `user://profile.json` yolunu korur. Windows, SDK’sız araştırma APK’sı, monetizasyon testi ve geçici imzalı doğrulama AAB’si Faz 8C adayında `build/phase-8c` altında üretilir. [Faz 8C raporu](docs/PHASE_08C_REPORT.md) · [Android release rehberi](docs/ANDROID_RELEASE_GUIDE.md)

## Mimari ve kod

- Süreleri, kapasiteyi, enerji maliyetlerini ve dalga eşiklerini `GameBalance` ile `resources/balance/arcade.tres` üzerinden ayarla. Düşman özellikleri `resources/enemies/`, güç kademeleri `resources/upgrades/` altındadır.
- Kalkan davranışları `resources/equipment/`, oyun ve mücadele kuralları `resources/modes/`, görünüm fiyatları ve başarılar `resources/balance/economy.tres` altındadır. Her yeni mod aynı savaş simülasyonunu ve tur başına tek kalıcı ödül işlemini kullanır.
- `RunSession` durum geçişlerini ve tur istatistiklerini yönetir. `WaveDirector` saldırı yollarını zamanlar. `ProjectileField` süpürülmüş çarpışmaları, geri atışları ve sınırlı mermi havuzunu işler. `Loadout` kaynaktaki güçleri tek bir atışa uygular.
- Simülasyonu saniye cinsinden sabit fizik adımıyla ilerlet. Görsel efektleri ve sesleri oyun sinyallerinden besle. Oynanış rastgeleliğini oturumun tohumlu RNG’sinden al.
- Dokunma ve fareyi `OrbitInput` üzerinden geçir. İlk işaretçi sahipliği, merkez ölü bölgesi, odak kaybında iptal ve güvenli devam davranışlarını koru.
- Oyuncuya görünen metinleri `resources/i18n/en.tres` ve `tr.tres` kaynaklarına ekle. Yeni haricî varlıkların kaynağını ve lisansını kaydet.
- Fonksiyon parametreleri, dönüş değerleri ve oyun koleksiyonları için açık tipler kullan. Kişisel ilerlemeyi `ProfileStore` ile yaz. `PlaytestSession` yalnızca açıkça başlatılan yerel testte `user://playtests/` altına CSV yazar. Otomatik testler geçici dosya, tanıtım yalnızca bellek kullanır.
- Git geçmişini ve kullanıcı değişikliklerini koru. Derleme çıktıları, önbellekler, keystore dosyaları ve makineye özel kimlik bilgileri Git dışında tutulur. Bu fazdaki aktarım yetkisi yalnız özel `ilker-Akbal/VOLLEYWAKE` deposu içindir. Gönderilecek ref’i `python tools/audit_git.py <ref>` ile tarayın. Faz 8B birleşimi main üzerindedir. Faz 8C için `phase-8c-serverless` dalını ve ayrı PR kullanın.

## Mobil ve ürün hedefleri

Dikey referans 1080 × 1920, masaüstü penceresi 450 × 800. Fizik 60 Hz, çizim ekran yenilemesiyle çalışır. Temel mobil hedef 60 FPS, yüksek yenilemeli ekran hedefi 120 FPS’dir. Cihaz sonucu raporlarken donanımı, çiziciyi, ölçüm süresini ve ölçüm yöntemini yaz. Fiziksel cihaz performansı ve titreşim için cihaz testi gerekir.

Oyun ve kazanılmış ilerleme çevrimdışı çalışır. Araştırma kitinde reklam ve Billing SDK’sı yoktur. Test varyantı UMP sonrası resmî demo banner, üç uygun doğal bitişte bir geçiş fırsatı ve isteğe bağlı ödüllü reklam kullanır. Tam ekranlar arasında en az 120 saniye vardır. Savaş banner’ı yalnız geliştirici seçeneğidir. Geçerli remove_ads hakkı banner ve geçiş yüklemelerini durdurur. Doğrulanmış native işlem ve verilen içerik ProfileStore içinde atomik yazılır. Android consume/acknowledge ve iOS finish, yerel kayıt kalıcı olduktan sonra çağrılır. Kalıcı ürünler mağazadan geri yüklenir. QA çifti kullanıcı profiline veya üretime ödül yazamaz. Gerçek reklam ve tahsilat bu fazda kapalıdır. [Monetizasyon](docs/MONETIZATION_DESIGN.md) · [Yerel satın alma sistemi](docs/BILLING_SETUP.md)


## Kabul

Temiz importu ve gerçek ana sahneyi çalıştır. İlk öğreticide yakalama, sürükleme ve bırakma ile isabeti doğrula. Altı normal düşman, iki çok aşamalı boss, dört enerji türü, sekiz iki kademeli güç, kusursuz yakalama ve karşılık, zincirleme imha, taşma, duraklatma, güç seçimi, ölüm, zafer ve tek dokunuşla tekrar deneme çalışmalı. Başarısız test komutu sıfırdan farklı çıkmalı. Windows paketini çalıştır, APK imzasını ve hizalamasını doğrula. Fiziksel cihaz ve insan oyuncu bulgularını teslim raporuna ölçüldüğü kapsamla yaz.

Kalite ayarlarını arena sunumunda tut. Fizik 60 Hz kalır. Mobil varsayılan 60 FPS, 120 seçimi için ölçülmüş en az 119 Hz gerekir. Mermi atlasını yeniden üretmek için `tools/bake_bolts.gd` kullan. UMP açılışta çalışır. GMA, uygun yüzey ve UMP izninden sonra başlar. Release kimlikleri varyant manifestinden okunur. Kanıt, saha koşulları ve ölçüm sınırları [performans raporunda](docs/PERFORMANCE_REPORT.md) yer alır.
