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

float cover(float d, float aa)
{
    return 1.0 - smoothstep(-aa, aa, d);
}

float history(int head, float age, int row)
{
    int a = int(age);
    return mix(texelFetch(Sound, ivec2((head - a) & 63, row), 0).r,
               texelFetch(Sound, ivec2((head - a - 1) & 63, row), 0).r, fract(age));
}

float rbox(vec2 p, vec2 halfSize, float radius)
{
    vec2 q = abs(p) - halfSize + radius;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

float joint(vec2 p, vec2 a, vec2 b, float ra, float rb)
{
    vec2 d = b - a;
    float u = clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0);
    return length(p - a - d * u) - mix(ra, rb, u);
}

float body(vec2 p, float t, float address)
{
    float breathing = sin(0.82 * t) + 0.33 * sin(1.21 * t + 1.8);
    vec2 hip = vec2(-0.091 + 0.021 * sin(0.276 * t), -0.309);
    vec2 shoulder = hip + vec2(0.021 - 0.042 * sin(0.258 * t + 0.61), 0.355);
    vec2 head = shoulder + vec2(0.053 + 0.012 * sin(0.387 * t), 0.145 + 0.003 * breathing);
    vec2 forearm = shoulder + vec2(0.114, -0.146 + 0.050 * address);
    vec2 hand = forearm + vec2(0.076 + 0.012 * breathing, 0.085 * address - 0.038);
    float torso = joint(p, hip, shoulder, 0.071, 0.096 + 0.003 * breathing);
    float neck = joint(p, shoulder, head, 0.037, 0.048);
    vec2 skull = (p - head) * vec2(1.06, 0.80);
    float oval = length(skull) - 0.060;
    float jaw = length(skull - vec2(0.027, -0.021)) - 0.034;
    float nose = length(skull - vec2(0.055 + 0.006 * address, -0.006)) - 0.014;
    float upperArm = joint(p, shoulder + vec2(0.056, -0.022), forearm, 0.039, 0.023);
    float lowerArm = joint(p, forearm, hand, 0.024, 0.015);
    float gesture = min(upperArm, lowerArm);
    float thigh = joint(p, hip, hip + vec2(-0.031, -0.248), 0.061, 0.040);
    return min(min(min(torso, oval), min(jaw, nose)), min(min(neck, thigh), gesture));
}

float wovenMask(vec2 p, vec2 magnification)
{
    vec2 cell = fract(p * magnification + 0.5) - 0.5;
    return 0.59 + 0.41 * smoothstep(0.02, 0.23, max(abs(cell.x), abs(cell.y)));
}

