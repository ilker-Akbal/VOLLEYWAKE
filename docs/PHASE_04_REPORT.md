# GeriGonder 0.4.0 · Faz 4 teslimi

Oyuncu Classic’e ana menüden tek dokunuşla başlar. Anlamlı bir yenilgi kristal kazandırır, biriken kristaller Hangar’da canlı önizlenebilen görünümler açar. Dört kalkan profili farklı yakalama ve karşı saldırı tercihleri sunar. Sonsuz, Boss Serisi ve sekiz mücadele aynı tek parmak kontrolünü kullanır.

| Teslim | İçerik |
| --- | --- |
| [Windows oyunu](../build/phase-4/windows/GeriGonder.exe) | x86-64, gömülü oyun verisi, 0.4.0 |
| [Android debug APK](../build/phase-4/android/GeriGonder-debug.apk) | `com.gerigonder.arcade`, versionCode 4, en düşük API 24, hedef API 36, arm64-v8a ve x86_64 |
| [Oyuncu testi ZIP’i](../build/phase-4/distribution/GeriGonder-0.4.0-oyuncu-testi.zip) | İki oyun paketi, kurulum, katılımcı bilgisi, geri bildirim, USB aracı, lisanslar ve içerik özeti |
| [Ekonomi tasarımı](ECONOMY_DESIGN.md) · [Oyuncu testi protokolü](PLAYER_TEST_PROTOCOL.md) | Formül, tüm fiyatlar, başarılar, altı senaryo ve saha testi görevleri |

## Kaynak ve çalışma tabanı

Kabul edilen Faz 3 kaynak ağacı, ayrı bir geçici Git indeksiyle diskteki dosyalara karşı doğrulandı. `phase-4-development` doğrudan `phase-3-validation` commit’i `1dce50f` üzerinden açıldı. Faz 2 referansı `4cd5555`. Motor Godot 4.7.2 Stable, dil typed GDScript, çizici GL Compatibility. Özgün siluetler, yay bitişleri ve izler Godot’un 2B çizim işlevlerini ve mevcut lisanslı proje varlıklarını kullanır.

## Oyuncunun seçimleri

| Profil | Hazne | Yakalama yarı açısı | Karşı atış sonrası toparlanma | Açılma ve oyun tarzı |
| --- | ---: | ---: | ---: | --- |
| Sentinel | 8 | 0,830 rad | 250 ms | Başlangıç. Classic’in önceki dönüş hızı ve dengesi. |
| Titan | 8 | 0,996 rad | 337,5 ms | Toplam 5 yakalama. Geniş yayıyla yan atışları toplar. Erken boşaltılan haznenin ardından daha uzun savunmasız kalır. |
| Phantom | 8 | 0,664 rad | 175 ms | Tek turda 10 kusursuz yakalama. Dar alanı daha hassas nişan gerektirir ve hızlı karşılık vermeye izin verir. |
| Accumulator | 10 | 0,7055 rad | 280 ms | Üç ayrı turda dolu hazne. Uzun salvolar için yer açar, dar yay ve daha uzun toparlanma getirir. |

Kapasitör I/II, başlangıca 2/4 birim ekler. Normal üst sınır 14, Dar Hazne kuralında üst sınır 3’tür. Füzyon I/II eşiği 4/3 birimdir. Aşırı Yük I/II mevcut kapasitenin %75 / %62,5 doluluğunu kullanır. Accumulator’da ilave yer aynı zamanda yüzdesel eşiği yükseltir. Dört profil de aynı dönüş hızını ve mühimmat maliyetlerini kullanır. [Ekipman kaynakları](../resources/equipment/) · [Silah ve güç uygulaması](../scripts/upgrades/loadout.gd)

