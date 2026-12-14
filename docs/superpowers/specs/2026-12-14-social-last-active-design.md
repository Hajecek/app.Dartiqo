# Zprávy: kdy byl hráč naposledy aktivní (krátký návrh)

Schváleno uživatelem 2026-12-14.

## Proč
Při domlouvání zápasu je užitečné vědět, jestli druhý hráč je zrovna v aplikaci, nebo kdy tam byl naposledy.

## Co uživatel uvidí
- Hlavička chatu: pod jménem místo `@username` text „Aktivní teď“, „Aktivní před 12 min“, „Aktivní před 3 h“, „Aktivní včera“, „Aktivní před 4 dny“. Starší než 7 dní nebo neznámé → zůstane `@username`.
- Seznam Zprávy (Konverzace): u avataru zelená tečka, když je hráč aktivní teď. Nic jiného.
- Nastavení → Soukromí (Social): přepínač „Ukazovat, kdy jsem aktivní“ (výchozí zapnuto), popis „Vidí to jen hráči, se kterými si píšeš. Když to vypneš, neuvidíš to ani u ostatních.“

## Pravidla
- Aktivitu vidí jen účastník konverzace ve stavu `active` (žádost v kterémkoli směru → nic).
- Musí mít zapnuto oba (viewer i druhý). Vypnutý přepínač u kohokoli z nich → `lastActiveAt: null`.
- Blokace v kterémkoli směru → nic (konverzace už je stejně nedostupná).
- Soukromý profil se řídí stejným přepínačem, nic navíc.
- Zdroj: `MAX(api_tokens.last_used_at)` uživatele v hlavní DB. Ten se zapisuje nejvýš jednou za 5 min, proto „Aktivní teď“ = posledních 6 minut.

## Jak (rozhodnutí)
- Migrace `0021`: `social_settings.show_activity TINYINT(1) NOT NULL DEFAULT 1`.
- `GET/POST /api/v1/social/settings` vrací/přijímá `activity` (bool).
- Payload konverzace (seznam i `with/{publicId}` i výsledek odeslání) dostane `lastActiveAt` (ISO 8601 UTC nebo `null`). Seznam to počítá jedním dotazem na stránku, ne po řádcích.
- Aplikace: `SocialConversation.lastActiveAt: String?`, čistá funkce pro text (testovaná), chat ji obnovuje s každým pollingem.

## Mimo rozsah
Aktivita na profilu, „píše…“, přesné online přes websockety.
