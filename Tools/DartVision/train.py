"""Trénink sítě na hrot nové šipky ze snímků před a po (`--task pair`), na všechny hroty v jednom
snímku (`--task tips`) nebo na kalibrační body terče (`--task board`).

    python -I train.py --task pair --labels work/labels.json --images raw/images/cropped_images/800 \
        --pairs work/pairs.json --empties work/empty --init work/tips/last.pt --out work/pair
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import argparse
import copy
import math
import time

import numpy as np
import torch
from torch.nn import functional as F
from torch.utils.data import DataLoader

import board
from dataset import BoardDataset, PairDataset, TipDataset
from model import STRIDE, PointNet, focal_loss

SIZES = {"tips": 640, "board": 384, "pair": 640}
# Hrot se počítá za nalezený do 6,8 mm od skutečného.
MATCH = 0.04


def peaks(logits: torch.Tensor) -> torch.Tensor:
    heat = torch.sigmoid(logits)
    return heat * (heat == F.max_pool2d(heat, 3, 1, 1)).float()


def find(peak: np.ndarray, offset: np.ndarray, threshold: float, limit: int) -> list:
    """Nejsilnější vrcholy jednoho kanálu jako (x, y, jistota) v pixelech vstupu."""
    order = np.argsort(peak, axis=None)[::-1][:limit]
    found = []
    for index in order:
        row, column = divmod(int(index), peak.shape[1])
        if peak[row, column] < threshold:
            break
        found.append(((column + offset[0, row, column]) * STRIDE, (row + offset[1, row, column]) * STRIDE, float(peak[row, column])))
    return found


@torch.no_grad()
def evaluate_tips(net, loader, device, size: int, thresholds=(0.25, 0.35, 0.45, 0.55)) -> dict:
    net.eval()
    stats = {t: dict(images=0, correct=0, tp=0, fp=0, fn=0, error=0.0, same=0) for t in thresholds}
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
                s["correct"] += sum(board.score(*p) for p in found) == sum(board.score(*p) for p in truth)
                left = list(found)
                for point in truth:
                    if not left:
                        s["fn"] += 1
                        continue
                    nearest = min(left, key=lambda q: math.hypot(q[0] - point[0], q[1] - point[1]))
                    distance = math.hypot(nearest[0] - point[0], nearest[1] - point[1])
                    if distance <= MATCH:
                        left.remove(nearest)
                        s["tp"] += 1
                        s["error"] += distance
                        s["same"] += board.score(*nearest) == board.score(*point)
                    else:
                        s["fn"] += 1
                s["fp"] += len(left)
    best = max(thresholds, key=lambda t: stats[t]["correct"])
    s = stats[best]
    return {
        "threshold": best,
        "pcs": s["correct"] / max(s["images"], 1),
        "precision": s["tp"] / max(s["tp"] + s["fp"], 1),
        "recall": s["tp"] / max(s["tp"] + s["fn"], 1),
        "error_mm": s["error"] / max(s["tp"], 1) * board.DOUBLE_MM,
        "same_field": s["same"] / max(s["tp"], 1),
        "images": s["images"],
    }


@torch.no_grad()
def evaluate_pairs(net, loader, device, size: int, thresholds=(0.25, 0.35, 0.45, 0.55)) -> dict:
    """Nová šipka ze dvojice snímků: bere se nejjistější bod. Správně je, když padne do stejného pole jako skutečný hrot."""
    net.eval()
    stats = {t: dict(pairs=0, found=0, field=0, near=0, extra=0, error=0.0) for t in thresholds}
    to_board = lambda p: ((p[0] / size * 2 - 1) * board.REACH, (p[1] / size * 2 - 1) * board.REACH)
    for image, _, _, _, tips in loader:
        logits, offset = net(image.to(device))
        peak = peaks(logits).cpu().numpy()
        offset = torch.sigmoid(offset).cpu().numpy()
        for index in range(len(image)):
            truth = [to_board(p) for p in tips[index].tolist() if p[0] >= 0]
            if len(truth) != 1:
                continue
            for threshold in thresholds:
                found = [to_board(p) for p in find(peak[index, 0], offset[index], threshold, 3)]
                s = stats[threshold]
                s["pairs"] += 1
                s["extra"] += max(0, len(found) - 1)
                if not found:
                    continue
                s["found"] += 1
                distance = math.hypot(found[0][0] - truth[0][0], found[0][1] - truth[0][1])
                s["field"] += board.score(*found[0]) == board.score(*truth[0])
                if distance <= MATCH:
                    s["near"] += 1
                    s["error"] += distance
    best = max(thresholds, key=lambda t: stats[t]["field"])
    s = stats[best]
    n = max(s["pairs"], 1)
    return {
        "threshold": best, "field": s["field"] / n, "found": s["found"] / n, "near": s["near"] / n,
        "extra": s["extra"] / n, "error_mm": s["error"] / max(s["near"], 1) * board.DOUBLE_MM, "pairs": s["pairs"],
    }


@torch.no_grad()
def evaluate_board(net, loader, device, size: int, threshold: float = 0.3) -> dict:
    """Chyba čtyř kalibračních bodů v poloměrech terče a podíl snímků, kde se našly všechny čtyři."""
    net.eval()
    images = complete = 0
    errors = []
    for image, _, _, _, cal in loader:
        logits, offset = net(image.to(device))
        peak = peaks(logits).cpu().numpy()
        offset = torch.sigmoid(offset).cpu().numpy()
        for index in range(len(image)):
            truth = cal[index].numpy()
            radius = np.linalg.norm(truth - truth.mean(axis=0), axis=1).mean()
            found = [find(peak[index, channel], offset[index], threshold, 1) for channel in range(4)]
            images += 1
            if all(found):
                complete += 1
                errors.append(np.mean([math.hypot(f[0][0] - t[0], f[0][1] - t[1]) for f, t in zip(found, truth)]) / radius)
    errors = np.array(errors) if errors else np.array([1.0])
    return {
        "complete": complete / max(images, 1),
        "error": float(errors.mean()),
        "error_p90": float(np.percentile(errors, 90)),
        "good": float((errors < 0.02).mean() * complete / max(images, 1)),
        "images": images,
    }


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--task", choices=["tips", "board", "pair"], required=True)
    parser.add_argument("--labels", required=True)
    parser.add_argument("--images", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--epochs", type=int, default=30)
    parser.add_argument("--batch", type=int, default=24)
    parser.add_argument("--lr", type=float, default=1.5e-3)
    parser.add_argument("--workers", type=int, default=8)
    parser.add_argument("--repeat-d2", type=int, default=5)
    parser.add_argument("--limit", type=int, default=0, help="jen prvních N kroků epochy (rychlá zkouška)")
    parser.add_argument("--resume", default="")
    parser.add_argument("--pairs", default="", help="seznam dvojic z pairs.py (jen --task pair)")
    parser.add_argument("--empties", default="", help="složka prázdných terčů z pairs.py (jen --task pair)")
    parser.add_argument("--init", default="", help="síť, od které se začne: na hroty z jednoho snímku, nebo dřívější na dvojice (jen --task pair)")
    parser.add_argument("--synthetic", type=float, default=0.0, help="podíl dvojic, kde novou šipku dokreslí synth.py (jen --task pair)")
    args = parser.parse_args()

    os.makedirs(args.out, exist_ok=True)
    device = torch.device("mps" if torch.backends.mps.is_available() else "cpu")
    size = SIZES[args.task]
    if args.task == "pair":
        Data = lambda split, *rest, **more: PairDataset(args.labels, args.images, args.pairs, args.empties, split, *rest, **more)
    else:
        Data = lambda split, *rest, **more: (TipDataset if args.task == "tips" else BoardDataset)(args.labels, args.images, split, *rest, **more)
    drawn = {"synthetic": args.synthetic} if args.task == "pair" else {}
    train = Data("train", size, augment=True, repeat_d2=args.repeat_d2, **drawn)
    loaders = {
        name: DataLoader(Data("val", size, sets=(name,)), batch_size=args.batch, num_workers=4, persistent_workers=True)
        for name in ("d1", "d2")
    }
    if args.task == "pair" and args.synthetic > 0:
        # Kreslené šipky jen pro přehled: do výběru nejlepšího stavu sítě se nepočítají, rozhodují skutečné snímky.
        loaders["kreslené"] = DataLoader(Data("val", size, sets=("d1",), synthetic=1.0, slip=0.5), batch_size=args.batch, num_workers=4, persistent_workers=True)
    loader = DataLoader(train, batch_size=args.batch, shuffle=True, num_workers=args.workers, drop_last=True, persistent_workers=True)

    net = PointNet(points=4 if args.task == "board" else 1, inputs=6 if args.task == "pair" else 3)
    if args.init and not args.resume:
        known = torch.load(args.init, map_location="cpu", weights_only=True)["average"]
        first = "stem.0.0.weight"
        if known[first].shape[1] == 3:
            # Síť na hroty z jednoho snímku už ví, jak hrot vypadá. Kanály snímku „před“ začnou od nuly
            # a síť se doučí, které hroty v terči byly už předtím.
            wide = torch.zeros_like(net.state_dict()[first])
            wide[:, :3] = known[first]
            known[first] = wide
        net.load_state_dict(known)
    net = net.to(device)
    average = copy.deepcopy(net).eval()
    optimizer = torch.optim.AdamW(net.parameters(), lr=args.lr, weight_decay=1e-4)
    steps = len(loader) if not args.limit else min(args.limit, len(loader))
    total = steps * args.epochs
    warmup = min(600, total // 10)
    schedule = lambda step: min(1.0, (step + 1) / warmup) * (0.02 + 0.98 * 0.5 * (1 + math.cos(math.pi * min(1.0, step / total))))
    scheduler = torch.optim.lr_scheduler.LambdaLR(optimizer, schedule)
    start, best = 0, -1.0
    if args.resume:
        state = torch.load(args.resume, map_location=device, weights_only=True)
        net.load_state_dict(state["net"]); average.load_state_dict(state["average"])
        optimizer.load_state_dict(state["optimizer"]); scheduler.load_state_dict(state["scheduler"])
        start, best = state["epoch"] + 1, state["best"]
    print(f"{args.task}: {len(train)} snímků, {steps} kroků na epochu, {sum(p.numel() for p in net.parameters()) / 1e6:.2f} M vah, {device}", flush=True)

    for epoch in range(start, args.epochs):
        net.train()
        began = time.time()
        running = [0.0, 0.0]
        for step, (image, heat, offset, mask, _) in enumerate(loader):
            if step >= steps:
                break
            image, heat, offset, mask = image.to(device), heat.to(device), offset.to(device), mask.to(device)
            logits, shift = net(image)
            point_loss = focal_loss(logits, heat)
            shift_loss = (torch.abs(torch.sigmoid(shift) - offset) * mask).sum() / mask.sum().clamp(min=1)
            loss = point_loss + shift_loss
            optimizer.zero_grad(set_to_none=True)
            loss.backward()
            torch.nn.utils.clip_grad_norm_(net.parameters(), 10.0)
            optimizer.step()
            scheduler.step()
            with torch.no_grad():
                decay = min(0.999, (1 + epoch * steps + step) / (10 + epoch * steps + step))
                for kept, fresh in zip(average.parameters(), net.parameters()):
                    kept.mul_(decay).add_(fresh.detach(), alpha=1 - decay)
                for kept, fresh in zip(average.buffers(), net.buffers()):
                    kept.copy_(fresh)
            running[0] += point_loss.item(); running[1] += shift_loss.item()
            if step == 40 and epoch == start:
                print(f"  rychlost {(step + 1) * args.batch / (time.time() - began):.0f} snímků/s", flush=True)
        line = f"epocha {epoch + 1}/{args.epochs}  body {running[0] / steps:.4f}  posun {running[1] / steps:.4f}  {time.time() - began:.0f} s"
        results = {}
        for name, validation in loaders.items():
            results[name] = {"tips": evaluate_tips, "board": evaluate_board, "pair": evaluate_pairs}[args.task](average, validation, device, size)
        if args.task == "pair":
            # Druhý terč má na ověření jen pár dvojic, proto menší váhu.
            score = 0.7 * results["d1"]["field"] + 0.3 * results["d2"]["field"]
            if "kreslené" in results:
                # Pohled z boku a barevné letky jsou jen v kreslených šipkách: nejlepší stav sítě musí umět obojí.
                score = 0.7 * score + 0.3 * results["kreslené"]["field"]
            for name, r in results.items():
                line += f"  | {name} pole {r['field'] * 100:.1f} % nalezeno {r['found'] * 100:.1f} % do 7 mm {r['near'] * 100:.1f} % navíc {r['extra'] * 100:.1f} % chyba {r['error_mm']:.2f} mm práh {r['threshold']} ({r['pairs']})"
        elif args.task == "tips":
            score = (results["d1"]["pcs"] + results["d2"]["pcs"]) / 2
            for name, r in results.items():
                line += f"  | {name} kola {r['pcs'] * 100:.1f} % P {r['precision'] * 100:.1f} R {r['recall'] * 100:.1f} chyba {r['error_mm']:.2f} mm pole {r['same_field'] * 100:.1f} % práh {r['threshold']}"
        else:
            score = (results["d1"]["good"] + results["d2"]["good"]) / 2
            for name, r in results.items():
                line += f"  | {name} všechny 4 {r['complete'] * 100:.1f} % chyba {r['error'] * 100:.2f} % (p90 {r['error_p90'] * 100:.2f} %) do 2 % {r['good'] * 100:.1f} %"
        print(line, flush=True)
        state = {
            "net": net.state_dict(), "average": average.state_dict(), "optimizer": optimizer.state_dict(),
            "scheduler": scheduler.state_dict(), "epoch": epoch, "best": max(best, score), "results": results, "task": args.task,
        }
        torch.save(state, os.path.join(args.out, "last.pt"))
        if score > best:
            best = score
            torch.save(state, os.path.join(args.out, "best.pt"))


if __name__ == "__main__":
    main()
