// Stateful excitable caspase-3 apoptotic trigger-wave (Barkley/FHN) & hemolymph liquefaction PDE
uniform sampler2D State;
uniform int Frame;
uniform float Stage;
uniform float Tissue;
uniform float Swirl;
uniform float Front;
uniform float Ground;
uniform float Scale;
uniform float Heat;
uniform float Speed;

out vec4 next;

void main() {
    if (Frame == 0) {
        vec2 p = (uv - 0.5) * vec2(1.7778, 1.0);
        float E = 0.0;
        float R = 0.0;
        int nSeeds = int(mix(4.0, 9.0, Stage));
        for (int i = 0; i < 9; ++i) {
            if (i >= nSeeds) break;
            vec2 h = hash2(vec2(float(i) * 7.3 + 2.0, floor(Stage * 10.0) + 13.7));
            vec2 c = (h - 0.5) * vec2(1.42, 0.78);
            vec2 d = p - c;
            float r = length(d);
            // Seed broken wave arcs (creates both expanding rings and curling proteolytic spirals!)
            float ring = smoothstep(0.065, 0.02, abs(r - 0.08));
            float wake = smoothstep(0.08, 0.01, r);
            E = max(E, ring * smoothstep(-0.02, 0.03, d.x * cos(float(i)) + d.y * sin(float(i))));
            R = max(R, wake * 0.75);
        }
        next = vec4(E, R, R * 0.5, E);
        return;
    }

    vec2 px = max(1.0 / Size, vec2(1.0 / 320.0, 1.0 / 180.0));
    vec4 s  = texture(State, uv);
    vec4 n  = texture(State, uv + vec2(0.0,  px.y));
    vec4 so = texture(State, uv + vec2(0.0, -px.y));
    vec4 ea = texture(State, uv + vec2( px.x, 0.0));
    vec4 we = texture(State, uv + vec2(-px.x, 0.0));
    vec4 ne = texture(State, uv + vec2( px.x,  px.y));
    vec4 nw = texture(State, uv + vec2(-px.x,  px.y));
    vec4 se = texture(State, uv + vec2( px.x, -px.y));
    vec4 sw = texture(State, uv + vec2(-px.x, -px.y));

    vec4 lap = 0.2 * (n + so + ea + we) + 0.05 * (ne + nw + se + sw) - s;

    float E = s.r; // active caspase-3 apoptotic trigger wave (0..1)
    float R = s.g; // lysed / refractory tissue state (0 = intact larval tissue, 1 = liquefied cavity)
    float H = s.b; // curl-advected molten hemolymph nutrient soup

    // Organic curl advection (gentle on wave, strong on liquefied hemolymph H)
    vec2 flowVel = curl((uv - 0.5) * vec2(1.7778, 1.0) * mix(2.2, 4.4, Scale), T * 0.24);
    vec2 advUv = uv - flowVel * px * mix(0.45, 1.55, Swirl) * (0.75 + 0.55 * Drive);
    float H_adv = texture(State, advUv).b;
    float E_adv = mix(E, texture(State, advUv).r, 0.10 * Swirl);

    // Excitable Barkley/FHN apoptotic trigger-wave kinetics:
    // Ignites sharply when E > (R + b)/a; extinguishes cleanly once lysis R rises behind the front!
    float a = mix(0.76, 0.62, Stage);
    float b = mix(0.062, 0.032, Stage) - 0.008 * Drive;
    float thresh = (R + b) / a;
    float dE = 0.24 * lap.r + 0.42 * E_adv * (1.0 - E_adv) * (E_adv - thresh);
    float dR = mix(0.026, 0.017, Stage) * (E_adv - R) + 0.025 * lap.g;

    // Periodic pacemaker nucleation on freshly recovered tissue (R < 0.14) so fronts never cease
    float period = mix(110.0, 62.0, Stage);
    float cycle = floor(float(Frame) / period);
    float inPulse = smoothstep(10.0, 0.0, mod(float(Frame), period));
    vec2 seedPos = 0.14 + 0.72 * hash2(vec2(cycle * 5.3 + 1.7, floor(Stage * 10.0) + 7.0));
    vec2 sd = (uv - seedPos) * vec2(1.7778, 1.0);
    float reSeed = inPulse * smoothstep(0.055, 0.015, length(sd)) * smoothstep(0.22, 0.06, R) * 0.42;

    float nextE = clamp(E_adv + dE + reSeed, 0.0, 1.0);
    float nextR = clamp(R + dR, 0.0, 1.0);
    // Active proteolytic cleavage transfers lysed cytoplasm directly into swirling hemolymph H
    float lyse = nextE * (1.0 - nextR);
    float nextH = clamp(H_adv * mix(0.986, 0.994, Stage) + lyse * 0.22 + 0.04 * lap.b, 0.0, 1.0);
    float nextP = clamp(mix(s.a * 0.85, lyse * 2.4, 0.45), 0.0, 1.0);

    next = vec4(nextE, nextR, nextH, nextP);
}
