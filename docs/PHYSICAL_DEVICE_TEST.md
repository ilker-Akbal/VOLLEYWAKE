# Fiziksel Android saha testi

27 Kasım 2026 kontrolünde ADB listesinde fiziksel telefon yoktu. Saha oturumlarının sayısı sıfır. Aşağıdaki ölçümler cihaz sahibinin kurulum ve test iznini aldıktan sonra yapılır. Testçi kendi telefonundaki mevcut uygulamayı veya profilini kaldırmadan önce veri sahipliğini kontrol eder. Sürüm imzaları uyuşmazsa ayrı test telefonu kullanılır.

## Oturum kaydı

| Cihaz sınıfı | Kaydedilecek koşullar |
| --- | --- |
| Giriş seviyesi, 3–4 GB RAM | En eski desteklenen API 24 veya bulunabilen en yakın sürüm, GPU modeli ve sürücüsü, 720p, Low/30 ve Standard/60 |
| Orta segment | Gerçek 1080p, Standard/60, çentik veya kamera deliği, iki navigasyon düzeni |
| Yüksek yenilemeli | Aktif panel modu 120 Hz veya üzeri, High/Auto ve destek görünürse 120, sonra aynı seed ile 60 |
| Tablet veya yoğun piksel ekranı | Dikey 1440p/tablet, yazı ve görüntü ölçeği, büyük parmak hedefleri ve iki dil |
| 16 KiB fiziksel cihaz | OS sürümü, ABI ve gerçek page size, çevrimdışı APK ile demo APK arasında aynı kontrol dizisi |

Modeli, Android sürümünü, çözünürlüğü, mantıksal yoğunluğu, panel ayarını, kalite tercihini, pil yüzdesini ve oda sıcaklığını yazın. Her koşulu aynı parlaklıkla ve benzer başlangıç sıcaklığında tekrarlayın. Termal kısıtlamayı değerlendirmek için ısınmış son beş dakikayı ayrıca inceleyin. Cihaz reklam kimliği, seri numarası ve kişisel bildirimleri saha raporuna koymayın.

## Kurulum ve örnekleme

PowerShell’i depo kökünde açın. Aşağıdaki kurulum yalnız izin verilmiş test telefonu içindir. `-Performance` mevcut uygulamada salt okunur ölçüm başlatır.

```powershell
adb devices -l
$cihaz = Read-Host 'Yetkilendirilmiş cihazın ADB adı'
.\tools\AndroidQA.ps1 -Serial $cihaz -Verify -Install -Launch
.\tools\AndroidQA.ps1 -Serial $cihaz -Performance -DurationSeconds 1500 -IntervalSeconds 15 -OutputDir build/release/1.0.0/qa/field/standard60
adb -s $cihaz shell getconf PAGE_SIZE
```

1. Soğuk süreçten üç açılış yapın. `adb shell am start -W` TotalTime değerlerini, ilk görünen menüyü ve ilk dokunmanın ne zaman kabul edildiğini ayrı kaydedin. Birincil pakette uçuş modunda ilk beş saniyeyi tekrarlayın.
2. Öğreticide kuzeyden gelen mermiyi tutun, hedefi izleyip bırakın. Hızlı bas/bırak, uzun basış, tam ters yöne dönme, daire, merkez ölü alanı ve diğer iki parmağı deneyin. Sistem hareketi, çağrı/bildirim, kilit ekranı, ana ekran, duraklatma ve güç seçimi dönüşünde sahipsiz bırakmanın ateş etmediğini gözleyin.
3. Aynı elde 20–30 dakika Classic, yoğun savaş, iki boss ve ileri Endless oynayın. Dokunurken çekirdek, tehdit yönü, mühimmat, seçimler ve sonuç okunabilir mi kaydedin. Hoparlör, kulaklık, titreşim, azaltılmış hareket, iki dil, Hangar ve sonuçtan tekrar başlatmayı deneyin.
4. Fiziksel gecikme için mümkünse dokunmayı ve ilk anlamlı ekran değişimini dışarıdan aynı yüksek hızlı kamera çekiminde görün. Kamera FPS’ini ve en az 20 olayın kare farkını saklayın. Kamera yoksa touch-to-display satırına “ölçülmedi” yazın.
5. Reklam testi için ayrı demo APK’yı imzası uyumlu QA telefonda kullanın. İlk doğal uygun sonuçtan önce reklam yüklenmemeli. Teklifi reddedin. Sonraki uygun sonuçta seçin, erken kapatmayı deneyin, earned/dismiss sırasını, cüzdanı, yeniden oynamayı ve yeniden açmayı kaydedin. İnterneti kesip temel oyunu tekrarlayın. Sıklık sınırını koruyun.
6. Yakalama sırasında çentik ve gezinme alanı ile temasları, Ayarlar, Hangar sekmeleri ve geri düğmesini gerçek başparmakla değerlendirin. Mantıksal hedefi piksel genişliği × 160 / Android yoğunluğu ile hesaplayın. Tasarım hedefi 48 dp’dir. [Android erişilebilirlik](https://developer.android.com/guide/topics/ui/accessibility/apps)
7. Oturum kapanışında kristal, satın alma, seçili görünüm, kalite, FPS ve tamamlanan başarıları yeniden açıp karşılaştırın. Cihaz sahibinin onayıyla yalnız ilgili oturum dosyasını alın. Otomatik rotaları insan oturumu grubuna eklemeyin.

`samples.json` süreç PSS, termal durum, bildirilen pil sıcaklığı ve erişilebilen oyun SurfaceView sunum zamanlarını içerir. Eksik OEM sayacı null kalır. SurfaceFlinger pencereleri son sunulan karelerdir ve örtüşebilir. Godot callback aralığı, GPU zamanlayıcısı, Android UI gfxinfo ve fiziksel dokunma gecikmesi farklı ölçümlerdir. Perfetto desteklenen cihazda FrameTimeline ile uzun takılmanın CPU, GPU ve SurfaceFlinger dilimlerini eşlemek için kullanılabilir. [Android FrameTimeline](https://perfetto.dev/docs/data-sources/frametimeline)
