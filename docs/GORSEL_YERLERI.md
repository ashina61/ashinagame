# Hangi görsel nereye? (dosya adı = yer)

Kural tek: **dosyayı aşağıdaki adla gönder, oyun onu kendiliğinden kullanır.**
Şu an oyunda her yerde benim çizdiğim SVG yer tutucular var. Aynı adla bir `.png`
(ya da `.webp`) gelince oyun SVG yerine onu gösterir; kod değişmez. Ben yalnızca
dosyayı klasörüne koyar, Godot'ya tanıtır ve ekran görüntüsünü sana gösteririm.

Genel kurallar:
- Arka plan **şeffaf** PNG (zemin görselleri hariç).
- Yazı yok, logo yok, filigran yok.
- Tarz: `docs/VARLIKLAR.md` "Altın kurallar" (sıcak, elle boyanmış, net çizgili).
- Birden çok dosyayı tek zip yapıp gönderebilirsin.

## 1. Binalar — `assets/buildings/`

512×512, şeffaf. Taş temel elmasının genişliği 360 px, köşeleri y=372'de, ortası
x=256'da (örnek: `palace_lvl1.png`). Her bina 3 görünüm alabilir; **yalnız lvl1
gönderirsen** oyun ona seviye 6 ve 13'te sancak, avlu, fener ekler. lvl6 ve
lvl13 gelirse o seviyelerde çizdiğin görünüm çıkar.

| Bina | Seviye 1–5 | Seviye 6–12 | Seviye 13+ | Şu an |
|---|---|---|---|---|
| Payitaht Sarayı | `palace_lvl1.png` | `palace_lvl6.png` | `palace_lvl13.png` | ✅ boyalı |
| Divan-ı Hümayun | `divan_lvl1.png` | `divan_lvl6.png` | `divan_lvl13.png` | ✅ boyalı |
| Bedesten | `bedesten_lvl1.png` | `bedesten_lvl6.png` | `bedesten_lvl13.png` | ✅ boyalı |
| Tersane | `tersane_lvl1.png` | `tersane_lvl6.png` | `tersane_lvl13.png` | ✅ boyalı |
| Kışla | `kisla_lvl1.png` | `kisla_lvl6.png` | `kisla_lvl13.png` | ✅ boyalı |
| Medrese | `medrese_lvl1.png` | `medrese_lvl6.png` | `medrese_lvl13.png` | ✅ boyalı |
| Ambar | `ambar_lvl1.png` | `ambar_lvl6.png` | `ambar_lvl13.png` | ✅ boyalı |
| Surlar | `surlar_lvl1.png` | `surlar_lvl6.png` | `surlar_lvl13.png` | ✅ boyalı |
| Kahvehane | `kahvehane_lvl1.png` | `kahvehane_lvl6.png` | `kahvehane_lvl13.png` | SVG yer tutucu |
| Hamam | `hamam_lvl1.png` | `hamam_lvl6.png` | `hamam_lvl13.png` | SVG yer tutucu |
| İskele | `iskele_lvl1.png` | `iskele_lvl6.png` | `iskele_lvl13.png` | SVG yer tutucu |
| Kervansaray | `kervansaray_lvl1.png` | `kervansaray_lvl6.png` | `kervansaray_lvl13.png` | SVG yer tutucu |
| Hafiyehane | `hafiyehane_lvl1.png` | `hafiyehane_lvl6.png` | `hafiyehane_lvl13.png` | SVG yer tutucu |
| Korsan Kalesi | `korsan_kalesi_lvl1.png` | `korsan_kalesi_lvl6.png` | `korsan_kalesi_lvl13.png` | SVG yer tutucu |
| Baltacı Ocağı | `baltaci_ocagi_lvl1.png` | `baltaci_ocagi_lvl6.png` | `baltaci_ocagi_lvl13.png` | SVG yer tutucu |
| Taşçıbaşı | `tascibasi_lvl1.png` | `tascibasi_lvl6.png` | `tascibasi_lvl13.png` | SVG yer tutucu |
| Kahve Değirmeni | `kahve_degirmeni_lvl1.png` | `kahve_degirmeni_lvl6.png` | `kahve_degirmeni_lvl13.png` | SVG yer tutucu |
| Çinihane | `cinihane_lvl1.png` | `cinihane_lvl6.png` | `cinihane_lvl13.png` | SVG yer tutucu |
| Baruthane | `baruthane_lvl1.png` | `baruthane_lvl6.png` | `baruthane_lvl13.png` | SVG yer tutucu |
| Neccarhane | `neccarhane_lvl1.png` | `neccarhane_lvl6.png` | `neccarhane_lvl13.png` | SVG yer tutucu |
| Mimar Odası | `mimar_odasi_lvl1.png` | `mimar_odasi_lvl6.png` | `mimar_odasi_lvl13.png` | SVG yer tutucu |
| Sancakbeyi Konağı | `sancakbeyi_konagi_lvl1.png` | `sancakbeyi_konagi_lvl6.png` | `sancakbeyi_konagi_lvl13.png` | SVG yer tutucu |
| Cami | `cami_lvl1.png` | `cami_lvl6.png` | `cami_lvl13.png` | SVG yer tutucu |
| Antrepo | `antrepo_lvl1.png` | `antrepo_lvl6.png` | `antrepo_lvl13.png` | SVG yer tutucu |
| Tophane | `tophane_lvl1.png` | `tophane_lvl6.png` | `tophane_lvl13.png` | SVG yer tutucu |
| Nakkaşhane | `nakkashane_lvl1.png` | `nakkashane_lvl6.png` | `nakkashane_lvl13.png` | SVG yer tutucu |
| Fişekhane | `fisekhane_lvl1.png` | `fisekhane_lvl6.png` | `fisekhane_lvl13.png` | SVG yer tutucu |
| Kilerhane | `kilerhane_lvl1.png` | `kilerhane_lvl6.png` | `kilerhane_lvl13.png` | SVG yer tutucu |

