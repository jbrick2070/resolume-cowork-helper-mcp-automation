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
float soundSmooth(float pitch, float age) {
    int r0 = clamp(int(floor(pitch)), 0, 31);
    int r1 = min(r0 + 1, 31);
    int a = int(clamp(age, 0.0, 58.0));
    float s0 = 0.25 * (soundTap(r0, a) + soundTap(r0, a + 1) + soundTap(r0, a + 2) + soundTap(r0, a + 3));
    float s1 = 0.25 * (soundTap(r1, a) + soundTap(r1, a + 1) + soundTap(r1, a + 2) + soundTap(r1, a + 3));
    return mix(s0, s1, fract(pitch));
}
float sdRoundBox(vec2 p, vec2 b, float r) {
    vec2 d = abs(p) - b + r;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r;
}

// Traditional Korean Dancheong mineral pigment chord
vec3 dancheong(float x) {
    vec3 jade = toLight(vec3(0.16, 0.62, 0.50));
    vec3 verm = toLight(vec3(0.86, 0.24, 0.16));
    vec3 gold = toLight(vec3(0.95, 0.72, 0.24));
    vec3 cobalt = toLight(vec3(0.16, 0.36, 0.78));
    float t = fract(x) * 4.0;
    if (t < 1.0) return mix(jade, verm, t);
    if (t < 2.0) return mix(verm, gold, t - 1.0);
    if (t < 3.0) return mix(gold, cobalt, t - 2.0);
    return mix(cobalt, jade, t - 3.0);
}

