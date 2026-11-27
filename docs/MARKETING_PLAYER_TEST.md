# İlk 24 oyuncu ve fiziksel Android saha planı

Bu plan hazırlandığında kayıtlı saha katılımcısı, insan oturumu ve fiziksel Android ölçümü **0** idi. Daha sonra bir oyuncunun 0.9.0’da bildirdiği kendiliğinden ilerleme sorunu ve buna yönelik 0.9.1 doğrulaması [kontrol raporunda](PHASE_09_CONTROL_UPDATE.md) yer alıyor. D1, D3 ve D7 geri dönüşü **ölçülemedi**. Hedef 24 ayrı gönüllüdür. 20’den az ayrı kişiyle yapılan buluşma ön prova olarak kaydedilir. Aynı kişinin ikinci turu, ikinci dili veya sonraki gün yeniden gelmesi katılımcı sayısını artırmaz.

## Örneklem ve düzen

- EN ve TR için 12’şer yetişkin gönüllü hedefleyin. Her dilde altı düzenli arcade oyuncusu ve altı zaman zaman kısa mobil oyun oynayan kişi çağırın. Yetişkinlerle sınırlı araştırma seçimi mağazada beyan edilecek hedef yaş grubunu belirlemez. Sonuçları davet edilen bu kitle için yorumlayın.
- Testi aynı kişi yalnız bir kez başlatsın. Üç ikon **A/B/C**, video yaklaşımları **M/T/B** olsun. M için `their-ammo`, T için `chain-reaction`, B için `boss-counter` kullanın. Altı olası sırayı her dilde ikişer kez dolaştırın. Her altılı blokta video sırasını ikon sırasından bir satır kaydırın. İlk sunulan varlık ve dil kayıt formunda yer alsın.
- Aynı oturumda ilk afiş ve ilk videonun tek başına ne öğrettiğini ayırmak için katılımcıların yarısı önce mağaza görselini, yarısı önce ilk kısa videoyu görsün. İlk uyaranın yanıtını kaydettikten sonra ikinciyi gösterin. İlk izlenim analizinin paydasını her uyaran için ayrı tutun.
- İlk görselde altı materyalin tümünü saydırmayın. İlk afişi telefon genişliğinde 3 saniye gösterip kaldırın. Videonun ilk 3 saniyesini ses kapalı gösterin, sonrasında isteyen tamamını izlesin. İkinci dil, alternatif marka ve sloganlar ilk yanıttan sonra gösterilir.
- Kapalı ortamda aynı reklamsız 0.6.0 araştırma paketini ve aynı başlangıç profilini kullanın. Gerçek kullanıcı profilini koruyan yerel oyuncu testi modunu açın. Test aracı yardım verirse hangi adımda ne söylediğini işaretlesin. [Oturum ve CSV protokolü](PLAYER_TEST_PROTOCOL.md)

## Moderatörün akışı

| Aşama | English prompt | Türkçe istem | Gözlem |
| --- | --- | --- | --- |
| İlk görüntü | “What do you think the player does?” | “Sence oyuncu ne yapıyor?” | İlk cevabı olduğu gibi kaydedin. İzleyici, gelen atışı kalkanla alma ve hedefe geri gönderme eylemlerinin ikisini yardımsız söylediyse “tam”, birini söylediyse “kısmi” olarak işaretleyin. |
| Kısa video | “What changes hands here? How did that happen?” | “Burada el değiştiren şey ne? Bu nasıl oldu?” | Kendi atışını ürettiği, kaçtığı veya otomatik ateş ettiği yorumlarını ayrı yazın. |
| İkon, başlık, sıra | “Which one would you open or rewatch first? You can skip all of them.” | “Önce hangisini açmak ya da yeniden izlemek istersin? Hepsini geçebilirsin.” | İlk tıklamayı ve nedeni ayrı alanlara yazın. Ardından hangi ismi hatırladığını sorup harflerini düzeltmeden kaydedin. |
| Deneme kararı | “There is a playable build here. Would you like to try it, or finish here?” | “Oynanabilir sürüm burada. Denemek mi istersin, burada bitirmek mi?” | Evet beyanı, cihazı alıp oyunu gerçekten başlatması ve vazgeçmesi üç ayrı sonuçtur. |
| Öğretici | “Start when you are ready. Tell me if you want help.” | “Hazır olduğunda başla. Yardım istersen söyle.” | İlk yakalama, ilk karşı isabet, tamamlanma, yardım, gönüllü çıkış veya teknik kesinti. |
| İlk doğal sonuç | “Take whatever time you need.” | “Dilediğin kadar zamanın var.” | Yeniden başlatma talebi vermeden sonuç ekranı sonrası ilk seçimi gözleyin. Tekrar’a dokunup yeni turun başlamasını bekleyin. |
| Hangar ve modlar | “What, if anything, would you like to work towards? Which mode would you choose?” | “Varsa, ulaşmak istediğin bir hedef ne olurdu? Hangi modu seçerdin?” | Kendiliğinden Hangar açma, gösterildikten sonra açma, kastettiği ekipman veya görünüm, gerçekten başlatılan mod ve gerekçe ayrı alanlardır. |
| Kapanış | “What matched the footage? What felt different when you played?” | “Hangisi videodaki gibiydi? Oynarken ne farklı geldi?” | Beklenti farkını ilgili klip ve oyun anıyla bağlayın. “Sevdim” yanıtını oynama veya dönüş sayısına yazmayın. |

