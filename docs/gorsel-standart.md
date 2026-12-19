# Aşama 2 — Saray ve ada zemini provası

Payitaht Sarayı ve ada zemini görsel referanstır. İlk seride Divan-ı Hümayun,
Bedesten, Kışla, Medrese ve Ambar aynı temele oturtuldu. 24 slot ve ekonomi korunur. Tersane güneydoğu kıyısına, Surlar batı
çeperine taşındı; diğer 22 koordinat değişmedi.
Görseller Payitaht için üretildi; başka oyundan dosya alınmadı.

| Kural | Referans |
| --- | --- |
| Bina dosyası | `assets/buildings/palace_lvl1.png`, 256 × 256, RGBA |
| Kamera | 2:1 ortografik izometri; zemindeki kenarlar ±½ eğimli |
| PNG tabanı | 180 × 90 px; yerleşim merkezi (128, 186) |
| PNG taban köşeleri | (38, 186), (128, 141), (218, 186), (128, 231) |
| Sahnede standart taban | 169 × 84,5 birim; zemin merkezi yuva merkezine oturur |
| Işık | Sol üstten sıcak ışık; kısa, yumuşak temas gölgesi |
| Renk | Krem taş, kum beji, espresso, mat bronz, kurşuni ve terracotta |
| Ada zemini | `assets/map/island_<kaynak>.svg` (tools/art/island_plan.py üretir), 1700 × 1000 dünya birimi, 1,5 kat çözünürlük; şehir yerleri, yollar, koru ve özel ocak zemine basılı |

Yeni sahne tabanı önceki boyutun 1,30 katıdır. Boş arsalar yazı yerine
ince bir elmas temel ve artı işareti gösterir. Tersanenin kara atölyesi ve suya uzanan iskelesi aynı sprite içindedir.
Surlar bir kapı ve iki burç ile temsil edilir; ada çevresini kuşatmaz. Gerçek binalarda
tıklama hem tabanda hem görünür çatıda çalışır. Diğer yuvaların tabanları
çatıdan önceliklidir. Gelişimin sonraki aşamaları aynı zemin merkezini ve
tabanı korumalıdır; yükseklik ve mimari detaylar değişebilir. Neon,
aşırı doygun yeşil ve kalın siyah kontur kullanılmaz.

`godot --path . -- --greybox` önceki gri sahneyi açar. Başlangıçtaki sekiz dolu yuva ve 16 boş arsa tamamlandı. Yollar, çevre
detayları ve arayüz cilası ayrı aşamadır.
