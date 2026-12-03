"""Dvojice snímků „před šipkou“ a „po šipce“ ze snímků DeepDarts.

Dataset se fotil po každé šipce ze stejného místa, takže dva snímky po sobě se liší jen jednou šipkou.
Z nich se síť učí to, co potřebuje aplikace: kde vězí hrot šipky, která přibyla.

Prázdný terč před první šipkou v datasetu skoro není. Udělá se z více snímků stejného postavení kamery
jako medián bod po bodu: šipky jsou pokaždé jinde, takže z mediánu vypadnou.

    python -I pairs.py work/labels.json raw/images/cropped_images/800 work/pairs.json work/empty
"""

import json
import math
import os
import sys

import cv2
import numpy as np

# Dva popisky téhož hrotu se liší nejvýš o tolik (podíl strany výřezu).
SAME = 0.004
# Nejméně tolik snímků jednoho postavení kamery, aby medián šipky spolehlivě vyhodil.
MIN_GROUP = 9
MAX_GROUP = 41


def same(a, b) -> bool:
    return math.hypot(a[0] - b[0], a[1] - b[1]) < SAME


def group_key(row: dict) -> str:
    return row["folder"] + "|" + ",".join(f"{value:.4f}" for point in row["cal"] for value in point)


def extends(before: dict, after: dict, added: int) -> bool:
    """`after` je `before` a `added` šipek navíc, ze stejného místa."""
    if before["folder"] != after["folder"] or group_key(before) != group_key(after):
        return False
    if len(after["darts"]) != len(before["darts"]) + added:
        return False
    return all(same(a, b) for a, b in zip(before["darts"], after["darts"]))


def main():
    labels, images, out, empties = sys.argv[1:5]
    with open(labels) as handle:
        rows = json.load(handle)
    os.makedirs(empties, exist_ok=True)

    groups: dict = {}
    for index, row in enumerate(rows):
        groups.setdefault(group_key(row), []).append(index)

    empty: dict = {}
    for number, (key, members) in enumerate(sorted(groups.items())):
        if len(members) < MIN_GROUP:
            continue
        # Nejdřív snímky s nejméně šipkami, rozprostřené přes celé focení.
        order = sorted(members, key=lambda i: len(rows[i]["darts"]))
        fewest = [i for i in order if len(rows[i]["darts"]) <= 1] or order
        step = max(1, len(fewest) // MAX_GROUP)
        chosen = fewest[::step][:MAX_GROUP]
        if len(chosen) < MIN_GROUP:
            chosen = order[:MAX_GROUP]
        name = f"{rows[members[0]]['folder']}-{number:04d}.png"
        path = os.path.join(empties, name)
        if not os.path.exists(path):
            stack = np.stack([cv2.imread(os.path.join(images, rows[i]["folder"], rows[i]["name"]), cv2.IMREAD_COLOR) for i in chosen])
            cv2.imwrite(path, np.median(stack, axis=0).astype(np.uint8))
        empty[key] = name
        if number % 50 == 0:
            print(f"prázdné terče: {number}/{len(groups)}", flush=True)

    pairs = []
    for index, row in enumerate(rows):
        key = group_key(row)
        count = len(row["darts"])
        entry = None
        if index > 0 and extends(rows[index - 1], row, 1):
            entry = {"before": index - 1, "new": [count - 1]}
        elif count == 1 and key in empty:
            entry = {"empty": empty[key], "new": [0]}
        # `ground` je prázdný terč téhož postavení kamery: podle něj se pozná, co ve snímku jsou šipky.
        ground = {"ground": empty[key]} if key in empty else {}
        if entry:
            pairs.append({"after": index, "set": row["set"], "split": row["split"], **entry, **ground})
        # Dvě šipky mezi snímky: když aplikace jednu nestihne, uvidí obě najednou.
        if index > 1 and extends(rows[index - 2], row, 2):
            pairs.append({"after": index, "before": index - 2, "new": [count - 2, count - 1], "set": row["set"], "split": row["split"], "double": True, **ground})
        elif count == 2 and key in empty and index > 0 and extends(rows[index - 1], row, 1):
            pairs.append({"after": index, "empty": empty[key], "new": [0, 1], "set": row["set"], "split": row["split"], "double": True, **ground})

    with open(out, "w") as handle:
        json.dump({"pairs": pairs, "empty": empty}, handle)
    single = [p for p in pairs if not p.get("double")]
    for name in ("d1", "d2"):
        for split in ("train", "val", "test"):
            part = [p for p in single if p["set"] == name and p["split"] == split]
            first = sum("empty" in p for p in part)
            print(f"{name} {split}: {len(part)} dvojic, z toho {first} první šipka na prázdný terč")
    print(f"dvojic se dvěma šipkami: {len(pairs) - len(single)}, prázdných terčů: {len(empty)}")


if __name__ == "__main__":
    main()
