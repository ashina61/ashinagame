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

## Şehir (0.32.0'dan beri)

Sırayla: `plan.py` → `ground.py` → `gen.py sehir_v32.json` → `boya.py`.

- `plan.py` şehrin planını (yollar, surlar, arsalar, sahil, ev ve ağaç yerleri) hesaplar ve `data/city_layout.json` dosyasını yazar.
- `ground.py <1-4>` boyalı parçaları (çim, yol, kum, deniz, ağaç, sur) bu plana göre dizer: `s/z<aşama>.png`. Köyde ahşap çit,
  kasabada moloz duvar, sonra kuleli taş sur çıkar.
- `gen.py` bu dizimi baştan boyar (`s/zb<aşama>.png`); `boya.py <1-4>` boyanın biçimini planın ince dokusuyla birleştirip
  büyütür (`s/zs<aşama>.png`) → `assets/map/city_ground_<aşama>.webp`. Yerleşim planla aynı kalır, arsalar kaymaz.
- `atlas.py`: halk, eylemciler, evler ve sokak eşyaları tabakalarını keser → `assets/map/halk/`. Bu dört dosyanın `.import`
  ayarında `mipmaps/generate=true` olmalı.
- `erit.py`: her binanın taş avlusunun kenarını eritip zeminle birleştirir (asıllar `c/st0/` içinde, tekrar çalıştırılabilir).
- `asama.json`: her binanın mütevazı (1. seviye) ve görkemli (13. seviye) hâlinin komutları; `stage.py <bina>_<seviye>` keser ve
  arsaya oturtur, `yerlestir.py` yerine koyar. Örnek resim olarak binanın kendisini değil boş avluyu ver.
- `ada.py`: dikey ada taslağı ve dört adanın boyama işleri; yerler `data/world.json` içindeki `spot_layout` ile aynıdır.

## Arayüz

- `arayuz.json`: bar parçaları, simgeler ve açılış kapağının kaptanı. `simge_kes.py --write` simgeleri, `bar_kes.py` barın kumaşını,
  altın pervazları, madalyonları, portre çerçevesini ve düğmeleri `assets/ui/` altına yazar.
- Küçük basılan simgelerin `.import` dosyasında `mipmaps/generate=true` olmalı, yoksa kenarları tırtıklı görünür.