- **6 çekirdek** — Camgöbeği Reaktör, Güneş Ocağı, Mor Yarık, Zümrüt Matris, Kızıl Nabız, Kutup Sıfırı. Güneş Ocağı kanatlardan, Zümrüt Matris dört ayrı hücreden, Kutup Sıfırı dallı bir kristalden oluşur. Can dilimleri ve hasar tepkisi çekirdeğin çevresinde kalır.
- **6 kalkan görünümü** — Alan Yayı, Pirinç Perçin, Prizma Camı, Kafes, Yörünge Rayları, Kutup Kanatları. Görünüm yay üzerinde işaret bırakır. Gerçek yakalama alanını seçilen profil belirler.
- **4 karşı saldırı izi** — İyon Çizgisi, Çift İz, Yıldız Tozu, Şerit. Yalnız dost karşı atışlarında çizilirler. Mühimmat uçları, düşman uyarıları ve darbe göstergeleri kendi işaretlerini korur.
- **Hangar ve sonuç** — Oyuncu kilitli içeriği önce izleyebilir. Fiyat, eksik kristal, açılma eylemi ve kalkan değerleri seçimle değişir. Kazanılan tutar otomatik kaydedilir. Sonuç ekranında temel ve hedef payları, açılanlar ve yeniden oynama görünür. Ayrıntılar sonraki başarıya kalan ilerlemeyi gösterir.

## Modlar ve mücadeleler

Classic, Sonsuz ve Boss Serisi için ayrı rekorlar tutulur. Sekiz mücadelenin her biri de kendi kural kimliğiyle saklanır. Skor, en ileri dalga, en uzun süre, zafer sayısı ve kazanılan turlarda en kısa bitirme süresi bağımsız alanlardır. `RunSession` her tur için `GameBalance` kopyası alır. `GameModeSpec` hedef, ilk düzen, süre, kapasite, ustalık ve ödül parametrelerini sağlar. Düşman zamanlaması, çarpışma, hazne ve geri atışlar ortaktır. [Mod kaynakları](../resources/modes/) · [Tur simülasyonu](../scripts/core/run_session.gd)

| Mod | Oynanış ve bitiş |
| --- | --- |
| Classic | 120 saniyede beş dalga. 0 / 15 / 40 / 70 / 100. saniyelerde yeni dalga başlar. Son dalgada önceki kurallara göre Muhafız veya Mimar gelir. Varsayılan ilk öğretici ve dört güç seçimi korunur. |
| Sonsuz | Normal sektör yaklaşık 18 saniyedir. Her beşinci sektörde Muhafız ve Mimar sırayla gelir. Boss yenilince sonraki sektör başlar. Tehdit bütçesi en fazla 3 artar. Düşman bileşimi döner, doğuş ve saldırı aralıkları sınırlı biçimde kısalır. Sekiz gücün 16 kademesi dolunca her yeni sektörde 150 skor kazanılır. Tur duraklatılarak bitirilebilir. |
| Boss Serisi | Classic öğreticisi erişimi açar. Muhafız ve Mimar’dan önce birer güç seçilir. Arada uçan mermiler temizlenir ve üst sınıra kadar bir can geri gelir. İkinci boss’u 110 saniye içinde yenmek seriyi tamamlar. |

Her mücadele tekrar oynanabilir. İlk zafer bir kez 8 kristal kazandırır. Sonraki zaferlerde normal oyun getirisi devam eder. Ustalık bir defa kazanıldığında sonraki denemeler onu düşürmez.

| Mücadele | Karar ve bitiş koşulu | Süre sınırı | Ustalık |
| --- | --- | ---: | --- |
| Ağır Yağmur | Ağır taşıyıcılardan altı ağır mermi yakala | 52 sn | ≤28 sn |
| Dar Hazne | Üç birimlik hazneyle altı salvo isabet ettir | 52 sn | ≤30 sn |
| Hassas Karşılık | Yakalamadan hemen sonra üç kusursuz karşılık isabet ettir | 52 sn | ≤25 sn |
| Prizma Fırtınası | Farklı çıkışlardan gelen beş prizma mermisini yakala | 54 sn | ≤26 sn |
| Zincir Ustası | Zincir II ile yan yana iki hedefi tek salvoyla yok et | 58 sn | ≤30 sn |
| Son Direniş | İki canla 32 saniye dayan ve en az iki yakalama yap | 42 sn | Hasar almadan bitiş |
| Füzyon Labı | Füzyon I ile dört birimlik mızrak oluşturup iki salvo isabet ettir | 65 sn | ≤35 sn |
| Mimar Protokolü | Mimar’ın çok çıkışlı saldırılarını yönet ve boss’u yen | 60 sn | ≤35 sn |

