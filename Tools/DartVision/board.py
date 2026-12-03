"""Geometrie terče. Stejná čísla jako `BoardGeometry` v aplikaci: vnější drát doublu má poloměr 1,
20 je nahoře a osa y roste dolů."""

import math

import numpy as np

SECTORS = [20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5]
INNER_BULL = 0.03735
OUTER_BULL = 0.09353
TRIPLE_INNER = 0.58235
TRIPLE_OUTER = 0.62941
DOUBLE_INNER = 0.95294

# Čtverec ±REACH poloměrů kolem bullu, který model hrotů vidí (v aplikaci `BoardGrid.reach`).
REACH = 1.35
# Fyzický okraj terče (průměr 451 mm proti 340 mm doublu). Dál model hrotů nic nevidí (`BoardImage.visible`).
VISIBLE = 1.32
# Poloměr doublu v milimetrech, pro chyby v čitelných jednotkách.
DOUBLE_MM = 170.0

# Kalibrační body datasetu DeepDarts v pořadí popisků: dráty 5|20, 17|3, 8|11 a 13|6 na vnějším okraji doublu.
CAL_DEGREES = [-99.0, 81.0, 171.0, -9.0]
CAL_BOARD = np.array(
    [[math.cos(math.radians(a)), math.sin(math.radians(a))] for a in CAL_DEGREES], dtype=np.float64
)


def score(x: float, y: float) -> int:
    """Body za hrot v souřadnicích desky. Stejné pořadí rozhodování jako `BoardGeometry.hit`."""
    radius = math.hypot(x, y)
    if radius > 1:
        return 0
    if radius <= INNER_BULL:
        return 50
    if radius <= OUTER_BULL:
        return 25
    angle = (math.atan2(y, x) + math.pi / 2 + math.pi / 20) % (2 * math.pi)
    segment = SECTORS[min(19, int(angle / (2 * math.pi / 20)))]
    if radius >= DOUBLE_INNER:
        return segment * 2
    if TRIPLE_INNER <= radius <= TRIPLE_OUTER:
        return segment * 3
    return segment


def canvas_from_board(size: int, reach: float = REACH) -> np.ndarray:
    """Matice deska → pixely čtvercového obrazu `size` × `size`."""
    k = size / (2 * reach)
    return np.array([[k, 0, size / 2], [0, k, size / 2], [0, 0, 1]], dtype=np.float64)


def apply(matrix: np.ndarray, points: np.ndarray) -> np.ndarray:
    """Perspektivní převod bodů (N × 2)."""
    points = np.asarray(points, dtype=np.float64).reshape(-1, 2)
    homogeneous = np.concatenate([points, np.ones((len(points), 1))], axis=1) @ matrix.T
    return homogeneous[:, :2] / homogeneous[:, 2:3]
