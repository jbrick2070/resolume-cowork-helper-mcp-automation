#version 410 core
// Drawn for this plugin by Gemini in Antigravity, after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass;
uniform float Mids;
uniform float Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

const float PI = 3.14159265359;
float sat(float x) { return clamp(x, 0.0, 1.0); }
vec3 toLight(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
vec3 toScreen(vec3 c) { return pow(max(c, vec3(0.0)), vec3(1.0 / 2.2)); }

int soundHead() {
    return int(SoundNow < 1.0 ? floor(64.0 * fract(SoundNow)) : mod(floor(SoundNow), 64.0));
}
float soundTap(int row, int age) {
    int x = ((soundHead() - age) % 64 + 64) % 64;
    return clamp(texelFetch(Sound, ivec2(x, clamp(row, 0, 31)), 0).r, 0.0, 1.0);
}
vec2 hash22(ivec2 c) {
    uvec2 n = uvec2(c) * uvec2(1597334677u, 3812015801u);
    n = (n.x ^ n.y) * uvec2(1597334677u, 3812015801u);
    n ^= n >> 15;
    return vec2(n * 2246822519u) / 4294967295.0;
}
float hash21(ivec2 c) { return hash22(c).x; }

vec3 neonHue(float id) {
    vec3 p0 = toLight(vec3(0.98, 0.28, 0.34)); // coral neon
    vec3 p1 = toLight(vec3(0.18, 0.86, 0.94)); // cyan neon
    vec3 p2 = toLight(vec3(0.98, 0.72, 0.22)); // sodium amber
    vec3 p3 = toLight(vec3(0.36, 0.92, 0.56)); // mint mercury
    vec3 p4 = toLight(vec3(0.58, 0.42, 0.98)); // violet xenon
    float k = mod(floor(id * 5.0), 5.0);
    if (k < 1.0) return p0;
    if (k < 2.0) return p1;
    if (k < 3.0) return p2;
    if (k < 4.0) return p3;
    return p4;
}

void main() {
    float aspect = Size.x / max(Size.y, 1.0);
    vec2 p = (uv - 0.5) * vec2(aspect, 1.0);

    // Subtle map-scale archipelago grid (Voronoi broadcast territories)
    vec2 vp = p * 3.8 + vec2(0.06 * sin(Time * 0.08), 0.04 * cos(Time * 0.07));
    ivec2 home = ivec2(floor(vp));

    float f1 = 9.0, f2 = 9.0;
    ivec2 id1 = ivec2(0), id2 = ivec2(0);
    vec2 pt1 = vec2(0.0), pt2 = vec2(0.0);

    for (int y = -1; y <= 1; ++y) {
        for (int x = -1; x <= 1; ++x) {
            ivec2 cell = home + ivec2(x, y);
            vec2 h = hash22(cell);
            vec2 pt = vec2(cell) + 0.16 + 0.68 * h;
            float d = distance(vp, pt);
            if (d < f1) {
                f2 = f1; id2 = id1; pt2 = pt1;
                f1 = d; id1 = cell; pt1 = pt;
            } else if (d < f2) {
                f2 = d; id2 = cell; pt2 = pt;
            }
        }
    }

    float edge = f2 - f1;
    float rHash = hash21(id1);
    vec2 rel = vp - pt1;

    // Geographic Sound mapping: West->East = historical age (0..56), South->North = pitch (0..31)
    vec2 seat = uv - rel / (3.8 * vec2(aspect, 1.0));   // one note for the whole region
    int sAge = int(clamp(seat.x * 56.0, 0.0, 56.0));
    int sRow = int(clamp(seat.y * 31.0, 0.0, 31.0));
    float regionSig = 0.25 * (soundTap(sRow, sAge) + soundTap(sRow, sAge + 2)
                            + soundTap(min(sRow + 1, 31), sAge) + soundTap(min(sRow + 1, 31), sAge + 2));

    // Base nocturnal dark ocean background
    vec3 col = toLight(vec3(0.015, 0.020, 0.036));

    // Territory interior recessed CRT broadcast program (each region autonomous)
    vec3 tCol = neonHue(rHash);
    float progType = mod(floor(rHash * 4.0), 4.0);
    float pat = 0.0;
    if (progType < 1.0) {
        // Horizontal broadcast bars
        pat = 0.5 + 0.5 * sin(rel.y * 18.0 + Time * (1.2 + rHash) + regionSig * 2.5);
    } else if (progType < 2.0) {
        // Diagonal test card stripes
        pat = smoothstep(-0.2, 0.2, sin((rel.x + rel.y) * 14.0 - Time * 0.9));
    } else if (progType < 3.0) {
        // Radar beacon rings radiating from territory capital
        pat = 0.5 + 0.5 * sin(length(rel) * 26.0 - Time * 2.4 + regionSig * 3.0);
    } else {
        // Fine cross-hatch phosphor test grid
        pat = max(smoothstep(0.18, 0.04, abs(fract(rel.x * 6.0) - 0.5)),
                  smoothstep(0.18, 0.04, abs(fract(rel.y * 6.0) - 0.5)));
    }

    float scan = 0.84 + 0.16 * sin(p.y * 220.0 * PI);
    float inside = smoothstep(0.042, 0.068, edge);
    vec3 screenCol = tCol * (0.08 + 0.22 * pat * (0.55 + 0.45 * regionSig)) * scan;
    col = mix(col, screenCol, inside * 0.92);

    // Clean interior feeder spur connecting territory capital cleanly to nearest border junction
    vec2 pa = vp - pt1, ba = pt2 - pt1;
    float hLine = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 0.5);
    float dSpline = length(pa - ba * hLine);
    float packet = exp(-dot((hLine * 2.0 - fract(Time * 0.38 + rHash)) / 0.14,(hLine * 2.0 - fract(Time * 0.38 + rHash)) / 0.14));
    float spurFade = smoothstep(0.035, 0.095, edge);
    vec3 routeCol = mix(tCol, neonHue(hash21(id2)), hLine * 1.4);
    col += routeCol * spurFade * (smoothstep(0.022, 0.004, dSpline) * 0.30 + exp(-dot(dSpline / 0.018,dSpline / 0.018)) * packet * (0.42 + 0.38 * regionSig));

    // Hand-bent glowing glass neon tubes along Voronoi borders
    float tubeCore = smoothstep(0.022, 0.006, edge);
    float tubeHalo = exp(-dot(edge / 0.055,edge / 0.055));
    // Dark mounting bracket recess beneath glass tube
    float trench = smoothstep(0.056, 0.024, edge) * (1.0 - tubeCore);
    col *= 1.0 - 0.72 * trench;
    vec3 borderNeon = mix(tCol, neonHue(hash21(id2)), 0.5);
    col += borderNeon * tubeHalo * (0.28 + 0.16 * Bass * 0.55 + 0.20 * regionSig);
    col = mix(col, mix(borderNeon, vec3(1.0), 0.58), tubeCore * 0.92);

    // Subtle territory capital relay node (beacon dot)
    float dCap = length(rel);
    col += tCol * exp(-dCap * dCap * 160.0) * (0.45 + 0.45 * regionSig);
    col += vec3(1.0) * smoothstep(0.042, 0.015, dCap) * (0.55 + 0.35 * Highs * 0.5);

    col *= 1.0 - 0.32 * smoothstep(0.55, 1.15, length(p * vec2(0.86, 1.04)));
    col = col / (1.0 + 0.24 * col);
    color = vec4(clamp(toScreen(col), 0.0, 1.0), 1.0);
}
