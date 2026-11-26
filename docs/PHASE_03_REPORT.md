# GeriGonder · Faz 3

**Durum: test altyapısı hazır**

25 Kasım 2026 · Sürüm 0.3.0 · Godot 4.7.2 Stable · GL Compatibility

Gerçek oyuncu oturumu sayısı **0**. Yardımsız öğrenme, gönüllü tekrar ve güç tercihleri için henüz oyuncu bulgusu yok. Bu teslimde ölçüm, analiz ve dağıtım yolları otomatik verilerle sınandı. Kabul edilen Faz 2 kaynakları yerel `phase-2-baseline` dalında `4cd5555` commit’iyle korunuyor. Faz 3 kaynakları `phase-3-validation` dalında bulunuyor. Başlangıç dalı ve çalışma dosyaları yerinde korundu. Uzak depoya gönderim yapılmadı.

## Teslim dosyaları

| Dosya | İçerik |
| --- | --- |
| [Oyuncu testi ZIP’i](../build/phase-3/distribution/GeriGonder-0.3.0-oyuncu-testi.zip) | Windows EXE, Android debug APK, Türkçe kurulum ve yerel testi açma/kapama adımları, katılımcı bilgisi, isteğe bağlı geri bildirim formu, USB aktarım aracı, lisanslar ve SHA-256 listesi |
| [Gerçek oyuncu raporu](../build/playtest-analysis/report.html) · [JSON](../build/playtest-analysis/summary.json) | Boş girdi klasörü. Oturum sayısı 0, oranların paydası 0, tasarım hipotezi yok |
| [SENTETİK örnek](../build/playtest-analysis/synthetic/report.html) | Dört kapalı, bir yarım senaryo. Grafiklerin ve eksik ölçümlerin örnek gösterimi |
| [Otomatik Android QA raporu](../build/playtest-analysis/qa/report.html) | İki emülatör oturumu ve komutla başlatılan 14 tur |
| [Windows EXE](../build/phase-3/windows/GeriGonder.exe) · [Android APK](../build/phase-3/android/GeriGonder-debug.apk) | ZIP’teki dosyalarla aynı 0.3.0 çalıştırılabilirleri |
| [Moderatör protokolü](PLAYER_TEST_PROTOCOL.md) · [Kurulum](playtest/KURULUM.txt) · [Katılımcı bilgisi](playtest/KATILIMCI_BILGISI.txt) · [Form](playtest/GERI_BILDIRIM.txt) | İlk katılımcıdan önce kullanılacak metinler |
| [Faz 2 kaynak arşivi](../build/phase-3/baseline/GeriGonder-0.2.0-source.zip) · [Kabul testi](../build/phase-3/baseline/test-accepted.log) | Ayrı Git dalına alınan 0.2.0 sürümünün geri dönüş kopyası ve 196 kontrolün yeniden çalıştırılması |

## CSV’den rapora

Komutları proje kökünde Windows PowerShell’de çalıştırın. Analiz ve cihaz aracı Python 3.10 veya üstünün standart kütüphanesini kullanır. HTML dosyası kendi stilini, grafiğini, gezinme kodunu ve yazı tiplerini taşır. Açmak için tarayıcı yeterlidir.

```powershell
Set-Location 'C:\Dev\geri-gonder'
powershell -ExecutionPolicy Bypass -File .\tools\AnalyzePlaytests.ps1 -InputDir .\playtest-data
Start-Process .\build\playtest-analysis\report.html
```

