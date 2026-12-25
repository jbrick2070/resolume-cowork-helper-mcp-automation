// Stateful Gray-Scott / Turing activator-inhibitor morphogen PDE
uniform sampler2D State;
uniform int Frame;
uniform float Regime;
uniform float Axis;
uniform float Relief;
uniform float Contours;
uniform float Ground;
uniform float Anisotropy;
uniform float Scale;
uniform float Speed;

out vec4 next;

void main() {
    if (Frame == 0) {
        vec2 p = (uv - 0.5) * vec2(1.7778, 1.0);
        float v = 0.0;
        // Embryonic imaginal disc seed rings & asymmetric polarity clusters
        float r = length(p);
        v = max(v, smoothstep(0.055, 0.015, abs(r - 0.18)));
        v = max(v, smoothstep(0.050, 0.012, abs(r - 0.36)) * smoothstep(0.25, 0.75, Regime));
        // Anterior-posterior midline organizer streak
        v = max(v, smoothstep(0.032, 0.008, abs(p.x)) * smoothstep(0.42, 0.15, abs(p.y)) * smoothstep(0.2, 0.8, Axis));
        // Distributed embryonic cell clusters across the sheet
        for (int i = 0; i < 12; ++i) {
            vec2 h = hash2(vec2(float(i) * 5.7 + 1.0, floor(Regime * 8.0) + 3.0));
            vec2 c = (h - 0.5) * vec2(1.45, 0.82);
            v = max(v, smoothstep(0.055, 0.012, length(p - c)));
        }
        float u = 1.0 - 0.5 * v;
        next = vec4(u, v * 0.55, 0.0, v * 0.55);
        return;
    }

    // Resolution-consistent physical diffusion stencil
    vec2 px = max(1.0 / Size, vec2(1.0 / 300.0, 1.0 / 168.75));
    px *= mix(1.25, 0.72, Scale);

    vec4 c  = texture(State, uv);
    vec4 n  = texture(State, uv + vec2(0.0,  px.y));
    vec4 s  = texture(State, uv + vec2(0.0, -px.y));
    vec4 e  = texture(State, uv + vec2( px.x, 0.0));
    vec4 w  = texture(State, uv + vec2(-px.x, 0.0));
    vec4 ne = texture(State, uv + vec2( px.x,  px.y));
    vec4 nw = texture(State, uv + vec2(-px.x,  px.y));
    vec4 se = texture(State, uv + vec2( px.x, -px.y));
    vec4 sw = texture(State, uv + vec2(-px.x, -px.y));

    // Anisotropic diffusion stretches mitotic spots into aligned parasegmental stripes
    float wx = 0.20 * (1.0 + 0.32 * Anisotropy);
    float wy = 0.20 * (1.0 - 0.32 * Anisotropy);
    vec2 lap = wx * (e.rg + w.rg) + wy * (n.rg + s.rg) + 0.05 * (ne.rg + nw.rg + se.rg + sw.rg) - c.rg;

    // Four canonical developmental Gray-Scott regimes strictly inside the Pearson (1993) pattern corridor
    float F, k;
    if (Regime < 0.333) {
        float t = Regime / 0.333;
        F = mix(0.026, 0.036, t);   // mitotic dividing spots -> branching coral primordia
        k = mix(0.0615, 0.0602, t);
    } else if (Regime < 0.667) {
        float t = (Regime - 0.333) / 0.334;
        F = mix(0.036, 0.042, t);   // coral -> crisp labyrinthine Hox stripes
        k = mix(0.0602, 0.0608, t);
    } else {
        float t = (Regime - 0.667) / 0.333;
        F = mix(0.042, 0.015, t);   // Hox stripes -> crisp oscillating target-ring segmentation waves
        k = mix(0.0608, 0.0485, t);
    }

    // Bounded AP/DV morphogen bias so F never crosses into uniform teal saturation
    vec2 p = (uv - 0.5) * vec2(1.7778, 1.0);
    float radialBias = cos(length(p) * 5.0 - T * 0.25) * 0.5 + 0.5;
    float axialBias = 0.5 + 0.5 * cos(p.x * 4.0);
    F += (mix(radialBias, axialBias, Axis) - 0.5) * 0.0022 * (0.35 + 0.65 * Axis);
    F += 0.0018 * Drive;

    float u = c.r;
    float v = c.g;
    float uvv = u * v * v;
    float nu = clamp(u + (0.2097 * lap.x - uvv + F * (1.0 - u)), 0.0, 1.0);
    float nv = clamp(v + (0.1050 * lap.y + uvv - (F + k) * v), 0.0, 1.0);

    // Subtle organizer pulse ONLY where space is nearly empty, never stamping a blob onto formed ridges
    vec2 org = vec2(0.34 * sin(T * 0.21), 0.22 * cos(T * 0.17));
    float orgPulse = exp(-dot(p - org, p - org) * 900.0) * smoothstep(0.12, 0.02, v) * (0.04 + 0.05 * Drive);
    nv = clamp(nv + orgPulse * u, 0.0, 1.0);

    float growth = clamp(abs(nv - v) * 48.0, 0.0, 1.0);
    float trail = mix(c.a, nv, 0.08);
    next = vec4(nu, nv, mix(c.b * 0.94, growth, 0.35), trail);
}
