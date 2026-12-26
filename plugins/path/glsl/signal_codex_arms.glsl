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

const float PI = 3.1415926536;

float tone(int head, float age, int pitch)
{
    int a = int(age);
    return mix(texelFetch(Sound, ivec2((head - a) & 63, pitch), 0).r,
               texelFetch(Sound, ivec2((head - a - 1) & 63, pitch), 0).r, fract(age));
}

float shape(float distanceToSurface, float aa)
{
    return 1.0 - smoothstep(-aa, aa, distanceToSurface);
}

float roundBox(vec2 p, vec2 halfSize, float radius)
{
    vec2 q = abs(p) - halfSize + radius;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

vec2 linkSpace(vec2 p, vec2 a, vec2 b)
{
    vec2 axis = normalize(b - a);
    vec2 local = p - (a + b) * 0.5;
    return vec2(dot(local, axis), dot(local, vec2(-axis.y, axis.x)));
}

vec2 elbow(vec2 a, vec2 b, float upper, float lower, float outward)
{
    float d = length(b - a);
    vec2 axis = (b - a) / d;
    float projection = (upper * upper - lower * lower + d * d) / (2.0 * d);
    return a + projection * axis +
        outward * sqrt(max(upper * upper - projection * projection, 0.0)) *
        vec2(-axis.y, axis.x);
}

void drawLink(inout vec3 rgb, vec2 p, vec2 a, vec2 b, float radius, vec3 paint,
              float strain, float aa)
{
    float span = length(b - a);
    vec2 q = linkSpace(p, a, b);
    float d = roundBox(q, vec2(0.5 * span + 0.012, radius), radius * 0.63);
    float edge = shape(d, aa);
    float lip = edge - shape(d + 0.004, aa);
    float groove = roundBox(q - vec2(0.0, -0.003), vec2(0.5 * span - 0.035, radius * 0.39), 0.007);
    float inner = shape(groove, aa);
    float roll = 0.50 + 0.43 * exp(-25.0 * abs(q.y / radius - 0.53));
    float hatch = 0.5 + 0.5 * sin(530.0 * q.x + 18.0 * q.y / radius);
    vec3 shell = paint * (roll + 0.07 * hatch) + (
        vec3(0.42, 0.50, 0.47) + 0.17 * paint) * lip;
    float rodD = abs(q.y + 0.002) - 0.0028;
    vec3 piston = mix(vec3(0.08, 0.095, 0.095), vec3(0.53, 0.63, 0.59),
                      shape(rodD, aa)) * (0.73 + 0.27 * hatch);
    float collar = shape(abs(q.x - (strain - 0.5) * span * 0.35) - 0.011, aa);
    piston = mix(piston, paint * 0.98, collar);
    rgb = mix(rgb, mix(shell, piston, inner), edge);
}

void drawPin(inout vec3 rgb, vec2 p, vec2 at, float radius, vec3 paint, float turn, float aa)
{
    vec2 q = p - at;
    float r = length(q);
    float cap = shape(r - radius, aa);
    float flange = shape(abs(r - 0.82 * radius) - 0.0013, aa);
    float cavity = shape(r - 0.56 * radius, aa);
    float axle = shape(r - 0.24 * radius, aa);
    vec2 drive = vec2(cos(turn), sin(turn));
    float recess = shape(abs(dot(drive, q)) - 0.0017, aa) * axle;
    float bolt = shape(length(q - 0.68 * radius * drive) - 0.0024, aa);
    float light = dot(q, vec2(-0.7, 0.9)) / radius;
    vec3 hub = paint * (0.47 + 0.29 * light) + vec3(0.28) * flange;
    hub = mix(hub, vec3(0.052, 0.076, 0.080), cavity);
    hub = mix(hub, vec3(0.60, 0.63, 0.57) * (0.7 + 0.28 * light), axle);
    rgb = mix(rgb, hub * (1.0 - 0.65 * recess) + vec3(0.32) * bolt, cap);
}

float fiber(vec2 p, vec2 a, vec2 b, float slack, float width, float aa)
{
    float s = (p.x - a.x) / (b.x - a.x);
    float u = clamp(s, 0.0, 1.0);
    float y = mix(a.y, b.y, u) - 4.0 * slack * u * (1.0 - u);
    float slope = (b.y - a.y - 4.0 * slack * (1.0 - 2.0 * u)) / (b.x - a.x);
    float d = length(vec2(max(abs(s - 0.5) - 0.5, 0.0) * abs(b.x - a.x),
                          (p.y - y) * inversesqrt(1.0 + slope * slope)));
    return shape(d - width, aa);
}

void plinth(inout vec3 rgb, vec2 p, vec2 at, float signX, vec3 paint, float aa)
{
    vec2 q = vec2((p.x - at.x) * signX, p.y - at.y);
    float stem = roundBox(q - vec2(-0.006, -0.041), vec2(0.045, 0.072), 0.011);
    float flange = roundBox(q + vec2(0.016, 0.101), vec2(0.080, 0.012), 0.004);
    float seam = shape(abs(q.y + 0.091) - 0.0014, aa);
    float ribs = smoothstep(0.24, 0.72, sin(440.0 * q.x));
    vec3 side = paint * (0.37 + 0.17 * smoothstep(-0.07, 0.05, q.x) + 0.095 * ribs);
    rgb = mix(rgb, side + seam * vec3(0.23, 0.25, 0.19), shape(min(stem, flange), aa));
}

void main()
{
    vec2 p = (uv - 0.5) * vec2(Size.x / Size.y, 1.0);
    float aa = 0.95 / Size.y;
    int head = int(floor(clamp(SoundNow, 0.0, 0.9999) * 64.0));
    float nowLoad = (tone(head, 2.5, 3) + tone(head, 5.0, 5) + tone(head, 8.0, 7)) / 3.0;
    float leftMemory = 0.6 * tone(head, 14.0, 11) + 0.4 * tone(head, 26.0, 15);
    float rightMemory = 0.6 * tone(head, 28.0, 16) + 0.4 * tone(head, 43.0, 19);
    float highMemory = 0.6 * tone(head, 13.5, 27) + 0.4 * tone(head, 36.5, 29);

    float shift = 0.56 * sin(0.243 * Time) + 0.16 * sin(0.418 * Time - 0.8);
    float agreement = sin(0.106 * Time + 1.4);
    float bearing = clamp(0.51 + 0.43 * shift + 0.23 * (leftMemory - rightMemory), 0.10, 0.90);
    float burden = 0.49 + 0.10 * sin(0.167 * Time) + 0.14 * nowLoad + 0.06 * Bass;
    float slip = (bearing - 0.5) * 0.224;
    vec2 footL = vec2(-0.672, -0.239);
    vec2 footR = vec2(0.654, -0.236);
    vec2 hookL = vec2(-0.314 + slip, 0.203 + 0.112 * (bearing - 0.5) + 0.028 * agreement);
    vec2 hookR = vec2( 0.316 + slip, 0.218 - 0.113 * (bearing - 0.5) - 0.037 * agreement);
    vec2 armL = elbow(footL, hookL, 0.355, 0.331, 1.0);
    vec2 armR = elbow(footR, hookR, 0.330, 0.377, -1.0);
    vec3 leftPaint = vec3(0.77, 0.43, 0.21);
    vec3 rightPaint = vec3(0.35, 0.68, 0.57);

    float haze = exp(-1.7 * dot(p * vec2(0.85, 1.8), p * vec2(0.85, 1.8)));
    vec3 rgb = mix(vec3(0.046, 0.060, 0.070), vec3(0.159, 0.188, 0.183), haze);
    float wall = shape(abs(p.y + 0.31) - 0.0014, aa);
    rgb *= 0.87 + 0.13 * smoothstep(-0.38, -0.27, p.y);
    rgb += wall * vec3(0.084, 0.082, 0.068);
    vec2 floorUV = vec2(p.x / (0.42 + 1.8 * max(-p.y - 0.31, 0.0)), p.y);
    float joints = shape(abs(fract(floorUV.x * 3.17 + 0.5) - 0.5) - 0.006, 4.5 * aa);
    rgb -= 0.033 * joints * smoothstep(0.0, 0.015, -p.y - 0.31);
    float shadow = exp(-5.8 * abs(p.x - slip) - 610.0 * dot(p.y + 0.383,p.y + 0.383));
    rgb *= 1.0 - 0.62 * shadow;

    plinth(rgb, p, footL, 1.0, leftPaint, aa);
    plinth(rgb, p, footR, -1.0, rightPaint, aa);

    float sag = 0.073 + 0.044 * burden;
    float u = (p.x - hookL.x) / (hookR.x - hookL.x);
    float arch = 4.0 * clamp(u, 0.0, 1.0) * (1.0 - clamp(u, 0.0, 1.0));
    float hemY = mix(hookL.y, hookR.y, u) - sag * arch;
    float silkDepth = (0.110 + 0.069 * burden) * arch;
    float strand = u * 52.0 + 0.7 * sin(7.2 * u);
    float flute = sin(2.0 * PI * strand);
    float balance = 2.0 * bearing - 1.0;
    float localFolds = 0.007 * flute * arch + 0.010 * sin(6.0 * PI * u + 1.7 * balance) * arch;
    float undersideY = hemY - silkDepth * (1.0 + 0.32 * balance * (2.0 * u - 1.0)) + localFolds;
    float silk = shape(max(max(p.y - hemY, undersideY - p.y), abs(u - 0.5) - 0.5), aa);
    float depth = clamp((p.y - undersideY) / max(hemY - undersideY, 0.004), 0.0, 1.0);
    float meshLine = 0.5 + 0.5 * sin(2.0 * PI * (depth * 16.0 + 2.8 * u) + 1.3 * flute);
    float woven = (0.72 + 0.20 * flute) * (0.84 + 0.15 * meshLine);
    float strain = 0.33 + 0.37 * (1.0 - abs(2.0 * u - 1.0 - balance));
    vec3 silkColor = mix(vec3(0.112, 0.167, 0.161), vec3(0.45, 0.54, 0.39), depth);
    silkColor *= woven * (0.60 + 0.78 * strain);
    silkColor += vec3(0.35, 0.26, 0.12) * exp(-90.0 * abs(p.y - undersideY));
    rgb = mix(rgb, silkColor, silk);
    rgb = mix(rgb, vec3(0.68, 0.60, 0.37), fiber(p, hookL, hookR, sag, 0.0020, aa));

    float swing = 0.041 * sin(0.85 * Time - burden) * (0.72 + 0.28 * agreement) + slip;
    vec2 mass = vec2(swing, -0.122 - 0.034 * burden);
    vec2 earL = mass + vec2(-0.120, 0.035 + 0.009 * balance);
    vec2 earR = mass + vec2( 0.120, 0.035 - 0.009 * balance);
    float looseL = 0.008 + 0.089 * bearing;
    float looseR = 0.008 + 0.089 * (1.0 - bearing);
    float narrow = 0.0016 + 0.0007 * highMemory + 0.0003 * Highs;
    rgb = mix(rgb, vec3(0.68, 0.63, 0.45), fiber(p, hookL, earL, looseL, narrow, aa));
    rgb = mix(rgb, vec3(0.60, 0.70, 0.58), fiber(p, earR, hookR, looseR, narrow, aa));
    rgb = mix(rgb, vec3(0.23, 0.37, 0.34), fiber(p, hookL, earR, looseL * 0.44, 0.0014, aa));
    rgb = mix(rgb, vec3(0.23, 0.37, 0.34), fiber(p, earL, hookR, looseR * 0.44, 0.0014, aa));
    vec2 local = p - mass;
    local.y += 0.16 * balance * local.x;
    float casing = roundBox(local, vec2(0.143, 0.053), 0.017);
    vec2 vent = vec2((fract((local.x + 0.15) * 50.0) - 0.5) * 0.02, local.y - 0.003);
    float ventD = roundBox(vent, vec2(0.005, 0.023), 0.003);
    float inner = shape(ventD, aa) * shape(abs(local.x) - 0.106, aa);
    float brushed = 0.5 + 0.5 * sin(1180.0 * local.y + 5.0 * sin(119.0 * local.x));
    float bevel = shape(casing, aa) - shape(casing + 0.006, aa);
    vec3 caseColor = vec3(0.32, 0.40, 0.38) * (0.56 + 0.23 * brushed + 0.21 * smoothstep(-0.060, 0.044, local.y));
    caseColor += bevel * vec3(0.40, 0.45, 0.37);
    float core = exp(-900.0 * dot(local.y - 0.003,local.y - 0.003));
    vec3 inside = vec3(0.058, 0.078, 0.069) + core * vec3(0.14, 0.071, 0.021) * (0.82 + 0.18 * Mids);
    rgb = mix(rgb, mix(caseColor, inside, inner), shape(casing, aa));
    drawPin(rgb, p, earL, 0.011, leftPaint, 2.5, aa);
    drawPin(rgb, p, earR, 0.011, rightPaint, 0.5, aa);

    drawLink(rgb, p, footL, armL, 0.029, leftPaint, burden, aa);
    drawLink(rgb, p, armL, hookL, 0.025, leftPaint * 0.91, 1.0 - bearing, aa);
    drawLink(rgb, p, footR, armR, 0.039, rightPaint * 0.90, burden, aa);
    drawLink(rgb, p, armR, hookR, 0.018, rightPaint, bearing, aa);
    drawPin(rgb, p, footL, 0.046, leftPaint, 0.5 + bearing, aa);
    drawPin(rgb, p, footR, 0.052, rightPaint, 2.5 - bearing, aa);
    drawPin(rgb, p, armL, 0.036, leftPaint, -0.6 + bearing, aa);
    drawPin(rgb, p, armR, 0.038, rightPaint, 0.9 - bearing, aa);
    drawPin(rgb, p, hookL, 0.016, leftPaint, -0.6 + bearing, aa);
    drawPin(rgb, p, hookR, 0.018, rightPaint, 0.9 - bearing, aa);

    color = vec4(clamp(rgb, 0.0, 1.0), 1.0);
}
