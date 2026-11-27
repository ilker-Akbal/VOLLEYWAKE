# VOLLEYWAKE 0.10.1 · Savaş görselleri ve mobil performans

0.10.1, Android sürüm kodu 12. Kaynak tabanı `179f116fc87f6ec81cef54937e6ed7e23055b74a`, oyun ve paket kaynağı `aa8633b57fee3dab117c813062c28af2b4a81bb2`, dal `phase-10-combat-polish`. Windows ve Android çıktıları `build/phase-10/0.10.1/` altında. 0.10.0'ın altı paketinin tam SHA-256 değerleri yeniden kontrol edildi. [PR #4](https://github.com/ilker-Akbal/VOLLEYWAKE/pull/4)

## Telefonda görülen fark

Eski kayıtlar 360 piksel genişlikte, telefonun portre gösterim ölçeğinde incelendi. Gatling ile Railgun'ın parlaması kısa ve inceydi. Füzenin kanatları ateş hattına karışıyordu. Beam Laser örneğinin ortasında duraklatma kartı vardı. 0.10.0 kaynağını tekrar çalıştırarak eski galerinin Beam karesini de düzelttik. Yeni kayıt aracı savaş durumu, kapalı menü, gerçek atış ve ışın teması koşullarını denetliyor. [Düzeltilen 0.10.0 galerisi](qa/phase10/weapons-2.webp)

| Seviye | Aynı tohum ve fizik adımında önce / sonra |
| --- | --- |
| 1 · Neon Frontier | ![Seviye 1](qa/phase10-polish/level-001.webp) |
| 120 · Orta kariyer | ![Seviye 120](qa/phase10-polish/level-120.webp) |
| 270 · Astral Fortress | ![Seviye 270](qa/phase10-polish/level-270.webp) |

İki sürümde sırasıyla 190, 501 ve 519. adımlarda çekilen kareler aynı canı, atışları, düşman sayısını ve rastgele üretecin durumunu verdi. Son karede sahada 10 düşman vardı.

| Silah | Görsel ve işitsel değişiklik | Evrimde görünen ayrım |
| --- | --- | --- |
| Pulse Cannon | Turkuaz dış hatlı, kalın beyaz uçlu darbe | Tri-Pulse merkezinde çatallı kuyruk ve iki açılı atış |
| Gatling Cannon | Pirinç renkli kovan gövdesi, kısa çift uçlu namlu parlaması, atış sesinde mekanik vurgu | Vulcan Storm'da çift izli mühimmat ve dar salvo |
| Railgun | Uzun delici iğne, daha uzun namlu hareketi, tok alt frekans ve hedefte kısa halka | Hyper Rail'de çift ray ve arkadaki gerçek hedefe düz, soğuk renkli geçiş |
| Homing Missiles | Açık burun, koyu gövde, yan kanatlar ve dönüşü izleyen kesintisiz itici izi | Hellstorm'da çift kanatçıklı açılı salvo |
| Tesla Arc | Gerçek iki uç arasında köşeli, aydınlık çekirdekli elektrik hattı | Thunder Vortex'te camgöbeği çatallar ve çekim alanındaki ek bağlantılar |
| Plasma Launcher | Katmanlı küre, patlama içinde önce aydınlık merkez sonra ayrılan yaylar | Cluster Nova'da kanatlı plazma ve ayrı noktalardaki gecikmeli patlamalar |
| Frost Cannon | Belirgin kristal uç ve soğuk iz | Absolute Zero'da çift kristal mahmuz ve hedef çevresinde soğuk alan |
| Scatter Cannon | Kısa ve geniş parçalar, gerçek yayılım açısında koni | Shrapnel Storm'da kanatlı saçma ve kısa menzilli sekmeler |
| Beam Laser | Kesintisiz beyaz merkez ve ilk gövdedeki gerçek temas ucunda yıldız biçimli isabet | Solar Lance'da altın renkli yan hatlar odakta birleşiyor |
| Combat Drone | İstasyonun dışındaki gerçek fırlatma noktasından yeşil mühimmat | Armada'da daha geniş kanatlı filo ve aktif önleme turu |

