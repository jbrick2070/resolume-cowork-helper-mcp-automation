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
float soundAvg(int r0, int r1, int age) {
    float s = 0.0; int n = 0;
    for (int r = r0; r <= r1; ++r) { s += soundTap(r, age) + soundTap(r, age + 2); n += 2; }
    return s / float(max(n, 1));
}

float hash21(ivec2 c) {
    uint n = uint(c.x) * 1597334677u ^ uint(c.y) * 3812015801u;
    n = (n ^ (n >> 15)) * 2246822519u;
    return float(n ^ (n >> 13)) / 4294967295.0;
}
float noise(vec2 p) {
    ivec2 i = ivec2(floor(p));
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash21(i), hash21(i + ivec2(1, 0)), f.x),
               mix(hash21(i + ivec2(0, 1)), hash21(i + ivec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
    float s = 0.0, w = 0.5;
    mat2 rot = mat2(0.8, -0.6, 0.6, 0.8);
    for (int i = 0; i < 4; ++i) { s += w * noise(p); p = rot * p * 2.08 + 2.9; w *= 0.5; }
    return s;
}
float sdSegment(vec2 p, vec2 a, vec2 b) {
    vec2 pa = p - a, ba = b - a;
    float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
    return length(pa - ba * h);
}

// Quadratic Bezier curve proximity + curve parameter t (for riding Sound packets!)
vec2 bezierClosest(vec2 p, vec2 a, vec2 ctrl, vec2 b) {
    float bestD = 9.0, bestT = 0.0;
    vec2 prev = a;
    const int SEG = 18;
    for (int i = 1; i <= SEG; ++i) {
        float t = float(i) / float(SEG);
        vec2 cur = mix(mix(a, ctrl, t), mix(ctrl, b, t), t);
        vec2 pa = p - prev, ba = cur - prev;
        float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
        float d = length(pa - ba * h);
        if (d < bestD) { bestD = d; bestT = (float(i - 1) + h) / float(SEG); }
        prev = cur;
    }
    return vec2(bestD, bestT);
}

void main() {
    float aspect = Size.x / max(Size.y, 1.0);
    vec2 p = (uv - 0.5) * vec2(aspect, 1.0);

    float sLow = soundAvg(0, 8, 2);
    float sMid = soundAvg(9, 20, 6);
    float sHigh = soundAvg(21, 31, 4);

    // Deep orbital cosmos with crisp quiet starfield
    vec3 col = toLight(vec3(0.014, 0.020, 0.042));
    vec2 sg = p * 95.0;
    ivec2 sc = ivec2(floor(sg));
    float stH = hash21(sc);
    if (stH > 0.986) {
        vec2 sf = fract(sg) - 0.5;
        float sd = length(sf);
        float tw = 0.65 + 0.35 * sin(Time * 1.4 + stH * 140.0);
        col += toLight(vec3(0.86, 0.91, 1.0)) * exp(-sd * sd * 38.0) * tw * 0.65;
    }

    // Subtle orbital ring path around Earth
    vec2 ec = vec2(0.0, -0.04);
    float er = 0.285;
    vec2 ep = p - ec;
    float rOrb = length(vec2(ep.x * 0.72, ep.y * 1.72));
    float orbitLine = smoothstep(0.004, 0.0, abs(rOrb - 0.445));
    col += toLight(vec3(0.24, 0.56, 0.86)) * orbitLine * 0.24;

    //  Analytic 3D Ray-Sphere Nocturnal Earth 
    float dSphere = length(ep);
    vec3 iono = toLight(vec3(0.18, 0.58, 0.98));
    vec3 goldCity = toLight(vec3(1.0, 0.76, 0.34));
    vec3 cyanArc = toLight(vec3(0.22, 0.88, 0.98));
    vec3 coralArc = toLight(vec3(0.98, 0.44, 0.28));

    // Outer sapphire ionosphere limb glow
    float limbOut = exp(-pow(max(0.0, dSphere - er) / 0.055, 1.6));
    col += iono * limbOut * 0.48;

    if (dSphere < er) {
        float z = sqrt(max(0.0, er * er - dSphere * dSphere));
        vec3 N = normalize(vec3(ep.x, ep.y, z));
        // Slow planetary rotation (never scaled by audio)
        float lon = atan(N.x, max(abs(N.z), 1e-4) * (N.z >= 0.0 ? 1.0 : -1.0)) + Time * 0.095;
        float lat = asin(clamp(N.y, -1.0, 1.0));
        vec2 gUV = vec2(lon / TAU * 6.0, lat / PI * 3.0);

        // Procedural continents + coastal urban city lights
        float land = fbm(gUV * 1.9 + vec2(1.7, 0.5));
        float isLand = smoothstep(0.49, 0.55, land);
        float coast = smoothstep(0.055, 0.0, abs(land - 0.52));
        float cityClusters = pow(sat(fbm(gUV * 6.8 + 4.3)), 3.2) * isLand;

        // Rotating gentle solar terminator
        vec3 sunDir = normalize(vec3(cos(Time * 0.06 + 0.8), 0.24, sin(Time * 0.06 + 0.8)));
        float ndl = dot(N, sunDir);
        float day = smoothstep(-0.18, 0.32, ndl);
        float night = 1.0 - day;

        vec3 oceanCol = mix(toLight(vec3(0.015, 0.036, 0.088)), toLight(vec3(0.045, 0.14, 0.28)), day * 0.85);
        vec3 landCol = mix(toLight(vec3(0.032, 0.040, 0.052)), toLight(vec3(0.095, 0.14, 0.12)), day * 0.8);
        vec3 globe = mix(oceanCol, landCol, isLand);

        // Thin celestial meridian & latitude graticule
        float mLine = smoothstep(0.035, 0.0, abs(fract(lon / PI * 6.0 + 0.5) - 0.5));
        float lLine = smoothstep(0.035, 0.0, abs(fract(lat / PI * 6.0 + 0.5) - 0.5));
        globe += iono * max(mLine, lLine) * 0.085;

        // Golden nocturnal coastal city lights glowing brightly on night hemisphere
        globe += goldCity * (cityClusters * 1.85 + coast * 0.16) * (0.28 + 0.72 * night);

        // Ground-station ring beacon glow pulsing softly with Bass
        vec2 stations[3] = vec2[3](ec + vec2(-0.16, 0.06), ec + vec2(0.02, 0.11), ec + vec2(0.17, 0.04));
        for (int i = 0; i < 3; ++i) {
            float sd = length(p - stations[i]);
            float ring = exp(-dot((sd - fract(Time * 0.45 + float(i) * 0.33) * 0.055) / 0.004,(sd - fract(Time * 0.45 + float(i) * 0.33) * 0.055) / 0.004));
            globe += (i == 0 ? coralArc : (i == 1 ? goldCity : cyanArc)) * (ring * 0.55 + exp(-sd * sd * 6500.0) * (0.7 + 0.4 * Bass));
        }

        // Inner atmospheric Fresnel rim
        float fresnel = pow(sat(1.0 - N.z), 2.8);
        globe += iono * fresnel * 0.72;
        col = globe;
    }

    //  Three Articulated Geostationary Relay Satellites & Microwave Arcs 
    vec2 sats[3];
    vec3 satCols[3] = vec3[3](coralArc, goldCity, cyanArc);
    for (int i = 0; i < 3; ++i) {
        float ang = Time * 0.18 + float(i) * (TAU / 3.0) - 0.4;
        sats[i] = ec + vec2(cos(ang) * 0.62, sin(ang) * 0.26 + 0.06);
    }

    // Sweeping parabolic uplink/downlink signal arcs carrying circular Sound history!
    vec2 ground[3] = vec2[3](ec + vec2(-0.16, 0.06), ec + vec2(0.02, 0.11), ec + vec2(0.17, 0.04));
    for (int i = 0; i < 3; ++i) {
        vec2 gPt = ground[i];
        vec2 sPt = sats[i];
        vec2 nextS = sats[(i + 1) % 3];

        // Uplink arc: ground -> satellite
        vec2 midUp = (gPt + sPt) * 0.5 + vec2(0.0, 0.14);
        vec2 up = bezierClosest(p, gPt, midUp, sPt);
        int ageU = int(up.y * 44.0);
        float pValU = soundTap(i * 10 + 4, ageU);
        float barU = smoothstep(0.0085, 0.001, up.x);
        float glowU = exp(-dot(up.x / 0.016,up.x / 0.016));
        float packetU = 0.35 + 0.65 * smoothstep(0.15, 0.85, sin(up.y * 36.0 - Time * 4.2 + float(i) * 2.0));
        col += satCols[i] * (barU * (0.45 + 0.55 * pValU) * packetU + glowU * 0.18);

        // Inter-satellite relay arc: satellite i -> satellite i+1
        vec2 midOrb = (sPt + nextS) * 0.5 + vec2(0.0, 0.17);
        vec2 ob = bezierClosest(p, sPt, midOrb, nextS);
        float pValO = soundTap((i * 9 + 8) % 31, int(ob.y * 56.0));
        vec3 mixCol = mix(satCols[i], satCols[(i + 1) % 3], ob.y);
        float packetO = 0.35 + 0.65 * sin(ob.y * 44.0 - Time * 3.8);
        col += mixCol * (smoothstep(0.006, 0.001, ob.x) * (0.35 + 0.65 * pValO) * sat(packetO)
                        + exp(-dot(ob.x / 0.015,ob.x / 0.015)) * 0.14);
    }

    // Draw articulated satellites (bus + twin solar wings + transponder glint)
    for (int i = 0; i < 3; ++i) {
        vec2 q = p - sats[i];
        float bus = smoothstep(0.013, 0.008, max(abs(q.x), abs(q.y)));
        float wing = smoothstep(0.006, 0.002, max(abs(q.x) - 0.042, abs(q.y) - 0.007))
                   * step(0.015, abs(q.x));
        float dish = smoothstep(0.009, 0.004, length(q - vec2(0.0, -0.014)));
        col = mix(col, toLight(vec3(0.14, 0.28, 0.54)), wing * 0.92);
        col = mix(col, toLight(vec3(0.86, 0.72, 0.42)), max(bus, dish) * 0.96);
        float transponder = exp(-dot(q, q) * 8000.0);
        col += satCols[i] * transponder * (0.6 + 0.7 * sHigh);
    }

    col *= 1.0 - 0.28 * smoothstep(0.55, 1.15, length(p * vec2(0.85, 1.05)));
    col = col / (1.0 + 0.22 * col);
    color = vec4(clamp(toScreen(col), 0.0, 1.0), 1.0);
}
