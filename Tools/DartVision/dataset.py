"""Tréninková data ze snímků DeepDarts.

`TipDataset` narovná terč do pohledu shora (stejný čtverec, jaký si aplikace počítá z mapy terče)
a učí hroty šipek. `BoardDataset` nechá terč tak, jak ho kamera vidí, jen ho různě posune, zmenší
a zkosí, a učí čtyři kalibrační body pro záchranu kalibrace.
"""

import json
import math
import os
import random

import cv2
import numpy as np
import torch
from torch.utils.data import Dataset

import board
import synth
from model import STRIDE, Deployed

cv2.setNumThreads(0)

MEAN = np.array(Deployed.MEAN, dtype=np.float32)
STD = np.array(Deployed.STD, dtype=np.float32)


def load_rows(labels: str, split: str, sets=("d1", "d2")) -> list:
    with open(labels) as handle:
        rows = json.load(handle)
    return [row for row in rows if row["split"] == split and row["set"] in sets]


def read_image(root: str, row: dict) -> np.ndarray:
    image = cv2.imread(os.path.join(root, row["folder"], row["name"]), cv2.IMREAD_COLOR)
    if image is None:
        raise FileNotFoundError(os.path.join(root, row["folder"], row["name"]))
    return image


def photometric(image: np.ndarray, rng: random.Random, colourless: float = 0.05) -> np.ndarray:
    """Světlo, barvy, ostrost a šum, jak se liší mezi telefony a místnostmi.

    `colourless` je podíl snímků převedených do šedé."""
    out = image.astype(np.float32)
    if rng.random() < 0.8:
        out = out * np.array([rng.uniform(0.85, 1.15) for _ in range(3)], dtype=np.float32)
    if rng.random() < 0.8:
        gray = out.mean(axis=2, keepdims=True)
        out = gray + (out - gray) * rng.uniform(0.4, 1.4)
    if rng.random() < colourless:
        out = np.repeat(out.mean(axis=2, keepdims=True), 3, axis=2)
    if rng.random() < 0.9:
        mean = out.mean()
        out = (out - mean) * rng.uniform(0.6, 1.4) + mean * rng.uniform(0.55, 1.45)
    out = np.clip(out, 0, 255)
    if rng.random() < 0.6:
        out = 255.0 * (out / 255.0) ** rng.uniform(0.6, 1.6)
    size = out.shape[0]
    if rng.random() < 0.3:
        # Terč dál od telefonu: méně pixelů, po zvětšení měkký obraz.
        small = max(96, int(size * rng.uniform(0.4, 0.85)))
        out = cv2.resize(cv2.resize(out, (small, small), interpolation=cv2.INTER_AREA), (size, size), interpolation=cv2.INTER_LINEAR)
    if rng.random() < 0.4:
        out = cv2.GaussianBlur(out, (0, 0), rng.uniform(0.3, 1.6))
    if rng.random() < 0.5:
        noise = np.random.default_rng(rng.getrandbits(32)).normal(0, rng.uniform(1.5, 9.0), out.shape)
        out = out + noise.astype(np.float32)
    out = np.clip(out, 0, 255).astype(np.uint8)
    if rng.random() < 0.2:
        _, encoded = cv2.imencode(".jpg", out, [cv2.IMWRITE_JPEG_QUALITY, rng.randint(35, 80)])
        out = cv2.imdecode(encoded, cv2.IMREAD_COLOR)
    return out


def to_tensor(image_bgr: np.ndarray) -> torch.Tensor:
    rgb = image_bgr[:, :, ::-1].astype(np.float32) / 255.0
    return torch.from_numpy(np.ascontiguousarray(((rgb - MEAN) / STD).transpose(2, 0, 1)))