## Kalıcı ilerleme ve eski kayıtlar

`user://profile.json` şema 2, cüzdanı, sahipliği, dört seçili yuvayı, 24 başarıyı, mücadeleleri, rekorları ve birikimli sayaçları tutar. XP, güç seçimi, geçici hazne ve kombo her turda yeniden başlar. Her gerçek tur için üretilen 128 bit kimlik, başlarken profile ayrılır. Sonuç açık kimliği tüketir. Ödül, ilk tamamlama işareti, başarılar, ekipmanlar ve rekor tek profil revizyonunda birlikte yazılır. Satın alma da bakiyeyi ve sahipliği aynı işlemde günceller.

Her yazıcı kendi benzersiz sahip işaretini taşıyan kilit dizinini tek adımda yayımlar. Windows’ta başka bir oyuna ait kilidin sahibi yerel işlem tablosuyla doğrulanır. Kapanmış sürecin kilidi geri alınabilir. Yazıcı kilit altında son revizyonu okur. Önce doğrulanmış tam işlem dosyası, ardından geçici profil yazılır. Önceki geçerli ana kopya yedeğe taşınır ve yeni kopya yayımlanır. Yarım yazımdan açılışta geçerli işlem dosyası veya yeni revizyon tamamlanabilir. Bozuk veri ve bilinmeyen içerik için tür, aralık ve sahiplik kontrolleri uygulanır. Bu mekanizma kesintilerde işlemin tutarlılığını korur. Cihazdaki dosyayı elle değiştirebilen biri yerel bakiyeyi de değiştirebilir. [Profil uygulaması](../scripts/services/profile_store.gd) · [Arıza senaryoları](../tests/phase_four.gd)

Faz 1–3’ün eski şema 1 kayıtlarından skor Classic’e, toplamlar ve tercihler kendi alanlarına taşınır. Dil, öğretici, ses, titreşim, sarsıntı ve efekt durumu korunur. Geçmiş yakalama, kombo, tamamlanan öğretici ve zafer gibi saklanmış kanıtlar ilgili rozetleri ve bağlı içeriği açar. Bilinmeyen geçmiş boss türleri ve kusursuz yakalama sayıları tahmin edilmez. Migrasyon kristal ödemesi yapmaz.

24 başarının her birinin koşulu ve ödülü [ekonomi tasarımında](ECONOMY_DESIGN.md) bulunur. İlk isabet, kusursuz karşılık, kombo, tek salvoda çoklu imha, iki boss türü, Sonsuz’da iki dakika, mücadele çeşitliliği, Füzyon + Kapasitör zaferi, koleksiyon ve 25 anlamlı tur ayrı olaylarla ilerler. Başarı ekranı hedefi ve sayacı gösterir.

## Ekonomi ve yerel oyuncu testi

Enerji kristalinin temel getirisi katılım, yakalama, geçilen dalga ve boss’lardan gelir. İlk kozmetik 10, en pahalı kozmetik 105 kristaldir. Altı senaryo × beş kontrol noktası gerçek profil işlemlerinden geçirildi. Yeni başlayan model ilk ve 50. turlarda 9 ve 362, erken kaybeden 4 ve 206, uzun Sonsuz modeli 62 ve 1.832 kristale ulaştı. Bakiyeler harcamasız modeldir. Gerçek ödüllü reklam bulunmaz. Sağlayıcı arayüzü normal ödemeden ayrı çalışır ve yalnız otomatik testte doğrulanmış bir bonus üretilir. [Simülasyonun tüm çıktısı](media/phase4/economy.json)