Değişen altı görsel ve üç ses dosyası ayrı bir dizinde yeniden üretildi. Üç SVG için Git’in LF satır sonlarıyla, ikili dosyalar için doğrudan aynı SHA-256 elde edildi. On evrim için ayrı namlu veya drone donanımı çizildi. Örneğin Vulcan Storm yivli tambur ve üç kısa namlu, Hyper Rail arası açık çift ray, Cluster Nova dairesel plazma odası, Absolute Zero geniş bir kristal taç kullanır. Bu parçalar istasyon atlasından tek dikdörtgenle çizilir.

Sadece sunum koordinatlarındaki mühimmat genişliği, yüksekliği ve namlu geri tepmesi değişir. Plazmanın dış halkası hasar yarıçapında kalır. Gemi isabeti kısa bir gövde hareketi ve yüzey parlamasıyla okunur. İmha anında atlasın iki yarısı ayrılır. Komutanda 0,56 saniyelik kırılmaya 0,64 saniyelik özgün ses eşlik eder. Sonuç ekranı görünür olmaya başlamadan önce 0,23 saniye savaş alanı görülebilir. Ödül ve sonuç aynı simülasyon adımında kaydedilir. Doğal komutan yenilgisinin ses kaynağı kaydedilen 25 karede çalıyordu. Azaltılmış harekette sonuç doğrudan gösterilir. [Komutan imhasının dört karesi](qa/phase10-polish/commander.webp)

## Gerçek oynanış kayıtları

Godot Movie Maker gerçek kampanya sahnesinin görüntüsünü ve oyun mikserinin sesini kaydetti. Test donanımı geçici oturumda kuşanıldı. Evrimler gerçek seçim akışından alındı. Pilot basma, sürükleme ve bırakma girdileri verdi. Hyper Rail örneğinde ikinci hedefi birincinin arkasına hizaladı. Armada'nın yükünü Pulse doldurdu. Normal dalga üretimi ve düşman canları kullanıldı. Bunlar otomasyon kayıtlarıdır.

Yirmi ayrı klibin her biri 5 saniye, 150 kare, 30 FPS ve seslidir. 720 × 1280 oyun görüntüsünün üstündeki 72 piksellik şeritte silahın adı yer alır. İki derleme aynı klipleri art arda oynatır. İki derlemenin ses izi, klip sınırlarında AAC zamanlamasını korumak için tek seferde kodlandı. Yirmi iki MP4 dosyası çözüldü, kare sayıları, ses süreleri ve ses sinyali doğrulandı. Her klipte gerçek atış sayısı, evrim tetiklenmesi, tohum ve fizik adımı kayıtlıdır. [Silahlar ve evrimler 1–5](qa/phase10-polish/arsenal-1.webp) · [Silahlar ve evrimler 6–10](qa/phase10-polish/arsenal-2.webp) · [Klip tanıkları](qa/phase10-polish/replays.json)

## Darboğaz teşhisi

Core i7-13700H ve RTX 3050 6 GB Laptop GPU üzerinde GL Compatibility ile aynı 30 gemili karşılaşma aynı fizik adımında donduruldu. Masaüstünün izin verdiği gerçek çizim alanı 720 × 1055 pikseldi. VSync ve FPS sınırı tanı süresince kapalıydı. Her satırda 22 ısınma karesinden sonra 120 görüntünün medyanı alındı. GPU zamanı, Godot'un viewport zaman sorgusudur. Çizim çağrıları tüm görünür çerçeve içindir.

| Sabit sahne | Çizim çağrısı 0.10.0 → 0.10.1 | Arena komut hazırlama, ms | Çizicinin CPU süresi, ms | GPU süresi, ms |
| --- | ---: | ---: | ---: | ---: |
| Tüm katmanlar | 266 → 107 | 1,165 → 0,450 | 0,721 → 0,333 | 0,143 → 0,111 |
| Gökyüzü kapalı | 265 → 106 | 1,112 → 0,455 | 0,683 → 0,318 | 0,107 → 0,074 |
| Tahta ve dünya ortamı kapalı | 257 → 106 | 1,089 → 0,440 | 0,679 → 0,313 | 0,113 → 0,078 |
| Gemi gövdeleri kapalı | 248 → 107 | 1,077 → 0,422 | 0,666 → 0,327 | 0,141 → 0,088 |
| Parçacıklar kapalı | 154 → 106 | 0,423 → 0,374 | 0,414 → 0,327 | 0,139 → 0,090 |

