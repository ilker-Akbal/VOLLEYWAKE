# VOLLEYWAKE 0.9.0 ekran görüntüleri

İngilizce ve Türkçe oyun arayüzleri Windows üzerinde Godot GL Compatibility ile 1080 × 1920 piksellik ayrı çekimler olarak üretilir. Çekim aracı gerçek ana sahneyi, savaş simülasyonunu ve bellekte yaşayan bir tanıtım profilini kullanır. Telefon mağaza görsellerinin cihaz kaynağı masaüstü motorudur. [Kaynak kareler ve dosya özetleri](sources.json)

| Dosya | Oyun yüzeyi |
| --- | --- |
| 01 | İlk dünyada istasyon savaşı |
| 02 | Savaş içi geliştirme seçimi |
| 03 | Silah ve destek eklentileri |
| 04 | Boss karşılaşması |
| 05 | Kariyer haritası |
| 06 | Kalıcı istasyon geliştirmeleri |

`phone/en` ve `phone/tr` özgün oyun karelerini saklar. Google Play için hazırlanan kopyalar kısa bir yerelleştirilmiş başlığı karenin dışında taşır. Oyun görüntüsünün tamamı 9:16 oranıyla kadraja girer. Üretim aracı bu alanın her pikselini yeniden ölçeklenen kaynakla karşılaştırır. [İngilizce posterler](../store/google/en-overview.jpg) · [Türkçe posterler](../store/google/tr-overview.jpg) · [Alternatif metin](../store/google/ALT_TEXT.md)

Önceki sürümün Android emülatöründeki orijinal 16 KiB çekimleri Faz 7 araştırma arşivinde durur. 0.9.0 fragmanı ve mağaza galerisi bu eski çekimleri kullanmaz. [Tarihsel Android doğrulaması](android-reference/README.md)

```powershell
python -B tools/marketing/capture.py
python -B tools/marketing/screenshots.py
python -B tools/marketing/screenshots.py --verify-only
```
