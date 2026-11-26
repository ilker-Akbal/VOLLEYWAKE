# GeriGonder 0.6.0 performans ölçümleri

Faz 5’in orijinal kozmetik stres rotası bu karşılaştırmada 79,70 FPS ve 13,857 ms p95 verdi. Aynı rota 0.6.0’da 120,00 FPS ve 8,357 ms p95 verdi. Her karede tam 48 düşman mermisi, 64 geri gönderilen mermi, 88 efekt ve 14 dolu hazne birimi tutan ikinci ölçümde p95 12,954 ms’den 8,444 ms’ye indi. [Ham sayılar](media/phase6/performance.json)

## Yöntem

13th Gen Intel(R) Core(TM) i7-13700H, NVIDIA GeForce RTX 3050 6GB Laptop GPU, Windows, Godot 4.7.2-stable (official), GL Compatibility, 450 × 800, 60 Hz fizik, 120 FPS çizim sınırı. Karşılaştırma aynı makinede ve Standard kalitede yapıldı. Kaynak 84c2788 arşivinden açıldı. Karşı tarafa yalnız ölçüm scriptleri kopyalandı. Karşılaştırmalı son ölçümde Android uygulamaları arka plandaydı. Tohumlar ana rotalarda 72, uç kozmetik sahnesinde 77. Tekrar rotası 72’den başlayan aynı sırayı iki yapıda kullanır.

Orijinal kontrol 35 ısınma karesinden sonra 300 callback örnekler. Sabit yük kontrolü 300 kare ısınır ve 600 kare ölçer. İlk değişiklikten önce eski kodda yapılan ayrı tekrar 81,90 FPS, 13,479 ms p95 ve 1.144 p95 çizim çağrısı vermişti. Faz 5 teslim raporundaki referans 84,52 FPS ve 12,778 ms idi. Sayısal farklar aynı makinede tekrarlanmış ölçümlerin dağılımını gösterir. [Faz 5 ölçümü](PHASE_05_REPORT.md)

## Kare dağılımları

Her hücre 0.5.0 → 0.6.0 sırasındadır. Süreler milisaniyedir. Bütçe sütunları 8,333… ve 16,666… ms eşiğini aşan callback yüzdesidir. 120 sınırında mikro saniyelik zamanlayıcı dalgalanması bile ilk eşiği aşabilir. Bu oran tek başına fiziksel ekranda kayıp kare sayısı vermez.

| Sahne | Ort. FPS | p50 | p95 | p99 | En uzun | >8,33 % | >16,67 % |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Ana menü | 120,0 → 120,0 | 8,34 → 8,33 | 8,47 → 8,36 | 8,57 → 8,50 | 9,02 → 8,81 | 51,0 → 49,7 | 0,0 → 0,0 |
| Hangar önizleme | 120,0 → 120,0 | 8,34 → 8,33 | 11,57 → 8,82 | 13,10 → 9,74 | 15,84 → 16,78 | 51,7 → 49,7 | 0,0 → 0,3 |
| Classic açılış | 120,0 → 120,0 | 8,34 → 8,32 | 8,42 → 8,42 | 8,96 → 8,95 | 14,70 → 14,56 | 50,9 → 50,0 | 0,0 → 0,0 |
| Classic yoğun | 120,0 → 120,0 | 8,33 → 8,33 | 8,45 → 8,44 | 9,34 → 9,20 | 10,09 → 9,56 | 50,0 → 50,1 | 0,0 → 0,0 |
| Classic boss | 120,0 → 120,0 | 8,34 → 8,33 | 8,47 → 8,48 | 9,37 → 9,06 | 9,83 → 9,29 | 50,1 → 50,0 | 0,0 → 0,0 |
| Boss Rush · Warden | 120,0 → 120,0 | 8,34 → 8,33 | 8,37 → 8,37 | 8,45 → 8,43 | 8,48 → 8,71 | 52,3 → 48,7 | 0,0 → 0,0 |
| Boss Rush · Architect | 120,0 → 120,0 | 8,34 → 8,33 | 8,37 → 8,36 | 8,46 → 8,38 | 8,50 → 8,41 | 52,7 → 49,7 | 0,0 → 0,0 |
| Endless ileri sektör | 120,0 → 120,0 | 8,33 → 8,33 | 8,39 → 8,35 | 8,50 → 8,38 | 8,54 → 8,41 | 49,7 → 51,3 | 0,0 → 0,0 |
| Prizma Fırtınası | 120,0 → 120,0 | 8,33 → 8,34 | 8,39 → 8,36 | 8,50 → 8,37 | 8,63 → 8,37 | 50,0 → 53,0 | 0,0 → 0,0 |
| Çoklu güç | 120,0 → 120,0 | 8,34 → 8,35 | 8,44 → 8,44 | 9,00 → 8,90 | 9,33 → 9,20 | 50,1 → 50,2 | 0,0 → 0,0 |
| Zincirleme imha | 120,0 → 120,0 | 8,34 → 8,34 | 8,44 → 8,53 | 8,99 → 9,04 | 9,85 → 10,00 | 50,4 → 50,1 | 0,0 → 0,0 |
| Hareketli stres | 105,1 → 120,0 | 8,44 → 8,29 | 13,52 → 10,22 | 16,23 → 10,58 | 19,53 → 12,38 | 57,1 → 50,0 | 0,7 → 0,0 |
| Kapasite 14, kozmetik stres | 65,5 → 120,0 | 14,73 → 8,34 | 18,71 → 8,36 | 23,34 → 8,39 | 30,13 → 8,78 | 100,0 → 51,7 | 16,0 → 0,0 |
| 12 tam yeniden oynama | 120,0 → 120,0 | 8,33 → 8,30 | 9,78 → 9,84 | 11,03 → 11,15 | 14,56 → 14,72 | 50,0 → 50,0 | 0,0 → 0,0 |

