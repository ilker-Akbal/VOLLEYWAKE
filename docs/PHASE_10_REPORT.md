# VOLLEYWAKE 0.10.0 · Faz 10 teslim raporu

300 bölüm, kalıcı satın alma veya ödüllü reklam kullanmadan, başlangıçtaki Sentinel gövdesiyle tamamlandı. İlk geçişlerin her biri oyuncu girdisi üreten 60 Hz pilotla oynandı. 900 yıldıza ulaşmak için sonradan **57 farklı bölüme 64 tekrar** yapıldı. 300. seviyede dört ücretsiz ekipman düzeni üçer tohumda kazanabildi. Yayına hazır fiziksel Android performansı henüz doğrulanmadı.

**Kaynak.** `phase-10-combat-polish`, PR #3'ün `phase-9-campaign` dalındaki `90e6b14c2644ff83e3d78fbf4e7bcccd4279f4c7` üzerine açıldı. Oynanış ve paketleme kaynağı `bc93e7518394038771ce72f6dba91fbf8f295538`. Takip eden commitler doğrulama araçlarını, varlık üreticilerinin biçimini ve belgeleri içerir. Tam teslim başı özel depoda `git rev-parse phase-10-combat-polish` ile okunur. Godot `4.7.2.stable.official.ed1daf0bf`, GL Compatibility, 60 Hz fizik, Android `versionCode 11`, `com.gerigonder.arcade` ve `user://profile.json` kullanıldı. Main ve önceki PR'lar kendi başlarında kaldı. [Sürüm notları](RELEASE_NOTES_0_10_0.md)

## Savaş sahnesi

İlk Pulse atışında turkuaz izin önünde ayrı bir çekirdek görünür. Railgun geçilen hedefte kısa bir halka bırakır. Scatter’ın koni çizgileri gerçek saçma açılarını, katmanlı ışının ucu en yakın gövdenin çarpışma sınırını izler. Düşman uyarıları, buz, çatlak ve işaret simgeleri düşük kaliteye de çizilir. On dünya için ayrı ortam karesi, on silah için ayrı ateş sesi, hafif/ağır temas, zırh kırığı ve boss zayıf noktası için dört ek ses üretildi. On yedi yeni ses ve görsel varlığı ayrı klasörde yeniden üretilerek bayt düzeyinde eşlendi. Sekiz ses kanalı, on bağlantı ve en fazla dokuz hasar sayısı kullanılır. Azaltılmış hareket ambiyans dönüşünü ve kamera sarsıntısını keser.

| Erken savaş, 0.9.1 → 0.10.0 | Geç savaş, 0.9.1 → 0.10.0 |
| --- | --- |
| ![Seviye 1 karşılaştırması](qa/phase10/compare-001.webp) | ![Seviye 270 karşılaştırması](qa/phase10/compare-270.webp) |

Üç gövde ve mühimmat yönü aynı karşılaşmada karşılaştırıldı. Beyaz çekirdeğin uç ve iz ayrımı telefon ölçeğinde daha iyi seçildiği için varsayılan olarak kullanıldı. Renk ve görünüş hakkındaki bu karar geliştirici incelemesine dayanır. [Üç oyun içi deneme](qa/phase10/directions.webp) · [Standart ve düşük kalite](qa/phase10/quality.webp) · [Silahlar 1–5](qa/phase10/weapons-1.webp) · [Silahlar 6–10](qa/phase10/weapons-2.webp) · [Özgün kaynaklar](COMBAT_ART.md) · [10 sesin PCM ve savaş görüntüsü parmak izleri](qa/phase10/content.json) · [Tasarım araştırması](COMPETITIVE_DESIGN_RESEARCH.md)

0.10.1 düzeltmesinde bu galerinin Beam Laser karesi, 0.10.0 kaynağında lazer bir gövdeye temas ederken yeniden çekildi. [Yeni savaş kayıtları ve ölçümler](PHASE_10_POLISH_UPDATE.md)

## Ekipman ve kontrol

