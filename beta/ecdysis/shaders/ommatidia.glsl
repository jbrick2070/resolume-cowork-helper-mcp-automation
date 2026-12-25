// name: Sky Compass
// params: View=0.20 Facets=0.50 Azimuth=0.40 Aperture=0.55 Gold=0.55 Scale=0.50 Speed=0.45
// memory: off

uniform float View;
uniform float Facets;
uniform float Azimuth;
uniform float Aperture;
uniform float Gold;
uniform float Scale;
uniform float Speed;

out vec4 fragColor;

// Distance to nearest hexagonal ommatidium center + local coordinates
vec4 hexGrid(vec2 p) {
    vec2 r = vec2(1.0, 1.7320508);
    vec2 h = r * 0.5;
    vec2 a = mod(p, r) - h;
    vec2 b = mod(p - h, r) - h;
    vec2 gv = dot(a, a) < dot(b, b) ? a : b;
    vec2 id = p - gv;
    float hexD = max(abs(gv.x), dot(abs(gv), normalize(vec2(1.0, 1.7320508))));
    return vec4(gv, hexD, id.x * 13.7 + id.y * 7.3);
}

void main() {
    float aspect = Size.x / Size.y;
    vec2 p = (uv - 0.5) * vec2(aspect, 1.0);
    float zoom = mix(1.35, 0.72, Scale);
    vec2 sp = p * zoom;

    vec3 c0 = vec3(0.0);
    vec3 c1 = vec3(0.10, 0.30, 0.68);
    vec3 c2 = vec3(0.34, 0.66, 0.92);
    vec3 c3 = mix(vec3(0.84, 0.74, 0.38), vec3(0.98, 0.76, 0.24), Gold);
    vec3 c4 = vec3(1.00, 0.97, 0.88);

    float w0 = 1.0 - smoothstep(0.16, 0.30, View);
    float w1 = smoothstep(0.16, 0.30, View) * (1.0 - smoothstep(0.45, 0.58, View));
    float w2 = smoothstep(0.45, 0.58, View) * (1.0 - smoothstep(0.72, 0.84, View));
    float w3 = smoothstep(0.72, 0.84, View);

    float sunAng = Azimuth * TAU + T * 0.28;
    vec2 sunDir = vec2(cos(sunAng), sin(sunAng));
    vec2 eVec = vec2(-sunDir.y, sunDir.x); // Rayleigh skylight polarization e-vector is 90 deg to sun!

    float skyVal = 0.0;
    float goldVal = 0.0;
    float pearlVal = 0.0;

    // 0: Compound-eye hexagonal ommatidial dome with 7-rhabdomere rosettes
    if (w0 > 0.005) {
        float domeR = length(sp);
        float domeMask = smoothstep(0.56, 0.44, domeR);
        // Spherical lens bulge mapping onto curved corneal surface
        float z = sqrt(max(0.0, 0.32 - domeR * domeR));
        vec2 domeP = sp / (0.52 + z * 0.95);
        float density = mix(6.5, 18.0, Facets);
        vec4 hx = hexGrid(domeP * density);

        float lensRim = smoothstep(0.47, 0.38, hx.z) * smoothstep(0.32, 0.42, hx.z);
        float facetFill = smoothstep(0.46, 0.36, hx.z);

        // Internal 7-rhabdomere microvilli rosette inside each corneal lens
        float rLocal = length(hx.xy);
        float aLocal = atan(hx.xy.y, hx.xy.x);
        float rosette = smoothstep(0.14, 0.04, abs(rLocal - 0.16) + 0.04 * abs(sin(aLocal * 3.0 + sunAng)));
        float centerRhab = smoothstep(0.11, 0.03, rLocal);

        // Polarization sensitivity sweep across ommatidial dome
        float polAlign = 0.5 + 0.5 * cos(dot(normalize(sp + vec2(1e-4)), eVec) * 3.5 - T * 0.9);
        float wave = pow(polAlign, 1.5) * (0.35 + 1.15 * Drive);
        float facetGlow = facetFill * (0.18 + 0.55 * Drive * polAlign);

        skyVal   += w0 * domeMask * (lensRim * (0.85 + 0.35 * Drive) + facetGlow * 0.65);
        goldVal  += w0 * domeMask * ((rosette * 0.95 + centerRhab * 0.95 + facetGlow * 0.65) * (0.45 + 0.75 * Aperture) * (0.45 + 0.95 * wave));
        pearlVal += w0 * domeMask * ((centerRhab * 1.15 + rosette * 0.45) * wave * (0.40 + 0.95 * Drive) + smoothstep(0.022, 0.003, abs(domeR - 0.49)) * (0.65 + 0.45 * Drive));
    }

    // 1: Dorsal-Rim Area (DRA) Rayleigh sky polarization bands & microvilli analyzers
    if (w1 > 0.005) {
        vec2 rp = rot(-sunAng) * sp;
        float r = length(rp);
        float a = atan(rp.y, rp.x);
        float outer = smoothstep(0.60, 0.46, r);
        float nRings = mix(4.0, 10.0, Facets);

        // Concentric polarization-angle rings with orthogonal DRA analyzer dashes
        float ringF = fract(r * nRings - T * 0.18);
        float ringLine = smoothstep(0.10, 0.02, abs(ringF - 0.5)) * outer;
        // Polarization strength peaks 90 deg from solar azimuth (along rp.y axis)
        float polBand = pow(abs(sin(a)), 1.6);
        float bars = smoothstep(0.55, 0.92, cos(a * mix(16.0, 40.0, Facets))) * ringLine;

        // Solar azimuth ray vs orthogonal e-vector band
        float eBand = exp(-abs(rp.x) * mix(16.0, 7.0, Drive)) * outer * (0.45 + 0.55 * Aperture);
        float sunOrb = exp(-length(rp - vec2(0.36, 0.0)) * (14.0 - 5.0 * Drive));
        float horizon = smoothstep(0.015, 0.002, abs(r - 0.48));

        skyVal   += w1 * (ringLine * (0.55 + 0.45 * polBand) + horizon * 0.85);
        goldVal  += w1 * (bars * (0.6 + 0.6 * polBand) + eBand * 0.85 + sunOrb * 1.1);
        pearlVal += w1 * (sunOrb * (0.7 + 0.5 * Drive) + eBand * ringLine * 1.2);
    }

    // 2: Antennal Cryptochrome 24-hour time-compensated circadian sun-compass
    if (w2 > 0.005) {
        float r = length(sp);
        float a = atan(sp.y, sp.x);
        // Outer solar azimuth dial & inner circadian clock dial
        float outerDial = smoothstep(0.014, 0.002, abs(r - 0.44));
        float midDial   = smoothstep(0.012, 0.002, abs(r - 0.30));
        float innerDial = smoothstep(0.012, 0.002, abs(r - 0.15));

        // 24 circadian hour ticks on mid dial
        float ticks = smoothstep(0.78, 0.96, cos(a * 24.0)) * smoothstep(0.045, 0.015, abs(r - 0.37));
        // Solar azimuth arc rotates with time; migratory heading vector remains locked straight North!
        float sunArc = smoothstep(0.022, 0.004, abs(r - 0.44)) * smoothstep(0.25, 0.95, cos(a - sunAng));
        float clockArc = smoothstep(0.020, 0.004, abs(r - 0.30)) * smoothstep(0.15, 0.95, cos(a + sunAng * 0.5));
        // Constant migratory heading needle pointing upward (North/South bearing)
        float needle = exp(-abs(sp.x) * (58.0 - 20.0 * Aperture)) * smoothstep(0.0, 0.05, sp.y) * smoothstep(0.49, 0.40, sp.y);
        float hub = exp(-r * (14.0 - 4.0 * Drive));
        // Traveling circadian phase pulse around the ring
        float phaseDot = exp(-length(sp - vec2(cos(sunAng), sin(sunAng)) * 0.44) * (20.0 - 6.0 * Drive));

        skyVal   += w2 * (outerDial * 0.75 + midDial * 0.65 + ticks * 0.75 + clockArc * 0.85);
        goldVal  += w2 * (sunArc * (0.85 + 0.45 * Drive) + innerDial * 0.75 + needle * 1.05 + hub * 0.7);
        pearlVal += w2 * (phaseDot * (0.9 + 0.6 * Drive) + needle * (0.45 + 0.55 * Drive) + hub * 0.6);
    }

    // 3: Migratory wing-pair silhouettes gliding along polarized zenith flight streamlines
    if (w3 > 0.005) {
        vec2 fp = rot(Azimuth * 0.6 - 0.3) * sp;
        // Polarized sky optical-flow streamlines + subtle zenith meridian arcs
        float stream = pow(0.5 + 0.5 * sin(fp.x * mix(14.0, 26.0, Facets) + 0.35 * sin(fp.y * 4.5)), 4.5);
        stream *= (0.45 + 0.55 * sin(fp.y * 4.0 - T * 2.0));
        float env = smoothstep(0.95, 0.15, abs(fp.x)) * smoothstep(0.60, 0.10, abs(fp.y));

        // Monumental gliding butterfly flock ascending along polarized migration corridor
        float wingSum = 0.0;
        float coreSum = 0.0;
        float wakeSum = 0.0;
        int nFlock = int(mix(5.0, 9.0, Facets));
        for (int i = 0; i < 9; ++i) {
            if (i >= nFlock) break;
            float fi = float(i);
            vec2 h = hash2(vec2(fi + 11.0, 4.0));
            float fy = fract(h.y + T * (0.12 + 0.04 * h.x)) * 1.18 - 0.59;
            float fx = (h.x - 0.5) * 1.25 + 0.05 * sin(T * 1.1 + fi * 2.0);
            float bScale = mix(0.90, 1.55, h.x) * (0.80 + 0.45 * Aperture);
            vec2 q = (fp - vec2(fx, fy)) / bScale;
            float flap = mix(0.52, 1.0, 0.5 + 0.5 * sin(T * 4.8 + fi * 1.7 + 1.2 * Drive));
            vec2 mq = vec2(abs(q.x), q.y);
            // Swept aerodynamic butterfly wing silhouette (forewing + hindwing lobes + thorax)
            vec2 wq = rot(-0.40 * flap) * mq;
            float fore = length(vec2((wq.x - 0.068 * flap) * 1.05, (wq.y - 0.018) * 2.1)) - 0.056;
            float hind = length(vec2((mq.x - 0.040 * flap) * 1.45, (mq.y + 0.032) * 1.8)) - 0.038;
            float body = length(vec2(mq.x * 4.0, mq.y * 1.1)) - 0.025;
            float dW = min(min(fore, hind), body);
            wingSum += smoothstep(0.010, -0.006, dW) * (0.78 + 0.40 * Drive);
            coreSum += exp(-max(dW, 0.0) * 28.0) * 0.45;
            // Aerodynamic slipstream wake trailing downward behind each migrant
            float wake = exp(-abs(q.x) * 22.0) * smoothstep(0.0, -0.05, q.y) * smoothstep(-0.28, -0.04, q.y);
            wakeSum += wake * 0.45;
        }
        skyVal   += w3 * (stream * env * 0.85 + wakeSum * 0.75 + coreSum * 0.55);
        goldVal  += w3 * clamp(wingSum + wakeSum * 0.45, 0.0, 1.2) * (0.85 + 0.35 * Drive);
        pearlVal += w3 * clamp(wingSum * 0.58 + coreSum * 0.45 * Drive, 0.0, 1.0);
    }

    vec3 col = mix(c1, c2, 0.55) * clamp(skyVal, 0.0, 1.1)
             + c3 * clamp(goldVal, 0.0, 1.1)
             + c4 * clamp(pearlVal, 0.0, 1.0) * 0.80;

    fragColor = opaque(col);
}
