"""Writes data/islands.json: every island of the wide sea beyond the first ones.

data/world.json holds the first fourteen islands by hand. This tool strews the
rest over the coordinates 1..size, so that thousands of players find room, and
names each of them. The result is always the same for the same numbers here;
an island's id is its coordinate, so ids never change.

The sea is a wheel round its middle (data/world.json, "rings"): the Taht alone in
the middle, eight great hisars round it, sixteen karakols among the home islands,
and open sea beyond. Nobody lives on those twenty-five; nobody starts within
"start_from". Run from the repository root, then tools/make_world_seed.py:

    python3 tools/make_islands.py
"""
import json
import math
import random
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WORLD = ROOT / "data" / "world.json"
SIZE = 80          # coordinates run from 1 to SIZE both ways
TRIES = 9000
COUNT = 960         # islands beyond the first fourteen
GOODS = ["mermer", "kahve", "cini", "guherchile"]
MONUMENTS = ["kandil_kulesi", "yildiz_rasathanesi", "saat_kulesi", "sebil", "hazine_burcu", "bereket_ambari", "lale_bahcesi", "sancak_kulesi"]

FIRST = "Ak Kara Kızıl Gök Sarı Yeşil Boz Ala Mor Altın Gümüş İnci Yel Tuz Taş Kum Çam Zeytin Defne Kuş Yunus Martı Turna Ay Gün Yıldız Bal Güzel Sakin Derin Uzun Koca Demir Bakır Çift Üç Yedi Kırk Gönül Sefer Derviş Paşa Vezir Kadı Sancak Gemi Deniz Çeşme Pazar".split()
SECOND = "burun kaya koy dere su tepe kum liman pınar taş yalı bel ova göl bahçe hisar kale köy".split()
SINGLE = ("Nergis Menekşe Reyhan Fesleğen Kekik Lavanta Safran Sumak Mersin Nar İncir Badem Ceviz Dut Ayva Turunç Limonluk Üzüm Çınar Servi Ardıç Ihlamur Söğüt Kavak Kızılcık Hanımeli "
          "Yasemin Gelincik Papatya Zambak Şebboy Sardunya Kamelya Leylak Akasya Begonya Fulya Mimoza Nilüfer Ortanca Şakayık Süsen Sedir Porsuk Kestane Fındık Fıstık Hünnap Karadut Böğürtlen "
          "Kumru Bülbül Kırlangıç Leylek Pelikan Karabatak Flamingo Şahin Doğan Kartal Ceylan Yakamoz Poyraz Lodos Karayel Meltem İmbat Gündoğdu Keşişleme Yıldızpoyraz Çakıl Mehtap Şafak Seher Gurup Rüzgâr Dalga Köpük Pusula Dümen Yelken Çapa Fener Sandal Kürek "
          "Mercanköşk Kehribar Yakut Zümrüt Firuze Lâl Akik Billur Sedefkâr Kandil Tespih Kaftan Kavuk Nakış Çeşmibülbül Ebru Hilye Tuğra Divit Rahle").split()
PEOPLE = ("Ahmed Ali Bekir Cafer Davud Emin Ferhad Galib Habib Halil Hamza Haydar Hurşid İbrahim İdris İlyas İshak İsmail Kâmil Kemal Lütfi Mahmud Mesud Musa Mustafa Nazif Necib Nuri Ömer Rasim Rıza Sadık Said Salih Şakir Şerif Tahir Tevfik Vehbi Yakub Yunus Yusuf Zeki Ziya "
          "Adile Azize Behice Cemile Emine Esma Fahriye Gülsüm Hacer Hafize Halide Hatice Kadriye Leyla Makbule Melek Meryem Nazlı Nefise Nigâr Rabia Rukiye Safiye Saliha Şerife Ümmühan Zehra Zeynep").split()