def targets(points_per_channel: list, size: int, sigma: float = 1.0):
    """Cíl pro síť: gaussovské kopečky v mřížce `size / STRIDE` a posun bodu uvnitř buňky."""
    cells = size // STRIDE
    heat = np.zeros((len(points_per_channel), cells, cells), dtype=np.float32)
    offset = np.zeros((2, cells, cells), dtype=np.float32)
    mask = np.zeros((1, cells, cells), dtype=np.float32)
    reach = int(math.ceil(3 * sigma))
    for channel, points in enumerate(points_per_channel):
        for x, y in points:
            cx, cy = x / STRIDE, y / STRIDE
            column, row = math.floor(cx), math.floor(cy)
            if not (0 <= column < cells and 0 <= row < cells):
                continue
            for dy in range(-reach, reach + 1):
                for dx in range(-reach, reach + 1):
                    u, v = column + dx, row + dy
                    if 0 <= u < cells and 0 <= v < cells:
                        value = math.exp(-(dx * dx + dy * dy) / (2 * sigma * sigma))
                        heat[channel, v, u] = max(heat[channel, v, u], value)
            heat[channel, row, column] = 1.0
            offset[0, row, column] = cx - column
            offset[1, row, column] = cy - row
            mask[0, row, column] = 1.0
    return torch.from_numpy(heat), torch.from_numpy(offset), torch.from_numpy(mask)


_MASKS: dict = {}


def visible_mask(size: int) -> np.ndarray:
    """Pixely narovnaného obrazu, které leží na terči (do `board.VISIBLE` poloměrů od bullu)."""
    if size not in _MASKS:
        axis = ((np.arange(size) + 0.5) / size * 2 - 1) * board.REACH
        _MASKS[size] = (axis[None, :] ** 2 + axis[:, None] ** 2) <= board.VISIBLE**2
    return _MASKS[size]


def disc(matrix: np.ndarray, size: int, radius: float, feather: float = 0.02) -> np.ndarray:
    """Kruh o poloměru `radius` na desce, promítnutý maticí deska → obraz. Hodnoty 0…1 s měkkým okrajem."""
    side = 256
    reach = radius * 1.15
    axis = ((np.arange(side) + 0.5) / side * 2 - 1) * reach
    distance = np.sqrt(axis[None, :] ** 2 + axis[:, None] ** 2)
    mask = np.clip((radius - distance) / max(feather, 1e-6), 0, 1).astype(np.float32)
    from_mask = np.linalg.inv(board.canvas_from_board(side, reach))
    return cv2.warpPerspective(mask, matrix @ from_mask, (size, size), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT)


def background(size: int, rng: random.Random, other: np.ndarray) -> np.ndarray:
    """Okolí terče, které ve výřezech datasetu chybí: jednobarevná zeď, přechod, nebo rozmazaný kus jiného snímku."""
    kind = rng.random()
    if kind < 0.35:
        out = np.ones((size, size, 3), dtype=np.float32) * np.array([rng.uniform(10, 245) for _ in range(3)], dtype=np.float32)
    elif kind < 0.65:
        a = np.array([rng.uniform(0, 255) for _ in range(3)], dtype=np.float32)
        b = np.array([rng.uniform(0, 255) for _ in range(3)], dtype=np.float32)
        angle = rng.uniform(0, 2 * math.pi)
        axis = (np.arange(size) + 0.5) / size - 0.5
        ramp = np.clip(axis[None, :] * math.cos(angle) + axis[:, None] * math.sin(angle) + 0.5, 0, 1)[:, :, None]
        out = a * ramp + b * (1 - ramp)
    else:
        patch = rng.randrange(40, 200)
        ox, oy = rng.randrange(other.shape[1] - patch), rng.randrange(other.shape[0] - patch)
        out = cv2.resize(other[oy : oy + patch, ox : ox + patch], (size, size), interpolation=cv2.INTER_LINEAR).astype(np.float32)
        out = cv2.GaussianBlur(out, (0, 0), rng.uniform(1.0, 6.0))
    return out.astype(np.float32)


