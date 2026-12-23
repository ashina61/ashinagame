"""Writes data/islands.json: every island of the wide sea beyond the first ones.

data/world.json holds the first fourteen islands by hand. This tool strews the
rest over the coordinates 1..size, so that thousands of players find room, and
names each of them. The result is always the same for the same numbers here;
an island's id is its coordinate, so ids never change. Run from the repository
root, then run tools/make_world_seed.py for the server:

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


def main():
    world = json.loads(WORLD.read_text(encoding="utf-8"))
    rng = random.Random(1299)
    home = next(i for i in world["islands"] if i["id"] == world["home_island"])["pos"]
    taken = {tuple(i["pos"]): i["resource"] for i in world["islands"]}
    marks = {tuple(i["pos"]): i["monument"] for i in world["islands"]}
    used = {i["name"] for i in world["islands"]}
    pool = [n for n in names(rng) if n not in used]
    # Slow swells of the sea floor: thick archipelagos here, open water there.
    swell = [(rng.uniform(.06, .22), rng.uniform(.06, .22), rng.uniform(0, 6.3)) for _ in range(5)]
    thick = lambda x, y: sum(math.sin(a * x + b * y + c) for a, b, c in swell) / 5
    lead = [math.dist(home, (x, y)) for x in (1, SIZE) for y in (1, SIZE)]
    far = max(lead)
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
        d = math.dist(home, (x, y))
        # Governors sit thick round the first islands; far out the land is free.
        count = rng.randint(3, 7) if d < 7 else rng.randint(1, 4) if d < 14 else rng.choice([0, 0, 0, 1, 1, 2])
        spots = sorted(rng.sample([s["id"] for s in world["spot_layout"]], count))
        rulers = []
        for s in spots:
            who = rng.choice(PEOPLE)
            title = rng.choice(["Hatun", "Hanım"]) if who in WOMEN else rng.choice(["Ağa", "Bey", "Çelebi", "Efendi", "Reis", "Kaptan"])
            rulers.append([s, rng.choice(TOWNS), f"{who} {title}", min(20, max(1, round(rng.uniform(1, 6) + d / far * 12)))])
        out.append([x, y, GOODS.index(goods[0]), MONUMENTS.index(mark), "", rulers])
    # From the middle outwards: the server settles new players in this order.
    out.sort(key=lambda r: (round(math.dist(home, r[:2]), 3), r[0], r[1]))
    assert len(pool) >= len(out), (len(pool), len(out))
    for row, name in zip(out, pool):
        row[4] = name
    text = "{\n\"note\": \"Written by tools/make_islands.py; do not edit. Rows: x, y, good, monument, name, governors [spot, city, owner, level].\",\n"
    text += f"\"goods\": {json.dumps(GOODS)},\n\"monuments\": {json.dumps(MONUMENTS)},\n\"rows\": [\n"
    text += ",\n".join(json.dumps(r, ensure_ascii=False, separators=(",", ":")) for r in out) + "\n]\n}\n"
    (ROOT / "data" / "islands.json").write_text(text, encoding="utf-8")
    print(len(out), "islands,", sum(len(r[5]) for r in out), "governors,", (len(out) + len(world["islands"])) * len(world["spot_layout"]), "city places, names left", len(pool) - len(out))


main()
