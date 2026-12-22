# Dikey oyunun eksik çizimleri (Gemini / ChatGPT, kopyala-yapıştır)

Toplam **12 görsel**. Köylerin, abidelerin ve yeni binaların yerinde şimdilik eldeki çizimlerden birleştirilmiş geçici resimler var; oyun boş durmaz. Sıra önem sırasıdır; ilk ikisi bitince bile ada haritası toparlanır.
Gelen görseli sohbete at: kesme, magentayı silme ve oyuna koyma işini Claude yapar.
Görselde yazı, düğme ya da çerçeve çıkarsa kullanma, yeniden üret: yazıları oyun kendisi basar.

> **Durum (22 Aralık 2026):** Kapaklar, abideler, eşkıya yatağı ve üç yeni bina FLUX.2 klein ile üretildi ve oyunda (`tools/gorsel/OKU.md`). Köyler eldeki bina çizimleriyle kaldı. Aşağıdaki komutlar yalnız yeniden çizmek istersen gerekir.

## 1. Ada köyleri ve eşkıya yatağı (1 görsel)

Oyundaki yeri: `assets/map/town_1..4` ve `eskiya` (160 × 130 oran, 4 kat büyük: 640 × 520).

```
Isometric 2:1 sprite sheet for a mobile strategy game, 16th-century Ottoman Mediterranean island.
FIVE separate small settlements in one row, evenly spaced, never touching, all with the same camera
and the same oval footprint: (1) a tiny hamlet of 3 cream stone houses with terracotta roofs,
(2) a village of 6 houses with a small mosque, (3) a town of 10 houses with a domed mosque and a
market, (4) a walled town with towers, a large domed mosque and a harbour gate, (5) a bandit camp
with dark tents, a wooden palisade, a watchtower and a campfire.
Readable at small size: clear silhouettes, few big shapes. Warm late-afternoon light from the upper
left, soft hand-painted detail, sand beige, terracotta, lead-grey domes, olive green trees.
NO ground tile, NO shadow on the ground, NO text, NO flags with symbols, NO black outlines.
Background: one flat solid magenta color #FF00FF, no gradient. Wide image, 5:1 row.
```

## 2. Ada abideleri (2 görsel, her birinde 4 abide)

Oyundaki yeri: `assets/map/abide_*` (120 × 150 oran, 4 kat büyük: 480 × 600). Ortak kısım:

```
Isometric 2:1 sprite sheet for a mobile strategy game, 16th-century Ottoman Mediterranean island.
FOUR separate monuments in one row, evenly spaced, never touching, same camera, same base size.
Tall, proud, instantly readable silhouettes. Cream limestone, lead-grey domes, matte gold finials,
Iznik blue-turquoise tile accents, warm late-afternoon light from the upper left, soft hand-painted.
NO ground tile, NO shadow, NO text, NO people, NO black outlines.
Background: one flat solid magenta color #FF00FF, no gradient.
The four monuments, left to right:
```

- **Görsel A:** `a stone lighthouse with a glowing lantern room; a fountain kiosk (sebil) with wide eaves and running water; a tall clock tower; a round treasury tower with iron-bound doors.`
  (Kandil Kulesi, Sebil, Saat Kulesi, Hazine Burcu)
- **Görsel B:** `a large domed granary; a walled tulip garden with a small pavilion; a tall banner tower with plain red banners; an observatory with a great brass armillary sphere on the roof.`
  (Bereket Ambarı, Lale Bahçesi, Sancak Kulesi, Yıldız Rasathanesi)

## 3. Sayfa kapakları (8 görsel)

Sayfaların üstündeki geniş resim. Şu an birkaç sayfa aynı resmi paylaşıyor; bunlarla her sayfanın kendi yeri olur.
Ölçü: **1440 × 600** (12:5). Sol tarafta konuşan karakter, sağ altta söz balonu durduğu için oralar sakin kalmalı. Ortak kısım:

```
Wide banner illustration for a mobile strategy game, aspect ratio 12:5, 1440x600.
16th-century Ottoman setting, rich hand-painted style, warm golden light, Iznik blue-turquoise and
terracotta palette, crisp details that stay readable on a phone. Keep the left third calm (a
character is placed there later) and the lower right corner calm; put the main subject in the
centre and upper right. NO people in the foreground, NO text, NO letters, NO buttons, NO frame, NO UI.
Scene:
```

| Sayfa | Ortak komutun sonuna eklenecek satır |
|---|---|
| Medrese | `a domed madrasa library, tall shelves of books, an astrolabe and open manuscripts on a table, light beams from high windows` |
| Divan | `a grand domed council hall with tiled walls, low sofas, a marble fountain and carpets` |
| Tophane | `a cannon foundry, glowing furnace, molten bronze poured into a mould, finished cannons in the back` |
| Kahvehane | `a cosy coffeehouse terrace over the sea at dusk, copper pots on embers, small cups on trays, lanterns` |
| Seferler | `a large painted sea chart on a table with brass compass, small wooden ship models, islands visible through the window` |
| Raporlar | `a messenger tower interior with pigeons, sealed scrolls and letters on a desk, a coastline at sunset outside` |
| İttifak | `a field camp of large decorated tents with plain green and red banners around a meeting pavilion, hills behind` |
| Şehirlerim | `a panoramic view of an island capital with domes, terracotta roofs and a busy harbour, seen from a hill` |

Bittikçe `scripts/ui/tall_page.gd` içindeki `SCENES` ve `PAGES` listelerine eklenir.

## 4. Üç yeni bina (1 görsel)

Oyundaki yeri: `assets/buildings/haritahane_lvl1`, `karaborsa_lvl1`, `vakif_dairesi_lvl1` (256 × 256).

```
Isometric 2:1 sprite sheet for a mobile strategy game, 16th-century Ottoman city.
THREE separate buildings in one row, evenly spaced, never touching, same camera and same base size:
(1) a map house with a small observation dome, a large brass compass and rolled charts on a terrace,
(2) a shadowy back-alley market with dark awnings, crates, barrels and a hooded lantern,
(3) a charity foundation hall with a domed kitchen, a tall chimney and a small fountain in front.
Clear silhouettes, cream limestone, terracotta roofs, lead-grey domes, Iznik blue accents, warm
late-afternoon light from the upper left, soft hand-painted detail.
NO ground tile, NO shadow, NO text, NO people, NO black outlines.
Background: one flat solid magenta color #FF00FF, no gradient.
```