- **İnsan oturumu.** Paylaşımı onaylanan dosyaları `playtest-data/human/unassisted/`, `human/assisted/` veya `human/unknown/` altında toplayın. HTML’nin yardım filtresi bu grupların paydalarını yeniden hesaplar. Aynı adlı Windows dosyalarını farklı anonim alt klasörlerde saklayabilirsiniz.
- **Teknik kayıtlar.** `qa/` ve `synthetic/` ayrı gruplardır. Günlükteki teknik kaynak damgası ve tanınan otomasyon dosya adları yanlışlıkla insan grubuna taşınan kayıtları ayırır. Kaynağı belirsiz eski dosya `unclassified` grubuna gider. Oturum tohumundan, dosya numarasından veya oynanıştan insan kimliği tahmin edilmez.
- **Okuma ve kopyalar.** Araç alt klasörleri tarar, şema 1 ve 2 ile UTF-8/BOM ve UTF-16 CSV’leri okur. Şema 2’de rastgele oturum anahtarıyla eşleşen kopyaların olayları karşılaştırılır. Uyumlu kopyalarda en uzun kayıt seçilir. Çelişkili kopyalar dışarıda kalır. Şema 1’de aynı olay ve içeriğe sahip dosyalar tek kayıt sayılır. Dosya adının eşleşmesi tek başına yeterli değildir.
- **Veri kalitesi.** Eksik sütun, bozuk JSON, geçersiz sıra, bilinmeyen olay, eksik seçim, tutarsız sayaç ve yarım kapanış raporlanır. Son yazım ortasında kesildiyse sağlam başlangıç yarım oturum olarak kurtarılır. Veri kalitesi bölümünde bu oturumlarda gerçekten görülen öğretici, süre ve tur sonuçları ayrıca gösterilir. Kimliksiz dosya numarasının gerçek yolla eşleşmesi yalnızca yürütücünün yerel terminalinde görünür.

Örnekleri yeniden üretmek veya hedef dosyasını değiştirmek için aşağıdaki komutları kullanın. Gerçek rapor ana klasöre, diğer gruplar kendi alt klasörlerine yazılır. Varsayılan hedef dosyası dışında verilen bir JSON yalnızca değiştirmek istediğiniz alanları içerebilir.

```powershell
py -3 -B .\tests\playtest_cases.py --demo .\build\phase-3\samples
.\tools\AnalyzePlaytests.ps1 -InputDir .\build\phase-3\samples -Cohort Synthetic
.\tools\AnalyzePlaytests.ps1 -InputDir .\build\phase-3\qa-data -Cohort QA
.\tools\AnalyzePlaytests.ps1 -InputDir .\playtest-data -Cohort Unclassified
.\tools\AnalyzePlaytests.ps1 -InputDir .\playtest-data -Targets .\tools\playtests\targets.json
```

## Ölçümler ve paydalar

Ana karşılaştırma birimi kapanışı kaydedilmiş **oturumdur**. İlk öğretici ve ilk tur, oturum içinde birer kez sayılır. Süre tabloları ortalama, medyan, p75, p90 ile gözlem/uygun başlangıç sayılarını verir. Yüzdelikler en yakın üst sıra yöntemini, medyan ortadaki değerleri kullanır. Oranlarda olay/fırsat, sayaçlarda ölçülebilen tur/uygun tur gösterilir. Eksik gözlem sıfır süreye çevrilmez.

