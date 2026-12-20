"""Şehir görünümünün zeminini boyar ve arsa yerlerini yazar.

Çıktılar:
  assets/map/city_land.webp   kara (deniz saydam), yollar, teraslar, sur, rıhtım, ağaçlar
  assets/map/city_shore.png   kıyıya uzaklık (deniz gölgelendiricisi köpük ve derinlik için)
  data/city_layout.json       arsaların "art_pos" alanı bu ızgaradan güncellenir

Çalıştırma: python3 tools/art/paint_city.py   (yaklaşık bir dakika)
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
import paintlib as P  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
PX = 1.5                      # görsel pikseli / dünya birimi (bina çizimleriyle aynı)
EXTENT = (-1300, -760, 1300, 760)
S = 135.0                     # ızgara adımı (izometrik a/b biriminde)
PLATFORM = 0.37               # teras yarı genişliği (ızgara biriminde)
ROAD = 0.15                   # yol yarı genişliği
QUAY = 2.55                   # rıhtım hattı (u)
WALL_U = -3.0                 # kara surunun hattı
WALL_V = 2.78                 # yan surlar
WALL_H = 24.0                 # sur yüksekliği (dünya birimi)

# Arsa -> ızgara düğümü (i, j). Kıyı arsaları rıhtımda, sur arsası kara kapısında.
LAND = [(i, j) for i in (-2, -1, 0, 1) for j in (-2, -1, 0, 1, 2)]
PLOTS = {}
_land_ids = ["slot_01", "slot_02", "slot_03", "slot_05", "slot_06", "slot_07"] + [f"slot_{n:02d}" for n in range(9, 23)]
_order = [(0, 0), (-1, -1), (-1, 1), (0, -1), (0, 1), (1, 0)]
_order += [n for n in sorted(LAND, key=lambda t: (abs(t[0]) + abs(t[1]), t)) if n not in _order]
for pid, node in zip(_land_ids, _order):
    PLOTS[pid] = node
PLOTS["slot_04"] = (2, 0)
PLOTS["slot_23"] = (2, -1.25)
PLOTS["slot_24"] = (2, 1.25)
PLOTS["slot_08"] = (WALL_U, 0)


def node_pos(i: float, j: float) -> tuple[float, float]:
    return S * (i + j), S * (i - j) / 2


def main() -> None:
    rng = np.random.default_rng(1453)
    x0, y0, x1, y1 = EXTENT
    W, H = int((x1 - x0) * PX), int((y1 - y0) * PX)
    print("tuval", W, H)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    wx, wy = xx / PX + x0, yy / PX + y0
    a, b = wx / 2 + wy, wx / 2 - wy
    u, v = a / S, b / S
    del yy, xx

    n1 = P.fbm(W, H, 420, 6, rng=rng)
    n2 = P.fbm(W, H, 160, 5, rng=rng)
    n3 = P.fbm(W, H, 40, 4, rng=rng)

    # --- kıyı ---------------------------------------------------------------
    av = np.abs(v)
    us = np.full_like(u, QUAY)
    out = np.clip(av - WALL_V, 0, None)
    us = us + 0.22 * out + (n2 - 0.5) * 0.9 * P.smoothstep(0, 0.8, out)
    us = us - 0.2 * np.clip(v - 3.4, 0, None) ** 2
    us = us + 0.08 * np.clip(-v - 3.0, 0, None) ** 1.6
    shore = (us - u) * S                      # >0 kara, dünya birimi
    land_a = np.clip(shore * PX / 1.5, 0, 1)

    # --- yükseklik ve şehir alanı ---------------------------------------------
    cu = np.clip(np.maximum(WALL_U - 0.3 - u, u - QUAY), 0, None)
    cv = np.clip(av - (WALL_V + 0.25), 0, None)
    dcity = np.hypot(cu, cv)
    hill = P.smoothstep(0.3, 4.5, dcity) * (0.45 + 0.75 * P.smoothstep(-3, -9, u)) * (0.55 + 0.6 * n1)
    hill *= P.smoothstep(0, 220, shore)
    height = hill * 260 + n2 * 18 * P.smoothstep(0.2, 2, dcity)
    shade = P.hillshade(height * PX, 0.5)
    slope = np.hypot(*np.gradient(height))

    # --- zemin renkleri --------------------------------------------------------
    grass = P.mix(P.hexc("#7b8a48"), P.hexc("#a39c5d"), n2 * 0.8 + n3 * 0.2)
    grass = P.mix(grass, P.hexc("#8d8a4c"), P.smoothstep(0.55, 0.8, n1) * 0.5)
    rockc = P.mix(P.hexc("#a29780"), P.hexc("#8a826f"), n3)
    ground = P.mix(grass, rockc, P.smoothstep(0.9, 1.6, slope / PX + n3 * 0.5) * P.smoothstep(0.25, 0.5, hill))
    ground = P.mix(ground, P.hexc("#c2b07e"), P.smoothstep(0.55, 0.95, hill) * 0.35)
    sand = P.mix(P.hexc("#e0cc9a"), P.hexc("#cdb582"), n3)
    beach = 1 - P.smoothstep(18, 55 + n2 * 30, shore)
    ground = P.mix(ground, sand, beach * P.smoothstep(0.05, 0.3, out))
    wet = 1 - P.smoothstep(0, 9, shore)
    ground = P.mix(ground, P.hexc("#a8936a"), wet * 0.6 * P.smoothstep(0.05, 0.3, out))

    # tarlalar: güneybatı düzlüğü, izometrik parseller
    fu, fv = np.floor(u * 1.4 + 0.3), np.floor(v * 1.1)
    fid = (fu * 7919 + fv * 104729) % 97 / 97.0
    farm = P.smoothstep(-3.4, -4.2, v) * P.smoothstep(-3.5, -2.0, u) * P.smoothstep(40, 120, shore) * (1 - P.smoothstep(0.35, 0.5, hill))
    farm *= (fid > 0.18)
    crop_cols = [P.hexc(c) for c in ("#c9b06a", "#9aa55a", "#b59a62", "#a8b06c", "#d2b979", "#8e9150")]
    fieldc = np.zeros_like(ground)
    for k, c in enumerate(crop_cols):
        sel = (np.floor(fid * len(crop_cols)) == k)[..., None]
        fieldc = np.where(sel, c, fieldc)
    rows = 0.5 + 0.5 * np.sin((u if True else v) * S / 4.5 * np.pi)
    fieldc = fieldc * (0.88 + 0.12 * rows[..., None]) * (0.92 + 0.16 * n3[..., None])
    border = np.minimum(np.abs((u * 1.4 + 0.3) % 1 - 0.5), np.abs((v * 1.1) % 1 - 0.5))
    farm_in = farm * P.smoothstep(0.47, 0.43, border)
    ground = P.mix(ground, fieldc, farm_in)

    # --- şehir: toprak, yollar, teraslar --------------------------------------
    inside = (u > WALL_U) & (u < QUAY) & (av < WALL_V)
    earth = P.mix(P.hexc("#b9a37a"), P.hexc("#a99470"), n3) * (0.95 + 0.1 * n2[..., None])
    earth = P.mix(earth, P.hexc("#8f9555"), P.smoothstep(0.62, 0.8, n3) * 0.35)
    ground = np.where(inside[..., None], earth, ground)

    fu_ = u - np.floor(u)
    fv_ = v - np.floor(v)
    road_u = np.abs(fu_ - 0.5) < ROAD       # u = k + 0.5 hattı
    road_v = np.abs(fv_ - 0.5) < ROAD
    in_grid_u = (u > -2.5 - ROAD) & (u < QUAY)
    in_grid_v = (av < 2.5 + ROAD)
    roads = ((road_u & in_grid_u & (av < 2.5 + ROAD)) | (road_v & in_grid_v & (u > -2.5 - ROAD) & (u < 1.5 + ROAD)))
    # kapıdan çıkan ana yol ve rıhtım caddesi
    gate_road = (np.abs(v) < ROAD * 1.1 + (n2 - 0.5) * 0.05) & (u < -2.5) & (u > -9)
    quay_band = (u > 1.5 - ROAD) & (u < QUAY) & (av < WALL_V)
    paved = roads | gate_road | quay_band
    edge, tone = P.voronoi_edges(a, b, 7.5, seed=11)
    cob = P.mix(P.hexc("#c4b597"), P.hexc("#a79a80"), tone) * (0.95 + 0.1 * n3[..., None])
    cob = P.mix(cob, P.hexc("#6c604c"), edge * 0.75)
    outside_road = gate_road & ~inside
    cob_dirt = P.mix(P.hexc("#b8a27a"), P.hexc("#9f8a66"), n3)
    paving = np.where(outside_road[..., None], cob_dirt, cob)
    ground = np.where(paved[..., None], paving, ground)
    # yol kenarı gölgesi
    near = (np.abs(fu_ - 0.5) < ROAD + 0.03) | (np.abs(fv_ - 0.5) < ROAD + 0.03)
    ground = np.where((near & ~paved & inside)[..., None], ground * 0.82, ground)

    # rıhtım taşları (büyük levhalar)
    slab = ((a / 22) % 1 < 0.06) | (((b / 34) + 0.5 * np.floor(a / 22)) % 1 < 0.04)
    quay_slab = (u > QUAY - 0.22) & (u < QUAY) & (av < WALL_V + 0.2)
    qc = P.mix(P.hexc("#cbbd9f"), P.hexc("#b5a68a"), n3)
    qc = np.where(slab[..., None], qc * 0.7, qc)
    ground = np.where(quay_slab[..., None], qc, ground)

    rgb = ground * np.clip(shade, 0.55, 1.35)[..., None]
    alpha = land_a.copy()

    # rıhtım yüzü: kenardan suya inen taş duvar
    quay_top = (u > QUAY - 0.05) & (u < QUAY) & (av < WALL_V + 0.2)
    drop = int(12 * PX)
    face = np.zeros_like(quay_top)
    for t in range(1, drop):
        face[t:, :] |= quay_top[:-t, :]
    face &= ~((u < QUAY) & (av < WALL_V + 0.2))
    rgb = np.where(face[..., None], P.hexc("#7d7260") * (0.85 + 0.2 * n3[..., None]), rgb)
    alpha = np.where(face, 1.0, alpha)

    # --- teraslar ---------------------------------------------------------------
    plat_face = int(7 * PX)
    pav_tone = P.mix(P.hexc("#d7c8a6"), P.hexc("#c3b28f"), n3)
    tile_a, tile_b = a / 15, b / 15 + 0.5 * np.floor(a / 15)
    joints = ((tile_a % 1) < 0.07) | ((tile_b % 1) < 0.07)
    tile_id = (np.floor(tile_a) * 31 + np.floor(tile_b) * 17) % 7 / 7
    pav = pav_tone * (0.94 + 0.1 * tile_id[..., None])
    pav = np.where(joints[..., None], pav * 0.78, pav)
    for pid, (i, j) in PLOTS.items():
        if pid == "slot_08":
            continue
        top = (np.abs(u - i) < PLATFORM) & (np.abs(v - j) < PLATFORM)
        if not top.any():
            continue
        ys, xs = np.nonzero(top)
        r0, r1, c0, c1 = ys.min(), ys.max() + plat_face + 2, xs.min(), xs.max() + 1
        sub = top[r0:r1, c0:c1]
        fc = np.zeros_like(sub)
        for t in range(1, plat_face):
            fc[t:, :] |= sub[:-t, :]
        fc &= ~sub
        cx = (c0 + c1) / 2
        left = (np.arange(c0, c1) < cx)[None, :]
        face_col = np.where(left[..., None], P.hexc("#b2a07c"), P.hexc("#8b7b5e"))
        region = rgb[r0:r1, c0:c1]
        region[:] = np.where(fc[..., None], face_col, region)
        region[:] = np.where(sub[..., None], pav[r0:r1, c0:c1], region)
        # üst kenar ışığı
        rim = sub & ~np.roll(sub, 2, axis=0)
        region[:] = np.where(rim[..., None], np.minimum(region * 1.18, 1), region)

    # --- surlar -------------------------------------------------------------------
    wall_base = (((np.abs(u - WALL_U) < 0.07) & (av < WALL_V + 0.07) & (av > 0.42)) |
                 ((np.abs(av - WALL_V) < 0.07) & (u > WALL_U - 0.07) & (u < QUAY - 0.02)))
    wh = int(WALL_H * PX)
    ys, xs = np.nonzero(wall_base)
    r0, r1 = max(0, ys.min() - wh - 2), ys.max() + 1
    sub = wall_base[r0:r1]
    top = np.zeros_like(sub)
    top[:-wh] = sub[wh:]
    vol = np.zeros_like(sub)
    for t in range(0, wh):
        vol[: sub.shape[0] - t] |= sub[t:]
    facem = vol & ~top
    usub, vsub = u[r0:r1], v[r0:r1]
    along_v = np.abs(usub - WALL_U) < 0.5
    face_col = np.where(along_v[..., None], P.hexc("#9c8c6e"), P.hexc("#c2b190"))
    stone = ((yy_rows := (np.arange(r0, r1)[:, None] % 9)) < 1)
    face_col = np.where(stone[..., None], face_col * 0.8, face_col) * (0.92 + 0.12 * n3[r0:r1, :, None])
    merlon = (((a[r0:r1] + b[r0:r1]) / 9) % 1 < 0.5)
    top_col = np.where(merlon[..., None], P.hexc("#d9cbab"), P.hexc("#7f715a"))
    region = rgb[r0:r1]
    region[:] = np.where(facem[..., None], face_col, region)
    region[:] = np.where(top[..., None], top_col, region)
    alpha[r0:r1] = np.where(vol, 1.0, alpha[r0:r1])

    # --- doku ve ton --------------------------------------------------------------
    rgb = rgb * (0.97 + 0.06 * n3[..., None])
    vign = 1 - 0.18 * P.smoothstep(0.55, 1.0, np.hypot((wx / (x1 - x0)) * 2, (wy / (y1 - y0)) * 2))
    rgb = rgb * vign[..., None]
    rgb = np.clip(rgb, 0, 1)
    img = Image.fromarray((np.dstack([rgb, alpha]) * 255).astype(np.uint8), "RGBA")

    # --- ağaçlar ve kayalar ---------------------------------------------------------
    print("ağaçlar")
    sprites = []
    blocked = paved | inside | (shore < 35) | (farm_in > 0.3) | ((np.abs(u - WALL_U) < 0.9) & (av < WALL_V + 1))
    blocked |= ((np.abs(av - WALL_V) < 0.9) & (u > WALL_U - 1) & (u < QUAY + 0.5))
    forest = P.smoothstep(0.35, 0.7, n2 * 0.6 + hill * 0.9) * (1 - P.smoothstep(1.2, 2.0, slope / PX))
    attempts = 9000
    px = rng.integers(0, W, attempts)
    py = rng.integers(0, H, attempts)
    for x, y in zip(px, py):
        if blocked[y, x]:
            continue
        f = forest[y, x]
        if rng.random() > f * 0.9 + 0.04:
            continue
        hv = hill[y, x]
        kind = rng.choice(["pine", "olive", "cypress", "bush"], p=[0.45, 0.25, 0.12, 0.18] if hv > 0.25 else [0.15, 0.45, 0.15, 0.25])
        sc = rng.uniform(1.35, 1.9)
        sprites.append((y, x, kind, sc))
    # kapı yolunun iki yanında servi dizisi
    for t in np.arange(-3.6, -8.5, -0.42):
        for side in (-1, 1):
            gx, gy = node_pos(t, side * 0.36)
            sx, sy = int((gx - x0) * PX), int((gy - y0) * PX)
            if 0 <= sx < W and 0 <= sy < H and shore[sy, sx] > 40:
                sprites.append((sy, sx, "cypress", 1.7))
    # zeytinlikler: tarlaların bir kısmı düzenli ağaçlık
    for i in np.arange(-2.4, 2.0, 0.28):
        for j in np.arange(-7.5, -3.9, 0.28):
            gx, gy = node_pos(i, j)
            sx, sy = int((gx - x0) * PX), int((gy - y0) * PX)
            if 0 <= sx < W and 0 <= sy < H and shore[sy, sx] > 60 and fid[sy, sx] < 0.18 and hill[sy, sx] < 0.35:
                sprites.append((sy, sx, "olive", 1.25))
    for _ in range(260):
        x, y = rng.integers(0, W), rng.integers(0, H)
        if not blocked[y, x] and hill[y, x] > 0.3:
            sprites.append((y, x, "rock", rng.uniform(1.0, 1.8)))
    sprites.sort()
    makers = {"pine": P.stone_pine, "olive": P.olive_tree, "cypress": P.cypress, "bush": P.bush, "rock": P.rock}
    cache = {}
    for y, x, kind, sc in sprites:
        key = (kind, round(sc, 1), rng.integers(0, 6))
        if key not in cache:
            cache[key] = makers[kind](sc * PX / 1.5, rng)
        P.stamp(img, cache[key], x, y, with_shadow=kind != "rock")
    print(len(sprites), "nesne")

    out_dir = ROOT / "assets" / "map"
    img.save(out_dir / "city_land.webp", quality=88, method=6)

    shore_img = np.clip(0.5 + shore / 400.0, 0, 1)[::4, ::4]
    Image.fromarray((shore_img * 255).astype(np.uint8), "L").save(out_dir / "city_shore.png")

    layout_path = ROOT / "data" / "city_layout.json"
    layout = json.loads(layout_path.read_text())
    for p in layout["plots"]:
        if p["id"] in PLOTS:
            gx, gy = node_pos(*PLOTS[p["id"]])
            p["art_pos"] = [round(gx, 1), round(gy, 1)]
    layout["art_extent"] = list(EXTENT)
    layout_path.write_text(json.dumps(layout, ensure_ascii=False, indent="\t") + "\n")
    print("bitti")


if __name__ == "__main__":
    main()