On ana silah ve yirmi destek katalogda. Her destek iki dilde bulunup normal alım ve kuşanma yollarından geçirildi. Tri-Pulse, Vulcan Storm, Hyper Rail, Thunder Vortex, Cluster Nova, Absolute Zero, Solar Lance, Hellstorm, Shrapnel Storm ve Armada için test, önce gerçek seçim kartını açtı, sonra beklenen atış, alan, sekme, donma, önleme veya ikincil teması gözledi. On reçetenin her biri silah II + destek I ister. Uygun tarifler turla öncelik alır. Cooling System'in önceki `cooling` kimliği kullanıldı. Her evrimde fare bırakıldıktan sonra **0 yeni ana salvo** üretildi. Işının ek hasarı da bırakıldığı anda kesildi. Fare, dokunma, sürükleme, ikinci parmak, merkez, odak ve duraklatmadan dönüş mevcut kontrol testlerine dahil. [TR/EN ekipman ve kartlar](qa/phase10/equipment.webp) · [Etkinleşme sayaçları](qa/phase10/simulation.json)

Dolduran olay ilk doğrudan oyuncu temasıdır. İkincil parçalar, zincirler, patlamalar ve filonun saldırıları yeni yük üretmez. Yük gerektiren desteklerden kritik reaktör gerçek kritiklere ayrıca 0,45 sn giriş aralığı uygular. EMP normal saldırı hazırlığını keser, ağır birimi 0,35 sn durdurur ve boss hazırlığına en çok 0,18 sn ekler. Ağır darbe zırhının 6,5 sn beklemesi vardır. Ayrı sayaç ve sayısal sınırlar oyunun ana ateş saatini kesmez.

## Karşılaşma ölçümü

0.9.1'de üst sınırlar 3–9'du. Yükseltmesiz pilot örneklenen dokuz bölümde 27/27 kazandı. Faz 10'da ilk on bölümün her biri başlangıç Pulse ile üç tohumda tamamlandı (30/30). Üst sınırlar sırasıyla 5, 8, 12, 16, 20, 24 ve 30. Ölçülen eşzamanlı sayılar oyuncunun gemileri ne kadar hızlı durdurduğuna da bağlı.

| Seviye | Stok geçiş 0.9.1 → 0.10.0 | Kariyer geçiş | Süre¹ sn | Boss¹ sn | Can² | Tepe düşman¹ |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 3/3 → 3/3 | 3/3 | 33.2 → 26.8 | 0.0 → 0.0 | 100–100 | 1 → 1 |
| 10 | 3/3 → 3/3 | 3/3 | 44.4 → 35.4 | 9.2 → 8.9 | 83–93 | 2 → 2 |
| 30 | 3/3 → 3/3 | 3/3 | 47.4 → 49.0 | 9.1 → 14.5 | 88–115 | 3 → 3 |
| 60 | 3/3 → 3/3 | 3/3 | 71.0 → 54.5 | 8.6 → 16.6 | 107–117 | 3 → 4 |
| 120 | 3/3 → 3/3 | 3/3 | 80.8 → 62.3 | 17.2 → 19.1 | 112–114 | 3 → 5 |
| 180 | 3/3 → 0/3 | 3/3 | 89.0 → 61.4 | 8.8 → 21.5 | 108–128 | 3 → 5 |
| 240 | 3/3 → 0/3 | 3/3 | 81.7 → 62.2 | 7.0 → 21.1 | 94–134 | 3 → 8 |
| 270 | 3/3 → 0/3 | 3/3 | 88.8 → 72.5 | 8.4 → 30.1 | 91–108 | 4 → 7 |
| 300 | 3/3 → 0/3 | 3/3 | 99.4 → 69.7 | 11.7 → 27.9 | 99–133 | 3 → 8 |

