"""Kreslené šipky do narovnaného obrazu terče.

Dataset DeepDarts má jen tmavé šipky s černými letkami a většinu snímků čelně. Hráč má telefon často
z boku nebo zdola a letky všech barev: šipka je pak v obraze dlouhá a hrot leží daleko od letky.
Takové dvojice „před a po“ se tu vyrábějí: do skutečného snímku terče se dokreslí šipka jako jednoduché
těleso (hrot, tělo, násadka, letka) viděné kamerou z náhodného místa. Hrot je přesně známý.

Narovnaný obraz je pohled na rovinu terče. Bod ve výšce `h` nad místem `P` se do něj promítne na
`P + (P − F) · h / (H − h)`, kde `F` je pata kamery na rovině terče a `H` její vzdálenost od ní
(stejně to počítá aplikace v `DartAxis.Pose.footprint`). Jednotky desky: poloměr doublu = 1.
"""

import colorsys
import math
import random

import cv2
import numpy as np

import board

MM = 1.0 / board.DOUBLE_MM
SHIFT = 4


def random_view(rng: random.Random) -> tuple:
    """Pata kamery na rovině terče a vzdálenost kamery od terče (0,9–2,7 m, až 60° od kolmice)."""
    height = rng.uniform(5.0, 16.0)
    lean = math.radians(rng.triangular(0, 60, 25))
    bearing = rng.uniform(0, 2 * math.pi)
    reach = height * math.tan(lean)
    return (reach * math.cos(bearing), reach * math.sin(bearing)), height


def colour(rng: random.Random, saturation=(0.6, 1.0), value=(0.5, 1.0)) -> np.ndarray:
    r, g, b = colorsys.hsv_to_rgb(rng.random(), rng.uniform(*saturation), rng.uniform(*value))
    return np.array([b, g, r], dtype=np.float32) * 255


def grey(rng: random.Random, low: float, high: float) -> np.ndarray:
    level = rng.uniform(low, high)
    return np.array([level * rng.uniform(0.93, 1.07) for _ in range(3)], dtype=np.float32)


# Obrys letky: podél osy šipky 0…1 (od násadky dozadu), napříč −1…1. Standard, úzká, kite a hruška.
FLIGHTS = (
    ((0, 0), (0.28, 1), (1, 0.95), (0.84, 0), (1, -0.95), (0.28, -1)),
    ((0, 0), (0.35, 0.7), (1, 0.7), (0.88, 0), (1, -0.7), (0.35, -0.7)),
    ((0, 0), (0.45, 1), (1, 0.35), (0.9, 0), (1, -0.35), (0.45, -1)),
    ((0, 0), (0.2, 0.6), (0.6, 1), (1, 0.8), (0.9, 0), (1, -0.8), (0.6, -1), (0.2, -0.6)),
)


def random_dart(rng: random.Random) -> dict:
    """Rozměry v milimetrech a barvy jedné sady šipek."""
    kind = rng.random()
    flight = grey(rng, 15, 60) if kind < 0.2 else grey(rng, 190, 250) if kind < 0.32 else colour(rng)
    second = colour(rng) if rng.random() < 0.6 else grey(rng, 20, 240)
    metal = rng.random()
    barrel = grey(rng, 120, 215) if metal < 0.5 else grey(rng, 25, 70) if metal < 0.75 else np.array([70, 150, 195], dtype=np.float32) * rng.uniform(0.8, 1.15)
    stem = rng.random()
    shaft = grey(rng, 15, 60) if stem < 0.35 else grey(rng, 200, 250) if stem < 0.5 else flight * rng.uniform(0.8, 1.1) if stem < 0.8 else colour(rng)
    return {
        "point": rng.uniform(18, 30), "point_r": rng.uniform(0.9, 1.3),
        "barrel": rng.uniform(38, 56), "barrel_r": rng.uniform(2.7, 4.1),
        "shaft": rng.uniform(26, 50), "shaft_r": rng.uniform(1.5, 2.8),
        "flight": rng.uniform(30, 46), "flight_w": rng.uniform(13, 20),
        "flight_colour": flight, "second_colour": second, "pattern": rng.random() < 0.45,
        "barrel_colour": barrel, "shaft_colour": shaft, "point_colour": grey(rng, 25, 70) if rng.random() < 0.25 else grey(rng, 95, 190),
        "grooves": rng.randint(0, 9), "shape": rng.randrange(len(FLIGHTS)),
    }


