# Görsel üretim rehberi (Gemini)

Bütün görseller Gemini ile, aşağıdaki komutlarla üretilir. Komutlar İngilizce,
çünkü resim modelleri İngilizceyi daha iyi anlıyor. Komutu olduğu gibi kopyala.

## Altın kurallar

1. **Tek tarz.** 1. adımdaki ana görseli seçtikten sonra, her yeni üretimde o
   görseli Gemini'ye **ek olarak yükle** ve komutun başına şunu yaz:
   `Match the exact art style, lighting, colors and level of detail of the attached image.`
2. **Arka plan.** Tek tek nesnelerde (bina, simge, birlik) arka plan
   **düz macenta (#FF00FF)** olsun. Arka planı ben temizlerim.
3. **Başka oyun yok.** Komutlara Ikariam ya da başka bir oyunun adını yazma,
   başka oyunun ekran görüntüsünü referans olarak yükleme.
4. **Yazı yok.** Görselde yazı, harf, logo, filigran olmasın. Varsa yeniden üret.
5. **En yüksek çözünürlük.** Dosyayı sıkıştırmadan, orijinal boyutuyla gönder.
6. Her görselden 2–4 deneme üret, en iyisini seç. Kararsızsan hepsini gönder.

Bütün komutların sonuna bu tarz satırını ekle (aşağıda `[TARZ]` diye geçiyor):

```
Premium mobile strategy game art, hand-painted digital illustration, isometric 2:1 projection, Ottoman Empire 16th century Aegean setting, warm afternoon sunlight from the top-left, soft ambient occlusion, rich painterly textures, cream limestone walls, terracotta roof tiles, lead-grey domes, crisp readable silhouettes, vibrant but natural colors, highly detailed, no text, no letters, no UI, no watermark.
```

---

## Adım 1: Ana tarz görseli (önce bunu yap)

Yatay (16:9). Oyunun bütün görünümünü bu belirleyecek.

```
A bird's-eye isometric view of a prosperous Ottoman harbor town on a sunny Aegean island. Cobblestone streets in a grid, a domed palace, a covered bazaar with many small domes, a madrasa with a courtyard, a stone warehouse, barracks with a parade ground, a shipyard with a galley under construction on the shore, a wooden pier with merchant ships, a stone city wall with a gate and towers, olive groves, cypress and stone pine trees on the hills behind, turquoise shallow water turning deep blue. [TARZ]
```

## Adım 2: Şehir zemini (boş arsalı)

Yatay (16:9). Binalar bunun üstüne yerleşecek, o yüzden **arsalar boş** olmalı.
Ana görseli ekle.

```
Match the exact art style, lighting, colors and level of detail of the attached image. The same Ottoman harbor town ground seen from the same isometric angle, but completely EMPTY of buildings: only terrain, cobblestone roads in an isometric grid, and about 20 empty flat diamond-shaped paved stone building plots separated by the roads. Three empty plots sit on a stone harbor quay next to the sea at the bottom right. On the left edge a stone city wall with an empty gap where a gate will stand. Sea along the bottom-right, hills with stone pines, olive trees and cypresses at the top and left, small farm fields at the bottom left. No houses, no buildings, no people, no ships. [TARZ]
```

## Adım 3: Binalar (seçilen tarz: elle boyanmış, `docs/referans/divan_boya.jpg`)

Kare (1:1). Her bina **tek başına**, küçük elmas biçimli taş temelin üstünde.
`divan_boya.jpg` görselini ek olarak yükle. Kalıp:

```
Match the exact art style, camera angle, lighting, colors and level of detail of the attached image. A single <BİNA AÇIKLAMASI>, on a tight diamond-shaped paved stone foundation only slightly larger than the building, so the building fills most of the foundation. Hand-painted premium mobile game building art, true isometric orthographic camera, painterly textures, strong warm sunlight from the top-left with deep soft shadows, high contrast, vivid colors, no outlines, highly detailed. No crescents or finials on the roofs. Centered with margin, flat solid magenta (#FF00FF) background, no text, no watermark.
```

| Dosya adı | Bina | Açıklama (İngilizce, komuta yapıştır) |
| --- | --- | --- |
| `palace` | Saray | `Ottoman palace with a large central lead dome, arcaded courtyard, two slender towers and a red banner` |
| `divan` | Divan (belediye) | `Ottoman imperial council hall with a portico of columns, three small domes and a wide stone stair` |
| `bedesten` | Bedesten (pazar) | `Ottoman covered bazaar with rows of small lead domes, striped awnings, crates and spice sacks at the entrance` |
| `medrese` | Medrese (araştırma) | `Ottoman madrasa: domed cells around an inner courtyard with a fountain, a library tower` |
| `ambar` | Ambar (depo) | `Ottoman stone warehouse with heavy wooden doors, stacked barrels, timber and grain sacks` |
| `kisla` | Kışla | `Ottoman janissary barracks: long two-storey building, parade ground with a weapon rack and a red banner` |
| `tersane` | Tersane | `Ottoman shipyard on the shore: arched stone workshop and a slipway with a half-built wooden galley reaching into the water` |
| `iskele` | İskele (liman) | `Ottoman harbor pier: wooden jetty on stone piles, a wooden crane, cargo crates, a small moored merchant boat` |
| `surlar` | Sur kapısı | `Ottoman stone city gate with two round towers, crenellations and a heavy wooden door` |
| `kahvehane` | Kahvehane (meyhane karşılığı) | `Ottoman coffeehouse with a wooden bay window, a grapevine pergola, low stools and copper coffee pots outside` |
| `hamam` | Hamam | `Ottoman bathhouse with several small domes pierced by glass lights and a steaming chimney` |
| `kervansaray` | Kervansaray (kültür) | `Ottoman caravanserai: fortified courtyard building with a grand carved portal and a resting camel` |
| `hafiyehane` | Hafiyehane (casus) | `inconspicuous narrow Ottoman house with closed wooden shutters, a hanging lantern and a hidden side door` |

## Adım 4: Ada ve dünya

| Dosya adı | Oran | Komut (sonuna `[TARZ]`, ana görseli ekle) |
| --- | --- | --- |
| `ada_zemin` | 16:9 | `An isometric view of a whole small Aegean island surrounded by turquoise sea: beaches, green hills, a pine forest on one side, a white marble quarry on the other, a lighthouse on a cape, and 16 empty flat clearings along the coast where towns will be placed. No towns, no buildings.` |
| `sehir_kucuk` / `sehir_orta` / `sehir_buyuk` | 1:1 | `A tiny Ottoman town seen from far away: (small: a few houses and a flag pole / medium: houses, a small dome and a wall / large: walled town with domes and a minaret), magenta background` |
| `ocak_koru` | 1:1 | `A forest logging camp: pines, stacked logs, a sawhorse, magenta background` |
| `ocak_tas` | 1:1 | `A white marble quarry cut into a hill with stone blocks, magenta background` |
| `ocak_kahve` | 1:1 | `A coffee plantation terrace with coffee shrubs and sacks, magenta background` |
| `ocak_cini` | 1:1 | `A tile workshop with a kiln and blue-and-white Iznik tiles drying, magenta background` |
| `ocak_guherchile` | 1:1 | `A saltpeter mine: yellowish rock, barrels, a wooden hoist, magenta background` |
| `deniz` | 1:1 | `Seamless tileable top-down deep Aegean sea water texture with gentle waves, no objects` |
| `dunya_ada_1..4` | 1:1 | `A small island seen from high above, four different shapes, magenta background` |

## Adım 5: Simgeler

Kare (1:1), **tek bir sayfada 3×3 simge** iste, ben keserim:

```
A 3x3 grid of game resource icons on a flat solid magenta background, each icon centered in its cell with margin: 1 timber logs, 2 white marble block, 3 gold akçe coins, 4 coffee beans sack, 5 blue Iznik tile, 6 yellow saltpeter crystals in a barrel, 7 open book with a quill (science), 8 red tulip (happiness), 9 hourglass. Glossy painted mobile game icon style, bold readable shapes, soft highlight from the top-left. [TARZ]
```

İkinci sayfa: `1 merchant ship, 2 crossed swords, 3 scroll with a wax seal, 4 crown, 5 hammer and chisel, 6 telescope, 7 cannon, 8 shield, 9 envelope`.

## Adım 6: Birlik portreleri

Kare (1:1), göğüsten yukarı portre, düz koyu bej arka plan. Kalıp:
`Bust portrait of an Ottoman <BİRLİK>, painted mobile game character card art, dramatic warm light. [TARZ]`

Azap (light infantry with a spear), Kemankeş (archer with a composite bow), Lağımcı (sapper with a pickaxe),
Yeniçeri (janissary with a tall white börk hat and musket), Humbaracı (grenadier with a bomb),
Sipahi (cavalryman with lance, on horse), Cerrah (field surgeon), Topçu (artilleryman beside a cannon),
Hafiye (spy in a dark cloak).
Gemiler için tam boy, yandan izometrik: Ateş kayığı (fire boat), Kadırga (galley), Baştarda (large galley), Kalyon (galleon).

Yeni birlikler: Aşçı (cook with a big copper cauldron), Mancınık (wooden trebuchet with its crew),
Deli (light horseman with leopard skin and wings on his shield), Tüfekçi (musketeer), Şahi Topu (giant bronze siege cannon).
Yeni gemiler: Çektiri (small oared war galley), Levazım Gemisi (supply ship with barrels and a red cross-less flag), Mavna (heavy armed galleass).

## Adım 6b: Danışman portreleri

Kare (1:1), göğüsten yukarı, yuvarlak madalyona sığacak biçimde ortada, düz macenta arka plan. Kalıp:
`Bust portrait of an Ottoman <DANIŞMAN>, friendly and wise expression, looking at the viewer, painted mobile game advisor portrait, warm light from the top-left, centered, flat solid magenta (#FF00FF) background. [TARZ]`

| Dosya adı | Danışman | Açıklama |
| --- | --- | --- |
| `advisor_kethuda` | Kethüda (şehir) | `city steward in a green kaftan and white turban, holding a large brass key and a ledger` |
| `advisor_serasker` | Serasker (ordu) | `army commander in a red kaftan and steel helmet with a red plume, hand on his sword hilt` |
| `advisor_muderris` | Müderris (ilim) | `elderly scholar with a white beard, large white turban and dark blue robe, holding an open book` |
| `advisor_reisulkuttap` | Reisülküttap (diplomasi) | `chief scribe in a purple kaftan holding a quill pen and a sealed scroll` |

## Adım 6c: Arayüz çerçeveleri

Bunlar düz yüzeyli, tekrarlanabilir parçalar; ben dokuz parçaya bölüp esnetirim. Yatay ya da kare,
**ortası boş ve sade** olsun ki üstüne yazı yazılabilsin. Kalıp:
`Mobile strategy game UI element, <PARÇA>, Ottoman Iznik style: deep navy blue enamel, turquoise and coral red tile border, gilded gold rim, tulip ornaments in the corners, flat front view, no perspective, centered, flat solid magenta (#FF00FF) background, no text. [TARZ]`

| Dosya adı | Parça | Açıklama |
| --- | --- | --- |
| `ui_plaque` | Oyuncu levhası | `a small horizontal name plaque, 2:1 wide, plain navy center, turquoise and coral stripe at the bottom` |
| `ui_chip` | Kaynak kutusu | `a small rounded horizontal pill for a resource counter, 3:1 wide, plain navy center, gold rim` |
| `ui_panel` | Pencere | `a large window frame with a plain navy center and an Iznik tile border, gilded rim, tulips in the corners, 16:10` |
| `ui_sheet` | İnşa şeridi | `a wide bottom strip, 6:1 wide, plain navy center, gold and turquoise tile band along the top edge` |
| `ui_button` | Düğme | `a rectangular game button, 3:1 wide, red lacquer with a gold border, plain center` |
| `ui_button_dark` | İkinci düğme | `the same button in turquoise and navy enamel with a gold border` |
| `ui_medallion` | Danışman çerçevesi | `an empty round gold medallion frame with a transparent-looking plain center` |
| `ui_tab` | Sekme | `a tab button shaped like a small banner, 3:1 wide, plain center` |

## Adım 7: Uygulama simgesi

Kare (1:1): `Mobile game app icon: a golden Ottoman dome with a crescent finial in front of a turquoise sea and sunset sky, bold and simple, fills the whole square, no text. [TARZ]`

## Gönderirken

**Dosya adları ve yerleri için `docs/GORSEL_YERLERI.md` tablosu geçerlidir** (aynı adla gelen PNG oyunda SVG'nin yerini kendiliğinden alır).

Dosyaları yukarıdaki adlarla adlandır (ör. `palace_kucuk.png`, `palace_orta.png`, `palace_buyuk.png`),
tek bir zip yap ve sohbete ekle. Her adımdan sonra gönderebilirsin; ben yerleştirip
oyundaki hâlinin ekran görüntüsünü gösteririm.

## FLUX.2 klein ile üretilenler

`assets/ui/kapak/*.webp`, `assets/map/abide_*.webp`, `assets/map/eskiya.webp`,
`assets/buildings/{haritahane,karaborsa,vakif_dairesi}_lvl1.png`. Model: FLUX.2 klein 4B, Apache 2.0. Araçlar: `tools/gorsel/`.
`assets/map/dunya/*`, `assets/map/yer_*.webp`, dikey ada zeminleri `assets/map/ada/*` ve halk, eylemciler, evler, sokak eşyaları `assets/map/halk/*` da aynı modelle üretildi.
Şehrin zeminleri (`city_ground*.webp`, 0.57'de yeniden, daha keskin) ve 31 binanın on hâli (`assets/buildings/*_lvl1`, `2`, `4`, `6`, `8`, `10`, `12`, `14`, `17`, `20` ve `liman/`) 0.34.0'da, on hâlleri 0.39.0'da Blender'la 3D kuruldu (kendi tariflerimiz, `tools/gorsel/sehir3d/`); taş, kiremit ve toprak dokularını aynı model boyadı.
Adalar (`assets/map/ada/*`), deniz haritası (`assets/map/dunya/*`, bulut ve yunus dışında), kasabalar, ocaklar, abideler, inşaat (`assets/map/santiye/*`), surlar (`assets/map/sur/*`; hendek ve zincir 0.57), şehir manzarası ve logo (`assets/ui/kapak/sehir.webp`, `payitaht.webp`, `assets/boot.png`) 0.35.0'da aynı 3D sahneden çizildi. Logonun harfleri Cinzel Black yazı tipinden (SIL OFL 1.1) kabartıldı; yazı tipinin kendisi oyunda yoktur.
Giriş ekranının düğmeleri (`assets/ui/premium/*`), madalyonlar (`assets/ui/frames/medallion*.webp`), kaynak simgeleri 0.31.0'da aynı modelle yeniden çizildi.
Giriş ekranının kapağı (`assets/ui/kapak/acilis.webp`: Kaptan, Serasker, Vezir, ordu ve donanma) 0.45.0'da aynı modelle, kendi danışman resimlerimiz örnek verilerek çizildi; yüzler uydurmadır. Hareket haritası `acilis_maske.webp`. `premium/oynat.svg` kendi çizimimizdir; mağazanın resmî logosu değildir.
Alt bar ve sol sütun simgeleri (`assets/ui/bar/*.webp`) Blender'da çizilir (0.35.0): `tools/gorsel/sehir3d/simge.py`, sonra `simge_son.py`. Usta, menü, kupa ve himaye simgesi SVG'dir.
Yeni armalar (`assets/ui/emblems/`: çapadan aslana 18 resim, 0.36.0) Blender'da çizilir: `tools/gorsel/sehir3d/arma.py`, sonra `arma_son.py`. İşgal ordusunun otağı, çadırları, kazanı ve askerleri (`assets/map/kusatma/*`): `ordugah.py` ve `insan.py`.
Yayınlarken Google Play giriş düğmesi için Google'ın kendi görsel kurallarına bakılmalı.
