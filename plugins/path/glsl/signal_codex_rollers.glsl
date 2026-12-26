#version 410 core
// Drawn for this plugin by Astra in Codex, after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass;
uniform float Mids;
uniform float Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

// Terms of Passage
// A blue die and a rust die negotiate a perforation on one moving sheet.
const float TAU = 6.2831853;
const float feed = 0.28;
const vec3 fiber = vec3(0.92, 0.86, 0.72);
const vec3 bone = vec3(0.70, 0.63, 0.51);
const vec3 indigo = vec3(0.064, 0.163, 0.285);
const vec3 iron = vec3(0.68, 0.238, 0.105);
const vec3 umber = vec3(0.18, 0.097, 0.053);

float hash(vec2 p) {
    vec3 q = fract(p.xyx * vec3(0.121, 0.139, 0.193));
    q += dot(q, q.yzx + 34.13);
    return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
    vec2 cell = floor(p);
    vec2 t = fract(p);
    t *= t * (3.0 - 2.0 * t);
    return mix(mix(hash(cell), hash(cell + vec2(1, 0)), t.x),
               mix(hash(cell + vec2(0, 1)), hash(cell + 1.0), t.x), t.y);
}

float history(int row, float age) {
    int head = int(clamp(64.0 * SoundNow, 0.0, 63.0));
    int index = int(age);
    int column = (head - index) & 63;
    return mix(texelFetch(Sound, ivec2(column, row), 0).r,
               texelFetch(Sound, ivec2((column - 1) & 63, row), 0).r, fract(age));
}

float mask(float d, float a) {
    return 1.0 - smoothstep(-a, a, d);
}

float panel(vec2 p, vec2 b, float r) {
    vec2 d = abs(p) - b + r;
    return length(max(vec2(0.0), d)) + min(max(d.x, d.y), 0.0) - r;
}

float dieMark(vec2 coordinate, float time, float key, bool second) {
    // Define the shape in material coordinates. The marks move with the paper.
    // Registration is calculated at the time this piece of paper entered each press.
    float slip = second ? 1.04 * sin(0.31 * time + 0.4) + 0.32 * sin(0.19 * time)
                        : 0.62 * sin(0.23 * time - 0.75);
    float phase = coordinate.x * 4.9 + 0.5 * slip + (second ? 0.21 : 0.0);
    float v = coordinate.y * 8.15;
    float localRow = fract(v + 0.5) - 0.5;
    float lane = floor(v + 0.5);
    float keyedPhase = phase + (second ? 0.24 : -0.30) * localRow
        + lane * (second ? 0.211 : 0.251);
    float skip = 0.5 + 0.5 * cos(floor(keyedPhase) * 1.83 + lane * 1.06);
    float ridge = abs(fract(keyedPhase) - 0.5);
    float fork = abs(localRow) + ridge * (second ? 0.35 : 0.78);
    float d = max(ridge - (0.31 + 0.082 * key), fork - (0.33 + 0.062 * key));
    return mask(d, 0.027) * smoothstep(0.07, 0.35, skip + 0.25 * key);
}

