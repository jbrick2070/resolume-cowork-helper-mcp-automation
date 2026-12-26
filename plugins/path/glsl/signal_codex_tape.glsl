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

const float TAU = 6.283185307;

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
    uvec2 u = uvec2(ivec2(v)) * uvec2(3612464513u, 2435659973u);
    uint h = (u.x ^ u.y) * 2861697379u;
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

vec2 roller(vec2 p, float start, float end, float sag, float skew)
{
    float u = clamp(p.x, 0.0, 1.0);
    float v = u * (1.0 - u);
    float y = mix(start, end, u) + 16.0 * v * v * (sag + skew * (u - 0.5));
    float slope = end - start
                + 32.0 * v * (1.0 - 2.0 * u) * (sag + skew * (u - 0.5))
                + 16.0 * v * v * skew;
    return vec2(y, slope);
}

vec3 spool(vec3 backing, vec2 p, float radius, float time, float fill, float aa)
{
    float r = length(p);
    if (r > radius + 0.027) {
        return backing;
    }
    float disc = coverage(r - radius, aa);
    vec3 c = mix(backing * (0.51 + 0.49 * smoothstep(radius, radius + 0.03, r)),
                 vec3(0.092, 0.115, 0.115), disc);
    float turn = atan(p.y, p.x) + time;
    float flange = coverage(abs(r - (radius - 0.006)) - 0.007, aa);
    float sideLight = 0.41 + 0.50 * smoothstep(-0.7, 0.78, (p.x + 1.14 * p.y) / radius);
    float concentric = 0.5 + 0.5 * sin(1990.0 * r);
    float bore = coverage(r - radius * 0.27, aa);
    float band = max(r - radius * fill, radius * 0.25 - r);
    vec3 oxide = (vec3(0.298, 0.103, 0.094) + concentric * vec3(0.077, 0.050, 0.042))
               * sideLight;
    c = mix(c, oxide, coverage(band, aa));
    float holePitch = TAU / 5.0;
    float local = abs(mod(turn + 0.5 * holePitch, holePitch) - 0.5 * holePitch);
    float taper = max(local - (0.22 + 1.2 * r), abs(r - radius * 0.67) - radius * 0.175);
    float hole = coverage(taper, (1.0 + 2.7 * aa / max(r, 0.001)) * aa);
    float machined = 0.5 + 0.5 * cos(turn * 3.0 - time);
    vec3 plate = mix(vec3(0.099, 0.188, 0.202), vec3(0.439, 0.525, 0.485), sideLight);
    plate *= 0.72 + 0.22 * machined + 0.06 * concentric;
    c = mix(c, plate, disc * (1.0 - max(hole, bore)));
    c += hole * coverage(abs(taper) - 0.0016, aa) * vec3(0.160, 0.147, 0.117);
    c += flange * vec3(0.124, 0.176, 0.168);
    float spindle = coverage(r - radius * 0.195, aa);
    vec3 hub = mix(vec3(0.105, 0.061, 0.036), vec3(0.80, 0.566, 0.317), 0.45 + 0.41 * machined);
    hub *= 1.0 - 0.47 * coverage(abs(r - radius * 0.085) - 0.004, aa);
    return mix(c, hub, spindle);
}

vec3 pickup(vec3 c, vec2 p, float state, float aa)
{
    float chassis = box(p, vec2(0.018, 0.044)) - 0.003;
    float fastener = length(vec2(p.x, abs(p.y) - 0.030)) - 0.007;
    float spring = box(p + vec2(0.0, 0.050), vec2(0.027, 0.006));
    float metal = smoothstep(-0.019, 0.020, p.x);
    vec3 carriage = mix(vec3(0.125, 0.069, 0.045), vec3(0.727, 0.492, 0.348), metal);
    c = mix(c, vec3(0.44, 0.37, 0.24), coverage(spring, aa));
    carriage *= 1.0 - 0.80 * coverage(fastener, aa);
    c = mix(c, carriage, coverage(chassis, aa));
    float eye = box(p, vec2(0.013, 0.005));
    return mix(c, mix(vec3(0.192, 0.271, 0.250), vec3(0.878, 0.82, 0.396), state),
               coverage(eye, aa));
}

