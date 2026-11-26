# Apple cihaz çekim dosyası

26 Kasım 2026. Bu klasördeki sekiz SVG düzenleme şablonudur. İkon master’ı marka dosyalarındadır. App Store için kullanılabilecek gerçek iPhone/iPad ekran görüntüsü veya App Preview henüz yok. Windows ve Android çekimleri kendi platformlarıyla etiketlenir.

## Çekilecek portre sınıfları

| Cihaz / kullanım | Hazır tuval | Nasıl kullanılacak |
| --- | --- | --- |
| iPhone, Dynamic Island orta | 1206 × 2622 | Apple’ın gereksinim özetindeki temel telefon sınıfı. Diğer kabul edilen seçenek 1179 × 2556. |
| iPhone, Dynamic Island büyük | 1320 × 2868 | Büyük yerleşimde oyuncunun gördüğü alanı tekrar çekin. Diğer kabul edilen portreler 1260 × 2736 ve 1290 × 2796. |
| iPhone, Face ID büyük | 1284 × 2778 | Büyük Dynamic Island seti sunulmuyorsa Apple’ın tablosundaki büyük Face ID karşılığı. 1242 × 2688 de kabul edilir. |
| iPad, 13 inç | 2064 × 2752 veya 2048 × 2732 | iPad hedefi varsa temel tablet sınıfı. Kullandığınız cihazın gerçek boyutunu seçin. |
| iPad, 11 inç | 1668 × 2420 | Düzen 13 inçten farklı görünüyorsa bu tablette ayrı çekin. |
| iPhone Duo dış / iç | 1398 × 2034 / 2007 × 2853 | İleri tarih hazırlığı. Apple, iOS 27.1 SDK veya üstünü kullanan uygulamalar için Nisan 2027’de başlayacak koşulu listeliyor. Destek ve cihaz üzerindeki düzen doğrulanacaktır. |

Her hedef boyut ve dil için 1–10 JPEG/JPG veya PNG, alfa ve saydamlık içermeyen çıktı kullanılır. Apple’ın gereksinim özeti orta Dynamic Island ve iPad hedeflerinde 13 inç sınıfını sayar. Ayrıntılı tabloda ayrıca büyük ekran yedekleri bulunur. Yükleme günü Connect’te oluşan cihaz yuvalarını gerçek hedeflerle karşılaştırın. [Apple ekran görüntüsü boyutları](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/)

## Görüntüyü yerleştirme

1. Yayına aday aynı iOS derlemesini TestFlight veya imzalı yerel kurulumla fiziksel cihaza yükleyin. Dil, build numarası, cihaz modeli, yön, kaynak dosyanın çözünürlüğü ve çekimin hangi oyun anına ait olduğunu yerel çekim kaydına yazın. Kişisel bildirimleri kapatın.
2. İlgili SVG’yi vektör düzenleyicide açın. Yerel ekran görüntüsünü `capture-slot` grubuna alın ve yer tutucuyla aynı konum ve ölçülere yerleştirin. En-boy oranını koruyun. Gerçek oyun görüntüsündeki HUD ve mod adları okunur kalsın.
3. `headline` metnini dile ve çekime göre düzenleyin. `CAPTURE LAYOUT` ibaresini silin. Ekranı kaplayan yalın bir kare için `editorial-caption` grubunu gizleyip gerçek görüntüyü tam tuvale yerleştirin. Üretim kılavuzunun tamamını (`production-guides`) kaldırıp RGB PNG dışa aktarın. Şablon fontu sistem yazısıdır. Mağaza başlığı için proje lisanslı yazı tipini kullanın.
4. Görüntüyü gerçek piksel boyutunda ve 160 piksel genişlikte inceleyin. Kesilmiş kalkan yayı, görünmeyen HUD, gerçek görüntünün üzerinden geçen açıklama veya kılavuz kalmamalı. Gerçek cihaz kaynağı ve final dosyanın karmasını eşleyin. Şablonlar `python -B tools/marketing/apple_templates.py` ile yeniden üretilebilir.

## Gerçek iOS çekim listesi

