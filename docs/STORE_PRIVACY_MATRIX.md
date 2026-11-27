# VOLLEYWAKE 0.8.0 mağaza gizlilik matrisi

| Dağıtım | Cihazda | Platform ve SDK iletişimi |
| --- | --- | --- |
| Research | Oyun profili, kazanılmış ilerleme, isteğe bağlı yerel CSV | Reklam ve mağaza SDK’sı bulunmaz. |
| Android monetizasyon testi | Yerel kayıt, satın alma defteri, reklam sıklığı ve UMP tercihleri | Google Play bağlantısı ve fiyat/sahiplik sorgusu. İzin verilen yüzeyde Google demo reklamları. |
| Android yerel production AAB | Aynı profil ve defter. Yayıncı sunucusu veya oyun hesabı yoktur. | Play Billing içerir. Tahsilat varsayılan kapalıdır. Bu AAB’de reklam SDK’sı yoktur. |
| Gelecek iOS adayı | Aynı işlem defteri ve kalıcı haklar | StoreKit 2 imzalı işlemleri. Son ikili, Sandbox ve App Privacy beyanları cihazda doğrulanacak. |

Google Play Data safety ve “Contains ads” yanıtları gönderilecek gerçek varyant, etkin SDK’lar, rıza akışı ve hedef kitleyle eşleştirilir. SDK kullanımına ilişkin veri türleri, paylaşım ve tanılama için üreticinin güncel dökümü incelenir. Araştırma dosyası paylaşımı oyuncunun ayrıca seçtiği bir işlemdir. [Google Play Data safety](https://support.google.com/googleplay/android-developer/answer/10787469) · [Reklam SDK beyanı](https://developers.google.com/admob/android/next-gen/privacy/play-data-disclosure)

Apple App Privacy, Privacy Manifest, gerekli neden API’leri ve varsa tracking/ATT seçimi imzalı sürümde bulunan bileşenlere göre tamamlanır. Mağaza hesabı ve finansal işlem platform tarafından yönetilir. Uygulamada saklanan işlem özeti yayıncıya iletilmez. [Apple App Privacy](https://developer.apple.com/app-store/app-privacy-details/) · [Veri envanteri](PRIVACY_DATA_INVENTORY.md)
