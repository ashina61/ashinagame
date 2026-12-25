"""Şehre akının sur halkasını yazar: python akin_sehir.py <oyun klasörü> (oyuna.py plan'dan sonra)
Surun orta çizgisi (data/city_layout.json life.wall: batıdaki deniz burcundan şehrin çevresinden doğudakine) parçalara bölünür;
her kapı bir parçanın tam ortasına gelir. Halkayı denizde liman zinciri kapatır: son parça odur.
Sonuç: data/akin.json town.ring, town.towers, town.gates."""
import json, math, sys
game = sys.argv[1]
PART = 115.0                     # bir sur parçası (şehir birimi)
life = json.load(open(game + "/data/city_layout.json"))["life"]
path = [tuple(q) for q in life["wall"]]
for g in life["gates"]:           # the north gate stands in a gap of the line
    if min(math.dist(g, p) for p in path) > 30:
        i = min(range(len(path) - 1), key=lambda k: math.dist(path[k], g) + math.dist(path[k + 1], g))
        path.insert(i + 1, tuple(g))


def nearest(p):
    return min(range(len(path)), key=lambda i: math.dist(path[i], p))


def cut(points, from_gate, to_gate):
    """The corners along these points: half a part away from a gate, on the point itself at the sea."""
    at = [0.0]
    for a, b in zip(points, points[1:]):
        at.append(at[-1] + math.dist(a, b))
    a, b = (PART / 2 if from_gate else 0.0), at[-1] - (PART / 2 if to_gate else 0.0)
    n = max(1, round((b - a) / PART))
    out = []
    for i in range(n + 1):
        t = min(at[-1], a + (b - a) * i / n)
        j = max(k for k in range(len(at) - 1) if at[k] <= t)
        f = (t - at[j]) / max(1e-6, at[j + 1] - at[j])
        out.append([round(points[j][k] + (points[j + 1][k] - points[j][k]) * f) for k in (0, 1)])
    return out


doors = sorted(nearest(g) for g in life["gates"])
ends = [0] + doors + [len(path) - 1]
ring = []
for n, (a, b) in enumerate(zip(ends, ends[1:])):
    ring += cut(path[a:b + 1], n > 0, n < len(doors))
middle = [((a[0] + b[0]) / 2, (a[1] + b[1]) / 2) for a, b in zip(ring, ring[1:])]
gates = [min(range(len(middle)), key=lambda i: math.dist(middle[i], path[g])) for g in doors]
towers = sorted({min(range(len(middle)), key=lambda i: math.dist(middle[i], (t[0], t[1] + 66))) for t in life["towers"]})


def place(p):
    """Where along the ring this point lies: the number of the piece and how far along it."""
    best = (1e9, 0.0)
    for i, (a, b) in enumerate(zip(ring, ring[1:])):
        dx, dy = b[0] - a[0], b[1] - a[1]
        t = max(0.0, min(1.0, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / (dx * dx + dy * dy)))
        best = min(best, (math.dist(p, (a[0] + dx * t, a[1] + dy * t)), i + t))
    return round(best[1], 3)


d = json.load(open(game + "/data/akin.json"))
d["town"].setdefault("stairs", {})["at"] = [[place(p) for p in s] for s in life["stairs"]]
d["town"].update(ring=ring, towers=[t for t in towers if t not in gates], gates=gates)
sys.path.insert(0, __file__.rsplit("/", 1)[0])
from duzen import write
write(d, game + "/data/akin.json")
print(len(ring), "parça,", len(d["town"]["towers"]), "burç, kapılar", gates, [middle[g] for g in gates], sorted(round(math.dist(a, b)) for a, b in zip(ring, ring[1:]))[::8])
