# GeriGonder · Faz 2 teslim raporu

**Sürüm 0.2.0 · 25 Kasım 2026.** Oyuncu tek parmakla enerji yakalar ve parmağını kaldırarak nişan aldığı yöne gönderir. Sekiz birimlik başlangıç haznesi, ilk açılıştaki etkileşimli öğretici ve tek dokunuşla tekrar oynama korunur. Beş dalgada altı normal düşman, dört mühimmat, iki çok aşamalı boss ve sekiz iki kademeli güç bulunur.

## Kabul edilen sürüm ve başlangıç ölçümü

Faz 1 kodu ilk incelemede çalışma ağacındaydı. Bu ağacın kaynakları ayrı Git indeksiyle `phase-1-baseline` yerel dalına kaydedildi. Commit `f3b79aa`, üst commit `08551c2`. Çalışma dalı `main` üzerinde geliştirmeye devam edildi. Başlangıç durumunun dosya listesi, kaynak arşivi ve çalıştırılan kopya `build/phase-2/baseline/` altında. Ayrı bir dizinde açmak için proje kökünde `git worktree add ..\geri-gonder-faz1 phase-1-baseline` çalıştırılabilir. [Faz 1 raporu](PHASE_01_REPORT.md) · [Başlangıç durumu](../build/phase-2/baseline/working-tree.txt)

Önce bu kopyada gerçek Godot ana sahnesi, görsel inceleme, 104 kontrol ve 100 turluk dayanıklılık paketi çalıştırıldı. Menüde bir dokunuşla öğreticiye geçildi. Kontrollü girdide ilk yakalama 1,85 saniyede, hedefe sürükleyip bırakılarak ilk isabet ve öğretici bitişi 2,53 saniyede gerçekleşti. Seed 4981’de pilot ilk 15 saniyede 7 mermi yakaladı ve 6 düşman imha etti. Mutlak kalkan açısı, ortadaki ölü bölge, açık arka yay ve telegraph çizgisi okunabiliyordu. Yayın merkezinde son anda yapılan bir karşılamayla önceden o yönde bekleyerek yapılan yakalama aynı sesi ve skoru veriyordu. [Başlangıç gözlemi](../build/phase-2/baseline/project/build/qa/observation.log) · [104 kontrol](../build/phase-2/baseline/project/build/qa/test-all.log)

Faz 1’de ilk dört gücün etkisi duvar, ilk isabet, hazne doluluğu veya birleşme eşiğiyle ayrılıyordu. Muhafız pilot karşısında yaklaşık 114. saniyede düştü. Yenilgi ekranındaki tek dokunuş yeni turu başlattı. Telefon ve geniş portre düzenlerinde arena ile kontroller ayrı kalıyordu. Ses ve efekt incelemesinde yakalama, atış ve imha olaylarının ayrı sesleri vardı. Boss geçişleri ve zamanlama ustalığı için özel ses veya müzik katmanı bulunmuyordu. [Öğretici](../build/phase-2/baseline/project/build/qa/03-tutorial.png) · [Başlangıç güç ekranı](../build/phase-2/baseline/project/build/qa/04-power.png) · [Başlangıç sonuç ekranı](../build/phase-2/baseline/project/build/qa/10-result.png)

## Oyuncunun verdiği kararlar