def board_from_image(row: dict, side: int, jitter: float = 0.0, rng: random.Random | None = None) -> np.ndarray:
    """Mapa pixely výřezu → deska ze čtyř kalibračních bodů."""
    cal = np.array(row["cal"], dtype=np.float64) * side
    if jitter > 0 and rng is not None:
        cal = cal + np.array([[rng.gauss(0, jitter), rng.gauss(0, jitter)] for _ in range(4)])
    return cv2.getPerspectiveTransform(cal.astype(np.float32), board.CAL_BOARD.astype(np.float32)).astype(np.float64)


class TipDataset(Dataset):
    """Terč narovnaný do čtverce ±`board.REACH` poloměrů, hroty šipek jako body."""

    def __init__(self, labels: str, images: str, split: str, size: int = 640, augment: bool = False, sets=("d1", "d2"), repeat_d2: int = 1):
        rows = load_rows(labels, split, sets)
        self.rows = rows + [row for row in rows if row["set"] == "d2"] * (repeat_d2 - 1)
        self.images = images
        self.size = size
        self.augment = augment

    def __len__(self):
        return len(self.rows)

    def sample(self, index: int, rng: random.Random):
        row = self.rows[index]
        image = read_image(self.images, row)
        side = image.shape[0]
        to_board = board_from_image(row, side, jitter=side * 0.0012 if self.augment else 0.0, rng=rng)
        move = np.eye(3)
        if self.augment:
            # Terč je zrcadlově souměrný a po 36° se opakuje i s barvami. Šipky tak míří pokaždé jinam,
            # jako by telefon stál jinde.
            angle = math.radians(36 * rng.randrange(10) if rng.random() < 0.7 else 0) + math.radians(rng.uniform(-1.2, 1.2))
            scale = rng.uniform(0.975, 1.025)
            cos, sin = math.cos(angle) * scale, math.sin(angle) * scale
            move = np.array([[cos, -sin, rng.uniform(-0.015, 0.015)], [sin, cos, rng.uniform(-0.015, 0.015)], [0, 0, 1]])
            if rng.random() < 0.5:
                move = move @ np.diag([-1.0, 1.0, 1.0])
        matrix = board.canvas_from_board(self.size) @ move @ to_board
        canvas = cv2.warpPerspective(image, matrix, (self.size, self.size), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT)
        tips = board.apply(matrix, np.array(row["darts"], dtype=np.float64) * side) if row["darts"] else np.zeros((0, 2))
        tips = tips[(tips[:, 0] >= 0) & (tips[:, 1] >= 0) & (tips[:, 0] < self.size) & (tips[:, 1] < self.size)]
        if self.augment:
            canvas = photometric(canvas, rng)
        # Za okrajem terče je černo, stejně jako v aplikaci. Síť se tak neučí nic z okolí, které je všude jiné.
        canvas[~visible_mask(self.size)] = 0
        return canvas, tips

    def __getitem__(self, index: int):
        rng = random.Random() if self.augment else random.Random(index)
        canvas, tips = self.sample(index, rng)
        heat, offset, mask = targets([tips.tolist()], self.size)
        padded = np.full((3, 2), -1.0, dtype=np.float32)
        padded[: len(tips[:3])] = tips[:3]
        return to_tensor(canvas), heat, offset, mask, torch.from_numpy(padded)


