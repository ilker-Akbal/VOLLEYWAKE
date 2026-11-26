# Oynanış videolarının üretimi

Altı kısa film sekizer saniye, ana fragman 27 saniyedir. Her kurgu, İngilizce ve Türkçe oyun arayüzüyle çekildi. `social/en` ve `social/tr` sürümlerinde konuyu anlatan kısa başlıklar yer alır. `clean` İngilizce, `clean-tr` Türkçe ham oyun görünümünü ve oyun içi HUD’u korur. Tanıtım yazılı kısa filmlerde üst ve alt HUD’un bir bölümü kesilerek başlığa yer açılır. Çatışma alanı tam ölçekte kalır. İki Play önizleme dosyası, gelecekte YouTube için kullanılabilecek yazısız fragmanlarla aynı baytlardır.

| Çekim | Gerçek olay | Kurgu yaklaşımı |
| --- | --- | --- |
| their-ammo | Classic’te dolan hazne ve düşmana dönen salvo | Takip eden bir saniyede düşmanın atışının mühimmata dönüşmesini gösterir |
| perfect-catch | Kalkanın geç açılmasıyla Perfect Catch | Temas öncesindeki yaklaşma ve turkuaz geri bildirim |
| perfect-return | Doğru zamanda bırakılmış salvonun isabeti | Karşı atışın izini ve altın isabet geri bildirimini izle |
| chain-reaction | Endless’ta bir atışın birden fazla hedefe etkisi | Zincirleme imha geri bildirimi ve düşmanların kayboluşu |
| power-combo | Füzyon, Bölünme ve Yankı aynı turda | Üç gücün aynı ateşleme dizisine etkisi |
| boss-counter | Boss Serisi’nde Muhafız’a kusursuz karşılık ve faz değişimi | Uyarı işareti, yakalama ve karşılık |

## Gerçek oyun ve ses

Çekim aracı kabul edilen 0.6.0 ana sahnesini çalıştırır. Pilot gerçek kalkan komutlarını kullanır. Tercih listesindeki güç yalnız normal seçim ekranı sunduğunda alınır. Modlar ve kozmetikler oyunun kendi kataloğundan seçilir. Savaşın öncesi sabit 60 Hz adımlarla ilerletilir. Kaydedilen bölümde 30 FPS için kare başına iki, 60 FPS için bir normal fizik adımı çalışır. Tanıtım profili yalnız bellektedir. Kişisel tur, bakiye ve başarı yazılmaz. Geliştirici araçları tests/ ve tools/ içinde kalır. marketing/ klasörü Godot içe aktarmasından hariçtir.

1080 × 1920 görüntü, gerçek Godot SubViewport yüzeyinden her çizilen kare sonrasında alınır. Bu yöntem 450 × 800 masaüstü pencere tercihinden bağımsızdır. Aynı çalıştırmada Godot Movie Maker, oyunun orijinal müzik ve efektlerini PCM olarak kaydeder. Kurgu bu PCM kanalı ve tam çözünürlüklü kare dizisini kullanır. Her iki dildeki vuruş zamanı ve güç seçimleri çekim kaydındadır. Bunlar kontrollü geliştirme çekimleridir. Fragman altı gerçek bölümden zaman sırasına göre kesilmiş örnekler sunar. [Godot Movie Maker](https://docs.godotengine.org/en/stable/tutorials/animation/creating_movies.html)

## Tekrar üretme

Depo kökünde Godot 4.7.2, Python 3.10+, Pillow, NumPy, fontTools ve Brotli kullanılır. `GODOT` çevre değişkeniyle motorun yolu seçilebilir. FFmpeg 8.0.1 ve ffprobe, FFmpeg’in listelediği Gyan Windows dağıtımından indirilir. Araç yayınlanmış arşivin SHA-256 değerini denetler. Çalıştırılabilir kodlar dağıtım ZIP’lerine girmez. [FFmpeg indirme kaynakları](https://ffmpeg.org/download.html) · [Sabit dağıtım](https://github.com/GyanD/codexffmpeg/releases/tag/8.0.1)

```powershell
python -B tools/marketing/capture.py scan
python -B tools/marketing/capture.py movies --lang both
python -B tools/marketing/capture.py stills
python -B tools/marketing/capture.py stills --hide-hud --size phone
python -B tools/marketing/video.py all
python -B tools/marketing/check_media.py
```

`shots.json` tohum, mod, güç tercih sırası, kozmetik, yakalama eşiği ve başlangıç fizik adımını saklar. Tek çekim örneği aşağıdadır. Deneme çekimlerini ayrı tutmak için --output ile build/phase-7 altında bir klasör seçin.

```powershell
python -B tools/marketing/capture.py movies --shot boss-counter --seed 72 --mode boss_rush --fps 60 --powers ricochet,echo --output deneme
```

H.264 yuv420p, 30 FPS, AAC stereo 48 kHz. Web sitesi için ayrı 720 × 1280 sürümleri vardır. Videonun dosya kare hızı fiziksel telefondaki oyun performansı ölçümü değildir. İlk 3 saniyede kadraj değişimleri, gerçek savaş olayları, ses seviyesi ve tüm süre boyunca çözülebilir akış denetlenir. Platform arayüzleri sürüme göre değişir. Yayın günü taslak Reel/Short/TikTok önizlemesinde yazıların yerleşimini tekrar kontrol edin.
