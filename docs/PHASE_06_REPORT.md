# GeriGonder 0.6.0 · Faz 6 teslimi

Yerel geliştirme dalı `phase-6-development`, taban `84c2788`, Android versionCode 6. Windows EXE’si çalıştırıldı. İki debug APK ile release doğrulama APK’sı üretildi. İki AAB’den oluşturulan split setleri 16 KiB emülatöre kuruldu. Önceki dört Faz 5 paketi ve iki sürümlenmiş doğrulama dosyasının SHA-256 değerleri başlangıç ve teslim sonunda eşleşti. [Doğrulama kayıtları ve SHA-256](media/phase6/verification.json)

## Performans ve oyun davranışı

| Masaüstü ölçümü | 0.5.0 | 0.6.0 |
| --- | ---: | ---: |
| Orijinal ağır rota, ortalama FPS | 79,70 | 120,00 |
| Orijinal ağır rota, p50 / p95 ms | 12,39 / 13,86 | 8,34 / 8,36 |
| Orijinal ağır rota, p95 çizim çağrısı | 1.139 | 253 |
| Her karede 48 + 64 mermi, 88 efekt, 14 hazne, p95 ms | 12,95 | 8,44 |
| Aynı sabit yük, p99 ms | 14,23 | 8,65 |

Faz 5’in yayımlanmış ağır savaş değeri 84,52 FPS idi. İlk değişiklikten önce bu makinede 81,90 FPS ölçüldü. Tablodaki orijinal rota aynı kaynakla teslim sonunda çift olarak yeniden koşuldu. Her iki tarafta 112 mermi vardı. Son çiftte örnekleme anında görülen en yüksek efekt sayısı 87 idi. Ayrı sabit yük testi 600 ölçüm karesinin her birinde tam 88 efekt tuttu. Ana menüden zincirlemeye 14 senaryonun ortalama FPS, p50/p95/p99/maksimum süreleri, kaçırılan bütçeleri, GPU, CPU, çizim, bellek ve nesne sayaçları ayrı rapordadır. [Performans tabloları](PERFORMANCE_REPORT.md)

Maliyet mermilerin baş, iz, ışık ve kozmetik katmanlarının tekrarlanan çizimindeydi. Mevcut şekiller bir atlas olarak pişirildi. Mermiler aynı dokudan çiziliyor ve interpolasyon oranı her karede bir kez okunuyor. HUD’un 20 Hz güncellemesi, efekt havuzu ve önceden hazırlanmış arena zemini korundu. Kare sınırları gerçek çizimde 30,00 / 60,00 / 120,01 FPS verdi. Tohum 72 ile 600 fizik adımı sonunda can, skor, XP, Perfect Catch/Return, mermiler ve RNG durumu üç ayarda eşleşti.

**Ayarlar → Görüntü** altında Düşük, Standart, Yüksek ve kare hızı seçenekleri bulunur. Mobil ilk açılışta Standart/60 kullanılır. 120 FPS yalnız ekran en az 119 Hz bildirdiğinde listelenir. Bilinmeyen yenilemede Auto 60’a döner. Düşük kalitede dekoratif iz, arka plan animasyonu ve parçacık maliyeti düşer. Düşman uyarıları, açı, hasar ve güç kuralları ortaktır. Gerçek release arayüzünde Düşük/30 seçildi, süreç kapatılıp açıldı ve etiketler eşleşti. SurfaceFlinger bu menüde 29,99 FPS ölçtü. [Yeniden açılan görüntü ayarları](media/phase6/display.webp)

## Android, dokunma ve kullanım

- İki ayrı API 36 x86_64 ortamında `getconf PAGE_SIZE` değerleri 4096 ve 16384 çıktı. P6 AVD’leri projeye ait ayrı dizinlerde oluşturuldu. Mevcut Pixel_8 ile yapılan denemelerde read-only örnek kullanıldı.
- 16 KiB ortamında çevrimdışı öğretici, yakalama, geri gönderme, doğal savaş sonucu, yeniden açılış ve kalıcı cüzdan doğrulandı. Aynı ortamda native UMP, Google demo, kayıt ve tekrar oynama çalıştı. Son ad-test APK güncellemesi sonrasında 38 kristal ve tek ödenmiş makbuz okundu. Release-verification ve production splitleri ayrı temiz AVD’de çalıştı. Ana ekrana dönüş, ekranı kapatıp açma ve süreç sağlığı kontrol edildi.
- 4 KiB ortamında gerçek 0.4.0 → 0.5.0 → 0.6.0 APK güncellemelerinde cüzdan, turlar, rekorlar, sahip olunanlar, seçili ekipman, öğretici ve başarılar eşleşti. Her iki cihazda dört arka plan dönüşü yapıldı. AVD yeni açılırken eski 0.4.0 uygulamasında bir başlatma erken sonlandı. Sistem kararlı hale gelince aynı yükleme ve geçiş tamamlandı.
- 720p, 1080p, 1440p, 16:9, 18:9, 19,5:9, 20:9, 21:9 ve dikey tablet için TR/EN arayüzde 126 sayfa/koşul ölçüldü. En küçük temel hedef yuvarlandığında 48,0 dp çıktı. Dar ekranda kart kaydırılabilir. Altı gerçek Android viewport düzeninde sistemin üç düğmeli ve hareketli gezinme katmanları, köşe, uzun çentik ve kamera deliği etkinleştirilerek menü ve Ayarlar dokunmayla açıldı. [Dar ekranda Ayarlar](media/phase6/compact-settings.webp)
- Otomatik girişler ilk parmak sahipliğini, diğer parmakları, hızlı bırakmayı, dairesel hareketi, iptali, merkez ölü alanını ve odak kaybını kapsar. Bildirim ve telefon araması için odak değişimi yazılımla modellendi. Parmaktan ekrana fiziksel gecikme, gerçek titreşim, ses donanımı, uzun süreli termal kısıtlama ve başparmak rahatlığı ölçülmedi. [Telefon saha protokolü](PHYSICAL_DEVICE_TEST.md)