class BoardDataset(Dataset):
    """Terč tak, jak ho vidí kamera, různě posunutý, velký a zkosený. Čtyři kalibrační body, každý ve svém kanálu."""

    def __init__(self, labels: str, images: str, split: str, size: int = 384, augment: bool = False, sets=("d1", "d2"), repeat_d2: int = 1, empty: float | None = None):
        rows = load_rows(labels, split, sets)
        self.rows = rows + [row for row in rows if row["set"] == "d2"] * (repeat_d2 - 1)
        self.images = images
        self.size = size
        self.augment = augment
        # Podíl snímků bez terče. Při tréninku jich pár je, aby síť neviděla terč tam, kde není
        # (telefon odložený na stole).
        self.empty = (0.07 if augment else 0.0) if empty is None else empty

    def __len__(self):
        return len(self.rows)

    def sample(self, index: int, rng: random.Random):
        row = self.rows[index]
        image = read_image(self.images, row)
        side = image.shape[0]
        to_board = board_from_image(row, side)
        size = self.size
        blank = self.empty > 0 and rng.random() < self.empty
        # Náhodný pohled: terč zabere 45–95 % šířky, je mimo střed, pootočený a zkosený.
        # Při ověřování je pohled pro každý snímek pořád stejný (`rng` podle čísla snímku).
        radius = size * rng.uniform(0.22, 0.47)
        centre = np.array([size / 2, size / 2]) + np.array([rng.uniform(-1, 1), rng.uniform(-1, 1)]) * size * 0.14
        # Při tréninku je u třetiny snímků číselný kruh zakrytý: síť se má opřít o dráty a barvy polí,
        # ne o písmo a logo jednoho výrobce. Bez čísel pozná natočení jen do 18° (pak sedí vedlejší pole),
        # takže se takový snímek otáčí míň.
        hidden = self.augment and rng.random() < 0.3
        angle = math.radians(rng.uniform(-14, 14) if hidden else rng.uniform(-20, 20))
        corners_board = np.array([[-1, -1], [1, -1], [1, 1], [-1, 1]], dtype=np.float64)
        rotation = np.array([[math.cos(angle), -math.sin(angle)], [math.sin(angle), math.cos(angle)]])
        corners = corners_board @ rotation.T * radius + centre
        corners = corners + np.array([[rng.uniform(-1, 1), rng.uniform(-1, 1)] for _ in range(4)]) * radius * 0.22
        view = cv2.getPerspectiveTransform(corners_board.astype(np.float32), corners.astype(np.float32)).astype(np.float64)
        matrix = view @ to_board
        canvas = cv2.warpPerspective(image, matrix, (size, size), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT)
        # Výřezy datasetu končí přesně na okraji terče. Kdyby okolí zůstalo černé, síť by terč hledala
        # podle hrany výřezu, která ve skutečném obraze není. Terč se proto vyřízne kruhem po svém
        # fyzickém okraji a položí na náhodné okolí, někdy s tmavým kruhem ochrany stěny.
        if hidden:
            band = (disc(view, size, board.VISIBLE + 0.05) - disc(view, size, rng.uniform(1.02, 1.06), feather=0.01))[:, :, None]
            shade = np.array([rng.uniform(8, 45) + rng.uniform(-6, 6) for _ in range(3)], dtype=np.float32)
            canvas = canvas.astype(np.float32) * (1 - band) + shade * band
        other = read_image(self.images, self.rows[rng.randrange(len(self.rows))])
        under = background(size, rng, other)
        if rng.random() < 0.35:
            ring = disc(view, size, rng.uniform(1.45, 2.3))[:, :, None]
            shade = np.array([rng.uniform(5, 70) for _ in range(3)], dtype=np.float32)
            under = under * (1 - ring) + shade * ring
        alpha = disc(view, size, rng.uniform(board.VISIBLE - 0.04, board.VISIBLE))[:, :, None]
        if blank:
            alpha = alpha * 0
        canvas = (canvas.astype(np.float32) * alpha + under * (1 - alpha)).astype(np.uint8)
        if self.augment:
            # Tahle síť nastupuje, když barvy selžou, takže častěji vidí terč vybledlý nebo šedý.
            canvas = photometric(canvas, rng, colourless=0.15)
        cal = np.full((4, 2), -1000.0) if blank else board.apply(view, board.CAL_BOARD)
        return canvas, cal

    def __getitem__(self, index: int):
        rng = random.Random() if self.augment else random.Random(index)
        canvas, cal = self.sample(index, rng)
        heat, offset, mask = targets([[point] for point in cal.tolist()], self.size, sigma=1.5)
        return to_tensor(canvas), heat, offset, mask, torch.from_numpy(cal.astype(np.float32))