| Mekanik | Gerçek oyun kuralı |
| --- | --- |
| Kusursuz yakalama | Normal yayın yarı açısı 0,83 radyan. Merkezden en çok 0,17 radyan sapma ve son geçerli basış veya en az 0,22 radyanlık yön değişiminden sonra en çok 0,22 saniye gerekiyor. Bir hareket bir kusursuz yakalama üretir. +22 sabit puan. Hazne maliyeti ve normal yakalama ödülü aynı kalır. |
| Kusursuz karşılık | Son gerçek yakalamadan itibaren 0,46 simülasyon saniyesi içinde bırakılan salvonun ana atışlarından biri düşmana isabet ederse +38 puan. Önceki yakalama normal olabilir. Gecikmeli yankı ve parçalar bonusu tetikleyemez. Aynı bırakıştan bir kez alınır. |
| Zincirleme imha | Aynı bırakışın ana atışı, parçaları, yankısı, alanı veya sıçraması iki ayrı düşmanı imha ederse +85 puan. Üçüncü imha bu bonusu tekrar vermez. Normal yakalama ve imha kombosu kendi kurallarıyla ilerler. Birden çok hedefe hasar vermek ayrıca çift halkayla gösterilir. |
| Vuruş hissi | Kritik isabette en çok 30 ms simülasyon duruşu, ardından kısa yavaşlama uygulanır. Yeniden tetikleme aralığı 200 ms. Parmağın nişanı cevap vermeye devam eder. Yoğun efektleri kapatmak bu duruşu kaldırır. |
| Near Miss kararı | Muhafız, Mimar’ın yan portları ve tüm normal düşmanlar enerjiyi çekirdeğin merkezine yöneltir. Kalkanı geçen aynı mermi çekirdeğe ulaşır. Bu geometride güvenli bir yakın geçiş oluşmadığı için Near Miss ödülü eklenmedi. |

### Mühimmat, düşmanlar ve dalgalar

| Enerji | Yer / doğrudan hasar | Kullanım |
| --- | --- | --- |
| Standard | 1 / 2 | Çabuk boşaltma ve hassas tek atış. |
| Heavy | 2 / 5 | Tek hedefe yüksek hasar, yavaş gelen belirgin baklava silueti. |
| Prism | 2 / 2 | Merkez atışına ±0,24 radyanda birer 1 hasarlı yan parça ekler. Aynı prizmadan çıkan üç yol aynı hedefe hasar yığamaz. Çift çentik ve mor iz açıyı gösterir. |
| Pulse | 2 / 3 | İlk isabette 128 birim yarıçaplı halka, komşulara yarım hasar ve bölgedeki düşman mermilerini silme. Hedefi, içinden çıkan yeni mermiyi de temizleyecek anda vurmak mümkündür. |

Shooter, Burst ve Heavy korunur. Sniper 1,22 saniyelik nişan uyarısından sonra standart mermiyi 1,72 kat hızla gönderir. Prism taşıyıcısının iki portu farklı yönleri önceden gösterir. Pulse taşıyıcısı halkayı bıraktıktan sonra yer değiştirir. Kaynaklar sırasıyla ikinci, üçüncü ve dördüncü dalgadan itibaren destelere girer. İlk 15 saniye tek hedefle oynanır. [Düşman tanımları](../resources/enemies/) · [Denge kaynağı](../scripts/core/game_balance.gd)

Dalgalar 0, 15, 40, 70 ve 100. saniyelerde başlar. Normal dalgaların eşzamanlı tehdit bütçeleri 1/4/6/8, düşman sınırları 1/2/3/4. Karıştırılan desteler ve doğuş aralığındaki ±%12 değişim aynı seed’de yeniden üretilir. Saldırı zamanlayıcısı son merminin kalkana varışını, mermi hızını ve seri içi aralığı hesaba katar. Boss turuna geçerken önceki dalganın gelen mermileri temizlenir.

İlk kişisel tur Muhafız’la biter. Sonraki turlarda tek seed Muhafız’ı, çift seed Mimar’ı seçer. Muhafız standart ve ağır salvoları dönüşümlü kullanır. Mimar, gövdesinden ayrı iki portla karşılıklı yollar kurar. Canı azaldığında yeni yörüngeye geçer ve üçüncü portu açar. Prizma, halka ve ağır enerji örüntüleriyle yakalama yönü ve karşı atış yönü ayrılır. Her iki boss için son 20 saniye ve oyuncunun normal hasar kuralları geçerlidir.

### Dört seçim, sekiz güç

Bir turda en fazla dört kademe seçilir. Her teklif üç farklı, yükseltilebilir güç içerir. Kalkan, yeni mühimmat, güç kartları, olay bildirimleri, sonuç ekranı ve yerel test denetimleri İngilizce ve Türkçedir.

