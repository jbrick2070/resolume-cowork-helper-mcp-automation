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
float soundAvg(int r0, int r1, int age) {
    float s = 0.0;
    int n = 0;
    for (int r = r0; r <= r1; ++r) {
        s += soundTap(r, age) + soundTap(r, age + 2) + soundTap(r, age + 4);
        n += 3;
    }
    return s / float(max(n, 1));
}

float hash21(ivec2 c) {
    uint n = uint(c.x) * 1597334677u ^ uint(c.y) * 3812015801u;
    n = (n ^ (n >> 15)) * 2246822519u;
    return float(n ^ (n >> 13)) / 4294967295.0;
}
vec2 hash22(ivec2 c) {
    uvec2 n = uvec2(c) * uvec2(1597334677u, 3812015801u);
    n = (n.x ^ n.y) * uvec2(1597334677u, 3812015801u);
    n ^= n >> 15;
    return vec2(n * 2246822519u) / 4294967295.0;
}
float caustic(vec2 p, float t) {
    ivec2 home = ivec2(floor(p));
    float f1 = 9.0, f2 = 9.0;
    for (int y = -1; y <= 1; ++y) {
        for (int x = -1; x <= 1; ++x) {
            ivec2 cell = home + ivec2(x, y);
            vec2 pt = vec2(cell) + 0.5 + 0.36 * sin(t + 6.28318 * hash22(cell));
            float d = distance(p, pt);
            if (d < f1) { f2 = f1; f1 = d; }
            else f2 = min(f2, d);
        }
    }
    return pow(sat(1.0 - (f2 - f1) * 2.1), 3.0);
}
float sdRoundBox(vec2 p, vec2 b, float r) {
    vec2 d = abs(p) - b + r;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r;
}

// Articulated swimming koi evaluated in global triptych coordinates
vec4 drawKoi(vec2 wp, float t, float speed, float yBase, float phase, float size, vec3 bodyA, vec3 bodyB) {
    // Wrap smoothly across [-1.12, 1.12]
    float dir = speed >= 0.0 ? 1.0 : -1.0;
    float cx = mod(t * speed + phase + 1.12, 2.24) - 1.12;
    float cy = yBase + 0.055 * sin(t * 0.85 + phase * 3.1) + 0.02 * cos(t * 1.4 - phase);
    float dy = 0.055 * 0.85 * cos(t * 0.85 + phase * 3.1) * dir;
    float ang = atan(dy, 0.35);

    vec2 q = wp - vec2(cx, cy);
    q.x *= dir;
    float ca = cos(-ang), sa = sin(-ang);
    q = vec2(ca * q.x - sa * q.y, sa * q.x + ca * q.y) / size;

    // Spine runs from snout (+0.11) to tail tip (-0.16)
    float s = (0.11 - q.x) / 0.27;
    if (s < -0.15 || s > 1.25 || abs(q.y) > 0.14) return vec4(0.0);

    float sway = sin(s * 7.2 - t * 6.4 + phase * 5.0) * 0.026 * smoothstep(0.08, 0.95, s);
    float yOff = q.y - sway;

    // Tapered koi body envelope
    float bodyW = 0.044 * sin(sat(s / 0.82) * PI) * (1.0 - 0.32 * s);
    float inBody = smoothstep(bodyW + 0.004, bodyW - 0.003, abs(yOff)) * smoothstep(-0.02, 0.06, s) * smoothstep(0.84, 0.72, s);

    // Forked flowing tail fin
    float ts = sat((s - 0.74) / 0.36);
    float tailW = (0.014 + 0.056 * ts) * (1.0 - 0.32 * exp(-dot(yOff / max(0.022 * ts, 0.004),yOff / max(0.022 * ts, 0.004))));
    float inTail = smoothstep(tailW + 0.004, tailW - 0.004, abs(yOff)) * smoothstep(0.73, 0.78, s) * smoothstep(1.12, 0.96, s);

    // Pectoral fins
    vec2 pf = vec2(q.x - 0.025, abs(q.y) - 0.032);
    float inFin = smoothstep(0.026, 0.016, length(vec2(pf.x * 1.15 + pf.y * 0.65, pf.y * 1.45)));

    // Calico / kohaku markings
    float patchVal = sin(s * 14.0 + phase * 7.0) * cos(yOff * 42.0 - s * 4.0);
    vec3 skin = mix(bodyA, bodyB, smoothstep(-0.15, 0.35, patchVal));
    // Dorsal highlight & scale shimmer
    float dorsal = exp(-dot(yOff / max(bodyW * 0.5, 0.005),yOff / max(bodyW * 0.5, 0.005)));
    skin *= 0.68 + 0.45 * dorsal;
    // Eye
    float eye = smoothstep(0.007, 0.003, length(vec2(q.x - 0.072, abs(yOff) - 0.016)));
    skin = mix(skin, vec3(0.02), eye);

    vec3 finCol = mix(bodyA, vec3(0.95, 0.92, 0.84), 0.55);
    vec3 c = skin * inBody + finCol * max(inTail, inFin * 0.75) * (1.0 - inBody * 0.7) * 0.68;
    float a = sat(max(inBody, max(inTail * 0.68, inFin * 0.52)));
    return vec4(c, a);
}

