# İstenen görseller

Bütün görseller **Payitaht'a özel** üretilmeli. Başka oyundan (özellikle
Ikariam'dan) görsel, çizim, kırpma ya da "benzerini yap" diye referans
kullanılmaz; mağaza ret sebebidir.

## Genel kurallar

| Kural | Değer |
| --- | --- |
| Biçim | PNG, şeffaf arka plan (RGBA). Zeminler WebP olabilir |
| Bakış | 2:1 izometrik (zemin kenarları yatayla ~26,5°). Kamera güneyden bakar |
| Işık | Sol üstten sıcak güneş; kısa, yumuşak gölge sağ alta düşer |
| Renk | Krem taş, kum beji, koyu kahve, mat bronz, kurşuni kubbe, kiremit çatı. Neon ve kalın siyah kontur yok |
| Stil | Mevcut `assets/buildings/palace_lvl1.png` ve `divan_lvl1.png` ile aynı el: yarı gerçekçi, temiz, mobilde küçükken de okunur |
| Dosya adı | Aşağıdaki tablodaki ad, küçük harf, Türkçe karakter yok |

Göndermek için: dosyaları bir zip yap, sohbete ekle ya da depoya `assets/gelen/` klasörüne yükle.
Ben yerine koyar, oyunda nasıl durduğunun ekran görüntüsünü gösteririm.

## 1. Binalar (en önemli)

Her bina 256 × 256 px tuval. Binanın zemin taban elması tuvalde şu noktalara
oturmalı: sol (38, 186), üst (128, 141), sağ (218, 186), alt (128, 231).
Yani bina tuvalin alt ortasında 180 × 90 px'lik bir elmas üstünde durur,
yukarı doğru en fazla tuvalin tepesine kadar yükselir.
Daha net olsun dersen aynı oranlarla 512 × 512 de olur (her sayıyı 2 ile çarp).

Her bina **3 kademe**: `_lvl1` (1–5. seviye, küçük ve sade), `_lvl6`
(6–12. seviye, büyümüş, daha süslü), `_lvl13` (13+. seviye, görkemli). Taban aynı kalır.

| Dosya | Bina | Ne görünmeli | Var mı |
| --- | --- | --- | --- |
| `palace_lvl*.png` | Payitaht Sarayı | Kubbeli, avlulu saray, bayrak | lvl1 var |
| `divan_lvl*.png` | Divan-ı Hümayun | Kubbe altı, revaklı yönetim binası | lvl1 var |
| `bedesten_lvl*.png` | Bedesten | Çok kubbeli kapalı çarşı | lvl1 var |
| `kisla_lvl*.png` | Kışla | Avlulu, uzun kışla, sancak | lvl1 var |
| `medrese_lvl*.png` | Medrese | Avlu çevresinde odalar, küçük kubbeler | lvl1 var |
| `ambar_lvl*.png` | Ambar | Taş depo, çuvallar, fıçılar | lvl1 var |
| `surlar_lvl*.png` | Surlar | Kapı ve iki burç | lvl1 var |
| `tersane_lvl*.png` | Tersane | Kıyıda atölye, suya uzanan kızak, yarım gemi | lvl1 var |
| `kahvehane_lvl*.png` | Kahvehane | Ahşap cumbalı, önünde tabureler, asma | **yok** |
| `hamam_lvl*.png` | Hamam | Küçük kubbeler üstünde fil gözleri (cam delikler) | **yok** |
| `iskele_lvl*.png` | İskele | Ahşap iskele, vinç, sandıklar, bağlı küçük tekne (kıyı arsası) | **yok** |
| `kervansaray_lvl*.png` | Kervansaray | Kale gibi kapalı avlu, büyük taç kapı, deve | **yok** |
| `hafiyehane_lvl*.png` | Hafiyehane | Sıradan görünen dar ev, kapalı kepenkler, fener | **yok** |

**Öncelik:** önce eksik 5 binanın `_lvl1`'i, sonra hepsinin `_lvl6` ve `_lvl13`'ü.

## 2. Ada görünümü

