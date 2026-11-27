# Kariyer ve dünya haritası

**0.9.1 · 300 karşılaşma · 10 dünya · en fazla 900 yıldız**

Ana ekrandaki **Battle**, oyuncunun açık olan sıradaki seviyesini başlatır. Dünya kartı haritayı açar. Harita, bir defada yalnız seçili dünyanın 30 düğmesini oluşturur. Kilitli, açık ve tamamlanmış seviyelerin görünümü farklıdır. Açık bir seviyeye dokunmak hedefi, iki ek yıldız koşulunu ve tekrar oynama düğmesini gösterir. Sonuçtaki **Next Battle** doğrudan yeni karşılaşmayı başlatır. 300. seviyeden sonra aynı düğme ustalık için haritayı açar.

## İlk savaş ve sonraki kararlar

Oyuncu ücretsiz Pulse Cannon ile ateş etmek için arenaya basılı tutar. Parmağını çekirdeğin çevresinde sürükleyerek namluyu çevirir. Parmağını kaldırınca ateş kesilir. İlk imhalar XP verir ve savaş üç seçenekli taslak için durur. Seçimden sonra savaş sürer. Sonuçta kredi, kristal, yıldız, ilk tamamlama ödülü ve sıradaki yükseltmeye kalan tutar görünür. İlk galibiyetteki kalkan atölyesi kısayolu oyuncuyu doğrudan Orbiting Shield satın alma ve kuşanma sayfasına taşır. Düzenlemeler ve geçici savaş seçimleri ayrı tutulur. 0.8.0 ve 0.9.0 oyuncuları da basma, sürükleme ve bırakmayı gösteren yeni öğreticiyi görür.

## Karşılaşma kaynakları

`CampaignSpec` on dünyanın kurallarını, 30 konumlu rotayı, zorluk bantlarını ve ödülleri yükler. `CampaignLevel` dünya, konum, düşman kotası, hedef, süre, saldırı çeşidi ve ilk güç önerisini oluşturur. `RunSession` aynı karşılaşma tanımını oyun ve testte kullanır. İçerik genişletmek için kaynak dizisine bir dünya ve gerekiyorsa zorluk bandı eklenir. Toplam seviye sayısı dünya sayısı ile rota uzunluğunun çarpımıdır. Yerleşik 300 seviyedeki yıldız geçmişinin anlamını korumak için yeni içerik sona eklenir. [Kariyer kaynağı](../resources/balance/campaign.tres) · [Karşılaşma çözümleyicisi](../scripts/campaign/campaign_level.gd)

| Seviyeler | Dünya | Baskın düşman bileşimi | Arena rengi | Ses perdesi |
|---|---|---|---|---:|
| 1–30 | Neon Frontier | Piyade, koşucu, sürü ve nişancı | Mint | 0,98× |
| 31–60 | Inferno Sector | Öfkeli, bombacı, tank ve topçu | Turuncu | 1,06× |
| 61–90 | Frozen Orbit | Prizma, tank, keskin nişancı ve destek | Buz mavisi | 0,89× |
| 91–120 | Toxic Nebula | Bombacı, sürü, öfkeli ve çağırıcı | Yeşil | 0,94× |
| 121–150 | Cyber Dominion | Prizma, tank, koşucu ve destek | Camgöbeği | 1,04× |
| 151–180 | Thunder Realm | Koşucu, bombacı, keskin nişancı ve topçu | Altın | 1,10× |
| 181–210 | Quantum Rift | Sürü, öfkeli, çağırıcı ve keskin nişancı | Eflatun | 1,02× |
| 211–240 | Void Dimension | Öfkeli, tank, topçu ve çağırıcı | Mor | 0,85× |
| 241–270 | Astral Fortress | Tank, prizma, destek ve keskin nişancı | Pembe | 1,08× |
| 271–300 | Celestial War | Bombacı, prizma, destek, çağırıcı ve topçu | Soluk altın | 1,12× |