ADB TotalTime, Android etkinliğinin başlatma süresidir. İlk kabul edilen fiziksel dokunmanın zamanını ölçmez. 16 KiB reklamsız uygulamada üç soğuk süreç açılışı 927, 1469, 686 ms, release production splitinin ilk açılışı 629 ms idi. 16 KiB debug savaşındaki iki SurfaceFlinger penceresinde 40,41 ve 57,68 FPS görüldü. Son reklamsız release paketinde Standart/60 ile Classic savaşının üç penceresi 40,50–49,04 FPS, Prizma Fırtınası’nın üç penceresi 39,38–40,41 FPS verdi. Pencerelerin p95 sunum aralığı 33,83–35,23 ms idi. Bu emülatörde savaş sırasında 60 FPS hedefi karşılanmadı. Ayrı 4 KiB emülatörde motor sınırını kaldırıp yalnız VSync kullanmak kare sürelerini iyileştirmedi. Mobil kare hızı tercihi korundu. [Sunum ölçümleri](PERFORMANCE_REPORT.md)

## Reklam belleği, onay ve sonuç bütünlüğü

UMP açılışta çalışır. İlk uygun doğal sonuç ve gerçek `canRequestAds()` sağlandığında GMA başlatılır. Uygun sonuç yokken reklam yüklenmez. Kullanıcı hazır teklifi reddederek oyundan ayrılabilir. Yükleme hatasında sonuca özgü iki deneme sınırı ve geri çekilme süresi vardır. Gösterim rezervasyonu sunumdan önce yazılır. Ödeme yalnız doğrulanmış native earned üzerinden bir kez yapılır. Hata halinde temel tur kazancı korunur.

4 KiB ortamında reklamsız menünün üç açılıştaki medyan PSS değeri 202.104 KiB, ad-test için 250.325 KiB idi. Önceki faz farkı 95.922 KiB idi. Bu fazda ölçülen fark 48.221 KiB. UMP formu, WebView ve SDK önbelleği süreç belleğine katkı yapıyor. Native nesnenin bırakıldığı callback ayrı örneklendi. Eşzamanlı init ve ilk yükleme okumalarını SDK’ya ait ayrı tahsis miktarları olarak yorumlamadık. [Aşamaların PSS değerleri](PERFORMANCE_REPORT.md)

Gerçek Google EEA formu iki sayfa boyutunda da açıldı. “Do not consent” seçildikten sonra UMP status=3, options=REQUIRED ve canRequest=true döndü. Ayarlar’dan gizlilik seçenekleri yeniden açıldı, “Consent” seçildi. 16 KiB ortamında önceden kayıtlı tercihle çevrimdışı yeniden açılışta UMP hata bildirdi ve önceki canRequest durumunu korudu. Oyuncu temel oyuna erişebildi. Canlı yayıncı kendi gizlilik mesajlarını AdMob’da kurmalıdır. [Gerçek UMP ekranı](media/phase6/ump-eea.webp) · [Veri envanteri](PRIVACY_DATA_INVENTORY.md)

16 KiB ortamındaki ilk 0.6.0 adayında ilk hazır teklif reddedildi. Sonraki uygun sonuçta seçilen resmî demo tek makbuza **+4 kristal** yazdı. Cüzdan yeniden açıldığında ve son APK üzerine kurulduğunda korundu. 4 KiB ortamındaki son ad-test derlemesinde tam ekran sırasında ağ kapatıldı. Önceden yüklenmiş kreatif tamamlandı, cüzdan 18 → 22 oldu ve native destroy gözlendi. İki ayrı QA profili kullanıldı. Gerçek isteklerde sıklık sınırları etkin kaldı. Ayrı release-verification paketinde de gerçek “Watch test ad” teklifi görüldü ve gösterim başlatmadan menüye dönüldü. [Release teklifi](media/phase6/release-offer.webp) · [Kaydedilen ödül](media/phase6/credited.webp)

