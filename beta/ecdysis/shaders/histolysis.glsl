// name: Caspase Front
// params: Stage=0.45 Tissue=0.35 Swirl=0.50 Front=0.60 Ground=0.60 Scale=0.45 Heat=0.50 Speed=0.50
// memory: half
// steps: 3

uniform sampler2D State;
uniform float Stage;
uniform float Tissue;
uniform float Swirl;
uniform float Front;
uniform float Ground;
uniform float Scale;
uniform float Heat;
uniform float Speed;

out vec4 fragColor;

float voronoiEdge(vec2 p) {
    vec2 n = floor(p);
    vec2 f = fract(p);
    float d1 = 8.0, d2 = 8.0;
    for (int j = -1; j <= 1; ++j) {
        for (int i = -1; i <= 1; ++i) {
            vec2 g = vec2(float(i), float(j));
            vec2 h = hash2(n + g);
            vec2 r = g + 0.15 + 0.7 * h - f;
            float d = dot(r, r);
            if (d < d1) { d2 = d1; d1 = d; }
            else if (d < d2) { d2 = d; }
        }
    }
    return sqrt(d2) - sqrt(d1);
}

// High-resolution larval tissue anatomy: striated sarcomeres -> fat-body cells -> midgut villi
float tissueAnatomy(vec2 p, float tissue, float t) {
    vec2 wp = p + 0.045 * curl(p * 2.0, t * 0.09);
    float bundle = 0.5 + 0.5 * cos(wp.y * 24.0 + 1.4 * flow(wp * 2.4, 0.2));
    float zdisc  = 0.5 + 0.5 * sin(wp.x * 84.0 + 3.0 * flow(wp * 3.0, 0.4));
    float muscle = clamp(0.18 + 0.54 * smoothstep(0.22, 0.85, bundle) + 0.26 * zdisc * bundle, 0.0, 1.0);

    float ve = voronoiEdge(wp * 6.5);
    float fat = clamp(smoothstep(0.03, 0.17, ve) * 0.80 + 0.22 * smoothstep(0.05, 0.0, ve), 0.0, 1.0);

    float villi = clamp(0.35 + 0.62 * fbm(wp * 5.0, t * 0.12, 3.0, 0.5), 0.0, 1.0);

    return tissue < 0.5
        ? mix(muscle, fat, smoothstep(0.05, 0.48, tissue))
        : mix(fat, villi, smoothstep(0.52, 0.95, tissue));
}