def photometric_pair(after: np.ndarray, before: np.ndarray, rng: random.Random):
    """Světlo a barvy stejně pro oba snímky (stejná místnost a telefon), šum a drobný posun expozice každému zvlášť."""
    images = [after.astype(np.float32), before.astype(np.float32)]
    if rng.random() < 0.8:
        gain = np.array([rng.uniform(0.85, 1.15) for _ in range(3)], dtype=np.float32)
        images = [image * gain for image in images]
    if rng.random() < 0.8:
        saturation = rng.uniform(0.4, 1.4)
        images = [image.mean(axis=2, keepdims=True) * (1 - saturation) + image * saturation for image in images]
    if rng.random() < 0.05:
        images = [np.repeat(image.mean(axis=2, keepdims=True), 3, axis=2) for image in images]
    if rng.random() < 0.9:
        mean = images[0].mean()
        contrast, light = rng.uniform(0.6, 1.4), rng.uniform(0.55, 1.45)
        images = [(image - mean) * contrast + mean * light for image in images]
    images = [np.clip(image, 0, 255) for image in images]
    if rng.random() < 0.6:
        gamma = rng.uniform(0.6, 1.6)
        images = [255.0 * (image / 255.0) ** gamma for image in images]
    # Mezi prázdným terčem a snímkem se šipkou kamera trochu přeostří a přeměří světlo.
    if rng.random() < 0.6:
        images[1] = images[1] * rng.uniform(0.93, 1.07) + rng.uniform(-6, 6)
    size = images[0].shape[0]
    if rng.random() < 0.3:
        small = max(96, int(size * rng.uniform(0.45, 0.85)))
        images = [cv2.resize(cv2.resize(image, (small, small), interpolation=cv2.INTER_AREA), (size, size), interpolation=cv2.INTER_LINEAR) for image in images]
    if rng.random() < 0.4:
        sigma = rng.uniform(0.3, 1.5)
        images = [cv2.GaussianBlur(image, (0, 0), sigma * rng.uniform(0.85, 1.15)) for image in images]
    if rng.random() < 0.6:
        level = rng.uniform(1.5, 9.0)
        generator = np.random.default_rng(rng.getrandbits(32))
        images = [image + generator.normal(0, level, image.shape).astype(np.float32) for image in images]
    images = [np.clip(image, 0, 255).astype(np.uint8) for image in images]
    if rng.random() < 0.2:
        quality = rng.randint(35, 80)
        images = [cv2.imdecode(cv2.imencode(".jpg", image, [cv2.IMWRITE_JPEG_QUALITY, quality])[1], cv2.IMREAD_COLOR) for image in images]
    return images[0], images[1]


def dart_mask(image: np.ndarray, ground: np.ndarray, tips: np.ndarray, reach: float = 0.22) -> np.ndarray:
    """Kde ve snímku jsou šipky: rozdíl proti prázdnému terči v okolí hrotů. Hodnoty 0…1, měkký okraj."""
    difference = cv2.GaussianBlur(cv2.absdiff(image, ground).max(axis=2), (0, 0), 1.2)
    raw = cv2.morphologyEx((difference > 26).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8))
    count, labels, stats, _ = cv2.connectedComponentsWithStats(raw)
    keep = np.zeros_like(raw)
    limit = reach * image.shape[0]
    for label in range(1, count):
        x, y, w, h, area = stats[label]
        if area < 25:
            continue
        nearest = min((max(x - tx, tx - (x + w), 0) ** 2 + max(y - ty, ty - (y + h), 0) ** 2) ** 0.5 for tx, ty in tips) if len(tips) else 1e9
        if nearest <= limit:
            keep[labels == label] = 1
    return cv2.GaussianBlur(keep.astype(np.float32), (0, 0), 1.3)


def dart_style(rng: random.Random) -> dict:
    """Jak šipky přebarvit: dataset má jen tmavé šipky s černými letkami, hráči mají letky všech barev."""
    import colorsys

    def colour(saturation, value):
        r, g, b = colorsys.hsv_to_rgb(rng.random(), rng.uniform(*saturation), rng.uniform(*value))
        return np.array([b, g, r], dtype=np.float32) * 255

    bright = colour((0.0, 0.25), (0.8, 1.0)) if rng.random() < 0.2 else colour((0.55, 1.0), (0.55, 1.0))
    metal = colour((0.0, 0.35), (0.35, 0.95))
    return {
        "kind": rng.choice(["flight", "flight", "whole", "barrel", "both"]),
        "flight": bright, "metal": metal,
        "split": rng.uniform(0.3, 0.6), "alpha": rng.uniform(0.6, 1.0),
    }