WOMEN = set(PEOPLE[PEOPLE.index("Adile"):])
HISARS = ["Ak Hisar", "Kızıl Hisar", "Boz Hisar", "Gök Hisar", "Demir Hisar", "Kara Hisar", "Yeşil Hisar", "Altın Hisar"]
KARAKOLS = ["Martı", "Turna", "Çapa", "Fener", "Yelken", "Pusula", "Şahin", "Kartal", "Dalga", "Mehtap", "Yakamoz", "Kadırga", "Pelikan", "Dümen", "Mercan", "Yunus"]
MIDDLE = (40, 40)
## The first fourteen islands were drawn round the middle and stand here since the Taht took it.
MOVED = (-11, 16)
TOWNS = ("Yeniköy Pazaryeri Hisarönü Kuyubaşı Değirmenyanı Bağarası Çeşmebaşı Kavaklıdere Sazlıca Ortaköy Yukarıköy Aşağıköy Taşköprü Kışlaönü Hanyeri Bahçeköy Dereağzı Kumluca Çayırova Akçaköy "
         "Balıklı İskele Tepeköy Yalıbaşı Kervanyolu Zindankapı Söğütlü Karapınar Güzelce Eskihisar Narlı Elmalı Ayvalı Cevizli Bademlik Kestanelik Çamlıbel Yaylacık Kayabaşı Köprübaşı").split()


def names(rng):
    out = [f"{w} Adası" for w in dict.fromkeys(SINGLE)]
    for a in FIRST:
        for b in SECOND:
            if a.lower() != b:
                out.append(a + b)
    rng.shuffle(out)
    return out


