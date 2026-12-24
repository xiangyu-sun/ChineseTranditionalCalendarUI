#include <metal_stdlib>
#include <SwiftUI/SwiftUI.h>
using namespace metal;

// Shaders for the almanac page style. All coordinates are in points, so the
// grain keeps one physical size whatever the view's size.

static float almanacHash(float2 p) {
    float3 p3 = fract(float3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

static float almanacNoise(float2 p) {
    float2 i = floor(p);
    float2 f = fract(p);
    float2 u = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(almanacHash(i), almanacHash(i + float2(1, 0)), u.x),
        mix(almanacHash(i + float2(0, 1)), almanacHash(i + float2(1, 1)), u.x),
        u.y);
}

// Newsprint: fine tooth and short fibres. No stains or dark edges, so that text
// keeps its contrast.
[[ stitchable ]] half4 almanacPaper(float2 position, half4 color, float strength) {
    float tooth = almanacNoise(position / 1.6) - 0.5;
    float along = almanacNoise(position * float2(0.09, 0.9)) - 0.5;
    float across = almanacNoise(position.yx * float2(0.06, 0.7) + 41.0) - 0.5;
    // A few darker flecks of pulp.
    float fleck = smoothstep(0.93, 1.0, almanacNoise(position * float2(0.22, 0.55) + 97.0));
    float shade = tooth * 0.040 + along * 0.022 + across * 0.016 - fleck * 0.050;
    return half4(clamp(color.rgb + half(shade * strength) * color.a, 0.0h, color.a), color.a);
}

// A carved seal: a rounded square with worn edges and a few dry specks, kept
// near the edge so that they never cut into the text.
[[ stitchable ]] half4 almanacSeal(float2 position, half4 color, float2 size, float seed) {
    float2 q = position + seed * 17.0;
    float wear = (almanacNoise(q * 0.35) - 0.5) * 2.4 + (almanacNoise(q * 1.1) - 0.5) * 1.0;
    float2 halfSize = size * 0.5 - 1.8;
    float radius = 4.0;
    float2 d = abs(position - size * 0.5) - halfSize + radius;
    float dist = length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - radius + wear * 0.6;
    float ink = 1.0 - smoothstep(-0.5, 0.5, dist);
    float rim = smoothstep(-7.0, -1.0, dist);
    float dry = smoothstep(0.74, 0.86, almanacNoise(q * 0.9 + 7.0)) * rim * 0.7;
    float density = 0.95 + 0.05 * almanacNoise(q * 0.5 + 3.0);
    return color * half(ink * (1.0 - dry) * density);
}

#if !TARGET_OS_WATCH // watchOS has no SwiftUI::Layer.
// A page torn off a pad: it rolls up from the bottom edge around a cylinder.
// `progress` 0 is flat and 1 is gone.
[[ stitchable ]] half4 almanacTear(
    float2 position, SwiftUI::Layer layer, float2 size, float progress, float radius, half4 paper)
{
    if (progress <= 0.0) { return layer.sample(position); }

    // The line where the page leaves the pad, slightly slanted like a real pull.
    float slant = (position.x / size.x - 0.5) * 26.0 * sin(progress * M_PI_F);
    float contact = mix(size.y, -radius - 1.0, progress) + slant;
    float x = position.y - contact;

    if (x > radius) {
        // Off the page: only its shadow falls on the one below.
        float fall = 1.0 - smoothstep(0.0, radius * 0.9, x - radius);
        return half4(0.0h, 0.0h, 0.0h, half(fall * 0.22 * (1.0 - progress)));
    }

    // The far side of the roll, seen from behind.
    float angle = x >= 0.0 ? M_PI_F - asin(clamp(x / radius, 0.0, 1.0)) : M_PI_F;
    float behind = contact + radius * angle - min(x, 0.0);
    if (behind <= size.y) {
        half4 ink = layer.sample(float2(position.x, behind));
        half3 rgb = mix(paper.rgb, ink.rgb, 0.10h);
        float light = x >= 0.0 ? mix(1.0, 0.74, pow(x / radius, 2.0)) : 0.97;
        return half4(rgb * half(light), 1.0h);
    }
    if (x >= 0.0) {
        float front = contact + radius * asin(clamp(x / radius, 0.0, 1.0));
        if (front > size.y) { return half4(0.0h); }
        half4 c = layer.sample(float2(position.x, front));
        return half4(c.rgb * half(mix(1.0, 0.8, x / radius)), c.a);
    }
    return layer.sample(position);
}
#endif