def recolour(image: np.ndarray, mask: np.ndarray, tips: np.ndarray, style: dict) -> np.ndarray:
    """Přebarví šipky ve snímku: letku a násadku (část dál od hrotu), tělo (část u hrotu), nebo všechno."""
    if not len(tips) or mask.max() <= 0:
        return image
    ys, xs = np.mgrid[0 : image.shape[0], 0 : image.shape[1]]
    distance = np.min([np.hypot(xs - tx, ys - ty) for tx, ty in tips], axis=0)
    far = distance[mask > 0.5].max() if (mask > 0.5).any() else 1.0
    cut = style["split"] * far
    away = np.clip((distance - cut) / 14.0 + 0.5, 0, 1)
    out = image.astype(np.float32)
    luma = out.mean(axis=2, keepdims=True)
    shade = np.clip(0.5 + luma / 255.0 * 1.2, 0.4, 1.3)
    kind = style["kind"]
    if kind in ("flight", "both", "whole"):
        weight = (mask * (1.0 if kind == "whole" else away) * style["alpha"])[:, :, None]
        out = out * (1 - weight) + style["flight"] * shade * weight
    if kind in ("barrel", "both"):
        weight = (mask * (1 - away) * style["alpha"])[:, :, None]
        out = out * (1 - weight) + style["metal"] * shade * weight
    return np.clip(out, 0, 255).astype(np.uint8)


def directional_blur(image: np.ndarray, angle: float, sigma: float) -> np.ndarray:
    """Rozmaže obraz ve směru `angle`. Při pohledu z boku má terč v tom směru méně pixelů a po narovnání je měkčí."""
    half = max(1, int(math.ceil(sigma * 3)))
    ys, xs = np.mgrid[-half : half + 1, -half : half + 1].astype(np.float32)
    along = xs * math.cos(angle) + ys * math.sin(angle)
    across = ys * math.cos(angle) - xs * math.sin(angle)
    kernel = np.exp(-(along**2) / (2 * sigma**2) - (across**2) / (2 * 0.35**2))
    return cv2.filter2D(image, -1, kernel / kernel.sum())


