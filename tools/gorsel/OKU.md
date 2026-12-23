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

## Şehir (0.33.0'dan beri)

Sırayla: `plan.py <düzen.json>` → `ground.py <1-4>` → `dolu.py <1-4>` → `boyaci.py` → `birlestir.py <1-4> --yaz`.

- `plan.py` şehrin planını (kıvrılan cadde, sokaklar, surlar, arsalar, kıyı, bostanlar, sokak boyu evler) hesaplar ve
  `data/city_layout.json` dosyasını yazar. Resim oyunun gezdiği alandan biraz geniştir (`ART`), kenarda boşluk görünmez.
- `ground.py` boyalı parçaları bu plana göre dizer: `s/z<aşama>.png`.
- `dolu.py` o aşamanın bütün ev, ağaç ve sokak eşyalarını üstüne koyar (`halk/evler.webp`, `halk/susler.webp`) ve resmi
  704'lük karelere bölüp boyama işlerini yazar (`kare<aşama>.json`).
- `boyaci.py` açık kalan boyacıdır: `q/*.json` işlerini ad sırasıyla yapar, `q/dur` dosyasıyla durur. 16 bit çarpımı olmayan
  işlemcide 8 bit çalışır. İlk çalıştırma katmanları ölçer (`calib.pt`), ikincisi hazırlanmış modeli saklar (`k8.pt`).
- `birlestir.py` boyanan kareleri renklerini eşitleyerek diker, sonra evleri silip boş araziyi çıkarır. Üç resim yazar:
  `city_ground_<n>` (dolu), `city_bare_<n>` (boş), `city_reveal_<n>` (hangi ev hangi Divan seviyesinde açılır).
  Oyunda `scripts/city_growth.gdshader` evleri seviyesi gelince açar.
- `koy.py`: her binanın köy hâlinin tarifi; `buyu.py`: aynı binanın 6. ve 13. seviye hâlleri (köy resminden büyür).
  Tarifte zemin, altlık ve duman yoktur. `otur.py` pembe fonu siler, binayı arsaya oturtur, dibine gölge ve ot koyar.
- `atlas.py`: halk ve eylemci tabakalarını keser → `assets/map/halk/` (`.import` ayarında `mipmaps/generate=true`).
- `ada.py`: dikey ada taslağı; `gen.py` boyar, `ada_yaz.py` büyütüp `assets/map/ada/` içine yazar; yerler `data/world.json` içindeki `spot_layout` ile aynıdır.

## Arayüz

- `arayuz.json`: simgeler ve açılış kapağının kaptanı. `simge_kes.py --write` simgeleri; üst ve alt barın simgeleri elle çizilmiş SVG'dir (`assets/ui/bar/`).
- Küçük basılan simgelerin `.import` dosyasında `mipmaps/generate=true` olmalı, yoksa kenarları tırtıklı görünür.
