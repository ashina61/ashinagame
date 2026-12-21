# Sahil v1 bina komutları (Gemini / ChatGPT, kopyala-yapıştır)

Astra'nın kilitlediği **Doğal sahil v1** haritası ve **Divanhane** (5 kademe) bitti
(`art/coast-lock-v1` dalı). Kalan 27 bina bu sayfadaki komutlarla, Astra olmadan da üretilebilir.

## Nasıl çalışılır

1. Aşağıdaki **ortak komutu** kopyala, sonuna binanın kendi satırını ekle, gönder.
2. Tek görselde **5 kademe yan yana** gelir (soldan sağa 1, 5, 10, 15, 20. seviye). Böylece 135 değil 27 görsel üretilir
   ve kademeler birbirine benzer çıkar.
3. Divanhane'yi **referans görsel** olarak ekle (`docs/art-lock/coast-v1/divanhane/preview.jpg`):
   "bu tarzda ve bu ölçekte" dersen ışık ve renk tutar.
4. Gelen görseli sohbete at ya da repoya koy; şu komut oyunun standardına çevirir:
   `python3 tools/art/kademe_kes.py gelen.png assets/buildings/sahil bina_adi`
   Macentayı siler, her kademeyi 624 × 576 tuvale, Divanhane ile aynı tabana oturtur, önizleme çıkarır.
5. Bir kademe kötü çıkarsa yalnız onu tek başına üret ve `--ilk 3` gibi sırasını ver.

## Ortak komut (her binada aynı)

```
Isometric 2:1 game building sprite sheet for a mobile city-builder set on a 16th-century Ottoman
Mediterranean coast. Show the SAME building in 5 upgrade stages side by side, left to right, evenly
spaced, never touching: stage 1 modest and small, stage 5 a little richer, stage 10 bigger with
more detail, stage 15 grand, stage 20 magnificent. Every stage stands on the same diamond footprint
seen from the same camera; only height, roofs, domes, towers and ornament grow, the footprint does not.
Warm late-afternoon light from the upper left, soft hand-painted detail, cream limestone, sand beige,
terracotta roof tiles, lead-grey domes, matte bronze finials, Iznik blue-turquoise tile accents on the
higher stages. Front stairs or entrance facing the viewer at the bottom corner.
NO ground tile, NO grass base, NO shadow on the ground, NO text, NO people, NO black outlines, no neon.
Background: one flat solid magenta color #FF00FF everywhere around the buildings, no gradient.
Wide image, 5 equal columns. Building:
```

## Binalar (ortak komutun sonuna ekle)

Durum: ✅ bitti · ⬜ yapılacak. Sıra önem sırasıdır: önce başlangıçta görünenler.

