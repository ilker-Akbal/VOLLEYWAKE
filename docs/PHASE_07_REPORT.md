# GeriGonder · Faz 7 marka ve lansman teslimi

**26 Kasım 2026.** VOLLEYWAKE geçici ticari tasarım adayıdır. Pazarlama çalışması, kabul edilen `bf37443` commit’inden açılan `phase-7-marketing` yerel dalında yürütüldü. Oyunun sürümü 0.6.0, Android paket kimliği `com.gerigonder.arcade`. Mevcut kabul edilmiş APK kullanıldı. Kişisel kayıt yolu ve oyun kuralları korunuyor. Mağaza yayını, web yayını, domain alımı, hesap açılışı, sosyal paylaşım ve harcama yapılmadı.

[Üç ikon](../marketing/icons/concepts.png) · [Altı Türkçe mağaza görseli](../marketing/store/google/tr-overview.jpg) · [Altı İngilizce mağaza görseli](../marketing/store/google/en-overview.jpg) · [Türkçe ana fragman](../marketing/trailers/tr/gameplay-trailer.mp4) · [Çevrimdışı geliştirici sitesi](../marketing/website/tr/index.html) · [Karşılaştırma sayfası](../marketing/preview/index.html)

## Ticari isim ve görsel kimlik

17 isim Google Play, ABD App Store, Steam ve itch.io başlıklarında incelendi. Aday alan adlarının RDAP sonuçları, sosyal adres adayları, dil ve telaffuz riskleri kaydedildi. Aynı yazılan bir itch.io oyunu bulunduğu için REBOUND CORE geri plana alındı. VOLLEYWAKE önerisinin güçlü yanı, düşmandan alınan salvoyu ve geride bıraktığı izi tek sözcükte birleştirmesi. “Volley” bazı aramalarda voleybol sonuçlarına da götürüyor. ABD ve Avustralya sicil sonuçları kaydedildi. WIPO’da insan doğrulaması, TMview’de yüklenmeyen sorgu ekranı tamamlanmış sicil taramasını sınırladı. Ticari kullanım kararı yayıncıya aittir. [17 aday, yakın eşleşmeler ve kaynaklar](BRAND_RESEARCH.md) · [Sorgu kayıtları](media/phase7/name-screen.json)

| Sıra | İsim | Tasarım yönü |
| --- | --- | --- |
| 1 | **VOLLEYWAKE** | Turkuaz kalkanın açık kısmından çıkan altın karşı atış. “Their ammo. Your weapon.” |
| 2 | **PARRYWAKE** | Kısa temas anında karşı karşıya gelen iki yay. “Catch the instant. Return the shot.” |
| 3 | **ARC REPRISE** | İkinci geçişi daha küçük bir yörünge. “Every shot earns an encore.” REPRISE kökü mevcut kayıtlarla daha fazla örtüşüyor. |

Üç logo ve üç ikon özgün vektörlerden üretildi. Seçili örnek Yakalama Kalkanı. Ters Salvo ve İz Çekirdeği 32–192 px’te aynı zeminde karşılaştırılabilir. Şeffaf, koyu, açık, tek renk, sembol ve kelime işareti sürümleri, 1024 master, Android adaptive/monochrome katmanları, Play 512 ve iOS master teslim edildi. İkon ve logolar uygulamanın içindeki mevcut simgenin yerini almadı. [Logo panosu](../marketing/brand/concepts.png) · [Kaynaklar, palet ve lisanslar](../marketing/brand/README.md)

## Gerçek oynanış ve video

Altı ayrı kontrollü çekim, kurguya düşman ateşi ve oyuncunun karşılığıyla girer. İlk kayıtlı savaş olayı filmlerin başından 0,18–0,98 saniye sonra gerçekleşti. Pilot normal kalkan komutları kullanır. Her çekimde sunulan güçlerden seçim yapıldı. Oyuna düşman, mühimmat veya hasar eklenmedi. Her dilde aynı tohumlar, aynı seçimler ve çekilen sekiz saniye boyunca aynı olay sırası doğrulandı. Profiller bellekteydi. Kaynak görüntü 1080 × 1920 Godot yüzeyi, ses aynı çalıştırmanın oyun müziği ve efekt miksidir. [Çekim tarifi ve komutlar](../marketing/trailers/README.md) · [Olay ve seçim kayıtları](media/phase7/capture-events.json)

