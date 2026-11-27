# İstasyonun aktif ateş kontrolü

**VOLLEYWAKE 0.9.1** sürümünde oyuncu, merkezdeki istasyonun ateşini doğrudan yönetir. Arenaya basılı tutmak ateşi başlatır. Parmak çekirdek çevresinde hareket ettiğinde namlu o yöne döner. Bırakınca namlu susar ve havadaki mermiler uçuşlarını tamamlar. Boş bir yöne de ateş edilebilir. [Türkçe oynanış videosu](../marketing/website/media/tr/trailer.mp4)

## Nişan ve savunma

Nişan yardımı parmağın yönündeki 7,5 derecelik yarım konide hedef arar ve atışı en fazla 3,75 derece düzeltir. Işın yolunun kestiği ilk gemiye değer. Tesla öndeki hedefe bağlanıp yakındaki ikinci gemiye sıçrar. Füze yalnız fırlatıldığı anda nişandaki gemiye kilitlenir. Silah dronu basılı tutuş sırasında öndeki tehditler arasından kendi hedefini seçer. İsabet, imha ve kalkan temasının ayrı ses ve efektleri vardır. [İstasyon denetleyicisi](../scripts/combat/station_controller.gd)

## Silahlar

| Silah | Temel hasar | Atış aralığı | Savaştaki kullanım |
|---|---:|---:|---|
| Pulse Cannon | 6 | 0,53 sn | Tek hedefe dengeli, ücretsiz başlangıç silahı |
| Gatling Cannon | 2,4 | 0,22 sn | Yaklaşan tehditlere sık isabet |
| Railgun | 13 | 1,42 sn | Aynı hat üzerindeki zırhlı hedefleri deler |
| Homing Missiles | 9 | 1,15 sn | Hedefin hareketine göre uçuşta yön değiştirir |
| Tesla Arc | 6 | 1,05 sn | Yakındaki ikinci hedefe anında sıçrar |
| Plasma Launcher | 9 | 1,40 sn | Çarpışma merkezinin çevresindeki gruba hasar verir |
| Frost Cannon | 4,8 | 0,73 sn | Hedefin hareketini ve saldırı hazırlığını yavaşlatır |
| Scatter Cannon | 3,5 / mermi | 0,95 sn | Temelde beş mermilik yelpaze |
| Beam Laser | 2 / darbe | 0,19 sn | Yönlenen anlık ışın darbeleriyle sürekli baskı |
| Combat Drone | 4,5 | 0,81 sn | Yörüngedeki kendi konumundan bağımsız hedef seçer |

Hız, menzil, delme, kritik olasılığı, alan yarıçapı, davranış, fiyat ve açılış seviyesi tek katalogdadır. Atış havuzu 64 dost ve 48 düşman mermisiyle sınırlıdır. Süpürülmüş çarpışma, merminin iki fizik adımı arasında bir düşmanı atlamasını engeller. Işın ve yıldırım doğrudan çözümlenir. Vuruş sunumu atlas kullanır. [Katalog](../resources/balance/arsenal.tres) · [Mermiler ve hasar](../scripts/combat/projectile_field.gd)

## Destek ve tur içi seçimler

| Savunma / yardımcı | Etki | Saldırı desteği | Etki |
|---|---|---|---|
| Orbiting Shield | Açılı ve dayanıklılığı sınırlı döner kalkan | Combat Drone | Yakındaki tek gemiye yük harcayan destek darbesi |
| Energy Barrier | Bekleme süresi dolduğunda bir gövde darbesini emer | Damage Amplifier | Silah hasarını yükseltir |
| Repair Module | Yedi saniye aralıkla gövde onarır | Fire Rate Booster | Atış aralığını kısaltır |
| Cooling System | Isı dağılımını ve kalkan toparlanmasını iyileştirir | Critical Module | Kritik isabet olasılığını yükseltir |
| Reward Collector | Kademe başına %4 kredi ekler | Orbital Blades | İç çembere yaklaşan düşmanlara periyodik hasar verir |