| Sıra | Yakalanacak an | Başlık EN / TR | Görünmesi gereken ayrıntı |
| --- | --- | --- | --- |
| 1 | İlk düşman mermisi kalkan yayıyla kesişirken | Catch their attacks / Saldırılarını yakala | Gelen tehdidin yönü, kalkan yayı ve çekirdek birlikte. |
| 2 | Aynı salvolardan birinin gemiye dönüp isabet ettiği an | Send them back / Geri gönder | Kalkan ile hedef arasındaki altın iz ve gemi. |
| 3 | Gerçek turda teklif edilen iki gücün seçimi veya birlikte tetiklenmesi | Combine your powers / Güçlerini birleştir | Teklif veya sonuç okunur. Görünen kombinasyon turda gerçekten elde edilmiş olmalı. |
| 4 | Boss Serisi’nde Mimar’ın atış düzenine karşılık | Face the Architect / Mimar’a karşı koy | Boss göstergesi, çıkış ve tehlike uyarısı. |
| 5 | Kazanılmış kristalle açılmış gerçek görünümün Hangar önizlemesi | Make it yours / Tarzını seç | Çekirdek, kalkan veya izin gerçekten seçili durumu. |
| 6 | Mod seçimi ve ilgili güçlüklerin görünümü | Choose your run / Modunu seç | Klasik, Sonsuz, Boss Serisi ve Mücadeleler arayüzü. |

EN ve TR karelerini oyun dilini gerçekten değiştirerek çekin. iPad’de ölçüleri değiştirilmiş telefon görseli yerine gerçek iPad yerleşimini alın. Mağaza öncesi ürün sayfasının ilk üç görselini cihazda sessiz ve küçük boyutta değerlendirin. [Apple ürün sayfası](https://developer.apple.com/app-store/product-page/)

## 24 saniyelik App Preview çekim planı

| Zaman | Görüntü ve kurgu | Ses ve EN / TR kısa yazı |
| --- | --- | --- |
| 0–3 sn | İlk karede mermi geliyor. Kesmeden kalkan temasını ve depolanan enerjiyi göster. | Oyundaki yakalama sesi. Catch / Yakala |
| 3–7 sn | Aynı atış dizisinde kalkanı çevir, bırak ve isabeti göster. Yaklaşık 5. saniyede iki yönün de okunabildiği poster karesi seç. | Gerçek bırakma ve isabet. Aim. Return. / Nişan al. Geri gönder. |
| 7–11 sn | Kısa gerçek seçim ekranından seçilen gücün ilk görünen etkisine geç. | Oyunun seçim sesi. Chain / Zincir |
| 11–16 sn | İki hedefi birbirine bağlayan gerçek karşı atış ve etkisinin sonu. | Müzik ve vuruşlar kaynaktan. Ek yazı gerekmez. |
| 16–21 sn | Mimar uyarısını, karşılık gelen atışı ve çekirdeğin durumunu aynı dövüşte göster. | Face the Architect / Mimar’a karşı koy |
| 21–24 sn | Son isabeti ve doğal tur arayüzünü göster. Ekran kararmadan bitir. | Gerçek ses kuyruğu. Logo girişi veya indirme düğmesi kullanma. |

Görüntüyü gerçek iPhone ve destekleniyorsa ayrı iPad capture’dan kurun. Gerçek oyun sesini koruyun. Hedef süre 24 saniye. Apple 15–30 saniye, en çok 500 MB, H.264 ya da ProRes 422 HQ ve en çok 30 FPS kabul eder. Bu plan H.264 progressive, High Profile Level 4.0’a kadar, yaklaşık 10–12 Mbps, stereo AAC 256 kbps ve 44,1 veya 48 kHz kullanır. Büyük ve orta çentikli iPhone görüntülerinde kabul edilen portre video ölçüsü 886 × 1920, 13 inç iPad’de 1200 × 1600’dür. İlgili cihaz sınıfına uygun ölçüde teslim edin, görüntüyü esnetmeyin. Her yerelleştirme ve cihaz boyutu için en çok üç önizleme kullanılabilir. Başlıkları oyunun alanına uygun yerleştirin. [Apple App Preview özellikleri](https://developer.apple.com/help/app-store-connect/reference/app-information/app-preview-specifications/) · [Apple çekim ve kurgu rehberi](https://developer.apple.com/app-store/app-previews/)
