// name: Wing Venation
// params: Layout=0.45 Unfurl=0.60 Branches=0.60 Pulse=0.65 Ground=0.60 Gold=0.55 Scale=0.45 Speed=0.45
// memory: half
// steps: 3

uniform sampler2D State;
uniform float Layout;
uniform float Unfurl;
uniform float Branches;
uniform float Pulse;
uniform float Ground;
uniform float Gold;
uniform float Scale;
uniform float Speed;

out vec4 fragColor;

// A fresh wing is a wet wad: short, its fan pressed together, every pleat on edge, hanging from the hinge. Unfurl opens it.
// Takes a point seen from the hinge and gives the same point of the open wing. pleat runs 0 to 1 across each fold.
vec2 unfold(vec2 q, float hang, float rest, out float pleat, out float shut) {
    shut = 1.0 - smoothstep(0.0, 1.0, Unfurl);
    float r = length(q);
    float a = clamp((atan(q.y, q.x) - mix(rest, hang, shut)) / mix(1.0, 0.50, shut), -3.0, 3.0);
    float open = r / mix(1.0, 0.80, shut);
    // Creases run from hinge to margin and wander a little; across them the wing is squeezed like a paper fan
    float wander = 0.30 * sin(open * 9.0 + 1.3) + 0.22 * sin(open * 17.0 + a * 2.0);
    float fold = a * 3.4 + 0.25 + shut * wander;
    pleat = abs(fract(fold) - 0.5) * 2.0;
    // Kinks: the pressed wing also buckles along its length, so the veins run in zigzag
    float kink = abs(fract(open * 5.0 + 0.35 * sin(a * 6.0)) - 0.5) * 2.0;
    a += shut * (0.16 * (kink - 0.5) + 0.10 * (pleat - 0.5));
    open *= 1.0 + shut * 0.20 * (pleat - 0.5);
    return open * vec2(cos(a + rest), sin(a + rest));
}

