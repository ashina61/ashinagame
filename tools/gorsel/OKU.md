# Bedava görsel üretimi

Model: FLUX.2 klein 4B (Apache 2.0, ticari kullanım serbest). Ekran kartı istemez; işlemcide
1152×480 bir kapak yaklaşık 70 saniye, örnek resimli 512×576 bir bina yaklaşık 95 saniye sürer.

1. `python3 -m venv v && v/bin/pip install torch diffusers transformers accelerate safetensors pillow sentencepiece`
2. `black-forest-labs/FLUX.2-klein-4B` deposunun alt klasörlerini ve `model_index.json` dosyasını `k/` içine indir (15 GB;
   ağda `huggingface.co` ve `us.aws.cdn.hf.co` açık olmalı). Yeri `KLEIN` değişkeniyle verilebilir.
3. `v/bin/python gen.py isler.json` → `[{"out","w","h","seed","prompt","refs":["style.png"]}]`
4. `cut.py` içindeki `seat(giriş, çıkış, en, boy, doluluk)` macentayı siler, resmi alta oturtur.

Binalarda `style.png` örnek verilirse çizim oyundaki binaların tarzında çıkar. Komutun başı: "Draw ONE new single
building in exactly the same art style as the buildings in the reference image: same isometric angle … Keep the flat
solid magenta background, no ground plate, no shadow, no text, no people. The new building: …"

## Haritalar

- `harita.json`: dünya ve ada haritasındaki her resmin komutu (`gen.py harita.json`).
- `cutw.py`: adaları, gemileri, bulutu ve deniz dokusunu keser. `cuty.py`: ada içindeki maden yerleri.

## Şehir (0.34.0'dan beri: 3D)

Şehir, surlar, evler ve bütün binalar `sehir3d/` içinde Blender'la (Python modülü) kurulur; tek güneş, tek kamera.
Bu yüzden zeminle bina aynı resmin parçası gibi durur. Kurulum: `python3 -m venv b3 && b3/bin/pip install bpy`
(5.3 denendi; ekran kartı istemez), resim işleri için ayrı bir `v` ortamında `numpy scipy pillow`.

Çalışma klasörü: `v40/` (bu dosyalar), `s/doku1/` (`sehir3d/doku/` içindekiler, `.png` olarak), `r/` (çıktılar), yanında `../b3`.

1. `kent.py` plan: eşit aralıklı sokak ağı, meydan, 18 eşit arsa, evler, surlar. Her şeyin geldiği Divan seviyesi burada
   belirlenir. Şehir yedi ana bölünür (`SPAN`); aynı aşamada öndeki bina arkadakinden sonra gelmez, yoksa damı kesilir.
2. `boya.sh sur|zemin|yer|bina` bütün boyamayı yapar, var olan parçayı yeniden boyamaz (`P`: aynı anda kaç iş, `TH`: iş başına çekirdek):
   `sur` surun dört, hendeğin iki hâli (`r/yer/sur<hâl><şerit>`); `zemin` yedi anın toprağı (`zemin.py`, 7 GB bellek, tek tek);
   `yer` çevredeki kır bir kez (`taban*`), şehrin içi yedi anda ve daha keskin (`dolu*`, `sev*`: hangi nokta hangi seviyede değişir); `bina` bütün binalar.
3. Sonra oyuna: `oyuna.py`, `surlar.py`, `akin_sehir.py`, `su.py` (deniz haritası ve dalga dokusu), `sancaklar.py`, `yikik.sh` + `yikik_oyuna.py`, `yollar.py`.
4. `toplu.sh tek 8 4 1..10` 31 binanın on hâli (1, 2, 4, 6, 8, 10, 12, 14, 17 ve 20. seviyede başlar; `tek.py <1-10>`), sonra kara binalarının rıhtıma düz duran hâli (`toplu.sh lim 8 4 1..10`).
   Tarifler `binalar.py` içindedir: her binanın mesleği tek bakışta belli olmalı, tabelası gerçek boyda durmalı.
5. `oyuna.py plan|zemin|bina <oyun klasörü>` hepsini oyuna yazar: `data/city_layout.json`, `data/roofs.json` (her resimde çatının başladığı yer), `city_ground` (kır),
   `city_ground_0..6l/r` ve `city_reveal_1..6l/r` (şehrin sol ve sağ yarısı), `assets/buildings/` ve `assets/buildings/liman/`.

6. Surlar ve hendek zeminde değildir, ayrı saydam katmanlardır; `surlar.py <oyun klasörü>` karolara böler: `assets/map/sur/`
   (0 kazıklı çukur, 1 alçak, 2 kuleli, 3 toplu sur, 4 kuru, 5 sulu hendek), `data/city_wall.json`. `zincir.py` limanın zinciri, `kol.py` sokaktaki asker kolu.
