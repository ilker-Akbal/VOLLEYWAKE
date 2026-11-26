# GeriGonder 0.4.0 · Ekonomi tasarımı

0.5.0’da doğal tur ödülleri ve fiyatlar korunur. Tekrarlanan çok kısa gönüllü çıkışların ve daha önce tamamlanmış kısa mücadelelerin katılım payı aktif süreyle sınırlanır. Ad-test bonusu, kaydedilmiş temel ödülden en fazla dört kristaldir. Ölçüler ve kapsam [Faz 5 raporunda](PHASE_05_REPORT.md) yer alır.

Enerji kristalleri Hangar’da görünüm açar. En ucuz görünüm 10 kristaldir. Harcama yapmayan altı modelde ilk satın alma gücüne 1–3 anlamlı turda ulaşıldı. Bunlar tasarım tahminleridir. Gerçek oyuncu oturumu sayısı sıfırdır.

## Bir turun getirisi

1. Oyuncu en az bir gerçek mermi yakalar ve en az 3 saniye savaşır. Hedefini 3 saniyeden önce tamamlayan bir mücadele de en az bir yakalamayla katılım koşulunu sağlar. Güç seçimi, öğretici ve duraklatma süreleri savaş süresine girmez.
2. Temel tutar **4 + min(10, ⌊yakalama / 4⌋) + 2 × tamamlanan önceki dalga veya sektör + 5 × yenilen boss** olarak hesaplanır. Tamamlanan önceki dalga sayısı, ulaşılan son dalga eksi birdir. Son boss ve son dalga aynı anda sonuçlandığında boss payı eklenir.
3. Temel tutara Classic ve Boss Serisi’nde **26**, Sonsuz’da **36**, mücadelelerde **12** kristal tavan uygulanır. Katılım koşulunu sağlayan yenilgi ve gönüllü çıkış aynı formülü kullanır. Yakalama olmadan turu kapatmanın getirisi sıfırdır.
4. Her mücadelenin ilk zaferi **+8** verir. Yeni başarıların kristal ödülleri ayrıca eklenir. Örneğin ilk Classic turunda 5 yakalama, ikinci dalgaya geçiş ve ilk isabet, 7 temel + 2 başarı kristali kazandırır. Aynı performansın ikinci turdaki getirisi 7’dir.

Sonuç ekranı ödemeyi otomatik yapar ve oynanış payını hedef ödüllerinden ayırır. Ayrıntılarda yeni başarılar, açılan içerik ve ilk tamamlama ödülü görünür. Skor, XP ve güç kademeleri ayrıca hesaplanır. Ödül oranları [ekonomi kaynağında](../scripts/meta/economy_rules.gd), fiyatlar ve başarılar [içerik kataloğunda](../resources/balance/economy.tres), moda özgü tavanlar [mod kaynaklarında](../resources/modes/) bulunur.

## Fiyatlar ve tahmini erişim süresi

Tablonun son altı sütunu, sıfır bakiyeyle başlayıp para harcamayan bir modelin **yalnız o ürünü karşılayabildiği ilk turu** gösterir. Bir satırdan diğerine geçildiğinde satın alma yapılmış sayılmaz. Başka bir ürün seçilirse kalan bakiye sonraki hedefi değiştirir.

| Hangar içeriği (TR · EN) | Fiyat | Erken kayıp | Yeni | Ortalama | Deneyimli | Uzun Sonsuz | Ağır Yağmur |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Pirinç Perçin · Brass Rivets | 10 | 3 | 2 | 1 | 1 | 1 | 1 |
| Güneş Ocağı · Solar Forge | 12 | 3 | 2 | 1 | 1 | 1 | 1 |
| Çift İz · Twin Wake | 18 | 5 | 3 | 2 | 1 | 1 | 1 |
| Prizma Camı · Faceted Glass | 28 | 7 | 4 | 2 | 1 | 1 | 2 |
| Yıldız Tozu · Stardust | 36 | 9 | 5 | 3 | 1 | 1 | 2 |
| Mor Yarık · Violet Rift | 45 | 12 | 7 | 4 | 1 | 1 | 4 |
| Kafes · Lattice | 54 | 14 | 8 | 4 | 2 | 1 | 5 |
| Zümrüt Matris · Emerald Matrix | 68 | 17 | 10 | 5 | 2 | 2 | 8 |
| Yörünge Rayları · Orbit Rails | 85 | 22 | 12 | 7 | 3 | 2 | 11 |
| Şerit · Ribbon | 95 | 24 | 13 | 8 | 3 | 2 | 12 |
| Kızıl Nabız · Crimson Pulse | 105 | 25 | 15 | 8 | 4 | 3 | 14 |