En büyük fark 0.10.0'ın her parçacık için ayrı çizdiği halka ve çizgilerdeydi. Tam sahnede çizim çağrıları %59,8 ve temel şekil sayısı %84,1 azaldı (20.711 → 3.295). Ana iş parçacığının arena komutlarını hazırlama maliyeti %61,4 düştü. Teşhiste ana iş parçacığındaki komut hazırlığı GPU süresinden daha pahalıydı. Bu ölçüm Windows içindir.

- Yeniden kullanılan parçacık havuzu artık sekiz pozlu atlası tek indeksli üçgen dizisiyle çiziyor. Filo da aynı atlas içinde gruplanıyor. Hasar işaretleri, zayıf noktalar ve saldırı uyarıları üstte kalıyor.
- Tam ekran gökyüzündeki iki üstel fonksiyon ve piksel başına gürültü önceden hesaplandı. On dünya, pano ve statik yön çizgileriyle bir kez birleştirildi. Savaş sırasında saydam ortam katmanlarını üst üste çizmek gerekmiyor.
- Kıvılcım miktarı 14 ve 24 aktif gemide kademeli azalıyor. Tehlike uyarıları, aktif mermiler ve alan sınırları her kalite profilinde çiziliyor. Ses kanalları sınırlı, komutan imhası düşük öncelikli sesi devralabiliyor.
- Güncel masaüstü stresinde 30 / 60 / 100 / 150 geminin her biri 59,84 FPS verdi. p95 kare süresi 16,85 / 16,87 / 16,89 / 16,87 ms. Karşılaşmalar tam 360 ölçüm adımı sürdü. 60 ve üstü gemi sayıları yalnızca stres testi içindir. [Katman ve stres ölçümleri](qa/phase10-polish/desktop.json)

## Android

Android 16 / API 36, x86_64, 16 KiB sayfa, 720 × 1280 ve 280 dpi kullanıldı. Emülatör, RTX 3050 6 GB Laptop GPU üzerinde Android Emulator OpenGL ES Translator ile çalıştı. Aynı emülatörde 0.10.0, 0.10.1, 0.10.1 ve 0.10.0 sırayla kuruldu. Standart ve Düşük normal savaşta gerçek dokunma ve ateş sırasında SurfaceFlinger sunum zamanları alındı. Her koşuda yaklaşık birer saniyelik dört etkin savaş penceresi ölçüldü. Tablodaki FPS toplam aralık ve sürelerden hesaplandı. Normal savaş p95 değeri geçerli pencerelerin en yüksek p95’idir. Stres satırları uygulamanın gerçek kare süreleridir.

| Sırasıyla kurulan sürüm | Standart örnek | Standart FPS | Standart p95, ms | Düşük FPS | 30 düşman FPS | 30 düşman p95, ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 0.10.0 | 207 | 50,62 | 49,42 | 59,99 | 14,69 | 150,68 |
| 0.10.1 | 246 | 59,67 | 18,04 | 60,02 | 54,57 | 21,91 |
| 0.10.1 | 246 | 60,02 | 18,49 | 60,03 | 46,92 | 27,75 |
| 0.10.0 | 247 | 59,79 | 18,14 | 59,99 | 45,25 | 27,06 |

İki koşunun aritmetik ortalamasında Standart normal savaş 55,20 → 59,84 FPS, p95 33,78 → 18,27 ms verdi. 30 sabit gemide 29,97 → 50,75 FPS ve 88,87 → 24,83 ms ölçüldü. Faz 10'un daha önce yayımladığı 52,42 FPS / 65,10 ms normal savaş ve yaklaşık 40–41 FPS stres sayıları ayrı bir oturuma aittir. Bu güncellemedeki karşılaştırma her iki sürümü aynı makinede yeniden ölçer.

| Aktif gemi | 0.10.0 FPS, iki koşu | 0.10.1 FPS, iki koşu | 0.10.0 p95, ms | 0.10.1 p95, ms |
| ---: | ---: | ---: | ---: | ---: |
| 30 | 14,69 / 45,25 | 54,57 / 46,92 | 150,68 / 27,06 | 21,91 / 27,75 |
| 60 | 8,18 / 32,86 | 39,98 / 45,95 | 279,26 / 45,76 | 39,72 / 25,05 |
| 100 | 5,51 / 29,74 | 38,88 / 35,71 | 372,17 / 43,29 | 31,02 / 32,05 |
| 150 | 11,84 / 26,67 | 26,75 / 30,81 | 156,90 / 47,69 | 57,67 / 36,04 |