vec4 drawSchool(vec2 wp, float t) {
    vec4 acc = vec4(0.0);
    vec4 f0 = drawKoi(wp, t,  0.145,  0.07, 0.2, 1.05, toLight(vec3(0.98, 0.36, 0.14)), toLight(vec3(0.98, 0.92, 0.80)));
    vec4 f1 = drawKoi(wp, t, -0.118, -0.09, 1.5, 0.92, toLight(vec3(0.96, 0.72, 0.16)), toLight(vec3(0.14, 0.12, 0.14)));
    vec4 f2 = drawKoi(wp, t,  0.095,  0.17, 2.8, 0.74, toLight(vec3(0.95, 0.20, 0.16)), toLight(vec3(0.96, 0.96, 0.92)));
    vec4 f3 = drawKoi(wp, t, -0.165, -0.01, 4.1, 0.82, toLight(vec3(0.98, 0.86, 0.64)), toLight(vec3(0.92, 0.32, 0.12)));
    acc = mix(acc, vec4(f0.rgb, 1.0), f0.a);
    acc = vec4(mix(acc.rgb, f1.rgb, f1.a), max(acc.a, f1.a));
    acc = vec4(mix(acc.rgb, f2.rgb, f2.a), max(acc.a, f2.a));
    acc = vec4(mix(acc.rgb, f3.rgb, f3.a), max(acc.a, f3.a));
    return acc;
}

