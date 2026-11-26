# Tek sunucuda ticaret servisi

Aday paket bir Linux Docker sunucusunda bir Uvicorn süreci, SQLite WAL defteri, tek uzlaştırma işçisi, Caddy TLS ve bir durum izleyicisi çalıştırır. `mock` dış mağazaya bağlanmaz. `license` gerçek lisans test ortamı için adlandırılmış Publisher hesabı ister. `production` ticari işlemlere kapalıdır ve işçi hazır sinyali vermez. İmaj ve kod değişiklikleri açık PR üzerinden incelenir.

## Yerel kurulum

Aşağıdaki Bash komutları Docker Engine ve Compose v2 bulunan Linux sunucusunda depo kökünden çalışır. Örnekte yalnız localhost dinlenir. Veri yolu seçtiğiniz ortama özgü olmalıdır. İlk kurulum için boş bir secret alanı kullanın. Anahtarlar bir kez üretilir. Sonraki açılışlarda aynı anahtarlar ve veri hacmi bağlanır.

```sh
export COMMERCE_PROJECT=volleywake-rc COMMERCE_REALM=mock
export KEY_ROOT=/srv/volleywake/mock/keys
export COMMERCE_KEYS="$KEY_ROOT/$COMMERCE_REALM"
sudo install -d -m 0700 -o 10001 -g 10001 "$KEY_ROOT"
dc() { docker compose -p "$COMMERCE_PROJECT" -f deploy/commerce/compose.yaml "$@"; }
dc build api proxy
docker run --rm --network none -v "$KEY_ROOT:/bootstrap" volleywake-commerce:0.7.0-rc \
    init --realm "$COMMERCE_REALM" --secrets /bootstrap
dc run --rm --no-deps api provision
dc up -d --no-build
dc ps
dc cp proxy:/data/caddy/pki/authorities/local/root.crt /tmp/volleywake-local-ca.crt
curl --fail --cacert /tmp/volleywake-local-ca.crt https://localhost:18443/readyz
```

`/healthz` işlem canlılığını, `/readyz` ise şemayı, iade taramasını, geri yükleme kilidini ve bekleyen teslim yaşını denetler. Hazır yanıtı ortamı ve gerçek ödemenin kapalı olduğunu bildirir. API ve işçinin kök dosya sistemleri salt okunur, kimlikleri UID/GID 10001, Linux yetenekleri kaldırılmıştır. Yalnız ortamın kendi secret dizini salt okunur bağlanır. İzleyiciye cüzdan verisi ya da anahtar bağlanmaz. Container’lar süreç çıkışından sonra yeniden başlar. İmaj tabanları digest’e, Python bağımlılıkları sürüm ve wheel SHA-256 değerlerine sabittir.

Yerel tatbikatta API durdurulunca izleyici hata alarmı verdi ve API yeniden açılınca toparlanmayı kaydetti. Dosyadan sertifika alan ayrı TLS yapılandırması ağ erişimi olmayan Caddy container’ında geçici bir sertifika ve anahtarla doğrulandı.

## Lisans servisini hazırlama

