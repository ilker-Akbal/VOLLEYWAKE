# GeriGonder oyuncu testi protokolü

**Amaç.** İlk kez oynayan birinin yardımsız yakalama, nişan alıp geri gönderme, güç seçme ve tekrar oynama davranışını gözlemleyin. 0.4.0 testinde buna ilk kristal kazancını, Hangar kararını ve tercih edilen oyun modunu ekleyin. Aynı Classic akışı 0.3.0 ile sürüm karşılaştırması için kullanılabilir. Her iki sürüm için gerçek oyuncu oturumu sayısı başlangıçta sıfırdır.

0.5.0 oyuncu testi ZIP’i yalnız reklamsız EXE ve APK içerir. Reklam UX deneyi ayrı geliştirici APK’sında Ayarlar’dan açılır. İki kayıt türü ayrı klasörlerdedir. Reklam SDK’sıyla yapılan otomasyonu insan oturumu veya dönüşüm saymayın. [Veri envanteri](PRIVACY_DATA_INVENTORY.md)

## Oturumu açma

1. Katılımcıya “Bu oyun çevrimdışı çalışıyor. İstersen oyun sırasında düğme seçimleri ve süreler bu cihazda bir dosyaya yazılabilir. İstediğin anda durabilirsin.” deyin. Dosyanın incelenmesi veya paylaşılması için onayını alın. Katılmak istemeyen kişi normal **Turu başlat** düğmesiyle oynayabilir.
2. Ana menüde **Ayarlar → Anonim yerel testi başlat → Geri** seçin. İngilizce arayüzde seçenek **Start anonymous local test** olarak görünür. Menü üstündeki **YEREL TEST / LOCAL TEST** işaretini kontrol edin. Bu oturumda öğretici yeniden açılır. Normal profilin dili ve erişilebilirlik tercihleri başlangıçta kopyalanır. Kişisel rekorlar ve ilerleme ayrı tutulur.
3. Aynı mod Windows’ta doğrudan açılabilir. Her katılımcı için yeni bir oturum başlatın. Serbest oyun için seed belirtmeyin. Aynı karşılaşmayı karşılaştıracaksanız planladığınız seed’i bütün katılımcılarda kullanın.

```powershell
Set-Location 'C:\Dev\geri-gonder'
powershell -ExecutionPolicy Bypass -File .\tools\Run.ps1 -Playtest
# Aynı karşılaşmayla kontrollü tekrar
powershell -ExecutionPolicy Bypass -File .\tools\Run.ps1 -Playtest -Seed 72
```

## Moderatör akışı

| An | Uygulama | Gözlem |
| --- | --- | --- |
| Ana menü ve öğretici | Telefonu katılımcıya verin. “Çekirdeği korumayı dene.” deyin. İlk denemeye müdahale etmeyin. | İlk basış, parmağı tutma veya erken kaldırma, hedef yer değiştirince nişan düzeltme. |
| İlk 15 saniye | Oyuncunun kendi temposunu koruyun. Yardım istenirse hangi adımda verildiğini anonim not edin. | İlk yakalama ve ilk başarılı karşılık arasındaki fark. Düşman uyarısının anlaşılması. |
| Güç teklifi | İlk seçim tamamlandıktan sonra “Bunun ne yapmasını bekledin?” diye sorun. | Seçilen güç, beklenen mekanik sonuç, sonradan kullanıldığı bir an. |
| Tur sonu | Sonuç ekranında bekleyin. Tekrar oynamayı önermeden oyuncunun kararını gözlemleyin. | Gönüllü tekrar, ara verme, sonuç istatistiklerini veya ipucunu kullanma. |
| Kapanış | “En iyi hissettiren hareket hangisiydi?” ve “Neyi okumak ya da yapmak zordu?” diye sorun. | Oyuncunun kendi sözcükleriyle kısa anonim gözlem. |

Bir tam tur ve oyuncunun seçtiği tekrar yeterlidir. İstediği anda bırakmasına izin verin. Zorluk karşılaştırması için aynı cihaz, dil, ses ve efekt ayarlarını kullanın. Moderatör yardımı, işletim sistemi kesintisi ve oyuncunun kendi seçtiği duraklamayı ayrı işaretleyin. Kimlik, iletişim bilgisi veya ekran kaydı bu protokolün parçası değildir.

## Bitirme ve dosyayı alma

