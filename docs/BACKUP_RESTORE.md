# Şifreli yedek ve geri yükleme

Tek host SQLite WAL kullanır. Canlı dosyayı tek başına kopyalamak açık WAL işlemlerini kaçırabilir. Yedekleme aracı SQLite backup API ile tutarlı bir snapshot alır, bütünlüğünü kontrol eder ve aynı ortamın RSA imzalama anahtarı, dışa açık anahtarı, outbox anahtarı ve ortam kimliğiyle birlikte Fernet altında şifreler. Bekleyen satın alımların token’ları arşiv içinde ayrıca outbox anahtarıyla şifrelidir. Google Publisher kimlik bilgileri arşive girmez. Geri yüklerken uygun hesabı yeniden bağlayın. [SQLite çevrimiçi backup API](https://sqlite.org/backup.html)

## Yedeği alma

Aşağıdaki komutlar Linux kurulum rehberinde tanımlanan `dc`, `COMMERCE_KEYS` ve `COMMERCE_REALM` ile çalışır. Yedekleme kimliğinin UID 10001 olarak yazabileceği, şifreli bir dosya sisteminde kısıtlı bir snapshot alanı seçin. Araç snapshot oluşturma sırasında aynı dosya sisteminde geçici açık SQLite kopyası kullanır. Ayrı sarma anahtarını korunan bir kasada saklayın. Canlı API ve işçi bu anahtarı bağlamaz.

```sh
export BACKUP_DIR=/srv/volleywake-backups/mock
export WRAP_DIR=/srv/volleywake-offline/mock
sudo install -d -m 0700 -o 10001 -g 10001 "$BACKUP_DIR" "$WRAP_DIR"
dc run --rm --no-deps -v "$WRAP_DIR:/wrap" --entrypoint python api \
    -m backend.backup keygen --key /wrap/backup.key
dc run --rm --no-deps -v "$WRAP_DIR/backup.key:/wrap.key:ro" -v "$BACKUP_DIR:/snapshots" \
    --entrypoint python api -m backend.backup backup --realm "$COMMERCE_REALM" \
    --key /wrap.key --archive "/snapshots/$(date -u +%Y%m%dT%H%M%SZ).enc"
```

`keygen` bir kez çalışır. Var olan anahtarı ve arşivi değiştirmez. Arşiv aynı dosya sistemi üzerinde atomik olarak yayımlanır. Küçük kurulum aracı ham içerik için 128 MiB sınırı uygular. Fernet ve ZIP tamponları ek bellek kullanır. Varsayılan 256 MiB container bütçesinde ulaşılabilir arşiv boyutu verinin sıkıştırılabilirliğine bağlıdır. Büyüyen defterde yedek işinin tepe belleğini ölçüp bu işe ayrı kaynak ayırın veya akış tabanlı bir yedekleme düzenine geçip tatbikatı tekrarlayın.

Saatlik systemd örneği için repoyu `/opt/volleywake` altında tutun. `deploy/commerce/volleywake-backup*` servis ve timer dosyalarını `/etc/systemd/system/` içine kurun. Kök kullanıcıya özel `/etc/volleywake/backup.conf` dosyasında `COMMERCE_PROJECT`, `COMMERCE_REALM`, `COMMERCE_KEYS`, `BACKUP_KEY` ve `BACKUP_DIR` için mutlak yollar veya ilgili adları verin. Ardından `systemctl daemon-reload` ve `systemctl enable --now volleywake-backup.timer` çalıştırın. `systemctl start volleywake-backup.service` ile ilk arşivi ve journal kaydını kontrol edin. Hatalar `volleywake-backup` etiketiyle daemon.err seviyesinde yazılır. Yerel Docker Desktop tatbikatında systemd zamanlayıcısı kurulmadı.

Önerilen başlangıç saklaması 24 saatlik, 7 günlük ve 4 haftalık doğrulanmış kopyadır. Şifreli arşivleri ve kasadaki anahtarı ayrı hata alanlarında saklayın. Kopyalama ve izleme hedefini yayıncı seçer. Saatlik arşiv hedefi, son başarılı yedekten sonraki her işlemin kurtarılabileceği garantisini vermez.

## Geri yükleme ve yeniden açma

1. Yazmaları durdurun. Hasarlı veri dizinini ve olay anındaki logları koruyun. Arşiv ve sarma anahtarını ayrı kaynaklardan getirin.
2. `RESTORE_DIR` boş bir ana dizindir. `restored` henüz var olmamalıdır. Şu komut kimlik doğrulamayı, sabit dosya listesini, ortam/anahtar eşleşmesini, SQLite bütünlüğünü ve yabancı anahtarları kontrol eder.

```sh
dc run --rm --no-deps -v "$WRAP_DIR/backup.key:/wrap.key:ro" -v "$BACKUP_DIR:/snapshots:ro" \
    -v "$RESTORE_DIR:/recovery" --entrypoint python api -m backend.backup restore \
    --realm "$COMMERCE_REALM" --key /wrap.key --archive /snapshots/SELECTED.enc --target /recovery/restored
```

3. Araç `restored/data/<ortam>/ledger.sqlite3` ve `restored/keys/<ortam>/` oluşturur. Tüm eski oturumları iptal eder. Sunucu yeni oturum, cüzdan ve ticari işlemler için `restore_review_required` döndürür. İzole bir Compose projesinde yeni veri hacmine bu doğrulanmış dosyaları yerleştirin. Geri yüklenmiş anahtar dizinini ve lisans ortamında yeni yetkilendirilmiş Publisher dosyasını bağlayın. İşçi iadeleri yeniden tarayabilir. Kilitliyken platformda bekleyen consume/ack çağrısı yapmaz.
4. Son yedek ile duruş arasındaki hibe, tüketim/onay, kozmetik harcama, iade, hesap silme ve kod değişikliklerini bağımsız kayıtlarla karşılaştırın. Önceden daha yüksek cüzdan revizyonu görmüş cihazları da hesaba katın. Google iadeleri tek başına cüzdan harcamalarını veya kod iptallerini yeniden oluşturmaz. Eksik bir işlem aralığı güvenle kurtarılamıyorsa ticari kilidi koruyun. 28 günü aşan iade boşluğunda tarih işaretçisini elle ileri taşımayın.
5. Doğrulanmış inceleme kaydını dışarıda saklayın. Sunucuya salt okunur bağlanan dosyanın özeti deftere işlenir. İşçinin güncel taraması ve açık bir geri yükleme kilidi gereklidir. `release` yalnız gözden geçirilmiş geri yükleme kurulumu üzerinde çalıştırılır.

```sh
dc run --rm --no-deps -v "$REVIEW_FILE:/review.txt:ro" --entrypoint python api \
    -m backend.backup release --realm "$COMMERCE_REALM" --review /review.txt
dc run --rm --no-deps api check
```

## Gerçekleştirilen tatbikat

Yerel Linux Compose kurulumunda API çalışırken şifreli arşiv alındı. Ayrı dizine geri yüklemede SQLite bütünlüğü ve özgün RSA genel anahtarı doğrulandı. Geri yüklenen anlık görüntüde bir sentetik hesap, sıfır oturum ve bir inceleme kilidi vardı. Ek otomatik test, önce yarıda kalan bir teslimi kaydetti. Farklı anahtarı, yanlış ortamı ve dolu hedefi reddetti. Doğru yedekte aynı RSA ve outbox anahtarlarıyla kilit, iade taraması, onaylı yeniden açılış ve tek hibenin teslimini sınadı. [İşletim kanıtı](media/phase8b/verification.json)
