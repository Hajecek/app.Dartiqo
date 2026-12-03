"""Převede `labels.pkl` z datasetu DeepDarts na obyčejný JSON.

Pickle umí při načtení spustit cizí kód, proto se čte přes omezený unpickler, který povolí jen třídy
numpy a pandas. Spouštět s `python -I`.

    python -I labels.py raw/labels/labels.pkl work/labels.json
"""

import json
import pickle
import sys

# Přesně ty třídy, ze kterých se tabulka popisků skládá. Cokoli jiného v souboru načtení zastaví.
ALLOWED = {
    ("builtins", "slice"),
    ("numpy", "dtype"),
    ("numpy", "ndarray"),
    ("numpy.core.multiarray", "_reconstruct"),
    ("numpy.core.multiarray", "scalar"),
    ("pandas.core.frame", "DataFrame"),
    ("pandas.core.indexes.base", "Index"),
    ("pandas.core.indexes.base", "_new_Index"),
    ("pandas.core.indexes.range", "RangeIndex"),
    ("pandas.core.internals.managers", "BlockManager"),
}

# Rozdělení podle dnů sběru, stejné jako v DeepDarts (D1: 12k / 1k / 2k, D2: 830 / 70 / 150).
VAL = {"d1_02_06_2020", "d1_02_16_2020", "d1_02_22_2020", "d2_02_03_2021", "d2_02_05_2021"}
TEST = {
    "d1_03_03_2020", "d1_03_19_2020", "d1_03_23_2020", "d1_03_27_2020", "d1_03_28_2020", "d1_03_30_2020",
    "d1_03_31_2020", "d2_03_03_2020", "d2_02_10_2021", "d2_02_03_2021_2",
}


class SafeUnpickler(pickle.Unpickler):
    def find_class(self, module, name):
        if (module, name) not in ALLOWED:
            raise pickle.UnpicklingError(f"nepovolená třída {module}.{name}")
        return super().find_class(module, name)


def main(source: str, target: str) -> None:
    with open(source, "rb") as handle:
        frame = SafeUnpickler(handle).load()
    rows = []
    for folder, name, xy in zip(frame.img_folder, frame.img_name, frame.xy):
        points = [[float(x), float(y)] for x, y in xy]
        if len(points) < 4:
            continue
        split = "val" if folder in VAL else "test" if folder in TEST else "train"
        rows.append({
            "folder": str(folder), "name": str(name), "set": "d2" if str(folder).startswith("d2") else "d1",
            "split": split, "cal": points[:4], "darts": points[4:7],
        })
    with open(target, "w") as handle:
        json.dump(rows, handle)
    counts = {}
    for row in rows:
        key = f"{row['set']}/{row['split']}"
        counts[key] = counts.get(key, 0) + 1
    print(len(rows), "obrázků", counts)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