| Dosya | Boyut | Ne görünmeli |
| --- | --- | --- |
| `map/ada_zemin.webp` | 2048 × 1366 | Kuşbakışı izometrik ada: kumsal, çimen, birkaç tepe, deniz kenarı. Üstünde bina/yol yok |
| `map/sehir_kucuk.png` | 256 × 256 | Adadaki bir şehrin küçük hali (3–4 ev, bayrak direği). 1–5. seviye |
| `map/sehir_orta.png` | 256 × 256 | 6–12. seviye: sur parçası, kubbe |
| `map/sehir_buyuk.png` | 256 × 256 | 13+: minareli, surlu küçük şehir |
| `map/yuva_bos.png` | 256 × 128 | Boş şehir yeri: düzlenmiş toprak, kazık |
| `map/ocak_koru.png` | 256 × 256 | Koru (kereste): ağaçlar, kesilmiş kütükler |
| `map/ocak_tas.png` | 256 × 256 | Taş Ocağı (mermer): beyaz taş blokları |
| `map/ocak_kahve.png` | 256 × 256 | Kahve Bahçesi: kahve fidanları, çuval |
| `map/ocak_cini.png` | 256 × 256 | Çini Atölyesi: fırın, mavi-beyaz çiniler |
| `map/ocak_guherchile.png` | 256 × 256 | Güherçile Ocağı: sarımtırak kaya, fıçılar |
| `map/abide_kandil.png` | 256 × 384 | Kandil Kulesi (deniz feneri) |
| `map/abide_saat.png` | 256 × 384 | Saat Kulesi |
| `map/abide_sebil.png` | 256 × 256 | Sebil |
| `map/abide_rasathane.png` | 256 × 384 | Rasathane |

Ocakların her biri için seviye büyüdükçe 3 kademe (`_1`, `_2`, `_3`) olursa çok iyi olur; ilk etapta tek kademe yeter.

## 3. Dünya haritası

| Dosya | Boyut | Ne görünmeli |
| --- | --- | --- |
| `map/deniz_doku.webp` | 512 × 512 | Döşenebilir (kenarları birleşen) deniz dokusu, koyu lacivert-yeşil |
| `map/dunya_ada_1.png` … `_4.png` | 384 × 256 | Uzaktan görünen 4 farklı ada şekli |
| `map/gemi_sayka.png` | 128 × 128 | Seyir halindeki şayka (8 yön olursa harika, yoksa tek) |

## 4. Simgeler (UI)

64 × 64 px, şeffaf, sade, kalın hatlı, küçük boyda da okunur. SVG de olur.

| Dosya | Simge | Var mı |
| --- | --- | --- |
| `ui/wood.svg` | Kereste | var |
| `ui/marble.svg` | Mermer | var |
| `ui/gold.svg` | Akçe | var |
| `ui/population.svg` | Nüfus | var |
| `ui/kahve.png` | Kahve (çekirdek/çuval) | **yok** |
| `ui/cini.png` | Çini (mavi-beyaz karo) | **yok** |
| `ui/guherchile.png` | Güherçile (sarı kristal/fıçı) | **yok** |
| `ui/ilim.png` | İlim (açık kitap, kalem) | **yok** |
| `ui/memnuniyet.png` | Memnuniyet (gülen yüz yerine lale) | **yok** |
| `ui/zaman.png` | Süre (kum saati) | **yok** |
| `ui/sayka.png` | Şayka | **yok** |

## 5. Birlik portreleri

Her biri 256 × 256, yarım boy ya da tam boy, sade arka plan (açık kum rengi).
Kartlarda ve savaş raporunda kullanılacak.

Kara: `azap`, `kemankes` (okçu), `lagimci`, `yeniceri`, `humbaraci`, `sipahi` (atlı), `cerrah`, `topcu`.
Deniz: `ates_kayigi`, `kadirga`, `bastarda`, `kalyon`. Casus: `hafiye`.

Dosya adı: `units/<ad>.png`, örn. `units/yeniceri.png`.

## 6. Uygulama simgesi ve açılış

| Dosya | Boyut | Not |
| --- | --- | --- |
| `icon/ikon.png` | 1024 × 1024 | Mağaza simgesi. Kenarlara kadar dolu, yazısız; ör. kubbe + hilal + deniz |
| `icon/ikon_on.png` | 1024 × 1024 | Android uyarlanabilir simge ön katmanı: şeffaf, ortadaki 660 px daire içinde |
| `icon/ikon_arka.png` | 1024 × 1024 | Arka katman: düz renk/doku |
| `icon/acilis.png` | 2400 × 1080 | Açılış ekranı, yatay; ortası önemli (kenarlar kırpılabilir) |
| `store/tanitim.png` | 1024 × 500 | Play Store öne çıkan görsel |

## 7. Ses (sonra)

Hepsi OGG, telifsiz ya da senin ürettiğin:
düğme tıklama, inşaat başladı, inşaat bitti, para/kaynak, savaş borusu (mehter esintili),
gemi çanı; 2–3 dakikalık döngülü fon müziği (ney, ud, kanun; mehter değil, sakin).