## CPU, GPU ve bellek

Aşağıdaki satırlar 0.6.0 ölçümüdür. Aynı sayaçların 0.5.0 değerleri ve her sahnenin örnek sayısı eşlenmiş JSON dosyasındadır. CPU ve fizik sütunları Godot TIME_PROCESS ve TIME_PHYSICS_PROCESS monitörlerinin örneklenmiş p95 değerleridir. Motor bu sayaçları periyodik yayınlar. Özellikle sahneyi hazırlayan hızlandırılmış simülasyonun maliyeti sonraki pencereye taşınabilir. GPU sütunu Godot viewport zamanlayıcısının p95 değeridir. Windows çalışma seti ve CPU yükü asıl Godot sürecinden 0,5 saniyede bir örneklendi. CPU yüzdesi bir mantıksal çekirdeğe göredir. [İki sürümün tüm sayaçları](media/phase6/performance.json)

| Sahne | CPU / fizik / GPU ms | Çizim p95 | Mermi / FX tepe | Statik / tepe çalışma seti MiB | Ort. CPU % | Nesne / düğüm / kaynak |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Ana menü | 93,500 / 15,298 / 0,093 | 99 | 0 / 0 | 86,0 / 283,2 | 33,9 | 1795 / 44 / 121 |
| Hangar önizleme | 110,029 / 5,566 / 0,156 | 199 | 4 / 0 | 104,1 / 313,4 | 51,7 | 1965 / 44 / 121 |
| Classic açılış | 2,263 / 6,226 / 0,089 | 109 | 1 / 45 | 93,5 / 286,1 | 22,8 | 1917 / 44 / 122 |
| Classic yoğun | 2,827 / 1,229 / 0,099 | 143 | 14 / 78 | 93,7 / 286,5 | 25,7 | 1996 / 44 / 122 |
| Classic boss | 2,454 / 0,966 / 0,096 | 140 | 10 / 61 | 93,8 / 286,6 | 25,2 | 2014 / 44 / 122 |
| Boss Rush · Warden | 25,960 / 1,720 / 0,096 | 160 | 2 / 22 | 106,5 / 315,1 | 31,6 | 2011 / 44 / 121 |
| Boss Rush · Architect | 11,994 / 0,029 / 0,100 | 173 | 7 / 43 | 106,6 / 321,9 | 37,8 | 2054 / 44 / 121 |
| Endless ileri sektör | 367,603 / 5,094 / 0,098 | 187 | 8 / 47 | 106,8 / 322,2 | 34,7 | 2094 / 44 / 121 |
| Prizma Fırtınası | 28,995 / 3,961 / 0,095 | 154 | 2 / 29 | 106,3 / 315,6 | 30,4 | 1993 / 44 / 121 |
| Çoklu güç | 2,173 / 0,842 / 0,089 | 130 | 6 / 53 | 93,8 / 286,7 | 23,8 | 2012 / 44 / 122 |
| Zincirleme imha | 3,448 / 1,647 / 0,128 | 122 | 3 / 74 | 93,8 / 287,0 | 29,1 | 2013 / 44 / 122 |
| Hareketli stres | 4,051 / 4,108 / 0,131 | 197 | 112 / 88 | 94,3 / 288,0 | 43,9 | 2219 / 44 / 122 |
| Kapasite 14, kozmetik stres | 121,995 / 1,885 / 0,119 | 254 | 112 / 87 | 107,1 / 321,1 | 65,1 | 2197 / 44 / 121 |
| 12 tam yeniden oynama | 3,608 / 4,576 / 0,130 | 121 | 11 / 78 | 101,4 / 295,1 | 35,2 | 2197 / 69 / 122 |