## Ölçüm ve paydalar

| Ölçü | Pay / payda veya dağılım | Başlangıç |
| --- | --- | --- |
| İlk görüntüde mekanik | İki eylemi yardımsız açıklayan kişi / görseli ilk uyaran olarak gören ve yanıtı alınan kişi. Kısmi, yanlış ve yanıtsız sayısını ayrıca verin. | 0 gözlem |
| Video kancası | İlk 3 saniyeden doğru açıklama / ilgili videoyu ilk uyaran olarak izleyen ve yanıt veren kişi. Varyant başına sayıyı yazın. | 0 gözlem |
| İncelemeyi seçme | Belirli ikonu, ekranı veya videoyu ilk seçen kişi / o karşılaştırma setini gören kişi. “Hiçbiri” paydada kalır. | 0 gözlem |
| Denemek isteme ve başlama | Denemek isteyen / derleme sunulan kişi. Ayrıca gerçekten başlatan / derleme sunulan kişi. Kurulum hatası sayısını verin. | 0/0 |
| Öğretici | İlk öğreticiyi yardım almadan tamamlayan / ilk öğreticiyi başlatan ve yardım durumu bilinen kişi. Vazgeçenler paydada. Eksik teknik oturumları sayın. İlk yakalama ve isabete kadar geçen süre için medyan, aralık ve gözlem sayısı. | 0/0 |
| Gönüllü tekrar | İlk doğal sonucu gördükten sonra istem verilmeden yeni tura başlayan kişi / ilk doğal sonucu gören ve kararını gözleme fırsatı olan kişi. Kapanan ekran veya zaman dolması ayrıca raporlanır. | 0/0 |
| Hangar motivasyonu | Kendiliğinden Hangar’ı açan / menüye dönüp serbest seçim yapabilen kişi. Belirli açılabilir hedefi seçen / Hangar’ı inceleyen kişi. Gerekçe ve gerçekleşen satın alma ayrı. | 0/0 |
| Mod tercihi | Serbest seçimde başlatılan her modun kişi sayısı / o anda en az iki modu açık olan ve seçim fırsatı verilen kişi. Sonradan görevle başlatılan turları saymayın. | 0/0 |
| Oyunla görüntü uyumu | Aynı deneyimi tarif eden / klibi ve oyunu deneyip yanıt veren kişi. Farkı anlatan doğrudan örnek sayısı. | 0/0 |
| D1/D3/D7 | Aşağıdaki gönüllü günlük yöntemiyle her gün ayrı payda. | Ölçülemedi |

Formda ilk gösterim sırası, dil, oyuncu alışkanlığı kategorisi, sonuç ve eksiklik nedeni yeterlidir. 24 kişide bir kişinin toplam oran üzerindeki etkisi yaklaşık 4 yüzde puanıdır. İlk uyaran ve dil alt grupları daha küçüktür. İkon veya video kazananını bu planla ilan etmeyin.

## Takip ve veri silme