Tur sürüyorsa duraklatıp **Turu bitir → Ana menü** seçin. **Ayarlar → Yerel testi bitir ve kaydet** oturumu kapatır ve kişisel profile döner. Uygulamanın olağan kapanışı da dosyayı sonlandırır. Her olay diske yazılır. Zorla sonlandırılan bir süreçte son satır `session_end` olmayabilir. Böyle dosyayı yarım oturum olarak işaretleyin.

Oturum başına tek UTF-8 CSV üretilir. Dosya adı yerel sıra numarası alır. Godot dizini `user://playtests/session-0001.csv` şeklindedir. Windows’ta aşağıdaki komut kaydedilen oturumları listeler.

```powershell
Get-ChildItem "$env:APPDATA\Godot\app_userdata\GeriGonder\playtests" -Filter '*.csv'
```

Android debug APK’da geliştirici USB bağlantısıyla önce seri numaralarını, ardından hedef cihazın dosyalarını listeleyin. Aşağıdaki örnekte seri ve dosya adını gerçek oturuma göre değiştirin. Komut dosyayı bilgisayara kopyalar.

```powershell
$adb = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
& $adb devices
$serial = 'emulator-5584'
& $adb -s $serial shell run-as com.gerigonder.arcade ls files/playtests
& $adb -s $serial shell run-as com.gerigonder.arcade cat files/playtests/session-0001.csv |
    Set-Content -Encoding UTF8 .\session-0001.csv
Import-Csv .\session-0001.csv | Select-Object elapsed_ms, attempt, event, detail_json
```

## Olayları okuma

| Alan veya olay | Yorum |
| --- | --- |
| `elapsed_ms`, `attempt` | Oturum açıldıktan sonraki göreli duvar saati ve oturum içi tur sırası. Öğretici ilk turdan önce 0 değerindedir. |
| `session_start/end`, `tutorial_start/complete/end` | Açılış, olağan kapanış, öğretici başlangıcı, ilk gerçek karşı isabetle tamamlanma veya yarıda çıkış. |
| `first_catch`, `first_return_hit` | Öğretici ve her tur için ayrı ayrı ilk gerçek yakalama/isabet. `after_ms` bölüm başlangıcından itibaren ön planda geçen süredir. İlgili olay eksikse o süre ölçülemedi olarak kalır. |
| `run_start/end` | Seed, kazanma/kaybetme/kesilme, neden, son dalga, simülasyon süresi ve skor. Çekirdek düşerse son darbenin türü, ayrıca süre dolması veya gönüllü bitirme kaydedilir. |
| `perfect_catches`, `perfect_returns`, `missed_returns` | Tur sonu sayaçları. Başarısız salvo, parçaları ve yankısı dahil hiçbir düşmana isabet etmeyen gerçek bir boşaltmadır. Tur bittiğinde henüz isabet etmemiş, hâlâ yolda olan salvo bu sayaca dahildir. Boş hazneyle parmak kaldırmak sayılmaz. |
| `power_offer`, `power_pick` | Sunulan üç güç ve kademeleri, seçilen güç, teklif ile seçim arasında ön planda geçen `dwell_ms`. Arka plan süresi çıkarılır. |
| `voluntary_retry`, `background/foreground` | Sonuçtan tekrar başlatma ve yaşam döngüsü geçişleri. Yinelenen sistem bildirimleri tek geçişe indirilir. |

Ön planda açık bırakılan duraklatma ekranı duvar saati ölçümlerine dahildir. Tur süresi oynanışın sabit fizik zamanını kullanır. CSV’de isim, e-posta, mutlak tarih, cihaz veya reklam kimliği bulunmaz. Oyun dosyayı ağ üzerinden göndermez. Testi kapattıktan sonra katılımcının isteği doğrultusunda ilgili CSV’yi ve varsa alınmış kopyasını silebilirsiniz.

İlk eylemlerin süre dağılımını, öğreticiyi tamamlayanların payını, yardıma ihtiyaç duyulan adımları ve sonuç ekranını görenlerin gönüllü tekrar oranını birlikte raporlayın. Yardımlı denemeleri, kesilen oturumları ve otomatik QA verisini ayırın. Katılımcı sayısını ve her oran için paydayı yazın. Kendi tercihiyle yeni oturum açan aynı kişi tanınamaz. Örneklem büyüklüğünü **oturum sayısı** olarak belirtin. Bu aşamada gerçek katılımcı verisi toplanmadı.

