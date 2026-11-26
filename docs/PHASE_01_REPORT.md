# GeriGonder · Faz 1 teslim raporu

25 Kasım 2026 · Godot 4.7.2 Stable · Windows x64 ve Android debug · Sürüm 0.1.0

Oyun ana menüden açılıyor. İlk turda oyuncu gerçek bir mermiyi yakalıyor, yer değiştiren eğitim drone’una doğru sürüklüyor ve bırakarak isabet sağlıyor. Ardından beş dalgalı tur başlıyor. İki farklı tohumla oynayan otomatik oyuncu, normal oyun kurallarıyla son düşmanı yaklaşık 114 oyun saniyesinde yendi. Windows EXE’si ve imzası doğrulanan Android APK’sı hazır.

## Oyunu başlatma

**Windows paketi** tek bir x64 yürütülebilir dosyadır. PCK dosyası içine gömülüdür. Proje kökünde aşağıdaki komut oyunu açar.

```powershell
Set-Location 'C:\Dev\geri-gonder'
.\build\windows\GeriGonder.exe
```

**Kaynaktan oynama** için ilk komut varlıkları içe aktarır ve oyunu başlatır. İkinci komut yeniden üretilebilir bir dalga ve güç seçimi dizisiyle başlatır.

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\Run.ps1
powershell -ExecutionPolicy Bypass -File .\tools\Run.ps1 -Seed 4981
```

**Android paketi** tek bir test cihazı veya emülatör ADB’ye bağlıyken şu komutlarla kurulup açılır.

```powershell
Set-Location 'C:\Dev\geri-gonder'
$adb = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
& $adb devices -l
& $adb install -r .\build\android\GeriGonder-debug.apk
& $adb shell am start -n com.gerigonder.arcade/com.godot.game.GodotAppLauncher
```

| Paket | Boyut | SHA-256 |
| --- | ---: | --- |
| [Windows EXE](../build/windows/GeriGonder.exe) | 110.325.640 bayt | `1FC91E7D081827ED7037232AA6FF05623EF774A9F66F7191AC5E1E80A1F15309` |
| [Android debug APK](../build/android/GeriGonder-debug.apk) | 58.147.705 bayt | `2B1E8780BD55AE19BA9A1CE5D7E79F9CD97B317B304AC18F8C9488DA291C7EF6` |

## Oynanış ve denge kararları

- **Kalkan.** İlk parmak veya sol fare tuşu kalkanı etkinleştirir. Parmağı sürüklemek kalkanı en kısa yönden döndürür. Merkezdeki 44 oyun birimlik ölü bölge son açıyı korur. İkinci parmak, taklit fare olayı ve yinelenen bırakma ilk işaretçinin sahipliğini değiştiremez.
- **Hazne.** Sekiz birimlik haznede standart enerji bir yer kaplar ve geri dönüşte 2 hasar verir. Ağır enerji iki bitişik yer kaplar ve 5 hasar verir. Ağır enerji hem kalkanda hem hazne göstergesinde baklava biçimiyle okunur. Sığmayan mermi kalkandan geçer. Taşma ışığı ve HUD uyarısı sonucu gösterir. Birimler doluyken kalıcı savunma elde edilemez.
- **Geri atış.** Bırakınca dolu hazne kalkanın görünen yönüne boşalır. Toparlanma süresi 0,25 saniyedir. Boş bırakma bir sonraki yakalamayı geciktirmez. Oyuncu bir enerji kaynağını hayatta tutup daha güçlü bir salvo hazırlayabilir.
- **Tur.** Dalgalar 0, 15, 40, 70 ve 100. saniyede başlar. Shooter tekli atış, Burst uyarılı üçlü atış, Heavy yavaş ve ağır mermi üretir. Son dalgada Warden arenayı devralır. İki can eşiğinde konum değiştirir ve tekli/ağır/salvo örüntülerinin yoğunluğu değişir. Bir sonraki uyarı için son merminin kalkana varış süresi hesaba katılır.
- **Kazanma ve kaybetme.** Başlangıç canı 6’dır. Warden ölünce zafer gelir. Çekirdeğin canı tükenirse veya aktif oyun saati 120 saniyeyi doldurursa tur biter. Seçim ve duraklatma süreleri bu saate eklenmez.
- **İlerleme.** Yakalama ve imha XP kazandırır. 5, 15, 32 ve 55 toplam XP’de üç farklı seçenek çıkar. Her güç en çok iki kademe alır. Yanıt verene kadar savaş donar. Devam ederken oyuncunun nişan alabileceği 0,75 saniyelik süre boyunca mermiler ve toparlanma sayacı yerinde tutulur. Bekleyen bir isabet duraklatma yoluyla silinmez.
- **Skor.** Yakalama ve imha komboyu besler. Zincir 4,5 saniyelik boşlukta veya çekirdek hasarında sıfırlanır. Skor çarpanı ×4 ile sınırlıdır.

| Güç | Birinci kademe | İkinci kademe |
| --- | --- | --- |
| Ricochet | Geri gönderilen mermi arena duvarından bir kez seker. | İki sekme hakkı alır. |
| Split | İlk isabette iki ayrı yöne yarım hasarlı parça çıkar. | Parçaların her biri bir ek hedefe geçebilir. |
| Fusion | En az 4 doluluk birimi tek mızrağa dönüşür. Hasarlar toplanır ve mızrak bir hedefi delip devam eder. | Eşik 3 birime iner, mızrak iki hedefi delip devam edebilir. |
| Overcharge | En az 6/8 dolulukta salvonun ilk isabeti 155 birim yarıçapta çevre hasarı verir ve yakındaki düşman mermilerini temizler. | Eşik 5/8, yarıçap 210 birimdir. |

Atış önce füzyon koşulunu değerlendirir. Elde edilen atışlara sekme ve ilk isabette bölünme hakları uygulanır. Bir salvo tek bir Overcharge patlaması paylaşır. Parçalar kalan ömrü ve kalan sekme haklarını taşır. Yeni parçalar tekrar bölünemez, patlama başlatamaz ve kaynak merminin vurduğu hedefleri yeniden vuramaz. Bir merminin ömrü 3,4 saniyeyle sınırlıdır.

## Sunum ve kayıt

Ana menü, uygulamalı öğretici, HUD, duraklatma, güç seçimi, ayarlar, yenilgi ve zafer ekranları çalışıyor. Varsayılan dil İngilizce. Ayarlardan Türkçeye geçiş, öğreticiyi tekrarlama, müzik ve efekt seviyelerini değiştirme, titreşim, sarsıntı ve yoğun efektleri açıp kapama kullanılabilir. HUD skor, kalan süre, dalga, can, doluluk, güçler, XP ve komboyu gösterir. Sonuç ekranında tek dokunuşla yeni tur başlar.

Özgün çekirdek ve dört gemi silueti, kalkan üzerindeki enerji, izler, isabet parlaması, imha parçacıkları ve kısa kritik zaman etkileri savaşın durumunu gösterir. Menü ve paneller 130 ms’lik geçiş kullanır. Müzik ve on bir kısa ses efekti projede sentezlendi. Yakalama sesinin perdesi dolulukla yükselir. Sekiz efekt kanalı, olay başına hız sınırı ve ana miks çıkışındaki −1 dB sınırlayıcı üst üste gelen sesleri kontrol eder. Font kaynakları ve dağıtıma eklenen lisanslar kaydedildi. [Fontlar ve lisanslar](../assets/fonts/SOURCES.md)

Sürümlü `user://profile.json` dosyası rekoru, biten tur ve zafer sayılarını, toplam yakalama ve imhayı, en iyi komboyu, ayarları, dili ve öğreticiyi saklar. Yazma önce geçici dosyada doğrulanır. Son sağlam nesil yedeklenir. Bozuk ana dosya yedekten, iki bozuk nesil varsayılanlardan kurtarılır. Android manifestindeki tek izin titreşimdir. Çekirdek oyun, hesap, sunucu veya reklam sağlayıcısı gerektirmez.