| Alan | Hesap ve kapsam |
| --- | --- |
| Öğretici | Başlama, ilk yakalama, ilk geri isabet ve bitiş hunisi. Tamamlama ve açık terk, sonucu bilinen ilk öğreticiler üzerinden hesaplanır. Yardımsız bitiş hedefinin paydası yardım durumu ve sonucu bilinen ilk öğreticilerdir. Ayrıca yalnızca yardımsız gruptaki tamamlama oranı gösterilir. İlk salvo isabetsizliğinin paydası sonucu kesinleşen ilk salvolardır. |
| Turlar | Başlangıç, son olay, doğal bitiş, zafer, yenilgi, erken bırakma, kesilme, simülasyon süresi ve oturum başına tur. Zafer/yenilgi tablosu doğal sonuçları kullanır. Dalga kayıpları ilgili dalgaya ulaşan, son dalgası ve sonucu bilinen turlara oranlanır. Boss kimliği eski kayıtta eksikse ayrı gösterilir. |
| Tekrar | İkinci tur paydası ilk sonuç ekranına ulaşan oturumlardır. Üçüncü tur paydası ikinci turu başlatan oturumlardır. Gönüllü geçiş için tekrar düğmesi ve sonraki başlangıç eşleşir. Rapor bırakılan tur sayısını, tekrar oturumlarının toplam oyun süresini ve ilk tur ile sonraki turların ortalaması arasındaki skor, dalga ve süre farkını verir. |
| Güçler | Her gücün teklif sayısı, kararın kaydedildiği tekliflerde seçim oranı ve seçim süresi. Son donanımın tamamı ve kademeleriyle kombinasyon sıklığı. Zafer, skor ve dalga ilişkileri, gücü taşıyan ve doğal sonuca ulaşan turları kapsar. Bu tablolar seçim ile sonuç arasındaki gözlenen birlikteliği gösterir. |
| Ustalık | Kusursuz yakalama / tüm yakalamalar, kusursuz karşılık / tüm salvolar, isabetsiz salvo / tüm salvolar. Dalga başı ve sonundaki sayaç farkları ilerleyen dalgalarda yakalama hassasiyetini verir. Zincir, taşma ve sığmayan mermiye bağlı gerçek çekirdek darbesi ile kaybedilen can ayrıca izlenir. |
| D1, D3 ve D7 | **Ölçülemedi.** Günler arasında onaylı katılımcı eşleştirmesi yoktur. Her yeni kayıtta değişen anahtar yalnızca kopyaları ayıklamak içindir. Aynı kişinin açtığı yeni oturumu benzersiz bir kişi olarak doğrulamak mümkün değildir. |

Şema 2, ilk gerçek salvo sonucunu, dalga ve tur sonu paydalarını, son donanımı ve motor geri çağrı aralıklarını ekler. Şema 1’deki mutlak kusursuz eylem ve isabetsiz salvo sayıları korunur. Eski bir dosyada payda bulunmadığında ilgili oran **ölçülemedi** olarak kalır. Öğretici eylem süresi ile seçim süresinden arka plan çıkarılır. Tur süresi fizik simülasyonundan gelir. [Kayıt hizmeti](../scripts/services/playtest_session.gd) · [Analiz hesapları](../tools/playtests/metrics.py)

## Ürün hedefleri ve karar desteği

| İlk değerlendirme hedefi | Değer |
| --- | --- |
| Yardımsız öğretici bitişi | En az %90 |
| İlk yakalama medyanı | En fazla 5 sn |
| İlk başarılı geri isabet medyanı | En fazla 15 sn |
| İlk turu doğal sonuçla bitirme | En az %75 |
| İlk sonuç ekranından gönüllü ikinci tura geçiş | En az %60 |
| İkinci tur başlangıcından gönüllü üçüncü tura geçiş | En az %40 |

Varsayılan inceleme eşiği her ilgili ölçümde **20 ayrı, kapalı gerçek oyuncu oturumu**. Bu çalışma için seçilmiş bir alt sınırdır. Eşik aşılırsa hızlı yakalama ve geç isabet aynı öğreticide eşleştirilir. Dalga terki, isabetsiz salvolar, az seçilen güç, taşmayla kaybedilen can ve tekrar oranları için gözlemle sınanabilecek sorular üretilir. Teknik gruplarda ürün hipotezi üretilmez. Oturum sayısı benzersiz katılımcı sayısını veya istatistiksel anlamlılığı garanti etmez. [Yapılandırılabilir hedefler ve eşikler](../tools/playtests/targets.json)

## Android cihaz aracı