## Onaylı dosyaları toplama

Ölçüm için katılımcının rızasını, cihazdan çıkarılacak dosya için ayrıca onayını alın. Oyunda yardım verdiyseniz oturumu `playtest-data/human/assisted/`, yardım verilmediğini gözlemlediyseniz `human/unassisted/`, bilgi yoksa `human/unknown/` altına yerleştirin. Oturumu izlemediyseniz yardım durumunu tahmin etmeyin. Farklı Windows cihazlarından gelen aynı adlı dosyaları ayrı anonim alt klasörlere alın veya kopyaya farklı bir ad verin. İsim, e-posta veya cihaz seri numarasını dosya adına koymayın. Onay verilen Android dosyasını doğrudan almak için aşağıdaki komutları kullanabilirsiniz.

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\AndroidQA.ps1
$hedef = Read-Host 'Listeden hedef cihaz'
.\tools\AndroidQA.ps1 -Serial $hedef -ListSessions
$dosya = Read-Host 'Paylasimi onaylanan CSV dosya adi'
.\tools\AndroidQA.ps1 -Serial $hedef -ApprovedSession $dosya -Source Human -Assistance Unknown
powershell -ExecutionPolicy Bypass -File .\tools\AnalyzePlaytests.ps1 -InputDir .\playtest-data
```

Oyunda elle açılan dosyanın kaynağı başlangıçta sınıflandırılmamıştır. Otomasyon `--qa-playtest` ile açtığında kaynağı QA olarak damgalar. QA çıktısını `qa/`, açıkça sentetik kayıtları `synthetic/` altında tutun. Teknik kaynak işareti veya otomasyon dosya adı, dosya insan klasörüne taşınsa bile teknik kayıt olarak kalır. Onaylı insan sınıfı belirtilmeyen eski kayıtlar ayrı tutulur. Paylaşılabilir HTML ve JSON’da dosya adı veya oturum anahtarı yer almaz. Hatalı dosya numaralarının karşılığı yalnızca yerel komut çıktısında görünür.

## Şema 2 ve değerlendirme

CSV başlığı şema 1 ile aynıdır. Yeni rastgele `session_key` her yeni kayıtta değişir ve tam veya kısmi kopyaları ayıklamayı sağlar. `first_salvo_result` ilk öğretici atışının tüm parçalarıyla isabet edip etmediğini belirtir. Sonucu bekleyen atış ile isabetsizliği kesinleşen atış ayrılır. Tur ve dalga sayaçları yakalama, salvo, kusursuz eylem, zincir, sığmayan mermi, çekirdek darbesi ve kaybedilen canı kapsar. `run_end.powers` gözlenen son kademelerdir. `engine_frames` etkin tur sırasında Godot ön plan çizim geri çağrıları arasındaki mikrosaniyeleri, en fazla 600 aralıklık bloklarda kaydeder. Arka plan, duraklama, seçim ve tur sınırları arasında örnek birleştirilmez.

Ana tablolar kapanış olayı bulunan oturumları kullanır. İlk öğretici her oturumda bir kez sayılır. Yardımsız bitiş hedefinin paydası yardım durumu ve sonucu bilinen ilk öğreticilerdir. Ayrıca yalnızca yardımsız gruptaki tamamlama tablosu vardır. Doğal tur bitişi zafer, çekirdeğin düşmesi veya sürenin dolmasıdır. Gönüllü tekrar, sonuç ekranındaki düğmeyi izleyen tur başlangıcını gerektirir. Tekrar oynayanların süreleri simülasyon sürelerinin toplamıdır. Yarım kayıtlardaki gözlemler veri kalitesi bölümünde ayrı görünür. Eski dosyada eksik payda, eksik ilk isabet ve eşleştirilemeyen veri ölçülemedi olarak kalır. D1/D3/D7 için oturumlar arası eşleştirme yapılmaz.

## Faz 4 oturumu

İlk kez oynayan katılımcıya önce ana düğmeyle Classic’i kendi başına başlatması için zaman verin. İlk sonuçtan sonra müdahale etmeden verdiği kararı kaydedin. Gönüllü tekrar gözlemi bittikten sonra isteyen katılımcıya şu görevleri verin. Serbest seçim ve moderatörün istediği denemeyi ayrı işaretleyin.

| Görev | Moderatörün gözlemi |
| --- | --- |
| “Bu turdan sana ne kaldı?” | Katılımcı skoru, kristali ve açılan içeriği kendi sözcükleriyle nasıl açıklıyor? Kaybedilen tur ve yeniden deneme kararı için de aynı soruyu kullanın. |
| “Hangar’da ilgini çeken bir şeyi incele.” | Önizleme, fiyat veya koşul anlaşılabiliyor mu? Yetersiz bakiye ile karşılaşırsa neyi bekliyor? Satın alırsa seçimden sonra aynı görünümü görebiliyor mu? |
| “Bir sonraki turda hangi kalkanı kullanırdın, neden?” | Yakalama açısı, toparlanma ve kapasite hakkında söylediklerini kaydedin. Kilitleri açmak için oynama zorunluluğu koymayın. |
| “İstersen başka bir mod seç.” | Seçilen modu ve mücadele kimliğini, hedefin nasıl anlaşıldığını, ilk tamamlama ve ustalık arasındaki ayrımı kaydedin. Boss Serisi öğreticinin ardından açılır. |
| Kapanış | İsteyen kişiye hangi hedefe geri dönmek istediğini sorun. Verdiği yanıt bir beyan olarak kayda geçer. |

Bir katılımcının oturumunu mod değiştiğinde kapatmak gerekmez. Oturum içi sıra, ekipman ve kural kimliğini koruyun. Sürümler arası kontrollü Classic karşılaştırmasında aynı seed, Sentinel, başlangıç görünümleri, cihaz ve yardım koşulunu kullanın. Yardım verildiğinde ilgili adımı ve yardım türünü belirtin. Bir moderatör göreviyle başlatılan alternatif turu gönüllü tekrara yazmayın.

### Ek olaylar ve filtreler

| Olay | Kaydedilen bilgi |
| --- | --- |
| `session_start` | Oyun sürümü ve CSV şeması. Eski şema 2’de sürüm alanı yoksa 0.3.0, şema 1’de sürümü bilinmeyen kayıtlar `legacy-v1` olarak görünür. |
| `run_start` | Mod ailesi, kural kimliği, kalkan profili ve üç kozmetik yuvası. |
| `challenge_start/end` | Mücadele kimliği, sonuç ve ustalık durumu. |
| `run_end`, `achievement`, `content_unlock` | Kazanılan tur kristali, başarı ve açılan içerik kimlikleri. |
| `crystal_spend` | Hangar’da alınan içerik, maliyeti ve varsa koleksiyon başarı kristali. Harcama sürüme aittir. |

Aşağıdaki iki çağrı aynı onaylı veri klasöründen ayrı Classic dilimleri seçer. HTML içindeki yerel bağlantılar veya `-Mode Endless`, `Boss_Rush` ve `Challenges` diğer aileleri açar. Analiz kural kimliği farklı ardışık turları tekrar zincirine katmaz. Ortak oturum birkaç modun sayfasında görünebilir. Paydaları sayfalar arasında toplamayın.

```powershell
.\tools\AnalyzePlaytests.ps1 -InputDir .\playtest-data -Cohort Human -GameVersion 0.3.0 -Mode Classic
.\tools\AnalyzePlaytests.ps1 -InputDir .\playtest-data -Cohort Human -GameVersion 0.4.0 -Mode Classic
```

Önce her sürüm ve mod için oturum, kapanan tur ve eksik ölçüm sayısını yazın. İlk kozmetiğe kaç anlamlı turda erişildiği, kilit nedeninin anlaşılması, boss uyarılarının okunması ve alternatif mod tercihleri saha sorularıdır. Kimlik eşleştirmesi olmadığı için D1/D3/D7 geri dönüşü ölçülemez. Yerel test kapatılınca o teste ait kristaller, seçimler, başarılar ve rekorlar bellekten çıkar. Paylaşılan tek dosya, katılımcının ayrıca onayladığı CSV’dir.

Test yürütücüsü kurulum metnini, katılımcı bilgisini ve geri bildirim formunu oyuncu testi ZIP’inde bulabilir. Teknik sonuçlar ve ekonomi hedefleri için [Faz 4 raporuna](PHASE_04_REPORT.md) ve [ekonomi tasarımına](ECONOMY_DESIGN.md) bakın.