¹ Sürelerde 0.9.1 başlangıç silahı ile 0.10.0 o bölüme kadar kazanılmış donanımın üç tohum medyanları gösterilir. Tepe düşman sütunu üç tohumun maksimumudur. Boss süresi ilk komutan girişinden sonuç anına kadardır. ² O bölüme uygun Faz 10 donanımıyla bitiş canı. Başlangıç canı kalıcı kademelere bağlıdır. Tohumlar `49100+n`, `55000+n` ve `61700+n`. Her iki sürümde aynı nişan ve kaldırma politikası kullanıldı. Yeni sürüm uygun evrimleri de seçebiliyor. Aynı donanımla bire bir karşılaştırma için iki sürümün `stock` satırları dosyalardadır. [0.9.1 ham sonuçları](qa/phase10/baseline.json) · [141 denemenin sonuçları](qa/phase10/milestones.json)

### 300. seviye ve teçhizatın edinilmesi

| Ücretsiz donanım | Silahlar · destekler | 49400 | 55300 | 62000 |
| --- | --- | ---: | ---: | ---: |
| Dengeli | Pulse / Railgun / Plasma · Orbit Shield / Armor Breaker / Minefield | 133 HP · 18.5 sn | 112 HP · 29.3 sn | 99 HP · 27.9 sn |
| Tek hedef | Railgun / Gatling / Beam · Armor Breaker / Critical Reactor / Critical | 88 HP · 32.7 sn | 83 HP · 32.2 sn | 88 HP · 31.5 sn |
| Alan kontrolü | Railgun / Tesla / Beam · Gravity Well / Critical Reactor / Nanobots | 105 HP · 30.1 sn | 88 HP · 41.9 sn | 33 HP · 52.4 sn |
| Savunma | Pulse / Plasma / Tesla · Orbit Shield / Barrier / Nanobots | 154 HP · 42.7 sn | 132 HP · 48.3 sn | 131 HP · 43.6 sn |

Hücreler kazanıldığında kalan istasyon canı ve etkin boss süresidir. 20–45 sn bir ayar hedefidir. Etkili merkez vuruşları bazı tohumları kısaltırken savunma veya alan düzenleri bazı karşılaşmalarda 45 sn'yi aşar. Üç yükseltmesiz son seviye denemesi de çekirdeğin düşmesiyle bitti. Bu seviyede kariyer ve son oyun profilleri aynı donanımı taşıdığı için dengeli düzenin üç denemesi tabloda bir kez sayıldı.

İlk kalkan bölüm 1 sonunda 100 krediye, Railgun 30 sonunda 310 krediye ve Armor Breaker 33 sonunda 350 krediye alındı. Tesla 51, Gravity Well 85, Plasma 87, Minefield 108, Beam 111, Critical Reactor 114 ve Nanobots 116 sonunda gerçek kasa ve yuva kontrolleriyle edinildi. Tek hedef düzenindeki Gatling 10. bölümden sonra 135 krediye, kritik destek 75. bölümden sonra 265 krediye alındı. Savunma düzenindeki Barrier 26. bölümden sonra 200 krediye alındı. Üçüncü silah yuvası bölüm 90, üçüncü destek yuvası 120 sonrasında açıldı. Standart rotada 10/30 mod açılışları ve yinelenen ödülün reddi denetlendi. Son oyun donanımı erken bölümlerde ayrıca karşılaştırma profili olarak denendi. Erken seviyelerin geçilebilirlik ölçümünde başlangıç profili kullanıldı. [300 bölüm, satın alma makbuzları ve yıldız tekrarları](qa/phase10/career.json)

### Elle oynama

Windows fare/ekran denemelerinde 300. bölüme gerçek bir kariyer kaydının kopyasıyla girildi. Bir denemede Hyper Rail kartı seçildi. Teslim EXE'sindeki son deneme çekirdeğin kaybıyla bitti. Sonuçta kazanılan 11 Credits ve 6 Crystals, uygulama kapatılıp açıldığında 607 ve 6507 bakiye olarak korundu. Ayrı bir denemede otomatik pilot ilk dalgaları oynadı, Architect'in girişinde kontrol elle devralındı. 41,48 sn'de başlayan boss karşılaşması 79,45 sn'de çekirdeğin kaybıyla bitti. Bunlar aracılı manuel masaüstü denemeleridir. İnsan oyuncu çalışması yapılmadı.