11 fiyatlı görünümün toplamı **556 kristal**. Üç farklı kozmetik satın alınca Kişisel Dokunuş bir kez 3 kristal verir. Başlangıç bakiyesi sıfırdır. İçerikler tek tek, sabit fiyatla açılır. Enerji kristalinin gerçek para, takas, transfer veya süreli satın alma işlevi yoktur.

| Ücretsiz içerik | Açılma koşulu | Modelde veya normal rotada görülebilecek en erken erişim |
| --- | --- | --- |
| Sentinel, Camgöbeği Reaktör, Alan Yayı, İyon Çizgisi | Yeni profil | İlk turdan önce |
| Titan | Toplam beş yakalama | Turda bir yakalamayla 5 tur, beş veya daha çok yakalamayla 1 tur |
| Phantom | Aynı turda on kusursuz yakalama | Deneyimli ve uzun Sonsuz modellerinde 1 tur. Her turda dokuzda kalan bir model birikimle açamaz. |
| Accumulator | Üç ayrı turda hazneyi doldurma | Ortalama, deneyimli ve uzun Sonsuz modellerinde 3 tur |
| Kutup Sıfırı · Arctic Zero | Muhafız ve Mimar türlerinin ikisini de yenme | İki zaferi aynı Boss Serisi’nde elde eden oyuncu için 1 tur. Modelde tur başına tek tür damgası ile 2 tur. |
| Kutup Kanatları · Polar Fins | Dört farklı mücadeleyi tamamlama | En az 4 tur. Tek mücadeleyi tekrar eden model bu içeriği açamaz. |
| Boss Serisi | Classic öğreticisini tamamlama | İlk başarılı öğreticiden hemen sonra |
| Classic, Sonsuz ve sekiz mücadele | Başlangıç erişimi | İlk turdan önce |

Kalkan profilleri kristal gerektirmez. Güç ve mühimmatla etkileşen tek kalıcı seçim kalkan profilidir. Üç kozmetik yuvası savaş katsayılarını değiştirmez.

## 50 turluk sentetik model

Her modelde aynı davranış 50 defa, yeni bir bellek profili üzerinde uygulanır. Simülasyon oyunun kendi ödül ve profil işlemini çağırır. Rastgele harcama, reklam, gerçek kişi veya öğrenme eğrisi eklenmez. Aşağıdaki süreler bir turda aktif savaş saniyesidir.

| Model | Mod ve son durum | Yakalama / saniye | Son dalga / boss | Kusursuz yakalama / karşılık |
| --- | --- | ---: | ---: | ---: |
| Erken kaybeden | Classic, yenilgi | 1 / 7 | 1 / 0 | 0 / 0 |
| Yeni başlayan | Classic, yenilgi | 5 / 23 | 2 / 0 | 1 / 0 |
| Ortalama | Classic, yenilgi | 18 / 68 | 3 / 0 | 4 / 2 |
| Deneyimli | Classic, zafer | 50 / 111 | 5 / 1 | 12 / 7 |
| Uzun Endless | Sonsuz, tur sonu | 150 / 300 | 15 / 2 | 18 / 10 |
| Ağır Yağmur uzmanı | Aynı mücadelede zafer | 8 / 25 | 1 / 0 | 2 / 2 |

Her hücre **bakiye / tek başına karşılanabilen fiyatlı görünüm sayısı** verir. Hangi içeriklerin erişilebilir olduğunu bulmak için fiyat tablosunu yukarıdan o sayıya kadar okuyabilirsiniz. Tam kimlikler, başarı sayısı ve koşulla açılan eşyalar her kontrol noktasında ayrıca saklanır. [Simülasyon sonuçları](media/phase4/economy.json) · [Model girdileri](../tests/economy_sim.gd)

| Model | 1 tur | 5 tur | 10 tur | 20 tur | 50 tur |
| --- | ---: | ---: | ---: | ---: | ---: |
| Erken kaybeden | 4 / 0 | 20 / 3 | 40 / 5 | 80 / 8 | 206 / 11 |
| Yeni başlayan | 9 / 0 | 37 / 5 | 72 / 8 | 146 / 11 | 362 / 11 |
| Ortalama | 17 / 2 | 69 / 8 | 129 / 11 | 249 / 11 | 615 / 11 |
| Deneyimli | 46 / 6 | 154 / 11 | 284 / 11 | 544 / 11 | 1330 / 11 |
| Uzun Endless | 62 / 7 | 206 / 11 | 386 / 11 | 746 / 11 | 1832 / 11 |
| Ağır Yağmur uzmanı | 26 / 3 | 54 / 7 | 84 / 8 | 144 / 11 | 330 / 11 |