| # | Bina (dosya adı) | Eklenecek satır |
|---|---|---|
| ✅ | Divan-ı Hümayun (`divan`) | Divanhane, kilitli |
| ⬜ 1 | Payitaht Sarayı (`palace`) | `the sultan's palace: a walled courtyard palace with a grand gate (Bab-ı Hümayun style), pavilions with wide eaves, a slender tower on higher stages, gilded finials` |
| ⬜ 2 | Ambar (`ambar`) | `a stone granary and storehouse: thick walls, small barred windows, wooden loading doors, sacks and barrels at the door, a second storey and a small dome on higher stages` |
| ⬜ 3 | Bedesten (`bedesten`) | `a covered bazaar hall: a rectangular stone hall under a row of small lead domes, arched shop doors, colourful awnings, more domes added each stage` |
| ⬜ 4 | Medrese (`medrese`) | `a madrasa: an arcaded courtyard school with student cells, a central dome classroom, a small library annex and a minaret-like tower on higher stages` |
| ⬜ 5 | Kışla (`kisla`) | `an army barracks: a long two-storey stone barracks with a drill gate, red banners, weapon racks, a watchtower on higher stages` |
| ⬜ 6 | Kahvehane (`kahvehane`) | `a coffee house: a timber-and-stone house with a shaded veranda, low divan seats, copper coffee pots, a vine-covered pergola, an upper bay window on higher stages` |
| ⬜ 7 | Hamam (`hamam`) | `a public bathhouse: a stone building with a large central dome dotted with small round glass skylights, smaller side domes, a chimney` |
| ⬜ 8 | Kervansaray (`kervansaray`) | `a caravanserai: a square fortified inn with a tall arched gate, an inner courtyard with a fountain, camel saddles and crates by the gate` |
| ⬜ 9 | İskele (`iskele`) | `a harbour pier building: a wooden quay house with cranes and rope coils; the pier reaches out from the front corner (it will stand on the beach)` |
| ⬜ 10 | Tersane (`tersane`) | `a shipyard: covered slipways with a galley hull under construction, timber stacks, a stone workshop; the slipway points to the front corner toward the sea` |
| ⬜ 11 | Hafiyehane (`hafiyehane`) | `a secret service house: a narrow tall wooden house with shuttered lattice windows, a lantern, a hidden courtyard, a pigeon loft on the roof` |
| ⬜ 12 | Neccarhane (`neccarhane`) | `a carpenters' workshop: an open timber workshop with saws, planks and logs, a wood-drying loft` |
| ⬜ 13 | Taşçıbaşı (`tascibasi`) | `a master stonemason's yard: a workshop with marble blocks, carved columns waiting, a lifting frame` |
| ⬜ 14 | Kahve Değirmeni (`kahve_degirmeni`) | `a coffee roastery and mill: a stone mill house with a small water wheel or millstones, roasting pans, coffee sacks` |
| ⬜ 15 | Çinihane (`cinihane`) | `a tile workshop: kilns with smoking chimneys, shelves of blue-white Iznik tiles, a painted tile facade on higher stages` |
| ⬜ 16 | Baruthane (`baruthane`) | `a gunpowder works: a sturdy low stone building with thick walls, a separate small storage dome, barrels marked with a red seal, a lightning-safe tower on higher stages` |
| ⬜ 17 | Mimar Odası (`mimar_odasi`) | `an architects' office: an elegant study house with drawing tables visible through large windows, scale models and scrolls, a small observatory dome on higher stages` |
| ⬜ 18 | Sancakbeyi Konağı (`sancakbeyi_konagi`) | `a provincial governor's mansion: a timber-framed Ottoman konak with overhanging upper storeys, bay windows, a walled garden, a flag pole` |
| ⬜ 19 | Cami (`cami`) | `a mosque: a central dome with semi-domes, one slender pencil minaret at stage 1, two minarets on higher stages, a forecourt arcade and fountain` |
| ⬜ 20 | Antrepo (`antrepo`) | `a customs warehouse: a long brick-and-stone warehouse with big arched doors, crates, scales and a customs desk` |
| ⬜ 21 | Tophane (`tophane`) | `a cannon foundry: a foundry hall with tall chimneys and glowing furnace mouths, bronze cannons on wooden carriages outside` |
| ⬜ 22 | Nakkaşhane (`nakkashane`) | `a miniature painters' atelier: a refined pavilion with painted eaves, easels and colour jars, a garden kiosk on higher stages` |
| ⬜ 23 | Fişekhane (`fisekhane`) | `a fireworks and cartridge workshop: a small walled yard with drying racks, paper rockets, a cautious separate shed` |
| ⬜ 24 | Kilerhane (`kilerhane`) | `a palace pantry: a cellar house with vaulted stone storerooms, jars of olive oil, hanging dried goods, a cool cellar door` |
| ⬜ 25 | Baltacı Ocağı (`baltaci_ocagi`) | `a woodcutters' lodge: a timber lodge with axes, felled logs, a log cart, set among a few trimmed trees` |
| ⬜ 26 | Korsan Kalesi (`korsan_kalesi`) | `a sea fort against pirates: a round stone bastion with cannon ports and a lighthouse-like tower; it stands on the rocky islet` |
| ⬜ 27 | Surlar (`surlar`) | `city walls segment: a stone gatehouse with two crenellated towers and a short stretch of wall; higher stages thicker with more towers` |

Not: Surlar haritada bina gibi bir arsaya değil, hendek üzerine kurulacak (Astra'nın notu). İskele ve Tersane
L1–L3 sahil arsalarına, Korsan Kalesi P1 kayalık adacığa gider.

## Sık çıkan sorunlar

- **Zemin/çim karo geliyor:** komuta `isolated building only, floating on magenta` ekle.
- **Arka plan beyaz ya da gradyan:** `background must be pure flat #FF00FF magenta` diye tekrar yaz.
- **Kademeler birbirine değiyor:** `leave wide magenta gaps between the five buildings` ekle.
- **5'ten az ya da fazla bina:** `exactly five buildings in one row` ekle.
- **Tarz Divanhane'den kayıyor:** Divanhane önizlemesini referans olarak yeniden ekle.