def random_pose(rng: random.Random) -> dict:
    """Jak šipka v terči vězí: odklon od kolmice (většinou do 25°), jeho směr a natočení letky."""
    return {
        "lean": math.radians(rng.triangular(0, 42, 12)),
        "bearing": rng.uniform(0, 2 * math.pi),
        "roll": rng.uniform(0, math.pi / 2),
    }


class Painter:
    """Kreslí do obrazu `size` × `size` pohledem kamery (`foot`, `height`)."""

    def __init__(self, size: int, foot: tuple, height: float):
        self.size = size
        self.foot = np.array(foot, dtype=np.float64)
        self.height = height
        self.k = size / (2 * board.REACH)

    def project(self, points: np.ndarray, foot=None, height=None) -> np.ndarray:
        """Body (N × 3: deska x, y a výška) → pixely obrazu."""
        foot = self.foot if foot is None else np.array(foot, dtype=np.float64)
        height = self.height if height is None else height
        points = np.asarray(points, dtype=np.float64).reshape(-1, 3)
        h = np.minimum(points[:, 2], height * 0.8)
        flat = points[:, :2] + (points[:, :2] - foot) * (h / (height - h))[:, None]
        return flat * self.k + self.size / 2

    def scale(self, point: np.ndarray, height=None) -> float:
        """Kolik pixelů má milimetr ve výšce bodu."""
        height = self.height if height is None else height
        return self.k * MM * (1 + min(point[2], height * 0.8) / (height - min(point[2], height * 0.8)))


def polygon(image: np.ndarray, pixels: np.ndarray, value) -> None:
    cv2.fillPoly(image, [np.round(pixels * (1 << SHIFT)).astype(np.int32)], value, lineType=cv2.LINE_AA, shift=SHIFT)


def shapes(painter: Painter, tip: tuple, dart: dict, pose: dict, foot=None, height=None) -> list:
    """Části šipky od hrotu k letce jako mnohoúhelníky v pixelech: (název, body, barva)."""
    lean, bearing = pose["lean"], pose["bearing"]
    axis = np.array([math.sin(lean) * math.cos(bearing), math.sin(lean) * math.sin(bearing), math.cos(lean)])
    origin = np.array([tip[0], tip[1], 0.0])
    at = lambda distance: origin + axis * distance * MM
    # Dvě kolmice na osu: roviny křidélek letky.
    helper = np.array([0.0, 0.0, 1.0]) if abs(axis[2]) < 0.9 else np.array([1.0, 0.0, 0.0])
    side = np.cross(axis, helper)
    side /= np.linalg.norm(side)
    other = np.cross(axis, side)
    roll = pose["roll"]
    fins = [side * math.cos(roll) + other * math.sin(roll), -side * math.sin(roll) + other * math.cos(roll)]

    def rod(start: float, end: float, radius_start: float, radius_end: float) -> np.ndarray:
        a3, b3 = at(start), at(end)
        a, b = painter.project(np.array([a3, b3]), foot, height)
        along = b - a
        length = np.linalg.norm(along)
        normal = np.array([-along[1], along[0]]) / length if length > 1e-6 else np.array([1.0, 0.0])
        ra = max(0.45, radius_start * painter.scale(a3, height))
        rb = max(0.45, radius_end * painter.scale(b3, height))
        return np.array([a + normal * ra, b + normal * rb, b - normal * rb, a - normal * ra])

    parts = []
    reach = dart["point"]
    parts.append(("point", rod(0, reach, dart["point_r"] * 0.5, dart["point_r"]), dart["point_colour"]))
    start, reach = reach, reach + dart["barrel"]
    parts.append(("barrel", rod(start, start + 5, dart["point_r"], dart["barrel_r"]), dart["barrel_colour"]))
    parts.append(("barrel", rod(start + 5, reach - 4, dart["barrel_r"], dart["barrel_r"]), dart["barrel_colour"]))
    for groove in range(dart["grooves"]):
        where = start + 8 + (dart["barrel"] - 16) * (groove + 0.5) / dart["grooves"]
        parts.append(("groove", rod(where, where + 1.2, dart["barrel_r"], dart["barrel_r"]), dart["barrel_colour"] * 0.45))
    parts.append(("barrel", rod(reach - 4, reach, dart["barrel_r"], dart["shaft_r"]), dart["barrel_colour"] * 0.85))
    start, reach = reach, reach + dart["shaft"]
    parts.append(("shaft", rod(start, reach + dart["flight"] * 0.75, dart["shaft_r"], dart["shaft_r"] * 0.6), dart["shaft_colour"]))
    length, width = dart["flight"], dart["flight_w"]
    outline = FLIGHTS[dart.get("shape", 0)]
    # Vzor na letce: stejný obrys, menší, kolem středu letky.
    inner = [(0.58 + (u - 0.58) * 0.6, v * 0.6) for u, v in outline]
    for index, fin in enumerate(fins):
        shade = 1.0 if index == 0 else 0.78
        points = np.array([at(reach + u * length) + fin * v * width * MM for u, v in outline])
        parts.append(("flight", painter.project(points, foot, height), dart["flight_colour"] * shade))
        if dart["pattern"]:
            points = np.array([at(reach + u * length) + fin * v * width * MM for u, v in inner])
            parts.append(("flight", painter.project(points, foot, height), dart["second_colour"] * shade))
    return parts