7. `santiye.py` inşaatın üç hâli, `santiyeler.py` oyuna yazar (`assets/map/santiye/`, `assets/map/halk/isci.webp`).
8. `arazi.py` ada arazisi, `ada.py` / `ada_son.sh` adalar, `maket.py` ada ve deniz haritasındaki küçük şehirler, ocaklar,
   abideler ve gemiler, `kale.py` kale adalarının topları, yeniçerileri ve çadırları (`ozel_ada.sh`), `deniz_doku.py` deniz dokusu; `haritaya.py <oyun klasörü> ada|dunya|maket` oyuna yazar.
9. `kapak_yap.py` şehir manzarası (`assets/ui/kapak/sehir.webp`), `kapak_boya.py` göğü ve pusu, `yazi.py` + `yazi_son.py` logo (Cinzel Black, SIL OFL 1.1).

10. `savas.py <çıktı> <örnek> <sayfa adları>` savaş figürlerini (asker, top, gemi; kırmızı biz, mavi düşman; `agir_*_yon` topun öbür yönleri), `alan.py` savaş yerlerini çizer;
   `savas_oyuna.py <çıktı> assets/map/savas 325,320,235,262` oyuna yazar. Son dört sayı gediğin yeridir (`battle_film.gd` içindeki `GEDIK`).

`kit.py` içindeki `civil`: kubbe ve hilal yalnız cami, hamam, medrese, Divanhane ve bedestende çizilir (`binalar.py` DOMED); ötekiler kiremit damlıdır.

`sur.py` surları (moloz, tuğla sırası, kuleler), `liman.py` rıhtımın süslerini (ağ, kayık, çapa, balıkçı, iskele, fener) kurar.
`beden.py` bütün insanların ve atların bedenidir (yuvarlak hatlar, dökümlü kumaş, adım atan bacaklar); `insan.py` halkı, kaçanları, işçileri, eylemcileri
ve sur devriyesini çizer, `savas.py` aynı bedenle askerleri. Hepsi birden: `insanlar.sh`, sonra `insan_oyuna.py <oyun klasörü>` ve `eskiya_renk.py`.
`yikik.sh` şehrin bütün evlerini yıkık çizer ve hangi noktanın hangi ev olduğunu çıkarır; `yikik_oyuna.py <oyun klasörü>` akına koyar.
`akin.py` obayı, yıkıkları ordugâhı (`ordu_*`) ve sokak savunmasını (`savun_*`) çizer, `akin_oyuna.py` oyuna yazar (yalnız klasördeki çizimleri değiştirir). `mehter.py <çıktı> <örnek> mehter_al mehter_mavi` mehter takımını çizer (9 sıra, 6 kare) → `assets/map/savas/mehter_*.webp`; `mehter_kac_*` kaçanlar (3 sıra koşu) ve yerde kalan çalgılardır.
`arma.py <çıktı> [örnek] [adlar]` sancak armalarını çizer, `arma_son.py` 128 noktaya keser (`assets/ui/emblems`); sondaki yedi resim vali sayfasınındır, `vali_son.py <çizimler> assets/ui/vali` onları ve üç valiyi yazar. `altbar.py` alt çubuğun kabartmasını, madalyonlarını ve mühür mumunu çizer.
`cevre.sh <oyun klasörü>` akın için şehrin çevresindeki kırı çizer (`assets/map/akin/cevre_*.webp`); `yollar.py <oyun klasörü>` askerin basamayacağı kareleri yazar (`data/akin_yollar.json`).
`sancaklar.py <oyun klasörü>` her hâlin sancak bezlerini, bayrak direklerini ve bacalarını `data/banners.json` içine yazar.
Dokuları FLUX boyadı, `doku.py` tek renk ailesine çekti; saz, pedavra ve çini dokusunu `doku_yeni.py` çizer.

- `boyaci.py` açık kalan boyacıdır: `q/*.json` işlerini ad sırasıyla yapar, `q/dur` dosyasıyla durur. 16 bit çarpımı olmayan
  işlemcide 8 bit çalışır. İlk çalıştırma katmanları ölçer (`calib.pt`), ikincisi hazırlanmış modeli saklar (`k8.pt`).
- `ada.py`: dikey ada taslağı; `gen.py` boyar, `ada_yaz.py` büyütüp `assets/map/ada/` içine yazar; yerler `data/world.json` içindeki `spot_layout` ile aynıdır.

## Giriş kapağı

`kapak_temiz.py <afiş> <gök> <klasör> <iş.json>` boyacının çizdiği afişten uydurma yazıları siler, göğü uzatır, büyütüp parçalara böler; `boyaci.py` parçaların
inceliğini boyar, `kapak_temiz.py birlestir <klasör> <acilis.webp>` birleştirir. `kapak_maske.py` bayrak, su ve derinlik haritasını çıkarır (`scripts/ui/kapak.gdshader`).

## Arayüz

- `arayuz.json`: simgeler ve açılış kapağının kaptanı. `simge_kes.py --write` simgeleri; üst ve alt barın simgeleri elle çizilmiş SVG'dir (`assets/ui/bar/`).
- Küçük basılan simgelerin `.import` dosyasında `mipmaps/generate=true` olmalı, yoksa kenarları tırtıklı görünür.