Ayrı bir kurulum dizini, Compose projesi, named volume, RSA anahtarı, outbox anahtarı, yedekleme anahtarı ve Publisher servis hesabı oluşturun. Aynı makinede eşzamanlı ikinci kurulum yapılacaksa Compose alt ağını, güvenilen proxy IP’sini ve dinleme portunu o kuruluma özgü seçin. Lisans kurulumunda `init --realm license --principal <servis-hesabı-e-postası>` kullanılır. Hizmet hesabı dosyasını bu ortamdaki `publisher.json` konumuna UID 10001’in okuyabileceği, diğer kullanıcıların okuyamayacağı izinlerle yerleştirin. Operatörün Google oturumuna veya varsayılan ortam kimlik bilgilerine başvurulmaz. Hesap, secret manifestindeki e-posta ve standart Google token adresiyle eşleşmelidir. Play uygulama kapsamını `com.gerigonder.arcade` ile sınırlayın. Google Billing için belgelenen sipariş/finans görüntüleme ve sipariş yönetimi izinlerini kullanın. Yayın ve hesap yöneticiliği bu servisin görevi değildir. [Google API kurulumu ve izinleri](https://developers.google.com/android-publisher/getting_started)

Varsayılan Caddy yerel CA kullanır. Alan adı, DNS ve güvenilen sertifika sağlandığında `COMMERCE_HOST`, `TLS_CHAIN`, `TLS_PRIVATE` tanımlanıp `-f deploy/commerce/public-tls.yaml` ana Compose dosyasına eklenir. Başlatma komutundaki `COMMERCE_BIND` ve `COMMERCE_PORT` yalnız operatörün açacağı dinleme adresi ve port için değiştirilir. Caddy UID 10001 sertifika zincirini ve kısıtlı TLS anahtarını okuyabilmelidir. Yenileme sonrası proxy’yi yeniden başlatın. Sadece proxy portunu açın. API doğrudan host portuna bağlanmaz. Uvicorn iletilmiş istemci adresini yalnız Caddy’nin ayrılmış iç IP’sinden kabul eder. [Caddy sunucu ayarları](https://caddyserver.com/docs/caddyfile/options) · [Uvicorn kaynak ve zaman sınırları](https://uvicorn.dev/settings/)

## Çalışma sınırları ve alarm

- İstek gövdesi API’de 12.288 bayt ile sınırlıdır. Proxy ayrıca 12 KB sınırı koyar. API gövde için 5 saniye, iş için 24 saniye bekler. En fazla 6 defter işi çalışır. Süre aşımına uğrayan iş bitene kadar kapasiteyi tutar. Uvicorn bağlantı limiti 32, backlog 64’tür.
- Rota başına dakikalık IP kotaları oluşturma için 4, kurtarma için 6, cüzdan için 90, doğrulama ve harcama için 30’dur. Kimlik doğrulanan yollarda hesap kotası da uygulanır. Tüm değerler `backend/api.py` içindedir. Uygulama yalnız tanınan alanları kabul eder. Loglarda rota adı, sonuç kodu ve süre vardır.
- İşçi 60 saniyede bir iade penceresini tarar. Önceki başarılı taramadan bir saat geriye bindirir. En çok 100 bekleyen teslim seçer. 15 dakika güncellik kaybı, 28 günlük tarih boşluğu, inceleme kilidi veya bir saatten eski bekleyen teslim hazır olmayı düşürür. İzleyici 30 saniyede bir hazır olmayı denetler ve hata halinde `commerce_alarm`, iyileşmede `monitor_ok` yazar. `dc logs --since 15m monitor worker` yerel alarm görünümüdür. Gerçek ortamda mevcut nöbetçi bildirim sistemine bu iki hata olayını ve yedekleme servisi hatasını bağlayın. Bu teslimde haricî bildirim hedefi kullanılmadı.
- Hata sırasında `readyz`, worker kayıtları, disk doluluğu, dosya sahipliği ve Google izinlerini kontrol edin. Defter silinirse servis açılışta durur. Mevcut bir kurulumda boş defter oluşturmak yerine yedekten dönün.
- Aynı host üzerinde bir API süreci ve bir işçi desteklenir. Ağ dosya sistemi veya birden çok host üzerinden aynı SQLite dosyasına yazma desteklenmez. Okumalar ayrı snapshot kullanır. Para işlemleri `BEGIN IMMEDIATE`, eşsiz anahtarlar ve atomik commit ile korunur. Dört saniye kilit bekleme süresi sonunda istemci tekrar deneyebilir. Sürekli kapasite hataları, ölçülmüş yazma gecikmesi veya birden fazla host gereksinimi oluşursa PostgreSQL’e geçişi o yükle değerlendirin.

## Sürüm güncelleme ve geri dönüş

1. Yeni sürümü ayrı checkout’ta kurun. `dc build api proxy` ve tüm ticaret testlerini çalıştırın. Çalışan imajların kimliklerini kaydedin.
2. Şifreli yedek alıp ayrı bir dizine geri yükleyin. İade işçisini ve API’yi durdurun. Kalıcı hacmi ve anahtar dizinini koruyun.
3. `dc run --rm --no-deps api check` açılış şemasını denetler. İlk açılışta sürümlü geçiş yazma kilidi içinde yürür. `dc up -d --no-build` ardından canlılık, hazır olma ve işçi kayıtlarını doğrulayın.
4. Faz 8A’nın sürümsüz defteri için önce kapalı servislerden SQLite backup API ile kopya alın. Eski RSA, ona ait dışa açık PEM ve outbox anahtarını doğru lisans veya mock ortamının ayrı dizinine kurun. `identity.json` içinde incelenmiş ortamı ve lisans hesabını belirtin. Kopya defteri o ortamın `ledger.sqlite3` konumuna yerleştirip `dc run --rm --no-deps api adopt-legacy` çalıştırın. Bu işlem mevcut hibe/bakiyeleri korur ve eski cihaz oturumlarını iptal eder. Doğrulanmamış bir 8A geçmişine yeni dönemin güven düzeyini vermeden önce eski hibeleri ve iadeleri operatör incelemelidir.
5. Eski uygulamayı yeni şema üzerinde çalıştırmadan önce uyumluluğu doğrulayın. Uyumsuz geri dönüşte eski imajla eşleşen yedeği izole konuma alın, yedek sonrası işlemleri uzlaştırın ve inceleme kilidini kaldırın. [Yedek ve kurtarma](BACKUP_RESTORE.md)

## Ölçüm

Test Windows üzerindeki Docker Desktop Linux x86-64 motorunda, yerel TLS doğrulaması ve sentetik kimliklerle yapıldı. İstemci her isteği P-256 ile imzaladı ve dönen RSA cüzdanını doğruladı. Ölçüm penceresi TLS bağlantı açılışlarını içerir. Sağlayıcı gecikmesi ve internet trafiği bu ölçümün dışında kaldı. Rakamlar, örnek kaynak bütçesi ve tekrar komutu [Faz 8B raporunda](PHASE_08B_REPORT.md) ve [ham ölçümde](media/phase8b/service-load.json) yer alır.
