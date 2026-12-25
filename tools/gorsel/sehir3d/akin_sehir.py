"""Şehre akının sur halkasını yazar: python akin_sehir.py <oyun klasörü>
Surda gezen nöbetçilerin yolu (data/city_layout.json life.patrols) yere indirilir ve eşit parçalara bölünür;
kuzey kapısı ile liman kapısı birer parçanın tam ortasına gelir. Sonuç: data/akin.json town.ring, town.towers."""
import json, math, sys
game = sys.argv[1]
PART, DOWN = 115.0, 42          # bir sur parçası (şehir birimi); nöbetçi yolundan yere
life = json.load(open(game + "/data/city_layout.json"))["life"]
path = [tuple(q) for r in life["patrols"] for q in r[1:]]
path.sort(key=lambda q: math.atan2(q[1] + 200, q[0]))
path = [(a, b + DOWN) for a, b in path]


def cut(points):
    """Points from one gate to the other, half a part away from both."""
    at = [0.0]
    for a, b in zip(points, points[1:]):
        at.append(at[-1] + math.dist(a, b))
    n = round(at[-1] / PART)
    out = []
    for i in range(n):
        t = at[-1] * (i + .5) / n
        j = max(k for k in range(len(at) - 1) if at[k] <= t)
        f = (t - at[j]) / max(1e-6, at[j + 1] - at[j])
        out.append([round(points[j][k] + (points[j + 1][k] - points[j][k]) * f) for k in (0, 1)])
    return out


north, south = (0, -1118), (0, 769)
east = [north] + sorted([p for p in path if p[0] > 0], key=lambda q: math.atan2(q[1] + 200, q[0])) + [south]
west = [south] + sorted([p for p in path if p[0] < 0], key=lambda q: math.atan2(q[1] + 200, q[0]) % math.tau) + [north]
ring = cut(east) + cut(west)
middle = [((a[0] + b[0]) / 2, (a[1] + b[1]) / 2) for a, b in zip(ring, ring[1:] + ring[:1])]
towers = sorted({min(range(len(middle)), key=lambda i: math.dist(middle[i], (t[0], t[1] + 62))) for t in life["towers"]})
gates = [min(range(len(middle)), key=lambda i: math.dist(middle[i], g)) for g in (north, south)]
d = json.load(open(game + "/data/akin.json"))
d["town"].update(ring=ring, towers=[t for t in towers if t not in gates], gates=gates)
sys.path.insert(0, __file__.rsplit("/", 1)[0])
from duzen import write
write(d, game + "/data/akin.json")
print(len(ring), "parça,", len(d["town"]["towers"]), "burç, kapılar", gates, [middle[g] for g in gates])
