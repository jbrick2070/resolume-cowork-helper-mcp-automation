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

float grain(vec2 v)
{
    uvec2 u = uvec2(ivec2(v)) * uvec2(2330696989u, 1597334677u);
    uint h = (u.x ^ u.y) * 1556558573u;
    return float((h ^ (h >> 16u)) & 0xffffu) / 65535.0;
}

float box(vec2 p, vec2 b)
{
    vec2 d = abs(p) - b;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

float coverage(float d, float aa)
{
    return 1.0 - smoothstep(-aa, aa, d);
}

vec3 plate(vec2 p, float aa)
{
    vec3 ecru = vec3(0.935, 0.857, 0.707);
    vec3 rust = vec3(0.741, 0.214, 0.140);
    vec3 navy = vec3(0.093, 0.213, 0.272);
    vec3 slate = vec3(0.274, 0.434, 0.445);
    vec3 sea = vec3(0.554, 0.612, 0.523);
    float weave = 0.5 + 0.5 * sin(1130.0 * p.y + 1.6 * cos(169.0 * p.x));
    vec3 c = ecru - 0.039 * weave;
    float sky = coverage(length((p - vec2(0.12, 0.18)) * vec2(0.95, 1.0)) - 0.187, aa);
    float inkSkip = 0.78 + 0.22 * smoothstep(0.2, 0.8, weave);
    c = mix(c, rust, sky * inkSkip);
    float hill = p.y + 0.083 - 0.071 * sin(5.7 * p.x) - 0.028 * sin(19.0 * p.x);
    float headland = p.y + 0.152 + 0.071 * sin(7.0 * p.x + 0.85);
    c = mix(c, slate, coverage(hill, aa) * inkSkip);
    c = mix(c, sea, coverage(headland, aa) * inkSkip);

    // Masonry embankment, open river arches and their broken reflections.
    float bridgeProfile = max(abs(p.x - 0.027) - 0.59, abs(p.y + 0.124 + 0.065 * p.x) - 0.031);
    float span = fract((p.x + 0.053) * 4.74) - 0.5;
    float aperture = length(vec2(span * 0.23, p.y + 0.134 + 0.065 * p.x)) - 0.068;
    float pier = max(abs(span) - 0.467, abs(p.y + 0.183 + 0.065 * p.x) - 0.078);
    pier = max(pier, -aperture);
    float bridge = coverage(min(pier, bridgeProfile), aa);
    c = mix(c, navy, bridge * inkSkip);
    float water = coverage(p.y + 0.196 + 0.059 * p.x, aa);
    float wash = 0.24 + 0.20 * (0.5 + 0.5 * sin(77.0 * p.y + 2.2 * sin(14.0 * p.x)));
    c = mix(c, navy, water * wash * inkSkip);
    return c;
}

float keep(float column, float line, float gate, float inkLoss)
{
    return smoothstep(gate - 0.092, gate + 0.092, grain(vec2(column, line)) - inkLoss);
}

void main()
{
    float aspect = Size.x / Size.y;
    float scale = min(1.0, aspect / 1.68);
    float aa = 1.25 / (scale * Size.y);
    vec2 p = (uv - 0.5) * vec2(aspect, 1.0) / scale;
    float t = Time;
    float paperGrain = grain(gl_FragCoord.xy) - 0.5;
    vec2 q = vec2(p.x + 0.052 * p.y, p.y - 0.067 * p.x);
    vec3 bg = mix(vec3(0.637, 0.603, 0.524), vec3(0.856, 0.818, 0.726),
                   exp(-1.6 * dot(p - vec2(-0.27, 0.12), p - vec2(-0.27, 0.12))));
    vec3 c = bg + paperGrain * 0.020;

    // The perforator approaches and retracts. Donor and receiving coordinates share
    // the same tile decision and identical printed content.
    float punchClock = 0.5 + 0.5 * cos(0.225 * t);
    float finished = 0.5 + 0.5 * cos(0.153 * t + 2.2);
    float beltPitch = 0.101;
    float lane = clamp(floor((q.y + 0.355) / beltPitch), 0.0, 6.0);
    float center = lane * beltPitch - 0.3045;
    float midMemory = history(8.0 + 4.0 * lane, 7.0 + 2.3 * lane);
    float oldMemory = history(28.0 + 4.0 * lane, 17.0 + lane);
    float shift = (1.0 - finished) * 0.048 * sin(0.27 * t + 1.75 * lane)
                + 0.014 * Mids * midMemory * sin(lane);
    float belt = box(vec2(q.x + 0.304, q.y - center), vec2(0.463, 0.047));
    float beltShadow = box(vec2(q.x + 0.289, q.y - center + 0.011), vec2(0.464, 0.047));
    c *= mix(0.71, 1.0, smoothstep(-0.009, 0.025, beltShadow));
    if (q.x < 0.161 && abs(q.y) < 0.357) {
        float col = floor((q.x + 0.77) * 15.0);
        float gap = abs(fract((q.x + 0.77) * 15.0) - 0.5);
        float border = smoothstep(0.432, 0.487, gap);
        float cutoff = 0.33 + 0.37 * punchClock + 0.040 * Bass;
        float removed = (1.0 - keep(col, lane, cutoff, 0.12 * oldMemory * Mids))
                      * smoothstep(-0.79, -0.65, q.x);
        float contact = smoothstep(-0.71, 0.12, q.x + 0.29 * punchClock + 0.026 * lane);
        float cutout = removed * (1.0 - border) * contact
                     * coverage(abs(q.y - center) - 0.039, aa);
        vec3 pigment = plate(vec2((q.x + 0.32 + shift) * 1.33, q.y), aa * 1.3);
        pigment *= 0.86 + 0.14 * smoothstep(-0.04, 0.030, q.y - center);
        c = mix(c, pigment, coverage(belt, aa) * (1.0 - 0.98 * cutout));
    }

    // A narrow line of chads travels between source and receiving bed.
    if (q.x > 0.102 && q.x < 0.406 && abs(q.y) < 0.43) {
        for (int i = 0; i < 7; i++) {
            float line = float(i);
            float packet = 0.33 * t + 0.382 * line;
            float progress = fract(packet);
            float plume = sin(3.1415927 * progress);
            float y = beltPitch * line - 0.3045 - 0.101 * progress * progress;
            float past = history(19.0 + 4.0 * line, 12.0 + 2.5 * line);
            vec2 detached = q - vec2(0.133 + 0.244 * progress, y + 0.051 * plume * past * Bass);
            float swivel = 0.60 * sin(5.0 * progress + line) + 0.24 * Highs * past;
            detached = mat2(cos(swivel), -sin(swivel), sin(swivel), cos(swivel)) * detached;
            float d = box(detached, vec2(0.013 + 0.009 * plume, 0.030));
            float column = mod(2.0 * floor(packet) + 3.0 * line, 14.0);
            float donor = -0.77 + (column + 0.5) / 15.0;
            vec2 site = vec2((donor + 0.32) * 1.33, beltPitch * line - 0.3045);
            vec3 chip = plate(site + detached * 1.6, aa);
            c = mix(c, chip * (0.82 + 0.18 * plume), coverage(d, aa) * smoothstep(0.01, 0.34, plume));
        }
    }

    float pan = box(q - vec2(0.590, -0.003), vec2(0.262, 0.359)) - 0.006;
    c *= mix(0.81, 1.0, smoothstep(-0.013, 0.044, pan + 0.008));
    if (pan < 0.010) {
        vec2 panP = q - vec2(0.365, 0.0);
        float rep = clamp(14.0 * (q.x - 0.363) / 0.464, 0.0, 13.999);
        float col = clamp(floor(rep), 0.0, 13.0);
        float chromatic = history(10.0 + 3.9 * col, 24.0 + 0.7 * lane);
        float mapX = -0.77 + 0.0666667 * rep + shift * (0.18 + 0.29 * oldMemory);
        float cutTime = 0.5 + 0.5 * cos(0.225 * (t - 2.25));
        float pressCut = 0.33 + 0.37 * cutTime + 0.04 * Bass;
        float absent = keep(col, lane, pressCut, 0.12 * oldMemory * Mids);
        float parallax = (0.007 + 0.024 * (1.0 - finished)) * Highs * chromatic;
        float margin = abs(fract(rep + parallax) - 0.5);
        float hasTile = (1.0 - absent) * (1.0 - smoothstep(0.392, 0.467, margin));
        hasTile *= coverage(abs(q.y - center) - 0.038, aa)
                 * coverage(box(q - vec2(0.595, -0.002), vec2(0.232, 0.347)), aa);
        vec3 backing = mix(vec3(0.667, 0.628, 0.513), vec3(0.873, 0.793, 0.621),
                           exp(-2.2 * dot(panP, panP)));
        backing -= 0.102 * coverage(abs(pan + 0.006) - 0.003, aa);
        float sheetShade = 0.87 + 0.13 * (1.0 - dot(2.0 * margin,2.0 * margin));
        vec3 salvaged = plate(vec2((mapX + 0.32) * 1.33, q.y), aa * 1.7) * sheetShade;
        c = mix(c, mix(backing, salvaged, hasTile), coverage(pan, aa));
    }

    // Press knife and cast jaw frame the split between what goes through and what falls out.
    vec2 knife = q - vec2(0.153 - 0.026 * punchClock, 0.014);
    float blade = box(knife, vec2(0.014 + 0.004 * Bass, 0.364)) - 0.002;
    float shine = 0.5 + 0.5 * cos(68.0 * knife.x - 1.3);
    vec3 metal = mix(vec3(0.125, 0.207, 0.203), vec3(0.516, 0.655, 0.547), shine);
    float jaw = box(vec2(knife.x, abs(knife.y) - 0.335), vec2(0.029, 0.012));
    c = mix(c, metal, coverage(blade, aa));
    c = mix(c, vec3(0.255, 0.118, 0.066), coverage(jaw, aa));
    color = vec4(clamp(c + paperGrain * 0.018, 0.0, 1.0), 1.0);
}
