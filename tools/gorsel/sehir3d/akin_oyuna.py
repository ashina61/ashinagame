"""Akın resimlerini oyuna koyar: python akin_oyuna.py <çizim klasörü> <assets/map/akin>
Gölge tutan zeminin bütün kareye yayılan hafif karartısı silinir, resmin boş kenarı kesilir.
Yerleri data/akin.json "sprites" içine yazılır: [genişlik, yükseklik, ayak x, ayak y] (alan birimi, 860 eninde)."""
import glob, json, os, sys
import numpy as np
from PIL import Image
src, out, rules = sys.argv[1:4]
os.makedirs(out, exist_ok=True)
PX = 2.1 / 1.5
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
    ys, xs = np.where(al > .03)
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    h, w = al.shape
    foot = h * (.7 if n != "kule" else .8)
    Image.fromarray(a[y0:y1, x0:x1].astype("uint8")).save(f"{out}/{n}.webp", quality=92, method=6)
    places[n] = [round(v / PX, 1) for v in (x1 - x0, y1 - y0, w / 2 - x0, foot - y0)]
d = json.load(open(rules))
d["sprites"] = places


def lines(v, deep):
    """One line for each entry two levels down, so the rules stay easy to read."""
    one = lambda x: json.dumps(x, ensure_ascii=False)
    if deep == 2 or not isinstance(v, (dict, list)) or not v or not isinstance(next(iter(v.values() if isinstance(v, dict) else v)), (dict, list)):
        return one(v)
    tab = "\t" * (deep + 1)
    if isinstance(v, dict):
        return "{\n" + ",\n".join(f"{tab}{one(k)}: {lines(x, deep + 1)}" for k, x in v.items()) + "\n" + "\t" * deep + "}"
    return "[\n" + ",\n".join(tab + one(x) for x in v) + "\n" + "\t" * deep + "]"


open(rules, "w").write("{\n" + ",\n".join(f"\t{json.dumps(k)}: {lines(v, 1)}" for k, v in d.items()) + "\n}\n")
