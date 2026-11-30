# İnceleme sonrası yayın hazırlığı · VOLLEYWAKE 1.0.0 (21)

Kontrol tarihi: 1 Aralık 2026, Türkiye saati. Apple başvurusunun tarihi panelde 30 Kasım 2026 23:57 olarak görünüyor.

## Apple başvurusu

[Başvuru kaydı](https://appstoreconnect.apple.com/apps/6840165728/distribution/reviewsubmissions/details/193200f0-8a23-4651-bbf0-09a983497b4e) canlı panelden doğrulandı:

- Uygulama 1.0.0 (21) ve sekiz IAP aynı başvuruda; dokuz öğenin tamamı **Waiting for Review**.
- **Manually release this version** seçili. Uygulama kamuya yayımlanmadı.
- App Privacy etiketi yayımlanmış. Device ID kullanımında takip beyanı kayıtlı.
- 147 ülke/bölge yayın için seçili. Önceki China mainland ve 27 AB ülkesi dışlama tercihleri korundu.
- Free Apps Agreement ve Paid Apps Agreement **Active**.
- Kayıtlı Apple banka hesabı ve vergi formları **Active**.
- Production ve Sandbox App Store Server Notifications adresleri ilgili ayrı Worker yollarına kayıtlı.
- Başvuruda yeni bir eksik bilgi talebi görünmüyor. Apple'ın sonraki inceleme sonucunu garanti etmez.

## Satın alma sunucusunda yapılan hazırlık

Cloudflare'da `volleywake-store` canlı ayarı `PRODUCTION_CHECKOUT=closed` durumundaydı. Yayın hazırlığı kapsamında `open` yapılıp Deploy tamamlandı; canlı tabloda doğrulandı. `SANDBOX_CHECKOUT=open` korundu. `cloud/worker/wrangler.jsonc` kaynak ayarı da eşitlendi.

Bu değişiklik ödeme yapmaz, ürünleri Apple onayına açılmış saymaz ve istemciye koşulsuz satış izni vermez. Mevcut Firebase kimlik doğrulaması, Apple API erişim denetimi, makbuz doğrulaması ve ortam ayrımı devam eder. Apple üretim API erişimi başarılı olmadıkça Worker `checkoutAllowed:false` döndürür.

İncelemeye gönderilen iOS paketi değiştirilmedi; yeni iOS build veya başvuru oluşturulmadı.

## Canlı bağlantı kontrolü

[Son kontrol koşusu](https://github.com/ilker-Akbal/VOLLEYWAKE/actions/runs/46519639773), yalnızca yeni geçici anonim Firebase kimliği ile iki `sync` isteği gönderdi. Satın alma, kredi verme, harcama veya oyuncu kaydı değiştirme işlemi yapmadı.

| Kontrol | Sonuç |
|---|---|
| Geçici Firebase kimliği | HTTP 200 |
| Sandbox sync | HTTP 200, `checkoutAllowed:true` |
| Production sync | HTTP 200, `checkoutAllowed:false` |
| Aynı geçici Firebase kimliğini temizleme | HTTP 200 |

Workflow üretim izni de true olmadıkça başarısız çıkar; bu nedenle yukarıdaki koşunun sonucu **failure**. Bu, TestFlight build 21'in veya Apple inceleme başvurusunun başarısız olduğu anlamına gelmez.

İlk iki kontrol Python'un varsayılan istemci başlığı nedeniyle Cloudflare `1010` yanıtı aldı. Cloudflare'ın [belgelenmiş çözümü](https://developers.cloudflare.com/support/troubleshooting/http-status-codes/cloudflare-1xxx-errors/error-1010/) uygulanarak kontrol aracına doğru uygulama kimliği olan `VOLLEYWAKE-Release-Check/1.0` User-Agent başlığı eklendi. Sonraki istekler Worker'a ulaştı. Güvenlik denetimleri veya kimlik doğrulaması kapatılmadı.

Apple'ın [App Store Commerce Engineer açıklaması](https://developer.apple.com/forums/thread/806452), üretim API erişiminin ilk üretim yayını sonrasında açıldığını belirtiyor. Henüz yayımlanmamış VOLLEYWAKE için üretim izninin false olması bu önkoşulla uyumludur; mevcut kontrol Worker'ın arka plandaki Apple HTTP durumunu göstermediği için kesin hata nedeni olarak sunulmaz. Gerçek production satın alma teslimi henüz doğrulanmadı.

Workflow yalnızca bu repoda, yayın dalında ve repo public iken standart Ubuntu runner'da çalışır. Paket kurulumu, artifact veya Apple özel anahtarı aktarımı yoktur. Anahtarlar ve geçici kimlikler loglarda maskelenir. Kaynak kontrol yolu: `.github/workflows/worker-production-readiness.yml`.

## AdMob

Canlı iOS kaydında üç reklam birimi etkin. Mağaza bağlantısı eksikliği nedeniyle **İnceleme gerekli / Sınırlı reklam sunumu** durumu sürüyor. Apple mağaza kimliği `6840165728` ile tek arama yapıldı; eşleşme bulunmadı ve kaydetme seçeneği açılmadı. Kayıt veya kimlik değiştirilmedi.

Mağaza herkese açıldığında aynı iOS AdMob kaydı gerçek App Store girişine bağlanmalı; uygulama doğrulaması ve reklam sunumu sonucu kontrol edilmeli. Bu işlem mevcut Apple inceleme başvurusundan bağımsızdır.

## İlk yayın sonrasında

1. Apple onayı sonrasında mevcut manuel yayın tercihiyle sürümü yayımlama işlemini tamamlayın.
2. Production sync kontrolünü yeniden çalıştırıp `checkoutAllowed:true` sonucunu doğrulayın. False sürerse Apple üretim erişimi/bildirim ayarlarını teşhis edin; güvenlik denetimlerini atlamayın.
3. Yayındaki App Store bağlantısını AdMob iOS kaydına ekleyip doğrulayın.
4. Gerçek mağaza işlemi ve reklam sunumu kabulünü ayrıca kaydedin; Sandbox sonucu gerçek tahsilat kanıtı değildir.

Yeni ücretli hizmet açılmadı; Apple hesap genelindeki DSA beyanı veya başka uygulamalar değiştirilmedi.
