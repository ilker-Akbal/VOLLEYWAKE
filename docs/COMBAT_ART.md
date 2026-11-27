# VOLLEYWAKE 0.10.0 görsel ve ses kaynakları

`tools/bake_combat.py` standart Python ile `assets/art/ordnance.svg`, `assets/art/station_hardware.svg` ve `assets/audio/combat/` altında on ateş ile dört temas sesi üretir. SVG'ler şekil, renk, gövde ve namlu katmanlarıyla düzenlenebilir. Sesler sabit tohumla gürültü, ton zarfı ve frekans süpürmesinden oluşturulur. `tools/bake_orbits.py` NumPy ve Pillow ile on özgün dünya arka planını `assets/art/orbit_horizons.webp` içine işler. Bu fazın yeni kaynaklarının tamamı VOLLEYWAKE için yerelde üretildi.

| Yön | Telefon ekranındaki etkisi |
| --- | --- |
| 0 · beyaz çekirdek | Turkuaz dış hat, uzunlamasına iz ve detaylı metal gövde. Parlak uç, koyu dünyalarda atışın yönünü gösteriyor. Oyunun varsayılanı. |
| 1 · çizgili gövde | İnce iç çizgiler ve daha açık zırh plakaları. Telefon ölçeğinde bir kısmı aynı piksel sırasına düşüyor. |
| 2 · hale | Daha geniş çevresel parıltı. Birbirine yakın dost atışlarının uçları daha zor ayrılıyor. |

`tests/combat_gallery.gd` üç seçeneği aynı karşılaşma durumundan çizer. Kalite, sarsıntı ve azaltılmış efektler simülasyon saatini veya isabeti değiştirmez. Ağır darbenin geri bildirimi kısa kamera hareketi ve mobil titreşimdir. Işın ucu en yakın gövdenin dairesi ile gerçek ışın kesişiminde durur. Aynı anda en fazla dokuz hasar sayısı görünür. [Oyundan görüntüler ve kare süreleri](PHASE_10_REPORT.md)