## 2. Şehir zemini — `assets/map/`

2560×1440, şeffaf değil. Arsaların yeri değişmemeli: Gemini'ye
`docs/referans/yerlesim_plani_gemini.png` şemasını ver, "bu düzeni aynen boya" de.
Divan seviyesine göre 4 aşama:

| Dosya | Divan | Görünüm |
|---|---|---|
| `city_ground_1.png` | 1–4 | az ev, toprak yollar, ahşap çit, bostanlar |
| `city_ground_2.png` | 5–9 | taş sokaklar, taş rıhtım, alçak taş sur |
| `city_ground_3.png` | 10–15 | sıkışık evler, kuleli surlar |
| `city_ground_4.png` | 16+ | kulelerde sancaklar, servili çeşme meydanı |

Şimdiki SVG zeminde evler kırma çatılı ve pencereli (bazıları iki katlı), aralarda servi ve bahçeler, aşamaya göre 0–3 mahalle mescidi ve taş yollu şehirde sokak çeşmeleri var.

## 3. Düğme simgeleri — `assets/ui/icons/`

256×256, şeffaf, ortada tek nesne, kalın koyu kahve kontur, kenarda 16 px boşluk.

| Dosya | Nerede | Ne çizilecek |
|---|---|---|
| `ada.png` | Sol menü: adaya geç | yeşil ada, palmiye, küçük ev |
| `sehir.png` | Sol menü: şehre dön | kubbeli yapı ve evler |
| `dunya.png` | Sol menü: dünya haritası | pusula gülü |
| `divan.png` | Sol menü: Divan | sütunlu, kubbeli yönetim binası |
| `medrese.png` | Sol menü: Medrese / araştırma | açık kitap ve divit |
| `seferler.png` | Sol menü: Seferler | çapraz iki kılıç |
| `raporlar.png` | Sol menü: Raporlar, Diplomasi | mühürlü ferman tomarı |
| `ayarlar.png` | Sol menü: Profil ve ayarlar | pirinç çark |
| `kapat.png` | Pencereleri ve seçimi kapatır | çarpı işareti |
| `bilgi.png` | Seçili binanın ansiklopedi sayfası | soru işareti |
| `memnuniyet.png` | Divan: memnuniyet | gül |
| `yolsuzluk.png` | Divan: yolsuzluk | akçe kesesi |
| `artis.png` | Divan: nüfus artışı | yukarı ok ve insan |
| `yukselt.png` | Yükselt düğmesi | yukarı bakan altın ok |
| `insa.png` | İnşa Et düğmesi | çekiç |
| `yonet.png` | Yönet düğmesi | anahtar |
| `iptal.png` | İptal düğmesi | kırmızı yasak işareti |
| `git.png` | Adaya git, Kaynak gönder, Sancak kur | yelkenli gemi |
| `saldir.png` | Saldır, Yağma et | kırmızı kalkan üstünde kılıç |
| `iktisat.png` | Medrese sekmesi, iktisat araştırmaları | terazi |
| `ilim.png` | Medrese sekmesi, Araştır düğmesi | usturlap |
| `denizcilik.png` | Medrese sekmesi | çapa |
| `harp.png` | Medrese sekmesi, Ordu sekmesi, Yetiştir | sorguçlu miğfer |
| `kaynaklar.png` | Genel bakış: Kaynaklar sekmesi, bağış | dolu çuval |
| `piyade.png` | Ön saf birlikleri, Asker gönder | kalkan ve mızrak |
| `okcu.png` | Uzak menzil birlikleri | yay ve ok |
| `topcu.png` | Kuşatma birlikleri | tekerlekli top |
| `suvari.png` | Kanat birlikleri | at başı |
| `gemi.png` | Gemiler, abluka, şayka al | yelkenli savaş gemisi |
| `destek.png` | Destek birlikleri (aşçı, cerrah...) | ordu çadırı |
| `hafiye.png` | Hafiye, casus raporu | göz |
| `onay.png` | Kaydet, Açık, kazanılan rapor, tamamlandı | yeşil tik |
| `kilit.png` | Kilitli / yetersiz düğmeler | asma kilit |
| `kalem.png` | Düzenle | divit kalem |
| `odul.png` | Günlük ödül, bereket | hazine sandığı |
| `geri.png` | Geri çekil, geri çağır, listeye dön | sola ok |
| `ses.png` | Ses ayarı | hoparlör / dalga |
| `sancak.png` | Sancak kur | hilalli kırmızı sancak |
| `anlasma.png` | Anlaşmalar, diplomasi, mektup | mühürlü iki tomar |
| `sure.png` | Bedellerde süre, süren inşaat | kum saati |
| `el.png` | Vezir'in yol gösteren eli (aşağıyı gösterir) | işaret parmağı aşağıda, beyaz eldivenli el |

