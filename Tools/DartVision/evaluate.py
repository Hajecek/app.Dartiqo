"""Změří natrénovanou síť na snímcích, které při tréninku neviděla.

Práh jistoty se vybere na validační části a s ním se pak jednou změří testovací část,
takže čísla z testu nejsou přikrášlená laděním.

    python -I evaluate.py --task tips --checkpoint work/tips/best.pt --labels work/labels.json --images raw/images/cropped_images/800
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import argparse
import json
import math

import numpy as np
import torch
from torch.utils.data import DataLoader

import board
from dataset import BoardDataset, TipDataset
from model import PointNet
from train import MATCH, SIZES, find, peaks

# Od jaké jistoty bere aplikace bod terče (`BoardPointModel.threshold`) a jak blízko okraje výřezu
# ho ještě vezme (`BoardPointModel.edge`).
BOARD_THRESHOLD = 0.3
BOARD_EDGE = 8.0

THRESHOLDS = (0.2, 0.25, 0.3, 0.35, 0.4, 0.45, 0.5, 0.55, 0.6)


@torch.no_grad()
def outcomes(net, loader, device, size: int, thresholds) -> dict:
    """Jedním průchodem pro každý práh: jak dopadla celá kola (snímek = až tři šipky) a jednotlivé hroty."""
    net.eval()
    stats = {t: dict(images=0, right=0, missing=0, extra=0, field=0, tp=0, fp=0, fn=0, error=0.0, same=0) for t in thresholds}
    to_board = lambda p: ((p[0] / size * 2 - 1) * board.REACH, (p[1] / size * 2 - 1) * board.REACH)
    for image, _, _, _, tips in loader:
        logits, offset = net(image.to(device))
        peak = peaks(logits).cpu().numpy()
        offset = torch.sigmoid(offset).cpu().numpy()
        for index in range(len(image)):
            truth = [to_board(p) for p in tips[index].tolist() if p[0] >= 0]
            for threshold in thresholds:
                found = [to_board(p) for p in find(peak[index, 0], offset[index], threshold, 3)]
                s = stats[threshold]
                s["images"] += 1
                # Kolo je správně, když sedí součet bodů (stejně to měří článek DeepDarts). Šipka mimo bodovaná
                # pole, kterou síť nenašla, tedy nevadí. U špatných kol se rozliší, čím to bylo.
                if sum(board.score(*p) for p in found) == sum(board.score(*p) for p in truth):
                    s["right"] += 1
                elif len(found) < len(truth):
                    s["missing"] += 1
                elif len(found) > len(truth):
                    s["extra"] += 1
                else:
                    s["field"] += 1
                left = list(found)
                for point in truth:
                    nearest = min(left, key=lambda q: math.hypot(q[0] - point[0], q[1] - point[1]), default=None)
                    distance = math.hypot(nearest[0] - point[0], nearest[1] - point[1]) if nearest else float("inf")
                    if distance <= MATCH:
                        left.remove(nearest)
                        s["tp"] += 1
                        s["error"] += distance
                        s["same"] += board.score(*nearest) == board.score(*point)
                    else:
                        s["fn"] += 1
                s["fp"] += len(left)
    return stats


@torch.no_grad()
def boards(net, loader, device, size: int, threshold: float = BOARD_THRESHOLD, margin: float = 12.0) -> dict:
    """Terč celý v záběru: jak často síť najde všechny čtyři body a jak přesně (chyba v poloměrech terče).
    Terč zčásti mimo záběr: jak často ho síť přesto ohlásí celý."""
    net.eval()
    whole = found = partial = fooled = 0
    errors = []
    for image, _, _, _, cal in loader:
        logits, offset = net(image.to(device))
        peak = peaks(logits).cpu().numpy()
        offset = torch.sigmoid(offset).cpu().numpy()
        for index in range(len(image)):
            truth = cal[index].numpy()
            points = [find(peak[index, channel], offset[index], threshold, 1) for channel in range(4)]
            complete = all(points) and all(BOARD_EDGE <= value <= size - BOARD_EDGE for p in points for value in p[0][:2])
            if ((truth >= margin) & (truth <= size - 1 - margin)).all():
                whole += 1
                if complete:
                    found += 1
                    radius = np.linalg.norm(truth - truth.mean(axis=0), axis=1).mean()
                    errors.append(max(math.hypot(p[0][0] - t[0], p[0][1] - t[1]) for p, t in zip(points, truth)) / radius)
            elif ((truth < 0) | (truth > size - 1)).any():
                partial += 1
                fooled += complete
    errors = np.array(errors) if errors else np.array([1.0])
    return {
        "whole": whole,
        "found": found / max(whole, 1),
        "error": float(np.median(errors)),
        "error_p95": float(np.percentile(errors, 95)),
        "error_max": float(errors.max()),
        "bad": float((errors > 0.03).mean()),
        "partial": partial,
        "fooled": fooled / max(partial, 1),
    }


@torch.no_grad()
def phantom(net, loader, device, threshold: float = BOARD_THRESHOLD) -> float:
    """Podíl snímků bez terče, ve kterých síť přesto našla všechny čtyři body."""
    net.eval()
    images = fooled = 0
    for image, _, _, _, _ in loader:
        logits, _ = net(image.to(device))
        strongest = torch.sigmoid(logits).flatten(2).max(dim=2).values
        images += len(image)
        fooled += int((strongest >= threshold).all(dim=1).sum())
    return fooled / max(images, 1)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--task", choices=["tips", "board"], required=True)
    parser.add_argument("--checkpoint", required=True)
    parser.add_argument("--labels", required=True)
    parser.add_argument("--images", required=True)
    parser.add_argument("--batch", type=int, default=24)
    parser.add_argument("--json", default="", help="kam uložit výsledky")
    parser.add_argument("--validation-only", action="store_true", help="jen ověřovací část (výběr mezi uloženými stavy sítě), test nechat netknutý")
    args = parser.parse_args()

    device = torch.device("mps" if torch.backends.mps.is_available() else "cpu")
    size = SIZES[args.task]
    state = torch.load(args.checkpoint, map_location=device, weights_only=True)
    net = PointNet(points=1 if args.task == "tips" else 4).to(device)
    net.load_state_dict(state["average"])
    net.eval()
    Data = TipDataset if args.task == "tips" else BoardDataset
    loader = lambda split, name: DataLoader(Data(args.labels, args.images, split, size, sets=(name,)), batch_size=args.batch, num_workers=4)
    report = {"task": args.task, "epoch": state["epoch"] + 1}

    if args.task == "board":
        for name in ("d1", "d2"):
            r = boards(net, loader("test", name), device, size)
            report[name] = r
            print(
                f"test {name}: terč celý v záběru {r['whole']} snímků, nalezen v {r['found'] * 100:.1f} %, nejhorší ze čtyř bodů vedle o "
                f"{r['error'] * 100:.2f} % poloměru (medián; 95 % snímků do {r['error_p95'] * 100:.2f} %, nejvíc {r['error_max'] * 100:.1f} %, "
                f"přes 3 % u {r['bad'] * 100:.2f} %)  |  terč zčásti mimo záběr {r['partial']} snímků, přesto ohlášen v {r['fooled'] * 100:.1f} %"
            )
        blank = DataLoader(BoardDataset(args.labels, args.images, "test", size, empty=1.0), batch_size=args.batch, num_workers=4)
        report["phantom"] = phantom(net, blank, device)
        print(f"test bez terče v záběru: falešný terč v {report['phantom'] * 100:.2f} % snímků")
    else:
        # Jeden práh pro oba terče: ten, který dá nejvíc správných kol na všech ověřovacích snímcích dohromady.
        # (Druhý terč jich má jen 70, průměr obou terčů by se řídil hlavně náhodou.)
        validation = {name: outcomes(net, loader("val", name), device, size, THRESHOLDS) for name in ("d1", "d2")}
        scores = {t: sum(v[t]["right"] for v in validation.values()) / max(sum(v[t]["images"] for v in validation.values()), 1) for t in THRESHOLDS}
        threshold = max(scores, key=scores.get)
        report["threshold"] = threshold
        report["validation"] = scores
        print("validace, správná kola podle prahu:", "  ".join(f"{t}: {s * 100:.1f} %" for t, s in scores.items()))
        print(f"vybraný práh {threshold}: {scores[threshold] * 100:.2f} % kol správně na ověřovacích snímcích")
        for name in () if args.validation_only else ("d1", "d2"):
            s = outcomes(net, loader("test", name), device, size, (threshold,))[threshold]
            report[name] = s
            n, tips = max(s["images"], 1), max(s["tp"], 1)
            print(
                f"test {name}: {s['images']} kol, správně {s['right'] / n * 100:.1f} %  (chybí šipka {s['missing'] / n * 100:.1f} %, "
                f"šipka navíc {s['extra'] / n * 100:.1f} %, jiné pole {s['field'] / n * 100:.1f} %)  |  hroty: nalezeno {s['tp'] / max(s['tp'] + s['fn'], 1) * 100:.1f} %, "
                f"falešných {s['fp'] / max(s['tp'] + s['fp'], 1) * 100:.1f} %, chyba {s['error'] / tips * board.DOUBLE_MM:.2f} mm, správné pole {s['same'] / tips * 100:.1f} %"
            )
    if args.json:
        with open(args.json, "w") as handle:
            json.dump(report, handle, indent=1)


if __name__ == "__main__":
    main()
