// name: Larval Wave
// params: Form=0.12 Segments=0.50 Wave=0.50 Shell=0.45 Tone=0.40 Scale=0.50 Speed=0.45
// memory: off

uniform float Form;
uniform float Segments;
uniform float Wave;
uniform float Shell;
uniform float Tone;
uniform float Scale;
uniform float Speed;

out vec4 fragColor;

float smin(float a, float b, float k) {
    float h = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}

void main() {
    float aspect = Size.x / Size.y;
    vec2 p = (uv - 0.5) * vec2(aspect, 1.0);
    float zoom = mix(1.35, 0.68, Scale);
    vec2 sp = p * zoom;

    vec3 c0 = vec3(0.0);
    vec3 c1 = mix(vec3(0.06, 0.42, 0.20), vec3(0.32, 0.40, 0.06), Tone);
    vec3 c2 = mix(vec3(0.28, 0.84, 0.34), vec3(0.76, 0.78, 0.16), Tone);
    vec3 c3 = mix(vec3(0.78, 0.96, 0.38), vec3(0.98, 0.82, 0.24), Tone);
    vec3 c4 = vec3(0.96, 1.00, 0.84);

    float px = 1.5 * zoom / Size.y;
    float lum = 0.0;
    float accent = 0.0;
    float rim = 0.0;

    float nSeg = floor(mix(5.0, 12.0, Segments));
    float amp = mix(0.18, 0.52, Wave) * (0.72 + 0.55 * Drive);

    // Weight four distinct biological figures cleanly by Form
    float w0 = 1.0 - smoothstep(0.16, 0.30, Form);
    float w1 = smoothstep(0.16, 0.30, Form) * (1.0 - smoothstep(0.45, 0.58, Form));
    float w2 = smoothstep(0.45, 0.58, Form) * (1.0 - smoothstep(0.72, 0.84, Form));
    float w3 = smoothstep(0.72, 0.84, Form);

    // 0: Segmental peristaltic dorsal heart & larval locomotion wave
    if (w0 > 0.005) {
        float spineY = 0.10 * sin(sp.x * 3.8 - T * 1.4) * (0.5 + 0.5 * Wave);
        vec2 q = vec2(sp.x, sp.y - spineY);
        float segFreq = nSeg * 2.1;
        float perist = 0.5 + 0.5 * sin(q.x * 5.2 - T * 2.4);
        float segRing = 0.5 + 0.5 * cos(q.x * segFreq - 0.6 * sin(q.x * 3.0 - T * 2.0));
        float bodyR = (0.14 + 0.08 * Shell) * (0.72 + 0.38 * perist * amp) * (0.82 + 0.18 * segRing);
        float endFade = smoothstep(0.92, 0.62, abs(q.x));
        bodyR *= endFade;

        float dTube = abs(q.y) - bodyR;
        float wall = smoothstep(0.022 + 0.012 * Shell, 0.0, abs(dTube));
        float band = smoothstep(0.0, -0.02, dTube) * pow(segRing, 3.0) * (0.45 + 0.55 * perist);
        // Internal hemolymph pulse beads moving forward inside dorsal vessel
        float beadX = fract((q.x + 1.0 - T * 0.32) * (nSeg * 0.45)) - 0.5;
        float bead = exp(-length(vec2(beadX * 0.35, q.y)) * (26.0 - 8.0 * Drive)) * smoothstep(0.01, -0.02, dTube);
        float core = exp(-abs(q.y) * (18.0 - 5.0 * Drive)) * endFade * (0.28 + 0.55 * perist);

        lum += w0 * (wall * 0.95 + band * 0.58 + core * 0.52);
        accent += w0 * (bead * 1.1 + wall * perist * 0.5);
        rim += w0 * exp(-max(dTube, 0.0) * 28.0) * (0.22 + 0.35 * Drive) * endFade;
    }

    // 1: Lateral spiracle respiratory valves with feathery atrial filter combs (3-neighbor seamless loop)
    if (w1 > 0.005) {
        float count = max(3.0, floor(nSeg * 0.65));
        float span = 1.38;
        float spacing = span / count;
        float baseIdx = floor((sp.x + span * 0.5) / spacing);
        for (int off = -1; off <= 1; ++off) {
            float idx = baseIdx + float(off);
            if (idx < 0.0 || idx > count - 1.0) continue;
            float cx = -span * 0.5 + (idx + 0.5) * spacing;
            float cy = 0.08 * sin(idx * 1.4 + T * 0.7);
            vec2 rel = sp - vec2(cx, cy);

            // Rhythmic metachronal opening wave across spiracles
            float openPhase = 0.5 + 0.5 * sin(T * 1.8 - idx * 0.85);
            float aperture = mix(0.018, 0.068, openPhase * (0.45 + 0.55 * Drive));
            vec2 ell = rel * vec2(1.0, 0.68);
            float rEll = length(ell);
            float outerR = spacing * mix(0.30, 0.40, Shell);
            aperture = min(aperture, 0.88 * outerR);   // never past the rim: the comb between them would flood the screen

            float peritreme = smoothstep(0.016, 0.003, abs(rEll - outerR));
            float valve = smoothstep(0.012, 0.002, abs(rEll - aperture));
            float ang = atan(rel.y, rel.x);
            float comb = (0.5 + 0.5 * cos(ang * 18.0 + sin(T + idx))) * smoothstep(outerR, aperture, rEll) * smoothstep(aperture * 0.8, aperture * 1.25, rEll);
            float exh = fract(T * 0.35 - idx * 0.14);
            float breathRing = smoothstep(0.014, 0.0, abs(rEll - (outerR + exh * 0.16))) * (1.0 - exh) * (0.35 + 0.65 * Drive);

            lum += w1 * (peritreme * 0.92 + comb * 0.48 + valve * 0.75);
            accent += w1 * (breathRing * 0.95 + exp(-rEll * 22.0) * openPhase * (0.5 + 0.5 * Drive));
            rim += w1 * exp(-abs(rEll - outerR) * 26.0) * 0.28;
        }
    }

    // 2: Sequestered milkweed cardenolide vesicles & lipid fat-body globules
    if (w2 > 0.005) {
        float dField = 10.0;
        float innerCore = 0.0;
        int nVes = int(mix(6.0, 12.0, Segments));
        for (int i = 0; i < 12; ++i) {
            if (i >= nVes) break;
            float fi = float(i);
            vec2 h = hash2(vec2(fi + 3.0, 11.0));
            vec2 pos = vec2(
                0.58 * sin(T * (0.28 + 0.18 * h.x) + fi * 2.1),
                0.34 * cos(T * (0.24 + 0.16 * h.y) + fi * 1.7)
            );
            pos += 0.08 * curl(pos * 2.2, T * 0.3);
            float rad = mix(0.055, 0.115, h.x) * (0.75 + 0.35 * Shell) * (0.85 + 0.32 * Drive);
            float di = length(sp - pos) - rad;
            dField = smin(dField, di, 0.075);
            innerCore += exp(-length(sp - pos) * (16.0 / max(rad, 0.04))) * 0.32;
        }
        float mem = smoothstep(0.016, 0.002, abs(dField));
        float fill = smoothstep(0.005, -0.06, dField) * (0.28 + 0.25 * flow(sp * 5.0, T * 0.5));
        lum += w2 * (mem * 0.95 + fill * 0.52);
        accent += w2 * (clamp(innerCore, 0.0, 1.0) * (0.65 + 0.45 * Drive) + mem * 0.4);
        rim += w2 * exp(-max(dField, 0.0) * 24.0) * (0.25 + 0.35 * Drive);
    }

    // 3: Prothoracic gland 20-hydroxyecdysone hormone waves triggering pupation
    if (w3 > 0.005) {
        vec2 gL = sp - vec2(-0.28, 0.0);
        vec2 gR = sp - vec2( 0.28, 0.0);
        float rL = length(gL), rR = length(gR);
        float dMin = min(rL, rR);
        float gland = smoothstep(0.068, 0.036, dMin);
        float glandRing = smoothstep(0.014, 0.002, abs(dMin - (0.075 + 0.022 * Drive)));

        // Crisp concentric traveling endocrine concentration rings interfering across the thorax
        float freq = mix(22.0, 38.0, Segments);
        float phL = fract(rL * freq * 0.16 - T * (0.35 + 0.35 * Wave));
        float phR = fract(rR * freq * 0.16 - T * (0.35 + 0.35 * Wave));
        float ringL = smoothstep(0.18, 0.02, abs(phL - 0.5)) * exp(-rL * 1.15);
        float ringR = smoothstep(0.18, 0.02, abs(phR - 0.5)) * exp(-rR * 1.15);
        float rings = clamp((ringL + ringR) * (0.72 + 0.55 * Drive), 0.0, 1.2);
        float interf = ringL * ringR * 2.2;

        lum += w3 * (rings * 0.88 + glandRing * 0.95 + gland * 0.55);
        accent += w3 * (gland * (0.65 + 0.50 * Drive) + interf * (0.75 + 0.55 * Drive));
        rim += w3 * (exp(-rL * 5.5) + exp(-rR * 5.5)) * (0.22 + 0.32 * Drive);
    }

    float total = clamp(lum + rim * 0.55, 0.0, 1.0);
    vec3 col = ramp(total, c0, c1, c2, c3, c4) * smoothstep(0.01, 0.14, total);
    col += mix(c3, c4, 0.65) * clamp(accent, 0.0, 1.0) * 0.72;

    fragColor = opaque(col);
}