## 4. Kaynak simgeleri ve danışmanlar — `assets/ui/`

| Dosya | Boyut | Nerede |
|---|---|---|
| `wood.png`, `marble.png`, `gold.png`, `population.png` | 128×128 | sağ üst kaynaklar, bedeller |
| `kahve.png`, `cini.png`, `guherchile.png` | 128×128 | sağ üst (şehirde varsa), bedeller |
| `vezir.png` | 256×256, yuvarlak çerçeveye sığacak | sol alt, tavsiye veren Vezir (sarıklı, ak sakallı) |
| `advisor_kethuda.png`, `advisor_serasker.png`, `advisor_muderris.png`, `advisor_reisulkuttap.png` | 256×256, yuvarlak çerçeveye sığacak | sağ üst danışmanlar |

## 5. Ada ve dünya — `assets/map/`

| Dosya | Boyut | Nerede |
|---|---|---|
| `island_mermer.png`, `island_kahve.png`, `island_cini.png`, `island_guherchile.png` | mevcut SVG ile aynı oran | ada haritası (özel kaynağa göre) |
| `town_1.png` … `town_4.png` | 256×256, şeffaf | adadaki şehirler, küçükten büyüğe |
| `eskiya.png` | 256×256, şeffaf | Eşkıya Yatağı |
| `abide_<ad>.png` (8 tane, adlar klasörde) | 256×256, şeffaf | ada abideleri |
| `world_sea.png` | mevcut SVG ile aynı oran | dünya haritası |

## 6. Birlik portreleri — `assets/units/`

256×256, şeffaf, belden yukarı ya da gemi yandan. Gelince Kışla/Tersane listelerinde
türün simgesi yerine bu portre çıkar.

| Birlik | Dosya |
|---|---|
| Azap | `azap.png` |
| Kemankeş | `kemankes.png` |
| Lağımcı | `lagimci.png` |
| Yeniçeri | `yeniceri.png` |
| Humbaracı | `humbaraci.png` |
| Sipahi | `sipahi.png` |
| Cerrah | `cerrah.png` |
| Topçu | `topcu.png` |
| Ateş kayığı | `ates_kayigi.png` |
| Kadırga | `kadirga.png` |
| Baştarda | `bastarda.png` |
| Kalyon | `kalyon.png` |
| Hafiye | `hafiye.png` |
| Aşçı | `asci.png` |
| Mancınık | `mancinik.png` |
| Deli | `deli.png` |
| Tüfekçi | `tufekci.png` |
| Şahi Topu | `sahi.png` |
| Çektiri | `cektiri.png` |
| Levazım Gemisi | `levazim.png` |
| Mavna | `mavna.png` |

## 7. Arayüz çerçeveleri — `assets/ui/frames/`

Bunlar **2 kat büyük** çizilir (oyun yarı boyda gösterir, telefonda keskin dursun diye).
Kenar süsleri köşelerde kalmalı; orta kısım düz olmalı çünkü uzatılır.

