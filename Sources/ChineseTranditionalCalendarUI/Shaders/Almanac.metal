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
static half4 almanacGrain(float2 position, half4 color, float strength) {
    float tooth = almanacNoise(position / 1.6) - 0.5;
    float along = almanacNoise(position * float2(0.09, 0.9)) - 0.5;
    float across = almanacNoise(position.yx * float2(0.06, 0.7) + 41.0) - 0.5;
    // A few darker flecks of pulp.
    float fleck = smoothstep(0.93, 1.0, almanacNoise(position * float2(0.22, 0.55) + 97.0));
    float shade = tooth * 0.040 + along * 0.022 + across * 0.016 - fleck * 0.050;
    return half4(clamp(color.rgb + half(shade * strength) * color.a, 0.0h, color.a), color.a);
}

[[ stitchable ]] half4 almanacPaper(float2 position, half4 color, float strength) {
    return almanacGrain(position, color, strength);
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
// Distance from `p` to the page's edge, negative inside.
static float almanacPageEdge(float2 p, float2 size) {
    float2 d = abs(p - size * 0.5) - size * 0.5;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

// A page lifted off a pad by its bottom trailing corner: it curls over a
// cylinder that sweeps to the opposite corner and straightens on the way.
// `progress` 0 is flat and 1 is gone.
[[ stitchable ]] half4 almanacTear(
    float2 position, SwiftUI::Layer layer, float2 size, float progress, half4 paper)
{
    if (progress <= 0.0) { return layer.sample(position); }

    // Paper is lit by a warm lamp, so shade is brown rather than grey. Dark
    // paper hardly shows shade, so there the curl catches more light instead.
    float dark = 1.0 - smoothstep(0.1, 0.6, dot(float3(paper.rgb), float3(0.3, 0.6, 0.1)));
    half3 shadeInk = half3(0.24h, 0.15h, 0.07h) * half(1.0 - dark);
    float shadowStrength = mix(0.18, 0.40, dark);

    float2 axis = normalize(float2(mix(0.85, 0.30, progress), 1.0));
    float radius = mix(20.0, 58.0, smoothstep(0.0, 0.7, progress));
    float contact = mix(dot(size, axis), -radius * 1.6, progress);
    float along = dot(position, axis);
    float x = along - contact;

    // Under the curl: its soft shadow on the next page, and behind the crease
    // the page while it is still flat. The effect also draws past the page's
    // own edges, where there is no flat page.
    float fall = 1.0 - clamp((x - radius) / (radius * 1.5), 0.0, 1.0);
    float shadow = fall * fall * smoothstep(-radius, 0.0, x) * shadowStrength
        * smoothstep(0.0, 0.12, progress) * (1.0 - smoothstep(0.75, 1.0, progress));
    half4 below = half4(shadeInk * half(shadow), half(shadow));
    if (x <= 0.0) {
        float flat = 1.0 - smoothstep(-0.5, 0.5, almanacPageEdge(position, size));
        below = mix(below, layer.sample(position), half(flat));
    }
    if (x >= radius) { return below; }

    float bend = asin(clamp(x / radius, 0.0, 1.0)); // 0 flat on the pad, pi/2 upright

    // The part that rises from the pad, seen from the front.
    if (x > 0.0) {
        float2 source = position + axis * (contact + radius * bend - along);
        // Ends just short of the outline, or its print shows as specks there.
        float inside = (1.0 - smoothstep(-0.5, 0.5, almanacPageEdge(source, size)))
            * (1.0 - smoothstep(radius - 3.0, radius - 1.5, x));
        half4 front = layer.sample(source);
        front.rgb = mix(front.rgb, shadeInk, half(0.16 * (1.0 - cos(bend))));
        below = mix(below, front, half(inside));
    }

    // The part that has folded over, seen from behind.
    float behind = x > 0.0 ? contact + radius * (M_PI_F - bend) : contact + radius * M_PI_F - x;
    float2 source = position + axis * (behind - along);
    float edge = almanacPageEdge(source, size);

    // It floats above the page, so it darkens what is just past its edge.
    float lift = max(edge, 0.0) / 16.0;
    float contactShade = exp(-lift * lift * 2.0) * shadowStrength * 0.65 * smoothstep(0.0, 0.15, progress);
    half4 shaded = mix(below, half4(shadeInk, 1.0h), half(contactShade));

    half4 back = almanacGrain(source + 211.0, paper, float(1.0 - dark * 0.4));
    back.rgb += half3(0.050h, 0.045h, 0.035h) * half(dark);
    // The print shows through faintly.
    back.rgb = mix(back.rgb, layer.sample(source).rgb, 0.05h);
    // Darker where it turns away at the outer edge, brightest just inside it.
    float turn = x > 0.0 ? 1.0 - cos(M_PI_F * 0.5 - bend) : 1.0;
    float rim = x > 0.0 ? pow(sin(bend), 3.0) : 0.0;
    float shine = exp(-pow((x / radius - 0.42) / 0.26, 2.0));
    back.rgb = mix(back.rgb, shadeInk, half(0.035 * turn + 0.20 * rim));
    back.rgb = min(back.rgb + half(shine * mix(0.018, 0.055, dark)) * half3(1.0h, 0.95h, 0.85h), 1.0h);

    half covered = half(1.0 - smoothstep(-0.5, 0.5, edge));
    half silhouette = half(1.0 - smoothstep(radius - 1.0, radius, x));
    return mix(shaded, half4(back.rgb, 1.0h), covered * silhouette);
}

// Layered noise for soft, uneven density.
static float almanacCloud(float2 p, int octaves) {
    float value = 0.0, amplitude = 0.5;
    float2x2 turn = float2x2(float2(0.8, 0.6), float2(-0.6, 0.8));
    for (int i = 0; i < octaves; i++) {
        value += amplitude * almanacNoise(p);
        p = turn * p * 2.1;
        amplitude *= 0.5;
    }
    return value;
}

static float2 almanacRotate(float2 v, float angle) {
    float c = cos(angle), s = sin(angle);
    return float2(v.x * c - v.y * s, v.x * s + v.y * c);
}

// Brush ink (飛白), shared with TianganDizhi.
// Makes text look written with a brush: slightly uneven edges, fine streaks along
// each stroke where the bristles ran dry, and varying ink. `grain` is the stroke
// scale in points (a few percent of the font size); `dryness` runs from 0 (wet) to
// 1 (very dry).

/// How far the ink runs both ways from `position` along `direction`, in steps.
static float almanacInkRun(SwiftUI::Layer layer, float2 position, float2 direction) {
    float run = 0.0, ahead = 1.0, behind = 1.0;
    for (int i = 1; i <= 4; i++) {
        ahead  *= float(layer.sample(position + direction * float(i)).a);
        behind *= float(layer.sample(position - direction * float(i)).a);
        run += ahead + behind;
    }
    return run;
}

[[ stitchable ]] half4 almanacBrushInk(float2 position, SwiftUI::Layer layer, float grain, float dryness, float seed) {
    float2 p = position / grain + float2(seed * 3.17, seed * 1.93);

    // The brush runs dry only in patches, so most of each glyph stays solid.
    float dry = smoothstep(0.46, 0.88, almanacNoise(p * 0.11 + float2(4.7, 9.1))) * dryness;

    // Uneven edge, read from a displaced point: a slow swell where the ink is wet, and
    // paper fibre catching the brush where it is dry.
    float2 swell = float2(almanacNoise(p * 0.45), almanacNoise(p * 0.45 + float2(17.3, 5.1))) - 0.5;
    float2 fibre = float2(almanacNoise(p * 1.9 + 3.7), almanacNoise(p * 1.9 + 41.1)) - 0.5;
    float2 source = position + (swell * 0.60 + fibre * mix(0.14, 0.42, dry)) * grain;
    half4 ink = layer.sample(source);
    if (ink.a == 0.0h) { return half4(0.0h); }

    float density = 1.0 - 0.22 * dryness * almanacCloud(p * 0.35, 3);

    if (dry == 0.0) { return ink * half(density); }

    // Bristle marks run along the stroke: the direction the ink reaches furthest in.
    // Streaks are blended between fixed directions, not rotated by a local angle,
    // which would twist them wherever the angle changes.
    float marks = 0.0, total = 0.0, squares = 0.0;
    float2 heading = float2(0.0);
    for (int i = 0; i < 8; i++) {
        float angle = float(i) * (M_PI_F / 8.0);
        float run = almanacInkRun(layer, source, float2(cos(angle), sin(angle)) * grain * 1.25);
        float weight = pow(run / 8.0, 6.0) + 1e-5;
        float2 along = almanacRotate(p, -angle) + float(i) * 13.7;
        marks += weight * (almanacNoise(float2(along.x * 0.09, along.y * 2.6)) * 0.6
                         + almanacNoise(float2(along.x * 0.18, along.y * 4.2)) * 0.4 - 0.5);
        total += weight;
        squares += weight * weight;
        heading += weight * float2(cos(2.0 * angle), sin(2.0 * angle));
    }
    // Averaging directions flattens the noise; restore its contrast.
    float bristles = 0.5 + marks / sqrt(squares);
    // Crossings, corners and dots have no single direction; a brush pauses there, so
    // they stay wet.
    dry *= smoothstep(0.45, 0.85, length(heading) / total);

    float threshold = dry * 0.60;
    float cover = smoothstep(threshold - 0.16, threshold + 0.10, bristles + 0.06);
    // Ink pools where a streak begins.
    float pool = dry * smoothstep(0.35, 0.75, cover) * (1.0 - smoothstep(0.80, 1.0, cover));
    return ink * half(cover * mix(density, 1.0, pool));
}
#endif
