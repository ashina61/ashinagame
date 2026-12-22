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
- `cutw.py`: adaları, gemileri, bulutu ve deniz dokusunu keser. `cuty.py`: ada içindeki maden yerleri ve boş arsa.
- `ground.py`: dört ada zeminini git'teki eski hallerinden boyar. **Yeniden çalıştırma**: kaynağı `HEAD` olduğu için boyalı zemini ikinci kez boyar; önce eski sürümü (0.27.1 commit'i) `HEAD` yerine yaz.

## Şehir

- `sehir.json`: şehir zemini, meydan ve 31 binanın komutları.
- Zemin: `zbase.py` renkleri açar ve 6 parçaya böler, `zcomp.py` keskinleşen parçaları birleştirir (boş meydan), `zmeydan.py` Divan'lı meydanı zemine işler. Divan'ın dokunma alanı `building_slot.gd` içinde elle yazılıdır.
- Binalar: `pads.py` zeminden taş avlu keser; her bina bu avlunun üstüne çizilir, böylece açı, ışık ve gölge zeminle aynı olur. `cutb.py` keser, avlunun kenarını çimene eritir ve arsaya oturtur.
- Yeni bina eklerken aynı komutu kullan; ikinci örnek resim olarak başka bir binayı verme, onun şeklini kopyalıyor.