void main() {
    float aspect = Size.x / max(Size.y, 1.0);
    vec2 p = (uv - 0.5) * vec2(aspect, 1.0);

    // Subtle slow architectural sway looking straight up the cylindrical shaft
    vec2 center = vec2(0.018 * sin(Time * 0.19), 0.014 * cos(Time * 0.15));
    vec2 q = p - center;
    float r = max(length(q), 1e-4);
    float theta = atan(q.y, abs(q.x) < 1e-5 ? 1e-5 : q.x); // [-PI, PI]
    float az = (theta + PI) / TAU; // [0, 1]

    // Inverse cylindrical depth: r = 0 is infinite zenith oculus, outer r is lower rings
    float oculusR = 0.095;
    float depth = 1.0 / max(r, 0.055);
    float zTower = depth * 0.92; // rises toward zenith as r shrinks

    vec3 steel = toLight(vec3(0.048, 0.052, 0.064));
    vec3 oculusSky = mix(toLight(vec3(0.12, 0.24, 0.42)), toLight(vec3(0.94, 0.88, 0.72)),
                         smoothstep(oculusR * 1.1, 0.0, r));
    vec3 col = oculusSky;

    if (r > oculusR) {
        // Stepped pagoda rings (14 visible tiers tapering cleanly upward)
        float ringCoord = (log(max(r / oculusR, 1.001)) * 4.4);
        float tierIdx = floor(ringCoord);
        float tierV = fract(ringCoord); // 0..1 inside ring height

        // Columns per ring increase gently with lower wider tiers
        float cols = 20.0 + 4.0 * clamp(floor(tierIdx * 0.5), 0.0, 3.0);
        float colCoord = (az + 0.016 * Time * (mod(tierIdx, 2.0) < 0.5 ? 1.0 : -1.0)) * cols;
        float colIdx = floor(colCoord);
        float colU = fract(colCoord);

        vec2 cell = vec2(colU - 0.5, tierV - 0.5);
        float dBezel = sdRoundBox(cell, vec2(0.41, 0.36), 0.07);
        float inScreen = smoothstep(0.03, -0.02, dBezel);

        // Dark riveted steel gallery catwalk between rings
        float catwalk = smoothstep(0.11, 0.04, min(tierV, 1.0 - tierV));
        float strut = smoothstep(0.08, 0.02, min(colU, 1.0 - colU));
        vec3 frameCol = steel * (0.72 + 0.4 * smoothstep(0.0, 0.35, min(tierV, 1.0 - tierV)));
        frameCol += toLight(vec3(0.28, 0.30, 0.36)) * (catwalk * 0.22 + strut * 0.14);

        // 2D Spectrogram mapping: elevation (tier) -> pitch row, azimuth -> Sound history age
        float pitchRow = sat(1.0 - tierIdx / 10.0) * 31.0;
        float ageCol = (1.0 - abs(2.0 * fract(az) - 1.0)) * 58.0;   // round both sides, so that the ring closes
        float sVal = soundSmooth(pitchRow, ageCol);

        // Ascending & descending helical phase canons
        float helixA = 0.5 + 0.5 * sin(az * TAU * 2.0 + tierIdx * 0.65 - Time * 0.85);
        float helixB = 0.5 + 0.5 * cos(az * TAU * 3.0 - tierIdx * 0.52 + Time * 0.62);
        float canon = mix(helixA, helixB, 0.5 + 0.5 * sin(Time * 0.18 + Mids * 0.6));

        vec3 baseTint = dancheong(tierIdx * 0.14 + az + Time * 0.03 + 0.08 * Mids);

        // Distinct geometric mini-broadcast program inside each CRT window
        float mode = mod(tierIdx + colIdx, 4.0);
        float motif = 0.0;
        if (mode < 1.0) {
            motif = smoothstep(0.12, 0.02, abs(cell.y - 0.12 * sin(cell.x * 9.0 + Time * 1.8)));
        } else if (mode < 2.0) {
            motif = smoothstep(0.24, 0.16, length(cell * vec2(1.0, 1.15)));
        } else if (mode < 3.0) {
            motif = smoothstep(0.15, 0.04, abs(fract(cell.y * 4.0 + Time * 0.4) - 0.5));
        } else {
            motif = smoothstep(0.08, 0.01, abs(abs(cell.x) - abs(cell.y) * 1.1));
        }

        // CRT phosphor scanlines + soft tube curvature vignette
        float scan = 0.82 + 0.18 * sin(cell.y * 28.0 * PI);
        float tubeV = smoothstep(0.55, 0.25, max(abs(cell.x), abs(cell.y)));
        vec3 winCol = mix(baseTint * 0.24, baseTint * 0.96, sat(0.28 + 0.50 * canon + 0.22 * sVal));
        winCol += toLight(vec3(0.98, 0.94, 0.82)) * motif * (0.30 + 0.24 * sVal);
        winCol *= scan * tubeV;

        // Atmospheric depth fade into the glowing zenith oculus
        float fog = exp(-max(0.0, (0.34 - r) * 5.2));
        vec3 towerCol = mix(frameCol, winCol, inScreen);
        towerCol = mix(oculusSky * 0.82, towerCol, smoothstep(oculusR, oculusR + 0.16, r));
        // Bass softly warms lower steel gallery rim
        towerCol += toLight(vec3(0.96, 0.54, 0.20)) * catwalk * 0.12 * (0.4 + 0.6 * Bass * 0.55) * smoothstep(0.25, 0.65, r);

        col = towerCol;
    } else {
        // Oculus ring framing + delicate radial skylight spokes
        float spoke = smoothstep(0.04, 0.0, abs(sin(theta * 6.0))) * smoothstep(0.02, oculusR, r);
        col += toLight(vec3(0.18, 0.22, 0.30)) * spoke * 0.35;
        col += toLight(vec3(0.96, 0.88, 0.70)) * exp(-dot((r - oculusR) / 0.014,(r - oculusR) / 0.014)) * (0.45 + 0.35 * Highs * 0.5);
    }

    // Fine steel oculus collar
    float collar = smoothstep(0.010, 0.002, abs(r - oculusR));
    col = mix(col, steel * 1.4, collar);

    col = col / (1.0 + 0.24 * col);
    color = vec4(clamp(toScreen(col), 0.0, 1.0), 1.0);
}