Her yoğunlukta 60 ısınma ve sabit nüfusta 360 ölçüm fizik adımı kullanıldı. 30 düşmanlı sahnede iki sürümde de 44 ana salvo, 38 gemi doğumu ve aynı anda en fazla 3 mühimmat kaydedildi. Dört yoğunlukta da mantıksal sayımlar eşleşti. Normal savaşın ayrı, teslim APK'sındaki Düşük / Standart / Yüksek tek geçişi sırasıyla 60,02 FPS, 17,96 ms / 60,00 FPS, 18,15 ms / 60,00 FPS, 17,45 ms (ortalama FPS ve p95) verdi.

Emülatör ilk açıldığında 0.10.0’ın 30 gemili koşusu 14,69 FPS çıktı. Son 0.10.0 koşusu 45,25 FPS verdi. Isınmış eski sürümdeki 27,06 ms p95 ile 0.10.1’in 21,91 ve 27,75 ms değerleri örtüşüyor. İkinci 0.10.1 koşusunda p95 son 0.10.0 ölçümünden 0,69 ms daha uzundu. Bu değişkenlik nedeniyle iki koşunun ortalaması tüm iyileşmeyi tek başına çizim değişikliklerine bağlamaya yetmez.

30 gemide oyun içi fizik adımının p95 CPU maliyeti 0.10.0’da 3,35 / 0,55 ms, 0.10.1’de 0,51 / 1,08 ms idi. Ayrı teslim APK'sı koşusu 30 gemide 54,32 FPS ve 21,23 ms p95 verdi. Emülatörün kare süreleri ölçülen fizik adımından daha uzundu. Araştırma APK'sının kaydında bir gölgelendirici önbellek girdisi yeniden derlendi. Diğer dört kurulumda sayı sıfırdı. Doğrudan GPU zaman sorgusu ile saydam katman deneyi Windows tablosundadır.

Standart normal savaş iki eşlenmiş koşuda 60 FPS civarındaydı. Sürekli 16,67 ms kare zamanı ve 30 etkin düşmanda sabit 60 FPS hedefi karşılanmadı. ADB’de fiziksel Android cihazı yoktu. Düşük ve orta sınıf telefonlarda dokunmadan görüntüye gecikme, titreşim ve ısınma sonrası kare süreleri hâlâ ölçüm gerektiriyor.

Üç APK ile iki AAB'nin cihaz için üretilmiş split setleri açıldı. Araştırma sürümünde gerçek Android DOWN / MOVE / UP ile nişangâh hareketi denetlendi. Uçak modunda oyun içinden Tri-Pulse seçildi, üç mermi gözlendi, odak kaybı ve iptalde ateş kesildi. Yeniden açılışta ekipman korundu. Oturum açılmamış mağazada fiyat ve sahiplik sorgularının hata yolları denendi. Gerçek satın alma sayısı sıfırdı. [Çevrimdışı evrim seçimi, üçlü salvo ve odak dönüşü](qa/phase10-polish/android-offline.webp) · [Kurulum kimlikleri, gerçek dokunma ve kare süreleri](qa/phase10-polish/android.json)

## Denge, kontroller ve ticari altyapı

Kariyerin 10 dünyası, 300 seviyesi ve 160 kalıcı yükseltme kademesi aynı veri dosyasını kullanır. Katalog regresyonu 10 silah, 20 destek ve 10 evrim doğruladı. Düşman canı, saldırı aralığı, hasar ve çarpışma alanları 0.10.0 değerlerindedir.

- Tam regresyonda istasyon 669, düşman AI 30, Faz 10 savaş kontrolleri 168, kariyer 1.093, premium 193, mağaza 50, reklam yerleşimi 23 kontrol geçti. Python tarafında 52 analiz ve dokuz medya regresyonu geçti.
- Kariyer pilotu oyun içinde kazanılan kredilerle 300/300 bölümü geçti ve tekrarlarla 900/900 yıldız topladı. Aynı 141 denemenin tüm ham alanları 0.10.0 ile eşleşti. Son bölümde dört ücretsiz düzen üçer tohumda 12/12 kazandı. Başlangıç silahı 0/3 kazandı.
- Düşük, Standart ve Yüksek ayarlarda 30 / 60 / 120 FPS'lik dokuz oynatma, 420 sabit fizik adımı sonunda 0.10.0 ile aynı sonuç özetini verdi. On evrimde bırakmadan sonra yeni ana salvo sayısı sıfırdı. Campaign, Endless ve Boss Rush birer saat simüle edildi. Ayrı iki birer saatlik oturumda havuz ve bellek tutulumu ölçüldü. [Tekrarlar ve oturum kayıtları](qa/phase10-polish/replays.json)
- 0.10.0'ın gerçek yazıcısıyla oluşturulan 12 seviyeli, hak ve kristal bakiyesi bulunan profil 0.10.1'de açılıp bir savaş sonrasında yeniden kaydedildi. Tekrarlı yükleme, ödül ve hak kontrolleri geçti. Sekiz mağaza ürünü, yerel kayıt ve reklam aralıkları korundu. Canlı reklam ve ödeme kapalı.