## Kaynak ağacı

Başlangıç noktası `main` dalındaki `08551c2` commit’idir. Değişiklikler çalışma ağacına yazıldı. Derlemeler ve test kanıtları Git’in dışladığı `build/` altında tutulur.

| Alan | Eklenen veya değişen dosyalar ve görevleri |
| --- | --- |
| Proje | `project.godot`, `icon.svg`, `.gitignore`, `export_presets.cfg`, `default_bus_layout.tres`, `AGENTS.md`. Ana sahne, dikey pencere, mobil sıkıştırma, platform paketleri, ses miksajı ve çalışma komutları. |
| Oturum | `scenes/game/main.tscn`, `scripts/core/{main,run_session,game_balance}.gd`, `resources/balance/arcade.tres`. Durum geçişleri, yaşam döngüsü, koordinat dönüşümleri ve ayarlanabilir denge. |
| Kontrol ve savaş | `scripts/input/orbit_input.gd`, `scripts/combat/{ammo_inventory,shield_controller,energy_bolt,projectile_field}.gd`. İşaretçi sahipliği, açı, depolama, süpürülmüş çarpışma ve mermi havuzu. |
| Düşmanlar | `scripts/enemies/{enemy_spec,orbit_enemy,wave_director}.gd`, `resources/enemies/{shooter,burst,heavy,boss}.tres`. Gövde, sağlık, hazırlık süresi, salvo ritmi ve dalga sırası. |
| Güçler | `scripts/upgrades/{upgrade_spec,loadout}.gd`, `resources/upgrades/{ricochet,split,fusion,overcharge}.tres`. Seçenek havuzu, kademeler ve salvo kuralları. |
| Sunum | `scripts/ui/{arena_view,arena_fx,game_ui,game_hud,game_overlay,ui_kit,glyph,ink}.gd`, `resources/i18n/{en,tr}.tres`. Güvenli alan yerleşimi, paneller, çizim, parçacık havuzu ve Godot çeviri kaynakları. |
| Varlıklar ve servisler | `assets/art/` altındaki özgün SVG’ler, önceden çizilmiş arena ve kapak dokuları, Windows ve Android simgeleri. `assets/shaders/sky.gdshader`, `assets/audio/*.wav`, `assets/fonts/`, `scripts/services/{game_audio,profile_store}.gd`. |
| Üretim ve test | `tools/{common,Run,Test,Export}.ps1`, `tools/{arena_board_art,bake_board,make_icons,synthesize_audio}.gd`, `tests/{run_tests,pilot,soak,render_probe}.gd`. Kaynaklarla birlikte Godot’un `.uid` ve varlık içe aktarma ayarları da bulunur. |