void main()
{
    vec2 p = (uv - 0.5) * vec2(Size.x / Size.y, 1.0);
    float aa = 1.05 / Size.y;
    int head = int(floor(clamp(SoundNow, 0.0, 0.9999) * 64.0));

    // Measure how much of one listener's energy survives, in the same pitch band, over time.
    float total = 0.0;
    float productEnergy = 0.0;
    for (int row = 8; row < 30; row += 2)
    {
        float tone = max(history(head, 4.0, row), history(head, 4.0, row + 1));
        float earlier = max(history(head, 22.0, row), history(head, 22.0, row + 1));
        float agree = min(tone, earlier);
        total += agree;
        productEnergy += agree * agree;
    }
    float concentration = productEnergy / (0.068 + total * total);
    float sustainedTone = smoothstep(0.14, 0.52, concentration) * smoothstep(0.13, 0.40, total);
    float broadband = smoothstep(1.0, 5.0, total);
    float topDust = 0.56 * history(head, 14.5, 26) + 0.44 * history(head, 36.5, 29);
    float bassTrace = 0.56 * history(head, 7.0, 5) + 0.44 * history(head, 27.5, 4);

    float phase = mod(Time + 3.3, 27.0);
    float exposure = smoothstep(1.6, 8.3, phase) * (1.0 - smoothstep(16.0, 23.5, phase));
    float leave = smoothstep(10.5, 13.8, phase) * (1.0 - smoothstep(20.0, 24.4, phase));
    float retreat = max(0.65 * leave, sustainedTone);
    float addressed = exposure * (1.0 - retreat) + 0.28 * broadband * (1.0 - sustainedTone);
    float split = 0.041 + 0.11 * exposure + 0.055 * broadband + 0.024 * Bass - 0.077 * sustainedTone;
    float travel = 0.025 * bassTrace + 0.009 * sin(0.32 * Time);
    float height = clamp((p.y + 0.46) / 0.87, 0.0, 1.0);

    vec2 lightOrigin = vec2(-0.21 + 0.051 * sin(0.203 * Time), 0.073);
    vec2 beam = (p - lightOrigin) * vec2(0.91, 1.71);
    float lightField = exp(-4.5 * dot(beam, beam));
    vec3 rgb = mix(vec3(0.042, 0.035, 0.066), vec3(0.156, 0.101, 0.161), lightField);
    float stageD = rbox(p - vec2(0.0, -0.012), vec2(0.754, 0.424), 0.010);
    rgb *= 1.0 - 0.41 * exp(-25.0 * max(stageD, 0.0));
    float inside = cover(stageD, aa);
    float openingX = 0.125 + 0.034 * sin(p.y * 7.1 + 0.68 * Time);
    float openingY = split * height * height + ((1.0 - height) * 0.062);
    float overlap = smoothstep(0.035, 0.072, openingY);
    float wave = sin(9.0 * p.y - 0.62 * Time + sin(2.7 * p.x + 0.42 * Time));

    // The gauze opens under broad activity. Shared pitch produces the opposing fold.
    float narrowing = 0.041 * retreat * (1.0 - height);
    float edge = abs(p.x - openingX + travel) - openingY + narrowing;
    float cloth = cover(-edge, aa * 2.2) * inside;
    float pleatX = (p.x - openingX) * (1.0 + 0.33 * height) + 0.013 * wave * (1.0 - height);
    float foldBase = sin(76.0 * pleatX + 1.43 * sin(0.83 + 13.0 * p.y) + 0.28 * sin(39.0 * p.y + 14.0 * p.x) * (1.0 - height));
    float folds = 0.48 + 0.46 * foldBase + 0.06 * sin(152.0 * pleatX);
    float relief = smoothstep(0.10, 0.88, folds) * (0.84 + 0.16 * height);
    float stitchedHem = cover(abs(edge - 0.0058) - 0.003, aa) * cloth;
    float micro = wovenMask(vec2(pleatX, p.y) + vec2(0.0001 * wave, 0.0), vec2(226.0, 265.0));
    vec3 clothDye = mix(vec3(0.115, 0.057, 0.125), vec3(0.315, 0.144, 0.234),
                       lightField * (0.36 + 0.64 * relief));
    clothDye *= 0.77 + 0.23 * micro;
    clothDye += vec3(0.234, 0.084, 0.091) * dot(relief,relief) * (0.25 + 0.49 * lightField);
    clothDye += vec3(0.15, 0.059, 0.085) * stitchedHem;
    rgb = mix(rgb, clothDye, cloth);

    // Two layers keep different estimates of the projection. A coherent note first masks the
    // front layer, then the body's earlier position is absorbed in the denser warped threads.
    float slowBack = 0.36 + 0.32 * sin(0.186 * Time + 0.43);
    vec2 bend = vec2(0.018 * folds + 0.014 * wave * retreat, 0.013 * wave * exposure);
    float shape = body((p - bend + vec2(0.146, -0.018)) * vec2(1.04, 1.0), Time, addressed);
    float other = body((p + bend + vec2(0.114, -0.011)) * vec2(1.12, 1.0), Time - 2.8, slowBack);
    float frontage = cover(shape, 0.013 + 0.009 * retreat) * inside;
    float after = cover(other, 0.013 + 0.015 * retreat) * inside;
    float shadow = 0.84 * frontage * addressed * (0.61 + 0.39 * micro) +
                   0.36 * after * exposure * (1.0 - 0.78 * retreat) * relief;
    rgb *= 1.0 - clamp(shadow, 0.0, 0.79);
    float limelight = exp(-91.0 * abs(shape + 0.009)) * addressed * (0.51 + 0.28 * lightField);
    rgb += vec3(0.28, 0.075, 0.12) * limelight * relief * inside;
    float residual = exp(-50.0 * abs(other + 0.007)) * (1.0 - frontage) * topDust;
    rgb += vec3(0.16, 0.086, 0.16) * residual * exposure * (0.72 + 0.28 * Highs) * inside;

    float board = cover(abs(p.y + 0.418) - 0.012, aa) * cover(abs(p.x) - 0.760, aa);
    float rim = cover(abs(p.y + 0.409) - 0.0012, aa);
    float crossbar = cover(abs(p.y - 0.413) - 0.016, aa) * cover(abs(p.x) - 0.782, aa);
    rgb = mix(rgb, vec3(0.108, 0.068, 0.101) + vec3(0.13, 0.069, 0.09) * rim, board);
    rgb = mix(rgb, vec3(0.116, 0.077, 0.105) * (1.0 + 0.46 * sin(212.0 * p.y)), crossbar);
    vec2 rings = vec2((fract(p.x * 12.0 + 0.5) - 0.5) / 12.0, p.y - 0.393);
    float closure = cover(abs(length(rings) - 0.0147) - 0.0025, aa);
    rgb = mix(rgb, vec3(0.32, 0.232, 0.21) * (0.84 + 0.23 * sin(8.0 * p.x)), closure * cloth);
    color = vec4(clamp(rgb, 0.0, 1.0), 1.0);
}