Tek başına `AndroidQA.ps1` ADB durumunu ve bağlı hedefleri listeler. Tek erişilebilir hedef varsa Android sürümü, model, ABI, ekran ve emülatör özellikleri görünür. Birden çok hedefte cihaz işlemi için seri numarası zorunludur. APK kurulumu ve uygulama başlatma ayrı anahtarlardır. `-Install` paket adını, etkinliği, imzaları ve hizalamayı kontrol eder. Kurulum güncelleme amaçlı `adb install -r` kullanır.

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\AndroidQA.ps1 -Verify
$hedef = Read-Host 'ADB listesindeki hedef seri numarasi'
.\tools\AndroidQA.ps1 -Serial $hedef -Install -Launch
.\tools\AndroidQA.ps1 -Serial $hedef -Collect -DurationSeconds 600 -IntervalSeconds 10
.\tools\AndroidQA.ps1 -Serial $hedef -ListSessions
$dosya = Read-Host 'Paylasimi onaylanan session-....csv dosyasinin tam adi'
.\tools\AndroidQA.ps1 -Serial $hedef -ApprovedSession $dosya -Source Human -Assistance Unknown
```

Toplayıcı yalnızca adı açıkça verilen oturum dosyasını, debug paketin `run-as` erişimiyle kopyalar. Aynı adlı dosyaların farklı içerikleri ayrı kalır. Tanılama çıktıları `build/phase-3/qa/android/capture-*/` altındadır. Oyun işleminin günlüğü, pakete bağlanabilen çökme kayıtları, başlatma durumu, PSS, varsa pil sıcaklığı ve Android termal durumu saklanır. Okunamayan alanlar boş kalır. Uzun testte örnekleme sürerken telefonda oyun oynanır. Pil sıcaklığı ayrı bir sistem sensörü değeridir. `-ApprovedSession` ile alınan dosya varsa `engine-intervals.json` ön plandaki etkin tur aralıklarını verir.

Godot ölçümü iki `_process` çağrısı arasındaki monoton duvar saatidir. Duraklama, seçim ve arka plana geçiş boşlukları çıkarılır. Ortalama tüm aralıkların süre toplamından hesaplanır. p95 her blok için ayrı saklanır. OpenGL oyunlarında Android View istatistikleri oyun yüzeyinin bütün sunumlarını kapsamayabilir. `gfxinfo framestats` dosyası Android arayüzü hakkında tanılama sağlar. Ekrana sunulan kareler, GPU süresi ve fiziksel telefondaki 60 FPS için ayrıca cihaz ölçümü gerekir. [Android yavaş kareler ve çizim kapsamı](https://developer.android.com/topic/performance/issues/render) · [Android dumpsys](https://developer.android.com/tools/dumpsys)

### Emülatörde gözlenenler

Pixel 8 adlı salt okunur AVD, Android 16/API 36, x86_64, 1080 × 2400, GL Compatibility ve NVIDIA RTX 3050 üzerinden OpenGL ES çeviricisi kullanıldı.

- **Çevrimdışı işlev testi.** Wi-Fi ve mobil veri kapalıyken öğreticide yakalama, ilk salvo isabeti, tur içinde gerçek geri isabet, arka plana geçiş ve dönüş, sonuç, tekrar ve kayıt kapatma gözlendi. İki tur içeren tek onaylı dosya dışa aktarıldı. Soğuk etkinlik başlangıcında Android `TotalTime` 1.179 ms, `WaitTime` 1.182 ms bildirdi. Bunlar birer başlatma gözlemidir. [Olay akışı](../build/phase-3/qa/emulator-smoke.json) · [Başlatma kaydı](../build/phase-3/qa/android/capture-jun4wcdw/launch.txt)
- **Süreli test.** 90 saniyelik örnekleme sırasında komutla turlar oynandı ve yeniden başlatıldı. Ayrı oturum dosyasında 12 başlangıç ve 12 son vardı. 10 PSS örneği 191.350–195.794 KiB aralığındaydı. Etkin turlarda 5.025 motor aralığı ölçüldü. Ortalama 16,675 ms idi. Sanal cihazın sensör değerleri telefonun ısınmasını göstermez. [Örnekler](../build/phase-3/qa/android/capture-gn66pxm3/samples.json) · [Motor ölçüm blokları](../build/phase-3/qa/android/capture-rc4ltcm9/engine-intervals.json) · [Oturum kontrolü](../build/phase-3/qa/emulator-sustained.json)
- İncelenen uygulama ve çökme günlüklerinde oyuna ait bir çökme görülmedi. Fiziksel telefon bağlı değildi. Telefonda dokunma hissi, titreşim, ısıl davranış ve sürdürülebilir ekran kare hızı henüz ölçülmedi. [Paket kapsamlı günlük kontrolü](../build/phase-3/qa/device-tool-final.log)

## Android Build-Tools

Paylaşılan SDK’da 28.0.3, 30.0.3, 34.0.0 ve 35.0.0 için paket bildirimi, sürüm dosyası, aapt, aapt2, apksigner, imzalayıcı JAR’ı ve zipalign mevcut. 35.0.1 dizininde yalnızca `.installer` bulunuyor ve SDK listesinde sürüm `unknown`. Android 36 platformu kurulu. Faz 2 export günlüğünde Godot’un kullandığı gerçek imzalayıcı 28.0.3 idi. [SDK envanteri](../build/phase-3/qa/sdk-installed.txt) · [Dosya bütünlüğü](../build/phase-3/qa/sdk-health.json) · [Godot’un sürüm seçim kodu](https://github.com/godotengine/godot/blob/ed1daf0bf/platform/android/export/export_plugin.cpp#L2497-L2609)

Hedef SDK 36 ve hazır Godot APK şablonu için, resmi SDK yöneticisiyle proje içine tam **Build-Tools 36.0.0** ve Platform-Tools kuruldu. Bu Godot ayarları yalnızca `build/phase-3/export-editor/editor_data/` altındadır. Yeni APK’nın gerçek imzalama komutu proje içindeki `36.0.0/apksigner.bat` yolunu kullandı. Hem bu sürümle hem sağlam paylaşılan 35.0.0 ile v2/v3 imza ve 16 KiB hizalama doğrulandı. Paket `com.gerigonder.arcade`, versionCode 3, minimum API 24, hedef API 36, ABI’ler arm64-v8a ve x86_64. Manifestte tek uygulama izni VIBRATE. [İmzalama günlüğü](../build/phase-3/qa/android-export.log) · [Bağımsız doğrulama](../build/phase-3/qa/signature-independent.txt) · [Manifest](../build/phase-3/qa/apk-manifest.txt) · [Godot taşınabilir editör ayarları](https://docs.godotengine.org/en/stable/tutorials/io/data_paths.html#self-contained-mode)

Aynı makinede proje SDK’sını hazırlamak için kullanılan komutlar aşağıdadır. Kopyalanan lisans dosyası bu makinede daha önce kabul edilmiş Android SDK lisansıdır. Yeni kurulumda lisansları SDK yöneticisiyle inceleyip kabul edin. Bu makinedeki güncel `sdkmanager.bat` Android CLI’ye yönlendirir ve paket kimliğini eğik çizgiyle alır. [Resmî SDK yöneticisi](https://developer.android.com/tools/sdkmanager) · [Android CLI](https://developer.android.com/tools/agents/android-cli)

```powershell
$sharedSdk = Join-Path $env:LOCALAPPDATA 'Android\Sdk'
$manager = Join-Path $sharedSdk 'cmdline-tools\latest\bin\sdkmanager.bat'
$privateSdk = [IO.Path]::GetFullPath((Join-Path (Get-Location) 'build\phase-3\android-sdk'))
New-Item -ItemType Directory -Force (Join-Path $privateSdk 'licenses') | Out-Null
Copy-Item -LiteralPath (Join-Path $sharedSdk 'licenses\android-sdk-license') -Destination (Join-Path $privateSdk 'licenses')
& $manager "--sdk_root=$privateSdk" 'build-tools/36.0.0'
& $manager "--sdk_root=$privateSdk" 'platform-tools'
Get-Item "$privateSdk\build-tools\36.0.0\lib\apksigner.jar", "$privateSdk\build-tools\36.0.0\zipalign.exe"
.\tools\Export.ps1 -Target Android -AndroidSdkRoot $privateSdk
```

Paylaşılan SDK’nın eksik 35.0.1 paketine dokunulmadı. Sistem yöneticisi ayrıca bu paketi onarmayı seçer ve kullanıcı açıkça onay verirse, yukarıdaki `$manager` ve `$sharedSdk` ile aşağıdaki komutlar kullanılabilir. Bunlar bu teslimde çalıştırılmadı. Paylaşılan paket onarımı test ZIP’ini üretmek için gerekmez.

```powershell
& $manager "--sdk_root=$sharedSdk" --uninstall 'build-tools/35.0.1'
& $manager "--sdk_root=$sharedSdk" 'build-tools/35.0.1'
& $manager "--sdk_root=$sharedSdk" --list_installed
Get-Item "$sharedSdk\build-tools\35.0.1\package.xml", "$sharedSdk\build-tools\35.0.1\lib\apksigner.jar", "$sharedSdk\build-tools\35.0.1\zipalign.exe"
```

## Doğrulama ve yeniden paketleme

| Kontrol | Gözlenen sonuç |
| --- | --- |
| Faz 2 ve Faz 3 Godot kontrolleri | 196 kabul kontrolü ve 11 yeni kayıt kontrolü, toplam **207/207**. Gerçek salvo, taşma hasarı, yeniden kullanılan mermi, donanım, ayrı kayıt anahtarı, kare blokları ve arka plan boşluğu sınandı. [Godot günlüğü](../build/phase-3/qa/test-all.log) |
| Analiz ve Android araç testleri | **21/21**. Geçerli, yarım, son satırı kesik, bozuk, boş, yinelenen, aynı isimli farklı, eksik olaylı ve sınıflandırması çelişen dosyalar sınandı. Testler ayrıca sıfır paydayı, eski şemayı, çoklu tur/gücü, zaman yüzdeliklerini, yardım ve QA ayrımını, veri yetersizliğini, ADB hedef seçimini, log süzmeyi ve tek dosya onayını kapsar. [Birleşik test günlüğü](../build/phase-3/qa/final-tests.log) |
| Dayanıklılık | 100 tur, 11.258 saniye simülasyon, nesne ve statik bellek sayacı farkı 0, hata 0. [Soak günlüğü](../build/phase-3/qa/test-soak.log) |
| Windows | Dağıtılan EXE başlatıldı. GL Compatibility ile 450 × 800 açılış görüntüsünden sekiz kare üretildi. Ayrı masaüstü çizim probu 600 karede geçti. [EXE günlüğü](../build/phase-3/qa/windows-gl.log) · [EXE görüntüsü](../build/phase-3/qa/windows-frames/menu00000007.png) · [Çizim probu](../build/phase-3/qa/render.log) |
| Çevrimdışı HTML | Chrome’un ağ erişimi kapalıyken boş rapor ve sentetik rapor açıldı. Yardım filtresi ve bölüm bağlantısı çalıştı. 390 piksel mobil ve iki masaüstü görünümünde dış ağ isteği, JavaScript hatası ve sayfa düzeyinde yatay taşma görülmedi. [Tarayıcı kontrolü](../build/phase-3/qa/report-browser.json) |
| Paket | ZIP yeniden açılıp her dosya SHA-256 listesine karşı okundu. Dağıtıma ham oturum dosyaları, tanılama günlükleri veya imza anahtarı eklenmez. [Paketleme günlüğü](../build/phase-3/qa/package.log) |

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\Test.ps1 -Visual
powershell -ExecutionPolicy Bypass -File .\tools\Test.ps1 -Suite soak
powershell -ExecutionPolicy Bypass -File .\tools\TestPhase3.ps1
powershell -ExecutionPolicy Bypass -File .\tools\Export.ps1
powershell -ExecutionPolicy Bypass -File .\tools\PackagePlaytest.ps1
Get-FileHash -Algorithm SHA256 .\build\phase-3\distribution\GeriGonder-0.3.0-oyuncu-testi.zip
```

| Dağıtılan çıktı | Bayt | SHA-256 |
| --- | ---: | --- |
| Windows EXE | 110598208 | `27af30d08909929179917463bf33fe5d3619aefd47e0cc3feed644203a45b274` |
| Android debug APK | 58390720 | `b0eb53bb91a23584652a0fd6ccbc353597c693068d001569d7c7d66c2a88b53e` |
| Oyuncu testi ZIP’i | 97286212 | `27615fe6bed8e36faee73621683f4563c608f6dada348a88fed640d5ddc26716` |
