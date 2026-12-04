# DartVision

Trénink dvou malých sítí, které běží v aplikaci přes Core ML:

- `DartPair` najde hrot šipky, která právě přibyla. Dostane dva obrazy terče narovnaného do pohledu shora (640 × 640 px): terč teď a terč před šipkou. Vrací jen hrot nové šipky, tedy místo, kde vězí v terči. Letku, násadku, tělo ani šipky z dřívějška nehlásí.
- `BoardPoints` najde v obrazu kamery čtyři body na vnějším drátu doublu (dráty 5|20, 17|3, 8|11, 13|6). Z nich je mapa terče, když ho nejde najít podle barev.

Obě jsou stejná plně konvoluční síť (`model.py`, 2,5 M vah, vlastní kód), která pro každou buňku 4 × 4 px vrací jistotu bodu a jeho polohu v buňce.

## Proč dvojice snímků

Aplikace pozná novou šipku podle změny jasu proti prázdnému terči. Ve změně je ale hlavně letka a násadka. Při pohledu z boku trčí nad terčem a v narovnaném obraze leží až 15 cm od hrotu, takže dopad odhadnutý z tvaru skvrny končil o pole i o půl terče vedle. Síť nad jedním snímkem zase neví, která šipka je nová. Dvojice „před a po“ řeší obojí: síť vidí, co přibylo, a z celé šipky vybere konec, který vězí v terči.

## Data

