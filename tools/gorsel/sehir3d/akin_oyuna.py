"""Akın resimlerini oyuna koyar: python akin_oyuna.py <çizim klasörü> <assets/map/akin>
Gölge tutan zeminin bütün kareye yayılan hafif karartısı silinir, resmin boş kenarı kesilir.
Yerleri data/akin.json "sprites" içine yazılır: [genişlik, yükseklik, ayak x, ayak y] (alan birimi, 860 eninde)."""
import glob, json, os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from duzen import write
src, out, rules = sys.argv[1:4]
os.makedirs(out, exist_ok=True)
PX = 2.1 / 1.5
TOWN = 1.2 / .5          # yikik_*, moloz_*: 1.2 nokta bir şehir birimi, şehir alanda yarı boy
GUARD = 2.4 / .5 / 1.35  # savun_*: 2.4 nokta bir şehir birimi; yanlarındaki askerlere göre biraz büyük
places = {}
for f in sorted(glob.glob(src + "/*.png")):
    n = os.path.basename(f)[:-4]
    if n[0] == "_":
        continue
    if n == "zemin":
        Image.open(f).convert("RGB").save(f"{out}/zemin.webp", quality=88, method=6)
        continue
    a = np.asarray(Image.open(f).convert("RGBA")).astype(float)
    shadow = a[..., :3].max(-1) < 10
    al = a[..., 3] / 255
    base = np.median(np.concatenate([al[0], al[-1], al[:, 0]])) + .05
    al = np.where(shadow, np.clip((al - base) / (1 - base), 0, 1) * .92, al)
    a[..., 3] = al * 255
    town = n[:5] in ("yikik", "moloz")
    if town:                     # the ruins keep to the town's own dull colours
        grey = a[..., :3].mean(-1, keepdims=True)
        blue = np.clip((a[..., 2:3] - a[..., 0:1]) / 60, 0, 1)
        k = .58 - .38 * blue
        light = np.array([1.12, 1.03, .88]) * (1.12 if n[0] == "m" else .95)
        a[..., :3] = np.clip((grey + (a[..., :3] - grey) * k) * light, 0, 255)
    if n[:5] == "savun":         # as dull as the houses round them
        fade = np.clip((al.shape[1] - np.arange(al.shape[1])) / (al.shape[1] * .3), 0, 1)     # the long shadow thins out
        al = np.where(shadow, al * fade, al); a[..., 3] = al * 255
        grey = a[..., :3].mean(-1, keepdims=True)
        a[..., :3] = np.clip((grey + (a[..., :3] - grey) * .74) * np.array([.93, .88, .79]), 0, 255)
    if n[:3] == "kis" or n[:5] == "fetih" or n[:6] == "serdar" or n.endswith("_altin"):      # senlik.py: the picture ends before the shadow does
        dark = np.clip((60 - a[..., :3].max(-1)) / 40, 0, 1)
        fade = np.clip((al.shape[1] - 2 - np.arange(al.shape[1])) / (al.shape[1] * .17), 0, 1)
        al = np.where(al < .97, al * (1 - dark * (1 - fade)), al); a[..., 3] = al * 255
    if n.endswith("_altin"):     # gold thread, not orange
        grey = a[..., :3].mean(-1, keepdims=True)
        a[..., :3] = np.clip((grey + (a[..., :3] - grey) * .84) * np.array([.97, .97, .93]), 0, 255)
    ys, xs = np.where(al > .03)
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    h, w = al.shape
    foot = h * (.7 if n != "kule" else .8)
    Image.fromarray(a[y0:y1, x0:x1].astype("uint8")).save(f"{out}/{n}.webp", quality=92, method=6)
    places[n] = [round(v / (GUARD if n[:5] == "savun" else TOWN if town else PX), 1) for v in (x1 - x0, y1 - y0, w / 2 - x0, foot - y0)]
d = json.load(open(rules))
d["sprites"] = dict(sorted({**d.get("sprites", {}), **places}.items()))   # yalnız çizilenler değişir
write(d, rules)