| Sinerji | Uygulanan sınır |
| --- | --- |
| Sekme + Bölünme | İki parça ana atışın kalan sekmelerini devralır. Parçalar yeniden bölünemez. |
| Füzyon + Zincir | Delici mızrak en yakın uygun komşuya yarım hasar sıçratabilir. Bırakış başına bir sıçrama. II. kademede erişim 222’den 325’e çıkar. |
| Aşırı Yük + Nova | Doluluk ödülü ilk isabette çalışır. Kusursuz yakalama Nova’yı çekirdekte tetikler. Nova 235/305 birim çevredeki tehditleri siler ve 2,4 saniyede dolar. Silinen mermiler hazneye girmez. |
| Yankı + Sekme | Her bırakışta ilk ana atışın yönünde bir gecikmeli atış. I/II. kademede gecikme 0,27/0,21 s ve hasar payı %40/%65. Hasar aşağı yuvarlanır ve en az 1’dir. Sekme hakkı vardır. Yeni yankı veya parçalanma üretmez. |
| Kapasitör + Füzyon | Kapasite 10/12 birime çıkar. Tam haznede en eski fiziksel mermi saklanır. Füzyon eşiği ve hasarı kalan yük üzerinden hesaplanır. Saklanan mermi sonraki boşaltmada tüketilebilir. |
| Özel mühimmat | Füzyonda en çok bir prizma fanı ve bir doğal Pulse alanı taşınır. Pulse ve Aşırı Yük aynı isabette oluşursa geniş yarıçap bir kez uygulanır. Gecikmedeki yankı dahil hepsi 64 geri mermi sınırını paylaşır. |

## Ekran, ses ve tekrar deneme

Çekirdeğin altı yay bölümü sağlığı, dış halkası depolanan enerjiyi gösterir. Yakalanan enerji kalkan yuvasına yerleşir. Kalkan dönüş izi, şarjlı çıkış çizgileri, açık renkli dost mermi kuyrukları, sıçrama bağlantısı ve kısa imha halkaları eylemin yönünü görünür kılar. Tehlike uyarısı yörünge ve port çizgisinde kalır. Sarsıntı, titreşim ve yoğun efektler ayrı ayarlardır. Sonuç ekranında skor, rekor, dalga, süre, yakalamalar, imhalar, iki kusursuz hareket sayacı, seçilen güçler ve bağlama göre bir sonraki deneme ipucu vardır. [Sonuç ekranı](../build/phase-2/qa/10-result.png) · [Geniş portre](../build/phase-2/qa/07-tablet.png)

