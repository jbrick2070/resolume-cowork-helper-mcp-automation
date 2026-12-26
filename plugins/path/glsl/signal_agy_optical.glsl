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
float soundSlice(float ageNorm) {
    float a = clamp(ageNorm * 58.0, 0.0, 58.0);
    int i0 = int(floor(a));
    float f = fract(a);
    float s0 = 0.0, s1 = 0.0;
    for (int r = 0; r < 32; r += 2) {
        s0 += soundTap(r, i0);
        s1 += soundTap(r, i0 + 1);
    }
    return mix(s0, s1, f) / 16.0;
}

uint uhash(uint n) {
    n = (n ^ (n >> 16)) * 2246822519u;
    n = (n ^ (n >> 13)) * 3266489909u;
    return n ^ (n >> 16);
}
float hash11(int i) { return float(uhash(uint(i) + 17u)) / 4294967295.0; }
float hash21(ivec2 c) {
    return float(uhash(uint(c.x) * 1597334677u ^ uint(c.y) * 3812015801u)) / 4294967295.0;
}
float noise(vec2 p) {
    ivec2 i = ivec2(floor(p));
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash21(i), b = hash21(i + ivec2(1, 0));
    float c = hash21(i + ivec2(0, 1)), d = hash21(i + ivec2(1, 1));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
float sdRoundBox(vec2 p, vec2 b, float r) {
    vec2 d = abs(p) - b + r;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r;
}

void main() {
    float aspect = Size.x / max(Size.y, 1.0);
    vec2 p = (uv - 0.5) * vec2(aspect, 1.0);
    float px = 1.4 / max(Size.y, 1.0);

    // Subtle film gate weave (physical projector transport)
    float weaveX = 0.0022 * sin(Time * 2.1) + 0.0014 * sin(Time * 5.7) + 0.003 * Bass * sin(Time * 1.4);
    float weaveY = 0.0018 * cos(Time * 1.7);
    vec2 fp = p - vec2(weaveX, weaveY);

    // Dark cast-iron projector body surrounding the illuminated gate
    vec3 iron = toLight(vec3(0.025, 0.024, 0.028)) * (0.8 + 0.35 * noise(p * 42.0));
    vec3 col = iron;

    // 16mm film strip spans vertically; center gate window reveals clear celluloid leader
    float stripHalfW = 0.72;
    float inStrip = smoothstep(stripHalfW + px, stripHalfW - px, abs(fp.x));

    // Rounded picture aperture window inside film strip
    vec2 gateHalf = vec2(0.515, 0.425);
    float dGate = sdRoundBox(fp - vec2(0.0, 0.0), gateHalf, 0.036);
    float gateMask = smoothstep(px, -px, dGate);
    float gateBevel = smoothstep(0.022, 0.0, abs(dGate - 0.008));

    // Film scroll position (continuous time, never scaled by audio)
    float scrollY = fp.y + Time * 1.35;
    float frameCell = fract(scrollY * 1.15);
    float frameIdx = floor(scrollY * 1.15);

    // Entropy accumulates gently across a 60-second reel before passing a warm tape splice
    float reelCycle = mod(Time, 60.0) / 60.0;
    float entropy = 0.22 + 0.78 * smoothstep(0.0, 0.85, reelCycle);

    // Celluloid clear leader illuminated by warm tungsten condenser lamp
    vec3 warmCore = toLight(vec3(0.95, 0.86, 0.69));
    vec3 warmEdge = toLight(vec3(0.56, 0.42, 0.27));
    float condR = length(fp * vec2(0.95, 1.12));
    vec3 celluloid = mix(warmCore, warmEdge, smoothstep(0.10, 0.68, condR));
    // Soft cyan-amber color temperature balance
    celluloid *= mix(0.88, 1.0, 0.5 + 0.5 * sin(Time * 0.45));
    // Fine silver-halide emulsion grain
    float grain = noise(fp * vec2(260.0, 190.0) + vec2(0.0, floor(Time * 24.0) * 13.7));
    celluloid *= 0.91 + 0.12 * grain;

    // Subtle frameline shadow bar passing slowly
    float frameLine = smoothstep(0.014, 0.0, abs(frameCell - 0.5));
    celluloid *= 1.0 - 0.12 * frameLine;

    // Left margin: advancing 16mm sprocket perforations
    float sprockX = fp.x + 0.615;
    float sprockY = fract(scrollY * 2.3) - 0.5;
    float dSprock = sdRoundBox(vec2(sprockX, sprockY / 2.3), vec2(0.044, 0.058), 0.014);
    float sprockMask = smoothstep(px, -px, dSprock);
    float sprockBevel = smoothstep(0.009, 0.0, abs(dSprock));

    // Right margin: live variable-area 16mm optical soundtrack strip etched from Sound!
    float trackX = fp.x - 0.605;
    float trackW = 0.058;
    float inTrack = smoothstep(trackW + px, trackW - px, abs(trackX));
    float trackAge = sat(0.5 - fp.y * 0.95 + 0.08 * sin(Time * 0.3));
    float optAmp = soundSlice(trackAge);
    float carrier = 0.16 + 0.72 * optAmp * (0.62 + 0.38 * sin(scrollY * 82.0));
    float trackWave = smoothstep(carrier * trackW + px, carrier * trackW - px, abs(trackX));
    float trackBorder = smoothstep(0.004, 0.0, abs(abs(trackX) - trackW));

    // Film base outside gate aperture (amber-sepia translucent leader border)
    vec3 marginBase = mix(toLight(vec3(0.085, 0.068, 0.052)), toLight(vec3(0.18, 0.14, 0.10)),
                          smoothstep(0.85, 0.25, abs(fp.y)));
    marginBase *= 0.88 + 0.12 * grain;
    col = mix(col, marginBase, inStrip);
    // Punch illuminated sprocket holes through left margin
    vec3 sprockLight = mix(warmCore, warmEdge, 0.35) * 0.82;
    col = mix(col, sprockLight, sprockMask * inStrip);
    col += toLight(vec3(0.32, 0.24, 0.15)) * sprockBevel * inStrip * 0.45;
    // Optical soundtrack strip on right margin
    col = mix(col, toLight(vec3(0.025, 0.020, 0.018)), inTrack * inStrip * 0.9);
    col = mix(col, toLight(vec3(0.95, 0.84, 0.62)), trackWave * inTrack * inStrip);
    col += toLight(vec3(0.52, 0.40, 0.26)) * trackBorder * inStrip * 0.6;

    // Inside illuminated 16mm gate
    vec3 gateCol = celluloid;

    // Accumulating vertical projector scratches (deterministic entropy growth)
    float glint = 0.0;
    for (int i = 0; i < 14; ++i) {
        float fi = float(i);
        float grown = smoothstep(fi / 14.0 * 0.82, fi / 14.0 * 0.82 + 0.08, entropy);
        float sx = (hash11(i * 31) - 0.5) * 0.94 + 0.018 * sin(fp.y * 5.0 + Time * (0.25 + 0.04 * fi) + fi);
        float sd = abs(fp.x - sx);
        float w = 0.0012 + 0.0018 * hash11(i * 19 + 5);
        float scratch = smoothstep(w * 2.2, w * 0.2, sd) * grown;
        float darkScratch = scratch * (0.22 + 0.35 * hash11(i * 11));
        gateCol *= 1.0 - darkScratch;
        glint += smoothstep(w, 0.0, abs(sd - w * 1.1)) * grown * (0.25 + 0.75 * Highs * 0.55);
    }
    gateCol += toLight(vec3(1.0, 0.94, 0.78)) * glint * 0.42;

    // Subtle Newton interference rings (oil/glass contact patches growing slowly)
    for (int i = 0; i < 3; ++i) {
        float fi = float(i);
        vec2 nc = vec2((hash11(i * 47 + 3) - 0.5) * 0.68, (hash11(i * 53 + 9) - 0.5) * 0.52);
        nc += 0.03 * vec2(sin(Time * 0.17 + fi), cos(Time * 0.13 + fi));
        float nr = length(fp - nc);
        float patchMask = exp(-nr * nr * 26.0) * entropy * 0.55;
        vec3 newton = 0.5 + 0.5 * cos(nr * 145.0 + vec3(0.0, 2.094, 4.188));
        gateCol = mix(gateCol, gateCol * (0.72 + 0.44 * newton), patchMask * 0.45);
    }

    // Floating dust hairs & specks caught near the aperture plane
    for (int i = 0; i < 12; ++i) {
        float fi = float(i);
        float seed = floor(Time * 3.0 + fi * 1.7);
        float life = fract(Time * 3.0 + fi * 1.7);
        float visible = smoothstep(0.0, 0.2, life) * (1.0 - smoothstep(0.75, 1.0, life)) * entropy;
        vec2 dp = vec2(hash11(int(seed) * 17 + i * 13) - 0.5, hash11(int(seed) * 29 + i * 7) - 0.5);
        dp *= vec2(0.92, 0.74);
        float r = length(fp - dp);
        float ang = hash11(i * 23 + int(seed)) * 6.283;
        vec2 lp = vec2(cos(ang) * (fp.x - dp.x) - sin(ang) * (fp.y - dp.y),
                       sin(ang) * (fp.x - dp.x) + cos(ang) * (fp.y - dp.y));
        float hair = smoothstep(0.0022, 0.0004, abs(lp.y - 0.012 * sin(lp.x * 80.0)))
                   * smoothstep(0.038, 0.010, abs(lp.x));
        float speck = smoothstep(0.007, 0.001, r);
        gateCol *= 1.0 - max(hair, speck) * visible * 0.68;
    }

    // Occasional warm diagonal cement splice crossing slowly every 18s
    float splicePhase = mod(Time + 4.0, 18.0);
    if (splicePhase < 1.8) {
        float sy = mix(0.65, -0.65, splicePhase / 1.8);
        float spD = abs(fp.y - sy - fp.x * 0.08);
        float tape = smoothstep(0.042, 0.036, spD);
        float seam = smoothstep(0.005, 0.0, spD);
        gateCol = mix(gateCol, gateCol * toLight(vec3(0.90, 0.74, 0.52)), tape * 0.42);
        gateCol *= 1.0 - 0.55 * seam;
    }

    // A slow vertical electronic collapse beam crossing the clear leader
    float beamX = 0.24 * sin(Time * 0.21) + 0.055 * (soundSlice(0.2) - 0.3) * sin(fp.y * 9.0 + Time * 1.4);
    float beamWarp = 0.018 * Mids * sin(fp.y * 18.0 - Time * 2.2);
    float bx = abs(fp.x - (beamX + beamWarp));
    float beamGlow = exp(-dot(bx / 0.038,bx / 0.038));
    float beamCore = exp(-dot(bx / 0.0045,bx / 0.0045));
    float beamScan = 0.85 + 0.15 * sin(fp.y * 220.0 * PI);
    // Subtle dark-indigo contrast halo so the electronic beam reads cleanly over bright tungsten
    gateCol = mix(gateCol, toLight(vec3(0.08, 0.14, 0.24)), beamGlow * 0.55);
    gateCol += toLight(vec3(0.32, 0.84, 0.96)) * exp(-dot(bx / 0.014,bx / 0.014)) * 0.62 * beamScan;
    gateCol += toLight(vec3(0.96, 0.99, 1.0)) * beamCore * 0.85;

    // Gentle internal frame-gate vignette
    gateCol *= 1.0 - 0.26 * smoothstep(0.32, 0.62, max(abs(fp.x / gateHalf.x), abs(fp.y / gateHalf.y)) * 0.52);

    col = mix(col, gateCol, gateMask);
    // Dark beveled steel aperture frame edge
    col += toLight(vec3(0.28, 0.24, 0.20)) * gateBevel * 0.28;

    // Quiet projector lens housing framing outer screen
    col *= 1.0 - 0.42 * smoothstep(0.68, 1.15, length(p * vec2(0.85, 1.05)));
    col = col / (1.0 + 0.24 * col);
    color = vec4(clamp(toScreen(col), 0.0, 1.0), 1.0);
}