| Kısa film | Türkçe | İngilizce |
| --- | --- | --- |
| Düşman ateşini geri çevirme | [İzle](../marketing/social/tr/their-ammo.mp4) | [Watch](../marketing/social/en/their-ammo.mp4) |
| Kusursuz yakalama | [İzle](../marketing/social/tr/perfect-catch.mp4) | [Watch](../marketing/social/en/perfect-catch.mp4) |
| Kusursuz karşılık | [İzle](../marketing/social/tr/perfect-return.mp4) | [Watch](../marketing/social/en/perfect-return.mp4) |
| Zincirleme imha | [İzle](../marketing/social/tr/chain-reaction.mp4) | [Watch](../marketing/social/en/chain-reaction.mp4) |
| Füzyon, Bölünme ve Yankı | [İzle](../marketing/social/tr/power-combo.mp4) | [Watch](../marketing/social/en/power-combo.mp4) |
| Muhafız’a karşı saldırı | [İzle](../marketing/social/tr/boss-counter.mp4) | [Watch](../marketing/social/en/boss-counter.mp4) |

Her kısa film 8 saniye, ana fragman 27 saniye. İki arayüz dili ve tanıtım yazılı/yazısız sürümler toplam 24 kısa film ve 4 fragman oluşturdu. H.264 yuv420p 30 FPS ve AAC stereo 48 kHz doğrulandı. 28 master ile iki 720 × 1280 web kopyası baştan sona çözüldü. İki YouTube önizleme kaynağının yazısız master’larla karmaları eşleşti. Ses RMS değerleri −25,31 ile −24,60 dBFS arasında, en yüksek ölçülen tepe −5,85 dBFS. Ayrı araç testinde 30 ve 60 FPS kaydında aynı 120 fizik adımı ve aynı olaylar görüldü. [Ana fragman EN](../marketing/trailers/en/gameplay-trailer.mp4) · [Yazısız Türkçe fragman](../marketing/trailers/clean-tr/gameplay-trailer.mp4) · [Codec ve ses doğrulaması](media/phase7/video-checks.json) · [Kare hızı deneyi](media/phase7/capture-rates.json)

## Mağazalar ve cihaz kanıtı

Google Play için yerelleştirilmiş 1024 × 500 feature graphic, yazısız görsel, 512 × 512 ikon ve her dilde telefon/7 inç/10 inç sınıfı için altışar dikey görsel hazır. Toplam 36 mağaza PNG’si üretildi. Telefonlarda kısa başlık, tabletlerde oyunun kendi arayüzü bulunur. Başlıklı tablet denemeleri ayrıca saklanır. 36 temiz motor görüntüsü ve savaşın altı HUD’suz karesi de teslim edildi. Ölçüler, alfa durumu, dosya sınırları ve kompozisyonun oyun içeren kısmı kaynak karelerle karşılaştırıldı. [Temiz çekimler ve eşleştirme](../marketing/screenshots/README.md) · [İngilizce feature graphic](../marketing/store/feature/en.png) · [Türkçe feature graphic](../marketing/store/feature/tr.png)

Ayrıca dağıtılmış Faz 6 reklamsız APK’sı özel bir Android 16 emülatörüne kuruldu. Kurulu APK’nın SHA-256 değeri teslimle eşleşti. Gerçek Android dokunma girdileriyle öğretici, Classic savaşı, Hangar ve mod seçimi açıldı. Telefon 1080 × 2400 / 320 dpi, tablet 1600 × 2560 / 240 dpi. Yedi ham RGB PNG alındı. Sistem gerçek 16.384 bayt sayfa boyutu bildirdi. Fiziksel cihaz tarafında yeni bir bulgu yok. [Android kareleri ve kaynak kaydı](../marketing/screenshots/android-reference/README.md)