vec3 press(vec3 under, vec2 q, float time, float live, float rough, float aa, bool second) {
    const float halfRoll = 0.342;
    const float radius = 0.143;
    if (abs(q.y) > halfRoll + 0.21 || abs(q.x) > radius + 0.12) {
        return under;
    }

    // The short broken-up shadow ties the machinery to the printing bed.
    float shadowEdge = panel(q + vec2(-0.038, 0.041), vec2(0.21, 0.442), 0.047);
    under *= 1.0 - 0.28 * mask(shadowEdge, 0.025);
    float yEnd = abs(q.y);
    float rack = panel(vec2(q.x, yEnd - halfRoll - 0.062), vec2(0.105, 0.087), 0.020);
    float ironEdge = exp2(-90.0 * abs(rack));
    float casting = 0.5 + 0.5 * sin(yEnd * 115.0);
    vec3 bearing = vec3(0.28, 0.242, 0.177) + 0.10 * rough + 0.10 * casting;
    bearing += vec3(0.53, 0.49, 0.30) * (0.22 * ironEdge);
    float screw = length(vec2(abs(q.x) - 0.063, yEnd - halfRoll - 0.095));
    bearing = mix(bearing, vec3(0.24, 0.18, 0.10), mask(screw - 0.014, aa));
    bearing += vec3(0.17, 0.13, 0.075) * mask(screw - 0.011, aa)
                          * mask(abs(q.x) - 0.063, aa);
    under = mix(under, bearing, mask(rack, aa));

    float body = panel(q, vec2(radius, halfRoll + 0.029), 0.024);
    float x = q.x / radius;
    float curvature = sqrt(max(0.0, 1.0 - x * x));
    float angle = asin(clamp(x, -1.0, 1.0));
    float spin = time * feed / radius + (second ? 0.94 : 0.40) * sin(time * 0.28);
    float rib = 0.5 + 0.5 * cos(angle * 18.0 - spin * 18.0);
    float treadY = smoothstep(0.28, 0.43, abs(fract(q.y * 8.15) - 0.5));
    float tread = rib * treadY;
    float polish = 0.5 + 0.5 * cos(q.y * 326.0 + angle * 4.0);
    float gleam = exp2(-12.0 * abs(x - 0.27));
    float collar = smoothstep(0.285, 0.300, yEnd);
    vec3 pigment = second ? iron : indigo;
    vec3 metal = mix(umber, vec3(0.68, 0.51, 0.235), 0.22 + 0.57 * curvature);
    metal += vec3(0.38, 0.33, 0.22) * (0.23 * rough + 0.39 * gleam + 0.06 * polish);
    float paint = smoothstep(0.42, 0.69, tread + 0.08 * live) * (1.0 - collar);
    metal = mix(metal, pigment * (0.71 + 0.30 * curvature) + 0.13 * gleam, 0.94 * paint);
    metal *= 0.9 + 0.10 * rib + 0.08 * curvature;
    return mix(under, metal, mask(body, aa));
}