1. Katılımcı oyunu CSV kaydı olmadan da deneyebilir. Araştırma kaydı, cihazdan CSV kopyalama ve sonraki gün günlüğü için ayrı tercihler alın. Onay verilmeyen alanları boş bırakın. Yerel araştırma modu yalnız cihazdaki dosyaya yazar.
2. Onaylı oturumlarda araştırmacı geçici sıra numarası verir. Kişi adı, hesap, telefon, e-posta, IP, cihaz seri numarası, reklam kimliği, tam doğum tarihi veya ekran videosu almayın. Araştırma sırasında fiziksel davranışı not etmek yeterlidir.
3. D1/D3/D7 için gönüllüye yalnız bu haftalık çalışmada kullanılan rasgele bir kart kodu ve üç yerel tarih verin. Uygulamaya bu kodu yazmayın. Gün 0 ilk gerçek oynama günüdür. Gün 1, 3 ve 7’de kişi kendiliğinden oyunu açıp en az bir tur başlattıysa kartına “oynadım”, açmadıysa “oynamadım” yazar. Hatırlatıcı ile başlatılan tur ayrı işaretlenir. Teslim, önceden kararlaştırılan buluşmada veya katılımcının kendisinin seçtiği onaylı kanalda olur.
4. Her gün için açık “oynadım” / o gün için “oynadım” veya “oynamadım” bildiren kişi oranını yazın. Ayrıca tüm katılanlar için bilinen alt sınır “oynadım” / o günün penceresi kapanan günlük gönüllüleridir. Eksik bildirim, oynamama anlamına gelmez. Pencere henüz kapanmadıysa beklemede işaretleyin. Bu sonuç katılımcı beyanıdır. CSV oturum anahtarı her açılışta değişir ve D1/D3/D7 bağlamak için kullanılamaz.
5. Kod kartıyla geri çekilmek isteyenin ilgili notlarını ve kopyalanan CSV’sini silin. İlk davette saklama süresini bildirin. Önerilen çalışma takviminde son takipten sonraki 30. günde ham dosyalar ile kod eşlemesini silin. Yalnız kişi belli etmeyen toplamlar ve sayıların paydaları kalır. Katılımcı kartını istediği zaman yok edebilir.

## Fiziksel telefon matrisi

Her satırda telefon sahibinden cihaz kurulumu ve ölçüm izni alın. Bir sınıf için en az bir gerçek cihaz ve mümkünse ikinci model hedeflenir. 24 oyuncunun tümünün teknik termal test yapması gerekmez.

| Sınıf | Koşul | İşlem ve kaydedilecek ölçüm | Durum |
| --- | --- | --- | --- |
| Giriş | Gerçek 3–4 GB RAM, 720p civarı panel, ölçülen Android/GPU sürümü | Aynı seed ile Düşük/30 ve Standart/60. Üç soğuk açılış, öğretici, iki yoğun savaş ve 20–30 dk Endless. İlk/son 5 dk sunum p95, PSS, termal durum ve dokunma gözlemi. | Fiziksel cihaz doğrulanmadı |
| Orta | 1080p, yaygın GPU sürücüsü, çentik veya kamera deliği | Standart/60, yoğun Classic ve boss, iki gezinme modu. İlk ve ısınmış p95, arka plan dönüşü, ses, titreşim, tek parmakla HUD görünürlüğü ve yeniden açılan profil. | Fiziksel cihaz doğrulanmadı |
| Yüksek yenileme | Aktif paneli en az 119 Hz bildiren telefon | Aynı seed, örtüşen iki savaş penceresi. Standart/60, Yüksek/Auto ve seçenek görünüyorsa 120. Panel modu, çözünürlük, p50/p95/p99, ısınmış son 5 dk ve güç durumu. | Fiziksel cihaz doğrulanmadı |

Teknik darboğazın sırası gerçek telefonlarda aynı sahneler gözlendikten sonra belirlenir. Faz 6’daki 16 KiB release emülatör savaş ortalamaları 39,38–49,04 FPS aralığındaydı. Fiziksel GPU, uzun süreli termal kısıtlama ve parmaktan fotona gecikme henüz ölçülmedi. Godot callback aralığı ve SurfaceFlinger sunum zamanını ayrı etiketleyin. Fiziksel gecikme için hızlı kamera ve en az 20 tekrarı saha protokolü tarif eder. [Faz 6 ölçümleri](PERFORMANCE_REPORT.md) · [Cihaz komutları](PHYSICAL_DEVICE_TEST.md)
