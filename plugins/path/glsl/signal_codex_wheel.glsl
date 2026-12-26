#version 410 core
// Drawn for this plugin by Astra in Codex, after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass;
uniform float Mids;
uniform float Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

// Public Address for One
// A room redirects attention by handing persistent narrow-band sound inward.
const float TAU = 6.2831853;
const float vanes = 18.0;
const vec3 ink = vec3(0.052, 0.030, 0.058);
const vec3 plum = vec3(0.29, 0.111, 0.151);
const vec3 oxide = vec3(0.76, 0.385, 0.241);
const vec3 porcelain = vec3(0.77, 0.677, 0.50);
const vec3 fire = vec3(0.99, 0.76, 0.41);

float hash(vec2 p) {
    vec3 q = fract(p.xyy * vec3(0.113, 0.139, 0.182));
    q += dot(q, q.yzx + 34.45);
    return fract((q.x + q.z) * q.y);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f *= f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
               mix(hash(i + vec2(0, 1)), hash(i + 1.0), f.x), f.y);
}

float history(int pitch, float age) {
    int head = int(clamp(SoundNow * 64.0, 0.0, 63.0));
    int whole = int(age);
    int column = (head - whole) & 63;
    return mix(texelFetch(Sound, ivec2(column, pitch), 0).r,
               texelFetch(Sound, ivec2((column - 1) & 63, pitch), 0).r, fract(age));
}

float edge(float d, float w) {
    return 1.0 - smoothstep(-w, w, d);
}

float groove(float d, float w) {
    return exp2(-abs(d) * w);
}

float panel(vec2 p, vec2 b, float r) {
    vec2 d = abs(p) - b + r;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r;
}