void main() {
    float aspect = Size.x / max(1.0, Size.y);
    float framing = max(1.0, 1.65 / aspect);
    vec2 p = (uv - 0.5) * vec2(aspect, 1.0) * 2.0 * framing;
    float aa = 1.6 * framing / Size.y;
    // Rotate the whole machine in the frame. The two rollers have a common
    // feed path but different pitch, and oscillate across their own bearings.
    p = mat2(0.9781, -0.2079, 0.2079, 0.9781) * p;
    p.y += 0.060;
    const float firstDie = -0.67;
    const float secondDie = 0.39;
    float dust = noise(p * vec2(43.0, 26.0));
    float blot = noise(p * 4.5);
    float grain = hash(floor(p * 327.0));
    vec3 c = bone * (0.92 + 0.11 * blot + 0.07 * dust);
    c += vec3(0.077, 0.065, 0.046) * (0.44 + 0.56 * grain);
    c -= vec3(0.080, 0.068, 0.049) * smoothstep(0.0, 0.98, abs(p.y + 0.19));

    float deck = panel(vec2(p.x, p.y + 0.038), vec2(1.59, 0.74), 0.062);
    float rim = exp2(-68.0 * abs(deck));
    vec3 tabletop = mix(vec3(0.37, 0.31, 0.235), vec3(0.71, 0.59, 0.43), 0.45 + 0.35 * blot);
    tabletop *= 0.91 + 0.17 * dust + 0.085 * grain;
    tabletop += vec3(0.23, 0.18, 0.108) * rim;
    c = mix(c, tabletop, mask(deck, aa));
    float channel = panel(p - vec2(0.062, 0.004), vec2(1.62, 0.327), 0.036);
    c = mix(c, vec3(0.22, 0.178, 0.127) * (0.88 + 0.20 * dust), mask(channel, aa));
    float guide = panel(vec2(p.x, abs(p.y) - 0.395), vec2(1.54, 0.017), 0.012);
    c = mix(c, vec3(0.77, 0.63, 0.39) * (0.83 + 0.22 * dust), mask(guide, aa));

    // A band of paper passes through both stations. Section-dependent history
    // looks up how old a sound should be at the point printed by either roller.
    if (abs(p.y) < 0.44) {
        float ageA = clamp(3.0 + (p.x - firstDie) * 24.0, 1.0, 57.0);
        float ageB = clamp(2.0 + (p.x - secondDie) * 24.0, 1.0, 57.0);
        float row = clamp(p.y * 26.0 + 15.0, 3.0, 27.0);
        float heardA = mix(history(int(row), ageA), history(int(row) + 1, ageA), fract(row));
        float reverseRow = 30.0 - row;
        float heardB = mix(history(int(reverseRow), ageB), history(int(reverseRow) + 1, ageB), fract(reverseRow));
        float traction = 0.021 * sin(p.x * 4.3 - 0.37 * Time)
                       + 0.012 * (Bass + 0.5 * heardA) * sin(p.x * 9.0 - 0.62 * Time);
        float y = p.y - traction;
        vec2 stock = vec2(p.x - feed * Time, y);
        float contactA = Time - max(p.x - firstDie, 0.0) / feed;
        float contactB = Time - max(p.x - secondDie, 0.0) / feed;
        float reg = (0.019 + 0.016 * heardB) * sin(0.56 * contactB + 2.2);
        reg += 0.008 * Mids * sin(stock.x * 3.0);
        float blue = dieMark(stock + vec2(0.0, 0.008 * sin(contactA)), contactA, heardA, false);
        float red = dieMark(stock + vec2(-0.034, reg), contactB, heardB, true);
        blue *= smoothstep(firstDie - 0.018, firstDie + 0.020, p.x);
        red *= smoothstep(secondDie - 0.02, secondDie + 0.02, p.x);
        float seam = smoothstep(0.18, 0.275, abs(y));
        float overlap = blue * red * (1.0 - seam);
        float refusal = abs(blue - red) * smoothstep(secondDie, secondDie + 0.15, p.x);
        float pushed = sin(15.0 * stock.x + 25.0 * y) * refusal;
        float tension = 0.009 * (0.45 + 0.55 * Bass);
        float width = 0.278 + tension * sin(2.7 * stock.x) - 0.007 * pushed;
        float paperContour = abs(y) - width;
        float edge = mask(paperContour + 0.012 * blot - 0.005, 0.017);
        c *= 1.0 - 0.36 * edge;
        float lint = noise(vec2(stock.x * 53.0, y * 161.0));
        vec3 vellum = fiber * (0.88 + 0.08 * dust + 0.05 * lint + 0.052 * pushed);
        vellum -= vec3(0.10, 0.088, 0.068) * exp2(44.0 * min(0.0, paperContour));
        vellum = mix(vellum, indigo * (0.92 + 0.23 * lint), blue * 0.88);
        vellum = mix(vellum, iron * (0.86 + 0.29 * dust), red * 0.83);
        float buried = history(28, 39.0 + 18.0 * clamp((p.x - secondDie) * 0.7, 0.0, 1.0));
        float hole = smoothstep(0.47, 0.87, overlap) * (0.85 + 0.15 * Highs);
        vec3 openChannel = c * (0.36 + 0.27 * dust + 0.21 * buried);
        vellum = mix(vellum, openChannel, hole);
        vellum += vec3(0.14, 0.095, 0.044) * smoothstep(0.23, 0.67, overlap) * (1.0 - hole);
        c = mix(c, vellum, mask(paperContour, aa));
    }

    float driftA = 0.057 * sin(0.29 * Time) + 0.014 * Bass;
    float driftB = 0.052 * sin(0.38 * Time + 0.8) - 0.011 * Mids;
    c = press(c, p - vec2(firstDie, driftA), Time, Bass, dust, aa, false);
    c = press(c, p - vec2(secondDie, driftB), Time, Highs, dust, aa, true);
    float shade = 1.0 - 0.14 * dot(uv - vec2(0.52, 0.58), uv - vec2(0.52, 0.58));
    color = vec4(clamp(c * shade, 0.0, 1.0), 1.0);
}
