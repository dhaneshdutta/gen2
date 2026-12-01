#version 320 es
precision highp float;

/*
    E-Ink Paperwhite Pro for Hyprland
    - Authentic 16-level Electrophoretic Microcapsule Quantization (E-Ink Carta 1200 standard)
    - 8x8 Bayer Ordered Dithering Matrix (64 smooth stippling thresholds)
    - Microscopic Ink Bleed & Trapping (simulates ink soaking into cellulose paper fibers)
    - Spectrophotometric Paper Substrate (Kindle Paperwhite warm matte reflectance)
    - High-contrast text sharpening for zero eye strain
    - 3 Curated Presets: Kindle Paperwhite (Warm), reMarkable 2 (Graphite), Kaleido 3 (Color E-Ink)
*/

in vec2 v_texcoord;
uniform sampler2D tex;
out vec4 fragColor;

// =============================================================================
// PRESETS & CONFIGURATION
// =============================================================================
// 0 = KINDLE PAPERWHITE (Warm natural book paper + rich carbon ink - Best for reading & eye comfort)
// 1 = REMARKABLE 2 (Neutral matte off-white + graphite ink - Clean, minimalist drafting look)
// 2 = E-INK KALEIDO 3 (Color E-Paper - Muted pastel print on textured paper)
#define EINK_PRESET 0

// Number of discrete grayscale ink levels (16 = authentic E-Ink Carta, 8 = retro, 4 = high-contrast)
#define INK_LEVELS 16

// Ordered Dither Strength (0.0 = banded steps, 1.0 = full stippled halftone)
#define DITHER_STRENGTH 0.92

// Ink Bleed & Edge Definition (0.0 = sharp digital edges, 1.0 = rich physical print ink bleed)
#define INK_BLEED 0.25

// Paper Texture Grain (0.0 = smooth glass, 1.0 = natural fibrous book paper)
#define PAPER_GRAIN 0.35

// Contrast Curve (enhances black text readability on paper)
#define CONTRAST_BOOST 1.15

// Subtle vignette for paper margin depth
#define VIGNETTE_STRENGTH 0.12

// =============================================================================
// 8x8 BAYER DITHERING MATRIX (64 distinct stippling thresholds)
// =============================================================================
const float bayer8[64] = float[64](
     0.0/64.0, 32.0/64.0,  8.0/64.0, 40.0/64.0,  2.0/64.0, 34.0/64.0, 10.0/64.0, 42.0/64.0,
    48.0/64.0, 16.0/64.0, 56.0/64.0, 24.0/64.0, 50.0/64.0, 18.0/64.0, 58.0/64.0, 26.0/64.0,
    12.0/64.0, 44.0/64.0,  4.0/64.0, 36.0/64.0, 14.0/64.0, 46.0/64.0,  6.0/64.0, 38.0/64.0,
    60.0/64.0, 28.0/64.0, 52.0/64.0, 20.0/64.0, 62.0/64.0, 30.0/64.0, 54.0/64.0, 22.0/64.0,
     3.0/64.0, 35.0/64.0, 11.0/64.0, 43.0/64.0,  1.0/64.0, 33.0/64.0,  9.0/64.0, 41.0/64.0,
    51.0/64.0, 19.0/64.0, 59.0/64.0, 27.0/64.0, 49.0/64.0, 17.0/64.0, 57.0/64.0, 25.0/64.0,
    15.0/64.0, 47.0/64.0,  7.0/64.0, 39.0/64.0, 13.0/64.0, 45.0/64.0,  5.0/64.0, 37.0/64.0,
    63.0/64.0, 31.0/64.0, 55.0/64.0, 23.0/64.0, 61.0/64.0, 29.0/64.0, 53.0/64.0, 21.0/64.0
);

float getBayer8(vec2 screenPos) {
    int x = int(mod(screenPos.x, 8.0));
    int y = int(mod(screenPos.y, 8.0));
    return bayer8[y * 8 + x];
}