## Doğrulama

- `powershell -ExecutionPolicy Bypass -File tools/Test.ps1 -Suite full`. İstasyon 669, düşman AI 30, Faz 10 kontrolleri 168, premium 193, mağaza 50 ve reklam yerleşimi 23 kontrolden geçti. Kariyer 300/300 ve 900/900. Profil işlem yarışı tek ödeme ve tek satın alma üretti. Python tarafında 52 analiz ve 9 pazarlama regresyonu geçti.
- `tests/phase_ten_profile.gd` temiz profilin ilk savaşını ve yeniden açılmasını test etti. 0.9.1'in gerçek dosya yazıcısından üretilmiş, 12 seviyeli, iki yerel test işlemli bir fikstürle 13. savaş tamamlandı. Bakiyeler, önceki yıldızlar, envanter, haklar, dil ve ayarlar korundu. İkinci yüklemede veri değişmedi. Kullanıcının kişisel profili kullanılmadı.
- `tests/ladder_soak.gd` aynı pilotla her modda 3.600 etkin oyun saniyesi çalıştı. Boss Rush 0.9.1'de 499 komutan ve 3 ölüm, 0.10.0'da 130 komutan ve 40 ölüm üretti. Endless tek oturumda bir saati tamamladı. Ayrı `tests/combat_memory.gd` denemesi tek bir simülasyonu bir saat açık tutmak için test gövdesinin canını artırır. Bu dayanıklılık ölçümünde 300–3.600 sn arası Godot statik bellek farkı Endless'ta +77.708, Boss Rush'ta +48.356 bayt oldu. En yüksek tahsis sırasıyla 10/3 düşman, 32/31 mühimmat ve 8/8 alandı. [Ömür ve bellek örnekleri](qa/phase10/simulation.json)
- `tools/Benchmark.ps1`. Windows RTX 3050 6 GB Laptop GPU, 450 × 800 pencere, 1080 × 1920 mantıksal düzen, GL Compatibility, 60 ısınma + sabit nüfusta 360 ölçüm adımı. 30/60/100/150 düşman ile dokuz kalite ve oynatma durumu denetlendi. 60 ve üzeri nüfus yalnız stres koşusudur. [Masaüstü sayımları ve üç yönün kare süreleri](qa/phase10/desktop.json)

### Android ve yoğun sahne

Android 16 / API 36, x86_64, 16 KiB sayfa, 720 × 1280, 280 dpi. Android Emulator OpenGL ES Translator, Windows'taki NVIDIA GeForce RTX 3050 6 GB Laptop GPU'yu kullandı. Kalite karşılaştırması, gerçek Android girişleri verilen normal savaşta SurfaceFlinger sunum zamanlarına dayanır. Her kalite için dört adet yaklaşık bir saniyelik pencere örneklendi.

| Kalite | Sunulan örnek | Ortalama FPS | p95 kare süresi, ms |
| --- | ---: | ---: | ---: |
| Düşük | 246 | 59.99 | 18.10 |
| Standart | 216 | 52.42 | 65.10 |
| Yüksek | 246 | 59.76 | 18.35 |

İlk standart stres koşusunda aynı anda 30 aktif düşman ve 3 mühimmatla 25,64 FPS, p95 85,15 ms ölçüldü. 60/100/150 sabit düşmanda 23,29/24,99/21,71 FPS elde edildi. Oyun için 60 FPS hedefleniyor. Düşük profilde arka planın dekoratif geometrisi kaldırıldı, askıda alanlar ve eşzamanlı ses/görsel efektler sınırlandı. Üretimde gemi, düşman atışı ve dost mühimmat sınırları 30/48/64. Yüksek maliyetli saldırı hazırlığı aynı anda en fazla iki tane. Fiziksel Android cihazı `adb devices -l` listesinde bulunmadı. Bu sonuçlar emülatör ve Windows içindir. Fiziksel cihazda 60 FPS, dokunma gecikmesi, titreşim ve uzun oturumdaki ısınma saha doğrulaması bekliyor.

