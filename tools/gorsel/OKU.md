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
2. `zeminler.sh` yer resimleri (`zemin.py <0-6>`: çayır, toprak yol, arnavut kaldırımı, döşeme). 7 GB bellek ister, tek tek çalışır.
3. `uret.sh` şehrin yedi hâlini şerit şerit çizer (`sehir.py`); `pass` hangi noktanın hangi seviyede değiştiğinin listesidir.
4. `tekler.sh` 31 binanın 1., 6. ve 13. seviyesi (`tek.py`), sonra kara binalarının rıhtıma düz duran hâli (`liman=1`).
   Tarifler `binalar.py` içindedir: her binanın mesleği tek bakışta belli olmalı, tabelası gerçek boyda durmalı.
5. `oyuna.py plan|zemin|bina <oyun klasörü>` hepsini oyuna yazar: `data/city_layout.json`, `city_ground_0..6`,
   `city_reveal_1..6`, `assets/buildings/` ve `assets/buildings/liman/`.

`sur.py` surları (moloz, tuğla sırası, kuleler), `liman.py` rıhtımın süslerini (ağ, kayık, çapa, balıkçı, iskele, fener) kurar.
`baca.py` duman çıkan bacaların yerini verir (`scripts/city_air.gd`). Dokuları FLUX boyadı, `doku.py` tek renk ailesine çekti.

- `boyaci.py` açık kalan boyacıdır: `q/*.json` işlerini ad sırasıyla yapar, `q/dur` dosyasıyla durur. 16 bit çarpımı olmayan
  işlemcide 8 bit çalışır. İlk çalıştırma katmanları ölçer (`calib.pt`), ikincisi hazırlanmış modeli saklar (`k8.pt`).
- `atlas.py`: halk ve eylemci tabakalarını keser → `assets/map/halk/` (`.import` ayarında `mipmaps/generate=true`).
- `ada.py`: dikey ada taslağı; `gen.py` boyar, `ada_yaz.py` büyütüp `assets/map/ada/` içine yazar; yerler `data/world.json` içindeki `spot_layout` ile aynıdır.

## Arayüz

- `arayuz.json`: simgeler ve açılış kapağının kaptanı. `simge_kes.py --write` simgeleri; üst ve alt barın simgeleri elle çizilmiş SVG'dir (`assets/ui/bar/`).
- Küçük basılan simgelerin `.import` dosyasında `mipmaps/generate=true` olmalı, yoksa kenarları tırtıklı görünür.