App Store için EN/TR metinler, iOS ikon master’ı, sekiz iPhone/iPad şablonu, altı sahnelik cihaz çekim listesi ve 24 saniyelik App Preview storyboard’u hazır. Nihai görüntüler, ses ve App Preview iOS’un fiziksel cihazda çalışan sürümünden alınacak. Google kısa açıklamalar EN 60, TR 56 karakter. Apple anahtar kelimeleri 100 UTF-8 bayt sınırında EN 79, TR 92 bayt. `--ready` denetimi, iki dilin henüz yayımlanmamış destek ve gizlilik URL’leri tamamlanıncaya kadar başarısız olur. [EN ilanı](STORE_LISTING_EN.md) · [TR ilanı](STORE_LISTING_TR.md) · [Apple şablonları ve çekim sırası](../marketing/store/apple/README.md)

## Geliştirici sitesi, mahremiyet ve basın

Yayıma hazırlanmış statik kaynakta iki dilde ana sayfa, fragman, altı görsel, mağaza durumu, SSS, destek ve gizlilik bulunur. Destek şablonu ve basın kiti indirmeleri gerçek yerel dosyalara gider. Alan adı ve yayıncı adresi kesinleşince kalıcı destek ve politika yolları gerçek mağaza alanlarına girilecek. Tarayıcıda 320, 390, 768 ve 1440 px genişliklerde her iki dil çevrimdışı denendi. Videolar oynadı, galeri klavyeyle kapatıldı ve 131 yerel bağlantı/kaynak doğrulandı. Yerel karşılaştırma sayfası alternatif adı, 32–192 px ikonları, mağaza sırasını, altı filmi ve iki dili gösterir. Herhangi bir izleyici tercihi veya dönüşüm oranı kaydedilmedi. [Mobil önizleme](media/phase7/website-tr-390.webp) · [Masaüstü önizleme](media/phase7/website-tr-1440.webp) · [Tarayıcı kontrolleri](media/phase7/web-checks.json)

Gizlilik taslakları profil, kristal ve kozmetik bakiyesi, isteğe bağlı yerel araştırma kayıtları, UMP, reklamlı test varyantlarındaki üçüncü taraf işlemesi, tercihleri değiştirme ve silmeyi açıklar. app-ads.txt.example yalnız yorum içerir. Yayıncının AdMob hesabından alınacak gerçek satır ve alan adı doğrulaması beklenir. Basın kiti tanıtım, platform durumu, logo ve ikonlar, feature graphic, oynanış, kullanım ve font lisanslarını içerir. Kit üye listesi izin verilen dosyalardan oluşturuldu. [Türkçe gizlilik taslağı](../marketing/website/tr/privacy/index.html) · [Veri beyan matrisi](STORE_PRIVACY_MATRIX.md) · [Basın kiti tanıtımı](../marketing/presskit/README-TR.md)

## Organik lansman ve oyuncu doğrulaması

30 gün, altı kanal ve 20 hazır çift dilli paylaşım metniyle planlandı. Mekanik merakı, zamanlama becerisi ve zincirleme tatmini ayrı çekimlerle anlatılır. 24 ayrı gönüllünün katılabileceği testte ilk kareden anlama, denemeyi seçme, gerçek gönüllü tekrar, Hangar ilgisi ve mod tercihi ayrı paydalarla ölçülecek. D1/D3/D7 mevcut veride ölçülemedi. Hedef kitle, yayıncı ve destek adresi, nihai isim, ikon yönü ve hangi sürümün gönderileceği için kullanıcı kararı gerekiyor. [30 günlük plan](ORGANIC_MARKETING_PLAN.md) · [Katılımcı ve cihaz testleri](MARKETING_PLAYER_TEST.md)