Bıçaklar ve destek dronu üç ortak yük taşır. Her doğrudan silah isabeti bir yük doldurur. Kalkan, bariyer ve onarım oyuncu dokunmadan da çalışır. İmhalar XP verir. Bir seçimde en fazla üç farklı seçenek görünür. Aynı turda üç silah ve üç destek kullanılabilir. Fusion mermilere delme, Echo artçı atış, Chain sıçrama, Split ek mermi, Ricochet sekme, Nova çevresel patlama, Overcharge döngüsel güçlü atış, Capacitor ilave kalkan parçası verir. Seçimler yeni oturumda sıfırlanır. Kalıcı teçhizat, ayarlar ve kredi kademeleri yeni başlangıç değerini belirler. [Yükseltmeler ve kalkan sınırları](UPGRADE_SYSTEM.md)

## Düşman davranışları

0.9.1 kariyerinin 300 galibiyet rotasındaki normal dalgalar **5.221 yakın dövüş ve 1.651 menzilli düşman** doğurdu. Yakın dövüş payı %76,0’dı. İlk seviyede yalnız piyade vardır. Tek tek dünyalarda oran %71–80 arasında değişti. Ölçüm, ana dalga doğumlarını sayar. Dünya finalleri, elitler ve sonradan çağrılan refakatçiler ayrı olaylardır. [Seviye bazında doğum sayaçları](qa/phase9-control/campaign-routes.json) · [Dünya desteleri](../resources/balance/campaign.tres)

| Aile | Oyuncunun gördüğü davranış | Karşılık |
|---|---|---|
| Grunt / Piyade | Dış halkadan yaklaşır, ayrılan yerde durur, hazırlanıp düzenli vurur | Yaklaşırken ateş et veya kalkan bölümüne yönelen saldırıyı karşıla |
| Runner / Koşucu | Düşük canla hızla temas mesafesine girer | Ateş önceliği veya Frost |
| Tank | Yavaş ilerler, zırhı hafif ateşi azaltır ve ağır temas darbesi vurur | Delici Railgun |
| Swarm / Sürü | Aynı yönden birkaç küçük gemi girer ve ayrı temas konumlarına dağılır | Plasma, Scatter, Tesla veya Orbital Blades |
| Berserker / Öfkeli | Canı %55’in altına düşünce yaklaşma ve toparlanma hızı 1,65 katına çıkar | Tehdidi dağıtmadan bitir |
| Bomber / Bombacı | Yakına ulaştığında fitili görünür, patlama tek darbe verir | Fitil sırasında hedef değiştir veya kalkanla engelle |
| Shooter / Nişancı | Yaklaşır, yaklaşık 304 birimde durur, iki saldırı sonrasında konum değiştirir | Yakın hat ile menzilli tehdidi tart |
| Sniper / Keskin nişancı | 386 birimde yüksek hasarlı, uzun uyarılı atış hazırlar | İşaretlendiğinde elle öncelik ver |
| Artillery / Topçu | İşaretli alana yavaş bir mermi yollar, patlama yalnız işaretli bölge gövdeyi kapsıyorsa hasar verir | Atış öncesi imha veya mermiye kalkan |
| Summoner / Çağırıcı | Ömrü boyunca en fazla üç sürü üyesi çağırır, dalga başına ek sınır beştir | Sürü büyümeden destek hattına ateş et |
| Support / Destek | Yakındaki yaralı müttefike en fazla beş can ve kısa hız desteği verir | Ana hedef yerine destek gemisini seç |
| Prizma ve elitler | Prizma kapalıyken hasarı azaltır. Elit düşmanlar daha dayanıklı ve daha güçlüdür | Zayıf nokta açıldığında yoğunlaştırılmış ateş |