// Fast deterministic hash for paper micro-grain
float hash(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

// Multi-scale natural cellulose fiber noise
float paperFiberNoise(vec2 coord) {
    float n = 0.0;
    n += hash(coord * 0.45) * 0.50;  // Medium cellulose fibers
    n += hash(coord * 1.20) * 0.30;  // Fine grain
    n += hash(coord * 3.50) * 0.20;  // Microscopic surface texture
    return n;
}

void main() {
    vec4 rawColor = texture(tex, v_texcoord);

    // 1. Rec.709 Perceptual Luminance
    float luma = dot(rawColor.rgb, vec3(0.2126, 0.7152, 0.0722));

    // 2. High-Contrast Curve (enhances text legibility and deepens dark ink)
    float curvedLuma = pow(luma, CONTRAST_BOOST);
    curvedLuma = smoothstep(0.04, 0.96, curvedLuma);

    // 3. Ink Bleed & Microscopic Trapping
    // Detect sharp gradients (text/glyph edges) and expand the dark pigment slightly
    if (INK_BLEED > 0.0) {
        float edge = length(vec2(dFdx(curvedLuma), dFdy(curvedLuma)));
        float bleed = smoothstep(0.05, 0.35, edge) * (1.0 - curvedLuma) * (INK_BLEED * 0.15);
        curvedLuma = clamp(curvedLuma - bleed, 0.0, 1.0);
    }

    // 4. 8x8 Bayer Ordered Dithering
    float bayer = getBayer8(gl_FragCoord.xy);
    float ditherSpread = (bayer - 0.5) / float(INK_LEVELS);
    float dithered = clamp(curvedLuma + ditherSpread * DITHER_STRENGTH, 0.0, 1.0);

    // 5. Electrophoretic Microcapsule Quantization (16 discrete ink steps)
    float numLevels = float(INK_LEVELS) - 1.0;
    float quantized = floor(dithered * numLevels + 0.5) / numLevels;

    // 6. Paper Surface Grain & Matte Reflectance
    float grain = (paperFiberNoise(gl_FragCoord.xy * 0.8) - 0.5) * (PAPER_GRAIN * 0.045);
    // Grain is most visible on bright reflective paper, suppressed in dense black ink
    quantized = clamp(quantized + grain * smoothstep(0.2, 0.9, quantized), 0.0, 1.0);

    // 7. Subtle Paper Edge Vignette
    if (VIGNETTE_STRENGTH > 0.0) {
        vec2 vCenter = v_texcoord - 0.5;
        float vDist = dot(vCenter, vCenter);
        float vig = 1.0 - smoothstep(0.25, 0.75, vDist) * VIGNETTE_STRENGTH;
        quantized *= vig;
    }

    // 8. Palette Mapping
    vec3 paperTone;
    vec3 inkTone;

#if EINK_PRESET == 0
    // Kindle Paperwhite: Warm, natural book paper & deep carbon black ink
    paperTone = vec3(0.940, 0.920, 0.865);
    inkTone   = vec3(0.075, 0.075, 0.082);
#elif EINK_PRESET == 1
    // reMarkable 2: Cool neutral matte paper & graphite charcoal ink
    paperTone = vec3(0.915, 0.920, 0.925);
    inkTone   = vec3(0.120, 0.120, 0.130);
#else
    // E-Ink Kaleido 3: Pastel Color E-Paper
    paperTone = vec3(0.930, 0.910, 0.860);
    inkTone   = vec3(0.080, 0.080, 0.088);
#endif

    vec3 finalColor = mix(inkTone, paperTone, quantized);

#if EINK_PRESET == 2
    // Color E-Ink: Blend muted printed pigment colors back onto the dithered paper
    vec3 pastelColor = pow(rawColor.rgb, vec3(1.3)) * 0.85;
    // Mix chrominance into the dithered luminance
    finalColor = mix(finalColor, finalColor * pastelColor * 1.5, 0.55);
#endif

    fragColor = vec4(finalColor, rawColor.a);
}