Ortalama model 20. turda on bir ürünün her birini ayrı ayrı karşılar. Cüzdanındaki 249 kristal, 556 kristallik koleksiyonun tamamına yetmez. Tekrarlanan deneyimli Classic turunda temel kazanç 26 / 111 sn, beş dakikalık Sonsuz modelinde 36 / 300 sn’dir. Bu iki model için saatteki temel ödül sırasıyla yaklaşık 843 ve 432 kristaldir. Gerçek oturum uzunluğu, menü ve güç seçimleri bu hesabı değiştirebilir.

## Başarı ödülleri

Başarılar profil başına bir defa ödenir. İlerleme, oyun sonunda gerçek tur sayaçlarından veya doğrulanmış Hangar işleminden güncellenir. Öğreticiyi tamamlama ayrı bir oyun olayıdır.

| Başarı | Oyuncunun yapacağı eylem | Tek seferlik ödül |
| --- | --- | --- |
| İlk nöbet | Turlar boyunca beş mermi yakala. | Titan |
| Sabit el | Bir turda on kusursuz yakalama yap. | Phantom |
| Dolu hazneler | Üç farklı turda hazneyi doldur. | Accumulator |
| Geldiği yere | İlk geri salvonu isabet ettir. | +2 kristal |
| İlk yörünge | Klasik öğreticiyi tamamla. | Boss Serisi’ne erişim |
| Ritim | On eylemlik kombo yap. | +3 kristal |
| Kesintisiz | Yirmi eylemlik kombo yap. | +4 kristal |
| Çifte imha | Tek salvoyla iki düşmanı yok et. | +4 kristal |
| Tam zamanında | Bir turda üç kusursuz karşılık isabet ettir. | +3 kristal |
| Prizma ustası | Toplam sekiz prizma mermisi yakala. | +4 kristal |
| Ağır yük | Toplam on iki ağır mermi yakala. | +4 kristal |
| Kuşatma kırıcı | Bir boss’u yen. | +5 kristal |
| İki imza | Hem Muhafız’ı hem Mimar’ı yen. | Kutup Sıfırı |
| Çekirdek sağlam | Bir turu zaferle bitir. | +3 kristal |
| Sürenin ötesi | Sonsuz modda yakalama yaparak iki dakika dayan. | +5 kristal |
| Geçit | Boss Serisi’ndeki iki dövüşü bitir. | +6 kristal |
| Deneme uçuşu | İlk mücadeleni tamamla. | +3 kristal |
| Saha uzmanı | Dört farklı mücadeleyi tamamla. | Kutup Kanatları |
| Tam devre | Sekiz mücadelenin hepsini tamamla. | +10 kristal |
| Kapalı devre | Füzyon ve Kapasitör birlikte kuşanılmışken kazan. | +6 kristal |
| Kişisel dokunuş | Kristalle üç kozmetik aç. | +3 kristal |
| Uçuş günlüğü | 25 anlamlı tur tamamla. | +6 kristal |
| Hasarsız | Boss bulunan bir turu hasar almadan kazan. | +5 kristal |
| Hedefin ötesi | Bir mücadelede ustalık hedefini gerçekleştir. | +4 kristal |

## Kayıt ve olası isteğe bağlı bonus

Her gerçek tur yeni bir 128 bit kimlikle başlar. Sonuç işlemi açık kimliği tüketir, bakiyeyi, rekoru, başarıları ve açılanları aynı profil sürümüne yazar. Geri yüklenen eski profil kendi doğrulanabilir geçmiş hedeflerini ve bağlı ekipmanını alır. Başlangıç kristali sıfır kalır. Yerel test ve geliştirici önizlemesi bellek profilleri kullanır.

Üretim sürümünde ödüllü reklam sağlayıcısı ve reklam düğmesi bulunmaz. Gelecekte oyuncunun kabul ettiği ve sağlayıcının doğruladığı tek bir işlem, son tamamlanan turun temel tutarına en fazla **min(temel tutar, 4)** ekleyebilir. Temel tutarı sıfır olan sonuç ek ödeme alamaz. Reklamın gelecekte iptal edilmesi veya çevrimdışı kalınması, zaten kaydedilmiş tur ödülünü etkilemez. Otomatik test doğrulayıcısı yinelenen işlem kimliğini ve aynı turun ikinci bonusunu reddeder.

En yüksek varsayımsal artış 4 kristaldir. Yalnız temel kazanç karşılaştırıldığında 4 → 8 ile %100, 26 → 30 ile %15,4, 36 → 40 ile %11,1 artış anlamına gelir. Ekonomi tabloları bu bonusu kullanmaz. İlk kozmetiğin ulaşılabilirliği, koleksiyonun tamamlanma temposu ve oyuncunun kayıp sonrası ilerlemeyi anlayabilmesi [oyuncu testi protokolündeki](PLAYER_TEST_PROTOCOL.md) gözlemlerle sınanacaktır.