class PairDataset(Dataset):
    """Terč před šipkou a po ní, oba narovnané do čtverce ±`board.REACH`. Cíl je jen hrot šipky, která přibyla.

    Vstup má šest kanálů: nejdřív snímek po šipce, pak snímek před ní."""

    def __init__(
        self, labels: str, images: str, pairs: str, empties: str, split: str, size: int = 640, augment: bool = False,
        sets=("d1", "d2"), repeat_d2: int = 1, doubles: float | None = None, still: float | None = None,
        recolour: float | None = None, slip: float | None = None, synthetic: float = 0.0,
    ):
        with open(labels) as handle:
            self.rows = json.load(handle)
        with open(pairs) as handle:
            listed = [pair for pair in json.load(handle)["pairs"] if pair["split"] == split and pair["set"] in sets]
        single = [pair for pair in listed if not pair.get("double")]
        self.single = single + [pair for pair in single if pair["set"] == "d2"] * (repeat_d2 - 1)
        self.double = [pair for pair in listed if pair.get("double")]
        self.images = images
        self.empties = empties
        self.size = size
        self.augment = augment
        # Podíl dvojic se dvěma novými šipkami, beze změny a s přebarvenými šipkami; posun mezi snímky v pixelech.
        # Při tréninku je to vždy zapnuté, při měření jen na vyžádání.
        self.doubles = (0.08 if augment else 0.0) if doubles is None else doubles
        self.still = (0.08 if augment else 0.0) if still is None else still
        self.recolour = (0.55 if augment else 0.0) if recolour is None else recolour
        self.slip = (0.5 if augment else 0.0) if slip is None else slip
        # Podíl dvojic, kde novou šipku dokreslí `synth` (pohled z boku, barevné letky).
        self.synthetic = synthetic

    def __len__(self):
        return len(self.single)

    def ground(self, name: str) -> np.ndarray:
        image = cv2.imread(os.path.join(self.empties, name), cv2.IMREAD_COLOR)
        if image is None:
            raise FileNotFoundError(os.path.join(self.empties, name))
        return image

    def geometry(self, row: dict, side: int, rng: random.Random):
        """Matice výřez → narovnaný obraz a posun, o který se liší snímek „před“ (kolem středu obrazu)."""
        to_board = board_from_image(row, side, jitter=side * 0.0012 if self.augment else 0.0, rng=rng)
        move = np.eye(3)
        slip = np.eye(3)
        if self.augment:
            angle = math.radians(36 * rng.randrange(10) if rng.random() < 0.7 else 0) + math.radians(rng.uniform(-1.2, 1.2))
            scale = rng.uniform(0.975, 1.025)
            cos, sin = math.cos(angle) * scale, math.sin(angle) * scale
            move = np.array([[cos, -sin, rng.uniform(-0.015, 0.015)], [sin, cos, rng.uniform(-0.015, 0.015)], [0, 0, 1]])
            if rng.random() < 0.5:
                move = move @ np.diag([-1.0, 1.0, 1.0])
        if self.slip > 0:
            # Sledování terče mezi dvěma snímky ujede o zlomek pixelu až pixel, někdy i s nepatrným pootočením.
            turn = math.radians(rng.gauss(0, 0.12 * self.slip))
            slip = np.array([[math.cos(turn), -math.sin(turn), rng.gauss(0, self.slip)], [math.sin(turn), math.cos(turn), rng.gauss(0, self.slip)], [0, 0, 1]])
        matrix = board.canvas_from_board(self.size) @ move @ to_board
        centre = np.array([[1, 0, -self.size / 2], [0, 1, -self.size / 2], [0, 0, 1]], dtype=np.float64)
        return matrix, np.linalg.inv(centre) @ slip @ centre

    def finish(self, canvas, reference, tips, old, rng: random.Random, detail: bool):
        tips = np.asarray(tips, dtype=np.float64).reshape(-1, 2)
        tips = tips[(tips[:, 0] >= 0) & (tips[:, 1] >= 0) & (tips[:, 0] < self.size) & (tips[:, 1] < self.size)]
        if self.augment:
            canvas, reference = photometric_pair(canvas, reference, rng)
        outside = ~visible_mask(self.size)
        canvas[outside] = 0
        reference[outside] = 0
        return (canvas, reference, tips, np.asarray(old, dtype=np.float64).reshape(-1, 2)) if detail else (canvas, reference, tips)

    def drawn(self, pair: dict, rng: random.Random, detail: bool):
        """Skutečný snímek terče, do kterého novou šipku (a někdy i pár starších) dokreslí `synth`."""
        row = self.rows[pair["after"]]
        if "ground" in pair and rng.random() < 0.4:
            base, real = self.ground(pair["ground"]), np.zeros((0, 2))
        else:
            base = read_image(self.images, row)
            real = np.array(row["darts"], dtype=np.float64).reshape(-1, 2) * base.shape[0]
        matrix, slip = self.geometry(row, base.shape[0], rng)
        flags = dict(flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT)
        canvas = cv2.warpPerspective(base, matrix, (self.size, self.size), **flags)
        foot, height = synth.random_view(rng)
        painter = synth.Painter(self.size, foot, height)
        dart, light, habit = synth.random_dart(rng), synth.random_light(rng), synth.random_pose(rng)

        def pose():
            # Šipky jednoho hráče visí v terči podobně.
            own = synth.random_pose(rng)
            return {"lean": abs(habit["lean"] + rng.gauss(0, 0.11)), "bearing": habit["bearing"] + rng.gauss(0, 0.45), "roll": own["roll"]}

        to_pixel = lambda tip: (tip[0] * painter.k + self.size / 2, tip[1] * painter.k + self.size / 2)
        old = [tuple(point) for point in board.apply(matrix, real)] if len(real) else []
        # Někdy nic nepřibude: kreslené šipky, které v terči už jsou, síť hlásit nesmí.
        quiet = rng.random() < self.still
        for _ in range(rng.choice([1, 1, 2]) if quiet else rng.choice([0, 0, 1, 2])):
            tip = synth.random_tip(rng)
            canvas = synth.paint(canvas, painter, tip, dart, pose(), rng, light)
            old.append(to_pixel(tip))
        reference = cv2.warpPerspective(canvas, slip, (self.size, self.size), **flags)
        fresh = []
        if not quiet:
            tip = synth.random_tip(rng)
            canvas = synth.paint(canvas, painter, tip, dart, pose(), rng, light)
            fresh = [to_pixel(tip)]
        # Čím víc z boku kamera je, tím měkčí je narovnaný obraz ve směru pohledu.
        sigma = 0.5 * math.hypot(*foot) / height * rng.uniform(0.8, 2.0)
        if sigma > 0.3:
            angle = math.atan2(foot[1], foot[0])
            canvas, reference = directional_blur(canvas, angle, sigma), directional_blur(reference, angle, sigma)
        return self.finish(canvas, reference, fresh, old, rng, detail)

    def sample(self, index: int, rng: random.Random, detail: bool = False):
        """Snímek po šipce, snímek před ní a hroty nových šipek v pixelech. S `detail` navíc hroty šipek z dřívějška."""
        pair = self.single[index]
        if self.synthetic > 0 and rng.random() < self.synthetic:
            return self.drawn(pair, rng, detail)
        if self.double and rng.random() < self.doubles:
            pair = self.double[rng.randrange(len(self.double))]
        row = self.rows[pair["after"]]
        after = read_image(self.images, row)
        side = after.shape[0]
        darts = np.array(row["darts"], dtype=np.float64).reshape(-1, 2) * side
        fresh = darts[pair["new"]]
        still = rng.random() < self.still
        if still:
            # Nic nepřibylo: stejný snímek dvakrát. Síť nesmí hlásit šipky, které už v terči jsou.
            before, old, fresh = after.copy(), darts, np.zeros((0, 2))
        elif "before" in pair:
            earlier = self.rows[pair["before"]]
            before = read_image(self.images, earlier)
            old = np.array(earlier["darts"], dtype=np.float64).reshape(-1, 2) * side
        else:
            before, old = self.ground(pair["empty"]), np.zeros((0, 2))
        if "ground" in pair and rng.random() < self.recolour:
            ground = self.ground(pair["ground"])
            style = dart_style(rng)
            after = recolour(after, dart_mask(after, ground, darts), darts, style)
            if len(old):
                before = recolour(before, dart_mask(before, ground, old), old, style)
        matrix, slip = self.geometry(row, side, rng)
        flags = dict(flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT)
        canvas = cv2.warpPerspective(after, matrix, (self.size, self.size), **flags)
        reference = cv2.warpPerspective(before, slip @ matrix, (self.size, self.size), **flags)
        tips = board.apply(matrix, fresh) if len(fresh) else np.zeros((0, 2))
        return self.finish(canvas, reference, tips, board.apply(matrix, old) if len(old) else np.zeros((0, 2)), rng, detail)

    def __getitem__(self, index: int):
        rng = random.Random() if self.augment else random.Random(index)
        canvas, reference, tips = self.sample(index, rng)
        heat, offset, mask = targets([tips.tolist()], self.size)
        padded = np.full((3, 2), -1.0, dtype=np.float32)
        padded[: len(tips[:3])] = tips[:3]
        return torch.cat([to_tensor(canvas), to_tensor(reference)]), heat, offset, mask, torch.from_numpy(padded)