def wheel(world, home, rows):
    """Takes the strongholds out of the sea and gives every other island its people and its turn."""
    rings = world["rings"]
    firsts = [i["pos"] for i in world["islands"]]
    rows = [r for r in rows if math.dist(MIDDLE, r[:2]) >= rings["empty"] and all(max(abs(r[0] - x), abs(r[1] - y)) > 1 for x, y in firsts)]
    special = [[*MIDDLE, "taht", -1, "Taht Adası"]]
    def pick(radius, angle, kind, region, name):
        x, y = MIDDLE[0] + radius * math.cos(math.radians(angle)), MIDDLE[1] + radius * math.sin(math.radians(angle))
        r = min((r for r in rows if min(math.dist(r[:2], f) for f in firsts) >= 3), key=lambda r: (round(math.dist((x, y), r[:2]), 3), r[0], r[1]))
        rows.remove(r)
        special.append([r[0], r[1], kind, region, name])
        for near in [q for q in rows if kind == "hisar" and math.dist(q[:2], r[:2]) < 2.3]:
            rows.remove(near)     # the strait below its guns stays open water
    for i in range(8):
        pick(rings["hisar"], 22.5 + 45 * i, "hisar", i, HISARS[i])
    for i in range(16):
        pick(rings["karakol"], 22.5 + 45 * (i // 2) + (11 if i % 2 else -11), "karakol", i // 2, KARAKOLS[i] + " Karakolu")
    rng = random.Random(1453)
    far = max(math.dist(home, (x, y)) for x in (1, SIZE) for y in (1, SIZE))
    region = lambda r: int(math.degrees(math.atan2(r[1] - MIDDLE[1], r[0] - MIDDLE[0])) % 360 // 45)
    for r in rows:
        # Governors sit thick round the first islands; far out the land is free.
        d = math.dist(home, r[:2])
        count = rng.randint(3, 7) if d < 7 else rng.randint(1, 4) if d < 14 else rng.choice([0, 0, 0, 1, 1, 2])
        r[5] = []
        for s in sorted(rng.sample([s["id"] for s in world["spot_layout"]], count)):
            who = rng.choice(PEOPLE)
            title = rng.choice(["Hatun", "Hanım"]) if who in WOMEN else rng.choice(["Ağa", "Bey", "Çelebi", "Efendi", "Reis", "Kaptan"])
            r[5].append([s, rng.choice(TOWNS), f"{who} {title}", min(20, max(1, round(rng.uniform(1, 6) + d / far * 12)))])
    # The server settles new players in this order: the home ring first, region after region in
    # turn so that no water grows crowded; then the outer sea; the waters of the hisars last.
    mid = (rings["start_from"] + rings["start_to"]) / 2
    def turn(r):
        d = math.dist(MIDDLE, r[:2])
        belt = 0 if rings["start_from"] <= d <= rings["start_to"] else 1 if d > rings["start_to"] else 2
        return (belt, round(abs(d - mid) if belt == 0 else d if belt == 1 else -d, 3), r[0], r[1])
    rows.sort(key=turn)
    place, seen = {}, {}
    for r in rows:
        key = (turn(r)[0], region(r))
        seen[key] = seen.get(key, 0) + 1
        place[r[0], r[1]] = (key[0], seen[key], key[1])
    rows.sort(key=lambda r: place[r[0], r[1]])
    return rows, special


def main():
    world = json.loads(WORLD.read_text(encoding="utf-8"))
    rng = random.Random(1299)
    home = next(i for i in world["islands"] if i["id"] == world["home_island"])["pos"]
    old = lambda i: (i["pos"][0] - MOVED[0], i["pos"][1] - MOVED[1])
    taken = {old(i): i["resource"] for i in world["islands"]}
    marks = {old(i): i["monument"] for i in world["islands"]}
    used = {i["name"] for i in world["islands"]}
    pool = [n for n in names(rng) if n not in used]
    # Slow swells of the sea floor: thick archipelagos here, open water there.
    swell = [(rng.uniform(.06, .22), rng.uniform(.06, .22), rng.uniform(0, 6.3)) for _ in range(5)]
    thick = lambda x, y: sum(math.sin(a * x + b * y + c) for a, b, c in swell) / 5
    far = max(math.dist(MIDDLE, (x, y)) for x in (1, SIZE) for y in (1, SIZE))
    out = []
    for _ in range(TRIES):
        if len(out) == COUNT:
            break
        x, y = rng.randint(2, SIZE - 1), rng.randint(2, SIZE - 1)
        near = [(i, j) for i in range(x - 1, x + 2) for j in range(y - 1, y + 2)]
        if any(c in taken for c in near) or rng.random() > .62 + thick(x, y) * .75:
            continue
        around = [(c, r) for c, r in taken.items() if math.dist(c, (x, y)) < 3.2]
        goods = sorted(GOODS, key=lambda g: (sum(r == g for _, r in around), rng.random()))
        seen = {marks[c] for c, _ in around}
        mark = rng.choice([m for m in MONUMENTS if m not in seen] or MONUMENTS)
        taken[(x, y)], marks[(x, y)] = goods[0], mark
        d = math.dist(MIDDLE, (x, y))
        # Governors sit thick round the first islands; far out the land is free.
        count = rng.randint(3, 7) if d < 7 else rng.randint(1, 4) if d < 14 else rng.choice([0, 0, 0, 1, 1, 2])
        spots = sorted(rng.sample([s["id"] for s in world["spot_layout"]], count))
        rulers = []
        for s in spots:
            who = rng.choice(PEOPLE)
            title = rng.choice(["Hatun", "Hanım"]) if who in WOMEN else rng.choice(["Ağa", "Bey", "Çelebi", "Efendi", "Reis", "Kaptan"])
            rulers.append([s, rng.choice(TOWNS), f"{who} {title}", min(20, max(1, round(rng.uniform(1, 6) + d / far * 12)))])
        out.append([x, y, GOODS.index(goods[0]), MONUMENTS.index(mark), "", rulers])
    out.sort(key=lambda r: (round(math.dist(MIDDLE, r[:2]), 3), r[0], r[1]))
    assert len(pool) >= len(out), (len(pool), len(out))
    for row, name in zip(out, pool):
        row[4] = name
    out, special = wheel(world, home, out)
    text = "{\n\"note\": \"Written by tools/make_islands.py; do not edit. Rows: x, y, good, monument, name, governors [spot, city, owner, level]. Special: x, y, kind, region, name.\",\n"
    text += f"\"goods\": {json.dumps(GOODS)},\n\"monuments\": {json.dumps(MONUMENTS)},\n\"special\": [\n"
    text += ",\n".join(json.dumps(r, ensure_ascii=False, separators=(",", ":")) for r in special) + "\n],\n\"rows\": [\n"
    text += ",\n".join(json.dumps(r, ensure_ascii=False, separators=(",", ":")) for r in out) + "\n]\n}\n"
    (ROOT / "data" / "islands.json").write_text(text, encoding="utf-8")
    print(len(out), "islands,", sum(len(r[5]) for r in out), "governors,", (len(out) + len(world["islands"])) * len(world["spot_layout"]), "city places, names left", len(pool) - len(out))


main()
