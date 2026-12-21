"""Sahil v1 bina kademeleri: Gemini/ChatGPT'den gelen macenta arka planlı görseli
oyunun bina standardına çevirir (docs/BINA_KOMUTLARI_SAHIL.md).

Bir görselde yan yana 1–5 kademe olabilir (soldan sağa 1, 5, 10, 15, 20. seviye).
Her kademe ayrı bulunur, saydamlaştırılır ve Divanhane ile aynı tuvale oturtulur:
624 × 576 saydam PNG, bina genişliği en çok 616 px, yatay ortası x=312,
merdiven/taban ucu y=561 (oyunda 0,25 ölçekle 156 px taban).

Kullanım:
  python3 tools/art/kademe_kes.py girdi.png cikti_klasoru bina_adi
  python3 tools/art/kademe_kes.py girdi.png cikti_klasoru bina_adi --ilk 3
  (--ilk 3: görseldeki ilk kademe 3. dosya olarak yazılır; tek tek üretirken işe yarar)
Çıktı: cikti_klasoru/bina_adi_1.png … bina_adi_5.png ve önizleme bina_adi_onizleme.jpg
"""
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

CANVAS = (624, 576)
MAX_W, MAX_H = 616, 540
CENTER_X, BOTTOM_Y = 312, 561


def matte(path: str) -> np.ndarray:
    """RGBA float dizi: macenta saydam, kenardaki pembe yansıma temiz."""
    im = Image.open(path).convert("RGBA")
    arr = np.asarray(im, np.float32) / 255
    rgb, a0 = arr[..., :3], arr[..., 3]
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    m = np.minimum(r, b) - g
    alpha = (1 - np.clip((m - 0.22) / 0.3, 0, 1)) * a0
    a_img = Image.fromarray((alpha * 255).astype(np.uint8), "L").filter(ImageFilter.MinFilter(3))
    alpha = np.asarray(a_img, np.float32) / 255
    spill = np.clip(m, 0, None) * np.clip(1.5 - alpha, 0, 1)
    rgb = rgb.copy()
    rgb[..., 0] -= spill
    rgb[..., 2] -= spill
    return np.dstack([np.clip(rgb, 0, 1), alpha])


def stages(arr: np.ndarray) -> list:
    """Dolu sütun gruplarından kademeleri bulur (en az görselin %4'ü genişlikte)."""
    solid = arr[..., 3] > 0.5
    cols = solid.sum(axis=0) > max(2, solid.shape[0] * 0.01)
    spans, start = [], None
    for x, on in enumerate(list(cols) + [False]):
        if on and start is None:
            start = x
        elif not on and start is not None:
            spans.append([start, x])
            start = None
    # Yakın parçaları (bayrak, ağaç dalı) birleştir.
    gap = max(6, arr.shape[1] // 100)
    merged = []
    for s in spans:
        if merged and s[0] - merged[-1][1] <= gap:
            merged[-1][1] = s[1]
        else:
            merged.append(s)
    min_w = arr.shape[1] * 0.04
    return [s for s in merged if s[1] - s[0] >= min_w]


def place(arr: np.ndarray, x0: int, x1: int) -> Image.Image:
    part = arr[:, x0:x1]
    ys = np.nonzero(part[..., 3].max(axis=1) > 0.5)[0]
    part = part[ys.min():ys.max() + 1]
    h, w = part.shape[:2]
    scale = min(MAX_W / w, MAX_H / h)
    img = Image.fromarray((part * 255).astype(np.uint8), "RGBA")
    img = img.resize((max(1, round(w * scale)), max(1, round(h * scale))), Image.LANCZOS)
    out = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
    out.alpha_composite(img, (CENTER_X - img.width // 2, BOTTOM_Y - img.height + 1))
    return out


def main() -> None:
    args = sys.argv[1:]
    first = 1
    if "--ilk" in args:
        i = args.index("--ilk")
        first = int(args[i + 1])
        del args[i:i + 2]
    if len(args) != 3:
        print(__doc__)
        sys.exit(1)
    src, out_dir, name = args
    os.makedirs(out_dir, exist_ok=True)
    arr = matte(src)
    found = stages(arr)
    if not found:
        sys.exit("Görselde bina bulunamadı: arka plan düz macenta (#FF00FF) mı?")
    if first - 1 + len(found) > 5:
        sys.exit("%d kademe bulundu; en fazla 5 olmalı (ağaç ya da süs ayrı parça sanılmış olabilir)." % len(found))
    sheet = Image.new("RGB", (CANVAS[0] * len(found) // 2, CANVAS[1] // 2), (60, 90, 50))
    for n, (x0, x1) in enumerate(found):
        img = place(arr, x0, x1)
        path = os.path.join(out_dir, "%s_%d.png" % (name, first + n))
        img.save(path)
        small = img.resize((CANVAS[0] // 2, CANVAS[1] // 2))
        sheet.paste(small, (n * CANVAS[0] // 2, 0), small)
        print("yazıldı:", path)
    sheet.save(os.path.join(out_dir, "%s_onizleme.jpg" % name), quality=88)


if __name__ == "__main__":
    main()
