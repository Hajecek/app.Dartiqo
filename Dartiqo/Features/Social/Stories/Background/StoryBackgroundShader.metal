#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

// Pozadí Stories ve stylu „wrapped“: tmavý základ, měkké zářící pruhy (okraj → jádro) a zrno.
// Pole se počítá v souřadnicích plátna (výška = 1, šířka = 1080/1920), takže vypadá stejně
// na každém displeji. Levné: 2 oktávy value noise, žádné smyčky, rozmazání jen šířkou přechodu.

namespace story_bg {

constant float aspect = 1080.0 / 1920.0;
constant float cx = aspect * 0.5;
constant float tau = 6.28318530718;

float hash(float2 p) {
    p = fract(p * float2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float valueNoise(float2 p) {
    float2 i = floor(p);
    float2 f = fract(p);
    float2 u = f * f * (3.0 - 2.0 * f);
    float a = hash(i);
    float b = hash(i + float2(1, 0));
    float c = hash(i + float2(0, 1));
    float d = hash(i + float2(1, 1));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

/// Dvě oktávy, výsledek 0–1.
float noise2(float2 p) {
    return 0.65 * valueNoise(p) + 0.35 * valueNoise(p * 2.03 + 17.1);
}

/// Skalární pole podle stylu: 1 = jádro, 0 a méně = základ. `a` je fáze pohybu (0–2π za jeden cyklus, tj. 10 / motion s).
float field(int style, float2 p, float a) {
    switch (style) {
    case 0: { // liquid: roztavené skvrny přes celé plátno
        float n = noise2(p * 1.05 + float2(3.1, 1.7) + 0.22 * float2(sin(a), cos(a)));
        return (n - 0.25) * 0.8;
    }
    case 1: { // rings: soustředné ovály kolem bodu vlevo pod středem
        float d = length((p - float2(cx * 0.85, 0.66)) * float2(1.0, 1.15));
        return 1.0 - d / 0.78;
    }
    case 2: { // edges: ploché oblouky u horního a dolního okraje, klidný střed
        float top = length(p - float2(cx * 0.7, -2.4)) - 2.4;
        float bottom = length(p - float2(cx * 1.3, 3.4)) - 2.4;
        return 1.0 - min(top, bottom) / 0.34;
    }
    case 3: { // corners: víry vlevo nahoře a vpravo dole
        float2 d1 = p;
        float2 d2 = p - float2(aspect, 1.0);
        float r1 = length(d1);
        float r2 = length(d2);
        float s1 = r1 + 0.045 * sin(atan2(d1.y, d1.x) * 4.0 + r1 * 14.0 - a);
        float s2 = r2 + 0.045 * sin(atan2(d2.y, d2.x) * 4.0 + r2 * 14.0 + a);
        return 1.0 - min(s1, s2) / 0.45;
    }
    case 4: { // ribbon: široký diagonální proud
        float2 dir = normalize(float2(aspect, -1.0));
        float2 nrm = float2(-dir.y, dir.x);
        float2 q = p - float2(cx, 0.5);
        float s = dot(q, nrm) + 0.06 * sin(dot(q, dir) * 6.0 + a) + 0.025 * sin(dot(q, dir) * 13.0 - 2.0 * a);
        return 1.0 - abs(s) / 0.26;
    }
    case 5: { // arcs: ploché srpky naskládané shora ze středu, dolů se zkracují
        // Ploché elipsy nad horním okrajem; mezery se dolů zmenšují.
        float r = length((p - float2(cx, -0.45)) * float2(0.5, 1.0));
        // Se znaménkem: nad horním okrajem (r < 0.45) pole dál roste, žádná plochá čepice.
        float x = (r - 0.45) / 0.42;
        return 1.7 * (1.0 - sign(x) * pow(abs(x), 1.3));
    }
    case 6: { // glow: měkká svislá záře, nahoře tmavší
        return p.y * 1.1 - 0.12 + 0.08 * sin(p.x * 7.0 + a) * p.y;
    }
    case 7: { // signal: měkké oblouky shora a zdola, tmavý střed
        float top = length(p - float2(cx, -0.04));
        float bottom = length(p - float2(cx, 1.04));
        return 1.0 - min(top, bottom) / 0.32;
    }
    case 8: { // sweep: srpky vějířem od levého horního rohu doprava dolů
        float2 q = p - float2(aspect * 0.9, -0.1);
        float r = length(q * float2(1.0, 0.85)) + 0.015 * sin(length(q) * 9.0 - a);
        return 2.3 * (1.0 - (r - 0.3) / 0.55);
    }
    default: { // tide: zvlněné pruhy stoupající od spodního okraje
        float wave = 0.04 * sin(p.x * 10.0 + a) + 0.018 * sin(p.x * 21.0 - 2.0 * a);
        return (p.y - 0.72 + wave) / 0.3;
    }
    }
}

/// Srpek: 1 uprostřed oblouku, k 0 na koncích. Pruh se ke koncům ztenčí do špičky.
/// Pro `arcs` a `sweep`, jinak 1.
float lens(int style, float2 p) {
    if (style == 5) {
        float2 q = p - float2(cx, -0.45);
        float r = length(q * float2(0.5, 1.0));
        float span = mix(0.5, 0.13, saturate((r - 0.45) / 0.42));
        float x = q.x / span;
        // Tlustá čočka: plná šířka dlouho, ke koncům se zúží až na samém kraji.
        return pow(saturate(1.0 - x * x), 0.6);
    }
    if (style == 8) {
        float2 q = p - float2(aspect * 0.9, -0.1);
        float r = length(q);
        float ang = atan2(q.y, -q.x);                    // 0 = doleva, roste dolů
        float mid = mix(0.55, 1.15, saturate((r - 0.3) / 0.6));
        float span = mix(0.25, 0.5, saturate((r - 0.3) / 0.6));
        float x = (ang - mid) / span;
        return sqrt(saturate(1.0 - x * x));
    }
    return 1.0;
}

/// Barva napříč pruhem: 0 = okraj (`c1`), 1 = jádro (`c5`).
half3 ramp(float t, half3 c1, half3 c2, half3 c3, half3 c4, half3 c5) {
    float x = clamp(t, 0.0, 1.0) * 4.0;
    half3 col = mix(c1, c2, half(saturate(x)));
    col = mix(col, c3, half(saturate(x - 1.0)));
    col = mix(col, c4, half(saturate(x - 2.0)));
    col = mix(col, c5, half(saturate(x - 3.0)));
    return col;
}

half overlay(half base, half blend) {
    return base < 0.5h ? 2.0h * base * blend : 1.0h - 2.0h * (1.0h - base) * (1.0h - blend);
}

} // namespace story_bg

/// `size` = rozměr plátna v bodech (1080 × 1920 × k), `phase` = fáze pohybu v cyklech 0–1
/// (nastřádá ji Swift, `StoryBackgroundPhase`; cyklus trvá 10 / motion s), `style` = pořadí
/// v `StoryBackgroundStyle`, `k` = body na bod plátna, `pixel` = velikost pixelu v bodech,
/// `base` = základ (mezery mezi pruhy a okolí), `c1`–`c5` = barvy pruhu od okraje k jádru.
///
/// Parametry vzhledu (uniformy, `angle` −1…1, ostatní 0…1):
/// - `bands`  → počet pruhů na celé pole: mix(0.6, 4.6, bands).
/// - `fill`   → podíl periody, který pruh vyplní (zbytek je mezera v barvě základu): mix(0.4, 1.05, fill).
/// - `warp`   → síla zvlnění pole šumem: posun až warp × 0.22 výšky plátna.
/// - `blur`   → měkkost okraje pruhu do základu: náběh přes mix(0.06, 0.8, blur) poloviny pruhu (0 = ostrá hrana).
/// - `angle`  → otočení pole kolem středu plátna: angle × 180°.
/// - `grain`  → síla jemného zrna (overlay): grain × 0.3.
/// Rychlost pohybu (`motion`) shader nedostává: je už ve fázi, aby změna rychlosti neskočila.
[[ stitchable ]] half4 storyBackground(
    float2 position, half4 color, float2 size, float phase, float style, float k, float pixel,
    float bands, float fill, float warpAmount, float blur, float angle, float grain,
    half4 base, half4 c1, half4 c2, half4 c3, half4 c4, half4 c5
) {
    using namespace story_bg;

    float2 uv = position / max(size, float2(1.0));
    float2 p = float2(uv.x * aspect, uv.y);
    if (angle != 0.0) {
        float2 center = float2(cx, 0.5);
        float r = angle * 3.14159265;
        float2 q = p - center;
        p = center + float2(q.x * cos(r) - q.y * sin(r), q.x * sin(r) + q.y * cos(r));
    }
    // Fáze pohybu 0–2π; všechny pohyby jsou její celé násobky, takže přechod 1 → 0 je bez skoku.
    float a = phase * tau;

    // Zvlnění pole 2D šumem, šum pomalu krouží.
    float2 orbit = 0.35 * float2(cos(a), sin(a));
    float2 warp = float2(noise2(p * 1.8 + orbit), noise2(p * 1.8 - orbit.yx + 5.2)) - 0.5;
    float2 pw = p + warpAmount * 0.45 * warp;

    float f = field(int(style + 0.5), pw, a);

    // Opakované vrstevnice. Každý pruh je měkká zářící stuha: napříč jde od okraje (c1)
    // přes střední barvy k jádru (c5) na středové čáře a zase zpět; mezi pruhy je základ.
    float count = mix(0.6, 4.6, bands);
    float half_ = mix(0.4, 1.05, fill) * 0.5;
    float q = f * count;
    float fr = fract(q);
    int styleIndex = int(style + 0.5);
    float lensWidth = lens(styleIndex, pw);
    // 0 = středová čára, 1 = hrana pruhu; u srpků se pruh ke koncům ztenčuje.
    float c = abs(fr - 0.5) / (half_ * max(lensWidth, 0.0001));
    float soft = mix(0.06, 0.8, blur);
    float alpha = 1.0 - smoothstep(1.0 - soft * 0.7, 1.0 + soft * 0.6, c);
    // Špička srpku mizí, jinak by z pruhu zbyla vlasová čára.
    alpha *= smoothstep(0.0, 0.3, lensWidth);
    // Mimo pole (f < 0) zůstává základ; hranice leží v mezeře před prvním pruhem.
    alpha *= smoothstep(0.5 - half_ - 0.25, 0.5 - half_, q);
    float t = 1.0 - pow(saturate(c / 0.9), 1.3);
    half3 col = mix(base.rgb, ramp(t, c1.rgb, c2.rgb, c3.rgb, c4.rgb, c5.rgb), half(alpha));

    // Zrno: statický hash po bodech plátna (buňka aspoň 1 pixel), jemný overlay.
    half g = half(hash(floor(position / max(k, pixel)) + 0.37));
    half3 grained = half3(overlay(col.r, g), overlay(col.g, g), overlay(col.b, g));
    col = mix(col, grained, half(grain * 0.3));
    return half4(saturate(col), 1.0h);
}