void main() {
    vec2 px = max(1.0 / Size, vec2(1.0 / 480.0, 1.0 / 270.0));
    vec4 s = texture(State, uv);
    float E = s.r; // active caspase-3 trigger wave
    float R = s.g; // lysed cavity state (1 = liquefied, 0 = intact tissue)
    float H = s.b; // swirling hemolymph soup
    float P = s.a; // peak proteolytic cleavage rim

    vec2 p = (uv - 0.5) * vec2(Size.x / Size.y, 1.0) * mix(1.4, 0.68, Scale);
    float tBase = tissueAnatomy(p, Tissue, T);
    float tR = tissueAnatomy(p + vec2(0.008, 0.0), Tissue, T);
    float tU = tissueAnatomy(p + vec2(0.0, 0.008), Tissue, T);
    // Complete dissolution fade at very high Stage (>0.82): larval walls melt into swirling hemolymph soup!
    float meltAll = smoothstep(0.80, 0.97, Stage);
    float intact = clamp((1.0 - smoothstep(0.18, 0.68, R)) * (1.0 - 0.82 * meltAll), 0.0, 1.0);
    float M = tBase * intact;

    float hR = texture(State, uv + vec2(px.x, 0.0)).b;
    float hU = texture(State, uv + vec2(0.0, px.y)).b;
    float litM = shade(vec2(tR - tBase, tU - tBase) * 26.0, 0.65, 0.85 + 0.2 * sin(T * 0.14));
    float litH = shade(vec2(hR - H, hU - H) * 18.0, 0.55, 2.25 + 0.2 * cos(T * 0.16));

    // Floating apoptotic vesicles & phagocytic hemocytes inside lysed hemolymph voids
    vec2 adv = p + 0.16 * curl(p * 2.4, T * 0.28);
    float vesF = fbm(adv * 11.0, T * 0.45, 3.0, 0.5);
    float vesicles = smoothstep(0.42, 0.78, vesF) * smoothstep(0.16, 0.62, R + H * 0.5 + meltAll * 0.45);
    vesicles *= (0.40 + 0.60 * Stage) * (0.60 + 0.80 * Drive);

    // Razor-sharp incandescent caspase-3 apoptotic trigger-wave front (rich vermilion-amber core, crisp ivory lip)
    float frontEdge = smoothstep(mix(0.22, 0.48, Front), 0.88, E);
    float activeLip = clamp(P * 0.78 + frontEdge * (0.50 + 0.45 * intact), 0.0, 1.2);
    float fire = clamp(activeLip * (0.65 + 0.65 * Drive), 0.0, 1.25);

    // Deck 2 Palette: Deep Obsidian-Umber -> Dark Crimson-Rust -> Vermilion -> Molten Amber -> Apoptotic Ivory
    vec3 c0 = vec3(0.020, 0.004, 0.003);
    vec3 c1 = mix(vec3(0.26, 0.038, 0.018), vec3(0.35, 0.065, 0.015), Heat);
    vec3 c2 = mix(vec3(0.80, 0.20, 0.035),  vec3(0.92, 0.32, 0.045), Heat);
    vec3 c3 = mix(vec3(0.99, 0.58, 0.10),   vec3(1.00, 0.76, 0.18), Heat);
    vec3 c4 = vec3(1.00, 0.96, 0.80);

    // Sculpted intact larval tissue (high dark-crevice contrast, flash-safe baseline)
    float tVal = clamp(pow(M, 1.25) * (0.34 + 0.36 * litM), 0.0, 0.76);
    vec3 tissueCol = ramp(tVal, c0, c1, c2, c3, c4) * smoothstep(0.08, 0.30, M);

    // Swirling hemolymph soup inside dark lysed cavities (rich fluid eddies at high Stage)
    float swirlEddy = 0.5 + 0.5 * fbm(adv * 4.5, T * 0.28, 3.0, 0.35);
    float hVal = clamp((H * 0.85 + meltAll * swirlEddy * 0.55) * (0.42 + 0.38 * litH) * (0.55 + 0.45 * Stage), 0.0, 0.85);
    vec3 soupCol = ramp(hVal, c0, c1, c2, c3, c4) * smoothstep(0.08, 0.36, H + meltAll * swirlEddy * 0.4);

    // Blazing proteolytic cleavage front (vermilion edge -> molten amber -> narrow ivory highlight)
    vec3 frontCol = ramp(clamp(0.25 + 0.65 * fire, 0.0, 1.0), c0, c1, c2, c3, c4);

    vec3 col;
    if (Ground <= 0.05) {
        // Pure-black BODY/FIGURE mode differentiated cleanly by Tissue!
        float edgeLip = smoothstep(0.10, 0.55, abs(E - 0.55) < 0.26 ? P : 0.0) + pow(clamp(fire, 0.0, 1.0), 1.4) * 0.85;
        if (Tissue < 0.30) {
            // Rupturing muscle fiber striations + focal vermilion cleavage arcs
            float fiber = smoothstep(0.55, 0.88, tBase) * smoothstep(0.15, 0.65, E + R * 0.5);
            col = c2 * fiber * 0.85 + frontCol * clamp(edgeLip * 0.78, 0.0, 1.0) + c4 * pow(clamp(fire, 0.0, 1.0), 3.2) * 0.55;
        } else if (Tissue < 0.70) {
            // Hollow blazing proteolytic rings & bright cell-wall fracture filaments
            float thinRing = smoothstep(0.18, 0.55, E) * smoothstep(0.92, 0.45, E) * 1.4;
            col = mix(c2, c3, clamp(thinRing, 0.0, 1.0)) * clamp(thinRing + vesicles * 0.65, 0.0, 1.0)
                + c4 * pow(clamp(thinRing * fire, 0.0, 1.0), 2.4) * 0.65;
        } else {
            // Swirling translucent amber hemolymph ribbons & phagocytic hemocyte clusters
            float ribbons = pow(swirlEddy, 2.2) * smoothstep(0.15, 0.60, H + R * 0.4);
            col = ramp(clamp(0.35 + 0.60 * ribbons, 0.0, 1.0), c0, c1, c2, c3, c4) * (ribbons * 0.95)
                + c3 * vesicles * 0.85 + frontCol * clamp(fire * 0.45, 0.0, 0.75);
        }
    } else {
        vec3 cavityBg = c0 + soupCol * 0.90;
        vec3 base = mix(cavityBg, tissueCol * mix(0.75, 1.08, Ground), intact);
        col = base + c3 * vesicles * 0.58;
        col = mix(col, frontCol, clamp(activeLip * 0.88, 0.0, 1.0));
        col += c4 * pow(clamp(fire * 0.80, 0.0, 1.0), 2.8) * (0.28 + 0.58 * Drive);
    }

    fragColor = opaque(col);
}