void main() {
    float aspect = Size.x / max(Size.y, 1.0);
    float scale = max(1.0, 1.48 / aspect);
    vec2 s = (uv - vec2(0.475, 0.465)) * vec2(aspect, 1.0) * 2.10 * scale;
    float aa = 1.5 * scale / Size.y;
    float depth = 0.10 * s.y;
    vec2 p = vec2((s.x + 0.17 * s.y) / (1.0 + depth), s.y * 1.35 / (1.0 + depth));
    float r = length(p);
    float angle = atan(p.y, p.x + 1e-8);
    float partial = vanes * (angle / TAU + 0.5);
    float leaves = floor(partial);
    float a = fract(partial) - 0.5;
    float seams = groove(a + 0.5, 25.0) + groove(a - 0.5, 25.0);
    float matte = noise(p * 16.0);
    float flecks = hash(floor(p * 390.0));

    float sides = abs(s.x - 0.24 * s.y);
    float cabinet = panel(vec2(sides - 1.305, s.y + 0.06), vec2(0.182, 0.76), 0.047);
    float pier = exp2(-136.0 * abs(cabinet));
    vec3 col = mix(ink, plum * 0.65, groove(r - 0.91, 4.2));
    col += oxide * 0.205 * pier;
    col = mix(col, plum * (0.38 + 0.18 * matte + 0.09 * sin(s.y * 57.0)),
              0.67 * edge(cabinet, aa));
    col += porcelain * 0.15 * groove(sides - 1.28, 82.0) * edge(cabinet, aa);
    col *= 0.87 + 0.17 * matte + 0.09 * flecks;
    float concentric = fract(r * 9.7 + 0.22 * matte);
    col += oxide * 0.085 * smoothstep(0.72, 0.95, concentric) * groove(r - 1.17, 7.9);

    float outer = 1.19 + 0.008 * cos(angle * 18.0);
    float wall = edge(abs(r - 1.148) - 0.068, aa);
    vec3 flange = mix(ink, oxide, 0.32 + 0.11 * matte + 0.23 * (0.5 + 0.5 * sin(angle - 0.6)));
    flange += porcelain * groove(r - outer, 98.0) * 0.28;
    flange += oxide * 0.17 * groove(r - 1.104, 73.0);
    flange *= 1.0 - seams * 0.32;
    float anchor = length(vec2((r - 1.154) * 0.8, a * 0.356));
    flange = mix(flange, ink, edge(anchor - 0.031, aa));
    flange = mix(flange, vec3(0.49, 0.34, 0.24) + 0.09 * matte, edge(anchor - 0.0215, aa));
    flange -= ink * 1.7 * edge(abs(a * 0.356 + (r - 1.154) * 0.41) - 0.003, aa)
                   * edge(anchor - 0.0215, aa);
    col = mix(col, flange, wall);

    float board = edge(abs(r - 0.81) - 0.283, aa);
    col = mix(col, mix(ink * 1.24, plum, (0.38 + 0.21 * cos(angle - 0.43))
                    * (0.81 + 0.23 * matte)), board);
    col += oxide * 0.21 * groove(r - 1.084, 91.0);
    col += porcelain * 0.14 * groove(r - 0.475, 76.0);

    if (r > 0.288 && r < 1.10) {
        // Silence runs a slow two-station hall test. In live operation, a
        // feed must persist through recent and older windows and exceed nearby
        // pitches before a shutter opens all the way to the centre.
        float phi = TAU * (leaves + 0.5) / vanes - 3.14159265;
        int pitch = 5 + int(mod(leaves * 4.0, 19.0));
        float persistence = min(history(pitch, 10.0), history(pitch, 30.0));
        float predecessor = 0.5 * (history(pitch - 2, 15.0) + history(pitch + 2, 19.0));
        float district = smoothstep(0.07, 0.48, persistence - 0.67 * predecessor);
        float window = 0.36 + (1.0 - r) * 0.51;
        float live = history(pitch, 1.0 + 53.0 * clamp(window, 0.0, 1.0));
        float reluctance = 0.25 * smoothstep(0.03, 0.53, Bass - persistence);
        float idle = pow(max(0.0, cos(phi - 0.14 * Time)), 5.0);
        idle = max(idle, 0.62 * pow(max(0.0, cos(phi + 0.098 * Time + 2.2)), 7.0));
        float open = clamp(0.21 + 0.33 * idle + 0.51 * district - reluctance, 0.0, 1.0);
        float curve = r - 0.61;
        float skew = (0.075 + 0.176 * open) * sin(curve * 2.4) * (r + 0.18);
        float x = (a - skew) * (0.11 + 0.34 * r);
        float y = r - 0.79;
        float width = 0.043 * smoothstep(-0.25, 0.16, y) + 0.067;
        float leaf = panel(vec2(x, y), vec2(width, 0.229), 0.033);
        float doorD = panel(vec2(x + 0.019, y + 0.010), vec2(width + 0.013, 0.235), 0.027);
        col *= 1.0 - 0.62 * edge(doorD, aa * 2.0);
        float convex = sqrt(max(0.0, 1.0 - x * x / (width * width)));
        float reveal = smoothstep(-0.018, 0.048, x) * (0.52 + 0.48 * cos(phi - 0.28));
        float metalScribe = 0.5 + 0.5 * cos(y * 111.0 + 7.19 * x);
        vec3 metal = mix(plum * 0.82, oxide, 0.29 + 0.37 * convex + 0.24 * reveal);
        metal *= 0.75 + 0.20 * matte + 0.07 * flecks;
        metal += porcelain * (0.29 * groove(leaf, 119.0) + 0.11 * metalScribe * reveal);
        float mount = panel(vec2(x, y - 0.168), vec2(width + 0.01, 0.025), 0.007);
        metal = mix(metal, porcelain * (0.32 + 0.28 * convex), edge(mount, aa));
        float slotWidth = 0.007 + 0.042 * open * smoothstep(0.4, 0.82, r);
        float slot = panel(vec2(x, y + 0.006), vec2(slotWidth, 0.157), 0.011);
        float aperture = edge(slot, aa);
        float pulse = pow(0.5 + 0.5 * cos(r * 23.0 + 0.93 * Time + phi * 0.6), 3.0);
        float talk = (0.16 + 0.42 * live + 0.36 * idle * pulse) * open;
        vec3 slit = ink + fire * talk * (0.54 + 0.74 * groove(x, 51.0));
        metal = mix(metal, slit, aperture);
        col = mix(col, metal, edge(leaf, aa));

        // When the vane opens, its lower lip aims at a shallow sound bowl.
        // Rejected energy stays in the outer duct.
        float inDish = smoothstep(0.29, 0.52, r) * (1.0 - smoothstep(0.58, 0.79, r));
        float split = smoothstep(0.33, 0.69, open);
        float channel = groove(x + 0.016 * (1.0 - r) * sin(8.0 * r), 155.0);
        col += (fire * split * inDish + oxide * (1.0 - split) * groove(r - 1.016, 43.0))
             * channel * (0.18 + 0.42 * pulse + 0.27 * live) * (0.82 + 0.18 * Highs);
        col += fire * 0.36 * talk * groove(slot, 71.0) * edge(leaf, aa);
    }

    // The focal bowl remains almost unlit. Its porcelain lip and conical
    // wall show the scale of the opening, with a central horn below it.
    float throat = edge(r - 0.471, aa);
    float shade = 0.5 + 0.5 * sin(angle - 0.48);
    vec3 inside = mix(ink * 0.61, plum * 0.66, groove(r - 0.421, 8.1) * (0.35 + 0.65 * shade));
    inside += porcelain * groove(r - 0.462, 203.0) * (0.30 + 0.27 * shade);
    inside += oxide * groove(r - 0.410, 81.0) * 0.23;
    float sill = 0.5 + 0.5 * cos(28.0 * angle + 13.0 * r);
    float lip = 0.32 + 0.68 * shade;
    float cupGrain = noise(p * vec2(25.0, 42.0));
    inside += porcelain * (0.15 * groove(r - 0.371, 151.0)
                         + 0.11 * groove(r - 0.311, 119.0)) * lip * (0.53 + 0.47 * cupGrain);
    inside += oxide * groove(r - 0.416, 103.0) * 0.21 * sill * lip;
    inside += ink * 0.47 * matte;
    inside = mix(inside, col, smoothstep(0.285, 0.328, r) * 0.65);
    col = mix(col, inside, throat);
    vec2 horn = p - vec2(0.016, -0.05);
    float mouth = length(horn * vec2(0.93, 1.13));
    float recent = history(13, 5.0);
    float old = history(13, 47.0);
    float core = 0.23 + 0.19 * sin(0.58 * Time) + 0.36 * min(recent, old) + 0.09 * Mids;
    col += oxide * groove(mouth - 0.094, 79.0) * (0.25 + core);
    col += fire * groove(mouth, 33.0) * core;
    col *= 1.0 - 0.32 * dot(uv - vec2(0.47, 0.51), uv - vec2(0.47, 0.51));
    color = vec4(clamp(col, 0.0, 1.0), 1.0);
}