CSV kaydı oyuncunun açık tercihiyle başlar. Şema 2’ye oyun sürümü, mod, kural, kalkan ve görünüm kimlikleri, kristal hareketleri, açılanlar ve mücadele sonucu eklendi. Eski şema 1/2 dosyaları okunur. Oturum sırasında kazanılan test ilerlemesi bellek profilinde kalır. HTML/JSON raporları sürümü, modu ve kaynağı ayırır. Oturum düzeyindeki Hangar harcaması yalnız sürüme atfedilir.

Karşılaştırma girdisinde 0.3.0’dan iki teknik oturum ve 14 Classic denemesi, 0.4.0’dan dört modu kapsayan tek otomatik QA oturumu vardı. Analiz beş ayrı sürüm/mod sayfası üretti. Ayrı sentetik örnekte beş dosya işlendi. Onaylı insan klasöründe **0 oturum** var. [İnsan oturumları raporu](../build/phase-4/playtest-analysis/report.html) · [Sürüm ve modlara göre QA raporu](../build/phase-4/playtest-analysis/qa/report.html)

## Regresyon ve dayanıklılık

| Doğrulama | Gözlem |
| --- | --- |
| Godot kontrolleri | **481/481**. Kabul edilen 207 kontrol ve 274 ek kontrol. Tur başına tek ödeme, tekrarlı kayıt/alışveriş, iki profil örneği, bozuk geçici dosya, eski profil, sıfır bakiye, kilitli içerik, bonus tekrarı, TR/EN paneller ve güvenli alanlar dahil. |
| Aynı anda yazan iki süreç | İki ayrı Windows süreci aynı sonuç kimliğini kapatıp Güneş Ocağı’nı almaya çalıştı. 30 tekrarda her seferinde tek tur, 14 kristal ödül, tek 12 kristallik satın alma ve 2 kristal bakiye kaydedildi. 12 ek tekrarda aynı yarışa iki ayrı etkin tur ve süreç kapanırken bırakılan sahip kilidi eklendi. Ayrı turların ikisi de ödendi ve kilit geri alındı. |
| Ekipman matrisi | 4 profil × 8 güç × 2 kademe × 4 mühimmat. Her bağımsız birleşimde gerçek yakalama ve geri atıştan sonra ilgili etkinin çalışması doğrulandı. Birikimli güçler, yakalama açısının iç/dış sınırı ve azami kapasiteler ayrıca sınandı. |
| Python araçları | **27/27**. Önceki 21 test ve altı yeni analiz testi. Karma sürüm/mod, aynı kurallarda tekrar, beşin ötesinde dalga, eksik veri ve teknik kaynak ayrımı dahil. |
| Gerçek oyun girdileri | **18/18 rota**. Dört kalkan × Classic seed 24 ve 73. Sentinel ile Boss Serisi, sekiz mücadelenin tümü ve 30 dakika Sonsuz. Pilot motorun basılı tutma, nişan, bırakma ve güç seçimi girişlerini kullandı. |
| Uzun Sonsuz | 1.800 sn, 108. sektör, 21 boss, 16 güç kademesi. Rota boyunca en çok 3 düşman mermisi, 11 karşı atış ve 4 eşzamanlı düşman. Yoğun çizim ayrıca sınandı. |
| Art arda tur | 100 tur, 11.258 simülasyon saniyesi. Son ölçümde nesne sayısı ve statik bellek farkı sıfırdı. |
| Arayüz | İki dilde dört yeni panelde üç güvenli alan ölçüsü. Panel etiketleri ve düğmelerin sınırları ölçüldü. En dar test alanında etkileşimli hedeflerin kısa kenarı en az 32 görünüm pikseliydi. Genişlik taşmaları giderildi. Masaüstü, uzun ekran ve tablet düzeni, tekrar açılan Hangar, varsayılan erişilebilirlik ayarları, fare ve dokunma akışı sınandı. |

[Godot kabul testlerinin günlüğü](../build/phase-4/qa/acceptance-final.log) · [Süreçlerin eşzamanlı yazma ve kapanma sonuçları](../build/phase-4/qa/process-races.txt) · [Araç testleri](../build/phase-4/qa/delivery-tools.log) · [18 rotanın çıktısı](media/phase4/mode-routes.json) · [Dayanıklılık günlüğü](../build/phase-4/qa/test-soak.log)

