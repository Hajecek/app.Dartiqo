# DartVision

Trénink dvou malých sítí, které běží v aplikaci přes Core ML:

- `DartTips` najde hroty šipek v terči narovnaném do pohledu shora (640 × 640 px).
- `BoardPoints` najde v obrazu kamery čtyři body na vnějším drátu doublu (dráty 5|20, 17|3, 8|11, 13|6). Z nich je mapa terče, když ho nejde najít podle barev.

Obě jsou stejná plně konvoluční síť (`model.py`, 2,5 M vah, vlastní kód), která pro každou buňku 4 × 4 px vrací jistotu bodu a jeho polohu v buňce.

## Data

[DeepDarts Dataset](https://ieee-dataport.org/open-access/deepdarts-dataset) (W. McNally, P. Walters, K. Vats, A. Wong, J. McPhee, IEEE DataPort, doi:10.21227/05e7-xs69), licence CC BY 4.0. 16 050 snímků dvou terčů s označenými kalibračními body a hroty. Data ani tréninkové prostředí v repozitáři nejsou. Rozdělení na trénink, ověřování a test je po dnech focení, stejně jako v článku DeepDarts.

Sítě viděly jen tyto dva terče a jedny šipky. Jak přesné jsou na jiném terči a s jiným telefonem, ukáže až zkouška v aplikaci.

## Postup

Prostředí: Python 3.12 s `torch`, `coremltools`, `numpy`, `pandas`, `opencv-python-headless`, `pillow`. Skripty se pouštějí s `python -I`, stažená data leží ve vlastní složce.

```
python -I labels.py   raw/labels/labels.pkl work/labels.json
python -I train.py    --task tips  --labels work/labels.json --images raw/images/cropped_images/800 --out work/tips --epochs 22
python -I train.py    --task board --labels work/labels.json --images raw/images/cropped_images/800 --out work/board --epochs 14
python -I evaluate.py --task tips  --checkpoint work/tips/best.pt --labels work/labels.json --images raw/images/cropped_images/800
python -I export.py   --task tips  --checkpoint work/tips/best.pt --out Dartiqo/Resources/DartTips.mlpackage \
                      --labels work/labels.json --images raw/images/cropped_images/800 --fixtures DartiqoTests/Fixtures
```

`labels.py` čte stažený pickle jen přes seznam povolených tříd. `evaluate.py` vybere práh jistoty na ověřovací části a s ním jednou změří testovací část. `export.py` převede síť do Core ML, porovná výstup s PyTorchem a uloží pár snímků s očekávanými body do testů aplikace (`DartTipTests`, `BoardPointTests`), které hlídají, že síť v aplikaci počítá totéž.

Práh z `evaluate.py` patří do `DartTipModel.threshold` a do `THRESHOLDS` v `export.py`. Který uložený stav sítě vzít (`best.pt`, nebo `last.pt`), se rozhoduje jen na ověřovací části (`evaluate.py --validation-only`).

## Naměřeno (3. 12. 2026, testovací část)

Hroty (`work/tips/last.pt`, práh 0,35). Terč je narovnaný podle označených kalibračních bodů, čísla tedy měří jen hledání hrotů, ne kalibraci. Kolo je správně, když sedí součet bodů všech šipek ve snímku.

| | kol | správně | hrotů nalezeno | falešných | střední chyba | hrot ve správném poli |
|---|---|---|---|---|---|---|
| terč 1, čelní pohled | 2000 | 91,7 % | 96,8 % | 2,0 % | 1,09 mm | 97,5 % |
| terč 2, šikmé pohledy | 150 | 82,7 % | 94,7 % | 1,8 % | 1,10 mm | 96,5 % |

Článek DeepDarts uvádí 94,7 % a 84,0 %, tam ale síť hledá i kalibrační body.

Body terče (`work/board/last.pt`, práh 0,3), terč celý v záběru. Chyba je vzdálenost nejhoršího ze čtyř bodů v poloměrech doublu.

| | snímků | terč nalezen | chyba, medián | 95 % snímků do |
|---|---|---|---|---|
| terč 1 | 1327 | 100 % | 0,43 % | 0,77 % |
| terč 2 | 106 | 100 % | 0,81 % | 1,63 % |

Ve snímcích bez terče a s terčem zčásti mimo záběr síť celý terč neohlásila ani jednou (2150 a 481 snímků).
