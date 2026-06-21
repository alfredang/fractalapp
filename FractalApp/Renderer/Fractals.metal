#include <metal_stdlib>
using namespace metal;

// Layout must match `Uniforms` in FractalRenderer.swift exactly.
struct Uniforms {
    float2 center;
    float2 seed;
    float  scale;
    float  aspect;
    uint   maxIter;
    int    type;
    int    palette;
    float  colorShift;
    float  colorDensity;
    float  interior;
    float  growth;        // 0…1 radial reveal: a seed at centre blooming to full frame
};

struct VertexOut {
    float4 position [[position]];
    float2 uv;                       // -1…1 normalised device space
};

// Fullscreen triangle — no vertex buffer needed.
vertex VertexOut fractal_vertex(uint vid [[vertex_id]]) {
    float2 pos[3] = { float2(-1.0, -3.0), float2(-1.0, 1.0), float2(3.0, 1.0) };
    VertexOut out;
    out.position = float4(pos[vid], 0.0, 1.0);
    out.uv = pos[vid];
    return out;
}

// --- smooth palette ---------------------------------------------------------
// Cosine gradient palette (Inigo Quilez). a + b*cos(2π(c*t + d)).
static float3 cosPalette(float t, float3 a, float3 b, float3 c, float3 d) {
    return a + b * cos(6.28318530718 * (c * t + d));
}

static float3 paletteColor(int palette, float t) {
    t = fract(t);
    switch (palette) {
        case 0: // Aurora
            return cosPalette(t, float3(0.15, 0.30, 0.35), float3(0.45, 0.45, 0.40),
                                 float3(1.0, 1.0, 1.0), float3(0.0, 0.20, 0.45));
        case 1: // Inferno
            return cosPalette(t, float3(0.50, 0.22, 0.10), float3(0.55, 0.45, 0.30),
                                 float3(1.0, 1.0, 1.0), float3(0.00, 0.10, 0.20));
        case 2: // Ocean
            return cosPalette(t, float3(0.10, 0.30, 0.50), float3(0.30, 0.40, 0.45),
                                 float3(1.0, 1.0, 1.0), float3(0.55, 0.65, 0.80));
        case 3: // Neon
            return cosPalette(t, float3(0.50, 0.50, 0.50), float3(0.55, 0.45, 0.55),
                                 float3(1.0, 1.0, 1.0), float3(0.00, 0.33, 0.66));
        case 4: // Sunset
            return cosPalette(t, float3(0.60, 0.35, 0.30), float3(0.45, 0.35, 0.25),
                                 float3(1.0, 1.0, 0.90), float3(0.00, 0.15, 0.30));
        case 5: // Viridis-like
            return cosPalette(t, float3(0.28, 0.42, 0.30), float3(0.35, 0.45, 0.30),
                                 float3(1.0, 1.0, 1.0), float3(0.30, 0.10, 0.65));
        case 6: // Candy
            return cosPalette(t, float3(0.60, 0.50, 0.65), float3(0.40, 0.45, 0.35),
                                 float3(1.0, 1.0, 1.0), float3(0.10, 0.40, 0.70));
        default: // Mono
            return float3(t);
    }
}

// Complex helpers
static float2 cmul(float2 a, float2 b) {
    return float2(a.x * b.x - a.y * b.y, a.x * b.y + a.y * b.x);
}

// One escape-time iteration step for the chosen family.
// Returns the next z given the current z, previous z, and constant c.
static float2 iterate(int type, float2 z, float2 zPrev, float2 c) {
    switch (type) {
        case 2: { // Burning Ship
            float2 a = float2(fabs(z.x), fabs(z.y));
            return cmul(a, a) + c;
        }
        case 3: { // Tricorn (Mandelbar) — conjugate
            float2 zc = float2(z.x, -z.y);
            return cmul(zc, zc) + c;
        }
        case 4: { // Phoenix: z' = z^2 + c.x + c.y * zPrev
            return cmul(z, z) + float2(c.x, 0.0) + float2(c.y * zPrev.x, c.y * zPrev.y);
        }
        case 5: { // Celtic: real part uses |Re(z^2)|
            float2 z2 = cmul(z, z);
            return float2(fabs(z2.x), z2.y) + c;
        }
        default: // Mandelbrot / Julia share z^2 + c
            return cmul(z, z) + c;
    }
}

fragment float4 fractal_fragment(VertexOut in [[stage_in]],
                                 constant Uniforms &u [[buffer(0)]]) {
    // Map normalised device coords to the complex plane.
    float2 p = float2(in.uv.x * u.aspect, in.uv.y) * u.scale + u.center;

    float2 z, c, zPrev;
    bool isJulia = (u.type == 1) || (u.type == 4);
    if (isJulia) {
        z = p;
        c = u.seed;
    } else {
        z = float2(0.0);
        c = p;
    }
    zPrev = float2(0.0);

    uint i = 0;
    float escape = 64.0;            // larger bailout → smoother coloring
    for (; i < u.maxIter; i++) {
        float2 zNext = iterate(u.type, z, zPrev, c);
        zPrev = z;
        z = zNext;
        if (dot(z, z) > escape * escape) break;
    }

    float3 color;
    if (i >= u.maxIter) {
        // Interior — dark, optionally lifted by `interior`.
        color = float3(u.interior * 0.18, u.interior * 0.16, u.interior * 0.22);
    } else {
        // Smooth (continuous) iteration count.
        float mag = max(length(z), 1.0001);
        float nu = log(log(mag) / log(escape)) / log(2.0);
        float smoothI = float(i) + 1.0 - nu;
        float t = smoothI * 0.018 * u.colorDensity + u.colorShift;
        color = paletteColor(u.palette, t);
        // Gentle inner glow toward the boundary.
        color *= 0.4 + 0.6 * smoothstep(0.0, 1.0, float(i) / float(u.maxIter) * 3.0);
    }

    // Mild filmic curve for richer contrast.
    color = color / (color + 0.85);
    color = pow(color, float3(0.85));

    // Radial "grow from seed" reveal — a seed at the view centre blooms outward to
    // fill the frame as `growth` runs 0→1. At growth = 1 the whole image is shown.
    float2 g = float2(in.uv.x * u.aspect, in.uv.y);
    float dist = length(g);
    float maxR = length(float2(u.aspect, 1.0));
    float edge = u.growth * maxR * 1.25;          // current reveal radius
    float soft = 0.12 * maxR;                      // soft organic boundary
    float mask = 1.0 - smoothstep(edge - soft, edge, dist);
    color *= mask;

    return float4(color, 1.0);
}