| Dosya | Boyut (2x) | Nerede | Ne çizilecek |
|---|---|---|---|
| `capsule.png` | 240×84 | sağ üst kaynaklar, inşaat sırası | altın çerçeveli lacivert hap, ince turkuaz iç çizgi |
| `plaque.png` | 200×100 | sol üst oyuncu levhası | lacivert levha, altın kenar, altta turkuaz ve mercan şerit |
| `medallion.png` | 192×192 | menü düğmeleri | altın halka, çini mavisi mine, perçinler |
| `medallion_active.png` | 192×192 | Yükselt gibi ana düğme | aynı halka, mercan kırmızısı mine |
| `medallion_teal.png` | 192×192 | Yönet/Araştır, Ada | aynı halka, turkuaz mine |
| `medallion_dark.png` | 192×192 | kapat, bilgi, ayarlar, Vezir ve danışmanların arkası | aynı halka, lacivert mine |
| `panel.png` | 256×256 | pencereler | lacivert zemin, turkuaz ve mercan çini bordür, altın kenar, köşelerde lale |
| `crest.png` | 360×120 | pencere başlığının arkasındaki sivri kemer (tek parça) | altın kenarlı sivri kemer, ortada lale |
| `row.png` | 96×80 | pencerelerdeki liste satırları | lacivert kutu, altın ince kenar, altta turkuaz çizgi |
| `sheet.png` | 128×128 | alttan açılan inşa şeridi | lacivert zemin, üstte altın-turkuaz-mercan çini bandı |
| `card.png`, `card_locked.png` | 120×160 | inşa şeridindeki resimli kartlar | krem kart, altın kenar (kilitli: gri) |
| `button.png`, `button_pressed.png` | 120×96 | sıradan düğmeler | altın kenarlı turkuaz-lacivert düğme (basılı: içe gömük) |
| `button_primary.png`, `button_primary_pressed.png` | 120×96 | Yükselt gibi ana düğmeler | altın kenarlı mercan kırmızısı düğme |
| `button_disabled.png` | 120×96 | kullanılamayan düğmeler | soluk gri-lacivert |
| `ribbon.png` | 480×96 | pencere başlıkları, bildirimler | uçları katlı kırmızı kurdele, altın kenar |
| `scroll.png` | 200×120 | Vezir'in tavsiyesi | açık parşömen tomar, iki yanda altın sap |

## Armalar — `assets/ui/emblems/`

128×128, şeffaf, krem renkli tek parça siluet (oyun arkasına bayrak rengini koyar). Profil sayfasında seçilir, sol üstteki profil plakasında görünür.

| Dosya | Ne çizilecek |
|---|---|
| `hilal.png` | hilal |
| `yildiz.png` | sekiz köşeli yıldız |
| `lale.png` | lale |
| `nar.png` | nar |
| `selvi.png` | servi ağacı |
| `gemi.png` | kadırga |
| `kule.png` | burç |
| `pala.png` | pala |
| `kalkan.png` | kalkan |
| `kartal.png` | kartal |

## Sayfa karakterleri — `assets/ui/characters/`

Büyük pencereler (Divan, Medrese, Kışla, Tersane, Bedesten…) tam ekran sayfadır; solda kemerin içinde bir karakter durur ve konuşur. Dosya gelene kadar yuvarlak danışman resmi görünür; PNG gelince kendiliğinden yerine oturur.

768×1024 PNG, şeffaf, belden yukarı, hafif yana dönük; binalarla aynı tarz (temiz çizgi film, kalın koyu kontur, yumuşak gölge). Gerçek bir tarihi kişiye benzemesin. Beşi aynı oturumda çizilsin.

| Dosya | Kim | Hangi sayfada |
|---|---|---|
| `vezir_boy.png` | Vezir: sarık, kürklü kaftan, ak sakal | Divan, şehirler, ayarlar, ansiklopedi ve diğerleri |
| `muderris_boy.png` | Müderris: kitaplı âlim | Medrese |
| `serasker_boy.png` | Serasker: zırhlı, sorguçlu | Kışla, seferler, raporlar, Tophane |
| `kaptan_boy.png` | Kaptan-ı derya | Tersane, korsanlık |
| `tuccar_boy.png` | Tüccar | Bedesten, iskele, yük gönderme |
| `reisulkuttap_boy.png` | Reisülküttap (isteğe bağlı) | Diplomasi, anlaşmalar |

Vezir resmi açılıştaki karşılama konuşmasında da kullanılır (`vezir_boy.png`).

## Açılış ekranı — `assets/ui/`

Oyun açılırken gelen ilk resim: gün batımında liman, tepede kubbeler ve minareler, denizde kadırgalar. Altta yükleme çubuğu ve "PAYİTAHT" yazısı oyun tarafından eklenir, resimde yazı olmasın. Komut: `docs/GEMINI_KOMUTLARI.md` 26. madde.

| Dosya | Boyut | Ne |
|---|---|---|
| `acilis.png` | 1920×1080, şeffaf değil | Açılış ve hikâye arka planı. Alt üçte biri sakin olsun (çubuk ve yazı oraya gelir) |

Gelene kadar `tools/art/opening_art.py` ile çizilmiş siluet (`acilis.svg`) görünür.