void main() {
    float aspect = Size.x / max(Size.y, 1.0);
    vec2 p = (uv - 0.5) * vec2(aspect, 1.0);
    float px = 1.4 / max(Size.y, 1.0);

    float sLow = soundAvg(0, 7, 2);
    float sMid = soundAvg(8, 19, 8);
    float sHigh = soundAvg(20, 31, 4);

    // Dark museum room framing the three side-by-side glass tanks
    vec3 col = toLight(vec3(0.020, 0.028, 0.032)) * (0.8 + 0.3 * smoothstep(0.6, -0.4, p.y));

    // Three tanks centered across width
    float tankW = 0.252;
    float tankH = 0.362;
    float spacing = 0.555;
    float delays[3] = float[3](0.8, 2.3, 4.1);

    for (int i = 0; i < 3; ++i) {
        float fi = float(i) - 1.0;
        vec2 tc = vec2(fi * spacing, -0.01);
        vec2 lp = p - tc;
        float dTank = sdRoundBox(lp, vec2(tankW, tankH), 0.012);
        if (dTank > 0.04) continue;

        // Soft tank floor shadow & pedestal shelf
        float shelf = smoothstep(0.025, -0.002, sdRoundBox(lp - vec2(0.0, -tankH - 0.038), vec2(tankW + 0.024, 0.028), 0.006));
        col = mix(col, toLight(vec3(0.045, 0.042, 0.038)), shelf);

        if (dTank < 0.004) {
            vec2 g = lp / vec2(tankW, tankH);
            // Deep aquatic turquoise-emerald water interior
            vec3 deep = toLight(vec3(0.022, 0.115, 0.125));
            vec3 shallow = toLight(vec3(0.075, 0.295, 0.285));
            vec3 water = mix(deep, shallow, smoothstep(-1.0, 0.9, g.y));

            //  Recessed Rear CRT Monitor broadcasting time-delayed warped double 
            vec2 crtHalf = vec2(0.205, 0.215);
            vec2 cp = lp - vec2(0.0, 0.01);
            float dCrt = sdRoundBox(cp, crtHalf, 0.026);
            if (dCrt < 0.012) {
                float cabM = smoothstep(px, -px, dCrt);
                water = mix(water, toLight(vec3(0.038, 0.042, 0.048)), cabM * 0.88);
                float dGlass = sdRoundBox(cp, crtHalf - 0.022, 0.020);
                if (dGlass < px) {
                    vec2 gc = cp / (crtHalf - 0.022);
                    // Horizontal sync warp driven by Mids strictly on the CRT double
                    float sync = (0.018 + 0.065 * sMid + 0.035 * Mids) * sin(gc.y * 16.0 + Time * 2.8 + float(i) * 1.9);
                    vec2 sampleWP = vec2(p.x + sync, p.y);
                    // Chromatic RGB delay split inside the CRT tube
                    float ch = 0.012 + 0.024 * sMid;
                    float dt = Time - delays[i];
                    float r = drawSchool(sampleWP + vec2(ch, 0.0), dt).r;
                    vec4 gn = drawSchool(sampleWP, dt);
                    float b = drawSchool(sampleWP - vec2(ch, 0.0), dt).b;
                    vec3 tvFish = vec3(r, gn.g, b);
                    vec3 tvBg = toLight(vec3(0.025, 0.075, 0.145)) + toLight(vec3(0.04, 0.10, 0.16)) * (0.5 + 0.5 * sin(gc.y * 12.0 - Time * 1.2 + float(i)));
                    // Phosphor cyan/magenta tint distinguishing electronic double from warm living koi
                    tvFish = mix(tvFish, tvFish * vec3(0.75, 1.05, 1.35) + toLight(vec3(0.18, 0.65, 0.92)) * gn.a * 0.35, 0.55);
                    vec3 tvCol = mix(tvBg, tvFish, sat(gn.a * 0.92));
                    float scan = 0.78 + 0.22 * sin(gc.y * 130.0 * PI);
                    tvCol *= scan;
                    // Subtle curved tube border vignette
                    tvCol *= smoothstep(1.14, 0.78, max(abs(gc.x), abs(gc.y)));
                    water = mix(water, tvCol, smoothstep(px, -px, dGlass) * 0.86);
                }
            }

            // Drifting underwater Voronoi caustics (rippled gently by Bass)
            float cVal = caustic(vec2(p.x * 5.2, p.y * 5.8 + Time * 0.22) + vec2(0.08 * sLow * sin(Time * 1.6), 0.0), Time * 0.85);
            float cFade = smoothstep(-0.85, 0.88, g.y);
            water += toLight(vec3(0.28, 0.84, 0.78)) * cVal * cFade * (0.17 + 0.16 * sLow + 0.09 * Bass);

            // Swaying aquatic kelp silhouettes inside tank corners
            for (int k = 0; k < 3; ++k) {
                float fk = float(k);
                float kx = (fk == 0.0 ? -0.18 : (fk == 1.0 ? 0.17 : -0.11));
                float sway = 0.025 * sin(lp.y * 9.0 + Time * 1.25 + fk * 2.1 + float(i)) * smoothstep(-tankH, 0.05, lp.y);
                float kd = abs(lp.x - kx - sway);
                float kh = -tankH + 0.34 + 0.08 * fk;
                float blade = smoothstep(0.015, 0.004, kd) * smoothstep(kh + 0.04, kh - 0.06, lp.y);
                water = mix(water, toLight(vec3(0.045, 0.22, 0.14)), blade * 0.75);
            }

            // Gravel substrate along bottom of aquarium
            float bedH = -tankH + 0.055 + 0.012 * sin(lp.x * 18.0 + float(i));
            if (lp.y < bedH) {
                float grain = hash21(ivec2(p * 260.0));
                water = mix(toLight(vec3(0.04, 0.055, 0.05)), toLight(vec3(0.14, 0.16, 0.13)), grain);
            }

            //  Living Articulated Koi swimming in front of rear CRT 
            vec4 liveFish = drawSchool(p, Time);
            water = mix(water, liveFish.rgb * (0.94 + 0.18 * cVal), liveFish.a * 0.96);

            // Rising micro-bubble streams driven by Highs & Sound history
            for (int b = 0; b < 8; ++b) {
                float fb = float(b);
                float rowAmp = soundTap(18 + b, i * 10 + b * 3);
                float by = mod(Time * (0.12 + 0.025 * mod(fb, 3.0)) + fb * 0.14, tankH * 1.85) - tankH * 0.92;
                float bx = (hash21(ivec2(i * 17 + b, 3)) - 0.5) * tankW * 1.65 + 0.016 * sin(by * 16.0 + Time * 2.1 + fb);
                float bd = length(lp - vec2(bx, by));
                float br = 0.004 + 0.005 * rowAmp + 0.002 * Highs;
                float bub = smoothstep(br, br * 0.55, bd) * (0.45 + 0.55 * smoothstep(br * 0.4, br * 0.95, bd));
                water += toLight(vec3(0.68, 0.96, 0.98)) * bub * (0.35 + 0.45 * rowAmp);
            }

            // Top water meniscus line (ripples smoothly with Bass)
            float menY = tankH - 0.055 + 0.008 * sin(lp.x * 26.0 + Time * 2.6 + float(i)) + 0.009 * sLow * sin(lp.x * 18.0 - Time * 3.1);
            float menBand = smoothstep(0.010, 0.0, abs(lp.y - menY));
            water += toLight(vec3(0.68, 0.95, 0.94)) * menBand * 0.65;
            if (lp.y > menY) {
                // Dark air space above waterline inside tank glass
                water = mix(water, toLight(vec3(0.018, 0.032, 0.036)), 0.72);
            }

            // Beveled green-tinted refractive glass edge highlight
            float glassRim = smoothstep(0.024, 0.0, abs(dTank + 0.006));
            water += toLight(vec3(0.24, 0.72, 0.62)) * glassRim * 0.55;
            float specStreak = smoothstep(0.06, 0.0, abs((g.x - g.y * 0.35) + 0.62)) * 0.09;
            water += toLight(vec3(0.82, 0.98, 0.95)) * specStreak;

            col = mix(col, water, smoothstep(px, -px, dTank));
        }

        // Crisp dark-green silicon aquarium frame edge
        float edge = smoothstep(0.006, 0.0, abs(dTank));
        col = mix(col, toLight(vec3(0.20, 0.56, 0.50)), edge * 0.68);
    }

    col = col / (1.0 + 0.22 * col);
    color = vec4(clamp(toScreen(col), 0.0, 1.0), 1.0);
}
