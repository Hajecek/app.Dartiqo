#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

// Chrom loga Dartiqo na úvodní obrazovce.
// Z průhlednosti vrstvy odhadne normálu u hrany (zkosení), odráží zjednodušené prostředí
// (světlá obloha, tmavý horizont, žlutý odraz zespodu), přidá lesk podle světla
// a jednou za čas přes povrch přejede světelný paprsek. Okraj zaostří prahem alfy,
// takže i zvětšený rastr loga má čistou hranu.

namespace welcome_chrome {

float alpha(SwiftUI::Layer layer, float2 p) {
    return layer.sample(p).a;
}

/// Prostředí, které se v chromu odráží. `s` jde shora (obloha) dolů (odraz podlahy).
float3 environment(float s) {
    float3 sky = mix(float3(1.0, 1.0, 0.98), float3(0.66, 0.67, 0.68), smoothstep(0.0, 0.42, s));
    float3 ground = mix(float3(0.05, 0.05, 0.05), float3(0.42, 0.40, 0.04), smoothstep(0.55, 1.1, s));
    float3 c = mix(sky, ground, smoothstep(0.42, 0.5, s));
    c += float3(1.0, 0.98, 0.75) * exp(-pow((s - 0.39) * 36.0, 2.0)) * 0.45;
    return c;
}

}

[[ stitchable ]] half4 dartiqoChrome(float2 position, SwiftUI::Layer layer, float2 size, float2 light,
                                     float time, float bevel, float finish) {
    float a = smoothstep(0.32, 0.68, welcome_chrome::alpha(layer, position));
    if (a <= 0.002) {
        return half4(0.0h);
    }

    float2 dx = float2(bevel, 0.0);
    float2 dy = float2(0.0, bevel);
    float gx = welcome_chrome::alpha(layer, position + dx) - welcome_chrome::alpha(layer, position - dx)
             + welcome_chrome::alpha(layer, position + dx * 0.5) - welcome_chrome::alpha(layer, position - dx * 0.5);
    float gy = welcome_chrome::alpha(layer, position + dy) - welcome_chrome::alpha(layer, position - dy)
             + welcome_chrome::alpha(layer, position + dy * 0.5) - welcome_chrome::alpha(layer, position - dy * 0.5);
    // Alfa roste dovnitř tvaru, normála hrany míří ven.
    float3 n = normalize(float3(-gx, -gy, 1.1));

    float2 uv = position / max(size, float2(1.0));
    float3 L = normalize(float3(-0.45 + light.x * 0.7, -0.75 + light.y * 0.7, 0.9));
    float3 V = float3(0.0, 0.0, 1.0);
    float3 R = reflect(-V, n);

    float s = uv.y * 1.05 - uv.x * 0.3 + R.y * 0.6 + R.x * 0.1 + 0.06 + light.y * 0.18 + 0.04 * sin(time * 0.5);
    float3 env = welcome_chrome::environment(s);

    float diffuse = saturate(dot(n, L));
    float spec = pow(saturate(dot(n, normalize(L + V))), 48.0);
    float edge = 1.0 - n.z;
    float rimSide = saturate(dot(normalize(n.xy + 1e-4), float2(0.55, 0.83)));
    float3 electric = float3(1.0, 0.96, 0.05);

    float3 color = env * (0.55 + 0.6 * diffuse);
    color += float3(1.0) * spec * 1.2;
    // Druhý, jemnější pruh odlesku přes plochu, aby chrom nepůsobil ploše.
    color += float3(0.9, 0.88, 0.7) * exp(-pow((s - 0.78) * 9.0, 2.0)) * 0.35;
    color += electric * edge * rimSide * 1.6;
    // D je o něco tmavší, šipka je leštěné stříbro.
    color = mix(color * float3(0.86, 0.86, 0.8), color, finish);
    color *= mix(0.9, 1.08, finish);

    // Světelný paprsek jednou za 7 s šikmo přes logo.
    float beamPos = fract(time / 7.0) * 3.2 - 0.9;
    float d = (uv.x * 0.8 + uv.y * 0.45) - beamPos;
    color += float3(1.0, 1.0, 0.85) * exp(-d * d * 90.0) * 0.9;

    color = saturate(color);
    return half4(half3(color * a), half(a));
}
