# Arayüz standardı

Bütün arayüz `scripts/ui/ui_theme.gd` üzerinden çizilir. Ölçüler 1280×720 referans
görünümün mantıksal pikselleridir; telefonda görüntü yaklaşık 1,5 kat büyür.

| Öğe | Kural |
| --- | --- |
| Yazı tipleri | Başlıklar Alegreya Bold, metin Alegreya Sans (500/700); SIL OFL, `assets/fonts/` |
| Rakamlar | Eşit genişlikli, düz rakamlar (`lnum`, `tnum`); sayaçlar kıpırdamaz |
| En küçük yazı | 20 (ipucu, alt bilgi); metin 23; düğme 24; başlık 30 |
| Dokunma alanı | Düğmeler en az 60 yüksekliğinde; kaydırıcı tutamağı 40 |
| Ekran düzeni | Üst şerit: şehir adı + kaynaklar ve saatlik üretim. Sol: Ada/Şehir, Divan, Medrese. Sağ üst: süren inşaat. Alt: seçili şeyin paneli |
| Bildirim | Önemli olaylar üstte 2 sn görünen kısa bildirimle doğrulanır |
| Güvenli alan | Çentikli telefonlarda sol/sağ kenar boşluğu `DisplayServer.get_display_safe_area()` ile ayarlanır |
| Renk | Koyu espresso zemin, bronz kenar, krem yazı, kiremit ana düğme; uyarı somon |