void main() {
    vec2 px = max(1.0 / Size, vec2(1.0 / 480.0, 1.0 / 270.0));
    vec4 s = texture(State, uv);
    float P = s.r;     // hydraulic hemolymph pressure bolus
    float I = s.g;     // membrane inflation state
    float S = s.b;     // bursicon sclerotization wave
    float vein = s.a;  // hollow branching wing vein skeleton

    // Crumpled pupal membrane pleats relax smoothly as hydraulic inflation I rises!
    vec2 p = (uv - 0.5) * vec2(Size.x / Size.y, 1.0) * mix(1.32, 0.72, Scale);
    float crumple = clamp((1.0 - Unfurl * 0.65) * (1.0 - I * 0.55), 0.08, 1.0);
    float pleat = fbm(p * 7.5, T * 0.14, 3.0, 0.5);
    float microVein = pow(max(0.0, fbm(p * 13.0, T * 0.08, 3.0, 0.5)), 2.0) * smoothstep(0.12, 0.45, I);

    float iR = texture(State, uv + vec2(px.x, 0.0)).g + 0.6 * texture(State, uv + vec2(px.x, 0.0)).a;
    float iU = texture(State, uv + vec2(0.0, px.y)).g + 0.6 * texture(State, uv + vec2(0.0, px.y)).a;
    vec2 slope = vec2(iR - (I + 0.6 * vein), iU - (I + 0.6 * vein)) * 18.0
               + vec2(cos(p.x * 16.0 + pleat * 5.0), sin(p.y * 16.0 + pleat * 5.0)) * crumple * 0.45;
    float lit = shade(slope, 0.55, 0.8 + 0.25 * sin(T * 0.15));

    // Deck 5 Palette: High-Altitude Twilight Cobalt -> Dawn Sky Azure -> Translucent Amber-Gold -> Sclerotized Ivory
    vec3 sky0 = vec3(0.018, 0.042, 0.115);
    vec3 sky1 = vec3(0.075, 0.20,  0.46);
    vec3 sky2 = vec3(0.22,  0.48,  0.76);
    vec3 gold0 = vec3(0.42, 0.30, 0.12);
    vec3 gold1 = mix(vec3(0.84, 0.68, 0.26), vec3(0.98, 0.72, 0.18), Gold);
    vec3 gold2 = mix(vec3(0.98, 0.90, 0.62), vec3(1.00, 0.88, 0.44), Gold);
    vec3 ivory = vec3(1.00, 0.98, 0.90);

    // Folded, one side of every pleat lies in the shade and the crease catches the light
    float pleat2 = 0.0, shut = 0.0;
    if (Layout < 0.34) unfold(p - vec2(-0.82, -0.10), -0.28, 0.07, pleat2, shut);
    else if (Layout < 0.67) unfold(vec2(abs(p.x), p.y) - vec2(0.045, 0.02), -0.85, -0.10, pleat2, shut);

    // Translucent sunlit wing membrane panels glowing warm gold as pressure P & sclerotization S fill them
    float wingMask = smoothstep(0.10, 0.30, I * (1.0 + 2.0 * shut) + vein * 0.65);
    float backlit = clamp(I * (0.45 + 0.40 * lit) + S * (0.45 + 0.45 * Drive) + P * (0.45 + 0.55 * Drive) + microVein * 0.25, 0.0, 1.0);
    vec3 panelCol = ramp(backlit, sky0, sky1, gold0, gold1, gold2);
    // Warm sunlit rim sheen along inflating membrane cells
    panelCol += gold2 * (S * 0.28 + microVein * 0.18) * (0.5 + 0.75 * Drive) * wingMask;

    vec3 wad = ramp(pleat2, gold0 * 0.4, gold0 * 0.7, gold0, gold1, gold2);
    panelCol = mix(panelCol, wad * (0.55 + 0.6 * lit), 0.85 * shut) + ivory * smoothstep(0.90, 1.0, pleat2) * 0.35 * shut;

    // Hollow veins pulse with bright molten hemolymph bolus travelling hinge -> tip
    float veinEnergy = clamp(0.32 + 0.75 * P + 0.35 * S + 0.45 * Drive * (0.4 + 0.6 * P), 0.0, 1.25);
    vec3 veinCol = ramp(clamp(veinEnergy, 0.0, 1.0), sky1, gold0, gold1, gold2, ivory) * (0.85 + 0.40 * lit);
    float veinHalo = smoothstep(0.10, 0.85, P) * (0.35 + 0.65 * Drive) * wingMask;

    // High-altitude twilight sky backdrop (calm, flash-safe, deep cobalt-azure)
    float skyGrad = clamp(0.16 + 0.50 * (1.0 - uv.y) + 0.14 * flow(p * 1.6, T * 0.10), 0.0, 1.0);
    vec3 bgCol = ramp(skyGrad, sky0, sky1, sky2, vec3(0.55, 0.76, 0.92), ivory) * 0.58 * Ground;

    vec3 col;
    if (Ground <= 0.05) {
        // Pure-black BODY mode: glowing golden-ivory curved wing-vein skeleton + backlit pressure pulses
        float fig = clamp(vein * (0.75 + 0.55 * P) + veinHalo * 0.45 + microVein * 0.45 + smoothstep(0.86, 1.0, pleat2) * 0.5 * shut * wingMask, 0.0, 1.0);
        col = mix(gold1, ivory, clamp(vein * 0.55 + P * 0.65, 0.0, 1.0)) * fig;
        col += ivory * vein * pow(clamp(P + 0.35 * Drive, 0.0, 1.0), 1.7) * 0.65;
    } else {
        col = mix(bgCol, panelCol, wingMask * 0.94);
        col = mix(col, veinCol, clamp(vein * 0.95, 0.0, 1.0));
        col += gold2 * veinHalo * 0.32;
    }

    fragColor = opaque(col);
}