[DeepDarts Dataset](https://ieee-dataport.org/open-access/deepdarts-dataset) (W. McNally, P. Walters, K. Vats, A. Wong, J. McPhee, IEEE DataPort, doi:10.21227/05e7-xs69), licence CC BY 4.0. 16 050 snímků dvou terčů s označenými kalibračními body a hroty. Data ani tréninkové prostředí v repozitáři nejsou. Rozdělení na trénink, ověřování a test je po dnech focení, stejně jako v článku DeepDarts.

Dataset se fotil po každé šipce ze stejného místa. `pairs.py` z toho skládá dvojice: dva snímky po sobě se liší jednou šipkou. Prázdný terč před první šipkou je medián více snímků stejného postavení kamery.

Dataset má jen tmavé šipky s černými letkami a první terč jen čelně. Co v něm chybí, se při tréninku doplňuje:

- **Přebarvení** (`dataset.py`): šipky ve skutečných snímcích dostanou barevné letky a jiný kov. Kde šipky jsou, se pozná rozdílem proti prázdnému terči.
- **Kreslené šipky** (`synth.py`): do skutečného snímku terče se dokreslí šipka jako těleso (hrot, tělo, násadka, letka) viděné kamerou až 60° od kolmice, se stínem. Hrot je přesně známý a leží daleko od letky, jako v telefonu postaveném bokem.
- **Posun mezi snímky**: sledování terče mezi dvěma snímky ujede o zlomek pixelu, snímek „před“ je proto o kousek posunutý a pootočený.
- **Nic nepřibylo**: stejný snímek dvakrát. Šipky, které v terči už jsou, síť hlásit nesmí.

Kreslené šipky nejsou fotky. Jak přesná je síť na jiném terči, s jinými šipkami a jiným telefonem, ukáže až zkouška v aplikaci. Nejlepší další data jsou dvojice snímků přímo z telefonu hráče.

## Postup

Prostředí: Python 3.12 s `torch`, `coremltools`, `numpy`, `pandas`, `opencv-python-headless`, `pillow`. Skripty se pouštějí s `python -I`, stažená data leží ve vlastní složce.

```
python -I labels.py   raw/labels/labels.pkl work/labels.json
python -I pairs.py    work/labels.json raw/images/cropped_images/800 work/pairs.json work/empty

# 1. kolo: jen skutečné snímky, začíná od sítě na hroty z jednoho snímku (work/tips)
python -I train.py    --task pair --labels work/labels.json --images raw/images/cropped_images/800 \
                      --pairs work/pairs.json --empties work/empty --init work/tips/last.pt --out work/pair-real --epochs 16
# 2. kolo: třetina dvojic s kreslenou šipkou
python -I train.py    --task pair --labels work/labels.json --images raw/images/cropped_images/800 \
                      --pairs work/pairs.json --empties work/empty --init work/pair-real/last.pt \
                      --synthetic 0.35 --lr 1e-3 --out work/pair2 --epochs 10

python -I evaluate.py --task pair --checkpoint work/pair2/last.pt --labels work/labels.json \
                      --images raw/images/cropped_images/800 --pairs work/pairs.json --empties work/empty
python -I export.py   --task pair --checkpoint work/pair2/last.pt --out Dartiqo/Resources/DartPair.mlpackage \
                      --labels work/labels.json --images raw/images/cropped_images/800 \
                      --pairs work/pairs.json --empties work/empty --fixtures DartiqoTests/Fixtures

python -I train.py    --task board --labels work/labels.json --images raw/images/cropped_images/800 --out work/board --epochs 14
```

`labels.py` čte stažený pickle jen přes seznam povolených tříd. `evaluate.py` vybere práh jistoty na ověřovací části a s ním jednou změří testovací část. `export.py` převede síť do Core ML, porovná výstup s PyTorchem a uloží pár snímků s očekávanými body do testů aplikace (`DartTipTests`, `BoardPointTests`), které hlídají, že síť v aplikaci počítá totéž.

Práh z `evaluate.py` patří do `DartTipModel.threshold` a do `THRESHOLDS` v `export.py`. Slabší bod (od `DartTipModel.floor`, v `evaluate.py` `FLOOR`) aplikace vezme taky, protože o tom, že šipka přibyla, už ví ze změny obrazu; jen se podle něj neučí. Který uložený stav sítě vzít (`best.pt`, nebo `last.pt`), se rozhoduje jen na ověřovací části (`evaluate.py --validation-only`).

## Opravy z aplikace

Když hráč v aplikaci opraví hod přímo na fotce terče (posune křížek na hrot) nebo přidá šipku, kterou kamera nezaznamenala, aplikace si v telefonu uloží dvojici snímků se správnou odpovědí (`TipSamples` v `DartShot.swift`). Jsou to přesně ta data, která v datasetu chybí: terč, šipky a postavení telefonu konkrétního hráče. Z telefonu se dostanou jen ručně: Nastavení → Kalibrace → Exportovat snímky z oprav (`dartiqo-opravy.zip`). Aplikace jich drží nejvýš 300, starší uvolňují místo novým.

Ke každé opravě jsou v archivu tři soubory:

- `<id>-after.jpg`: narovnaný terč se šipkou, 640 × 640 px, stejný obraz, jaký dostala síť.
- `<id>-before.jpg`: narovnaný terč před šipkou. Chybí, když ho kamera neměla.
- `<id>.json`: popis opravy.

| pole v JSON | význam |
|---|---|
| `tip` | hrot označený hráčem v pixelech snímku; celé číslo je střed pixelu, stejně jako u značek při tréninku |
| `segment`, `multiplier`, `label` | pole, do kterého hrot patří (0 = mimo, 25 = bull) |
| `kind` | `corrected` = kamera šipku zapsala jinde, `added` = kamera ji nezaznamenala |
| `found` | kde hrot určila kamera (`x`, `y` v pixelech), čím (`model` = síť, `shape` = odhad z tvaru skvrny) a s jakou jistotou; u `added` chybí |
| `size`, `reach` | strana snímku v pixelech a kolik poloměrů doublu je od bullu k okraji |
| `camera`, `zoom` | mapa deska → obraz kamery a přiblížení při hodu |
| `image`, `reference`, `date`, `id`, `version` | jména obou snímků, čas opravy a verze formátu (1) |

Ukládá se jen oprava, při které hráč hrot na fotce opravdu označil. Volba pole na kresleném terči bez označení hrotu ani „Mimo terč“ snímek neukládají, protože u nich není známo, kde hrot je.

Trénink tyhle dvojice zatím nečte: `dataset.py` bere jen DeepDarts. Až se jich pár desítek sejde, je potřeba doplnit jejich načítání (snímky už jsou narovnané, žádná kalibrace se na ně nepouští) a část si nechat stranou na měření.

## Naměřeno (3. 12. 2026, testovací část)

Nová šipka (`work/pair2/last.pt`). Terč je narovnaný podle označených kalibračních bodů, čísla tedy měří jen hledání hrotu, ne kalibraci. Bere se nejjistější bod sítě od jistoty 0,1, stejně jako v aplikaci. Snímek „před“ je posunutý jako v telefonu.

| | šipek | správné pole | hrot do 7 mm | střední chyba |
|---|---|---|---|---|
| terč 1, čelní pohled | 1936 | 96,3 % | 98,0 % | 1,07 mm |
| terč 2, šikmé pohledy | 50 | 98,0 % | 96,0 % | 1,12 mm |
| terč 1, přebarvené šipky | 1936 | 95,5 % | 97,6 % | 1,13 mm |
| terč 1, kreslené šipky z boku | 1940 | 94,3 % | 97,4 % | 0,83 mm |

Rozdíl mezi „správné pole“ a „do 7 mm“ jsou hroty do dvou milimetrů od drátu: milimetr chyby je tam jiné pole.

Když nic nepřibylo, síť ohlásí šipku v 0,7 % dvojic (od jistoty 0,35 v 0,2 %). Hrot starší šipky místo nové vybrala v 0,5 % případů.

Druhé kolo s kreslenými šipkami je nutné. Síť po prvním kole (16 epoch v plánu, zastaveno po desáté) na šipkách z boku ukazovala na začátek těla šipky místo na konec hrotu, občas i na letku. Na stejných 300 ověřovacích dvojicích:

| | skutečné, správné pole | kreslené z boku, hrot do 7 mm |
|---|---|---|
| po 1. kole | 96,0 % | 21,0 % |
| po 2. kole | 96,7 % | 98,3 % |

Body terče (`work/board/last.pt`, práh 0,3), terč celý v záběru. Chyba je vzdálenost nejhoršího ze čtyř bodů v poloměrech doublu.

| | snímků | terč nalezen | chyba, medián | 95 % snímků do |
|---|---|---|---|---|
| terč 1 | 1327 | 100 % | 0,43 % | 0,77 % |
| terč 2 | 106 | 100 % | 0,81 % | 1,63 % |

Ve snímcích bez terče a s terčem zčásti mimo záběr síť celý terč neohlásila ani jednou (2150 a 481 snímků).