def paint(image: np.ndarray, painter: Painter, tip: tuple, dart: dict, pose: dict, rng: random.Random, light=None) -> np.ndarray:
    """Dokreslí šipku s hrotem v místě `tip` (deska). `light` je (pata, výška) světla: šipka pak vrhá stín."""
    out = image.astype(np.float32)
    if light is not None:
        shadow = np.zeros(image.shape[:2], dtype=np.float32)
        for _, pixels, _ in shapes(painter, tip, dart, pose, foot=light[0], height=light[1]):
            polygon(shadow, pixels, 1.0)
        shadow = cv2.GaussianBlur(shadow, (0, 0), light[3])
        out *= (1 - light[2] * np.clip(shadow, 0, 1))[:, :, None]
    painted = out.copy()
    mask = np.zeros(image.shape[:2], dtype=np.float32)
    gloss = rng.uniform(0.85, 1.2)
    for name, pixels, tone in shapes(painter, tip, dart, pose):
        tone = np.clip(tone * gloss * rng.uniform(0.92, 1.08), 0, 255)
        polygon(painted, pixels, tuple(float(v) for v in tone))
        polygon(mask, pixels, 1.0)
        if name == "barrel" and rng.random() < 0.5:
            # Odlesk podél těla.
            middle = (pixels[0] * 0.7 + pixels[3] * 0.3, pixels[1] * 0.7 + pixels[2] * 0.3, pixels[1] * 0.55 + pixels[2] * 0.45, pixels[0] * 0.55 + pixels[3] * 0.45)
            polygon(painted, np.array(middle), tuple(float(v) for v in np.clip(tone * 1.35 + 25, 0, 255)))
    sigma = rng.uniform(0.6, 1.3)
    soft = np.clip(cv2.GaussianBlur(mask, (0, 0), sigma), 0, 1)[:, :, None]
    painted = cv2.GaussianBlur(painted, (0, 0), sigma)
    return np.clip(out * (1 - soft) + painted * soft, 0, 255).astype(np.uint8)


def random_light(rng: random.Random):
    """Světlo pro stín: pata a výška jako u kamery, síla a měkkost stínu. Nil = světelný kruh kolem terče, bez stínu."""
    if rng.random() < 0.4:
        return None
    foot, height = random_view(rng)
    return foot, height, rng.uniform(0.12, 0.5), rng.uniform(1.5, 5.0)


def random_tip(rng: random.Random, radius: float = 1.03, beyond: float = 1.25) -> tuple:
    """Místo hrotu na desce: rovnoměrně po ploše terče, každá sedmá šipka vedle v pásu s čísly.

    Šipku vedle musí síť taky najít: jinak by zbyl odhad z tvaru skvrny a letka nad terčem by dala body."""
    if rng.random() < 0.15:
        distance = math.sqrt(rng.uniform(1.0, beyond**2))
    else:
        distance = radius * math.sqrt(rng.random())
    angle = rng.uniform(0, 2 * math.pi)
    return distance * math.cos(angle), distance * math.sin(angle)