## Mermi çizimi ve sınırlar

Faz 5 her mermi için geometri, çizgi, parlama ve seçili iz parçalarını ayrı çiziyordu. Görsel başlar, dönüş renkleri, füzyon, kısa izler ve pulse/ribbon fazları 1.872 × 810 saydam atlasa taşındı. Oyunda mermi başı tek doku bölgesi, seçilen zengin kozmetik iz için aynı atlasın ikinci bölgesi çiziliyor. Interpolasyon oranı kare başına bir kez okunuyor. Kalkanın gerçek açısı, harcanan enerji, düşman üretimi ve çarpışma kodu ortak kalıyor. Sabit 88 efekt testinde p95 çizim çağrısı 1088 → 165 oldu.

Görünür savaş uyarıları arena geometrisinden geliyor. Standard dekoratif patlama miktarını %80 ve tavanı 88 kullanır. High %100 ve 88 kullanır. Low %35 ve 40 dekoratif/geri bildirim efekti tavanı, kısa iz ve 15 Hz menü animasyonu kullanır. Vuruş/dönüş zamanlaması ve simülasyon RNG’si görsel RNG’den ayrıdır. HUD 20 Hz yenilenir. [Arena](../scripts/ui/arena_view.gd) · [Atlas üretimi](../tools/bake_bolts.gd)

## Uzun çalışma ve kare hızı

100 tam simülasyon 11.258 oyun saniyesini tamamladı. Test sonundaki nesne ve statik bellek farkı sıfırdı. Ayrı Sentinel Endless rotası 3600,01 oyun saniyesi, sektör 215 ve 42 boss tamamladı. Gerçek çizim, ses, menü, Hangar, seçim ve profil yazımı kullanan 300,0 saniyelik başka bir testte 30 tam tur, 31 Hangar döngüsü ve 123 güç seçimi vardı. Bu test her çizim arasında 12 sabit simülasyon adımı yürütür.

İlk 60 saniye sonrasındaki 30 saniyelik pencerelerde statik bellek 105,30–105,35 MiB, orphan 0 ve kare p95 16,69–16,74 ms görüldü. Isınma sonrası çalışma seti medyanı 309,2 MiB, süreç CPU ortalaması %29,3 oldu. Bu pencerede sürekli artış gözlenmedi. Daha uzun gerçek telefon çalışması saha protokolündedir.

Gerçek çizimli 30/60/120 denemelerinin her biri aynı tohumla 600 fizik adımı yürüttü. Ölçülen FPS değerleri 30,00, 60,00, 120,01 oldu. Skor, can, XP, mermiler, Perfect Catch/Return ve RNG durumu aynı çıktı. Mobil varsayılan 60, Auto yüksek kalite ve en az 119 Hz bildirildiğinde 120 hedefler. VSync motorun platform varsayılanında kalır. Android compositor veya panel daha düşük sunum hızı uygulayabilir.

## Android ekrana sunum süresi

Android 16, x86_64 ve gerçek 16 KiB sayfalı emülatörde iki savaş, production AAB’den kurulan splitlerle ve Standart/60 ayarıyla çalıştırıldı. Her pencerede oyunun SurfaceView katmanından 125–126 ekrana sunum aralığı alındı. Pencereler kısa ve kısmen örtüşebilir.

