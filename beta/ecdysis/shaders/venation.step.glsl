// Stateful hydraulic hemolymph wing-vein inflation & bursicon sclerotization PDE
uniform sampler2D State;
uniform int Frame;
uniform float Layout;
uniform float Unfurl;
uniform float Branches;
uniform float Pulse;
uniform float Ground;
uniform float Gold;
uniform float Scale;
uniform float Speed;

out vec4 next;

// Curved quadratic Bezier-like segment distance with natural biological taper from rA to rB
float sdCurvedVein(vec2 p, vec2 a, vec2 b, float bow, float rA, float rB) {
    vec2 ba = b - a;
    float len2 = max(dot(ba, ba), 1e-5);
    float len = sqrt(len2);
    vec2 dir = ba / len;
    vec2 perp = vec2(-dir.y, dir.x);
    vec2 pa = p - a;
    float t = clamp(dot(pa, dir) / len, 0.0, 1.0);
    // Smooth organic parabolic arch along vein
    vec2 pt = a + ba * t + perp * (bow * 4.0 * t * (1.0 - t));
    float rad = mix(rA, rB, t);
    return length(p - pt) - rad;
}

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

// Authentic curved lepidopteran wing venation skeleton: returns vec4(veinMask, wingMask, rootMask, veinArclen)
vec4 wingAnatomy(vec2 u, float layMode, float branches, float scale) {
    vec2 p = (u - 0.5) * vec2(1.7778, 1.0) * mix(1.32, 0.72, scale);
    float dVein = 1e5;
    float inWing = 0.0;
    float root = 0.0;
    float arcDist = 0.0;
    int nFan = int(mix(5.0, 8.0, branches));
    float pleat = 0.0, shut = 0.0;

    if (layMode < 0.34) {
        // Swept forewing + upper hindwing contour radiating organically from left thoracic hinge
        vec2 hinge = vec2(-0.82, -0.10);
        vec2 q = unfold(p - hinge, -0.28, 0.07, pleat, shut);
        p = hinge + q;
        float r = length(q);
        float a = atan(q.y, q.x);
        // Sculpted curved lepidopteran forewing silhouette with gently scalloped termen
        float scallop = 0.022 * sin(a * 22.0);
        float maxR = 1.48 * (0.58 + 0.42 * cos((a - 0.18) * 1.65)) + scallop;
        inWing = smoothstep(0.03, -0.03, r - maxR)
               * smoothstep(-0.62, -0.42, a + 0.08 * r)
               * smoothstep(0.76, 0.56, a - 0.14 * r);
        arcDist = clamp(r / 1.45, 0.0, 1.0);

        // Sweeping costal margin arch, subcostal trunk & curved discal cell
        vec2 discC = hinge + vec2(0.72, 0.28);
        vec2 discM = hinge + vec2(0.66, -0.05);
        vec2 costaTip = hinge + vec2(1.42, 0.42);
        vec2 analTip  = hinge + vec2(1.16, -0.44);

        dVein = min(dVein, sdCurvedVein(p, hinge, costaTip,  0.14, 0.015, 0.004)); // Costal arch
        dVein = min(dVein, sdCurvedVein(p, hinge, discC,     0.07, 0.014, 0.008)); // Subcosta-Radius
        dVein = min(dVein, sdCurvedVein(p, hinge, discM,    -0.05, 0.013, 0.007)); // Cubitus
        dVein = min(dVein, sdCurvedVein(p, discC, discM,     0.05, 0.007, 0.006)); // Discal cross-vein
        dVein = min(dVein, sdCurvedVein(p, hinge, analTip,  -0.08, 0.010, 0.004)); // Anal vein

        // Gracefully arched radial & medial veins fanning out to the scalloped margin
        for (int i = 0; i < 8; ++i) {
            if (i >= nFan) break;
            float f = float(i) / max(float(nFan - 1), 1.0);
            vec2 orig = mix(discC, discM, f);
            float ang = mix(0.28, -0.38, f);
            float vLen = mix(0.72, 0.56, abs(f - 0.35));
            vec2 tip = orig + vec2(cos(ang), sin(ang)) * vLen;
            float bow = mix(0.06, -0.05, f);
            dVein = min(dVein, sdCurvedVein(p, orig, tip, bow, 0.0075, 0.0030));
            // Delicate sub-marginal fork & scalloped marginal border vein
            if (mod(float(i), 2.0) < 0.5) {
                vec2 mid = mix(orig, tip, 0.52);
                vec2 fTip = mid + vec2(cos(ang + 0.18), sin(ang + 0.18)) * 0.30;
                dVein = min(dVein, sdCurvedVein(p, mid, fTip, 0.025, 0.0050, 0.0022));
            }
        }
        // Outer wing termen border vein & clean clip so internal veins never protrude outside wing
        dVein = max(dVein, r - maxR - 0.004);
        float border = abs(r - maxR) - 0.006;
        dVein = min(dVein, border + (1.0 - smoothstep(-0.62, -0.42, a) * smoothstep(0.76, 0.56, a)) * 0.5);
        root = exp(-dot(q, q) * 145.0);
    } else if (layMode < 0.67) {
        // Bilateral paired wings unfurling symmetrically from central thorax (forewing + hindwing lobes!)
        vec2 mp = vec2(abs(p.x), p.y);
        vec2 hinge = vec2(0.045, 0.02);
        vec2 body = mp;                                    // the thorax does not fold
        vec2 q = unfold(mp - hinge, -0.85, -0.10, pleat, shut);
        mp = hinge + q;
        float r = length(q);
        float a = atan(q.y, q.x);
        // Sculpted twin-lobed butterfly silhouette (swept upper forewing + rounded lower hindwing)
        float foreLobe = 0.82 * exp(-(a - 0.36) * (a - 0.36) * 1.45 * 1.45);
        float hindLobe = 0.62 * exp(-(a + 0.68) * (a + 0.68) * 1.55 * 1.55);
        float maxR = max(foreLobe, hindLobe) + 0.015 * sin(a * 18.0);
        inWing = smoothstep(0.025, -0.025, r - maxR) * smoothstep(0.02, 0.06, body.x);
        arcDist = clamp(r / 0.82, 0.0, 1.0);

        // Forewing discal cell & curved costal arch (clipped cleanly inside wing outline)
        vec2 discC = hinge + vec2(0.36, 0.24);
        vec2 discM = hinge + vec2(0.34, 0.02);
        dVein = min(dVein, sdCurvedVein(mp, hinge, hinge + vec2(0.72, 0.42), 0.09, 0.012, 0.003));
        dVein = min(dVein, sdCurvedVein(mp, hinge, discC, 0.05, 0.011, 0.006));
        dVein = min(dVein, sdCurvedVein(mp, hinge, discM, -0.03, 0.010, 0.005));
        dVein = min(dVein, sdCurvedVein(mp, discC, discM, 0.03, 0.0055, 0.005));

        for (int i = 0; i < 8; ++i) {
            if (i >= nFan) break;
            float f = float(i) / max(float(nFan - 1), 1.0);
            vec2 orig = mix(discC, discM, f);
            float ang = mix(0.46, -0.22, f);
            vec2 tip = orig + vec2(cos(ang), sin(ang)) * mix(0.44, 0.30, f);
            dVein = min(dVein, sdCurvedVein(mp, orig, tip, mix(0.04, -0.02, f), 0.006, 0.0022));
        }
        // Hindwing radiating veins
        for (int j = 0; j < 4; ++j) {
            float fj = float(j) / 3.0;
            float ang = mix(-0.35, -1.18, fj);
            vec2 tip = hinge + vec2(cos(ang), sin(ang)) * mix(0.56, 0.48, fj);
            dVein = min(dVein, sdCurvedVein(mp, hinge, tip, -0.04, 0.008, 0.0025));
        }
        // Clip internal veins cleanly to wing outline, then add border vein + thorax axis
        dVein = max(dVein, r - maxR - 0.003);
        float border = abs(r - maxR) - 0.005;
        dVein = min(dVein, border + (1.0 - smoothstep(0.02, 0.06, body.x)) * 0.5);
        dVein = min(dVein, sdCurvedVein(body, vec2(0.0, -0.24), vec2(0.0, 0.24), 0.0, 0.022, 0.016));
        root = exp(-dot(mp - hinge, mp - hinge) * 195.0);
    } else {
        // Anastomosing polygonal wing-vein lattice close-up (hierarchical primary + cross-veins)
        vec2 wp = p + 0.04 * curl(p * 1.8, 0.35);
        vec2 grid = wp * mix(3.0, 5.0, branches);
        vec2 n = floor(grid);
        vec2 f = fract(grid);
        float d1 = 8.0, d2 = 8.0;
        for (int j = -1; j <= 1; ++j) {
            for (int i = -1; i <= 1; ++i) {
                vec2 g = vec2(float(i), float(j));
                vec2 h = hash2(n + g);
                vec2 r = g + 0.18 + 0.64 * h - f;
                float d = dot(r, r);
                if (d < d1) { d2 = d1; d1 = d; }
                else if (d < d2) { d2 = d; }
            }
        }
        float edge = sqrt(d2) - sqrt(d1);
        dVein = edge * 0.24 - 0.010;
        inWing = 1.0;
        arcDist = u.x;
        // Inject hemolymph strictly inside vein channels (no blinding vertical bar on left!)
        float vLocal = smoothstep(0.012, -0.003, dVein);
        root = vLocal * exp(-(u.x - 0.03) * (u.x - 0.03) * 520.0);
    }

    float veinMask = smoothstep(0.009, -0.003, dVein * mix(1.0, 0.45, shut));   // the folds squeeze the veins: keep them as thick as before
    return vec4(veinMask, inWing, root, arcDist);
}

