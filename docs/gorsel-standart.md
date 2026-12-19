# Aşama 2 — Saray ve ada zemini provası

Bu bir görsel onay adımıdır. Yalnızca merkezdeki Payitaht Sarayı (Sv. 1)
ve ada zemini çizildi. Öteki 23 konum, koordinatlar ve ekonomi değişmedi.
Görseller Payitaht için üretildi; başka oyundan dosya alınmadı.

| Kural | Referans |
| --- | --- |
| Bina dosyası | `assets/buildings/palace_lvl1.png`, 256 × 256, RGBA |
| Kamera | 2:1 ortografik izometri; zemindeki kenarlar ±½ eğimli |
| PNG tabanı | 180 × 90 px; yerleşim merkezi (128, 186) |
| PNG taban köşeleri | (38, 186), (128, 141), (218, 186), (128, 231) |
| Sahnede standart taban | 130 × 65 birim; zemin merkezi yuva merkezine oturur |
| Işık | Sol üstten sıcak ışık; kısa, yumuşak temas gölgesi |
| Renk | Krem taş, kum beji, espresso, mat bronz, kurşuni ve terracotta |
| Ada zemini | `assets/map/island_ground.webp`, 1536 × 1024; nesne ve yollar zemine basılı değil |

Bina slotuna görsel atanmamışsa gri kutu ve yazı görünür. Sarayda
tıklama hem tabanda hem görünür çatıda çalışır. Diğer yuvaların tabanları
çatıdan önceliklidir. Gelişimin sonraki aşamaları aynı zemin merkezini ve
tabanı korumalıdır; yükseklik ve mimari detaylar değişebilir. Neon,
aşırı doygun yeşil ve kalın siyah kontur kullanılmaz.

`godot --path . -- --greybox` önceki gri sahneyi açar. Görsel prova
onaylanana kadar diğer binalar üretilmez.