Gerçek oyuncu oturumu **0**, gelir **0**. Fiziksel düşük, orta ve yüksek yenilemeli Android için ısınma ve sürdürülebilir performans açık. Faz 6’da Standart/60 ayarında emülatör savaşları yaklaşık **39–49 FPS** verdi. Büyük bir oyun veya performans değişikliğinden önce saha ölçümü alınacak. Play hesabı, türüne göre test ve erişim, kalıcı upload key, yaş ve veri beyanları tamamlanacak. Canlı AdMob kapalı. Yayıncı hesabı, birimler, UMP mesajları ve app-ads.txt doğrulaması bekleniyor. Apple tarafında macOS, imzalı iOS arşivi, mahremiyet kontrolleri, gerekiyorsa native reklam köprüsü, fiziksel iPhone ve TestFlight açık. [Yayın hazırlığı ve resmi kaynaklar](RELEASE_READINESS.md) · [Fiziksel Android protokolü](PHYSICAL_DEVICE_TEST.md)

## Yerel dağıtım ve yeniden üretme

Depo kökü `C:\Dev\geri-gonder`. Bütün ZIP dosyaları `C:\Dev\geri-gonder\build\phase-7\distribution\` altında bulunur. HTML dosyaları arşiv açıldıktan sonra çevrimdışı çalışır. Site paketinde kökteki index.html, marka paketinde marketing/preview/index.html açılır.

| Paket | İçerik |
| --- | --- |
| [GeriGonder-Brand-Concepts.zip](../build/phase-7/distribution/GeriGonder-Brand-Concepts.zip) | Logo/ikon kaynakları, ön araştırma ve videolu karşılaştırma sayfası |
| [GeriGonder-GooglePlay-Assets.zip](../build/phase-7/distribution/GeriGonder-GooglePlay-Assets.zip) | İkon, telefon/tablet, temiz ve Android referans kareleri, feature graphic, metin ve YouTube kaynakları |
| [GeriGonder-Social-Videos.zip](../build/phase-7/distribution/GeriGonder-Social-Videos.zip) | 24 kısa film, 4 fragman, çekim ve doğrulama kayıtları |
| [GeriGonder-PressKit.zip](../build/phase-7/distribution/GeriGonder-PressKit.zip) | İngilizce ve Türkçe dış basın kiti |
| [GeriGonder-Website.zip](../build/phase-7/distribution/GeriGonder-Website.zip) | Taşınabilir statik site ve indirilebilir basın kiti |

Arşivlerin üye sayıları, bayt büyüklükleri ve SHA-256 değerleri kaydedildi. Yedi Faz 6 teslim dosyası ile altı önceki Faz 5 paketi ve kanıtının karmaları yeniden eşleşti. Faz 6’nın **681 Godot kontrolü, 43 Python araç testi ve 18 oynanış rotası** yeniden geçti. Sekiz ek pazarlama aracı testi iki dilli mağaza alanlarını, şablonları, bilinmeyen güç reddini ve iki hızdaki film kaydını kapsadı. [Dağıtım karmaları](media/phase7/packages.json) · [Paket denetimi](media/phase7/delivery-checks.json)

```powershell
.\tools\Test.ps1
python -B tools/marketing/brand.py
python -B tools/marketing/capture.py movies --lang both
python -B tools/marketing/capture.py stills
python -B tools/marketing/capture.py stills --hide-hud --size phone --lang en
python -B tools/marketing/screenshots.py
python -B tools/marketing/video.py all
python -B tools/marketing/site.py
python -B tools/marketing/check_media.py
python -B tools/marketing/check_listing.py
python -B -m unittest discover -s tools/marketing -p "test_*.py"
python -B tools/marketing/package_media.py
python -B tools/marketing/check_web.py
python -B tools/marketing/check_delivery.py
```

Godot, Python bağımlılıkları, sabitlenmiş Windows FFmpeg arşivi ve ayrı Android çekiminin salt okunur AVD adımları üretim belgelerinde verilmiştir. Tarayıcı regresyonunda Playwright ve yerel Chrome kullanılır. [Vektör üretimi](../marketing/brand/README.md) · [Video üretimi](../marketing/trailers/README.md) · [Android çalışma zamanı çekimi](../marketing/screenshots/android-reference/README.md)
