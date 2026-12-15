# Zprávy: odpověď, smazání pro mě / pro všechny, úprava (krátký návrh)

Schváleno uživatelem 2026-12-15. Navazuje na `2026-12-14-social-messages-design.md`.

## Co uživatel dostane
- **Odpověď:** podržení zprávy → „Odpovědět“, nebo tah zprávy doprava. Nad polem citace (jméno + začátek textu, ✕ zruší). Odeslaná zpráva nese malý náhled citované zprávy; klepnutí na něj odscrolluje k originálu (když je načtený; jinak nic).
- **Smazání:** v menu „Smazat“ → potvrzovací volba:
  - „Smazat jen pro mě“: u jakékoli zprávy (i cizí). Zmizí jen mně, druhý nic nepozná.
  - „Smazat pro všechny“: jen u vlastní zprávy, bez časového limitu. Oběma se ukáže „Zpráva byla smazána“ (jako dnes).
- **Úprava:** jen vlastní, nesmazaná zpráva, do 15 minut od odeslání. V menu „Upravit“ → pole se předvyplní, nad ním lišta „Úprava zprávy“ s ✕. Upravená zpráva má malý štítek „upraveno“.
- Menu zprávy (podržení): Odpovědět, Kopírovat, Upravit (když smí), Smazat, Nahlásit (jen cizí).

## Pravidla (server je autorita)
- Odpověď smí citovat jen zprávu ze stejné konverzace, jinak 422. Citace smazané pro všechny ukazuje „Zpráva byla smazána“. Citace zprávy, kterou jsem si smazal jen pro sebe, se mi pořád ukáže jako náhled (smazání pro mě skrývá jen bublinu).
- Úprava: 1–1000 znaků po ořezu, stejná kontrola slov (lexicon) jako nová zpráva, odmítnutí stejným textem. Po 15 min → 422 „Zprávu už nejde upravit.“ Úprava nespouští push a nemění pořadí konverzací ani nepřečtené.
- Každá úprava uloží předchozí znění do historie; moderátor u nahlášené zprávy vidí původní i nové znění. Uživatelé historii nevidí.
- Smazání pro mě: per uživatel, nevratné v aplikaci. Náhled poslední zprávy v seznamu konverzací přeskakuje zprávy skryté pro mě. Nepřečtené počty se tím nemění.
- Úprava a smazání pro všechny se musí druhé straně v otevřeném chatu projevit do jednoho kola pollingu (2 s) a v seznamu při dalším obnovení. Dnešní polling `after=<cursor>` vrací jen nové zprávy, proto server přidá „změněno od“ (např. `updated_at` + značka, kterou klient posílá zpět) a v odpovědi vrátí i změněné starší zprávy.
- Kdo nemá novou aplikaci: pole jsou jen přidaná; stará aplikace uvidí upravený text bez štítku a odpověď bez citace.

## Mimo rozsah
Reakce emoji na zprávy, přeposílání, úprava po 15 min, obnovení smazané zprávy.