Doğma, yaklaşma, konum değiştirme, hazırlık, saldırı, toparlanma, sersemleme ve ölüm durumları ayrı işlenir. Saldırı hasarı hazırlığın sonunda bir kez verilir. İç halkada 12 ayrı saldırı noktası vardır. Dolu halkada yaklaşanlar sonraki halkada bekler ve boşalan konumu alır. Komşular 112 birimlik uzamsal hücrelerden alınır. Ayrışma güncellemesi düşmanlara farklı fizik adımlarında uygulanır. Mermi, alan, zincir ve iyileştirme sorguları aynı ızgarayı kullanır. [Yapay zekâ](../scripts/enemies/wave_director.gd) · [Izgara](../scripts/enemies/enemy_grid.gd) · [Aile kaynakları](../resources/enemies/)

Yörünge kalkanı temas yönünü örtüyorsa bir dayanıklılık harcar, darbeyi engeller, standart düşmanı 36 birim geri iter ve 0,30 saniye sersemletir. Aynı düşman 2,6 saniye içinde yeniden itilemez. Kalkan düşmandan can eksiltmez. Yörünge bıçakları yaklaşan düşmanlara ayrı bir hasar kaynağıdır. Menzilli saldırı hazırlığı çizgiyle, temas tehdidi iç halkadaki kırmızı yayla, topçu hedefi görünür daireyle gösterilir. Seçili düşmanın ailesi ve saldırıya hazırlanma durumu öğretici sonrasında HUD’da görünür.

Warden ve Architect dış mesafeden başlar. %66 ve %32 can eşiklerinde refakatçi çağırır, koruyan gemi açığa yerleşir. Açık zayıf nokta penceresi 1,65 saniyedir. İlk refakatçi yenildikten sonra komutan çekirdeğe yaklaşır ve temas saldırısına geçer. Son evre yakın ve uzak saldırılar arasında değişir. Saldırı biçimi uyarı başladığında sabitlenir. Refakatçi uyarı sırasında ölürse gösterilen uzak salvo tamamlanır, komutan temas darbesini ancak yaklaştıktan sonra hazırlayabilir. Architect bu evrede alan bombardımanı da yapabilir. Boss Rush’ta her beşinci komutan elit olur. İki öldürme arasındaki güç seçimi ve altı canlık onarım uzun merdivende risk yönetimini etkiler.

Araştırma ve üretim aynı düşman simülasyonunu kullanır. Normal savaş üst sınırı aynı anda 30 aktif düşmandır. Bellek nesneleri yeniden kullanılır. Her doğumun yeni kimliği vardır, güdümlü mermi ve boss bağlantıları eski bir hedefin yerini alan düşmanı izleyemez. Gemiler aynı atlasın farklı hücrelerinden çizilir. Araştırma aracında sınır yalnız ölçüm amacıyla 30/60/100/150’ye çıkarılır. [Özgün gemi atlası](../assets/art/enemy_fleet.svg) · [Windows ve Android stres sonuçları](PHASE_09_CONTROL_UPDATE.md)

Kostüm hakları yerel profilden çözülür. Kostüm paleti ve sesleri normal ateş, kritik, imha, zincir, kalkan, boss zaferi ve karşılaşma tamamlamaya bağlanır. Yoğunluk ve arka plan ayrıntıları çizim kalitesine uyar. Fizik 60 Hz çalışır.

## Kanıt ve ölçüm sınırı

Ana sahnede basılı tutma, bırakma, mermi uçuşu, fare, ikinci parmak, merkez ölü bölgesi, menüler, odak kaybı, reklam ve ödeme dönüşleri sınanır. Kariyer pilotu gerçek dokunma ve sürükleme olayları gönderir. Azami ekipmanlı hareketsiz profiller için hasar, yenilgi, kredi ve yıldız ayrı kaydedilir. [0.9.1 kontrol ve performans raporu](PHASE_09_CONTROL_UPDATE.md)