Her iki resmî kreatifte erken Android Geri hareketi earned öncesi kapanış sağlamadı. Ödülsüz erken dismiss otomatik sağlayıcıda geçti. Gerçek native örnek açık. UMP ilk ağ hatası, önbellekli hata ve tercih değiştirme ölçüldü. Canlı yayıncı mesajına özgü hata ekranı açık. Native süreçte earned ile atomik yazım arasındaki mikro aralıkta kasıtlı öldürme yapılmadı. O aralıktaki yazma hataları ve yeniden açma, izole profil ve native callback sırası testleriyle sınandı. QA’nın UI denetim aracından bir UiAutomation istisnası alındı. Tamamlanan native rotaların uygulama çökme tamponunda oyun veya linker hatası bulunmadı.

## Kayıt ve dayanıklılık

681 Godot kontrolü, 43 Python testi ve 18 oynanış rotası geçti. Dört kalkan profili ve bütün modlar test edildi. İki süreçli profil çekişmesi, bozuk ve eski şema geri kazanımı, satın alma ile ödülün atomikliği, yinelenen callback, yazma hatası ve makbuz yeniden oynatma kontrolleri çalıştı. Yazma hatası ve alan yetersizliği testte hata enjeksiyonu ile modellendi. Sonuç yazılamadığında oyuncu hata mesajını görür ve yeniden deneyebilir veya açıkça kaydetmeden çıkabilir.

100 tam savaş simüle edildi. Endless aynı tohumla 3.600,01 oyun saniyesi, 215 sektör ve 42 boss sürdü. Ayrı beş dakikalık gerçek çizim/ses/UI denemesi 30 tamamlanmış tur, 31 Hangar açılışı ve 123 güç seçimi içerdi. Isınma sonrası bellek, süreç CPU, orphan ve kare pencereleri sayısal rapordadır. Telefon termal testinin ve uzun saha oturumunun sonucu açık. [Dayanıklılık eğrilerinin sayıları](media/phase6/performance.json)

## Dağıtım

Aşağıdaki yollar depo kökü `C:\Dev\geri-gonder` altındadır. Oyuncu ZIP’inde Windows EXE ve reklamsız Android APK bulunur. İki dosyanın arşiv içi SHA-256 değerleri dışarıdaki son derlemelerle karşılaştırıldı.

| Çıktı | Bayt |
| --- | ---: |
| [build/phase-6/windows/GeriGonder.exe](../build/phase-6/windows/GeriGonder.exe) | 110.832.832 |
| [build/phase-6/android/GeriGonder-adfree-debug.apk](../build/phase-6/android/GeriGonder-adfree-debug.apk) | 58.610.103 |
| [build/phase-6/android/GeriGonder-adtest-debug.apk](../build/phase-6/android/GeriGonder-adtest-debug.apk) | 72.121.495 |
| [build/phase-6/android/GeriGonder-verification-release.apk](../build/phase-6/android/GeriGonder-verification-release.apk) | 60.399.399 |
| [build/phase-6/android/GeriGonder-production-local.aab](../build/phase-6/android/GeriGonder-production-local.aab) | 53.901.431 |
| [build/phase-6/android/GeriGonder-verification-release.aab](../build/phase-6/android/GeriGonder-verification-release.aab) | 60.233.311 |
| [build/phase-6/distribution/GeriGonder-0.6.0-oyuncu-testi.zip](../build/phase-6/distribution/GeriGonder-0.6.0-oyuncu-testi.zip) | 97.689.986 |

Varsayılan production AAB ana paket kimliğiyle SDK’sız release derlenir. Resmî test kimlikleri yalnız ad-test ve .verification paketlerinde bulunur. Poing 5.1.0’ın gerçek release AAR’ları release doğrulamasında kullanıldı. Canlı teknik yol ayrıca yayıncı kimlikleri, eşleşen rewarded unit, imza çevresi ve açık canlı kapısı gerektirir. Yerel AAB’ler geçici test anahtarıyla imzalandı. Kalıcı mağaza anahtarı üretilmedi.

APK’lar v2/v3 imza, ZIP 16 KiB ve ELF PT_LOAD kontrollerinden geçti. AAB’ler bundletool 1.18.3 ile doğrulandı, ARM64/x86_64 teslimleri ölçüldü. Her iki Godot release kitaplığında dinamik sembol tablosu bulunur. .symtab ve .debug_info bölümleri ayıklanmıştır. Release manifestinde debuggable kapalıdır. Varsayılan production yalnız VIBRATE ister. Release doğrulama ayrıca ağ, wake lock, foreground service ve paket içi imza izni taşır. Kaynak filtreleri test/pilot, araç ve keystore dosyalarını dışarıda tutar. [İzin ve gizlilik envanteri](PRIVACY_DATA_INVENTORY.md) · [Release ve imza adımları](ANDROID_RELEASE_GUIDE.md)

