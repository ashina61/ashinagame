"""data/akin.json'u okunur düzende yazar."""
import json


def lines(v, deep):
    """One line for each entry two levels down, so the rules stay easy to read."""
    one = lambda x: json.dumps(x, ensure_ascii=False)
    if deep == 2 or not isinstance(v, (dict, list)) or not any(isinstance(x, (dict, list)) for x in (v.values() if isinstance(v, dict) else v)):
        return one(v)
    tab = "\t" * (deep + 1)
    if isinstance(v, dict):
        return "{\n" + ",\n".join(f"{tab}{one(k)}: {lines(x, deep + 1)}" for k, x in v.items()) + "\n" + "\t" * deep + "}"
    return "[\n" + ",\n".join(tab + one(x) for x in v) + "\n" + "\t" * deep + "]"


def write(d, path):
    with open(path, "w") as f:
        f.write("{\n" + ",\n".join(f"\t{json.dumps(k)}: {lines(v, 1)}" for k, v in d.items()) + "\n}\n")
