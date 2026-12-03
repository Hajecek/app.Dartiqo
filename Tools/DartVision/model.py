"""Malá plně konvoluční síť: z obrazu udělá mapu pravděpodobnosti bodů a jejich posun uvnitř buňky.

Stejná síť slouží hrotům šipek (jeden kanál) i kalibračním bodům terče (čtyři kanály). Výstup má
čtvrtinové rozlišení vstupu: `points` kanálů pravděpodobnosti a dva kanály posunu (x, y) v buňkách.
Jen obyčejné konvoluce, ReLU a sčítání, aby šla beze změn převést do Core ML.
"""

import torch
from torch import nn
from torch.nn import functional as F

STRIDE = 4


def conv(inputs: int, outputs: int, stride: int = 1) -> nn.Sequential:
    return nn.Sequential(
        nn.Conv2d(inputs, outputs, 3, stride, 1, bias=False), nn.BatchNorm2d(outputs), nn.ReLU(inplace=True)
    )


class Block(nn.Module):
    def __init__(self, channels: int):
        super().__init__()
        self.first = conv(channels, channels)
        self.second = nn.Sequential(nn.Conv2d(channels, channels, 3, 1, 1, bias=False), nn.BatchNorm2d(channels))

    def forward(self, x):
        return F.relu(x + self.second(self.first(x)))


def stage(inputs: int, outputs: int, blocks: int) -> nn.Sequential:
    return nn.Sequential(conv(inputs, outputs, 2), *[Block(outputs) for _ in range(blocks)])


class PointNet(nn.Module):
    def __init__(self, points: int = 1, width: int = 32, neck: int = 64, inputs: int = 3):
        super().__init__()
        self.points = points
        self.stem = nn.Sequential(conv(inputs, width // 2, 2), conv(width // 2, width // 2))
        self.s4 = stage(width // 2, width, 1)
        self.s8 = stage(width, width * 2, 2)
        self.s16 = stage(width * 2, width * 4, 2)
        self.s32 = stage(width * 4, width * 6, 2)
        self.laterals = nn.ModuleList(nn.Conv2d(c, neck, 1) for c in (width, width * 2, width * 4, width * 6))
        self.smooth = conv(neck, neck)
        self.head = nn.Sequential(conv(neck, neck), nn.Conv2d(neck, points + 2, 1))
        # Na začátku skoro všude „nic“: jinak by první kroky zahltila chyba z prázdného pozadí.
        nn.init.constant_(self.head[-1].bias[:points], -4.0)

    def forward(self, x):
        c4 = self.s4(self.stem(x))
        c8 = self.s8(c4)
        c16 = self.s16(c8)
        c32 = self.s32(c16)
        p = self.laterals[3](c32)
        for lateral, feature in ((self.laterals[2], c16), (self.laterals[1], c8), (self.laterals[0], c4)):
            p = lateral(feature) + F.interpolate(p, scale_factor=2.0, mode="nearest")
        out = self.head(self.smooth(p))
        return out[:, : self.points], out[:, self.points :]


class Deployed(nn.Module):
    """Síť pro telefon: vstup RGB 0…1, výstup pravděpodobnost bodu v každé buňce a posun uvnitř buňky.

    Lokální maxima hledá až aplikace: porovnání na rovnost uvnitř sítě vychází na různých čipech různě
    (v simulátoru na GPU nezbyl žádný bod)."""

    MEAN = (0.45, 0.43, 0.40)
    STD = (0.26, 0.25, 0.25)

    def __init__(self, net: PointNet):
        super().__init__()
        self.net = net
        self.register_buffer("mean", torch.tensor(self.MEAN).view(1, 3, 1, 1))
        self.register_buffer("std", torch.tensor(self.STD).view(1, 3, 1, 1))

    def forward(self, image):
        logits, offset = self.net((image - self.mean) / self.std)
        return torch.sigmoid(logits), torch.sigmoid(offset)


class DeployedPair(nn.Module):
    """Síť pro telefon na novou šipku: obraz terče teď (`image`) a před šipkou (`reference`), oba RGB 0…1.
    Výstup jako u `Deployed`, ale jen pro hrot šipky, která v `reference` ještě nebyla."""

    def __init__(self, net: PointNet):
        super().__init__()
        self.net = net
        self.register_buffer("mean", torch.tensor(Deployed.MEAN).view(1, 3, 1, 1))
        self.register_buffer("std", torch.tensor(Deployed.STD).view(1, 3, 1, 1))

    def forward(self, image, reference):
        both = torch.cat([(image - self.mean) / self.std, (reference - self.mean) / self.std], dim=1)
        logits, offset = self.net(both)
        return torch.sigmoid(logits), torch.sigmoid(offset)


def focal_loss(logits: torch.Tensor, target: torch.Tensor) -> torch.Tensor:
    """Focal loss z CenterNetu: střed bodu je 1, okolí se trestá míň podle gaussovského cíle."""
    probability = torch.sigmoid(logits).clamp(1e-5, 1 - 1e-5)
    positive = target.eq(1).float()
    positive_loss = -torch.log(probability) * (1 - probability) ** 2 * positive
    negative_loss = -torch.log(1 - probability) * probability**2 * (1 - target) ** 4 * (1 - positive)
    count = positive.sum().clamp(min=1)
    return (positive_loss.sum() + negative_loss.sum()) / count


def decode(heat: torch.Tensor, offset: torch.Tensor, threshold: float, limit: int = 12):
    """Body z výstupu `Deployed` pro jeden obraz: seznam (kanál, x, y, jistota) v pixelech vstupu.

    Bod je buňka, která není slabší než žádná sousední. Ze stejně silných sousedů zůstane jedna.
    Stejně to počítá aplikace (`DartTipModel.decode`)."""
    channels, height, width = heat.shape
    peaks = heat * (heat >= F.max_pool2d(heat[None], 3, 1, 1)[0]).float()
    found = []
    for channel in range(channels):
        scores, indices = peaks[channel].flatten().topk(min(limit * 3, height * width))
        kept = []
        for value, index in zip(scores.tolist(), indices.tolist()):
            if value < threshold or len(kept) == limit:
                break
            row, column = divmod(index, width)
            if any(abs(row - r) <= 1 and abs(column - c) <= 1 for r, c in kept):
                continue
            kept.append((row, column))
            x = (column + offset[0, row, column].item()) * STRIDE
            y = (row + offset[1, row, column].item()) * STRIDE
            found.append((channel, x, y, value))
    return found