Aynı 30 gemili sahnede Windows'ta üç görsel yönün FPS / p95 sonuçları sırasıyla 59.84 FPS / 16.97 ms, 59.84 FPS / 17.02 ms, 59.84 FPS / 16.84 ms. VSync/60 FPS tavanı nedeniyle bu masaüstü örnekleri küçük GPU maliyetlerinin sıralamasını vermez.

Aynı emülatör oturumunda önce 0.9.1, ardından iki kez teslim APK'sı, son olarak yeniden 0.9.1 kuruldu. Her kurulumda standart kalitede sabit nüfusla 60 fizik adımı ısınma ve 360 adım ölçüm yapıldı. Son sütun ayrı bir örnektir. Düşük kalitede normal savaşın dört kısa penceresinde SurfaceFlinger ile sunulan kareler sayıldı.

| Sıra | APK | 30 düşman FPS | 30 düşman p95, ms | Tepe mühimmat (30) | 60 / 100 / 150 düşman FPS | Düşük kalite normal savaş FPS |
| ---: | --- | ---: | ---: | ---: | --- | ---: |
| 1 | 0.9.1 | 15,13 | 166,01 | 4 | 21,38 / 25,96 / 15,10 | 59,75 |
| 2 | 0.10.0 | 41,48 | 30,44 | 3 | 37,52 / 30,10 / 26,90 | 58,58 |
| 3 | 0.10.0 | 40,42 | 33,02 | 3 | 32,40 / 22,23 / 19,41 | 60,00 |
| 4 | 0.9.1 | 52,37 | 23,84 | 4 | 49,07 / 52,00 / 51,43 | 59,97 |

30 düşmanlı ölçüm pencereleri 5,99–6,61 sn sürdü. Teslim sürümü aynı nüfusta iki tekrarda yaklaşık 40–41 FPS verdi. Eski sürümde aynı ölçüm 15–52 FPS arasında değişti. Ana makinedeki değişkenlik, sürümler arası kazanç veya kaybın büyüklüğünü belirlemeyi engelliyor. İki sürüm de sabit 30 düşmanla bu ortamda 60 FPS hedefinin altında kaldı. [Dört kurulumun ham kare ve varlık ölçümleri](qa/phase10/android.json)

### Çevrimdışı ve mağaza kontrolleri

Araştırma APK'sı uçak modunda ve Wi-Fi kapalıyken açıldı. 29 bölüm geçilmiş ücretsiz profil, 190 kredisinin 150'siyle Pulse ayarı alıp mevcut Multi-Shot desteğini kuşandı. 30. bölümde doğrudan Android girdileriyle seçim açıldı. Tri-Pulse seçilince üç ayrı mermi ekranda görüldü. `CANCEL` sonrası nişangâh kayboldu, Home ile arka plana gidip dönüşte duraklatma ekranı geldi. Yeniden başlatmada ekipman korundu. DOWN/MOVE/UP için iki ekran bölgesindeki nişangâh piksel sayıları `[0,0] → [27,0] → [0,28] → [0,0]`. [Uçak modunda seçim ve salvo](qa/phase10/offline-evolution.webp) · [İptal ve odak dönüşü](qa/phase10/android-input.webp)

Üç APK ile iki AAB'nin cihaz splitleri kuruldu. Her biri menü, mağaza ve premium görünümden geçti. Google Play oturumu olmayan 4 KiB ve 16 KiB ortamlarda fiyat ve sahiplik sorgusu hata durumları test edildi. Gerçek satın alma sayısı sıfırdı. Paket imzası, hizalama, ELF 16 KiB ve iki ABI için bundletool doğrulaması yapıldı. [Ham cihaz ölçümleri ve paket kimlikleri](qa/phase10/android.json)

## Çalıştırılabilir teslim