| Savaş | Pencerelerin ortalama FPS değerleri | Pencerelerin p95 sunum süresi, ms |
| --- | --- | --- |
| Classic | 49,04 / 41,51 / 40,50 | 33,83 / 34,35 / 35,22 |
| Prizma Fırtınası | 39,38 / 39,59 / 40,41 | 34,86 / 35,23 / 35,06 |

Düşük/30 seçilen release menüsünde 29,99 FPS gözlendi. Standart/60 savaşında emülatör 16,67 ms bütçesini aştı. Fiziksel telefonda sürdürülebilen hız saha protokolüyle ölçülecek. [SurfaceFlinger kayıtları](media/phase6/verification.json)

Ayrı 4 KiB emülatörde ekran 60,0000 Hz, VSync etkin, tohum 72 ve kaynaklar aynıydı. İki geçici reklamsız debug APK ile aynı Classic savaşı A/B/A sırasıyla açıldı. Motor sınırı 60 iken ilk dört pencere 42,25–45,78 FPS, p95 34,01–34,61 ms verdi. Motor sınırı kaldırılıp yalnız VSync kullanıldığında 37,03–39,99 FPS, p95 34,44–34,73 ms görüldü. İlk ayara dönüldüğünde 38,75–42,00 FPS ve p95 34,48–34,92 ms ölçüldü. Bu deneyde motor sınırını kaldırmak sunum aralığını düzeltemedi. Mobilde seçili kare sınırı korundu. [A/B/A pencereleri](media/phase6/verification.json)

## Android belleği ve paket maliyeti

4 KiB QA emülatöründe üç 0.6.0 menü açılışında reklamsız PSS medyanı 202.104 KiB, ad-test online medyanı 250.325 KiB idi. Güncel fark 48.221 KiB. Faz 5 ölçümü 173.262 ve 269.184 KiB idi. Yeni AVD, süreç önbelleği, UMP durumu ve ağ koşulları iki faz arasında değişebilir. Önceki 95.922 KiB’nin tümünü GMA’ya veya oyun koduna atfetmek mümkün değildir.

| Kaynak noktası | 4 KiB süreç PSS, KiB |
| --- | ---: |
| UMP menü | 240.248 |
| GMA init callback | 266.179 |
| İlk istek | 266.179 |
| Hazır nesne | 285.817 |
| Tam ekran | 288.518 |
| Dismiss | 277.697 |
| Native destroy | 277.737 |

Örnekler callback’i gören dış ADB işinden alınır. Init ile yükleme peş peşe gerçekleşir ve PSS okuma pencereleri örtüşür. Tek tek SDK tahsis miktarı bu farktan hesaplanamaz. 16 KiB ortamında form, sonuçtan ayrılma, sunum, arka plan ve geri dönüşün ayrı PSS değerleri ile cihazda görülen WebView sandbox sayıları kaydedildi. Yerel nesne bırakıldıktan sonra WebView/GMA önbelleği süreçte kalabilir. [Android sayaçları](media/phase6/verification.json)

| AAB | Dosya baytı | ARM64 tahmini indirme | x86_64 tahmini indirme |
| --- | ---: | ---: | ---: |
| production | 53.901.431 | 27.810.413 | 29.178.163 |
| verification | 60.233.311 | 33.789.220 | 35.156.987 |

Birim bayttır. Bundletool hesapları tr, 320 dpi ve API 36 içindir. Production AAB’de iki Godot kitaplığının sıkıştırılmış toplamı 49.397.173 bayt. Görsel grubunda 826.788, seslerde 317.288, fontlarda 180.835 bayt vardır. En büyük teslim kazancı tek cihaz ABI’sinin seçilmesinden gelir. Türkçe fontlar, lisanslar ve sesler korunmuştur. [AAB dağılımı](media/phase6/verification.json)

## Yeniden ölçme

```powershell
.\tools\MeasurePhase6.ps1
python tools/measure_process.py . render_endurance build/phase-6/qa/render-endurance-host.json --fps 60
& 'C:/Dev/Godot/Godot_v4.7.2-stable_win64_console.exe' --path . --resolution 450x800 --rendering-method gl_compatibility --max-fps 120 --script res://tests/render_rates.gd
```
