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

/// Skalární pole podle stylu: 1 = jádro, 0 a méně = základ. `a` je fáze pohybu (0–2π za 20 s).
float field(int style, float2 p, float a) {
    switch (style) {
    case 0: { // liquid: roztavené skvrny přes celé plátno
        float n = noise2(p * 1.7 + float2(3.1, 1.7) + 0.22 * float2(sin(a), cos(a)));
        return smoothstep(0.36, 0.9, n) * 1.02;
    }
    case 1: { // rings: soustředné vrstevnice kolem (0.5, 0.62)
        float d = length((p - float2(cx, 0.62)) * float2(1.0, 0.82));
        return 1.0 - d / 0.62;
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
        return 1.0 - min(s1, s2) / 0.6;
    }
    case 4: { // ribbon: široký diagonální proud
        float2 dir = normalize(float2(aspect, -1.0));
        float2 nrm = float2(-dir.y, dir.x);
        float2 q = p - float2(cx, 0.5);
        float s = dot(q, nrm) + 0.06 * sin(dot(q, dir) * 6.0 + a) + 0.025 * sin(dot(q, dir) * 13.0 - 2.0 * a);
        return 1.0 - abs(s) / 0.3;
    }
    case 5: { // arcs: naskládané oblouky padající shora ze středu, dolů se zužují
        float2 q = p - float2(cx, -0.1);
        float d = length(q * float2(1.5 + q.y * 0.9, 0.72));
        return 1.0 - d / 0.66;
    }
    case 6: { // glow: měkká svislá záře, nahoře tmavší
        return p.y * 1.1 - 0.12 + 0.08 * sin(p.x * 7.0 + a) * p.y;
    }
    case 7: { // signal: měkké oblouky shora a zdola, tmavý střed
        float top = length(p - float2(cx, -0.04));
        float bottom = length(p - float2(cx, 1.04));
        return 1.0 - min(top, bottom) / 0.4;
    }
    case 8: { // sweep: vějíř srpků z levého horního rohu
        // Vnořené elipsy se společným ohniskem v rohu: pruhy jsou k rohu tenké, ke středu široké.
        float2 q = p - float2(-0.1, -0.08);
        float d = length(q) - 0.72 * dot(q, normalize(float2(1.0, 0.9))) + 0.02 * sin(length(q) * 9.0 - a);
        return 1.0 - (d - 0.02) / 0.22;
    }
    default: { // tide: zvlněné pruhy stoupající od spodního okraje
        float wave = 0.05 * sin(p.x * 9.0 + a) + 0.03 * sin(p.x * 17.0 - 2.0 * a);
        return (p.y - 0.42 + wave) / 0.58;
    }
    }
}

half3 ramp(float t, half3 c0, half3 c1, half3 c2, half3 c3, half3 c4, half3 c5) {
    float x = clamp(t, 0.0, 1.0) * 5.0;
    half3 col = mix(c0, c1, half(saturate(x)));
    col = mix(col, c2, half(saturate(x - 1.0)));
    col = mix(col, c3, half(saturate(x - 2.0)));
    col = mix(col, c4, half(saturate(x - 3.0)));
    col = mix(col, c5, half(saturate(x - 4.0)));
    return col;
}

half overlay(half base, half blend) {
    return base < 0.5h ? 2.0h * base * blend : 1.0h - 2.0h * (1.0h - base) * (1.0h - blend);
}

} // namespace story_bg

/// `size` = rozměr plátna v bodech (1080 × 1920 × k), `time` v sekundách (opakuje se po 20 s),
/// `style` = pořadí v `StoryBackgroundStyle`, `base` = základ, `c1`–`c5` = okraj → jádro.
[[ stitchable ]] half4 storyBackground(
    float2 position, half4 color, float2 size, float time, float style, float k,
    half4 base, half4 c1, half4 c2, half4 c3, half4 c4, half4 c5
) {
    using namespace story_bg;
    float2 uv = position / max(size, float2(1.0));
    float2 p = float2(uv.x * aspect, uv.y);
    // Fáze: time × 0.5 a celý cyklus za 20 s, všechny pohyby jsou její celé násobky.
    float a = time * 0.5 * tau / 10.0;

    // Zvlnění pole šumem (síla 0.3), šum pomalu krouží.
    float2 orbit = 0.35 * float2(cos(a), sin(a));
    float2 warp = float2(noise2(p * 2.2 + orbit), noise2(p * 2.2 - orbit.yx + 5.2)) - 0.5;
    float2 pw = p + 0.3 * 0.5 * warp;

    float f = field(int(style + 0.5), pw, a);
    // Pomalé vlnění pruhů.
    f += 0.02 * sin(f * 16.0 - 2.0 * a) * step(0.0, f);

    // Pole → ~5 pruhů, mezi nimi velmi měkký přechod (rozmazání 0.95) a jemné světlo na hraně.
    const float bands = 5.0;
    float q = clamp(f, 0.0, 1.0) * bands;
    float index = floor(min(q, bands - 0.001));
    float frac = q - index;
    float soft = smoothstep(0.025, 0.975, frac);
    float t = (index + soft) / bands;
    float edge = (1.0 - smoothstep(0.0, 0.22, frac)) * step(0.001, f) * step(f, 0.999);

    half3 col = ramp(t, base.rgb, c1.rgb, c2.rgb, c3.rgb, c4.rgb, c5.rgb);
    col *= half(1.0 + 0.16 * edge);

    // Zrno: statický hash po bodech plátna, overlay se silou 0.35.
    half g = half(hash(floor(position / max(k, 0.001)) + 0.37));
    half3 grained = half3(overlay(col.r, g), overlay(col.g, g), overlay(col.b, g));
    col = mix(col, grained, 0.35h * 0.5h);
    return half4(saturate(col), 1.0h);
}