## Çalıştırılan doğrulamalar

Aşağıdaki komutlar proje kökünde yeniden çalıştırılabilir.

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\Test.ps1
powershell -ExecutionPolicy Bypass -File .\tools\Test.ps1 -Suite smoke
powershell -ExecutionPolicy Bypass -File .\tools\Test.ps1 -Suite full
powershell -ExecutionPolicy Bypass -File .\tools\Test.ps1 -Suite soak
powershell -ExecutionPolicy Bypass -File .\tools\Test.ps1 -Visual
powershell -ExecutionPolicy Bypass -File .\tools\Export.ps1
```

| Doğrulama | Gözlenen sonuç |
| --- | --- |
| Temiz import | Boş Godot önbelleğiyle ayrı bir kaynak kopyası içe aktarıldı. Import günlüklerinde hata yok. Aynı kopyada tüm davranış testleri geçti. |
| Headless test | **104 kontrol, 0 başarısızlık**, çıkış kodu 0. Açı ve ölü bölge, gerçek Godot dokunma/fare olayları, çift tetikleme, iki enerji maliyeti, taşma, toparlanma, geri atış yönü, güçler, XP, duraklatma, ölüm, zafer, kayıt ve bozuk dosyadan kurtarma kapsandı. Geliştirme sırasında yakalanan Overcharge hatasında test komutu çıkış kodu 1 döndürdü. |
| Ana sahne smoke testi | Normal düğmelerle ayarlar, Türkçe, öğretici, sürükleyerek isabet, odak kaybı, devam ve sonuç akışı çalıştırıldı. Dört güç seçimi düğmelerle yapılıp boss yenildi. Girdisiz bir turda doğal yenilgi ve tek dokunuşla yeniden başlama doğrulandı. |
| Tam tur simülasyonu | Pilot görünür arenayı gözleyip oyuncunun tutma, nişan ve bırakma komutlarını kullanır. Tohum 4981 iki çalıştırmada aynı düşman dizisini, seçenekleri, 7060 fizik adımını ve 29.438 skoru üretti. Zafer 114,19 s, 93 yakalama, 41 imha. Tohum 9821 ile zafer 114,20 s, 27.018 skor, 84 yakalama, 38 imha. İki tohumda da beş dalga, dört düşman türü ve dört seçim görüldü. |
| Uzun simülasyon | 100 tur, toplam 11.400 simülasyon saniyesi. Isınma sonrası Godot canlı nesne sayısı farkı 0, izlenen statik bellek farkı 0 bayt. Doğrulama çıkış kodu 0. Bu ölçüm savaş simülasyonunu kapsar. |
| Windows | Gömülü paket çıkartıldı. EXE ayrı süreçte açıldı ve çalışma günlüğü denetlendi. Yerel OpenGL penceresinin menü kareleri ve sıfırdan farklı PCM müzik çıktısı alındı. |
| Android | APK dosyasının boyutu, imzası ve hizalaması denetlendi. `apksigner verify --verbose --print-certs` v2 ve v3 imzalarını doğruladı. `zipalign -c -P 16 4` çıkış kodu 0. Paket adı `com.gerigonder.arcade`, min SDK 24, hedef SDK 36, mimariler ARM64 ve x86-64. |
| Çevrimdışı emülatör | Android 16 / API 36 Pixel 8 AVD, 1080 × 2400, 420 dpi, host GPU ve GLES 3.1. Wi‑Fi ve mobil veri kapalıyken ana menü, yakalama, sürükleyip geri gönderme, öğretici bitişi, arka plana geçip duraklatılmış dönüş, Android geri tuşu, sonuç ve tekrar oynama denendi. Oyun içi komutlarda yakalanan 2 mermi ve yok edilen 1 düşman yerel kayıtta doğrulandı. |
| Görsel kontrol | 450 × 800 masaüstü, 390 × 850 uzun ekran, 690 × 820 geniş portre ve emülatör ekranları incelendi. Geniş portrede can göstergesi ile arena çerçevesinin çakışması giderildi. Normal, uyarlanabilir ve temalı Android simgeleri özgün çizim kullanır. |

Test ve profil günlükleri ile ekran görüntüleri yeniden üretilebilir. [Temiz import](../build/qa/fresh-import.log) · [Davranış testleri](../build/qa/test-all.log) · [Uzun simülasyon](../build/qa/test-soak.log) · [Boss ekranı](../build/qa/09-boss.png) · [Android öğreticisi](../build/qa/android-caught.png)

## Profilleme ve sınırlar

Windows 11 Home, derleme 26200, Core i7-13700H, GeForce RTX 3050 6 GB Laptop GPU, NVIDIA 617.42 ve OpenGL Compatibility kullanıldı. Dördüncü dalgada 450 × 800 gerçek pencere, 120 FPS sınırı ve 60 Hz fizik ile 300 ısınma karesinden sonra 600 ardışık kare ölçüldü. Ölçülen pencerede aynı anda en çok 3 mermi ve 38 görsel efekt vardı.

| Ölçüm | Sonuç |
| --- | ---: |
| Ortalama kare hızı | 120,00 FPS |
| Kare aralığı, ortanca / p95 / en uzun | 8,335 / 8,385 / 9,038 ms |
| Godot işlem / fizik zaman monitörü, p95 | 2,218 / 0,707 ms |
| Çizim çağrısı, ortanca / p95 | 84 / 103 |
| Godot statik bellek sayacı | 88.335.224 bayt |

İlk profil sabit yıldızlar, kadran çizgileri ve çerçeveyle ortanca 300 ve p95 321 çizim çağrısı gösterdi. Bu katmanlar özgün prosedürel çizimden saydam dokulara aktarıldı. Aynı dalga ve tohumda ortanca 84’e düştü. Son GPU profili savaş sırasında CanvasItems çizimini yaklaşık 0,07–0,08 ms ölçtü. Fiziğin sabit adımı korunurken mermi konumları çizim kareleri arasında enterpole edilir. Aktif sınırlar 48 düşman mermisi, 64 geri dönen mermi ve 88 efekttir. [Son ölçüm](../build/qa/desktop-profile.json) · [GPU profili](../build/qa/render.log) · [Önceki ölçüm](../build/qa/desktop-profile-before.json)

## Derleme ortamı ve giderilen sorunlar

Motor çıktısı `4.7.2.stable.official.ed1daf0bf`. Windows ve Android şablonları `4.7.2.stable` dizininde doğrulandı. Java Temurin 17.0.21.1, ADB 37.0.1, Android platformları 35 ve 36 mevcut. Standart Android APK şablonu kullanıldı.

Build-Tools 35.0.1 klasöründe yalnızca `.installer` vardı. `aapt.exe`, `aapt2.exe`, `zipalign.exe`, `apksigner.bat` ve ilgili JAR dosyası 35.0.0 kurulumunda doğrulandı. Godot hedef SDK ile eşleşen Build-Tools sürümünü bulamayınca imzalama için kurulu 28.0.3 aracını seçti. Son APK bağımsız olarak 35.0.0 araçlarıyla doğrulandı. SDK veya proje için özel Gradle derlemesi kurulmadı.

İlk Windows paketinde yalnızca seçilen sahneleri dışa aktarmak dolaylı GDScript sınıflarını ve kaynakları dışarıda bıraktı. Şablonlar oyun kaynaklarının tümünü alacak, testleri ve araçları dışlayacak şekilde düzeltildi. Export betiği artık oluşan EXE’yi çalıştırır ve hata günlüğünü denetler. Android’de ETC2/ASTC içe aktarma ayarı ve sistem geri tuşunun çift bildirimi düzeltildi.

AVD’nin otomatik seçtiği eski Google SwiftShader GLES 3.0 sürücüsünde Godot shader bağlayıcısı uniform sınırı hatası verdi. Aynı AVD host GPU ile açıldığında çizim ve dokunma testleri geçti. Motor deposunda aynı SwiftShader belirtisi kaydedilmiş. [Godot hata kaydı](https://github.com/godotengine/godot/issues/109550)

## Cihaz ve oyuncu testinde açık kalanlar

- Fiziksel Android cihaz bağlı değildi. Gerçek ARM64 telefonda uzun süreli 60 FPS, yüksek yenilemeli ekranda 120 FPS, pil ve sıcaklık, dokunma gecikmesi, titreşim şiddeti, hoparlör dengesi, çentik ve sistem hareketleri ölçülmeli.
- iOS derleme ve cihaz testi için macOS, Xcode ve uygun imzalama gerekir. Bu teslimde iOS paketi üretilmedi. Açık tur bellekte tutulur. İşletim sistemi süreci sonlandırdığında yeni tur açılır, tamamlanmış tur ve ayarlar yerel dosyadan okunur.
- İlk kez oynayanlarda ilk yakalamaya ve ilk geri isabete kadar geçen süre, yanlış yöne bırakma ve öğreticiyi yardım almadan bitirme oranı ölçülmeli.
- Dolu hazneden geçen merminin nedenini oyuncunun açıklayabilmesi, ağır enerjinin iki yer kapladığını fark etmesi ve erken atış ile biriktirme tercihi gözlenmeli.
- Güç seçimi süresi, seçilen çiftler, boss’un konum değişimi öncesindeki uyarının okunması ve alınan hasarın adil bulunması kaydedilmeli.
- İlk yenilgi veya zaferden sonraki gönüllü tekrar oranı, ikinci turun süresi ve oyuncunun bir sonraki turda değiştirmek istediği karar gerçek oyuncularla ölçülmeli. Otomatik pilot sonuçları teknik oynanabilirliği doğruluyor.
