# VOLLEYWAKE 0.9.0 oynanış videosu

Her dil için gerçek oyun savaşından bir kesintisiz 30 FPS çekim bulunur. İngilizce ve Türkçe sürümler 540 × 960 piksellik ayrı JPEG dizilerinden kodlanır. Tanıtım sürümü çekimin tamamını gösterir ve 1,8 saniyelik marka kapanışıyla biter. Oyun içi hareketin hızı ve kadrajı korunur. Fragmanın ses yatağı projeye ait `assets/audio/orbit.wav` müziğidir. Temiz kayıt sessizdir. [EN fragman](../website/media/en/trailer.mp4) · [TR fragman](../website/media/tr/trailer.mp4) · [Kare sayıları ve SHA-256 kayıtları](sources.json)

```powershell
python -B tools/marketing/capture.py
python -B tools/marketing/screenshots.py
python -B tools/marketing/video.py
python -B tools/marketing/check_media.py
```

Çekim aracı kişisel profili açmadan savaş simülasyonunu yürütür. İki dilin kaynakları `build/phase-9/qa/capture/frames` altında tutulur. Çekilen mücadele 270. seviyedeki Yıldız Kalesi dünya finalidir. Tohum 88009’dur. İstasyonun Darbe Topu, Raylı Top ve Plazma Atıcı ile komutanı ve refakatçisini hedef alması görülür. Godot 4.7.2, Windows ve GL Compatibility çizicisi kullanılmıştır.

`build/phase-9/media/VOLLEYWAKE-gameplay-en.mp4` ve `VOLLEYWAKE-gameplay-tr.mp4` kesintisiz kayıtları içerir. Aynı klasördeki `VOLLEYWAKE-trailer-en.mp4` ve `VOLLEYWAKE-trailer-tr.mp4` web kopyalarıyla aynı baytları taşır.

Üretim aracı FFmpeg ile H.264/yuv420p ve fragman sesi için 48 kHz stereo AAC kullanır. Doğrulayıcı numara dizisindeki boşlukları, kayıtların görsel olarak değiştiğini, kare sayılarını, dosya özetlerini ve videoların baştan sona çözülebildiğini denetler.