void main()
{
    float aspect = Size.x / Size.y;
    float scale = min(1.0, aspect / 1.70);
    vec2 p = (uv - 0.5) * vec2(aspect, 1.0) / scale;
    float aa = 1.25 / (Size.y * scale);
    float t = Time;
    vec2 q = vec2(p.x + 0.17 * p.y, p.y - 0.101 * p.x + 0.012);
    float grit = grain(gl_FragCoord.xy) - 0.5;
    vec3 surround = mix(vec3(0.035, 0.044, 0.050), vec3(0.193, 0.214, 0.192),
                        exp(-2.5 * dot(p + vec2(0.27, -0.08), p + vec2(0.27, -0.08))));
    vec3 c = surround * (0.86 + 0.14 * cos(3.1 * q.y));
    vec2 leftBearing = q - vec2(-0.51, 0.023);
    vec2 rightBearing = q - vec2(0.49, 0.019);
    float rail = box(vec2(q.x - 0.29 * q.y, q.y + 0.191 - 0.053 * q.x), vec2(0.472, 0.041)) - 0.016;
    float saddle = min(length(leftBearing) - 0.218, length(rightBearing) - 0.167);
    float steelwork = min(rail, saddle);
    c *= mix(0.51, 1.0, smoothstep(-0.013, 0.059, steelwork + 0.009));
    vec3 chassis = mix(vec3(0.057, 0.081, 0.083), vec3(0.198, 0.252, 0.208),
                       smoothstep(-0.26, 0.22, q.y - 0.32 * q.x));
    float machining = 0.5 + 0.5 * sin(1087.0 * q.y + sin(64.0 * q.x));
    chassis += 0.015 * machining + 0.08 * coverage(abs(steelwork + 0.004) - 0.0024, aa);
    float railSlot = box(vec2(q.x - 0.29 * q.y, q.y + 0.193 - 0.053 * q.x), vec2(0.35, 0.008));
    chassis = mix(chassis, vec3(0.074, 0.092, 0.087), coverage(railSlot, aa));
    c = mix(c, chassis, coverage(steelwork, aa));
    const float tapeLength = 1.007;
    vec2 tape = vec2((q.x + 0.516) / tapeLength, q.y);
    float u = clamp(tape.x, 0.0, 1.0);
    float spring = sin(0.286 * t);
    float stress = history(23.0, 3.0);
    float swing = 0.5 + 0.5 * cos(0.184 * t);
    float taut = -0.084 - 0.06 * Bass + 0.024 * stress;
    float slack = 0.086 + 0.235 * swing + 0.051 * Mids * stress;
    vec2 upper = roller(tape, 0.206, 0.158, taut, 0.069 * spring);
    vec2 lower = roller(tape, -0.163, -0.113, slack, -0.077 * spring);
    float upperDist = (q.y - upper.x) * inversesqrt(1.0 + upper.y * upper.y);
    float lowerDist = (q.y - lower.x) * inversesqrt(1.0 + lower.y * lower.y);
    float xGate = coverage(max(-tape.x, tape.x - 1.0), aa);
    float xHead = 0.32 + 0.26 * sin(0.267 * t);
    float reverseHead = 0.68 + 0.21 * cos(0.213 * t);
    float recent = history(58.0 * u, 6.0 + 13.0 * u);
    float reversed = history(57.0 * (1.0 - u), 14.0 + 15.0 * u);
    float rust = sin(209.0 * u + 4.0 * t + 4.8 * sin(8.2 * u - 0.45 * t) + 5.1 * recent);
    float spot = exp(-93.0 * abs(u - xHead));
    float ghost = exp(-16.0 * abs(u - reverseHead) - 35.0 * abs(lowerDist));
    float reverseFence = smoothstep(0.97, 1.0, sin(-287.0 * u + 3.1 * t - 8.0 * reversed));
    float ink = smoothstep(0.15, 0.91, rust) * (0.54 + 0.42 * recent);
    float red = 0.70 + 0.30 * cos(60.0 * upperDist + 0.1) + 0.047 * sin(810.0 * upperDist);
    float olive = 0.76 + 0.24 * cos(89.0 * lowerDist - 0.3) + 0.05 * sin(1020.0 * lowerDist);
    vec3 front = red * mix(vec3(0.448, 0.16, 0.114), vec3(0.83, 0.446, 0.233), ink);
    vec3 back = olive * mix(vec3(0.296, 0.452, 0.412), vec3(0.91, 0.68, 0.302),
                           ghost * (0.59 + 0.34 * reversed));
    front += spot * (0.15 + 0.25 * Mids) * vec3(0.8, 0.58, 0.31);
    back += reverseFence * (0.12 + 0.14 * Highs * reversed) * vec3(0.72, 0.80, 0.64);
    float f = xGate * coverage(abs(upperDist) - 0.016, aa);
    float b = xGate * coverage(abs(lowerDist) - 0.012, aa);
    vec3 upperFirst = mix(mix(c, front, f), back, b);
    vec3 lowerFirst = mix(mix(c, back, b), front, f);
    c = mix(lowerFirst, upperFirst, smoothstep(0.22, 0.31, swing));

    // The second reader moves freely under the slack web and can briefly overtake the first.
    vec2 headA = vec2(-0.516 + tapeLength * xHead,
                      roller(vec2(xHead, 0.0), 0.206, 0.158, taut, 0.069 * spring).x + 0.018);
    vec2 headB = vec2(-0.516 + tapeLength * reverseHead,
                      roller(vec2(reverseHead, 0.0), -0.163, -0.113, slack, -0.077 * spring).x - 0.018);
    c = pickup(c, q - headA, 0.52 + 0.42 * recent, aa);
    float cantilever = box(vec2(q.x - headB.x - 0.024 * (q.y - headB.y), q.y - 0.5 * (headB.y - 0.18)),
                            vec2(0.007, 0.5 * abs(headB.y + 0.18)));
    c = mix(c, vec3(0.347, 0.29, 0.174), coverage(cantilever, aa) * (1.0 - max(f, b)));
    c = pickup(c, q - headB, 0.30 + 0.57 * reversed, aa);

    c = spool(c, q - vec2(-0.516, 0.024), 0.189, 0.408 * t, 0.69 + 0.21 * swing, aa);
    c = spool(c, q - vec2(0.491, 0.020), 0.142, -0.617 * t, 0.99 - 0.22 * swing, aa);
    vec2 screws = vec2(abs(q.x) - 0.374, q.y + 0.166 - 0.053 * q.x);
    c = mix(c, vec3(0.42, 0.365, 0.242), coverage(length(screws) - 0.009, aa));
    float slot = box(screws, vec2(0.006, 0.001));
    c *= 1.0 - 0.64 * coverage(slot, aa);
    color = vec4(clamp(c + grit * 0.017, 0.0, 1.0), 1.0);
}