Dosyalar proje köküne göre `build/phase-10/` altındadır. Windows EXE kendi PCK'sını içerir. Araştırma APK'sı çevrimdışı oyun için doğrudan kurulabilir. Release AAB'ler yerel doğrulama anahtarıyla imzalandı. Play Console yayını ve mağaza finansal işlemi yapılmadı. iOS cihaz paketi bu Android/Windows teslim kapsamında üretilmedi.

| Dosya | Tür ve kullanım | Bayt | SHA-256 başlangıcı |
| --- | --- | ---: | --- |
| `windows/VOLLEYWAKE.exe` | Windows x64 release · gömülü PCK | 112,377,736 | `06458cd70fdd196f` |
| `android/VOLLEYWAKE-research-debug.apk` | Araştırma debug · reklam ve Billing SDK'sı içermez | 60,128,650 | `86e3af6dad0482a4` |
| `android/VOLLEYWAKE-monetization-test.apk` | Debug · demo reklam ve Billing hata akışları | 74,372,455 | `24cab5401985ad5b` |
| `android/VOLLEYWAKE-verification-release.apk` | Ayrı doğrulama kimliği, release | 62,443,925 | `e846fc779432e338` |
| `android/VOLLEYWAKE-verification-release.aab` | Yerel imzalı doğrulama, beş split kuruldu | 62,297,528 | `34dffdcadc52bdc3` |
| `android/VOLLEYWAKE-production-local.aab` | Yerel imzalı release, canlı reklam ve satış kapalı | 56,249,815 | `494dd02f014f8ea5` |

[Altı dosyanın tam SHA-256 değerleri](qa/phase10/packages.json)

## Yeniden çalıştırma

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\Run.ps1 -Seed 49400
powershell -ExecutionPolicy Bypass -File .\tools\Test.ps1 -Suite full
powershell -ExecutionPolicy Bypass -File .\tools\Benchmark.ps1
powershell -ExecutionPolicy Bypass -File .\tools\Export.ps1
$engine = 'C:\Dev\Godot\Godot_v4.7.2-stable_win64_console.exe'
& $engine --headless --script res://tests/encounter_probe.gd
& $engine --resolution 450x800 --rendering-method gl_compatibility --script res://tests/combat_gallery.gd
py -3.10 -B tools/admob/verify_bundles.py
py -3.10 -B tools/billing/build_probe.py
py -3.10 -B tests/android_phase_eight.py --profiles --bundle-splits --probe build/phase-10/qa/billing-probe.apk --run-label release
py -3.10 -B tests/android_phase_eight.py --compare-crowds build/phase-9/0.9.1/android/VOLLEYWAKE-research-debug.apk --run-label release-pair
py -3.10 -B tests/android_phase_eight.py --play-store --probe build/phase-10/qa/billing-probe.apk --run-label final
$env:VOLLEY_FIXTURE_OUT = (Resolve-Path build/phase-10/qa).Path
$env:VOLLEY_QA_LEVEL = '30'
& $engine --headless --script res://tests/phase_ten_profile.gd -- --earned-writer --tri-pulse
py -3.10 -B tests/android_phase_eight.py --offline-profile build/phase-10/qa/equipped-30.json --run-label offline-evolution
python -B tools/combat_evidence.py
py -3 -B tools/audit_git.py phase-10-combat-polish
```

0.9.1 yeniden üretimi için `90e6b14` ayrı worktree olarak açılır. `tests/encounter_probe.gd` ve `tests/combat_gallery.gd` bu worktree'nin `tests/` dizinine kopyalanır. `VOLLEY_QA_OUT` boş bir çıktı dizinine ayarlanır. Önce Godot `--headless --editor --import`, sonra bu iki sürücü çalıştırılır. Böylece tabanın kendi pilotu, silahları ve düşmanları kullanılır. Dokuz seviyedeki 27 referans koşusu temizlik kontrolünde sonuç, tohum, süre, can, boss ve varlık tepe değerlerine kadar tekrarlandı.