## Paketler

Yerel teslim dizini `build/phase-10/0.10.1/` içindeki `DELIVERY.md` tüm paketlere, iki derlemeye ve 20 ayrı videoya bağlantı verir. Windows EXE kendi OpenGL penceresinde 120 kare açılış kontrolünü geçti. Android paketlerinde imza, hizalama ve arm64-v8a / x86_64 için 16 KiB uyumluluğu denetlendi.

| Dosya | Kullanım | Bayt | SHA-256 başlangıcı |
| --- | --- | ---: | --- |
| `windows/VOLLEYWAKE.exe` | Windows x64, gömülü PCK | 113.352.344 | `185faf2aeb2e821f` |
| `android/VOLLEYWAKE-research-debug.apk` | Araştırma, çevrimdışı, reklam ve Billing SDK’sı içermez | 61.104.522 | `0c07f3050370d2fc` |
| `android/VOLLEYWAKE-monetization-test.apk` | Monetizasyon testi, demo reklam / test mağazası | 75.345.547 | `9ccb6b8ca7f33462` |
| `android/VOLLEYWAKE-production-local.aab` | Yerel release, canlı satış ve reklam kapalı | 57.224.052 | `3b3b5a74b8ffad88` |
| `android/VOLLEYWAKE-verification-release.apk` | Release şablonuyla doğrulama | 63.416.641 | `7834cbf4af84773a` |
| `android/VOLLEYWAKE-verification-release.aab` | Release doğrulama bundle’ı | 63.271.732 | `d5da525d471c78ac` |

AAB'ler yerel doğrulama anahtarıyla imzalandı. [Paketlerin ve 22 MP4 dosyasının tam SHA-256 değerleri](qa/phase10-polish/delivery.json)

## Yeniden üretme

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\Test.ps1 -Suite full
powershell -ExecutionPolicy Bypass -File .\tools\Benchmark.ps1
& C:\Dev\Godot\Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/encounter_probe.gd
powershell -ExecutionPolicy Bypass -File .\tools\Export.ps1
python -B tools/bake_polish.py
py -3 -B tools/bake_combat.py
py -3 -B tools/bake_enemies.py
python -B tools/combat_films.py
py -3.10 -B tools/admob/verify_bundles.py
py -3.10 -B tools/billing/build_probe.py
py -3.10 -B tests/android_phase_eight.py --compare-crowds build/phase-10/android/VOLLEYWAKE-research-debug.apk --seeded-normal --run-label delivery-pair
py -3.10 -B tests/android_phase_eight.py --profiles --bundle-splits --probe build/phase-10/0.10.1/qa/billing-probe.apk --run-label delivery-release
py -3.10 -B tests/android_phase_eight.py --offline-profile build/phase-10/qa/equipped-30.json --run-label delivery-offline
python -B tools/polish_evidence.py
```

`tools/seeded_research.py`, `179f116` worktree yolunu tek argüman olarak alır. Eşlenmiş Android ölçümünden önce çalıştırılır. Olağan savaş karşılaştırması için iki araştırma kopyasında yalnızca başlangıç tohumu 49370'e sabitlenir. Yoğunluk karşılaştırması asıl iki teslim APK'sını ve oyunun yerleşik 32101 tohumunu kullanır. Godot'ta `VOLLEY_LAYER_OUT` bir JSON dosyasıyken `tests/polish_layers.gd` katman ölçümü alır. `VOLLEY_REEL_OUT` bir dizinken `tests/combat_reel.gd -- --stills` kampanya görüntülerini, `--boss` komutan dizisini üretir. Aynı iki sürücüyü 0.10.0 worktree'sinin `tests` dizinine kopyalayarak önceki ölçüler tekrar alınabilir.