## Masaüstü performansı

Core i7-13700H, RTX 3050 6 GB Laptop, GL Compatibility, 450 × 800, 120 FPS hedefi ve 60 Hz fizik kullanıldı. Aşağıda aynı araç ve senaryoda ölçülmüş süreç kare aralığı p95 değerleri milisaniye cinsindedir. İlk yedi satırda senaryo başına 960 örnek vardır. Son satır aynı Classic karşılaşmasının dördüncü dalgasında Faz 3 ve Faz 4’te ayrı ayrı ölçülen 600 kareyi karşılaştırır.

| Eşdeğer senaryo | Faz 2 p95 | Faz 3 p95 | Faz 4 p95 |
| --- | ---: | ---: | ---: |
| Normal | 8,417 | — | 8,422 |
| Yoğun | 8,435 | — | 8,426 |
| Boss | 8,433 | — | 8,415 |
| Çoklu hedef | 8,429 | — | 8,423 |
| Zincir | 8,410 | — | 8,434 |
| Stres | 11,811 | — | 11,887 |
| Peş peşe tekrar | 9,699 | — | 9,661 |
| Classic, dördüncü dalga | — | 8,393 | 8,391 |

Yeni senaryolarda 35 ısınma karesinin ardından 300 kare ölçüldü. Hangar’ı açıp farklı önizlemeler seçme ve kapatma p95 **8,353 ms**, Muhafız **8,356 ms**, Mimar **8,348 ms**, ileri Sonsuz **8,351 ms**. Bu dört koşulda ortalama yaklaşık **120 FPS** görüldü. Azami kapasite 14, 48 düşman mermisi, 64 karşı atış ve sürekli yoğun efekt üreten ayrı sahnede p95 **12,619 ms**, ortalama **84,72 FPS**, en çok 88 etkin efekt ölçüldü. Yapılandırılmış efekt tavanı 88’dir. Bu son sahne 120 FPS hedefinin altında kaldı. [Faz 2 referansı](media/phase2/benchmark.json) · [Faz 3 referansı](../build/phase-3/qa/desktop-profile.json) · [Faz 4 benchmark](../build/phase-4/qa/benchmark.json) · [Yeni iş yükleri](media/phase4/phase4-render.json)

## Paket ve cihaz doğrulaması

Windows teslim EXE’si doğrudan çalıştırıldı. Başlangıç testi sıfır dönüş koduyla kapandı. İkinci açılışta gerçek OpenGL çizicisi 450 × 800 boyutunda sekiz ana menü karesi yazdı. [Windows çizim günlüğü](../build/phase-4/qa/windows-gl.log) · [EXE’den alınan kare](../build/phase-4/qa/windows-delivery-frames/menu00000007.png)

Android dışa aktarımı projedeki Build-Tools **36.0.0** ile yapıldı. APK v2/v3 imzası ve `zipalign -c -P 16 4` denetimi geçti. Bağımsız Build-Tools 35.0.0 ile ikisi de yeniden doğrulandı. Manifestteki uygulama izni titreşimdir. [Sürüm paketleme günlüğü](../build/phase-4/qa/release-export.log) · [APK bildirimi](../build/phase-4/qa/apk-manifest.txt) · [Bağımsız paket denetimi](../build/phase-4/qa/apk-independent.txt)

Pixel 8 Android 16 / API 36, x86_64, 1080 × 2400 emülatörünün iki ayrı salt okunur örneğinde uçak modu açıldı. Android bağlantı hizmeti her iki kurulumda da etkin varsayılan ağ listesini boş bildirdi. Birinci kurulumda sıfır kristal ve başlangıç yükü görüldü. İkinci örnekte gerçek 0.3.0 APK ile öğretici ve bir Classic turu oynandı, ardından aynı paket `adb install -r` ile güncellendi. Eski rekor, toplamlar, dil, ses, titreşim ve öğretici karşılaştırıldı. Üç kısa yenilgide sırasıyla 4, 8 ve 12 kristale ulaşan bakiyeyle Güneş Ocağı alındı ve kuşanıldı. Sonsuz turundan sonra süreç kapatılıp açıldı. 4 kristal, seçili çekirdek ve her iki modun rekorları korundu. [Temiz kurulum](../build/phase-4/qa/android-e2e/fresh.json) · [Güncelleme ve yeniden açılış](../build/phase-4/qa/android-e2e/upgrade.json) · [Android Hangar görüntüsü](media/phase4/android-hangar.png)