Özgün sentezlenmiş sesler kusursuz yakalama ve karşılık, yükselen zincir dizisi, mühimmat karakterleri, nişan uyarısı, boss girişi ve evre değişimi için üretildi. Eşit uzunluktaki iki müzik döngüsü eşzamanlı başlar. İkinci katman dalga ve komboyla yükselir, tehlike uyarısıyla kısılır. Sekiz öncelikli efekt kanalı, ayrı müzik ve efekt seviyesi ile ana çıkış limiter’i korunur. [Ses üretimi](../tools/synthesize_audio.gd) · [Godot eşzamanlı ses akışı](https://docs.godotengine.org/en/stable/classes/class_audiostreamsynchronized.html)

## Gerçek oynanış kareleri

Bunlar seed 72 ile 1080 × 1920 boyutunda doğrudan Godot çizicisinden kaydedildi. Geç dalga senaryosu dört gerçek düşmanı geçerli şeritlere ve tehdit bütçesine yerleştirir. Seçili donanım en fazla dört erişilebilir güç kademesidir. Pilot mermileri normal girişle yakalar ve geri gönderir. Olay sayaçları gerçek isabetleri doğrular. [Karelerin olay dökümü](media/phase2/captures.json)

| Kusursuz yakalama | Büyük karşı saldırı | Zincirleme imha |
| --- | --- | --- |
| [![Kusursuz yakalama](media/phase2/perfect-72.png)](media/phase2/perfect-72.png) | [![Büyük karşı saldırı](media/phase2/large-72.png)](media/phase2/large-72.png) | [![Zincirleme imha](media/phase2/chain-72.png)](media/phase2/chain-72.png) |

| Füzyon, Bölünme ve Yankı | Mimar’ın üç portu | Yoğun çatışma |
| --- | --- | --- |
| [![Güç sinerjisi](media/phase2/synergy-72.png)](media/phase2/synergy-72.png) | [![Mimar](media/phase2/boss-72.png)](media/phase2/boss-72.png) | [![Yoğun çatışma](media/phase2/dense-72.png)](media/phase2/dense-72.png) |

`Capture.ps1` altı kareyi tekrar üretir. Tek sahne için `-Scene`, seed için `-Seed`, seçili güçler için örneğin `-Powers 'fusion,split,echo,ricochet'`, boss için `-Boss architect` veya `warden`, arayüz için `-HideHud` kullanılabilir. `-Live` tek sahneyi oyuncu girdisine bırakır ve F12 ile o andaki pencereyi kaydeder. Otomatik çekim istenen olay gerçekleşmezse hata döndürür. Seed 74 ile Muhafız, Yankı ve Sekme seçilerek arayüzsüz çekim ayrıca çalıştırıldı. Canlı mod F12 girdisiyle bir dikey PNG yazdı. Seed 72 kusursuz yakalama karesinin tekrar çekiminde dosya özeti aynı çıktı. Geliştirici senaryoları kaynak projeden çalışır ve kişisel ilerleme üretmez. [Arayüzsüz Muhafız karesi](../build/phase-2/captures/boss-74-no-hud.png) · [Canlı F12 doğrulaması](../build/phase-2/qa/live-f12.log)

## Regresyon ve uzun çalışma

- **196 kontrol, 0 başarısızlık.** Önceki 104 kontrolün dokunma, fare, kayıt kurtarma, öğretici, gerçek seçim düğmeleri, zafer, yenilgi ve tek dokunuşla tekrar kapsamı korunur. Eski düşman listesi kontrolü yeni düşmanları da gerektirir. Yeni kontroller hassasiyet sınırlarını, sabit tutuşu, isabetsiz salvoları, tetikleme tavanlarını, fizik duruşunu, iki özel mühimmatın sekiz gücün her iki kademesiyle çalışmasını, anonim CSV kaydını ve sonuç düğmelerinin üç farklı güvenli ekran alanına sığmasını denetler. Ayrı bir temiz kaynak kopyasındaki import ve ana sahne kontrolü de geçti. [Test günlüğü](../build/phase-2/qa/test-all.log) · [Temiz import](../build/phase-2/clean-delivery/build/phase-2/qa/import.log)
- **100 tur ve 11.258 simülasyon saniyesi.** Isınma sonrasında Godot canlı nesne farkı 0, statik bellek farkı 0 bayt. Gelen mermi sınırı 48, geri mermi sınırı 64, görsel efekt sınırı 88. [Dayanıklılık günlüğü](../build/phase-2/qa/test-soak.log)
- **Seed tekrarı.** 4981 iki kez aynı düşman/teklif iziyle 7.306 fizik adımında, 117,06 saniyede ve 24.859 puanla bitti. 9821’de bitiş 112,43 saniye ve 31.391 puandı. İlk tur Muhafız kuralı kullanıcı akışında, alternatif boss kuralı bağımsız tam turlarda çalıştırıldı.
- **Önceki profiller.** Sürüm 1 kişisel JSON dosyası okunmaya devam eder. Opt-in test ayrı bellek profili ve ayrı dosya kullanır. Gerçek düğmelerle test başlatma, öğretici bitirme, yeniden başlama ve testi kapatmanın kişisel kaydı değiştirmediği denetlendi. [Oyuncu testi protokolü](PLAYER_TEST_PROTOCOL.md)

| Boss | Seed | Zafer süresi | Görülen evreler | Kusursuz yakalama / karşılık |
| --- | ---: | ---: | --- | ---: |
| Mimar | 24 | 110,81 s | I, II, III | 45 / 45 |
| Mimar | 38 | 110,77 s | I, II, III | 41 / 39 |
| Muhafız | 51 | 109,22 s | I, II | 40 / 38 |
| Muhafız | 73 | 117,06 s | I, II, III | 58 / 58 |

## Masaüstü performansı

Windows 11, Core i7-13700H, GeForce RTX 3050 Laptop 6 GB, NVIDIA 617.42, Godot 4.7.2 GL Compatibility. Gerçek pencere 450 × 800, hedef çizim 120 FPS, fizik 60 Hz. Kare süreleri ardışık çizim döngüleri arasındaki gerçek duvar saatidir. CPU ve fizik sütunları motorun kendi zaman monitörleridir. Bellek Godot’un izlediği statik bellektir.

| Aynı dördüncü dalga gözlemi | FPS | Kare p50 / p95 / en uzun, ms | CPU / fizik p95, ms | Çizim p50 / p95 | Mermi / efekt tepe |
| --- | ---: | --- | --- | --- | --- |
| Faz 1 yayımlanan ölçüm | 120,00 | 8,335 / 8,385 / 9,038 | 2,218 / 0,707 | 84 / 103 | 3 / 38 |
| Faz 1 bu teslimde tekrar | 120,00 | 8,341 / 8,391 / 8,885 | 2,296 / 0,569 | 84 / 103 | 3 / 38 |
| Faz 2 aynı yöntem | 120,00 | 8,332 / 8,412 / 15,365 | 2,117 / 0,951 | 110 / 143 | 4 / 60 |

Her karşılaştırma penceresinde 300 ısınma ve 600 ölçüm karesi vardır. Çizim yükü ve uç kare süresi Faz 2’de arttı. Faz 1 ölçümünde p99 kaydedilmemişti. [Faz 1 tekrar ölçümü](../build/phase-2/baseline/project/build/qa/desktop-profile.json) · [Faz 2 karşılaştırma örneği](../build/phase-2/qa/desktop-profile.json)

### Yedi gerçek çizim senaryosu

İlk altı senaryoda 200 ısınma karesinden sonra 960 ardışık kare ölçüldü. Normal senaryo turun açılışını; yoğun senaryo dört düşmanın arasında enerji biriktirip özel mühimmat boşaltmayı kapsar. Çoklu güç senaryosu Füzyon, Bölünme, Sekme ve Yankı’yı birlikte çalıştırır. Zincir senaryosu aynı salvoda iki imha gerektirir. Sentetik yükte gerçek fizik, çarpışma ve çizim yollarına her fizik adımında eksilen mermi ve efektler eklenir. Bu yük yalnızca performans aracında oluşturulur.

| Senaryo | Ort. FPS | Kare p50 / p95 / p99 / en uzun, ms | CPU / fizik p95, ms | Çizim çağrısı p50 / p95 | Mermi / efekt tepe |
| --- | ---: | --- | --- | --- | --- |
| Normal savaş | 120,00 | 8,320 / 8,417 / 8,893 / 13,770 | 1,839 / 5,446 | 95 / 110 | 1 / 53 |
| Yoğun savaş | 120,00 | 8,313 / 8,435 / 9,322 / 16,554 | 4,753 / 1,441 | 115 / 232 | 14 / 88 |
| Mimar | 120,00 | 8,320 / 8,433 / 9,171 / 9,429 | 2,391 / 1,021 | 127 / 205 | 10 / 76 |
| Çoklu güç | 120,00 | 8,335 / 8,429 / 8,958 / 9,267 | 2,190 / 0,930 | 114 / 147 | 6 / 65 |
| Zincirleme saldırı | 120,00 | 8,336 / 8,410 / 8,866 / 9,485 | 2,237 / 1,162 | 112 / 132 | 3 / 88 |
| Sınıra yakın sentetik yük | 119,98 | 8,266 / 11,811 / 12,461 / 12,878 | 7,702 / 5,739 | 900 / 922 | 112 / 88 |
| Uzun tekrar | 119,99 | 8,337 / 9,699 / 10,610 / 15,731 | 2,333 / 3,529 | 100 / 131 | 11 / 86 |

| Senaryo | Örnek kare | Aktif statik bellek, MiB | Aktif nesne | Yeniden başlatınca statik bellek farkı, bayt | Nesne farkı |
| --- | ---: | ---: | ---: | ---: | ---: |
| Normal savaş | 960 | 84,27 | 1.834 | +4.437.942 | +94 |
| Yoğun savaş | 960 | 84,53 | 1.917 | +216.280 | +60 |
| Mimar | 960 | 84,60 | 1.935 | +51.056 | +17 |
| Çoklu güç | 960 | 84,60 | 1.933 | +7.112 | 0 |
| Zincirleme saldırı | 960 | 84,61 | 1.934 | +19.540 | +4 |
| Sınıra yakın sentetik yük | 960 | 85,34 | 2.129 | +19.074 | +9 |
| Uzun tekrar | 5.642 | 91,05 | 2.094 | +1.326.024 | +45 |

Stres örneğinin 954/960 karesinde aynı anda en az 105 mermi ve 80 efekt vardı. En yüksek değerler 112 ve 88. Ortalama 119,98 FPS, p99 12,461 ms. 120 FPS’nin 8,33 ms kare bütçesi bu yük altında her karede tutulmadı. Zincir örneğinde 1 sıçrama ve 1 gerçek zincirleme imha ölçüldü.

Uzun tekrarda bir tam turla ön ısıtma yapıldı. Ardından her fizik bildiriminde 29 ek sabit simülasyon adımıyla 12 tur tamamlandı. Toplam simülasyon süresi 1.351,40 s, sonuçlar 12 zafer ve 0 yenilgi. Ölçüm sırasında gerçek menüler, güç kartları, sonuç ekranı ve efekt havuzu çalıştı. Karşılaştırma için iki uçta aynı başlangıç senaryosuna dönüldü, örnekleme dizileri boşaltıldı ve bekleyen arayüz nesnelerinin serbest bırakılması beklendi.

Uzun tekrar sonunda Godot statik bellek farkı +1.326.024 bayt ve nesne farkı +45. Üçüncü turdan itibaren ilk saniye örneklerinde nesne sayısı 1.985–2.014, izlenen bellek 89,09–89,40 MiB aralığındaydı. Bu değerler çizim, ses ve arayüz kaynaklarını da içerir. Salt simülasyonun 100 turluk farkı ayrıca yukarıda verildi. [Tam dağılımlar ve tur başı örnekleri](media/phase2/benchmark.json)

İkinci bellek incelemesinde 49 tam tur aynı çizimli ana sahnede tekrarlandı. İlk 37 tur farklı seed, son 12 tur aynı seed ile oynandı. Her turun ardından aynı başlangıç sahnesinde 39 düğüm, 90 kaynak ve 0 sahipsiz düğüm görüldü. 25–49. turlarda canlı nesne sayısı 2.018–2.022, statik bellek 92.433.190–92.482.132 bayt arasındaydı. Bu koşuda başlangıçtaki artış sonraki turlarda aynı hızla sürmedi. [49 turun ölçümleri](media/phase2/replay-audit.json)

## Paketler ve Android ortamı

| Hedef | Çıktı | Doğrulama |
| --- | --- | --- |
| Windows x64 | [GeriGonder.exe](../build/phase-2/windows/GeriGonder.exe), 110.594.464 bayt | Gömülü oyun paketi ayrı süreçte açıldı. Gerçek OpenGL penceresinden 24 menü karesi ve sıfırdan farklı stereo PCM ses alındı. |
| Android debug | [GeriGonder-debug.apk](../build/phase-2/android/GeriGonder-debug.apk), 58.386.624 bayt | `com.gerigonder.arcade`, versionCode 2, min SDK 24, target SDK 36, ARM64 ve x86-64. APK v2 ve v3 imzaları geçti. `zipalign -c -P 16 4` sıfır döndürdü. |

SHA-256 değerleri Windows için `BF21533451F86178D28F3FD821B087B8E45D659C5C0C33074DC2BD0C0E7F8396`, APK için `77D57803CA433FBFDD6DB11BFC41A4F9833D5AFBC81E85F465DCBAC1FF9B23A1`. APK içeriğinde test, araç, belge ve build dizinleri bulunmadı. Paket manifestindeki uygulama izni titreşimdir. [Export günlüğü](../build/phase-2/export.log) · [Paket ve hizalama denetimi](../build/phase-2/qa/apk-inspection.log)

SDK envanterinde tam 28.0.3, 30.0.3, 34.0.0 ve 35.0.0 Build-Tools paketleri var. 35.0.1 bilinmeyen sürüm olarak listelendi. Klasöründe yalnızca `.installer` vardı. Çalıştırılabilir araçlar ve paket bildirimi eksikti. Android 36 platformu kurulu. 36.x Build-Tools bu makinede bulunmuyor. Godot önce hedef SDK’nın ana sürümünü dener. Eşleşme yoksa uygun adayları dizin listesindeki sırayla dener ve çalıştırabildiği ilk `apksigner` aracını kullanır. Export günlüğü imzalama yolunu 28.0.3 olarak gösterdi. İmzayı ve 16 KiB sayfa hizalamasını ayrıca tam 35.0.0 ile doğruladık. Kurulu SDK paketlerinde değişiklik yapılmadı. [Kurulu paketler](../build/phase-2/sdk-installed.txt) · [Godot’un bu sürümdeki seçim kodu](https://github.com/godotengine/godot/blob/ed1daf0bf/platform/android/export/export_plugin.cpp#L2497-L2609)

Android 16 / API 36 Pixel 8 emülatöründe Wi-Fi ve hücresel veri kapalıyken APK açıldı. Gerçek dokunma girdileriyle öğreticide mermi yakalanıp yön değiştirerek geri isabet sağlandı. Ana ekrana gidip dönünce oyun duraklatılmıştı. Normal turda yakalama, imha, sonuçtan bir dokunuşla tekrar ve anonim CSV’yi kapatma doğrulandı. Bu CSV otomatik komutla yürütülen bir QA oturumudur. [Android çalışma günlüğü](../build/phase-2/qa/android-smoke.log) · [Yakalama](../build/phase-2/qa/android-caught.png) · [Arka plandan dönüş](../build/phase-2/qa/android-paused.png) · [Otomatik Android oturumu](../build/phase-2/qa/android-automated-session.csv)

**Doğrulama sınırı.** Fiziksel telefonda kararlı 60 FPS, termal davranış, titreşimin hissi ve gerçek hoparlörde ses dengesi ölçülmedi. Bu teslimde insan oyuncu oturumu yapılmadı. Kısa öğreticinin anlaşılırlığı ve tekrar oynama isteği için Faz 3 protokolü hazır.

## Çalıştırma ve yeniden üretme

```powershell
Set-Location 'C:\Dev\geri-gonder'
& '.\build\phase-2\windows\GeriGonder.exe'

# Kaynaktan oynatmak için
powershell -ExecutionPolicy Bypass -File .\tools\Run.ps1
powershell -ExecutionPolicy Bypass -File .\tools\Run.ps1 -Seed 72

# Kontroller, ekranlar, profilleme ve paketler
powershell -ExecutionPolicy Bypass -File .\tools\Test.ps1 -Visual
powershell -ExecutionPolicy Bypass -File .\tools\Test.ps1 -Suite soak
powershell -ExecutionPolicy Bypass -File .\tools\Benchmark.ps1
powershell -ExecutionPolicy Bypass -File .\tools\Benchmark.ps1 -ReplayAudit
powershell -ExecutionPolicy Bypass -File .\tools\Capture.ps1
powershell -ExecutionPolicy Bypass -File .\tools\Capture.ps1 -Scene boss -Seed 72 -Boss architect -HideHud -Live
powershell -ExecutionPolicy Bypass -File .\tools\Export.ps1
```

Android debug APK’nın tam yolu `C:\Dev\geri-gonder\build\phase-2\android\GeriGonder-debug.apk`.
