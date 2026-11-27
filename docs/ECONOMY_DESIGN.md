# VOLLEYWAKE 0.8.0 · Kristaller ve kozmetikler

Oyuncu dört modun tamamına ücretsiz erişebilir. **25 kristallik Güneş Ocağı**, sıfır bakiyeden başlayan yeni oyuncu modelinde dördüncü, düzenli Classic modelinde ikinci anlamlı turda karşılanır. Kazanılmış bakiyeler ve daha önce açılmış 16 görünümün kimlikleri korunur. 12 yeni kostümün tamamının kristal fiyatı vardır. Başlangıç paketinin iki özel görünümü ayrı hakla açılır. [Gerçek içerik kataloğu](../resources/balance/economy.tres) · [Ürün kayıtları](../resources/store/products.json)

## İki bakiyeden harcama

Yerel ücretsiz bakiye maç, başarı, ilk mücadele ve uygun rewarded ödüllerini içerir. Ücretli bakiye, uygulama mağazasında tamamlanan ve native mağaza köprüsünün doğruladığı işlemlerden oluşur. Mağazadaki fiyatı platform verir. Harcama anında ücretsiz bakiye yeterliyse ürün yerelde atomik satın alınır. Aksi halde ücretli bakiye **tek başına** bedeli karşılıyorsa yerel profil işlemi ürünü açar. Örneğin 75 ücretsiz ve 50 ücretli kristal, 100 kristallik ürünü karşılamaz. Hangar iki bakiyeyi ve ücretli harcama kullanıldığını gösterir. Satın alınmış kristaller süresizdir. Kullanım alanı VOLLEYWAKE içindeki kozmetiklerdir.

Ücretli harcama ve satın alımlarda cihazdaki işlem defteri, mağaza imza denetimi ve kalıcı teslimden sonra platformun onayı gerekir. Önceki ücretsiz görünümlerin yükseltme sonrasında yeni etiket fiyatıyla tekrar alınması gerekmez. Çekirdek, kalkan süsü, animasyon ve izler çarpışma, hasar, yakalama penceresi, menzil, skor ve mühimmat kapasitesine müdahale etmez. Dört mekanik kalkan profili bu görünüm listesinden bağımsızdır.

## Bir turun getirisi

Temel formül **4 + min(10, ⌊yakalama / 4⌋) + 2 × tamamlanan önceki dalga/sektör + 5 × boss**. En az bir yakalama ve üç etkin saniye gerekir. Üç saniyeden önce gerçek hedefi bitiren mücadele istisnası korunur. Classic ve Boss Serisi tavanı 26, Sonsuz 36, mücadeleler 12 kristaldir. Mücadelenin ilk gerçek zaferi +8 verebilir. Başarılar bir kez, sonuçlar tur kimliği başına bir kez ödenir. Doğal yenilgi kendi geçerli ödülünü korur. Faz 5’in aktif süreye bağlı kısa gönüllü çıkış ve kısa mücadele tekrarı sınırı sürer. Banner ve geçiş reklamı kristal vermez. İsteğe bağlı rewarded için doğrulanmış tek tur bonusu en çok min(temel, 4) kristaldir. [Ödül kuralları](../scripts/meta/catalog.gd) · [Kayıt ve ödül işlemi](../scripts/services/profile_store.gd)

## 100 turluk ücretsiz oyuncu modeli

Her sıra aynı test senaryosunu yeniden oynayan ayrı bir bellek profilidir. Sütunlar toplam birikimi gösterir. Simülasyon harcama, reklam veya ödeme içermez. Son sütunlar, o ürünü **tek başına** ilk kez alabilen turu verir. 100 turda ulaşılamayan eşikte “>100” yazılıdır. Gerçek oyuncu, satış dönüşümü veya gelir ölçümü yapılmadı. [Her ürünü ve koşuyu içeren kayıt](media/phase8a/economy.json)

| Senaryo | 1 | 5 | 10 | 20 | 50 | 100 | Güneş Ocağı · 25 | Obsidyen Novası · 2.500 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Erken doğal yenilgi | 4 | 20 | 40 | 80 | 206 | 406 | 7 | >100 |
| Yeni oyuncu | 9 | 37 | 72 | 146 | 362 | 712 | 4 | >100 |
| Düzenli Classic | 17 | 69 | 129 | 249 | 615 | 1215 | 2 | >100 |
| İleri Classic | 46 | 154 | 284 | 544 | 1330 | 2630 | 1 | 95 |
| Uzun Sonsuz | 62 | 206 | 386 | 746 | 1832 | 3632 | 1 | 69 |
| Mücadele tekrarı | 26 | 54 | 84 | 144 | 330 | 630 | 1 | >100 |

Erken yenilgi örneği bir yakalama ve yedi saniye, yeni oyuncu beş yakalama ve 23 saniye, düzenli oyuncu 18 yakalama ve 68 saniyedir. İleri model 50 yakalama ve bir boss, uzun Sonsuz model 150 yakalama ve iki boss içerir. Mücadele modeli Ağır Yağmur’un ilk zaferi ve sonrasındaki tekrarlarını kullanır. Birinci turdaki birden çok başarı ve ilk zafer ödülü ilk turda bile Common almaya yetebilir. Tek yakalamalık yenilgi örneğinin aynı eşiğe ulaşması yedi tur sürdü. İlk 2–5 tur hedefi başlangıç ve düzenli model için karşılandı.

## Renk, siluet ve nadirlik

