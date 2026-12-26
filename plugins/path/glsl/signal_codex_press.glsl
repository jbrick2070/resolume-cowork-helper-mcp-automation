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

float history(float age, float pitch)
{
    float a = clamp(age, 0.0, 62.0);
    int head = clamp(int(SoundNow * 64.0), 0, 63);
    int index = int(a);
    int row = clamp(int(pitch), 0, 31);
    return mix(texelFetch(Sound, ivec2((head - index) & 63, row), 0).r,
               texelFetch(Sound, ivec2((head - index - 1) & 63, row), 0).r, fract(a));
}

float randomGrain(vec2 v)
{
    uvec2 u = uvec2(ivec2(v)) * uvec2(2138633833u, 2994057839u);
    uint h = (u.x ^ u.y) * 1828747447u;
    return float((h ^ (h >> 16u)) & 0xffffu) / 65535.0;
}

float box(vec2 p, vec2 b)
{
    vec2 d = abs(p) - b;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

float line(vec2 p, vec2 a, vec2 b)
{
    vec2 v = b - a;
    return length(p - a - v * clamp(dot(v, p - a) / dot(v, v), 0.0, 1.0));
}

float inkMask(float d, float aa)
{
    return 1.0 - smoothstep(-aa, aa, d);
}

// Original heavy display capitals. Coordinates are shared by the ink and the emboss.
float letter(vec2 g, int which)
{
    float stems = box(vec2(abs(g.x) - 0.259, g.y), vec2(0.094, 0.47));
    float left = box(g + vec2(0.259, 0.0), vec2(0.094, 0.47));
    if (which == 0) {
        return min(stems, box(g, vec2(0.30, 0.089)));
    }
    if (which == 1) {
        float bars = box(vec2(g.x, abs(g.y) - 0.386), vec2(0.349, 0.084));
        return min(left, min(bars, box(g + vec2(0.037, 0.0), vec2(0.302, 0.080))));
    }
    if (which == 2) {
        float shoulder = box(g - vec2(0.012, 0.223), vec2(0.331, 0.246)) - 0.012;
        float counter = box(g - vec2(0.005, 0.235), vec2(0.169, 0.080)) - 0.014;
        float spur = line(g, vec2(-0.036, -0.034), vec2(0.249, -0.397)) - 0.089;
        return min(min(left, max(shoulder, -counter)), spur);
    }
    float arm = line(vec2(abs(g.x), g.y), vec2(0.032, 0.38), vec2(0.283, -0.397)) - 0.093;
    float crossbar = box(g + vec2(0.0, 0.151), vec2(0.205, 0.083));
    return min(arm, crossbar);
}

void main()
{
    float aspect = Size.x / Size.y;
    float scale = min(1.0, aspect / 1.64);
    vec2 p = (uv - 0.5) * vec2(aspect, 1.0) / scale;
    float aa = 1.25 / (scale * Size.y);
    float t = Time;
    float grain = randomGrain(gl_FragCoord.xy) - 0.5;
    float wood = 0.5 + 0.5 * cos(190.0 * p.y + 1.8 * sin(24.0 * p.x + 29.0 * p.y));
    vec3 outColor = mix(vec3(0.032, 0.044, 0.043), vec3(0.186, 0.202, 0.179),
                        exp(-3.2 * dot(p - vec2(-0.26, 0.19), p - vec2(-0.26, 0.19))));
    outColor *= 0.92 + 0.08 * wood;

    // The two blocks retain independent alignments as the platen travels over the sheet.
    float clock = 0.5 + 0.5 * cos(t * 0.178);
    float carriage = mix(-0.93, 0.93, smoothstep(0.012, 0.988, clock));
    float lowMemory = history(19.0, 4.0);
    float pressure = 0.79 + 0.07 * Bass + 0.08 * lowMemory;
    vec2 q = vec2(p.x + 0.23 * p.y, p.y - 0.100 * p.x);
    q.y += 0.016 * exp(-108.0 * (q.x - carriage) * (q.x - carriage));
    float sheet = box(q, vec2(0.735, 0.277));
    float castShadow = box(q - vec2(0.026, -0.036), vec2(0.746, 0.281));
    outColor *= mix(0.48, 1.0, smoothstep(-0.013, 0.068, castShadow));
    if (sheet < 0.008) {
        float lint = 0.5 + 0.5 * sin(515.0 * q.y + 2.0 * sin(190.0 * q.x));
        lint *= 0.5 + 0.5 * sin(258.0 * q.x + 1.65 * cos(388.0 * q.y));
        float flank = exp(-49.0 * abs(q.x - carriage + 0.030));
        vec3 paper = mix(vec3(0.76, 0.683, 0.522), vec3(0.952, 0.893, 0.729),
                         0.69 - 0.24 * q.x + 0.20 * q.y - 0.26 * flank);
        paper -= lint * 0.033 + grain * 0.026;
        paper *= 0.91 + 0.09 * smoothstep(0.003, 0.021, -sheet);

        // A shallow impression of the first print is still visible under the next color.
        float slot = 3.6 * q.x + 2.0;
        int n = clamp(int(floor(slot)), 0, 3);
        vec2 kern = vec2(slot - 0.5 - float(n), (q.y - 0.012) * 2.88);
        int original = (n == 0) ? 0 : ((n == 2) ? 2 : 1);
        int returnPrint = (n == 0) ? 0 : ((n == 1) ? 1 : ((n == 2) ? 3 : 2));
        float past = history(17.0 + 9.0 * float(n), 11.0 + 4.0 * float(n));
        float grit = history(29.0 + 9.0 * float(n), 29.0 - 0.5 * float(n));

        float crept = 0.039 * sin(0.47 * t + 1.8 * float(n)) + 0.040 * past * Mids;
        vec2 registration = vec2(0.020 * cos(0.31 * t), crept);
        float oldPlate = letter(kern + registration, original);
        float newPlate = letter(kern - registration * 0.65, returnPrint);
        float transfer = smoothstep(-0.065, 0.065, carriage - q.x + 0.034 * past
                                    * sin(14.0 * q.y + float(n)) * Mids);
        float counterPressure = (0.010 + 0.014 * Highs * grit) * lint;
        float blur = 3.6 * aa;
        float oldInk = inkMask(oldPlate + counterPressure, blur);
        float newInk = inkMask(newPlate - 0.012 * pressure + counterPressure, blur);
        float oldRelief = inkMask(abs(oldPlate - 0.018) - 0.010, blur);
        float newRelief = inkMask(abs(newPlate - 0.018) - 0.010, blur);
        vec3 pencilled = vec3(0.314, 0.119, 0.100);
        vec3 inky = vec3(0.041, 0.075, 0.094);
        vec3 redInk = vec3(0.328, 0.068, 0.068);
        float leftGhost = (1.0 - transfer) * newRelief;
        float rightGhost = transfer * oldRelief;
        paper = mix(paper, pencilled, (0.28 + 0.03 * lint) * max(leftGhost, rightGhost));
        paper = mix(paper, inky * (0.91 + 0.09 * lint),
                    oldInk * (1.0 - 0.985 * transfer) * (0.94 + 0.04 * pressure));
        paper = mix(paper, redInk * (0.92 + 0.08 * lint),
                    newInk * transfer * (0.92 + 0.07 * pressure));

        // The reverse impression shows through the two strips where the roller last bit.
        float registrationLine = abs(abs(q.y) - 0.227);
        float registerRule = inkMask(registrationLine - 0.0008, aa) * (1.0 - smoothstep(0.49, 0.66, abs(q.x)));
        vec2 pin = vec2(abs(q.x) - 0.654, abs(q.y) - 0.227);
        float crosses = min(box(pin, vec2(0.004, 0.013)), box(pin, vec2(0.016, 0.003)));
        paper = mix(paper, vec3(0.42, 0.220, 0.149),
                    max(registerRule * 0.35, inkMask(crosses, aa) * 0.87));
        outColor = mix(outColor, paper, inkMask(sheet, 2.0 * aa));
    }

    // Machined cylinder plus axle stubs. The underside shadow says which ink is still wet.
    vec2 roller = q - vec2(carriage, 0.0);
    float radius = 0.031 + 0.006 * pressure;
    float housing = box(roller, vec2(radius + 0.007, 0.309)) - 0.003;
    float axle = box(roller, vec2(radius * 0.41, 0.353)) - 0.003;
    float shade = 0.5 + 0.5 * sin(45.0 * roller.x + 1.9);
    float lathe = 0.5 + 0.5 * sin(390.0 * roller.y + 0.51 * t);
    vec3 steel = mix(vec3(0.067, 0.093, 0.098), vec3(0.56, 0.64, 0.633), shade * shade);
    vec3 ends = mix(vec3(0.101, 0.067, 0.043), vec3(0.71, 0.43, 0.187), shade);
    steel = mix(steel * (0.88 + 0.12 * lathe), ends, smoothstep(0.248, 0.265, abs(roller.y)));
    outColor = mix(outColor, ends, inkMask(axle, aa));
    outColor = mix(outColor, steel, inkMask(housing, aa));
    color = vec4(clamp(outColor + grain * 0.009, 0.0, 1.0), 1.0);
}