## Yeniden üretme

Komutları PowerShell 5.1’de depo kökünde çalıştırın. İki performans ölçümünü aynı donanımda, başka çizim testleri ve aktif emülatör savaşları dururken koşturun. Python ölçer için psutil, ekran denetimleri için Pillow gerekir.

```powershell
.\tools\Test.ps1 -Visual
.\tools\Test.ps1 -Suite soak
.\tools\MeasurePhase6.ps1
python tools/measure_process.py . render_endurance build/phase-6/qa/render-endurance-host.json --fps 60
.\tools\Export.ps1 -Target Both
python tools/admob/verify_bundles.py
.\tools\PackagePlaytest.ps1
.\tools\AnalyzePlaytests.ps1 -GameVersion 0.6.0 -Cohort Human
```

16 KiB imajı resmî API 36 Google APIs x86_64, sayfa boyutu 16 KB, revizyon 7’dir. Komut satırı araçlarının bu kurulumunda sdkmanager paket yolu eğik çizgi kabul eder. Çalıştırmadan önce projeye ait lisanslı SDK kökünü seçin. Alan adı farklı Android araç sürümlerinde çıktıdaki paket adıyla eşleştirilir. [Android 16 KiB rehberi](https://developer.android.com/guide/practices/page-sizes)

```powershell
$sdk = (Resolve-Path build/phase-6/android-sdk).Path
& "$env:LOCALAPPDATA/Android/Sdk/cmdline-tools/latest/bin/sdkmanager.bat" "--sdk_root=$sdk" 'system-images/android-36/google_apis_ps16k/x86_64'
$env:ANDROID_SDK_ROOT = $sdk
$env:ANDROID_ADB_SERVER_PORT = '5046'
.\tools\New16KAvd.ps1 -Port 5586 -Start
$adb = Join-Path $sdk 'platform-tools/adb.exe'
& $adb connect 127.0.0.1:5587
& $adb -s 127.0.0.1:5587 shell getconf PAGE_SIZE
python tests/android_phase_six.py --serial 127.0.0.1:5587 --expected 16384
```

Başka bir temiz AVD için `New16KAvd.ps1 -FourKiB -Port 5576 -Start` kullanılır. Hazır olduktan sonra 127.0.0.1:5577 ile `android_phase_six.py --case upgrade --expected 4096 --serial 127.0.0.1:5577` ve `android_ad_stages.py` çalışır. Bu iki testin kullandığı ADB sunucusu 5048’dir. Aynı sunucuda `python tests/android_pacing.py` tohum 72 ile iki geçici reklamsız APK üretir ve motorun 60 FPS sınırını A/B/A sırasıyla karşılaştırır. Release setleri için `-SplitQA -Port 5578 -Start`, sunucu 5049, bağlantı 127.0.0.1:5579 ve sırasıyla `android_bundle_runtime.py`, `android_screens.py`, `android_release_offer.py`, `android_display.py` ve `android_combat_frames.py` kullanılır. Test araçları AVD/kimlik kontrolü yapar. Tek kullanımlık imzalarla temiz cihaz seçin. Yeni oturumda eski imzayla kurulmuş release paketinin üstüne yazmaya çalışmak imza uyuşmazlığı verir.

## Saha ve mağaza durumu

Gerçek oyuncu oturumu **0**, gerçek gelir **0**. 0.6.0 insan analizi ayrı sürüm grubunda çalıştı. Çevrimdışı araştırma kiti ve yerel CSV iş akışı korundu. Grafik ve dokunma kararları cihaz ölçümleri ve tasarım hedefleriyle alındı. Kullanılabilirlik ve tekrar oynama isteği için insan verisi henüz yok. [Oyuncu testi protokolü](PLAYER_TEST_PROTOCOL.md)

Fiziksel cihaz bağlanmadı. Düşük RAM/GPU, 20–30 dakika termal davranış, farklı GPU sürücüleri, parmak gecikmesi ve donanım ses/titreşim saha doğrulaması bekler. iOS export, ARM64 arşivi, UMP native köprüsü, TestFlight ve iPhone testi macOS’ta yapılacak. Gerçek yayın için ayrıca kalıcı upload key, yayıncı gizlilik mesajları ve mağaza beyanları gerekir. Bu teslim yereldir. [Fiziksel Android adımları](PHYSICAL_DEVICE_TEST.md) · [iOS hazırlığı](IOS_BUILD_GUIDE.md)