| Dosya | Bayt | SHA-256 |
| --- | ---: | --- |
| Windows EXE | 110683160 | `bee0128e826e79812b00c1f1c74d27053e1c4fa2e90487f2876dd92ba2d34e32` |
| Android APK | 58461208 | `cfdee60302bc00a2e9a58374daf49c2c19f1a8b36d59ad7428f36b0ac7429a6a` |
| Oyuncu testi ZIP’i | 97399059 | `69158e80461252f1f22b93e3a7ddc3e68644e5f769c5c1c05bdf306f5e9eddce` |

Faz 3 EXE, APK ve oyuncu testi ZIP’inin SHA-256 özetleri Faz 4 öncesi alınan üç değerle eşleşti. [Faz 3 paketleri ve özetleri](PHASE_03_REPORT.md)

## Ekran görüntüleri

| Hangar’da satın alınan çekirdek | Mücadelenin açık hedefi | Classic sonucu ve kalıcı ödül |
| --- | --- | --- |
| ![Güneş Ocağı seçili](media/phase4/hangar-solar-tr.png) | ![Füzyon Labı, hedef ve ustalık](media/phase4/challenges-tr.png) | ![Classic zaferi, kristal dökümü ve tekrar](media/phase4/classic-result-tr.png) |

[Ana menü](media/phase4/home-en.png) · [Kalkan profili](media/phase4/equipment-tr.png) · [Başarı ilerlemesi](media/phase4/achievements-tr.png) · [Mod seçimi](media/phase4/modes-tr.png) · [Boss Serisi](media/phase4/boss-rush-tr.png) · [Sonsuz](media/phase4/endless-tr.png)

## Sınırlar ve saha soruları

- Bir oturumun beklenmeden kapanması sırasında son yazılmış geçerli profil revizyonu kurtarılır. Uygulama henüz sonuç yazımına ulaşmadan kapatılırsa sonraki açılış ana menüden başlar.
- Emülatör dokunma, güncelleme, dosya kalıcılığı ve çevrimdışı akış hakkında kanıt verir. Fiziksel telefonda FPS, ısınma, pil tüketimi, titreşim hissi ve elde rahatlık ölçülmedi.
- Kontrollü pilot bütün profillerle Classic’i bitirdi. İnsanların Phantom’un dar açısını veya Titan’ın toparlanmasını hangi koşullarda tercih edeceği açık bir sorudur. İlk kozmetiğe 1–3 turda erişim, farklı mücadelelerin okunabilirliği, yenilginin ardından oynama isteği ve koleksiyon temposu da sahada ölçülecektir.
- Oturumları birbirine bağlayan oyuncu kimliği bulunmadığı için bu teslimde retention ve oyuncu memnuniyeti ölçümü yoktur.

## Yeniden çalıştırma

Proje kökünde Windows PowerShell kullanılır. Android dokunma testi boş ve kullanılabilir bir Pixel_8 AVD ister. Farklı bir AVD için `--avd` seçilebilir. Test kendi salt okunur örneğini başlatır ve kapatır.

```powershell
.\tools\Test.ps1 -Visual
.\tools\Test.ps1 -Suite soak
.\tools\Benchmark.ps1
.\tools\CapturePhase4.ps1
.\tools\Export.ps1
python -B tests/android_phase_four.py --case both
.\tools\AnalyzePlaytests.ps1 -InputDir .\playtest-data -Cohort Human -GameVersion 0.4.0 -Mode Classic
.\tools\PackagePlaytest.ps1
```