| Nadirlik | Kristal aralığı | Kristalle açılan örnekler |
| --- | ---: | --- |
| Common · Yaygın | 25–75 | Güneş Ocağı 25, Pirinç Perçin 30, Çift İz 50, Prizma Camı 65 |
| Rare · Nadir | 100–200 | Mutlak Ayaz 175, Siber Hayalet 200 |
| Epic · Epik | 300–500 | Zehirli Matris 325, Cehennem Reaktörü 375, Gök Gürültüsü Tacı 475 |
| Legendary · Efsanevi | 750–1.200 | Astral Muhafız 800, Kuantum Yarığı 950, Göksel Hükümdar 1.100, Kızıl Tutulma 1.200 |
| Mythic · Mitsel | 1.500–2.500 | Boşluk Tekilliği 2.000, Güneş İmparatoru 2.250, Obsidyen Novası 2.500 |

Üç başlangıç görünümü ve başarıyla açılan iki eski görünüm sıfır fiyatlıdır. Başlangıç Paketindeki Fırlatma Uçurtması ve Çifte Flama yalnız paket hakkıyla açılır. İlk alımda ve mağazadan geri yüklemede bu iki kozmetik açılır. Paket fiyatı yayıncı onayındadır. [Hangardaki 12 canlı kostüm](media/phase8a/premium-collection.webp) · [Oyunda Hangar](media/phase8a/premium-hangar.webp)

## Bir kristal paketinin kapsadığı fiyatlar

Her hücre tek paketin bakiyesiyle **ayrı ayrı** alınabilen ürün sayısıdır. Bir paketin listedeki ürünlerin tümünü birlikte aldığı anlamına gelmez. Sayılar kataloğun 23 pozitif fiyatlı ürününden hesaplanır. Mağazanın yerel para birimindeki gerçek fiyatı cihazın mağaza sağlayıcısından gelir.

| Ürün | Kristal | Common | Rare | Epic | Legendary | Mythic |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| crystals_100 | 100 | 4 | 1 | 0 | 0 | 0 |
| crystals_550 | 550 | 4 | 6 | 6 | 0 | 0 |
| crystals_1200 | 1200 | 4 | 6 | 6 | 4 | 0 |
| crystals_2500 | 2500 | 4 | 6 | 6 | 4 | 3 |
| crystals_5500 | 5500 | 4 | 6 | 6 | 4 | 3 |
| crystals_12000 | 12000 | 4 | 6 | 6 | 4 | 3 |

## Masaüstü premium stres ölçümü

Her koşuda aynı 48 düşman mermisi, 64 geri gönderilen mermi, 88 parçacık ve 14 dolu hazne tutuldu. Dört tema efekti satırında tek çekirdekle dört farklı kostümün özel olayları birlikte çizildi. Bu son durum sentetik üst yük oluşturur. Kare aralıkları Godot callback süreleridir. Her koşuda 120 ısınma ve 360 ölçüm karesi alındı. GPU, RTX 3050 6 GB Laptop; çözünürlük 450 × 800. Çalışma sırasında aynı makinede başka geliştirme işleri vardı. Sonuçlar fiziksel telefon performansı veya ısınma ölçümü sağlamaz.

| Görünüm | Ortalama FPS | p95, ms | p99, ms | p95 çizim çağrısı |
| --- | ---: | ---: | ---: | ---: |
| Önceki görünüm / Standard | 120,01 | 8,406 | 8,456 | 165 |
| Obsidyen / Low | 120,00 | 8,400 | 8,488 | 158 |
| Obsidyen / Standard | 120,00 | 8,402 | 8,469 | 158 |
| Obsidyen / High | 120,00 | 8,414 | 8,472 | 158 |
| Dört tema efekti / High | 120,00 | 8,395 | 8,452 | 158 |

İlk prototipte iz ve mermi dokusu her atışta değiştiği için yüksek kalitede p95 çizim çağrısı 286 oldu. Son atlas, on üç izi mermi başlarıyla aynı dokuda toplar. Önceki 1.872 × 810 piksellik bölüm piksel düzeyinde aynıdır. [Tüm ölçümler](media/phase8a/premium-performance.json)

## Yeniden üretme

Depo kökünde Godot 4.7.2 ile çalıştırın. Premium performans testi GL Compatibility çizicisi, aynı tohum, 450 × 800 pencere ve 120 FPS sınırıyla ayrı bir çizimli süreç kullanır. Çekimde kişisel profil yerine bellek profili kullanılır.

```powershell
$engine = 'C:/Dev/Godot/Godot_v4.7.2-stable_win64_console.exe'
& $engine --headless --path . --script res://tests/economy_sim.gd
& $engine --headless --path . --script res://tests/premium_suite.gd
& $engine --path . --resolution 450x800 --rendering-method gl_compatibility --max-fps 120 --script res://tests/premium_performance.gd
```

Siluet, özel ses ve efektler proje için üretildi. 13 çekirdek silueti ile iz, kalkan süsü, kusursuz yakalama, kusursuz karşılık, zincirleme ve zafer çizimleri iki atlas üzerinde yeniden kullanılır. Her kostümün dört özgün kısa ses örneği vardır. Yalnız giyilen temanın dört ses kaynağı yüklenir. Düşman uyarı sesi standart kalır. Kalkan süsleri gerçek açı içindedir. Belirli bir iz seçmek tema izinin önüne geçer. Düşük kalitede iz kısalır, kalkan işaretleri azalır. Aynı anda en çok dört temalı olay çizilir. [Çizim ve ses üreticisi](../tools/bake_premium.py) · [Çizimli ölçümler](media/phase8a/premium-performance.json)