Her dünya ayrıca kendi geometrik arena motifini, dekor yoğunluğunu, müzik yoğunluğunu, dizilim ve boss çeşidi başlangıcını taşır. Düşman sırası ardışık saldırı gruplarında tersine dönebilir. Karma hedefler baskın bileşime başka bir düşman ekler. Beşinci, on beşinci ve yirmi beşinci konumlarda elit, onuncu ve yirminci konumlarda boss, otuzuncuda ek refakatçili dünya finali bulunur. [Dünyalardan oyun içi görüntüler](media/phase9/)

## Hedefler ve yıldızlar

Bir zafer bir yıldız verir. Tablodaki iki ek koşul bağımsızdır. Oyuncu tekrar oynadığında profil en yüksek yıldız sayısını saklar. İlk tamamlama, yeni yıldız ve dünya finali kredileri her hak edişte bir kez işlenir.

| Hedef | Zafer | İkinci ve üçüncü yıldız için koşullar |
|---|---|---|
| Temizleme | Toplam düşman kotasını imha et | Süre sınırının %76’sında bitir · hiç hasar alma |
| Dayanma | Belirlenen süre boyunca hayatta kal ve her on hedef saniyesi için bir isabetli salvo kaydet (yukarı yuvarlanır). Salvolar en az 1,5 saniye aralıklıdır | En az %75 gövde canı · her 5 hedef saniyesi başına bir imha, yukarı yuvarlanır |
| Elit | Ön dalgalardan sonra seçkin düşmanı yen | En az %75 gövde canı · süre sınırının %76’sında bitir |
| Boss ve dünya finali | Ön dalgaları geç ve komutanı yen | En az %75 gövde canı · süre sınırının %76’sında bitir |
| İsabet | Gerekli dalgaya ulaş ve isabet kotasını doldur | En az %60 isabet oranı · en az 3 + baskı kademesi kadar kritik isabet |
| Dalga | İstenen sayıda saldırı grubunu bitir | Süre sınırının %76’sında bitir · hiç hasar alma |
| Karma | Çeşitlendirilmiş düşman kotasını temizle | En az %60 isabet oranı · en az 3 + baskı kademesi kadar kritik isabet |

## Açılan modlar ve kayıt

- **10. kariyer zaferi** Endless ve ikinci başlangıç silah yuvasını açar. Endless giderek daha sık saldıran sektörler, her üç sektörde bir elit ve her beş sektörde bir boss içerir. Çakışan sektörlerde boss önceliklidir.
- **30. kariyer zaferi** Boss Rush ve ikinci destek yuvasını açar. Warden ile Architect sırayla gelir. Her üçüncü basamak elit refakatçi ekler. Her beşinci komutanın kendisi elittir. İleri basamaklarda destek veya keskin nişancı da görülebilir. Bosslar arasında kısa onarım ve yeni güç seçimi bulunur. Merdivenin sabit bir bitişi yoktur.
- Üçüncü silah yuvası 90, üçüncü destek yuvası 120 tamamlanınca açılır. Oyun, mod açılışını sonuç ekranında kutlar. Kariyer kapıları tamamlanan seviyeden türetilir.
- **Records / Missions** eski sekiz görevi ve Arcade Practice’i içerir. Geçmiş bölümü eski puanları gösterir. İstasyon dönemindeki rekorlar mod başına ayrı tutulur.

Profil şeması 4 aynı `user://profile.json` dosyasını okur. 0.9.0 kariyeri ve kazanımları korunur. 0.8.0 veya öncesinden gelen oyuncular 1. seviye, sıfır kredi, sıfır kalıcı kademe ve ücretsiz Pulse ile başlar. Kazanılmış ve satın alınmış kristaller, işlem kayıtları, haklar, kozmetikler ve başarılar korunur. Bir turun bileti, kredi, kristal, yıldız ve açılışlar birlikte kaydedilir. Yenilgide katılım geliri işlenir ve önceki yıldızlar korunur. [Profil ve kayıt işlem kodu](../scripts/services/profile_store.gd) · [Ekonomi](PROGRESSION_ECONOMY.md)
