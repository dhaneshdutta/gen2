#version 320 es
precision mediump float;

/*
    CRT-Arcade-Pro (Optimized) for Hyprland
    - Authentic Curved CRT Glass Tube with smooth rounded corners & bezel depth
    - Rich RGB Chromatic Aberration (electron gun deflection towards edges)
    - Dynamic Scanline Beam (blooms over bright pixels, deeper in darks)
    - Sony Trinitron RGB Aperture Grille Phosphor Mask
    - Highlight Phosphor Glow & Bloom
    - Perfectly Sharp & Legible Text
*/

in vec2 v_texcoord;
uniform sampler2D tex;
out vec4 fragColor;

// =============================================================================
// TUNING PARAMETERS
// =============================================================================

// Curvature strength (authentic curved CRT glass tube)
const vec2 WARP = vec2(0.028, 0.018);

// Corner rounding smoothness (bezel edge)
const float CORNER_RADIUS = 0.018;
const float CORNER_SMOOTH = 0.006;

// RGB Chromatic Aberration (color separation towards screen corners)
const float CHROMATIC_ABERRATION = 0.0088; // pre-multiplied (0.0022 * 4.0)

// Scanline settings
const float SCANLINE_LINES = 540.0;
const float SCANLINE_STRENGTH = 0.34;
const float SCANLINE_BEAM_SHAPE = 1.3;

// Trinitron RGB Aperture Grille (vertical phosphor stripes)
const float MASK_STRENGTH = 0.18;

// Phosphor highlight glow / bloom
const float BLOOM_STRENGTH = 0.35;

// Brightness & Gamma compensation
const float BRIGHTNESS_BOOST = 1.25;
const float INV_GAMMA = 1.0 / 2.2;  // pre-computed inverse
const float GAMMA = 2.2;

// Vignette & Inner Bezel Depth
const float VIGNETTE_STRENGTH = 0.22;

// Luma weights (BT.709)
const vec3 LUMA_W = vec3(0.2126, 0.7152, 0.0722);

// =============================================================================

void main() {
    // 1. Apply CRT Screen Curvature (inlined warp)
    vec2 cc = v_texcoord - 0.5;
    float dist = dot(cc, cc);
    vec2 uv = v_texcoord + cc * (WARP * dist * 4.0 - WARP * 0.75);

    // 2. Early-out: bezel cutoff (single branch for OOB + corners)
    vec2 absC = abs(uv - 0.5);
    if (max(absC.x, absC.y) > 0.5) {
        fragColor = vec4(0.0, 0.0, 0.0, 1.0);
        return;
    }
    vec2 d = absC - vec2(0.5 - CORNER_RADIUS);
    float corner = length(max(d, vec2(0.0)));
    float maskBorder = smoothstep(CORNER_RADIUS, CORNER_RADIUS - CORNER_SMOOTH, corner);
    if (maskBorder <= 0.0) {
        fragColor = vec4(0.0, 0.0, 0.0, 1.0);
        return;
    }

    // 3. RGB Chromatic Aberration (pre-multiplied offset)
    vec2 caOffset = cc * (dist * CHROMATIC_ABERRATION);

    vec3 color;
    color.r = texture(tex, uv + caOffset).r;
    color.g = texture(tex, uv).g;
    color.b = texture(tex, uv - caOffset).b;

    // 4. Linearize Gamma & Brightness Boost
    color = pow(color, vec3(GAMMA)) * BRIGHTNESS_BOOST;

    // 5. Dynamic CRT Scanlines
    float scan = sin(uv.y * SCANLINE_LINES * 3.14159265) * 0.5 + 0.5;
    scan = pow(scan, SCANLINE_BEAM_SHAPE);

    float luma = dot(color, LUMA_W);
    color *= mix(1.0, scan, mix(SCANLINE_STRENGTH, SCANLINE_STRENGTH * 0.25, clamp(luma, 0.0, 1.0)));

    // 6. Sony Trinitron RGB Aperture Grille (branchless)
    int sp = int(mod(gl_FragCoord.x, 3.0));
    vec3 trinitron = vec3(1.0 - MASK_STRENGTH) + vec3(
        sp == 0 ? MASK_STRENGTH * 1.5 : 0.0,
        sp == 1 ? MASK_STRENGTH * 1.5 : 0.0,
        sp == 2 ? MASK_STRENGTH * 1.5 : 0.0
    );
    color *= trinitron;

    // 7. Phosphor Bloom on Highlights (branchless smoothstep)
    float glow = max(luma - 0.45, 0.0) * 2.2;
    color += color * glow * BLOOM_STRENGTH;

    // 8. Vignette & Inner Bezel Depth
    float vig = uv.x * (1.0 - uv.x) * uv.y * (1.0 - uv.y) * 16.0;
    color *= pow(vig, VIGNETTE_STRENGTH) * maskBorder;

    // 9. Re-encode to sRGB
    fragColor = vec4(pow(max(color, vec3(0.0)), vec3(INV_GAMMA)), 1.0);
}
