#version 410 core
// Drawn for this plugin by Gemini in Antigravity, after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform sampler2D Image;
uniform sampler2D Last;
uniform float Bass;
uniform float Mids;
uniform float Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

const float PI = 3.14159265359;
const float TAU = 6.28318530718;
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
float sdRoundBox(vec2 p, vec2 b, float r) {
    vec2 d = abs(p) - b + r;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r;
}

vec3 signalPalette(float phaseNorm, float order) {
    vec3 indigo = toLight(vec3(0.09, 0.22, 0.62));
    vec3 crimson = toLight(vec3(0.84, 0.20, 0.16));
    vec3 gold = toLight(vec3(0.95, 0.78, 0.34));
    vec3 ivory = toLight(vec3(0.94, 0.92, 0.84));
    float t = fract(phaseNorm) * 4.0;
    vec3 c = t < 1.0 ? mix(indigo, ivory, t)
           : t < 2.0 ? mix(ivory, crimson, t - 1.0)
           : t < 3.0 ? mix(crimson, gold, t - 2.0)
                     : mix(gold, indigo, t - 3.0);
    return mix(c * 0.82, c, sat(order));
}

void main() {
    vec2 grid = vec2(16.0, 9.0);
    vec2 cellCoord = uv * grid;
    vec2 cellID = floor(cellCoord);
    vec2 tileUV = (cellID + 0.5) / grid;
    vec2 q = fract(cellCoord) - 0.5;

    // Dark steel architectural monitor rack background
    vec3 rack = toLight(vec3(0.020, 0.022, 0.028));
    vec3 col = rack;

    float dCab = sdRoundBox(q, vec2(0.455, 0.445), 0.065);
    float dGlass = sdRoundBox(q, vec2(0.405, 0.395), 0.055);

    if (dCab < 0.02) {
        vec3 cabCol = toLight(vec3(0.055, 0.058, 0.068));
        cabCol += toLight(vec3(0.18, 0.19, 0.22)) * smoothstep(0.028, 0.0, abs(dCab + 0.012));
        col = mix(col, cabCol, smoothstep(0.015, -0.012, dCab));

        if (dGlass < 0.01) {
            float theta = 0.0, order = 0.5, defect = 0.0;
            if (textureSize(Image, 0).x >= 16) {
                vec4 st = texture(Image, tileUV);
                theta = atan(st.y, abs(st.x) < 1e-5 ? 1e-5 : st.x);
                order = st.b;
                defect = st.a;
            } else {
                // Standalone fallback: two counter-rotating spiral phase defects + travelling weave
                vec2 tp = tileUV - 0.5;
                float a1 = atan(tp.y + 0.14 * sin(Time * 0.19), tp.x + 0.24 * cos(Time * 0.17) + 1e-5);
                float a2 = atan(tp.y - 0.16 * cos(Time * 0.15), tp.x - 0.22 * sin(Time * 0.21) + 1e-5);
                theta = a1 - a2 + Time * 0.65 + sin(tileUV.x * 12.0 - tileUV.y * 7.0);
                order = 0.5 + 0.4 * cos(a1 + a2);
                defect = sat(1.0 - order);
            }

            float pNorm = (theta + PI) / TAU;
            int sRow = int(clamp(tileUV.y * 31.0, 0.0, 31.0));
            int sAge = int(clamp(tileUV.x * 56.0, 0.0, 56.0));
            float sVal = soundTap(sRow, sAge);

            // Jacquard weave internal broadcast motif controlled by Mids + phase
            vec2 g = q / 0.405;
            float stripeFreq = mix(3.0, 6.0, sat(0.35 + 0.45 * Mids + 0.2 * sin(Time * 0.25)));
            float weaveA = 0.5 + 0.5 * sin(g.y * PI * stripeFreq + theta);
            float weaveB = 0.5 + 0.5 * cos(g.x * PI * 3.0 - theta * 0.5);
            float motif = mix(weaveA, weaveA * weaveB, smoothstep(0.35, 0.78, defect));

            vec3 base = signalPalette(pNorm, order);
            vec3 screen = mix(base * 0.24, base * 1.05, sat(0.34 + 0.52 * motif + 0.22 * sVal));
            // Phase-defect vortices glint softly in warm ivory/gold
            screen += toLight(vec3(1.0, 0.92, 0.72)) * defect * smoothstep(0.28, 0.06, length(g)) * (0.28 + 0.45 * sVal);

            // CRT scanline & subtle glass highlight
            float scan = 0.84 + 0.16 * sin(g.y * 28.0 * PI);
            screen *= scan * smoothstep(1.16, 0.76, max(abs(g.x), abs(g.y)));
            screen += toLight(vec3(0.85, 0.92, 1.0)) * smoothstep(0.55, 0.0, length(g - vec2(-0.4, 0.4))) * 0.08;

            col = mix(col, screen, smoothstep(0.012, -0.008, dGlass));
        }
    }

    col = col / (1.0 + 0.22 * col);
    color = vec4(clamp(toScreen(col), 0.0, 1.0), 1.0);
}
