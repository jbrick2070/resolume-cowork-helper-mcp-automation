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

const float TAU = 6.28318530718;

int soundHead() {
    return int(SoundNow < 1.0 ? floor(64.0 * fract(SoundNow)) : mod(floor(SoundNow), 64.0));
}
float soundTap(int row, int age) {
    int x = ((soundHead() - age) % 64 + 64) % 64;
    return clamp(texelFetch(Sound, ivec2(x, clamp(row, 0, 31)), 0).r, 0.0, 1.0);
}
float hash21(vec2 p) {
    uvec2 q = uvec2(ivec2(floor(p * 64.0))) * uvec2(1597334677u, 3812015801u);
    uint n = (q.x ^ q.y) * 2246822519u;
    return float(n ^ (n >> 13)) / 4294967295.0;
}

void main() {
    vec2 px = 1.0 / max(Size, vec2(1.0));
    vec4 c = texture(Last, uv);

    // Initialize random phase field with two gentle seeded spiral cores
    if (Time < 0.05 || dot(c.rg, c.rg) < 0.05) {
        vec2 p = uv - 0.5;
        float a1 = atan(p.y + 0.14, p.x + 0.24 + 1e-5);
        float a2 = atan(p.y - 0.16, p.x - 0.22 + 1e-5);
        float th = a1 - a2 + 4.0 * hash21(uv) * 0.25;
        color = vec4(cos(th), sin(th), 0.5, 0.0);
        return;
    }

    vec2 z = normalize(c.rg + vec2(1e-5, 0.0));
    float theta = atan(z.y, abs(z.x) < 1e-5 ? 1e-5 : z.x);

    // Gather 4 cardinal + 4 diagonal neighbor phases (toroidal wrap)
    vec2 n = texture(Last, uv + vec2(0.0, px.y)).rg;
    vec2 s = texture(Last, uv - vec2(0.0, px.y)).rg;
    vec2 e = texture(Last, uv + vec2(px.x, 0.0)).rg;
    vec2 w = texture(Last, uv - vec2(px.x, 0.0)).rg;
    vec2 meanVec = (n + s + e + w) * 0.25;
    float order = clamp(length(meanVec), 0.0, 1.0);
    float psi = atan(meanVec.y, abs(meanVec.x) < 1e-5 ? 1e-5 : meanVec.x);

    // Natural frequency slight spatial drift + strong coherent coupling K for sweeping waves
    float omega = 0.012 + 0.008 * (hash21(uv) - 0.5) + 0.010 * sin(uv.x * 6.28 + Time * 0.12);
    float K = 0.42 + 0.22 * (0.5 + 0.5 * sin(Time * 0.16)) + 0.12 * Bass;

    // Audio kicks inject pitch-addressed phase impulses along rows/columns
    int row = int(clamp(uv.y * 31.0, 0.0, 31.0));
    int age = int(clamp(uv.x * 56.0, 0.0, 56.0));
    float sKick = soundTap(row, age);
    float edgeRebel = smoothstep(0.36, 0.49, max(abs(uv.x - 0.5), abs(uv.y - 0.5))) * Highs * 0.04;

    float dTheta = omega + K * order * sin(psi - theta) + 0.022 * sKick * sin(uv.x * 8.0 - uv.y * 6.0) + edgeRebel;
    float nTheta = theta + dTheta;
    float defect = clamp(1.0 - order, 0.0, 1.0);

    color = vec4(cos(nTheta), sin(nTheta), order, mix(c.a * 0.94, defect, 0.35));
}