void main() {
    vec4 anat = wingAnatomy(uv, Layout, Branches, Scale);
    float vein = anat.x;
    float wing = anat.y;
    float root = anat.z;
    float arc  = anat.w;

    if (Frame == 0) {
        next = vec4(root * 0.85, wing * 0.22, root * 0.3, vein);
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

    // Outward hydraulic advection from thoracic hinge along the wing veins
    vec2 center = (Layout >= 0.34 && Layout < 0.67) ? vec2(0.5, 0.52) : vec2(0.06, 0.45);
    vec2 outDir = normalize(uv - center + vec2(1e-4));
    vec2 backUv = uv - outDir * px * mix(0.35, 1.45, vein) * (0.75 + 0.65 * Pulse);
    float P_adv = texture(State, backUv).r;

    // Rhythmic cardiac hemolymph pressure bolus pumped from the thorax root
    float beat = pow(0.5 + 0.5 * sin(T * (2.0 + 1.8 * Pulse)), 2.2);
    float inject = root * (0.32 + 0.68 * beat) * (0.65 + 0.75 * Drive);

    // Traveling hydraulic wave inside veins that visibly propagates from hinge to wingtips!
    float Dp = mix(0.055, 0.24, vein);
    float decayP = mix(0.024, 0.012, vein);
    float nextP = clamp(mix(s.r, P_adv, mix(0.18, 0.52, vein)) + Dp * lap.r + inject - decayP * s.r, 0.0, 1.0);
    // Add direct traveling peristaltic wave boost along veins so pressure pulses reach wingtips crisply
    float bolus = pow(0.5 + 0.5 * sin(arc * 9.0 - T * (2.2 + 1.6 * Pulse)), 3.0) * (0.35 + 0.65 * Drive);
    nextP = clamp(nextP + vein * bolus * 0.08, 0.0, 1.0) * mix(0.08, 1.0, wing);

    // Interveinal wing panel inflation follows surrounding hydraulic vein pressure
    float targetI = clamp(wing * mix(0.30, 1.0, Unfurl) * (0.32 + 0.78 * nextP + 0.25 * bolus * wing), 0.0, 1.0);
    float nextI = clamp(s.g + 0.09 * lap.g + 0.055 * (targetI - s.g), 0.0, 1.0);

    // Bursicon sclerotization golden wave sweeping outward behind pressure peak
    float sclerWave = smoothstep(0.18, 0.65, nextP) * (0.5 + 0.5 * sin(arc * 7.0 - T * 1.4));
    float nextS = clamp(s.b * 0.94 + 0.08 * lap.b + 0.11 * sclerWave + 0.06 * Drive * vein, 0.0, 1.0);

    next = vec4(nextP, nextI, nextS, vein);
}
