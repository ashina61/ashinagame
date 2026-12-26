# Arayüz standardı

Oyun **dikeydir**. Ölçüler 600×1332 görünümün mantıksal pikselleridir (dar telefon: 600 genişlik
sabit, boy değişir). Renk, yazı ve düğmeler `scripts/ui/ui_theme.gd` (HUD, savaş ekranları) ile
`scripts/ui/tall_skin.gd` + `paper.gd` (sayfalar) içindedir; ittifak ve hisar sayfaları
`scene_parts.gd` parçalarıyla çizilir.

| Öğe | Kural |
| --- | --- |
| Yazı tipleri | Başlık Alegreya Bold, metin Alegreya Sans (500/700); SIL OFL, `assets/fonts/` |
| En küçük yazı | 17 (yalnız resim altı adları, iki satıra bölünür); metin 20 ve üstü; düğme 22 ve üstü |
| Dokunma alanı | En az 60 yükseklik. Üst şeritteki küçük yazılar `touch_button.gd` `reach` ile büyütülür |
| Sayılar | Binlik nokta (12.345), kısaltma virgüllü: 100,5B (bin), 1,2M (milyon) |
| Uzun ad | Ad kesilir, yanındaki sayaç ve ok hiç kesilmez |
| Sayfa | Resimli bir sahne gibi durur: alt alta düğme yığını, düz yazı listesi, mor renk yok |
| Simge | Boyanmış çizim (`tools/gorsel/sehir3d/simge.py`); düz çizgi simge, uygulama simgesi yok |
| Tehlike | Kırmızı düğme, ikinci dokunuş ister ve neyin kaybedileceğini söyler |
| Geri tuşu | Hiçbir zaman bir şey kaybettirmez: sayfayı kapatır ya da sorar, sorduysa vazgeçer |
| Sözler | "Talim": kayıpsız deneme savaşı. Kışla işi: "yetiştirmek" |
| Güvenli alan | Çentik payı `DisplayServer.get_display_safe_area()` ile |

Denetim: `tests/tasma_smoke.gd` (taşan yazı), `touch_smoke.gd` (dokunma), `hud_smoke.gd`, `back_smoke.gd`.
