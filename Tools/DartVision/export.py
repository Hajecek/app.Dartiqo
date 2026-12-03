"""Převede natrénovanou síť do Core ML a ověří, že v telefonu počítá totéž co při tréninku.

    python -I export.py --task tips --checkpoint work/tips/best.pt --out DartTips.mlpackage \
        --labels work/labels.json --images raw/images/cropped_images/800 --fixtures fixtures/
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import argparse
import json
import random

import coremltools as ct
import cv2
import numpy as np
import torch

import board
from dataset import BoardDataset, TipDataset
from model import Deployed, PointNet, decode
from train import SIZES

NAMES = {"tips": "Hroty šipek v narovnaném obrazu terče", "board": "Kalibrační body terče v obrazu kamery"}
# Prahy jako v aplikaci: `DartTipModel.threshold` a `BoardPointModel.threshold`.
THRESHOLDS = {"tips": 0.35, "board": 0.3}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--task", choices=["tips", "board"], required=True)
    parser.add_argument("--checkpoint", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--labels", required=True)
    parser.add_argument("--images", required=True)
    parser.add_argument("--fixtures", default="", help="složka pro ukázkové snímky a očekávané body do testů aplikace")
    parser.add_argument("--fixture-count", type=int, default=3)
    parser.add_argument("--threshold", type=float, default=0.0, help="od jaké jistoty se bod bere (jako v aplikaci)")
    args = parser.parse_args()
    threshold = args.threshold or THRESHOLDS[args.task]

    size = SIZES[args.task]
    state = torch.load(args.checkpoint, map_location="cpu", weights_only=True)
    net = PointNet(points=1 if args.task == "tips" else 4)
    net.load_state_dict(state["average"])
    deployed = Deployed(net).eval()

    example = torch.rand(1, 3, size, size)
    traced = torch.jit.trace(deployed, example)
    package = ct.convert(
        traced,
        inputs=[ct.ImageType(name="image", shape=(1, 3, size, size), scale=1 / 255.0, color_layout=ct.colorlayout.RGB)],
        outputs=[ct.TensorType(name="heat"), ct.TensorType(name="offset")],
        minimum_deployment_target=ct.target.iOS17,
        compute_precision=ct.precision.FLOAT16,
        convert_to="mlprogram",
    )
    package.short_description = NAMES[args.task]
    package.author = "Dartiqo"
    package.license = "Váhy: Dartiqo. Trénováno na DeepDarts Dataset (W. McNally a kol., IEEE DataPort, doi:10.21227/05e7-xs69), CC BY 4.0."
    package.user_defined_metadata["results"] = json.dumps(state.get("results", {}))
    package.save(args.out)
    print("uloženo", args.out)

    # Stejné snímky sítí v PyTorchi a v Core ML: body musí vyjít stejně. Prvních pár snímků, na kterých
    # síť něco jistého našla, se uloží i s body jako ukázky pro testy aplikace.
    from PIL import Image

    Data = TipDataset if args.task == "tips" else BoardDataset
    data = Data(args.labels, args.images, "test", size)
    order = list(range(len(data)))
    random.Random(7).shuffle(order)
    fixtures = []
    worst = 0.0
    checked = 0
    for index in order[:60]:
        if checked >= 6 and (not args.fixtures or len(fixtures) >= args.fixture_count):
            break
        canvas, truth = data.sample(index, random.Random(index))
        rgb = np.ascontiguousarray(canvas[:, :, ::-1])
        with torch.no_grad():
            heat, offset = deployed(torch.from_numpy(rgb.transpose(2, 0, 1)[None].astype(np.float32) / 255.0))
        expected = decode(heat[0], offset[0], threshold)
        out = package.predict({"image": Image.fromarray(rgb)})
        found = decode(torch.from_numpy(out["heat"][0].astype(np.float32)), torch.from_numpy(out["offset"][0].astype(np.float32)), threshold)
        checked += 1
        # Body těsně u prahu můžou v šestnácti bitech vyjít pod ním, porovnávají se jen ty jisté.
        sure = [point for point in expected if point[3] >= threshold + 0.1]
        for channel, x, y, _ in sure:
            nearest = min((abs(x - fx) + abs(y - fy) for c, fx, fy, _ in found if c == channel), default=float("inf"))
            worst = max(worst, nearest)
        print(f"snímek {index}: PyTorch {len(expected)} bodů, Core ML {len(found)} bodů, pravda {len(truth)}")
        if abs(len(expected) - len(found)) > len(expected) - len(sure):
            raise SystemExit("Core ML našel jiný počet bodů než PyTorch")
        useful = len(sure) >= 1 if args.task == "tips" else {point[0] for point in sure} == {0, 1, 2, 3}
        if args.fixtures and useful and len(fixtures) < args.fixture_count:
            os.makedirs(args.fixtures, exist_ok=True)
            name = f"{args.task}-{len(fixtures)}.png"
            cv2.imwrite(os.path.join(args.fixtures, name), canvas)
            fixtures.append({
                "image": name,
                "points": [{"channel": c, "x": x, "y": y, "confidence": v} for c, x, y, v in expected],
                "truth": np.asarray(truth).round(2).tolist(),
            })
    print(f"největší rozdíl PyTorch × Core ML: {worst:.3f} px na {checked} snímcích")
    if worst > 1.0:
        raise SystemExit("Core ML se od PyTorche liší o víc než pixel")
    if args.fixtures:
        if len(fixtures) < args.fixture_count:
            raise SystemExit("nenašlo se dost snímků, na kterých síť něco jistého vidí")
        with open(os.path.join(args.fixtures, f"{args.task}.json"), "w") as handle:
            json.dump(fixtures, handle, indent=1)
        print("ukázky pro testy:", args.fixtures)


if __name__ == "__main__":
    main()
